import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/cattle/data/cattle_repository.dart';
import '../../features/cattle/domain/cattle.dart';
import '../../features/history/data/examination_repository.dart';
import '../../features/history/domain/examination_record.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/profile/domain/farmer_profile.dart';
import '../../features/screening/data/demo_trajectory_repository.dart';
import '../../features/screening/data/model_config_loader.dart';
import '../../features/screening/data/onnx_inference_service.dart';
import '../../features/screening/domain/bovine_feature_extractor.dart';
import '../../features/screening/domain/bovine_video_pipeline.dart';
import '../database/momow_database.dart';
import '../storage/media_storage_service.dart';

/// Must be overridden in ProviderScope at app startup with SharedPreferences.getInstance().
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('SharedPreferences belum diinisialisasi.'),
);

final momowDatabaseProvider = Provider<MomowDatabase>((ref) {
  final db = MomowDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final mediaStorageProvider = Provider<MediaStorageService>(
  (ref) => LocalMediaStorageService(),
);

final cattleRepositoryProvider = Provider<CattleRepository>(
  (ref) => CattleRepository(
    db: ref.watch(momowDatabaseProvider),
    mediaStorage: ref.watch(mediaStorageProvider),
  ),
);

final examinationRepositoryProvider = Provider<ExaminationRepository>(
  (ref) => ExaminationRepository(
    db: ref.watch(momowDatabaseProvider),
    mediaStorage: ref.watch(mediaStorageProvider),
  ),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    prefs: ref.watch(sharedPreferencesProvider),
    db: ref.watch(momowDatabaseProvider),
    mediaStorage: ref.watch(mediaStorageProvider),
  ),
);

final inferenceEngineProvider = Provider<InferenceEngine>((ref) {
  final engine = FlutterOnnxInferenceEngine();
  ref.onDispose(() => engine.dispose());
  return engine;
});

final demoTrajectoryRepositoryProvider = Provider<DemoTrajectoryRepository>(
  (ref) => DemoTrajectoryRepository(),
);

final screeningOrchestratorProvider = Provider<ScreeningPipelineOrchestrator>(
  (ref) => ScreeningPipelineOrchestrator(
    inferenceEngine: ref.watch(inferenceEngineProvider),
    demoRepository: ref.watch(demoTrajectoryRepositoryProvider),
    featureExtractor: const BovineFeatureExtractor(),
  ),
);

// === Farmer Profile & Settings State ===
class FarmerProfileNotifier extends Notifier<FarmerProfile> {
  @override
  FarmerProfile build() {
    return ref.watch(profileRepositoryProvider).load();
  }

  Future<void> completeOnboarding() async {
    state = await ref.read(profileRepositoryProvider).completeOnboarding();
  }

  Future<void> updateProfile({
    required String farmerName,
    required String farmName,
    required bool notificationsEnabled,
    required int reminderDays,
  }) async {
    state = await ref.read(profileRepositoryProvider).saveProfile(
          state.copyWith(
            farmerName: farmerName,
            farmName: farmName,
            notificationsEnabled: notificationsEnabled,
            reminderDays: reminderDays,
          ),
        );
  }

  Future<void> updateModelMode(ModelSelectionMode mode) async {
    state = await ref.read(profileRepositoryProvider).saveProfile(
          state.copyWith(selectedModelMode: mode),
        );
  }

  Future<void> resetAllLocalData() async {
    state = await ref.read(profileRepositoryProvider).resetAllLocalData();
    ref.invalidate(cattleListProvider);
    ref.invalidate(examinationHistoryProvider);
    ref.invalidate(herdSummaryProvider);
  }
}

final farmerProfileProvider =
    NotifierProvider<FarmerProfileNotifier, FarmerProfile>(
  FarmerProfileNotifier.new,
);

// === Cattle Search & Filter ===
final cattleSearchQueryProvider = StateProvider<String>((ref) => '');
final cattleStatusFilterProvider =
    StateProvider<ExaminationStatus?>((ref) => null);

final cattleListProvider =
    FutureProvider<List<CattleWithLatestStatus>>((ref) async {
  final repo = ref.watch(cattleRepositoryProvider);
  final query = ref.watch(cattleSearchQueryProvider);
  final filter = ref.watch(cattleStatusFilterProvider);
  return repo.listCattle(query: query, statusFilter: filter);
});

final allCattleProvider = FutureProvider<List<CattleWithLatestStatus>>((ref) {
  return ref.watch(cattleRepositoryProvider).listCattle();
});

final cattleDetailProvider =
    FutureProvider.family<Cattle?, String>((ref, cattleId) {
  return ref.watch(cattleRepositoryProvider).getById(cattleId);
});

final cattleExaminationsProvider =
    FutureProvider.family<List<ExaminationWithCattle>, String>(
  (ref, cattleId) => ref
      .watch(examinationRepositoryProvider)
      .listExaminations(cattleId: cattleId),
);

// === History Search & Filter ===
final historyCattleFilterProvider = StateProvider<String?>((ref) => null);
final historyStatusFilterProvider =
    StateProvider<ExaminationStatus?>((ref) => null);

final examinationHistoryProvider =
    FutureProvider<List<ExaminationWithCattle>>((ref) {
  final repo = ref.watch(examinationRepositoryProvider);
  final cattleId = ref.watch(historyCattleFilterProvider);
  final status = ref.watch(historyStatusFilterProvider);
  return repo.listExaminations(cattleId: cattleId, statusFilter: status);
});

final examinationDetailProvider =
    FutureProvider.family<ExaminationWithCattle?, String>((ref, id) {
  return ref.watch(examinationRepositoryProvider).getById(id);
});

final herdSummaryProvider = FutureProvider<HerdHealthSummary>((ref) {
  return ref.watch(examinationRepositoryProvider).getHerdSummary();
});

final demoSamplesProvider = FutureProvider<List<DemoTrajectorySample>>((ref) {
  return ref.watch(demoTrajectoryRepositoryProvider).loadSamples();
});

// === Active Screening Flow State ===
class ScreeningSessionState {
  const ScreeningSessionState({
    this.selectedCattle,
    this.recordedVideoPath,
    this.recordedDuration,
    this.selectedDemoSample,
    this.latestResult,
    this.savedExaminationId,
  });

  final Cattle? selectedCattle;
  final String? recordedVideoPath;
  final Duration? recordedDuration;
  final DemoTrajectorySample? selectedDemoSample;
  final ScreeningEvaluationResult? latestResult;
  final String? savedExaminationId;

  bool get isDemoMode => selectedDemoSample != null;

  ScreeningSessionState copyWith({
    Cattle? selectedCattle,
    bool clearCattle = false,
    String? recordedVideoPath,
    bool clearVideo = false,
    Duration? recordedDuration,
    DemoTrajectorySample? selectedDemoSample,
    bool clearDemo = false,
    ScreeningEvaluationResult? latestResult,
    bool clearResult = false,
    String? savedExaminationId,
    bool clearSavedId = false,
  }) {
    return ScreeningSessionState(
      selectedCattle:
          clearCattle ? null : (selectedCattle ?? this.selectedCattle),
      recordedVideoPath:
          clearVideo ? null : (recordedVideoPath ?? this.recordedVideoPath),
      recordedDuration:
          clearVideo ? null : (recordedDuration ?? this.recordedDuration),
      selectedDemoSample:
          clearDemo ? null : (selectedDemoSample ?? this.selectedDemoSample),
      latestResult: clearResult ? null : (latestResult ?? this.latestResult),
      savedExaminationId:
          clearSavedId ? null : (savedExaminationId ?? this.savedExaminationId),
    );
  }
}

class ScreeningSessionNotifier extends Notifier<ScreeningSessionState> {
  @override
  ScreeningSessionState build() => const ScreeningSessionState();

  void selectCattle(Cattle cattle) {
    state = ScreeningSessionState(selectedCattle: cattle);
  }

  void setVideoInput(String videoPath, {Duration? duration}) {
    state = state.copyWith(
      recordedVideoPath: videoPath,
      recordedDuration: duration,
      clearDemo: true,
      clearResult: true,
      clearSavedId: true,
    );
  }

  void setDemoInput(DemoTrajectorySample sample) {
    state = state.copyWith(
      selectedDemoSample: sample,
      clearVideo: true,
      clearResult: true,
      clearSavedId: true,
    );
  }

  void setEvaluationResult(ScreeningEvaluationResult result) {
    state = state.copyWith(latestResult: result, clearSavedId: true);
  }

  void markSaved(String examinationId) {
    state = state.copyWith(savedExaminationId: examinationId);
  }

  void resetFlow() {
    state = const ScreeningSessionState();
  }
}

final screeningSessionProvider =
    NotifierProvider<ScreeningSessionNotifier, ScreeningSessionState>(
  ScreeningSessionNotifier.new,
);
