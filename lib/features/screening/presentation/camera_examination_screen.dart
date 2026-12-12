import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../data/demo_trajectory_repository.dart';

/// Screen 07 — Camera Examination with video capture, gallery upload, preview & Demo Mode.
class CameraExaminationScreen extends ConsumerStatefulWidget {
  const CameraExaminationScreen({super.key, this.previewOverride});

  /// Optional preview backdrop used when rendering documentation screenshots without camera hardware.
  final Widget? previewOverride;

  @override
  ConsumerState<CameraExaminationScreen> createState() =>
      _CameraExaminationScreenState();
}

class _CameraExaminationScreenState
    extends ConsumerState<CameraExaminationScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  bool _initializingCamera = true;
  bool _permissionDenied = false;
  bool _permanentlyDenied = false;
  String? _cameraUnavailableReason;

  bool _isRecording = false;
  int _elapsedSeconds = 0;
  Timer? _recordTimer;

  String? _previewVideoPath;
  Duration? _recordedDuration;
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.previewOverride != null) {
      _initializingCamera = false;
    } else {
      _initCameraFlow();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordTimer?.cancel();
    _cameraController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cam = _cameraController;
    if (cam == null || !cam.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      cam.dispose();
      _cameraController = null;
    } else if (state == AppLifecycleState.resumed &&
        _previewVideoPath == null) {
      _initCameraFlow();
    }
  }

  Future<void> _initCameraFlow() async {
    if (!mounted) return;
    setState(() {
      _initializingCamera = true;
      _permissionDenied = false;
      _permanentlyDenied = false;
      _cameraUnavailableReason = null;
    });

    try {
      final camStatus = await Permission.camera.request();
      await Permission.microphone.request();

      if (!camStatus.isGranted) {
        if (!mounted) return;
        setState(() {
          _initializingCamera = false;
          _permissionDenied = true;
          _permanentlyDenied = camStatus.isPermanentlyDenied;
        });
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _initializingCamera = false;
          _cameraUnavailableReason =
              'Kamera tidak ditemukan pada perangkat ini. Anda tetap dapat memilih video dari galeri atau mencoba Mode Demonstrasi.';
        });
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: true,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _initializingCamera = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _initializingCamera = false;
        _cameraUnavailableReason =
            'Kamera belum siap digunakan di perangkat ini. Anda tetap dapat memilih video dari galeri atau menggunakan Mode Demonstrasi.';
      });
    }
  }

  Future<void> _toggleRecording() async {
    final cam = _cameraController;
    if (cam == null || !cam.value.isInitialized) return;

    if (_isRecording) {
      _recordTimer?.cancel();
      try {
        final file = await cam.stopVideoRecording();
        final dur = Duration(seconds: _elapsedSeconds);
        await _loadVideoPreview(file.path, duration: dur);
      } catch (_) {
        if (mounted) {
          setState(() => _isRecording = false);
        }
      }
    } else {
      try {
        await cam.startVideoRecording();
        _elapsedSeconds = 0;
        _recordTimer?.cancel();
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _elapsedSeconds++);
        });
        setState(() => _isRecording = true);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memulai rekaman. Coba ulangi sebentar lagi.'),
          ),
        );
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickVideo(source: ImageSource.gallery);
      if (picked != null) {
        await _loadVideoPreview(picked.path);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka galeri video saat ini.'),
        ),
      );
    }
  }

  Future<void> _loadVideoPreview(String path, {Duration? duration}) async {
    await _videoController?.dispose();
    VideoPlayerController? player;
    try {
      player = VideoPlayerController.file(File(path));
      await player.initialize();
      await player.setLooping(true);
      await player.play();
    } catch (_) {
      await player?.dispose();
      player = null;
    }

    if (!mounted) {
      await player?.dispose();
      return;
    }
    setState(() {
      _isRecording = false;
      _previewVideoPath = path;
      _recordedDuration = duration ?? player?.value.duration;
      _videoController = player;
    });
  }

  Future<void> _retake() async {
    await _videoController?.dispose();
    setState(() {
      _videoController = null;
      _previewVideoPath = null;
      _recordedDuration = null;
      _elapsedSeconds = 0;
    });
    if (_cameraController == null) {
      await _initCameraFlow();
    }
  }

  void _submitVideoForScreening() {
    final path = _previewVideoPath;
    if (path == null) return;
    ref.read(screeningSessionProvider.notifier).setVideoInput(
          path,
          duration: _recordedDuration,
        );
    context.pushReplacement('/examine/processing');
  }

  Future<void> _openDemoPicker() async {
    final samples = await ref.read(demoSamplesProvider.future);
    if (!mounted) return;
    final picked = await showModalBottomSheet<DemoTrajectorySample>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MomowColors.milkWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mode Demonstrasi (Data Riset)',
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Pilih salah satu rekaman gerakan sapi asli dari data riset untuk menjalankan analisis MOMOW langsung di perangkat.',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.48,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: samples.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final s = samples[idx];
                    return MomowCard(
                      color: Colors.white,
                      onTap: () => Navigator.of(ctx).pop(s),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: MomowColors.lavenderSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.play_circle_fill_rounded,
                              color: MomowColors.darkForest,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.title,
                                  style: Theme.of(ctx).textTheme.titleMedium,
                                ),
                                Text(
                                  s.subtitle,
                                  style: Theme.of(ctx).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      ref.read(screeningSessionProvider.notifier).setDemoInput(picked);
      context.pushReplacement('/examine/processing');
    }
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MomowColors.darkForest,
      appBar: AppBar(
        backgroundColor: MomowColors.darkForest,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Rekam Langkah Sapi',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openDemoPicker,
            icon: const Icon(
              Icons.science_rounded,
              color: MomowColors.sunnyYellow,
              size: 18,
            ),
            label: const Text(
              'Demo',
              style: TextStyle(color: MomowColors.sunnyYellow),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _previewVideoPath != null
            ? _buildPreviewView()
            : _buildCameraOrFallbackView(),
      ),
    );
  }

  Widget _buildCameraOrFallbackView() {
    if (_initializingCamera) {
      return const Center(
        child: CircularProgressIndicator(color: MomowColors.freshLime),
      );
    }

    if (widget.previewOverride == null &&
        (_permissionDenied || _cameraUnavailableReason != null)) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: MomowCard(
            color: MomowColors.milkWhite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MomoMascot(
                  expression: MomoExpression.providingGuidance,
                  size: 110,
                ),
                const SizedBox(height: 12),
                Text(
                  _permissionDenied
                      ? 'Izin Kamera Diperlukan'
                      : 'Kamera Tidak Tersedia',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  _permissionDenied
                      ? 'Aktifkan izin kamera untuk merekam langkah sapi, atau pilih video dari galeri maupun Mode Demonstrasi.'
                      : _cameraUnavailableReason!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                if (_permissionDenied)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MomowPrimaryButton(
                      label: _permanentlyDenied
                          ? 'Buka Pengaturan Izin'
                          : 'Izinkan Kamera',
                      icon: Icons.camera_alt_rounded,
                      onPressed: () {
                        if (_permanentlyDenied) {
                          openAppSettings();
                        } else {
                          _initCameraFlow();
                        }
                      },
                    ),
                  ),
                MomowSecondaryButton(
                  label: 'Unggah Video dari Galeri',
                  icon: Icons.video_library_rounded,
                  onPressed: _pickVideoFromGallery,
                ),
                const SizedBox(height: 10),
                MomowSecondaryButton(
                  label: 'Coba Mode Demonstrasi',
                  icon: Icons.play_circle_outline_rounded,
                  backgroundColor: MomowColors.sunnyYellowSoft,
                  onPressed: _openDemoPicker,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final cam = _cameraController;
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  widget.previewOverride ?? CameraPreview(cam!),
                  // Clean non-technical side-view framing guide
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: double.infinity,
                        height: 210,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: MomowColors.freshLime.withValues(alpha: 0.85),
                            width: 2.2,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.pets_rounded,
                            size: 46,
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    right: 14,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.58),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Text(
                          'Pastikan seluruh tubuh sapi terlihat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_isRecording)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: MomowColors.concernCoral,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.fiber_manual_record_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _formatDuration(_elapsedSeconds),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isRecording ? null : _pickVideoFromGallery,
                  icon: const Icon(Icons.video_library_rounded,
                      color: Colors.white),
                  label: const Text(
                    'Galeri',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white38),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: MomowPrimaryButton(
                  label: _isRecording ? 'Berhenti Rekam' : 'Mulai Rekam',
                  icon: _isRecording
                      ? Icons.stop_rounded
                      : Icons.fiber_manual_record_rounded,
                  backgroundColor: _isRecording
                      ? MomowColors.concernCoral
                      : MomowColors.meadowGreen,
                  onPressed: _toggleRecording,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewView() {
    final player = _videoController;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: double.infinity,
                color: Colors.black,
                child: player != null && player.value.isInitialized
                    ? Center(
                        child: AspectRatio(
                          aspectRatio: player.value.aspectRatio,
                          child: VideoPlayer(player),
                        ),
                      )
                    : const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.video_file_rounded,
                              color: MomowColors.freshLime,
                              size: 56,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Video siap diperiksa',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          MomowPrimaryButton(
            label: 'Periksa Video Ini',
            icon: Icons.check_circle_rounded,
            onPressed: _submitVideoForScreening,
          ),
          const SizedBox(height: 10),
          MomowSecondaryButton(
            label: 'Rekam Ulang',
            icon: Icons.replay_rounded,
            backgroundColor: MomowColors.milkWhite,
            onPressed: _retake,
          ),
        ],
      ),
    );
  }
}
