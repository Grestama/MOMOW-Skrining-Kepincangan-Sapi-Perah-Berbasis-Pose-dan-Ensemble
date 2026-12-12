import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:momow/core/database/momow_database.dart';
import 'package:momow/core/providers/app_providers.dart';
import 'package:momow/core/storage/media_storage_service.dart';
import 'package:momow/core/theme/momow_colors.dart';
import 'package:momow/core/theme/momow_theme.dart';
import 'package:momow/core/widgets/farm_illustrations.dart';
import 'package:momow/core/widgets/momo_mascot.dart';
import 'package:momow/core/widgets/momow_bottom_nav.dart';
import 'package:momow/features/cattle/data/cattle_repository.dart';
import 'package:momow/features/cattle/presentation/cattle_form_screen.dart';
import 'package:momow/features/cattle/presentation/cattle_list_screen.dart';
import 'package:momow/features/cattle/presentation/cattle_profile_screen.dart';
import 'package:momow/features/education/data/moocare_articles.dart';
import 'package:momow/features/education/presentation/education_detail_screen.dart';
import 'package:momow/features/education/presentation/education_screen.dart';
import 'package:momow/features/history/data/examination_repository.dart';
import 'package:momow/features/history/domain/examination_record.dart';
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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _DocInferenceEngine implements InferenceEngine {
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
        validationNote: 'doc',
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
  }) async =>
      const InferenceResult(
        predictedLabel: 0,
        selectedProbability: 0.04,
        modelProbabilities: {'RF': 0.06, 'XGBoost': 0.02, 'LightGBM': 0.02},
        modeUsed: ModelSelectionMode.ensemble,
        positiveVotes: 0,
      );

  @override
  Future<void> dispose() async {}
}

Future<void> _loadRealFonts() async {
  final jakartaLoader = FontLoader('PlusJakartaSans');
  for (final name in [
    'PlusJakartaSans-Regular.ttf',
    'PlusJakartaSans-Medium.ttf',
    'PlusJakartaSans-SemiBold.ttf',
    'PlusJakartaSans-Bold.ttf',
    'PlusJakartaSans-ExtraBold.ttf',
  ]) {
    final bytes = File('assets/fonts/$name').readAsBytesSync();
    jakartaLoader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await jakartaLoader.load();

  const materialFontPath =
      r'C:\Users\gresn\Documents\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf';
  if (File(materialFontPath).existsSync()) {
    final matLoader = FontLoader('MaterialIcons');
    final bytes = File(materialFontPath).readAsBytesSync();
    matLoader.addFont(Future.value(ByteData.sublistView(bytes)));
    await matLoader.load();
  }
}

void main() {
  sqfliteFfiInit();

  testWidgets('Capture all MOMOW screens with real fonts & sample farm data',
      (tester) async {
    await tester.runAsync(() async {
      await _loadRealFonts();
      await initializeDateFormatting('id_ID');
    });

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final rawDir = Directory('build/doc_raw')..createSync(recursive: true);

    late Database rawDb;
    late MomowDatabase db;
    late SharedPreferences prefs;
    late String sariId;

    await tester.runAsync(() async {
      rawDb = await databaseFactoryFfiNoIsolate.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
          onCreate: (d, v) async => MomowDatabase.createSchema(d),
        ),
      );
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({
        'momow_onboarding_completed': true,
        'momow_farmer_name': 'Pak Budi Santoso',
        'momow_farm_name': 'Peternakan Harapan Jaya',
        'momow_notifications_enabled': true,
      });
      prefs = await SharedPreferences.getInstance();
      db = MomowDatabase(injectedDatabase: rawDb);

      final media = InMemoryMediaStorageService();
      final cattleRepo = CattleRepository(db: db, mediaStorage: media);
      final examRepo = ExaminationRepository(db: db, mediaStorage: media);

      final melati = await cattleRepo.create(
        name: 'Melati',
        tagNumber: 'FH-001',
        breed: 'Friesian Holstein',
        ageMonths: 36,
        notes: 'Laktasi kedua, produksi stabil di kandang timur.',
      );
      final sari = await cattleRepo.create(
        name: 'Sari',
        tagNumber: 'FH-002',
        breed: 'Friesian Holstein',
        ageMonths: 42,
        notes: 'Perlu pemantauan rutin pada lantai kandang basah.',
      );
      final bima = await cattleRepo.create(
        name: 'Bima',
        tagNumber: 'JR-003',
        breed: 'Jersey',
        ageMonths: 28,
        notes: 'Kuku baru dirapikan bulan lalu.',
      );
      sariId = sari.id;

      await examRepo.save(
        cattleId: melati.id,
        status: ExaminationStatus.normal,
        isDemo: false,
        notes: 'Berjalan mantap dari kandang menuju area perah.',
      );
      await examRepo.save(
        cattleId: sari.id,
        status: ExaminationStatus.indication,
        isDemo: true,
        demoSampleId: '004',
        modelUsed: 'MOMOW-Ensemble',
        highlightedRegions: {CowBodyRegion.back, CowBodyRegion.hindLegs},
        notes: 'Langkah belakang terlihat sedikit tertahan pagi ini.',
      );
      await examRepo.save(
        cattleId: bima.id,
        status: ExaminationStatus.normal,
        isDemo: true,
        demoSampleId: '001',
        modelUsed: 'MOMOW-Ensemble',
        notes: 'Gerakan seimbang dan aktif.',
      );
    });
    addTearDown(() async => rawDb.close());

    final captureKey = GlobalKey();

    Future<void> capture(
      String filename,
      Widget child, {
      int settleMs = 300,
      void Function(ProviderContainer container)? setupSession,
      Future<void> Function()? afterPump,
    }) async {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          momowDatabaseProvider.overrideWithValue(db),
          mediaStorageProvider.overrideWithValue(InMemoryMediaStorageService()),
          inferenceEngineProvider.overrideWithValue(_DocInferenceEngine()),
        ],
      );
      setupSession?.call(container);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                padding: EdgeInsets.only(top: 44, bottom: 24),
                viewPadding: EdgeInsets.only(top: 44, bottom: 24),
              ),
              child: MaterialApp(
                key: ValueKey(filename),
                debugShowCheckedModeBanner: false,
                theme: MomowTheme.light,
                home: child,
              ),
            ),
          ),
        ),
      );

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();
      await tester.pump(Duration(milliseconds: settleMs));
      if (afterPump != null) {
        await afterPump();
      }
      await tester.pump();

      await tester.runAsync(() async {
        final boundary = captureKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 3.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File('${rawDir.path}/$filename')
            .writeAsBytesSync(byteData!.buffer.asUint8List());
      });

      container.dispose();
    }

    Widget withBottomNav(Widget body, int tab) => Scaffold(
          backgroundColor: MomowColors.milkWhite,
          body: body,
          bottomNavigationBar: MomowBottomNav(
            currentIndex: tab,
            onSelectTab: (_) {},
            onExaminePressed: () {},
          ),
        );

    // 01 Splash
    await capture(
      '01_splash_screen.png',
      const SplashScreen(autoNavigateDelay: Duration(hours: 1)),
      settleMs: 900,
    );

    // 02a-c Onboarding (3 pages)
    await capture('02a_onboarding_1.png', const OnboardingScreen());
    await capture(
      '02b_onboarding_2.png',
      const OnboardingScreen(),
      afterPump: () async {
        await tester.tap(find.text('Lanjut'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Cukup rekam langkah sapimu.'), findsOneWidget);
      },
    );
    await capture(
      '02c_onboarding_3.png',
      const OnboardingScreen(),
      afterPump: () async {
        await tester.tap(find.text('Lanjut'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text('Lanjut'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Mulai Sekarang'), findsOneWidget);
      },
    );

    // 03 Home
    await capture(
      '03_beranda_home.png',
      withBottomNav(const HomeScreen(), 0),
      settleMs: 350,
    );

    // 04a Livestock List
    await capture(
      '04a_daftar_ternak.png',
      withBottomNav(const CattleListScreen(), 1),
      settleMs: 350,
    );

    // 04b Add Cow Form
    await capture('04b_tambah_ternak.png', const CattleFormScreen());

    // 05 Select Cattle
    await capture('05_pilih_sapi.png', const SelectCattleScreen());

    // 06 Recording Guide
    await capture('06_panduan_rekam.png', const RecordingGuideScreen());

    // 07a Camera Examination (with simulated farm pasture viewfinder backdrop)
    await capture(
      '07a_kamera_pemeriksaan.png',
      CameraExaminationScreen(
        previewOverride: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9AC6E6), Color(0xFF83B97A), Color(0xFF567D4F)],
            ),
          ),
          child: const Center(
            child: MomoMascot(
              expression: MomoExpression.walkingHappily,
              size: 190,
              walkCycle: 0.25,
            ),
          ),
        ),
      ),
    );

    // 07b Mode Demonstrasi bottom sheet
    await capture(
      '07b_mode_demonstrasi.png',
      CameraExaminationScreen(
        previewOverride: Container(color: const Color(0xFF3E5A47)),
      ),
      afterPump: () async {
        await tester.tap(find.text('Demo'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      },
    );

    // 08 Processing
    await capture(
      '08_memproses_pemeriksaan.png',
      const ProcessingScreen(
        previewStage: ScreeningProgressStage.observingGait,
      ),
      settleMs: 450,
    );

    // 09a Examination Result — Normal
    await capture(
      '09a_hasil_normal.png',
      const ExaminationResultScreen(),
      setupSession: (c) {
        c.read(screeningSessionProvider.notifier).setEvaluationResult(
              const ScreeningEvaluationResult(
                outcome: ScreeningOutcomeType.normal,
                isDemo: true,
                demoSampleId: '001',
                modelUsed: 'MOMOW-Ensemble',
              ),
            );
      },
    );

    // 09b Examination Result — Indication + Anatomy Diagram
    await capture(
      '09b_hasil_indikasi.png',
      const ExaminationResultScreen(),
      setupSession: (c) {
        c.read(screeningSessionProvider.notifier).setEvaluationResult(
              const ScreeningEvaluationResult(
                outcome: ScreeningOutcomeType.indication,
                isDemo: true,
                demoSampleId: '004',
                modelUsed: 'MOMOW-Ensemble',
                highlightedRegions: {
                  CowBodyRegion.back,
                  CowBodyRegion.hindLegs,
                },
              ),
            );
      },
    );

    // 10 Examination History
    await capture(
      '10_riwayat_pemeriksaan.png',
      withBottomNav(const HistoryScreen(), 2),
      settleMs: 350,
    );

    // 11 Cattle Health Profile
    await capture(
      '11_profil_kesehatan_sapi.png',
      CattleProfileScreen(cattleId: sariId),
      settleMs: 350,
    );

    // 12a MooCare Education List
    await capture('12a_edukasi_moocare.png', const EducationScreen());

    // 12b MooCare Article Detail
    await capture(
      '12b_detail_artikel_moocare.png',
      EducationDetailScreen(articleId: mooCareArticles.first.id),
    );

    // 13 Profile & Settings
    await capture(
      '13_profil_pengaturan.png',
      withBottomNav(const ProfileScreen(), 3),
      settleMs: 350,
    );
  });
}
