import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/models/check_item.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/healing_provider.dart';
import 'package:donezo/providers/journal_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/screens/home_screen.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/services/nfc_service.dart';
import 'package:donezo/widgets/check_item_tile.dart';

/// Fake NFC service for deterministic tests without physical hardware.
class _FakeNfcService extends NfcService {
  String? initialTag;

  _FakeNfcService({this.initialTag}) : super.forTesting();

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<String?> getInitialTagId() async {
    final tag = initialTag;
    initialTag = null;
    return tag;
  }

  @override
  Future<void> startPassiveListening() async {}

  void simulateTagTap(String tagId) => emitTagForTesting(tagId);
}

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('donezo_nfc_test_');
    await DatabaseHelper.instance.resetForTesting();
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('SQLite v5 NFC migration & schema', () {
    test(
        'migrates v4 check_items to v5 adding verifiedByNfc and idx_checklist_nfc_tag without data loss',
        () async {
      final legacyDbPath = p.join(tempDir.path, 'legacy_v4.db');

      final legacyDb = await openDatabase(
        legacyDbPath,
        version: 4,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ${DatabaseHelper.tableCheckItems} (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              isCompleted INTEGER NOT NULL,
              completedAt TEXT,
              isVacationItem INTEGER NOT NULL,
              photoPath TEXT,
              nfcTagId TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE ${DatabaseHelper.tableJournalEntries} (
              id TEXT PRIMARY KEY,
              "trigger" TEXT NOT NULL,
              worry TEXT NOT NULL,
              anxietyBefore INTEGER NOT NULL,
              anxietyAfter INTEGER NOT NULL,
              createdAt TEXT NOT NULL
            )
          ''');
        },
      );

      await legacyDb.insert(DatabaseHelper.tableCheckItems, {
        'id': 'daily_1',
        'title': 'Lock the front door',
        'isCompleted': 0,
        'completedAt': null,
        'isVacationItem': 0,
        'photoPath': null,
        'nfcTagId': '04AABBCC',
      });
      await legacyDb.close();

      await DatabaseHelper.instance.resetForTesting(
        inMemory: false,
        customPath: legacyDbPath,
      );
      final upgradedDb = await DatabaseHelper.instance.database;

      final columns = await upgradedDb
          .rawQuery('PRAGMA table_info(${DatabaseHelper.tableCheckItems})');
      final columnNames = columns.map((row) => row['name'] as String).toSet();
      expect(columnNames, contains('nfcTagId'));
      expect(columnNames, contains('verifiedByNfc'));

      final indexes = await upgradedDb.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      );
      final indexNames = indexes.map((row) => row['name'] as String).toSet();
      expect(indexNames, contains(DatabaseHelper.idxChecklistNfcTag));

      final items = await DatabaseHelper.instance.getAllItems();
      expect(items.length, 1);
      expect(items.first.nfcTagId, '04AABBCC');
      expect(items.first.verifiedByNfc, isFalse);
    });
  });

  group('ChecklistProvider NFC linking & passive verification', () {
    test('persists linkNfcTag and unlinkNfcTag across restarts', () async {
      final provider = ChecklistProvider();
      await provider.initialize();

      provider.linkNfcTag('daily_1', '04a1b2c3');
      await provider.pendingWrites;

      var daily1 = provider.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.nfcTagId, '04A1B2C3');

      final restarted = ChecklistProvider();
      await restarted.initialize();
      daily1 = restarted.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.nfcTagId, '04A1B2C3');

      restarted.unlinkNfcTag('daily_1');
      await restarted.pendingWrites;

      final afterUnlink = ChecklistProvider();
      await afterUnlink.initialize();
      expect(
        afterUnlink.allItems.firstWhere((i) => i.id == 'daily_1').nfcTagId,
        isNull,
      );
    });

    test(
        'verifyByNfcTag completes linked task, ignores unknown tags, and unchecking resets verifiedByNfc',
        () async {
      final provider = ChecklistProvider();
      await provider.initialize();

      provider.linkNfcTag('daily_1', 'DEADBEEF01');
      await provider.pendingWrites;

      // Unknown tag is safely ignored.
      expect(provider.verifyByNfcTag('UNKNOWN_TAG'), isNull);

      // Matching tag marks completed + verifiedByNfc without needing a photo.
      final matched = provider.verifyByNfcTag('deadbeef01');
      await provider.pendingWrites;

      expect(matched, isNotNull);
      expect(matched!.id, 'daily_1');
      expect(matched.isCompleted, isTrue);
      expect(matched.verifiedByNfc, isTrue);
      expect(matched.photoPath, isNull);
      expect(matched.completedAt, isNotNull);

      // Persists across restart.
      final restarted = ChecklistProvider();
      await restarted.initialize();
      final persisted =
          restarted.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(persisted.isCompleted, isTrue);
      expect(persisted.verifiedByNfc, isTrue);

      // Unchecking resets verifiedByNfc back to false.
      restarted.toggleTask('daily_1');
      await restarted.pendingWrites;
      final unchecked =
          restarted.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(unchecked.isCompleted, isFalse);
      expect(unchecked.verifiedByNfc, isFalse);
    });
  });

  group('CheckItemTile & HomeScreen passive NFC UI', () {
    testWidgets('CheckItemTile displays NFC Verified badge only when completed via NFC',
        (WidgetTester tester) async {
      final nfcVerifiedItem = CheckItem(
        id: 'daily_1',
        title: 'Lock the front door',
        isCompleted: true,
        completedAt: DateTime(2026, 11, 28, 8, 30),
        nfcTagId: '04112233',
        verifiedByNfc: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CheckItemTile(
              item: nfcVerifiedItem,
              onToggle: () {},
              onDelete: () {},
              onManageNfc: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('NFC Verified'), findsOneWidget);

      // Manually checked item (verifiedByNfc: false) does not show NFC Verified badge.
      final manuallyChecked = nfcVerifiedItem.copyWith(verifiedByNfc: false);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CheckItemTile(
              item: manuallyChecked,
              onToggle: () {},
              onDelete: () {},
              onManageNfc: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('NFC Verified'), findsNothing);
    });

    testWidgets(
        'HomeScreen passively verifies tasks on foreground NFC tap without consuming Healing Mode quota',
        (WidgetTester tester) async {
      final fakeNfc = _FakeNfcService();
      final themeProvider = ThemeProvider();
      final checklistProvider = ChecklistProvider();
      final healingProvider = HealingProvider();
      final journalProvider = JournalProvider();

      await Future.wait([
        themeProvider.initialize(),
        checklistProvider.initialize(),
        healingProvider.initialize(),
        journalProvider.initialize(),
      ]);

      healingProvider.enableHealingMode(initialDailyQuota: 5);
      checklistProvider.linkNfcTag('daily_1', 'CAFE0001');
      await checklistProvider.pendingWrites;
      await healingProvider.pendingWrites;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<ChecklistProvider>.value(
              value: checklistProvider,
            ),
            ChangeNotifierProvider<HealingProvider>.value(
              value: healingProvider,
            ),
            ChangeNotifierProvider<JournalProvider>.value(
              value: journalProvider,
            ),
          ],
          child: MaterialApp(
            theme: themeProvider.lightTheme,
            home: HomeScreen(nfcService: fakeNfc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Simulate passive foreground tap on linked NFC tag (zero scan buttons pressed).
      fakeNfc.simulateTagTap('CAFE0001');
      await tester.pumpAndSettle();

      expect(
        find.text('Verified via NFC: Lock the front door'),
        findsOneWidget,
      );
      expect(find.text('NFC Verified'), findsOneWidget);

      // Confirm Healing Mode photo quota was NOT consumed.
      expect(healingProvider.photosUsedToday, 0);
      expect(healingProvider.remainingPhotosToday, 5);
    });

    testWidgets(
        'HomeScreen auto-verifies linked task on cold launch via getInitialTagId',
        (WidgetTester tester) async {
      final fakeNfc = _FakeNfcService(initialTag: 'COLD9999');
      final themeProvider = ThemeProvider();
      final checklistProvider = ChecklistProvider();
      final healingProvider = HealingProvider();
      final journalProvider = JournalProvider();

      await Future.wait([
        themeProvider.initialize(),
        checklistProvider.initialize(),
        healingProvider.initialize(),
        journalProvider.initialize(),
      ]);

      checklistProvider.linkNfcTag('daily_2', 'COLD9999');
      await checklistProvider.pendingWrites;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<ChecklistProvider>.value(
              value: checklistProvider,
            ),
            ChangeNotifierProvider<HealingProvider>.value(
              value: healingProvider,
            ),
            ChangeNotifierProvider<JournalProvider>.value(
              value: journalProvider,
            ),
          ],
          child: MaterialApp(
            theme: themeProvider.lightTheme,
            home: HomeScreen(nfcService: fakeNfc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final daily2 =
          checklistProvider.allItems.firstWhere((i) => i.id == 'daily_2');
      expect(daily2.isCompleted, isTrue);
      expect(daily2.verifiedByNfc, isTrue);
      expect(
        find.text('Verified via NFC: Turn off the iron'),
        findsOneWidget,
      );
    });

    testWidgets(
        're-verifies same NFC tag in foreground after cold-launch verification and manual uncheck',
        (WidgetTester tester) async {
      final fakeNfc = _FakeNfcService(initialTag: 'REUSE1234');
      final themeProvider = ThemeProvider();
      final checklistProvider = ChecklistProvider();
      final healingProvider = HealingProvider();
      final journalProvider = JournalProvider();

      await Future.wait([
        themeProvider.initialize(),
        checklistProvider.initialize(),
        healingProvider.initialize(),
        journalProvider.initialize(),
      ]);

      checklistProvider.linkNfcTag('daily_1', 'REUSE1234');
      await checklistProvider.pendingWrites;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<ChecklistProvider>.value(
              value: checklistProvider,
            ),
            ChangeNotifierProvider<HealingProvider>.value(
              value: healingProvider,
            ),
            ChangeNotifierProvider<JournalProvider>.value(
              value: journalProvider,
            ),
          ],
          child: MaterialApp(
            theme: themeProvider.lightTheme,
            home: HomeScreen(nfcService: fakeNfc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Cold-launch initialTagId verifies the task.
      var daily1 =
          checklistProvider.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.isCompleted, isTrue);
      expect(daily1.verifiedByNfc, isTrue);

      // Step 2: User manually unchecks the task while app stays open.
      await tester.tap(find.text('Lock the front door'));
      await tester.pumpAndSettle();
      await checklistProvider.pendingWrites;

      daily1 = checklistProvider.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.isCompleted, isFalse);
      expect(daily1.verifiedByNfc, isFalse);
      expect(find.text('NFC Verified'), findsNothing);

      // Step 3: User taps the SAME NFC tag again in the foreground -> verifies again!
      fakeNfc.simulateTagTap('REUSE1234');
      await tester.pumpAndSettle();
      await checklistProvider.pendingWrites;

      daily1 = checklistProvider.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.isCompleted, isTrue);
      expect(daily1.verifiedByNfc, isTrue);
      expect(find.text('NFC Verified'), findsOneWidget);
      expect(
        find.text('Verified via NFC: Lock the front door'),
        findsOneWidget,
      );
    });
  });
}
