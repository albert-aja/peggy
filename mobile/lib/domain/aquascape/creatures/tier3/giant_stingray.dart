import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GiantStingrayCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_giant_stingray');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Majestic undulating glide with smooth speed fluctuations
    return baseSpeed * (1.0 + 0.18 * sin(animTime * 2.2));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 1.5) * 0.25;
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
    double animTime, {
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  }) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    canvas.save();
    if (isFacingLeft) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(item.baseScale, item.baseScale);

    final wingFlap = sin(animTime * 2.8) * 6.0;
    final tailWhip = sin(animTime * 3.5) * 0.18;

    // --- 1. Long Whip Tail with Barb ---
    final tailPath = Path()
      ..moveTo(center.dx - 30, center.dy)
      ..cubicTo(
        center.dx - 55,
        center.dy + tailWhip * 15,
        center.dx - 75,
        center.dy - tailWhip * 12,
        center.dx - 95,
        center.dy + tailWhip * 8,
      );
    final tailPaint = Paint()
      ..color = const Color(0xFF212121)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(tailPath, tailPaint);

    // Cyan glowing venom barb on tail
    final barbPos = Offset(center.dx - 60, center.dy + tailWhip * 10);
    canvas.drawCircle(barbPos, 1.8, Paint()..color = const Color(0xFF00E5FF));

    // --- 2. Broad Diamond Disc Wings ---
    final discPath = Path()
      ..moveTo(center.dx + 42, center.dy) // Snout tip
      ..quadraticBezierTo(center.dx + 18, center.dy - 32 + wingFlap, center.dx - 5, center.dy - 38 + wingFlap)
      ..quadraticBezierTo(center.dx - 24, center.dy - 35 + wingFlap, center.dx - 32, center.dy)
      ..quadraticBezierTo(center.dx - 24, center.dy + 35 - wingFlap, center.dx - 5, center.dy + 38 - wingFlap)
      ..quadraticBezierTo(center.dx + 18, center.dy + 32 - wingFlap, center.dx + 42, center.dy)
      ..close();

    final discGrad = RadialGradient(
      center: Alignment.center,
      radius: 0.85,
      colors: const [
        Color(0xFF37474F), // Slate charcoal mantle
        Color(0xFF263238),
        Color(0xFF151B1E), // Shadow rim
      ],
    ).createShader(discPath.getBounds());
    canvas.drawPath(discPath, Paint()..shader = discGrad);

    // Bioluminescent Cyan Glowing Edge Margin
    final edgeGlow = Paint()
      ..color = const Color(0xFF00E5FF).withAlpha(160)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawPath(discPath, edgeGlow);

    // --- 3. Spine Ridge & Bioluminescent Dots ---
    final spinePaint = Paint()
      ..color = const Color(0xFF00E5FF).withAlpha(190)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 6; i++) {
      final sx = center.dx - 20 + i * 8.5;
      final rad = 1.0 + (i == 3 ? 0.8 : 0.0);
      canvas.drawCircle(Offset(sx, center.dy), rad, spinePaint);
    }

    // --- 4. Eyes & Spiracles ---
    final eyeTop = Offset(center.dx + 20, center.dy - 7);
    final eyeBottom = Offset(center.dx + 20, center.dy + 7);
    final eyePaint = Paint()..color = const Color(0xFF00E5FF);
    canvas.drawCircle(eyeTop, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyeTop, 1.2, eyePaint);
    canvas.drawCircle(eyeBottom, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyeBottom, 1.2, eyePaint);

    canvas.restore();
  }
}
