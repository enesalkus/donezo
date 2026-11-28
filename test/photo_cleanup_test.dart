import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/services/photo_service.dart';

void main() {
  late Directory tempDocsDir;
  late Directory evidenceDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.resetForTesting();
    tempDocsDir = Directory.systemTemp.createTempSync('donezo_cleanup_test_');
    evidenceDir = Directory(p.join(tempDocsDir.path, 'evidence_photos'));
    evidenceDir.createSync(recursive: true);
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    if (tempDocsDir.existsSync()) {
      tempDocsDir.deleteSync(recursive: true);
    }
  });

  File createPhotoWithModifiedTime(String name, DateTime modifiedAt) {
    final file = File(p.join(evidenceDir.path, name));
    file.writeAsBytesSync(<int>[1, 2, 3, 4], flush: true);
    file.setLastModifiedSync(modifiedAt);
    return file;
  }

  group('PhotoService 48-hour expiration cleanup', () {
    test('keeps 47h-old photo and deletes 48h, 49h, and orphaned expired photos',
        () async {
      final now = DateTime(2026, 11, 28, 12, 0);
      final photoService = PhotoService(
        documentsDirectoryProvider: () async => tempDocsDir,
      );

      final fresh47h = createPhotoWithModifiedTime(
        'fresh_47h.jpg',
        now.subtract(const Duration(hours: 47)),
      );
      final exact48h = createPhotoWithModifiedTime(
        'expired_48h.jpg',
        now.subtract(const Duration(hours: 48)),
      );
      final old49h = createPhotoWithModifiedTime(
        'expired_49h.jpg',
        now.subtract(const Duration(hours: 49)),
      );
      final orphanExpired = createPhotoWithModifiedTime(
        'orphan_72h.jpg',
        now.subtract(const Duration(hours: 72)),
      );

      expect(await photoService.isPhotoExpired(fresh47h.path, now: now), isFalse);
      expect(await photoService.isPhotoExpired(exact48h.path, now: now), isTrue);
      expect(await photoService.isPhotoExpired(old49h.path, now: now), isTrue);

      final deleted = await photoService.deleteExpiredPhotos(
        now: now,
        directoryOverride: evidenceDir,
      );

      expect(fresh47h.existsSync(), isTrue);
      expect(deleted.contains(fresh47h.path), isFalse);

      expect(exact48h.existsSync(), isFalse);
      expect(old49h.existsSync(), isFalse);
      expect(orphanExpired.existsSync(), isFalse);
      expect(
        deleted,
        containsAll(<String>[exact48h.path, old49h.path, orphanExpired.path]),
      );
    });

    test('handles missing or non-existent photo files gracefully', () async {
      final now = DateTime(2026, 11, 28, 12, 0);
      final photoService = PhotoService(
        documentsDirectoryProvider: () async => tempDocsDir,
      );

      final missingPath = p.join(evidenceDir.path, 'does_not_exist.jpg');
      expect(await photoService.isPhotoExpired(missingPath, now: now), isTrue);

      final missingDir = Directory(p.join(tempDocsDir.path, 'no_such_dir'));
      final deleted = await photoService.deleteExpiredPhotos(
        now: now,
        directoryOverride: missingDir,
      );
      expect(deleted, isEmpty);
    });
  });

  group('ChecklistProvider expired photo sync', () {
    test(
        'clears expired and missing photoPaths in memory and SQLite while keeping valid photos intact',
        () async {
      final now = DateTime(2026, 11, 28, 12, 0);
      final photoService = PhotoService(
        documentsDirectoryProvider: () async => tempDocsDir,
      );

      final provider = ChecklistProvider(photoService: photoService);
      await provider.initialize();

      final valid47h = createPhotoWithModifiedTime(
        'daily_1_valid.jpg',
        now.subtract(const Duration(hours: 47)),
      );
      final expired49h = createPhotoWithModifiedTime(
        'daily_2_expired.jpg',
        now.subtract(const Duration(hours: 49)),
      );
      final missingPath = p.join(evidenceDir.path, 'daily_3_missing.jpg');

      provider.attachPhotoToTask('daily_1', valid47h.path);
      provider.attachPhotoToTask('daily_2', expired49h.path);
      provider.attachPhotoToTask('daily_3', missingPath);
      await provider.pendingWrites;

      await provider.cleanupExpiredPhotos(now: now);

      // Valid (< 48h) photo remains attached and on disk.
      final daily1 = provider.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.photoPath, valid47h.path);
      expect(valid47h.existsSync(), isTrue);

      // Expired (49h) photo is deleted from disk and cleared in state.
      final daily2 = provider.allItems.firstWhere((i) => i.id == 'daily_2');
      expect(daily2.photoPath, isNull);
      expect(expired49h.existsSync(), isFalse);

      // Missing photo is cleared gracefully without throwing.
      final daily3 = provider.allItems.firstWhere((i) => i.id == 'daily_3');
      expect(daily3.photoPath, isNull);

      // Verify SQLite persistence after restart (and automatic startup cleanup).
      final restarted = ChecklistProvider(photoService: photoService);
      await restarted.initialize(now: now);
      expect(
        restarted.allItems.firstWhere((i) => i.id == 'daily_1').photoPath,
        valid47h.path,
      );
      expect(
        restarted.allItems.firstWhere((i) => i.id == 'daily_2').photoPath,
        isNull,
      );
      expect(
        restarted.allItems.firstWhere((i) => i.id == 'daily_3').photoPath,
        isNull,
      );
    });
  });
}
