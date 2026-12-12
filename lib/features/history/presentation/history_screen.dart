import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../../cattle/presentation/cattle_avatar.dart';
import '../domain/examination_record.dart';

/// Screen 10 — Clean examination timeline with cattle & status filtering.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(examinationHistoryProvider);
    final cattleAsync = ref.watch(allCattleProvider);
    final selectedCattleId = ref.watch(historyCattleFilterProvider);
    final selectedStatus = ref.watch(historyStatusFilterProvider);

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Riwayat Pemeriksaan',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    'Pantau catatan pemeriksaan seluruh sapi Anda',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            // Cattle filter dropdown
            cattleAsync.maybeWhen(
              data: (cows) {
                if (cows.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DropdownButtonFormField<String?>(
                    initialValue: selectedCattleId,
                    decoration: const InputDecoration(
                      labelText: 'Saring berdasarkan sapi',
                      prefixIcon: Icon(Icons.pets_rounded),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Semua Sapi'),
                      ),
                      ...cows.map(
                        (item) => DropdownMenuItem<String?>(
                          value: item.cattle.id,
                          child: Text(
                            '${item.cattle.name} (${item.cattle.tagNumber})',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => ref
                        .read(historyCattleFilterProvider.notifier)
                        .state = val,
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            // Status filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Semua Status'),
                    selected: selectedStatus == null,
                    onSelected: (_) => ref
                        .read(historyStatusFilterProvider.notifier)
                        .state = null,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Normal'),
                    selected: selectedStatus == ExaminationStatus.normal,
                    onSelected: (_) => ref
                        .read(historyStatusFilterProvider.notifier)
                        .state = ExaminationStatus.normal,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Ada Indikasi'),
                    selected: selectedStatus == ExaminationStatus.indication,
                    onSelected: (_) => ref
                        .read(historyStatusFilterProvider.notifier)
                        .state = ExaminationStatus.indication,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Perlu Diulang'),
                    selected: selectedStatus == ExaminationStatus.retakeNeeded,
                    onSelected: (_) => ref
                        .read(historyStatusFilterProvider.notifier)
                        .state = ExaminationStatus.retakeNeeded,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: historyAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: EmptyStateView(
                        title: 'Belum Ada Riwayat',
                        message:
                            'Hasil pemeriksaan langkah sapi yang Anda simpan akan muncul di sini.',
                        expression: MomoExpression.encouraging,
                        backgroundColor: MomowColors.lavenderSoft,
                        actionLabel: 'Periksa Sapi Sekarang',
                        onAction: () => context.push('/examine/select'),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final entry = items[index];
                      final rec = entry.record;
                      final formattedDate = DateFormat(
                        'd MMM yyyy • HH:mm',
                        'id_ID',
                      ).format(rec.examinedAt);

                      return MomowCard(
                        onTap: () => context.push('/history/${rec.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CattleAvatar(
                                  name: entry.cattleName,
                                  photoPath: entry.cattlePhotoPath,
                                  size: 54,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.cattleName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Text(
                                        formattedDate,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus catatan',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: MomowColors.secondaryText,
                                  ),
                                  onPressed: () async {
                                    final ok = await showConfirmActionDialog(
                                      context,
                                      title: 'Hapus Riwayat Ini?',
                                      message:
                                          'Catatan pemeriksaan ${entry.cattleName} pada $formattedDate akan dihapus.',
                                    );
                                    if (!ok) return;
                                    await ref
                                        .read(examinationRepositoryProvider)
                                        .delete(rec.id);
                                    ref.invalidate(examinationHistoryProvider);
                                    ref.invalidate(cattleListProvider);
                                    ref.invalidate(herdSummaryProvider);
                                    ref.invalidate(
                                      cattleExaminationsProvider(rec.cattleId),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge(
                                  compact: true,
                                  label: rec.status.title,
                                  tone: rec.status.tone,
                                ),
                                if (rec.isDemo)
                                  const StatusBadge(
                                    compact: true,
                                    label: 'Mode Demonstrasi',
                                    tone: StatusTone.info,
                                  ),
                              ],
                            ),
                            if (rec.notes != null &&
                                rec.notes!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                rec.notes!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: MomowColors.darkForest),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Center(
                  child: Text('Gagal memuat riwayat pemeriksaan.'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
