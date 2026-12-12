import 'dart:io';

import '../../../core/widgets/farm_illustrations.dart';
import '../data/demo_trajectory_repository.dart';
import '../data/model_config_loader.dart';
import '../data/onnx_inference_service.dart';
import 'anatomical_region_analyzer.dart';
import 'bovine_feature_extractor.dart';

/// Real progress stages shown during Screen 08 (Processing).
enum ScreeningProgressStage {
  checkingQuality('Memeriksa kualitas rekaman...'),
  observingGait('Mengamati langkah sapi...'),
  preparingResult('Menyusun hasil pemeriksaan...');

  const ScreeningProgressStage(this.message);
  final String message;
}

/// Outcome category mapped to farmer-friendly Indonesian screen states.
enum ScreeningOutcomeType {
  normal,
  indication,
  retakeNeeded,
  poseUnavailable,
  modelUnavailable,
}

/// Validates recorded/selected video files before pose extraction.
class VideoQualityValidationResult {
  const VideoQualityValidationResult({
    required this.isValid,
    this.issueMessage,
  });

  final bool isValid;
  final String? issueMessage;
}

class VideoQualityValidator {
  const VideoQualityValidator();

  static const supportedExtensions = {'.mp4', '.mov', '.mkv', '.avi', '.3gp'};

  Future<VideoQualityValidationResult> validate(
    String filePath, {
    Duration? duration,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return const VideoQualityValidationResult(
        isValid: false,
        issueMessage: 'Berkas video tidak ditemukan. Silakan rekam ulang.',
      );
    }

    final size = await file.length();
    if (size < 1024) {
      return const VideoQualityValidationResult(
        isValid: false,
        issueMessage: 'Ukuran video terlalu kecil atau rusak. Silakan rekam ulang.',
      );
    }

    final lower = filePath.toLowerCase();
    final hasSupportedExt = supportedExtensions.any(lower.endsWith);
    if (!hasSupportedExt) {
      return const VideoQualityValidationResult(
        isValid: false,
        issueMessage: 'Format video belum didukung. Gunakan format MP4 atau MOV.',
      );
    }

    if (duration != null && duration.inSeconds > 0) {
      if (duration.inSeconds < 3) {
        return const VideoQualityValidationResult(
          isValid: false,
          issueMessage:
              'Rekaman terlalu singkat. Pastikan sapi berjalan minimal 3 detik.',
        );
      }
      if (duration.inSeconds > 90) {
        return const VideoQualityValidationResult(
          isValid: false,
          issueMessage: 'Rekaman terlalu panjang. Rekam sekitar 5–15 detik saja.',
        );
      }
    }

    return const VideoQualityValidationResult(isValid: true);
  }
}

/// Modular bovine pose estimator contract.
///
/// MUST track bovine anatomical landmarks (Hoof, Nose, HeadTop, Spine1..3) —
/// NEVER substitute human pose estimation.
abstract interface class BovinePoseEstimator {
  bool get isAvailable;
  String get unavailableMessage;
  Future<List<List<double?>>> extractTrajectories(String videoPath);
}

/// Default estimator when `model_config.json` specifies `raw_video_supported: false`.
class UnavailableBovinePoseEstimator implements BovinePoseEstimator {
  const UnavailableBovinePoseEstimator({this.rawVideoSupported = false});

  final bool rawVideoSupported;

  @override
  bool get isAvailable => rawVideoSupported;

  @override
  String get unavailableMessage =>
      'Deteksi gerakan sapi otomatis langsung dari video belum tersedia pada versi ini. '
      'Anda tetap dapat menyimpan rekaman atau mencoba Mode Demonstrasi menggunakan data gerakan riset asli.';

  @override
  Future<List<List<double?>>> extractTrajectories(String videoPath) {
    throw UnsupportedError(unavailableMessage);
  }
}

/// Complete screening output consumed by Screen 09 (Examination Results).
class ScreeningEvaluationResult {
  const ScreeningEvaluationResult({
    required this.outcome,
    required this.isDemo,
    this.demoSampleId,
    this.videoPath,
    this.highlightedRegions = const {},
    this.modelUsed,
    this.message,
  });

  final ScreeningOutcomeType outcome;
  final bool isDemo;
  final String? demoSampleId;
  final String? videoPath;
  final Set<CowBodyRegion> highlightedRegions;
  final String? modelUsed;
  final String? message;
}

/// Orchestrates video validation → bovine pose → feature extraction → ONNX inference.
class ScreeningPipelineOrchestrator {
  ScreeningPipelineOrchestrator({
    required InferenceEngine inferenceEngine,
    required DemoTrajectoryRepository demoRepository,
    BovineFeatureExtractor? featureExtractor,
    AnatomicalRegionAnalyzer? regionAnalyzer,
    VideoQualityValidator? qualityValidator,
    BovinePoseEstimator? poseEstimator,
  })  : _inferenceEngine = inferenceEngine,
        _demoRepository = demoRepository,
        _featureExtractor = featureExtractor ?? const BovineFeatureExtractor(),
        _regionAnalyzer = regionAnalyzer ?? const AnatomicalRegionAnalyzer(),
        _qualityValidator = qualityValidator ?? const VideoQualityValidator(),
        _poseEstimator =
            poseEstimator ?? const UnavailableBovinePoseEstimator();

  final InferenceEngine _inferenceEngine;
  final DemoTrajectoryRepository _demoRepository;
  final BovineFeatureExtractor _featureExtractor;
  final AnatomicalRegionAnalyzer _regionAnalyzer;
  final VideoQualityValidator _qualityValidator;
  final BovinePoseEstimator _poseEstimator;

  Future<ScreeningEvaluationResult> evaluateDemoSample({
    required DemoTrajectorySample sample,
    required ModelSelectionMode modelMode,
    void Function(ScreeningProgressStage stage)? onStage,
  }) async {
    onStage?.call(ScreeningProgressStage.checkingQuality);
    if (sample.rawCoordinates.length < 2) {
      return ScreeningEvaluationResult(
        outcome: ScreeningOutcomeType.retakeNeeded,
        isDemo: true,
        demoSampleId: sample.id,
        message: 'Data langkah tidak mencukupi untuk diperiksa.',
      );
    }

    onStage?.call(ScreeningProgressStage.observingGait);
    final availability = await _inferenceEngine.validateAndLoad();
    if (!availability.isReady) {
      return ScreeningEvaluationResult(
        outcome: ScreeningOutcomeType.modelUnavailable,
        isDemo: true,
        demoSampleId: sample.id,
        message: availability.userMessage ??
            'Model analisis tidak tersedia di perangkat.',
      );
    }

    final extracted = _featureExtractor.extractAll(sample.rawCoordinates);

    onStage?.call(ScreeningProgressStage.preparingResult);
    final inference = await _inferenceEngine.predict(
      extracted.features,
      mode: modelMode,
    );

    Set<CowBodyRegion> regions = const {};
    if (inference.hasIndication) {
      final healthyBaselines =
          await _demoRepository.loadHealthyFeatureBaselines(_featureExtractor);
      regions = _regionAnalyzer.analyzeObservedRegions(
        sampleFeatures: extracted.features,
        healthyFeatureVectors: healthyBaselines,
      );
    }

    return ScreeningEvaluationResult(
      outcome: inference.hasIndication
          ? ScreeningOutcomeType.indication
          : ScreeningOutcomeType.normal,
      isDemo: true,
      demoSampleId: sample.id,
      highlightedRegions: regions,
      modelUsed: inference.modeUsed.configKey,
    );
  }

  Future<ScreeningEvaluationResult> evaluateRawVideo({
    required String videoPath,
    Duration? duration,
    required ModelSelectionMode modelMode,
    void Function(ScreeningProgressStage stage)? onStage,
  }) async {
    onStage?.call(ScreeningProgressStage.checkingQuality);
    final quality = await _qualityValidator.validate(
      videoPath,
      duration: duration,
    );
    if (!quality.isValid) {
      return ScreeningEvaluationResult(
        outcome: ScreeningOutcomeType.retakeNeeded,
        isDemo: false,
        videoPath: videoPath,
        message: quality.issueMessage,
      );
    }

    final availability = await _inferenceEngine.validateAndLoad();
    final rawSupported = _inferenceEngine.config?.rawVideoSupported ?? false;
    if (!rawSupported || !_poseEstimator.isAvailable) {
      return ScreeningEvaluationResult(
        outcome: ScreeningOutcomeType.poseUnavailable,
        isDemo: false,
        videoPath: videoPath,
        message: _poseEstimator.unavailableMessage,
      );
    }

    if (!availability.isReady) {
      return ScreeningEvaluationResult(
        outcome: ScreeningOutcomeType.modelUnavailable,
        isDemo: false,
        videoPath: videoPath,
        message: availability.userMessage,
      );
    }

    onStage?.call(ScreeningProgressStage.observingGait);
    final trajectory = await _poseEstimator.extractTrajectories(videoPath);
    final extracted = _featureExtractor.extractAll(trajectory);

    onStage?.call(ScreeningProgressStage.preparingResult);
    final inference = await _inferenceEngine.predict(
      extracted.features,
      mode: modelMode,
    );

    Set<CowBodyRegion> regions = const {};
    if (inference.hasIndication) {
      final healthyBaselines =
          await _demoRepository.loadHealthyFeatureBaselines(_featureExtractor);
      regions = _regionAnalyzer.analyzeObservedRegions(
        sampleFeatures: extracted.features,
        healthyFeatureVectors: healthyBaselines,
      );
    }

    return ScreeningEvaluationResult(
      outcome: inference.hasIndication
          ? ScreeningOutcomeType.indication
          : ScreeningOutcomeType.normal,
      isDemo: false,
      videoPath: videoPath,
      highlightedRegions: regions,
      modelUsed: inference.modeUsed.configKey,
    );
  }
}
