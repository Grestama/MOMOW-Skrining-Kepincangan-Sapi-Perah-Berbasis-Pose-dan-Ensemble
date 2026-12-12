import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/farm_illustrations.dart';
import '../../../core/widgets/momow_components.dart';

/// Screen 06 — Illustrated recording tutorial before camera capture.
class RecordingGuideScreen extends ConsumerWidget {
  const RecordingGuideScreen({super.key});

  static const _steps = [
    (
      icon: Icons.swap_horiz_rounded,
      color: MomowColors.freshLimeSoft,
      text: 'Rekam sapi dari arah samping.',
    ),
    (
      icon: Icons.crop_free_rounded,
      color: MomowColors.skyBlueSoft,
      text: 'Pastikan seluruh tubuh sapi terlihat.',
    ),
    (
      icon: Icons.directions_walk_rounded,
      color: MomowColors.sunnyYellowSoft,
      text: 'Biarkan sapi berjalan secara alami.',
    ),
    (
      icon: Icons.wb_sunny_rounded,
      color: MomowColors.softPeachSoft,
      text: 'Gunakan tempat dengan pencahayaan yang cukup.',
    ),
    (
      icon: Icons.pan_tool_rounded,
      color: MomowColors.lavenderSoft,
      text: 'Hindari menggerakkan kamera secara berlebihan.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCow = ref.watch(screeningSessionProvider).selectedCattle;

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(title: const Text('Panduan Rekam Langkah')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectedCow != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: StatusBadge(
                    label: 'Sapi dipilih: ${selectedCow.name} (${selectedCow.tagNumber})',
                    tone: StatusTone.info,
                    icon: Icons.pets_rounded,
                  ),
                ),
              const RecordingComparisonIllustration(),
              const SizedBox(height: 18),
              Text(
                'Ikuti 5 langkah mudah berikut:',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ...List.generate(_steps.length, (i) {
                final step = _steps[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MomowCard(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: step.color,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            step.icon,
                            color: MomowColors.darkForest,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            step.text,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              MomowPrimaryButton(
                label: 'Saya Siap',
                icon: Icons.videocam_rounded,
                onPressed: () => context.push('/examine/camera'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
