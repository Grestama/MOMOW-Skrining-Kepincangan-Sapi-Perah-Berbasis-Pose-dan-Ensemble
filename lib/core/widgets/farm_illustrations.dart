import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/momow_colors.dart';
import 'momo_mascot.dart';

/// Anatomical regions highlighted ONLY when model explanation supports them.
enum CowBodyRegion { back, frontLegs, hindLegs }

extension CowBodyRegionLabel on CowBodyRegion {
  String get indonesianTitle => switch (this) {
        CowBodyRegion.back => 'Pola gerak punggung',
        CowBodyRegion.frontLegs => 'Gerakan kaki depan',
        CowBodyRegion.hindLegs => 'Gerakan kaki belakang',
      };

  String get indonesianHint => switch (this) {
        CowBodyRegion.back =>
            'Gerakan garis punggung terlihat lebih berhati-hati saat melangkah.',
        CowBodyRegion.frontLegs =>
            'Ayunan kaki depan tampak tidak seimbang saat menapak.',
        CowBodyRegion.hindLegs =>
            'Langkah kaki belakang terlihat lebih pendek atau tertahan.',
      };
}

/// Cheerful pastel farm environment featuring Momo walking happily.
class FarmHeroIllustration extends StatefulWidget {
  const FarmHeroIllustration({super.key, this.height = 175});

  final double height;

  @override
  State<FarmHeroIllustration> createState() => _FarmHeroIllustrationState();
}

class _FarmHeroIllustrationState extends State<FarmHeroIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _FarmSceneryPainter()),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: MomoMascot(
                  expression: MomoExpression.walkingHappily,
                  size: widget.height * 0.78,
                  walkCycle: _controller.value,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FarmSceneryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky pastel
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = MomowColors.skyBlueSoft,
    );

    // Warm sun
    canvas.drawCircle(
      Offset(w * 0.85, h * 0.24),
      22,
      Paint()..color = MomowColors.sunnyYellow,
    );

    // Soft clouds
    _drawCloud(canvas, Offset(w * 0.18, h * 0.22), 1.0);
    _drawCloud(canvas, Offset(w * 0.54, h * 0.16), 0.75);

    // Distant hill
    final backHill = Path()
      ..moveTo(0, h * 0.65)
      ..quadraticBezierTo(w * 0.35, h * 0.45, w * 0.75, h * 0.62)
      ..quadraticBezierTo(w * 0.9, h * 0.68, w, h * 0.60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backHill, Paint()..color = MomowColors.freshLime);

    // Little cozy red/peach barn silhouette on left
    final barnBody = Rect.fromLTWH(w * 0.08, h * 0.44, 42, 32);
    canvas.drawRect(barnBody, Paint()..color = MomowColors.softPeach);
    final barnRoof = Path()
      ..moveTo(w * 0.08 - 5, h * 0.44)
      ..lineTo(w * 0.08 + 21, h * 0.32)
      ..lineTo(w * 0.08 + 47, h * 0.44)
      ..close();
    canvas.drawPath(barnRoof, Paint()..color = MomowColors.concernCoral.withValues(alpha: 0.8));

    // Foreground meadow
    final frontHill = Path()
      ..moveTo(0, h * 0.74)
      ..quadraticBezierTo(w * 0.5, h * 0.64, w, h * 0.76)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()..color = MomowColors.meadowGreen.withValues(alpha: 0.24),
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(center, 14 * scale, p);
    canvas.drawCircle(center + Offset(-12 * scale, 4 * scale), 10 * scale, p);
    canvas.drawCircle(center + Offset(12 * scale, 4 * scale), 10 * scale, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Visual side-by-side comparison ("Benar" vs "Kurang Tepat") for Screen 06.
class RecordingComparisonIllustration extends StatelessWidget {
  const RecordingComparisonIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ComparisonTile(
            isCorrect: true,
            title: 'Benar',
            subtitle: 'Seluruh tubuh terlihat dari samping',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ComparisonTile(
            isCorrect: false,
            title: 'Kurang Tepat',
            subtitle: 'Terlalu dekat atau dari depan',
          ),
        ),
      ],
    );
  }
}

class _ComparisonTile extends StatelessWidget {
  const _ComparisonTile({
    required this.isCorrect,
    required this.title,
    required this.subtitle,
  });

  final bool isCorrect;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final bg = isCorrect ? MomowColors.normalGreenBg : MomowColors.concernCoralBg;
    final fg = isCorrect ? MomowColors.normalGreen : MomowColors.concernCoral;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 82,
            width: double.infinity,
            child: CustomPaint(
              painter: _FramingGuidePainter(isCorrect: isCorrect),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 18,
                color: fg,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: MomowColors.darkForest,
                ),
          ),
        ],
      ),
    );
  }
}

class _FramingGuidePainter extends CustomPainter {
  _FramingGuidePainter({required this.isCorrect});

  final bool isCorrect;

  @override
  void paint(Canvas canvas, Size size) {
    final frameRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
      const Radius.circular(14),
    );
    canvas.drawRRect(frameRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      frameRect,
      Paint()
        ..color = isCorrect ? MomowColors.normalGreen : MomowColors.concernCoral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final cowPaint = Paint()..color = MomowColors.darkForest;
    if (isCorrect) {
      // Full side-view silhouette comfortably inside frame
      final cx = size.width * 0.5;
      final cy = size.height * 0.54;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx - 4, cy - 4), width: 54, height: 26),
          const Radius.circular(12),
        ),
        cowPaint,
      );
      canvas.drawCircle(Offset(cx + 28, cy - 12), 10, cowPaint);
      // 4 legs
      for (final dx in [-22.0, -12.0, 8.0, 18.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx + dx - 3, cy + 7, 5, 16),
            const Radius.circular(2.5),
          ),
          cowPaint,
        );
      }
    } else {
      // Cropped / front-only partial cow clipped inside frame
      canvas.save();
      canvas.clipRRect(frameRect);
      canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.54), 28, cowPaint);
      canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.34), 16, cowPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _FramingGuidePainter oldDelegate) =>
      oldDelegate.isCorrect != isCorrect;
}

/// Simplified side-view cow body diagram highlighting only observed anatomical focus regions.
class CowAnatomyIllustration extends StatelessWidget {
  const CowAnatomyIllustration({
    super.key,
    required this.highlightedRegions,
    this.height = 170,
  });

  final Set<CowBodyRegion> highlightedRegions;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MomowColors.milkWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MomowColors.outlineSoft),
      ),
      child: CustomPaint(
        painter: _CowAnatomyPainter(highlightedRegions: highlightedRegions),
      ),
    );
  }
}

class _CowAnatomyPainter extends CustomPainter {
  _CowAnatomyPainter({required this.highlightedRegions});

  final Set<CowBodyRegion> highlightedRegions;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 260.0, size.height / 140.0);
    canvas.save();
    canvas.translate((size.width - 260 * s) / 2, (size.height - 140 * s) / 2);
    canvas.scale(s, s);

    final baseFill = Paint()..color = const Color(0xFFEAE5D7);
    final outline = Paint()
      ..color = MomowColors.darkForest
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final highlightFill = Paint()
      ..color = MomowColors.concernCoral.withValues(alpha: 0.32);
    final highlightStroke = Paint()
      ..color = MomowColors.concernCoral
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;

    // Hind legs (left side, x ~ 64..92)
    _drawLeg(canvas, 66, 84, baseFill, outline);
    _drawLeg(canvas, 84, 84, baseFill, outline);

    // Front legs (right side, x ~ 148..174)
    _drawLeg(canvas, 148, 84, baseFill, outline);
    _drawLeg(canvas, 166, 84, baseFill, outline);

    // Body torso
    final torso = RRect.fromRectAndRadius(
      const Rect.fromLTWH(56, 36, 128, 56),
      const Radius.circular(26),
    );
    canvas.drawRRect(torso, baseFill);
    canvas.drawRRect(torso, outline);

    // Neck + Head facing right
    final head = RRect.fromRectAndRadius(
      const Rect.fromLTWH(174, 18, 42, 34),
      const Radius.circular(15),
    );
    canvas.drawRRect(head, baseFill);
    canvas.drawRRect(head, outline);
    canvas.drawCircle(const Offset(198, 30), 2.5, Paint()..color = MomowColors.darkForest);

    // Highlight overlays (ONLY for regions supported by actual analysis)
    if (highlightedRegions.contains(CowBodyRegion.back)) {
      final backRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(64, 28, 108, 22),
        const Radius.circular(11),
      );
      canvas.drawRRect(backRect, highlightFill);
      canvas.drawRRect(backRect, highlightStroke);
    }
    if (highlightedRegions.contains(CowBodyRegion.hindLegs)) {
      final hindRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(58, 80, 42, 48),
        const Radius.circular(14),
      );
      canvas.drawRRect(hindRect, highlightFill);
      canvas.drawRRect(hindRect, highlightStroke);
    }
    if (highlightedRegions.contains(CowBodyRegion.frontLegs)) {
      final frontRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(140, 80, 42, 48),
        const Radius.circular(14),
      );
      canvas.drawRRect(frontRect, highlightFill);
      canvas.drawRRect(frontRect, highlightStroke);
    }

    canvas.restore();
  }

  void _drawLeg(
    Canvas canvas,
    double x,
    double y,
    Paint fill,
    Paint outline,
  ) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, 12, 38),
      const Radius.circular(6),
    );
    canvas.drawRRect(r, fill);
    canvas.drawRRect(r, outline);
  }

  @override
  bool shouldRepaint(covariant _CowAnatomyPainter oldDelegate) =>
      oldDelegate.highlightedRegions != highlightedRegions;
}
