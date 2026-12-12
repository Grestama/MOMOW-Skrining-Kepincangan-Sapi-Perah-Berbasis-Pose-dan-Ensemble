import 'package:flutter/material.dart';

import '../../../core/theme/momow_colors.dart';
import '../../../core/widgets/momow_components.dart';
import '../data/moocare_articles.dart';

/// Screen 12 (Detail) — Friendly educational article reader.
class EducationDetailScreen extends StatelessWidget {
  const EducationDetailScreen({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context) {
    final article = mooCareArticles.firstWhere(
      (a) => a.id == articleId,
      orElse: () => mooCareArticles.first,
    );

    return Scaffold(
      backgroundColor: MomowColors.milkWhite,
      appBar: AppBar(title: const Text('Artikel MooCare')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MomowCard(
                color: article.accentColor,
                borderColor: Colors.transparent,
                radius: 26,
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        article.icon,
                        size: 30,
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
                                ?.copyWith(color: MomowColors.darkForest),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            article.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ...article.sections.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    p,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              MomowCard(
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Langkah Praktis di Kandang',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    ...article.practicalTips.map(
                      (tip) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: MomowColors.meadowGreen,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                tip,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const StatusBadge(
                label:
                    'Panduan ini bersifat edukasi umum, bukan pengganti saran dokter hewan.',
                tone: StatusTone.info,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
