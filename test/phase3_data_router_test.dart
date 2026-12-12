import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momow/core/database/momow_database.dart';
import 'package:momow/core/providers/app_providers.dart';
import 'package:momow/core/storage/media_storage_service.dart';
import 'package:momow/core/theme/momow_theme.dart';
import 'package:momow/core/widgets/farm_illustrations.dart';
import 'package:momow/core/widgets/momow_bottom_nav.dart';
import 'package:momow/features/cattle/data/cattle_repository.dart';
import 'package:momow/features/education/data/moocare_articles.dart';
import 'package:momow/features/history/data/examination_repository.dart';
import 'package:momow/features/history/domain/examination_record.dart';
import 'package:momow/features/profile/data/profile_repository.dart';
import 'package:momow/features/screening/data/model_config_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<({Database rawDb, MomowDatabase db, SharedPreferences prefs})>
      createTestEnv() async {
    final rawDb = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) async => MomowDatabase.createSchema(db),
      ),
    );
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return (rawDb: rawDb, db: MomowDatabase(injectedDatabase: rawDb), prefs: prefs);
  }

  group('Phase 3 — SQLite Repositories & Cascade Integrity', () {
    test('Cattle CRUD, search, status filter, summary & cascade delete', () async {
      final env = await createTestEnv();
      addTearDown(() async => env.rawDb.close());

      final media = InMemoryMediaStorageService();
      final cattleRepo = CattleRepository(db: env.db, mediaStorage: media);
      final examRepo = ExaminationRepository(db: env.db, mediaStorage: media);

      final melati = await cattleRepo.create(
        name: 'Melati',
        tagNumber: 'ID-001',
        breed: 'Friesian Holstein',
        ageMonths: 36,
        notes: 'Laktasi kedua',
      );
      final sari = await cattleRepo.create(
        name: 'Sari',
        tagNumber: 'ID-002',
        breed: 'Jersey',
      );

      expect(melati.formattedAge, '3 tahun');
      expect(sari.formattedAge, 'Usia belum dicatat');

      await examRepo.save(
        cattleId: melati.id,
        status: ExaminationStatus.normal,
        isDemo: true,
        demoSampleId: '001',
        modelUsed: 'MOMOW-Ensemble',
        notes: 'Langkah seimbang',
      );
      await examRepo.save(
        cattleId: sari.id,
        status: ExaminationStatus.indication,
        isDemo: true,
        demoSampleId: '004',
        modelUsed: 'MOMOW-Ensemble',
        highlightedRegions: {CowBodyRegion.back, CowBodyRegion.hindLegs},
        notes: 'Punggung agak melengkung',
      );

      final summary = await examRepo.getHerdSummary();
      expect(summary.totalCattle, 2);
      expect(summary.normalCount, 1);
      expect(summary.needsCheckCount, 1);

      // Search by tag and filter by status
      final byQuery = await cattleRepo.listCattle(query: 'ID-002');
      expect(byQuery.length, 1);
      expect(byQuery.first.cattle.name, 'Sari');
      expect(byQuery.first.latestStatus, ExaminationStatus.indication);

      final onlyConcern = await cattleRepo.listCattle(
        statusFilter: ExaminationStatus.indication,
      );
      expect(onlyConcern.length, 1);
      expect(onlyConcern.first.cattle.id, sari.id);

      // Update cattle details
      final updatedMelati = await cattleRepo.update(
        melati,
        name: 'Melati Putih',
        tagNumber: 'ID-001',
        breed: 'Friesian Holstein',
        ageMonths: 40,
        notes: 'Sehat',
      );
      expect(updatedMelati.name, 'Melati Putih');
      expect(updatedMelati.formattedAge, '3 th 4 bln');

      // Delete Sari and confirm cascade deletes Sari's examination history
      await cattleRepo.delete(sari.id);
      final remainingExams = await examRepo.listExaminations();
      expect(remainingExams.length, 1);
      expect(remainingExams.first.cattleName, 'Melati Putih');
    });

    test('ProfileRepository persists settings and resets all local data', () async {
      final env = await createTestEnv();
      addTearDown(() async => env.rawDb.close());

      final media = InMemoryMediaStorageService();
      final cattleRepo = CattleRepository(db: env.db, mediaStorage: media);
      final profileRepo = ProfileRepository(
        prefs: env.prefs,
        db: env.db,
        mediaStorage: media,
      );

      await cattleRepo.create(name: 'Bima', tagNumber: 'ID-009', breed: 'FH');
      await profileRepo.completeOnboarding();
      await profileRepo.saveProfile(
        profileRepo.load().copyWith(
              farmerName: 'Pak Budi',
              farmName: 'Kandang Maju',
              selectedModelMode: ModelSelectionMode.xgboost,
            ),
      );

      final loaded = profileRepo.load();
      expect(loaded.onboardingCompleted, isTrue);
      expect(loaded.farmerName, 'Pak Budi');
      expect(loaded.farmName, 'Kandang Maju');
      expect(loaded.selectedModelMode, ModelSelectionMode.xgboost);

      final afterReset = await profileRepo.resetAllLocalData();
      expect(afterReset.farmerName, 'Sahabat Peternak');
      expect(await cattleRepo.listCattle(), isEmpty);
    });
  });

  group('Phase 3 — Riverpod, Education & Bottom Navigation', () {
    testWidgets('ProviderScope + MomowBottomNav renders and switches tabs cleanly',
        (tester) async {
      final env = await createTestEnv();
      addTearDown(() async => env.rawDb.close());

      var selectedTab = 0;
      var examineTapped = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(env.prefs),
            momowDatabaseProvider.overrideWithValue(env.db),
            mediaStorageProvider.overrideWithValue(InMemoryMediaStorageService()),
          ],
          child: MaterialApp(
            theme: MomowTheme.light,
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: Center(child: Text('Tab $selectedTab')),
                bottomNavigationBar: MomowBottomNav(
                  currentIndex: selectedTab,
                  onSelectTab: (idx) => setState(() => selectedTab = idx),
                  onExaminePressed: () => setState(() => examineTapped = true),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Ternak'), findsOneWidget);
      expect(find.text('Periksa'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      await tester.tap(find.text('Ternak'));
      await tester.pump();
      expect(find.text('Tab 1'), findsOneWidget);

      await tester.tap(find.text('Periksa'));
      await tester.pump();
      expect(examineTapped, isTrue);
      expect(mooCareArticles.length, 5);
    });
  });
}
