import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../domain/bovine_video_pipeline.dart';

/// Screen 08 — Honest real-stage processing screen with animated walking Momo.
class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({super.key, this.previewStage});

  /// Optional fixed stage used for static preview or documentation screenshots.
  final ScreeningProgressStage? previewStage;

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _walkController;
  ScreeningProgressStage _stage = ScreeningProgressStage.checkingQuality;
  ScreeningEvaluationResult? _blockingResult;

  @override
  void initState() {
    super.initState();
    _walkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    if (widget.previewStage != null) {
      _stage = widget.previewStage!;
    } else {
      Future.microtask(_runPipeline);
    }
  }

  @override
  void dispose() {
    _walkController.dispose();
    super.dispose();
  }

  Future<void> _runPipeline() async {
    final session = ref.read(screeningSessionProvider);
    final profile = ref.read(farmerProfileProvider);
    final orchestrator = ref.read(screeningOrchestratorProvider);

    final ScreeningEvaluationResult result;
    if (session.selectedDemoSample != null) {
      result = await orchestrator.evaluateDemoSample(
        sample: session.selectedDemoSample!,
        modelMode: profile.selectedModelMode,
        onStage: (s) {
          if (mounted) setState(() => _stage = s);
        },
      );
    } else if (session.recordedVideoPath != null) {
      result = await orchestrator.evaluateRawVideo(
        videoPath: session.recordedVideoPath!,
        duration: session.recordedDuration,
        modelMode: profile.selectedModelMode,
        onStage: (s) {
          if (mounted) setState(() => _stage = s);
        },
      );
    } else {
      result = const ScreeningEvaluationResult(
        outcome: ScreeningOutcomeType.retakeNeeded,
        isDemo: false,
        message: 'Belum ada rekaman langkah yang dipilih untuk diperiksa.',
      );
    }

    if (!mounted) return;

    if (result.outcome == ScreeningOutcomeType.poseUnavailable ||
        result.outcome == ScreeningOutcomeType.modelUnavailable) {
      setState(() => _blockingResult = result);
      return;
    }

    ref.read(screeningSessionProvider.notifier).setEvaluationResult(result);
    context.pushReplacement('/examine/result');
  }

  @override
  Widget build(BuildContext context) {
    final blocker = _blockingResult;

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(
        title: Text(blocker == null ? 'Memproses Pemeriksaan' : 'Informasi Pemeriksaan'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: blocker != null
                ? _buildHonestUnavailableView(blocker)
                : _buildRunningView(),
          ),
        ),
      ),
    );
  }

  Widget _buildRunningView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          decoration: BoxDecoration(
            color: MomowColors.freshLimeSoft,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _walkController,
                builder: (context, _) => MomoMascot(
                  expression: MomoExpression.walkingHappily,
                  size: 160,
                  walkCycle: _walkController.value,
                ),
              ),
              const SizedBox(height: 16),
              const LinearProgressIndicator(
                color: MomowColors.meadowGreen,
                backgroundColor: Colors.white,
                minHeight: 8,
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _stage.message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Mohon tunggu sebentar, MOMOW sedang membaca pola langkah sapi.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildHonestUnavailableView(ScreeningEvaluationResult blocker) {
    final isPose = blocker.outcome == ScreeningOutcomeType.poseUnavailable;
    return MomowCard(
      color: MomowColors.skyBlueSoft,
      borderColor: MomowColors.skyBlue,
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MomoMascot(
            expression: MomoExpression.thinking,
            size: 120,
          ),
          const SizedBox(height: 12),
          StatusBadge(
            label: isPose
                ? 'Analisis Video Langsung Belum Aktif'
                : 'Sistem Analisis Belum Siap',
            tone: StatusTone.info,
          ),
          const SizedBox(height: 14),
          Text(
            blocker.message ??
                'Pemeriksaan otomatis belum tersedia pada perangkat ini.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          MomowPrimaryButton(
            label: 'Coba Mode Demonstrasi',
            icon: Icons.play_circle_filled_rounded,
            onPressed: () async {
              final samples = await ref.read(demoSamplesProvider.future);
              if (!mounted || samples.isEmpty) return;
              ref.read(screeningSessionProvider.notifier).setDemoInput(samples.first);
              setState(() {
                _blockingResult = null;
                _stage = ScreeningProgressStage.checkingQuality;
              });
              _runPipeline();
            },
          ),
          const SizedBox(height: 10),
          MomowSecondaryButton(
            label: 'Kembali ke Kamera',
            icon: Icons.arrow_back_rounded,
            onPressed: () => context.pushReplacement('/examine/camera'),
          ),
        ],
      ),
    );
  }
}
