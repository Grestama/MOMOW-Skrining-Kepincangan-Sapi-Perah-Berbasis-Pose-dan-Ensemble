import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../../cattle/presentation/cattle_avatar.dart';

/// Screen 05 — Visual cattle selection before starting an examination.
class SelectCattleScreen extends ConsumerWidget {
  const SelectCattleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cattleAsync = ref.watch(allCattleProvider);

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(title: const Text('Pilih Sapi')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MomowCard(
                color: MomowColors.freshLimeSoft,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const MomoMascot(
                      expression: MomoExpression.providingGuidance,
                      size: 64,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pilih sapi yang akan diperiksa, atau daftarkan sapi baru dengan cepat.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              MomowCard(
                color: MomowColors.skyBlueSoft,
                borderColor: MomowColors.skyBlue,
                onTap: () => context.push('/cattle/add?selectForScreening=true'),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: MomowColors.skyBlue,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: MomowColors.darkForest,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daftarkan Sapi Baru',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Cukup isi nama, nomor identitas, dan jenis sapi',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Daftar Sapi Terdaftar'),
              const SizedBox(height: 8),
              Expanded(
                child: cattleAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return const SingleChildScrollView(
                        padding: EdgeInsets.only(top: 8, bottom: 20),
                        child: EmptyStateView(
                          title: 'Belum Ada Sapi Terdaftar',
                          message:
                              'Tekan "Daftarkan Sapi Baru" di atas untuk memulai pemeriksaan pertama.',
                          expression: MomoExpression.encouraging,
                          backgroundColor: MomowColors.sunnyYellowSoft,
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final cow = item.cattle;
                        final latest = item.latestStatus;

                        return MomowCard(
                          onTap: () {
                            ref
                                .read(screeningSessionProvider.notifier)
                                .selectCattle(cow);
                            context.push('/examine/guide');
                          },
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CattleAvatar(
                                name: cow.name,
                                photoPath: cow.photoPath,
                                size: 58,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cow.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      '${cow.tagNumber} • ${cow.breed}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    StatusBadge(
                                      compact: true,
                                      label: latest?.shortLabel ??
                                          'Belum diperiksa',
                                      tone: latest?.tone ?? StatusTone.info,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: MomowColors.freshLimeSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: MomowColors.meadowGreen,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) =>
                      const Center(child: Text('Gagal memuat daftar sapi.')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
