import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/farm_illustrations.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../../history/domain/examination_record.dart';
import '../domain/bovine_video_pipeline.dart';

/// Screen 09 — Friendly, accessible screening results (also used for saved history details).
class ExaminationResultScreen extends ConsumerStatefulWidget {
  const ExaminationResultScreen({
    super.key,
    this.savedRecordId,
  });

  final String? savedRecordId;

  @override
  ConsumerState<ExaminationResultScreen> createState() =>
      _ExaminationResultScreenState();
}

class _ExaminationResultScreenState
    extends ConsumerState<ExaminationResultScreen> {
  final _notesCtrl = TextEditingController();
  bool _saving = false;
  bool _savedOnce = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.savedRecordId != null) {
      final savedAsync =
          ref.watch(examinationDetailProvider(widget.savedRecordId!));
      return savedAsync.when(
        data: (item) {
          if (item == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Detail Pemeriksaan')),
              body: const Center(child: Text('Catatan pemeriksaan tidak ditemukan.')),
            );
          }
          return _buildContent(
            context,
            status: item.record.status,
            isDemo: item.record.isDemo,
            highlightedRegions: item.record.highlightedRegions,
            cattleName: item.cattleName,
            cattleTag: item.cattleTagNumber,
            examinedAt: item.record.examinedAt,
            existingNotes: item.record.notes,
            isViewingSaved: true,
          );
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => Scaffold(
          appBar: AppBar(title: const Text('Detail Pemeriksaan')),
          body: const Center(child: Text('Gagal memuat detail pemeriksaan.')),
        ),
      );
    }

    final session = ref.watch(screeningSessionProvider);
    final result = session.latestResult;
    if (result == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hasil Pemeriksaan')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyStateView(
              title: 'Belum Ada Hasil Pemeriksaan',
              message: 'Silakan mulai pemeriksaan sapi terlebih dahulu.',
              onAction: () => context.go('/home'),
              actionLabel: 'Kembali ke Beranda',
            ),
          ),
        ),
      );
    }

    final status = switch (result.outcome) {
      ScreeningOutcomeType.normal => ExaminationStatus.normal,
      ScreeningOutcomeType.indication => ExaminationStatus.indication,
      _ => ExaminationStatus.retakeNeeded,
    };

    return _buildContent(
      context,
      status: status,
      isDemo: result.isDemo,
      demoSampleId: result.demoSampleId,
      modelUsed: result.modelUsed,
      videoPath: result.videoPath,
      highlightedRegions: result.highlightedRegions,
      cattleName: session.selectedCattle?.name ?? 'Sapi Demonstrasi',
      cattleTag: session.selectedCattle?.tagNumber ?? '-',
      cattleId: session.selectedCattle?.id,
      examinedAt: DateTime.now(),
      customMessage: result.message,
      isViewingSaved: false,
      alreadySavedId: session.savedExaminationId,
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required ExaminationStatus status,
    required bool isDemo,
    String? demoSampleId,
    String? modelUsed,
    String? videoPath,
    required Set<CowBodyRegion> highlightedRegions,
    required String cattleName,
    required String cattleTag,
    String? cattleId,
    required DateTime examinedAt,
    String? existingNotes,
    String? customMessage,
    required bool isViewingSaved,
    String? alreadySavedId,
  }) {
    final (Color bg, MomoExpression expr, String subtitle) = switch (status) {
      ExaminationStatus.normal => (
          MomowColors.normalGreenBg,
          MomoExpression.celebrating,
          'Pola langkah sapi terlihat seimbang dan teratur.',
        ),
      ExaminationStatus.indication => (
          MomowColors.concernCoralBg,
          MomoExpression.gentleConcern,
          'Gerakan sapi menunjukkan pola yang perlu diperiksa lebih lanjut.',
        ),
      ExaminationStatus.retakeNeeded => (
          MomowColors.attentionAmberBg,
          MomoExpression.encouraging,
          customMessage ??
              'Kualitas rekaman belum cukup jelas. Silakan rekam ulang dari arah samping.',
        ),
    };

    final isSaved = isViewingSaved || _savedOnce || alreadySavedId != null;

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(
        title: Text(isViewingSaved ? 'Detail Pemeriksaan' : 'Hasil Pemeriksaan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDemo)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: StatusBadge(
                    label: 'Mode Demonstrasi — Data Gerakan Riset',
                    tone: StatusTone.info,
                    icon: Icons.science_rounded,
                  ),
                ),
              // Main Result Card
              MomowCard(
                color: bg,
                borderColor: Colors.transparent,
                radius: 28,
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    MomoMascot(expression: expr, size: 128),
                    const SizedBox(height: 14),
                    StatusBadge(
                      label: status.shortLabel,
                      tone: status.tone,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      status.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$cattleName ($cattleTag) • ${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(examinedAt)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: MomowColors.darkForest,
                          ),
                    ),
                  ],
                ),
              ),
              if (status == ExaminationStatus.indication &&
                  highlightedRegions.isNotEmpty) ...[
                const SizedBox(height: 18),
                const SectionHeader(title: 'Bagian Gerak yang Perlu Diamati'),
                const SizedBox(height: 10),
                CowAnatomyIllustration(highlightedRegions: highlightedRegions),
                const SizedBox(height: 10),
                ...highlightedRegions.map(
                  (region) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MomowCard(
                      color: Colors.white,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: MomowColors.concernCoralBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.adjust_rounded,
                              color: MomowColors.concernCoral,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  region.indonesianTitle,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  region.indonesianHint,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const SectionHeader(title: 'Langkah Selanjutnya'),
              const SizedBox(height: 10),
              MomowCard(
                color: Colors.white,
                child: Column(
                  children: const [
                    _ActionStepRow(
                      icon: Icons.visibility_rounded,
                      color: MomowColors.sunnyYellowSoft,
                      text: 'Amati kembali cara berjalan sapi.',
                    ),
                    Divider(height: 20),
                    _ActionStepRow(
                      icon: Icons.cleaning_services_rounded,
                      color: MomowColors.freshLimeSoft,
                      text: 'Periksa kondisi lantai dan kebersihan kandang.',
                    ),
                    Divider(height: 20),
                    _ActionStepRow(
                      icon: Icons.local_hospital_rounded,
                      color: MomowColors.skyBlueSoft,
                      text: 'Hubungi petugas kesehatan hewan apabila diperlukan.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Mandatory safety disclaimer
              MomowCard(
                color: MomowColors.infoBlueBg,
                borderColor: MomowColors.skyBlue,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_rounded,
                      color: MomowColors.infoBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Hasil MOMOW merupakan skrining awal, bukan diagnosis dokter hewan.',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: MomowColors.infoBlue,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isViewingSaved) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan tambahan (opsional)',
                    hintText: 'Contoh: Sapi terlihat agak lambat keluar kandang',
                  ),
                ),
              ] else if (existingNotes != null && existingNotes.isNotEmpty) ...[
                const SizedBox(height: 16),
                MomowCard(
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan Pemeriksaan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        existingNotes,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (!isViewingSaved)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MomowPrimaryButton(
                    label: isSaved ? 'Hasil Tersimpan' : 'Simpan Hasil',
                    icon: isSaved ? Icons.check_rounded : Icons.save_rounded,
                    isLoading: _saving,
                    onPressed: isSaved
                        ? null
                        : () => _saveResult(
                              cattleId: cattleId,
                              status: status,
                              isDemo: isDemo,
                              demoSampleId: demoSampleId,
                              modelUsed: modelUsed,
                              videoPath: videoPath,
                              highlightedRegions: highlightedRegions,
                            ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: MomowSecondaryButton(
                      label: 'Periksa Ulang',
                      icon: Icons.replay_rounded,
                      onPressed: () => context.push('/examine/select'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MomowSecondaryButton(
                      label: 'Bagikan Hasil',
                      icon: Icons.share_rounded,
                      backgroundColor: MomowColors.sunnyYellowSoft,
                      onPressed: () {
                        final shareText =
                            'Laporan Skrining MOMOW\n'
                            'Sapi: $cattleName ($cattleTag)\n'
                            'Status: ${status.title}\n'
                            'Tanggal: ${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(examinedAt)}\n'
                            '${isDemo ? "(Data Mode Demonstrasi)\n" : ""}'
                            'Catatan: Hasil MOMOW merupakan skrining awal, bukan diagnosis dokter hewan.';
                        SharePlus.instance.share(ShareParams(text: shareText));
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveResult({
    required String? cattleId,
    required ExaminationStatus status,
    required bool isDemo,
    String? demoSampleId,
    String? modelUsed,
    String? videoPath,
    required Set<CowBodyRegion> highlightedRegions,
  }) async {
    setState(() => _saving = true);
    try {
      var targetCattleId = cattleId;
      if (targetCattleId == null) {
        // Ensure demo screening has a local cow entry if user jumped straight to demo
        final existing = await ref.read(allCattleProvider.future);
        if (existing.isNotEmpty) {
          targetCattleId = existing.first.cattle.id;
        } else {
          final created = await ref.read(cattleRepositoryProvider).create(
                name: 'Sapi Contoh',
                tagNumber: 'DEMO-01',
                breed: 'Friesian Holstein',
              );
          targetCattleId = created.id;
        }
      }

      final record = await ref.read(examinationRepositoryProvider).save(
            cattleId: targetCattleId,
            status: status,
            isDemo: isDemo,
            demoSampleId: demoSampleId,
            modelUsed: modelUsed,
            sourceVideoPath: videoPath,
            highlightedRegions: highlightedRegions,
            notes: _notesCtrl.text,
          );

      ref.read(screeningSessionProvider.notifier).markSaved(record.id);
      ref.invalidate(cattleListProvider);
      ref.invalidate(allCattleProvider);
      ref.invalidate(examinationHistoryProvider);
      ref.invalidate(herdSummaryProvider);
      ref.invalidate(cattleExaminationsProvider(targetCattleId));

      if (!mounted) return;
      setState(() => _savedOnce = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hasil pemeriksaan disimpan ke riwayat.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _ActionStepRow extends StatelessWidget {
  const _ActionStepRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 20, color: MomowColors.darkForest),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}
