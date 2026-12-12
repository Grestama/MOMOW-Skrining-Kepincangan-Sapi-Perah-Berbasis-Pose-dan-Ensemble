import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/farm_illustrations.dart';
import '../../../core/widgets/momow_components.dart';
import '../../../core/widgets/momow_logo.dart';
import '../../history/domain/examination_record.dart';

/// Screen 03 — Warm, colorful farmer-first home screen.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(farmerProfileProvider);
    final summaryAsync = ref.watch(herdSummaryProvider);

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: MomowLogo(showTagline: false, fontSize: 22, centered: false),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: MomowColors.freshLimeSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.agriculture_rounded,
                          size: 16,
                          color: MomowColors.meadowGreen,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            profile.farmName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: MomowColors.darkForest,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Halo, Sahabat Peternak!',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: MomowColors.meadowGreen,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Yuk, periksa kesehatan sapimu!',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 16),
              // Hero card featuring Momo walking in cheerful farm meadow
              MomowCard(
                color: Colors.white,
                padding: const EdgeInsets.all(14),
                radius: 26,
                child: Column(
                  children: [
                    const FarmHeroIllustration(height: 170),
                    const SizedBox(height: 14),
                    MomowPrimaryButton(
                      label: 'Periksa Sapi',
                      icon: Icons.videocam_rounded,
                      onPressed: () => context.push('/examine/select'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Secondary colorful pastel action tiles
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      label: 'Tambah Ternak',
                      icon: Icons.add_circle_rounded,
                      bgColor: MomowColors.skyBlueSoft,
                      iconBg: MomowColors.skyBlue,
                      onTap: () => context.push('/cattle/add'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionTile(
                      label: 'Lihat Riwayat',
                      icon: Icons.history_rounded,
                      bgColor: MomowColors.lavenderSoft,
                      iconBg: MomowColors.lavender,
                      onTap: () => context.go('/history'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionTile(
                      label: 'Tips Merawat Sapi',
                      icon: Icons.menu_book_rounded,
                      bgColor: MomowColors.softPeachSoft,
                      iconBg: MomowColors.softPeach,
                      onTap: () => context.push('/education'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionHeader(title: 'Ringkasan Kesehatan Ternak'),
              const SizedBox(height: 10),
              summaryAsync.when(
                data: (summary) => _HerdSummaryStrip(summary: summary),
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, __) => const MomowCard(
                  child: Text('Belum bisa memuat ringkasan kandang.'),
                ),
              ),
              const SizedBox(height: 20),
              // Warm educational highlight card
              MomowCard(
                color: MomowColors.sunnyYellowSoft,
                borderColor: MomowColors.sunnyYellow,
                radius: 24,
                onTap: () => context.push('/education/tanda-kepincangan'),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: MomowColors.sunnyYellow,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.lightbulb_rounded,
                        size: 28,
                        color: MomowColors.darkForest,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tahukah Anda?',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: MomowColors.attentionAmber,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Langkah yang berbeda bisa menjadi tanda gangguan kesehatan.',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pelajari tanda awalnya →',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: MomowColors.meadowGreen,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.iconBg,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bgColor;
  final Color iconBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MomowCard(
      color: bgColor,
      borderColor: Colors.transparent,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 82),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: MomowColors.darkForest, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: MomowColors.darkForest,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HerdSummaryStrip extends StatelessWidget {
  const _HerdSummaryStrip({required this.summary});

  final HerdHealthSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCountCard(
            count: summary.totalCattle,
            label: 'Jumlah sapi',
            icon: Icons.pets_rounded,
            bg: Colors.white,
            fg: MomowColors.darkForest,
            iconBg: MomowColors.skyBlueSoft,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryCountCard(
            count: summary.normalCount,
            label: 'Tidak terdeteksi indikasi kepincangan',
            icon: Icons.check_circle_rounded,
            bg: MomowColors.normalGreenBg,
            fg: MomowColors.normalGreen,
            iconBg: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryCountCard(
            count: summary.needsCheckCount,
            label: 'Perlu diperiksa',
            icon: Icons.health_and_safety_rounded,
            bg: MomowColors.concernCoralBg,
            fg: MomowColors.concernCoral,
            iconBg: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _SummaryCountCard extends StatelessWidget {
  const _SummaryCountCard({
    required this.count,
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.iconBg,
  });

  final int count;
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MomowColors.outlineSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: fg),
          ),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: fg),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11.5,
                  color: MomowColors.darkForest,
                ),
          ),
        ],
      ),
    );
  }
}
