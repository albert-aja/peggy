import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class PeppermintShrimpCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_peppermint_shrimp');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Backward tail kick pulses
    final burst = sin(animTime * 3.5) < -0.7 ? 1.4 : 0.85;
    return baseSpeed * burst;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.0) * 0.18;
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

    // --- 1. Long Curved Translucent Antennae ---
    final antPath = Path()
      ..moveTo(center.dx + 16, center.dy - 6)
      ..cubicTo(center.dx + 35, center.dy - 20 + antSway * 8, center.dx + 55, center.dy - 24 + antSway * 12, center.dx + 70, center.dy - 18 + antSway * 15);
    canvas.drawPath(
      antPath,
      Paint()
        ..color = const Color(0xFFFFCDD2)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );

    // --- 2. Translucent Humped Abdomen Tail Fan ---
    final tailPath = Path()
      ..moveTo(center.dx - 18, center.dy)
      ..lineTo(-26, -6)
      ..lineTo(-30, 0)
      ..lineTo(-26, 6)
      ..close();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFF8A80).withAlpha(190));
    canvas.restore();

    // --- 3. Curved Segmented Shrimp Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 16, center.dy - 3) // Rostrum
      ..lineTo(center.dx + 6, center.dy - 9)
      ..cubicTo(center.dx - 4, center.dy - 14, center.dx - 12, center.dy - 8, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 12, center.dy + 8, center.dx - 4, center.dy + 6, center.dx + 4, center.dy + 2)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFFFFCDD2).withAlpha(220),
        const Color(0xFFFF8A80).withAlpha(200),
        const Color(0xFFF48FB1).withAlpha(180),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Candy-cane crimson stripes
    final stripePaint = Paint()
      ..color = const Color(0xFFD50000).withAlpha(220)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(center.dx + 8, center.dy - 7), Offset(center.dx + 4, center.dy + 2), stripePaint);
    canvas.drawLine(Offset(center.dx + 1, center.dy - 11), Offset(center.dx - 3, center.dy + 5), stripePaint);
    canvas.drawLine(Offset(center.dx - 6, center.dy - 12), Offset(center.dx - 10, center.dy + 4), stripePaint);
    canvas.drawLine(Offset(center.dx - 13, center.dy - 8), Offset(center.dx - 16, center.dy + 2), stripePaint);

    // Walking legs & swimmerets
    final legPaint = Paint()
      ..color = const Color(0xFFFFCDD2)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 3; i++) {
      final lx = center.dx - 2 + i * 5.0;
      canvas.drawLine(Offset(lx, center.dy + 2), Offset(lx - 2, center.dy + 11), legPaint);
    }

    // Black stalk eye
    canvas.drawCircle(Offset(center.dx + 12, center.dy - 5), 1.8, Paint()..color = Colors.black);

    canvas.restore();
  }
}
