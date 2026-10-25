import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GlassShrimpCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_glass_shrimp');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    final kick = sin(animTime * 3.5) < -0.7 ? 1.4 : 0.85;
    return baseSpeed * kick;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.0) * 0.16;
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

    final antSway = sin(animTime * 3.5) * 0.12;

    // --- 1. Long Transparent Antennae ---
    final antPath = Path()
      ..moveTo(center.dx + 16, center.dy - 6)
      ..cubicTo(center.dx + 35, center.dy - 18 + antSway * 8, center.dx + 55, center.dy - 22 + antSway * 12, center.dx + 70, center.dy - 16 + antSway * 15);
    canvas.drawPath(
      antPath,
      Paint()
        ..color = const Color(0xFFE0F7FA).withAlpha(180)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke,
    );

    // --- 2. Transparent Tail Fan ---
    final tailPath = Path()
      ..moveTo(center.dx - 18, center.dy)
      ..lineTo(center.dx - 26, center.dy - 6)
      ..lineTo(center.dx - 30, center.dy)
      ..lineTo(center.dx - 26, center.dy + 6)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFE0F7FA).withAlpha(130));

    // --- 3. Glass Phantom Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 16, center.dy - 3)
      ..lineTo(center.dx + 6, center.dy - 9)
      ..cubicTo(center.dx - 4, center.dy - 14, center.dx - 12, center.dy - 8, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 12, center.dy + 8, center.dx - 4, center.dy + 6, center.dx + 4, center.dy + 2)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white.withAlpha(160),
        const Color(0xFFE0F7FA).withAlpha(120),
        const Color(0xFFB2EBF2).withAlpha(100),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Glass rim highlight
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.white.withAlpha(180)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // Internal golden digestive / liver bead
    canvas.drawCircle(Offset(center.dx + 2, center.dy - 3), 2.2, Paint()..color = const Color(0xFFFFD54F).withAlpha(200));

    // Transparent walking legs
    final legPaint = Paint()
      ..color = const Color(0xFFE0F7FA).withAlpha(180)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 3; i++) {
      final lx = center.dx - 2 + i * 5.0;
      canvas.drawLine(Offset(lx, center.dy + 2), Offset(lx - 2, center.dy + 11), legPaint);
    }

    // Black stalk eye
    canvas.drawCircle(Offset(center.dx + 12, center.dy - 5), 1.6, Paint()..color = Colors.black);

    canvas.restore();
  }
}
