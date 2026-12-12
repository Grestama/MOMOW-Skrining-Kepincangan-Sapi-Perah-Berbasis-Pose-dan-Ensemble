import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momo_mascot.dart';
import '../../../core/widgets/momow_components.dart';
import '../data/moocare_articles.dart';

/// Screen 12 — MooCare Education hub (100% offline accessible).
class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(title: const Text('MooCare — Tips Merawat Sapi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            MomowCard(
              color: MomowColors.freshLimeSoft,
              borderColor: Colors.transparent,
              child: Row(
                children: [
                  const MomoMascot(
                    expression: MomoExpression.providingGuidance,
                    size: 74,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Panduan singkat merawat kaki, kuku, dan kandang sapi perah sehari-hari.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...mooCareArticles.map((article) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MomowCard(
                  color: Colors.white,
                  onTap: () => context.push('/education/${article.id}'),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: article.accentColor,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          article.icon,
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
                              article.readTimeLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: MomowColors.meadowGreen),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              article.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              article.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
