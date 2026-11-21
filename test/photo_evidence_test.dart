import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/models/check_item.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/widgets/check_item_tile.dart';

/// Minimal valid 1x1 PNG image bytes for testing real Image.file rendering.
final List<int> _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.resetForTesting();
    tempDir = Directory.systemTemp.createTempSync('donezo_photo_test_');
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  File createTempImageSync(String name) {
    final file = File(p.join(tempDir.path, name));
    file.writeAsBytesSync(_samplePngBytes, flush: true);
    return file;
  }

  group('Photo evidence persistence and file lifecycle', () {
    test(
        'attachPhotoToTask marks completed, persists to SQLite, and deletes replaced photo',
        () async {
      final provider = ChecklistProvider();
      await provider.initialize();

      final photo1 = createTempImageSync('photo_1.png');
      final photo2 = createTempImageSync('photo_2.png');

      provider.attachPhotoToTask('daily_1', photo1.path);
      await provider.pendingWrites;

      var daily1 = provider.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.photoPath, photo1.path);
      expect(daily1.isCompleted, isTrue);
      expect(daily1.completedAt, isNotNull);
      expect(photo1.existsSync(), isTrue);

      // Verify persistence across provider restart.
      final restarted = ChecklistProvider();
      await restarted.initialize();
      daily1 = restarted.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.photoPath, photo1.path);
      expect(daily1.isCompleted, isTrue);

      // Replace photo and confirm old file is deleted.
      restarted.attachPhotoToTask('daily_1', photo2.path);
      await restarted.pendingWrites;

      expect(photo1.existsSync(), isFalse);
      expect(photo2.existsSync(), isTrue);
      expect(
        restarted.allItems.firstWhere((i) => i.id == 'daily_1').photoPath,
        photo2.path,
      );
    });

    test(
        'removePhotoFromTask, deleteTask, and resetCurrentList clean up photo files',
        () async {
      final provider = ChecklistProvider();
      await provider.initialize();

      final photoRemove = createTempImageSync('remove.png');
      final photoDelete = createTempImageSync('delete.png');
      final photoReset = createTempImageSync('reset.png');

      provider.attachPhotoToTask('daily_1', photoRemove.path);
      provider.attachPhotoToTask('daily_2', photoDelete.path);
      provider.attachPhotoToTask('daily_3', photoReset.path);
      await provider.pendingWrites;

      // Remove photo from daily_1
      provider.removePhotoFromTask('daily_1');
      await provider.pendingWrites;
      expect(photoRemove.existsSync(), isFalse);
      expect(
        provider.allItems.firstWhere((i) => i.id == 'daily_1').photoPath,
        isNull,
      );

      // Delete daily_2
      provider.deleteTask('daily_2');
      await provider.pendingWrites;
      expect(photoDelete.existsSync(), isFalse);

      // Reset current (daily) list
      provider.resetCurrentList();
      await provider.pendingWrites;
      expect(photoReset.existsSync(), isFalse);

      final restarted = ChecklistProvider();
      await restarted.initialize();
      final daily3 = restarted.allItems.firstWhere((i) => i.id == 'daily_3');
      expect(daily3.isCompleted, isFalse);
      expect(daily3.completedAt, isNull);
      expect(daily3.photoPath, isNull);
    });
  });

  group('CheckItemTile photo UI and full-screen viewer', () {
    testWidgets('displays camera icon, thumbnail preview, and viewer actions',
        (WidgetTester tester) async {
      final photoFile = createTempImageSync('tile_preview.png');
      var retakeCalled = false;
      var removeCalled = false;

      final item = CheckItem(
        id: 'daily_1',
        title: 'Lock the front door',
        isCompleted: true,
        completedAt: DateTime(2026, 11, 21, 9, 30),
        photoPath: photoFile.path,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CheckItemTile(
              item: item,
              onToggle: () {},
              onDelete: () {},
              onCapturePhoto: () => retakeCalled = true,
              onRemovePhoto: () => removeCalled = true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Camera action button and thumbnail preview are visible.
      expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      // Tap thumbnail to open full-screen viewer dialog.
      await tester.tap(find.byTooltip('View photo evidence'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Retake'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);

      // Tap Retake button.
      await tester.tap(find.text('Retake'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(retakeCalled, isTrue);

      // Re-open viewer and tap Remove button.
      await tester.tap(find.byTooltip('View photo evidence'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Remove'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(removeCalled, isTrue);
    });
  });
}
