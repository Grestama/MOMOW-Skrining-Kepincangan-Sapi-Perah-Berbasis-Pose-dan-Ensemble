import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../../history/domain/examination_record.dart';
import 'cattle_avatar.dart';

/// Screen 04 — Livestock Management with search, status filtering, edit, and delete.
class CattleListScreen extends ConsumerWidget {
  const CattleListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cattleAsync = ref.watch(cattleListProvider);
    final selectedStatus = ref.watch(cattleStatusFilterProvider);

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ternak Saya',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text(
                          'Kelola profil dan pantau status kesehatan sapi',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/cattle/add'),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Tambah'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                onChanged: (value) =>
                    ref.read(cattleSearchQueryProvider.notifier).state = value,
                decoration: const InputDecoration(
                  hintText: 'Cari nama atau nomor identitas sapi...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Semua'),
                    selected: selectedStatus == null,
                    onSelected: (_) => ref
                        .read(cattleStatusFilterProvider.notifier)
                        .state = null,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Normal'),
                    selected: selectedStatus == ExaminationStatus.normal,
                    onSelected: (_) => ref
                        .read(cattleStatusFilterProvider.notifier)
                        .state = ExaminationStatus.normal,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Ada Indikasi'),
                    selected: selectedStatus == ExaminationStatus.indication,
                    onSelected: (_) => ref
                        .read(cattleStatusFilterProvider.notifier)
                        .state = ExaminationStatus.indication,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Perlu Diulang'),
                    selected: selectedStatus == ExaminationStatus.retakeNeeded,
                    onSelected: (_) => ref
                        .read(cattleStatusFilterProvider.notifier)
                        .state = ExaminationStatus.retakeNeeded,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: cattleAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: EmptyStateView(
                        title: 'Belum Ada Data Sapi',
                        message:
                            'Tambahkan sapi pertamamu agar setiap hasil pemeriksaan tersimpan rapi.',
                        expression: MomoExpression.encouraging,
                        backgroundColor: MomowColors.skyBlueSoft,
                        actionLabel: 'Daftarkan Sapi Pertama',
                        onAction: () => context.push('/cattle/add'),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final entry = items[index];
                      final cow = entry.cattle;
                      final latest = entry.latestStatus;

                      return MomowCard(
                        onTap: () => context.push('/cattle/${cow.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CattleAvatar(
                              name: cow.name,
                              photoPath: cow.photoPath,
                              size: 64,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cow.name,
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${cow.tagNumber} • ${cow.breed}',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  StatusBadge(
                                    compact: true,
                                    label: latest?.shortLabel ??
                                        'Belum diperiksa',
                                    tone: latest?.tone ?? StatusTone.info,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded),
                              onSelected: (action) async {
                                if (action == 'edit') {
                                  context.push('/cattle/${cow.id}/edit');
                                } else if (action == 'delete') {
                                  final ok = await showConfirmActionDialog(
                                    context,
                                    title: 'Hapus Data Sapi?',
                                    message:
                                        'Data ${cow.name} beserta seluruh riwayat pemeriksaannya akan dihapus dari perangkat ini.',
                                  );
                                  if (!ok) return;
                                  await ref
                                      .read(cattleRepositoryProvider)
                                      .delete(cow.id);
                                  ref.invalidate(cattleListProvider);
                                  ref.invalidate(allCattleProvider);
                                  ref.invalidate(examinationHistoryProvider);
                                  ref.invalidate(herdSummaryProvider);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Ubah Data'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus Sapi'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Center(
                  child: Text('Gagal memuat daftar ternak.'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
