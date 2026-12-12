import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import 'cattle_avatar.dart';

/// Screen 11 — Individual Cattle Health Profile & visual screening progression.
class CattleProfileScreen extends ConsumerWidget {
  const CattleProfileScreen({super.key, required this.cattleId});

  final String cattleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cowAsync = ref.watch(cattleDetailProvider(cattleId));
    final examsAsync = ref.watch(cattleExaminationsProvider(cattleId));

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(
        title: const Text('Profil Kesehatan Sapi'),
        actions: [
          IconButton(
            tooltip: 'Ubah data sapi',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => context.push('/cattle/$cattleId/edit'),
          ),
        ],
      ),
      body: cowAsync.when(
        data: (cow) {
          if (cow == null) {
            return const Center(
              child: Text('Data sapi tidak ditemukan.'),
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MomowCard(
                    color: MomowColors.freshLimeSoft,
                    borderColor: Colors.transparent,
                    child: Row(
                      children: [
                        CattleAvatar(
                          name: cow.name,
                          photoPath: cow.photoPath,
                          size: 76,
                          radius: 24,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cow.name,
                                style:
                                    Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'ID: ${cow.tagNumber} • ${cow.breed}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: MomowColors.darkForest),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                cow.formattedAge,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  MomowPrimaryButton(
                    label: 'Periksa Sapi Ini',
                    icon: Icons.videocam_rounded,
                    onPressed: () {
                      ref
                          .read(screeningSessionProvider.notifier)
                          .selectCattle(cow);
                      context.push('/examine/guide');
                    },
                  ),
                  if (cow.notes != null && cow.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    MomowCard(
                      color: Colors.white,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catatan Sapi',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cow.notes!,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Perkembangan Pemeriksaan'),
                  const SizedBox(height: 10),
                  examsAsync.when(
                    data: (exams) {
                      if (exams.isEmpty) {
                        return const EmptyStateView(
                          title: 'Belum Ada Pemeriksaan',
                          message:
                              'Lakukan pemeriksaan pertama untuk melihat perkembangan langkah sapi ini.',
                          expression: MomoExpression.encouraging,
                          backgroundColor: MomowColors.skyBlueSoft,
                        );
                      }

                      final chronological = exams.reversed.take(8).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Simple visual step progression strip (no complex scientific charts)
                          MomowCard(
                            color: Colors.white,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ringkasan Perubahan Terakhir',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: chronological.map((item) {
                                    final st = item.record.status;
                                    final dateStr = DateFormat('d MMM', 'id_ID')
                                        .format(item.record.examinedAt);
                                    return Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        StatusBadge(
                                          compact: true,
                                          label: st.shortLabel,
                                          tone: st.tone,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          dateStr,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium,
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const SectionHeader(title: 'Riwayat Lengkap'),
                          const SizedBox(height: 8),
                          ...exams.map((item) {
                            final rec = item.record;
                            final dateLabel = DateFormat(
                              'd MMM yyyy, HH:mm',
                              'id_ID',
                            ).format(rec.examinedAt);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: MomowCard(
                                onTap: () => context.push('/history/${rec.id}'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            dateLabel,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium,
                                          ),
                                        ),
                                        if (rec.isDemo)
                                          const StatusBadge(
                                            compact: true,
                                            label: 'Mode Demonstrasi',
                                            tone: StatusTone.info,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    StatusBadge(
                                      label: rec.status.title,
                                      tone: rec.status.tone,
                                    ),
                                    if (rec.notes != null &&
                                        rec.notes!.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        rec.notes!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                                color: MomowColors.darkForest),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Text('Gagal memuat riwayat.'),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Gagal memuat profil sapi.')),
      ),
    );
  }
}
