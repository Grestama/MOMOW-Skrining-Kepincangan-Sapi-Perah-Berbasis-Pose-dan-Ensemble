import 'package:flutter/material.dart';

import '../theme/momow_colors.dart';
import '../theme/momow_typography.dart';

/// Distinctive MOMOW brand wordmark + hoof-step emblem + tagline.
class MomowLogo extends StatelessWidget {
  const MomowLogo({
    super.key,
    this.showTagline = true,
    this.fontSize = 32,
    this.centered = true,
  });

  final bool showTagline;
  final double fontSize;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final wordmark = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: fontSize * 1.05,
          height: fontSize * 1.05,
          decoration: BoxDecoration(
            color: MomowColors.meadowGreen,
            borderRadius: BorderRadius.circular(fontSize * 0.34),
          ),
          child: CustomPaint(
            painter: _HoofPrintEmblemPainter(),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: RichText(
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: TextStyle(
                fontFamily: MomowTypography.fontFamily,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: MomowColors.darkForest,
              ),
              children: const [
                TextSpan(text: 'MO'),
                TextSpan(
                  text: 'MOW',
                  style: TextStyle(color: MomowColors.meadowGreen),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (!showTagline) return wordmark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        wordmark,
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: MomowColors.sunnyYellowSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            'Every Step Matters.',
            style: TextStyle(
              fontFamily: MomowTypography.fontFamily,
              fontSize: (fontSize * 0.4).clamp(12.0, 15.0),
              fontWeight: FontWeight.w700,
              color: MomowColors.darkForest,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _HoofPrintEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = MomowColors.freshLime;
    final dotPaint = Paint()..color = MomowColors.sunnyYellow;

    // Stylized cloven hoof step + pulse dot
    final leftClaw = Path()
      ..moveTo(w * 0.45, h * 0.24)
      ..quadraticBezierTo(w * 0.22, h * 0.42, w * 0.30, h * 0.72)
      ..quadraticBezierTo(w * 0.40, h * 0.78, w * 0.46, h * 0.62)
      ..close();

    final rightClaw = Path()
      ..moveTo(w * 0.55, h * 0.24)
      ..quadraticBezierTo(w * 0.78, h * 0.42, w * 0.70, h * 0.72)
      ..quadraticBezierTo(w * 0.60, h * 0.78, w * 0.54, h * 0.62)
      ..close();

    canvas.drawPath(leftClaw, paint);
    canvas.drawPath(rightClaw, paint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.20), w * 0.08, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
