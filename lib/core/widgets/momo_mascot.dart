import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/momow_colors.dart';

/// All 7 emotional states of Momo, MOMOW's friendly Holstein dairy cow mascot.
enum MomoExpression {
  welcoming,
  walkingHappily,
  thinking,
  providingGuidance,
  encouraging,
  celebrating,
  gentleConcern,
}

/// Expressive, rounded custom-painted Holstein cow mascot.
class MomoMascot extends StatelessWidget {
  const MomoMascot({
    super.key,
    required this.expression,
    this.size = 140,
    this.walkCycle = 0.0,
  });

  final MomoExpression expression;
  final double size;
  final double walkCycle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MomoPainter(
          expression: expression,
          walkCycle: walkCycle,
        ),
      ),
    );
  }
}

class _MomoPainter extends CustomPainter {
  _MomoPainter({
    required this.expression,
    required this.walkCycle,
  });

  final MomoExpression expression;
  final double walkCycle;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final scale = s / 200.0;
    canvas.scale(scale, scale);

    final isWalking = expression == MomoExpression.walkingHappily;
    final stepSwing = isWalking ? math.sin(walkCycle * math.pi * 2) * 8.0 : 0.0;
    final bodyBob = isWalking ? (math.cos(walkCycle * math.pi * 4) * 2.5) : 0.0;

    final darkOutline = Paint()
      ..color = MomowColors.darkForest
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final spotPaint = Paint()..color = MomowColors.darkForest;
    final creamPaint = Paint()..color = const Color(0xFFFFFDF8);
    final muzzlePaint = Paint()..color = MomowColors.softPeach;
    final hornPaint = Paint()..color = MomowColors.sunnyYellow;
    final collarPaint = Paint()..color = MomowColors.meadowGreen;
    final bellPaint = Paint()..color = MomowColors.sunnyYellow;
    final hoofPaint = Paint()..color = const Color(0xFF42594C);
    final cheekPaint = Paint()..color = const Color(0xFFFF9E8A).withValues(alpha: 0.55);

    // Soft ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(102, 178), width: 108, height: 18),
      Paint()..color = MomowColors.darkForest.withValues(alpha: 0.08),
    );

    canvas.save();
    canvas.translate(0, bodyBob);

    // Tail
    final tailSwing = isWalking ? math.sin(walkCycle * math.pi * 2) * 5 : 0.0;
    final tailPath = Path()
      ..moveTo(46, 114)
      ..quadraticBezierTo(24, 120 + tailSwing, 26, 140 + tailSwing);
    canvas.drawPath(tailPath, darkOutline);
    canvas.drawCircle(Offset(26, 142 + tailSwing), 6.5, spotPaint);

    // Back legs
    _drawLeg(canvas, 58 - stepSwing, 134, creamPaint, hoofPaint, darkOutline);
    _drawLeg(canvas, 78 + stepSwing * 0.6, 136, creamPaint, hoofPaint, darkOutline);

    // Front legs
    _drawLeg(canvas, 114 + stepSwing, 136, creamPaint, hoofPaint, darkOutline);
    _drawLeg(canvas, 134 - stepSwing * 0.6, 134, creamPaint, hoofPaint, darkOutline);

    // Rounded Body
    final bodyRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(44, 90, 108, 60),
      const Radius.circular(30),
    );
    canvas.drawRRect(bodyRect, creamPaint);

    // Holstein body spots (clipped to body)
    canvas.save();
    canvas.clipRRect(bodyRect);
    canvas.drawOval(const Rect.fromLTWH(48, 92, 34, 28), spotPaint);
    canvas.drawOval(const Rect.fromLTWH(92, 112, 28, 22), spotPaint);
    canvas.drawOval(const Rect.fromLTWH(126, 90, 24, 24), spotPaint);
    canvas.restore();
    canvas.drawRRect(bodyRect, darkOutline);

    // Friendly green collar & little yellow bell
    final collarPath = Path()
      ..moveTo(116, 94)
      ..quadraticBezierTo(132, 114, 144, 98);
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = collarPaint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(135, 112), 6.5, bellPaint);
    canvas.drawCircle(const Offset(135, 112), 6.5, darkOutline..strokeWidth = 2.6);
    darkOutline.strokeWidth = 4.2;

    // Head group (positioned slightly right & lifted)
    canvas.save();
    final headCenter = const Offset(134, 68);
    canvas.translate(headCenter.dx, headCenter.dy);

    // Ears
    _drawEar(canvas, const Offset(-34, -14), -0.45, creamPaint, spotPaint, darkOutline);
    _drawEar(canvas, const Offset(34, -14), 0.45, creamPaint, spotPaint, darkOutline);

    // Cute rounded horns
    _drawHorn(canvas, const Offset(-20, -28), -0.3, hornPaint, darkOutline);
    _drawHorn(canvas, const Offset(20, -28), 0.3, hornPaint, darkOutline);

    // Head base
    final headRRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 0), width: 68, height: 58),
      const Radius.circular(26),
    );
    canvas.drawRRect(headRRect, creamPaint);

    // Holstein forehead patch
    canvas.save();
    canvas.clipRRect(headRRect);
    canvas.drawOval(const Rect.fromLTWH(4, -32, 34, 30), spotPaint);
    canvas.drawOval(const Rect.fromLTWH(-36, -28, 18, 20), spotPaint);
    canvas.restore();
    canvas.drawRRect(headRRect, darkOutline);

    // Rosy cheeks
    canvas.drawOval(Rect.fromCenter(center: const Offset(-22, 6), width: 11, height: 7), cheekPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(22, 6), width: 11, height: 7), cheekPaint);

    // Eyes & eyebrows per expression
    _drawEyes(canvas, expression, darkOutline);

    // Soft peach muzzle
    final muzzleRRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 17), width: 52, height: 28),
      const Radius.circular(14),
    );
    canvas.drawRRect(muzzleRRect, muzzlePaint);
    canvas.drawRRect(muzzleRRect, darkOutline..strokeWidth = 3.4);

    // Nostrils
    canvas.drawCircle(const Offset(-11, 14), 2.8, spotPaint);
    canvas.drawCircle(const Offset(11, 14), 2.8, spotPaint);

    // Mouth per expression
    _drawMouth(canvas, expression, darkOutline..strokeWidth = 3.0);

    canvas.restore(); // end head

    // Expression-specific props (speech sparkles, guidance hoof, thinking bubble, etc.)
    _drawExpressionProps(canvas, expression, darkOutline);

    canvas.restore(); // end bodyBob
    canvas.restore();
  }

  void _drawLeg(
    Canvas canvas,
    double x,
    double y,
    Paint creamPaint,
    Paint hoofPaint,
    Paint outline,
  ) {
    final legRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 7, y, 14, 36),
      const Radius.circular(7),
    );
    canvas.drawRRect(legRect, creamPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 7, y + 26, 14, 10),
        const Radius.circular(5),
      ),
      hoofPaint,
    );
    canvas.drawRRect(legRect, outline);
  }

  void _drawEar(
    Canvas canvas,
    Offset offset,
    double angle,
    Paint creamPaint,
    Paint spotPaint,
    Paint outline,
  ) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.rotate(angle);
    final ear = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 20, height: 12),
      const Radius.circular(6),
    );
    canvas.drawRRect(ear, spotPaint);
    canvas.drawRRect(ear, outline..strokeWidth = 3.2);
    canvas.restore();
  }

  void _drawHorn(
    Canvas canvas,
    Offset offset,
    double angle,
    Paint hornPaint,
    Paint outline,
  ) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.rotate(angle);
    final horn = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 10, height: 16),
      const Radius.circular(5),
    );
    canvas.drawRRect(horn, hornPaint);
    canvas.drawRRect(horn, outline..strokeWidth = 3.0);
    canvas.restore();
  }

  void _drawEyes(Canvas canvas, MomoExpression expr, Paint outline) {
    final eyePaint = Paint()..color = MomowColors.darkForest;
    final whiteEye = Paint()..color = Colors.white;

    switch (expr) {
      case MomoExpression.celebrating:
        // Happy curved eyes ^ ^
        final p = Paint()
          ..color = MomowColors.darkForest
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(-13, -3), width: 12, height: 10),
          math.pi,
          math.pi,
          false,
          p,
        );
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(13, -3), width: 12, height: 10),
          math.pi,
          math.pi,
          false,
          p,
        );
        return;

      case MomoExpression.gentleConcern:
        // Soft empathetic eyes + slanted concerned brows
        for (final dx in [-13.0, 13.0]) {
          canvas.drawCircle(Offset(dx, -2), 4.6, eyePaint);
          canvas.drawCircle(Offset(dx - 1.2, -3.4), 1.6, whiteEye);
        }
        final brow = Paint()
          ..color = MomowColors.darkForest
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(-19, -9), const Offset(-9, -12), brow);
        canvas.drawLine(const Offset(9, -12), const Offset(19, -9), brow);
        return;

      case MomoExpression.thinking:
        // Eyes looking slightly upward
        for (final dx in [-13.0, 13.0]) {
          canvas.drawCircle(Offset(dx, -3), 4.8, eyePaint);
          canvas.drawCircle(Offset(dx + 1.2, -4.5), 1.8, whiteEye);
        }
        final brow = Paint()
          ..color = MomowColors.darkForest
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(-18, -11), const Offset(-8, -12), brow);
        canvas.drawLine(const Offset(8, -14), const Offset(18, -12), brow);
        return;

      default:
        // Bright friendly round eyes with sparkle
        for (final dx in [-13.0, 13.0]) {
          canvas.drawCircle(Offset(dx, -3), 5.0, eyePaint);
          canvas.drawCircle(Offset(dx - 1.5, -4.8), 1.8, whiteEye);
        }
    }
  }

  void _drawMouth(Canvas canvas, MomoExpression expr, Paint outline) {
    final mouthPaint = Paint()
      ..color = MomowColors.darkForest
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    switch (expr) {
      case MomoExpression.gentleConcern:
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, 26), width: 14, height: 8),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          mouthPaint,
        );
      case MomoExpression.thinking:
        canvas.drawLine(const Offset(-6, 23), const Offset(6, 22), mouthPaint);
      case MomoExpression.celebrating:
        final smile = Path()
          ..moveTo(-9, 21)
          ..quadraticBezierTo(0, 29, 9, 21);
        canvas.drawPath(smile, mouthPaint);
      default:
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, 20), width: 16, height: 10),
          0.15,
          math.pi - 0.3,
          false,
          mouthPaint,
        );
    }
  }

  void _drawExpressionProps(Canvas canvas, MomoExpression expr, Paint outline) {
    switch (expr) {
      case MomoExpression.celebrating:
        // Cheerful pastel sparkles
        _drawSparkle(canvas, const Offset(38, 44), 10, MomowColors.sunnyYellow);
        _drawSparkle(canvas, const Offset(174, 34), 8, MomowColors.meadowGreen);
        _drawSparkle(canvas, const Offset(176, 84), 7, MomowColors.skyBlue);
      case MomoExpression.thinking:
        // Thought dots
        canvas.drawCircle(const Offset(172, 38), 3.5, Paint()..color = MomowColors.skyBlue);
        canvas.drawCircle(const Offset(180, 28), 5.5, Paint()..color = MomowColors.lavender);
        canvas.drawCircle(const Offset(180, 28), 5.5, outline..strokeWidth = 2.2);
      case MomoExpression.providingGuidance:
        // Small warm heart/star guidance badge
        _drawSparkle(canvas, const Offset(176, 42), 9, MomowColors.sunnyYellow);
      case MomoExpression.welcoming:
      case MomoExpression.encouraging:
        // Small leaf accent
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(174, 36), width: 12, height: 7),
          Paint()..color = MomowColors.freshLime,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(174, 36), width: 12, height: 7),
          outline..strokeWidth = 2.0,
        );
      case MomoExpression.walkingHappily:
        // Motion lines behind hooves
        final motion = Paint()
          ..color = MomowColors.meadowGreen.withValues(alpha: 0.45)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(24, 158), const Offset(36, 158), motion);
        canvas.drawLine(const Offset(18, 166), const Offset(32, 166), motion);
      case MomoExpression.gentleConcern:
        // Gentle care heart
        final heartPaint = Paint()..color = MomowColors.softPeach;
        canvas.drawCircle(const Offset(172, 38), 8, heartPaint);
        canvas.drawCircle(const Offset(172, 38), 8, outline..strokeWidth = 2.2);
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r);
    canvas.drawPath(p, Paint()..color = color);
    canvas.drawPath(
      p,
      Paint()
        ..color = MomowColors.darkForest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _MomoPainter oldDelegate) =>
      oldDelegate.expression != expression || oldDelegate.walkCycle != walkCycle;
}
