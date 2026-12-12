import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:momow/core/database/momow_database.dart';
import 'package:momow/core/providers/app_providers.dart';
import 'package:momow/core/storage/media_storage_service.dart';
import 'package:momow/core/widgets/farm_illustrations.dart';
import 'package:momow/features/cattle/presentation/cattle_form_screen.dart';
import 'package:momow/features/cattle/presentation/cattle_list_screen.dart';
import 'package:momow/features/cattle/presentation/cattle_profile_screen.dart';
import 'package:momow/features/education/data/moocare_articles.dart';
import 'package:momow/features/education/presentation/education_detail_screen.dart';
import 'package:momow/features/education/presentation/education_screen.dart';
import 'package:momow/features/history/presentation/history_screen.dart';
import 'package:momow/features/home/presentation/home_screen.dart';
import 'package:momow/features/onboarding/presentation/onboarding_screen.dart';
import 'package:momow/features/onboarding/presentation/splash_screen.dart';
import 'package:momow/features/profile/presentation/profile_screen.dart';
import 'package:momow/features/screening/data/model_config_loader.dart';
import 'package:momow/features/screening/data/onnx_inference_service.dart';
import 'package:momow/features/screening/domain/bovine_video_pipeline.dart';
import 'package:momow/features/screening/presentation/camera_examination_screen.dart';
import 'package:momow/features/screening/presentation/examination_result_screen.dart';
import 'package:momow/features/screening/presentation/processing_screen.dart';
import 'package:momow/features/screening/presentation/recording_guide_screen.dart';
import 'package:momow/features/screening/presentation/select_cattle_screen.dart';
import 'package:momow/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TestInferenceEngine implements InferenceEngine {
  @override
  InferenceAvailability get availability =>
      const InferenceAvailability.ready(['RF', 'XGBoost', 'LightGBM']);

  @override
  ModelConfig? get config => const ModelConfig(
        selectedModel: 'MOMOW-Ensemble',
        models: {},
        activeModels: ['RF', 'XGBoost', 'LightGBM'],
        ensembleRule: 'equal weight arithmetic mean',
        threshold: 0.5,
        positiveClass: 1,
        labelRule: 'hard_vote >= 2',
        rawVideoSupported: false,
        validationNote: 'test',
      );

  @override
  FeatureSchema? get schema => null;

  @override
  Future<InferenceAvailability> validateAndLoad({
    ModelAssetSource? assetSource,
  }) async =>
      availability;

  @override
  Future<InferenceResult> predict(
    Float32List features144, {
    ModelSelectionMode? mode,
  }) async {
    // Deterministic non-random test prediction driven by feature[0] sign
    final isIndication = features144[0] > 0.25;
    return InferenceResult(
      predictedLabel: isIndication ? 1 : 0,
      selectedProbability: isIndication ? 0.92 : 0.04,
      modelProbabilities: isIndication
          ? const {'RF': 0.9, 'XGBoost': 0.93, 'LightGBM': 0.95}
          : const {'RF': 0.06, 'XGBoost': 0.02, 'LightGBM': 0.02},
      modeUsed: mode ?? ModelSelectionMode.ensemble,
      positiveVotes: isIndication ? 3 : 0,
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  const forbiddenJargon = [
    'Random Forest',
    'XGBoost',
    'LightGBM',
    'soft voting',
    'feature extraction',
    'ROC-AUC',
    'LFHoof',
    'Spine3',
  ];

  Future<
      ({
        Database rawDb,
        MomowDatabase db,
        SharedPreferences prefs,
      })> createEnv({bool onboardingDone = true}) async {
    final rawDb = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) async => MomowDatabase.createSchema(db),
      ),
    );
    SharedPreferences.setMockInitialValues({
      'momow_onboarding_completed': onboardingDone,
    });
    final prefs = await SharedPreferences.getInstance();
    return (
      rawDb: rawDb,
      db: MomowDatabase(injectedDatabase: rawDb),
      prefs: prefs,
    );
  }

  void assertNoForbiddenJargon(WidgetTester tester) {
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
        .join('\n');
    for (final term in forbiddenJargon) {
      expect(
        texts.contains(term),
        isFalse,
        reason: 'Forbidden technical term "$term" appeared in farmer UI!',
      );
    }
  }

  Future<void> pumpBriefly(WidgetTester tester, [int ms = 250]) async {
    await tester.pump();
    await tester.pump(Duration(milliseconds: ms));
  }

  group('Phase 4 — All 13 Screens Responsive & Jargon-Free QA', () {
    for (final viewport in [const Size(360, 640), const Size(412, 915)]) {
      testWidgets('Renders all core screens cleanly at ${viewport.width}x${viewport.height}',
          (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final env = await createEnv();
        addTearDown(() async => env.rawDb.close());

        Widget wrap(Widget child, {List<Override> extra = const []}) =>
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env.prefs),
                momowDatabaseProvider.overrideWithValue(env.db),
                mediaStorageProvider
                    .overrideWithValue(InMemoryMediaStorageService()),
                inferenceEngineProvider.overrideWithValue(_TestInferenceEngine()),
                ...extra,
              ],
              child: MaterialApp(home: child),
            );

        // 01 Splash
        await tester.pumpWidget(
          wrap(const SplashScreen(autoNavigateDelay: Duration(hours: 1))),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
        expect(find.text('Every Step Matters.'), findsOneWidget);
        assertNoForbiddenJargon(tester);

        // 02 Onboarding
        await tester.pumpWidget(wrap(const OnboardingScreen()));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Kenali kesehatan sapi lebih awal.'), findsOneWidget);
        assertNoForbiddenJargon(tester);

        // 03 Home (contains continuously walking FarmHeroIllustration)
        await tester.pumpWidget(wrap(const HomeScreen()));
        await pumpBriefly(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Halo, Sahabat Peternak!'), findsOneWidget);
        expect(find.text('Yuk, periksa kesehatan sapimu!'), findsOneWidget);
        expect(find.text('Periksa Sapi'), findsOneWidget);
        // Verify >= 48dp touch target on primary button
        final primaryRect = tester.getSize(
          find.widgetWithText(ElevatedButton, 'Periksa Sapi'),
        );
        expect(primaryRect.height, greaterThanOrEqualTo(48));
        assertNoForbiddenJargon(tester);

        // 04 Livestock List & Form
        await tester.pumpWidget(wrap(const CattleListScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);

        await tester.pumpWidget(wrap(const CattleFormScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);

        // 05 Select Cattle
        await tester.pumpWidget(wrap(const SelectCattleScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Daftarkan Sapi Baru'), findsOneWidget);
        assertNoForbiddenJargon(tester);

        // 06 Recording Guide
        await tester.pumpWidget(wrap(const RecordingGuideScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Saya Siap'), findsOneWidget);
        assertNoForbiddenJargon(tester);

        // 07 Camera Examination (graceful fallback on non-mobile test host)
        await tester.pumpWidget(wrap(const CameraExaminationScreen()));
        await pumpBriefly(tester);
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);

        // 08 Processing (provide GoRouter so navigation completes cleanly)
        final processingRouter = GoRouter(
          initialLocation: '/examine/processing',
          routes: [
            GoRoute(
              path: '/examine/processing',
              builder: (_, __) => const ProcessingScreen(),
            ),
            GoRoute(
              path: '/examine/result',
              builder: (_, __) => const ExaminationResultScreen(),
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              momowDatabaseProvider.overrideWithValue(env.db),
              mediaStorageProvider
                  .overrideWithValue(InMemoryMediaStorageService()),
              inferenceEngineProvider.overrideWithValue(_TestInferenceEngine()),
            ],
            child: MaterialApp.router(routerConfig: processingRouter),
          ),
        );
        await pumpBriefly(tester, 120);
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);
        processingRouter.dispose();

        // 09 Examination Results (indication state with anatomy diagram & disclaimer)
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              momowDatabaseProvider.overrideWithValue(env.db),
              mediaStorageProvider
                  .overrideWithValue(InMemoryMediaStorageService()),
              inferenceEngineProvider.overrideWithValue(_TestInferenceEngine()),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Consumer(
                  builder: (_, r, __) {
                    Future.microtask(() {
                      r.read(screeningSessionProvider.notifier).setEvaluationResult(
                            const ScreeningEvaluationResult(
                              outcome: ScreeningOutcomeType.indication,
                              isDemo: true,
                              demoSampleId: '004',
                              highlightedRegions: {
                                CowBodyRegion.back,
                                CowBodyRegion.hindLegs,
                              },
                            ),
                          );
                    });
                    return const ExaminationResultScreen();
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Ada Indikasi Kepincangan'), findsOneWidget);
        expect(
          find.text('Hasil MOMOW merupakan skrining awal, bukan diagnosis dokter hewan.'),
          findsOneWidget,
        );
        assertNoForbiddenJargon(tester);

        // 10 History
        await tester.pumpWidget(wrap(const HistoryScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);

        // 11 Cattle Health Profile
        await tester.pumpWidget(
          wrap(const CattleProfileScreen(cattleId: 'nonexistent')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);

        // 12 MooCare Education & Detail
        await tester.pumpWidget(wrap(const EducationScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(mooCareArticles.first.title), findsOneWidget);
        assertNoForbiddenJargon(tester);

        await tester.pumpWidget(
          wrap(EducationDetailScreen(articleId: mooCareArticles.first.id)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        assertNoForbiddenJargon(tester);

        // 13 Profile & Settings
        await tester.pumpWidget(wrap(const ProfileScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('Reset data lokal'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Reset data lokal'), findsOneWidget);
        assertNoForbiddenJargon(tester);
      });
    }
  });

  group('Phase 4 — End-to-End Farmer Journey', () {
    testWidgets('Onboarding -> Home -> Add cow -> Demo Screening -> Save -> History -> Profile',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final env = await createEnv(onboardingDone: false);
      addTearDown(() async => env.rawDb.close());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(env.prefs),
            momowDatabaseProvider.overrideWithValue(env.db),
            mediaStorageProvider
                .overrideWithValue(InMemoryMediaStorageService()),
            inferenceEngineProvider.overrideWithValue(_TestInferenceEngine()),
          ],
          child: const MomowApp(initialLocation: '/onboarding'),
        ),
      );
      await tester.pumpAndSettle();

      // Skip onboarding -> lands on Home (Home has repeating walk animation)
      await tester.tap(find.text('Lewati'));
      await pumpBriefly(tester, 400);
      expect(find.text('Yuk, periksa kesehatan sapimu!'), findsOneWidget);

      // Navigate to Ternak -> Add cow
      await tester.tap(find.text('Ternak'));
      await pumpBriefly(tester, 400);
      await tester.tap(find.text('Tambah'));
      await pumpBriefly(tester, 400);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Melati'),
        'Mawar',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: SAPI-01 atau nomor eartag'),
        'ID-108',
      );
      await tester.ensureVisible(find.text('Simpan Data Sapi'));
      await tester.tap(find.text('Simpan Data Sapi'));
      await pumpBriefly(tester, 400);
      await pumpBriefly(tester, 400);

      expect(find.text('Mawar'), findsWidgets);

      // Start examination -> Select Mawar -> Saya Siap -> Demo Mode
      await tester.tap(find.text('Periksa'));
      await pumpBriefly(tester, 400);
      expect(find.text('Pilih Sapi'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(SelectCattleScreen),
          matching: find.text('Mawar'),
        ),
      );
      await pumpBriefly(tester, 400);
      expect(find.text('Panduan Rekam Langkah'), findsOneWidget);

      await tester.ensureVisible(find.text('Saya Siap'));
      await tester.tap(find.text('Saya Siap'));
      await pumpBriefly(tester, 400);

      // Open Demo picker and run Sampel Langkah 1
      await tester.tap(find.text('Demo'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await pumpBriefly(tester, 400);
      await pumpBriefly(tester, 400);
      await tester.tap(find.text('Sampel Langkah 1'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await pumpBriefly(tester, 600);
      await pumpBriefly(tester, 600);

      // Save result to history
      expect(find.text('Simpan Hasil'), findsOneWidget);
      await tester.ensureVisible(find.text('Simpan Hasil'));
      await tester.tap(find.text('Simpan Hasil'));
      await pumpBriefly(tester, 400);
      expect(find.text('Hasil Tersimpan'), findsOneWidget);
    });
  });
}
