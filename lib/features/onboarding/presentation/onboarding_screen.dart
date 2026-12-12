import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';

/// Screen 02 — Friendly 3-page Onboarding with skip option.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardingSlide(
      headline: 'Kenali kesehatan sapi lebih awal.',
      description:
          'Perubahan kecil pada cara berjalan sering muncul lebih dulu sebelum keluhan terlihat berat.',
      cardColor: MomowColors.freshLimeSoft,
      badgeColor: MomowColors.freshLime,
      expression: MomoExpression.welcoming,
      badgeText: 'Deteksi Dini',
      badgeIcon: Icons.favorite_rounded,
    ),
    _OnboardingSlide(
      headline: 'Cukup rekam langkah sapimu.',
      description:
          'Rekam dari samping selama beberapa detik atau coba sampel langkah yang tersedia untuk melihat hasil skrining.',
      cardColor: MomowColors.skyBlueSoft,
      badgeColor: MomowColors.skyBlue,
      expression: MomoExpression.providingGuidance,
      badgeText: 'Mudah Digunakan',
      badgeIcon: Icons.videocam_rounded,
    ),
    _OnboardingSlide(
      headline: 'Rawat lebih cepat, ternak lebih sehat.',
      description:
          'Simpan catatan kesehatan tiap sapi agar peternak dan petugas kesehatan hewan lebih mudah memantau.',
      cardColor: MomowColors.sunnyYellowSoft,
      badgeColor: MomowColors.sunnyYellow,
      expression: MomoExpression.celebrating,
      badgeText: 'Siap Mendampingi',
      badgeIcon: Icons.verified_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(farmerProfileProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Lewati'),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = _pages[index];
                    return LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: constraints.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 28,
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: slide.cardColor,
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: slide.badgeColor,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            slide.badgeIcon,
                                            size: 18,
                                            color: MomowColors.darkForest,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            slide.badgeText,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelLarge,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    MomoMascot(
                                      expression: slide.expression,
                                      size: 175,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                slide.headline,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                slide.description,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: MomowColors.secondaryText),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 10,
                    width: active ? 28 : 10,
                    decoration: BoxDecoration(
                      color: active
                          ? MomowColors.meadowGreen
                          : MomowColors.outlineSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              MomowPrimaryButton(
                label: isLast ? 'Mulai Sekarang' : 'Lanjut',
                icon: isLast
                    ? Icons.arrow_forward_rounded
                    : Icons.navigate_next_rounded,
                onPressed: () {
                  if (isLast) {
                    _finish();
                  } else {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.headline,
    required this.description,
    required this.cardColor,
    required this.badgeColor,
    required this.expression,
    required this.badgeText,
    required this.badgeIcon,
  });

  final String headline;
  final String description;
  final Color cardColor;
  final Color badgeColor;
  final MomoExpression expression;
  final String badgeText;
  final IconData badgeIcon;
}
