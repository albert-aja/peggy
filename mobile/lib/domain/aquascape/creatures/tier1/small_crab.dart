import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SmallCrabCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_small_crab');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Quick scuttling
    return baseSpeed * (0.85 + 0.3 * sin(animTime * 5.0).abs());
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.x += sin(animTime * 3.5) * 0.18;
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

    final clawWave = sin(animTime * 4.0) * 0.15;

    // --- 1. Emerald Green Walking Legs ---
    final legPaint = Paint()
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 3; i++) {
      final lx = center.dx - 6 + i * 5.5;
      final wave = sin(animTime * 5.0 + i) * 2.0;
      // Top leg
      canvas.drawLine(Offset(lx, center.dy - 5), Offset(lx - 2, center.dy - 12 + wave), legPaint);
      canvas.drawLine(Offset(lx - 2, center.dy - 12 + wave), Offset(lx - 6, center.dy - 16 + wave), legPaint);
      // Bottom leg
      canvas.drawLine(Offset(lx, center.dy + 5), Offset(lx - 2, center.dy + 12 - wave), legPaint);
      canvas.drawLine(Offset(lx - 2, center.dy + 12 - wave), Offset(lx - 6, center.dy + 16 - wave), legPaint);
    }

    // --- 2. Rounded Emerald Green Carapace ---
    final carapaceRect = Rect.fromCenter(center: center, width: 22, height: 18);
    final carapaceGrad = RadialGradient(
      center: Alignment.center,
      radius: 0.8,
      colors: const [
        Color(0xFF66BB6A), // Bright emerald highlight
        Color(0xFF43A047),
        Color(0xFF1B5E20), // Shadow crevice
      ],
    ).createShader(carapaceRect);
    canvas.drawOval(carapaceRect, Paint()..shader = carapaceGrad);

    // Carapace tubercles / granules
    final dotPaint = Paint()..color = const Color(0xFFA5D6A7);
    canvas.drawCircle(Offset(center.dx - 3, center.dy - 2), 1.0, dotPaint);
    canvas.drawCircle(Offset(center.dx + 3, center.dy - 2), 1.0, dotPaint);
    canvas.drawCircle(Offset(center.dx, center.dy + 3), 1.0, dotPaint);

    // --- 3. Spoon-tipped Chelipeds (Claws) ---
    // Upper claw
    canvas.save();
    canvas.translate(center.dx + 8, center.dy - 6);
    canvas.rotate(clawWave);
    final claw1 = Path()
      ..moveTo(0, 0)
      ..lineTo(6, -3)
      ..lineTo(12, -2)
      ..lineTo(8, 2)
      ..close();
    canvas.drawPath(claw1, Paint()..color = const Color(0xFF43A047));
    canvas.drawCircle(const Offset(11, -2), 1.2, Paint()..color = Colors.white);
    canvas.restore();

    // Lower claw
    canvas.save();
    canvas.translate(center.dx + 8, center.dy + 6);
    canvas.rotate(-clawWave);
    final claw2 = Path()
      ..moveTo(0, 0)
      ..lineTo(6, 3)
      ..lineTo(12, 2)
      ..lineTo(8, -2)
      ..close();
    canvas.drawPath(claw2, Paint()..color = const Color(0xFF43A047));
    canvas.drawCircle(const Offset(11, 2), 1.2, Paint()..color = Colors.white);
    canvas.restore();

    // Eyes
    canvas.drawCircle(Offset(center.dx + 10, center.dy - 4), 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx + 10, center.dy + 4), 1.8, Paint()..color = Colors.black);

    canvas.restore();
  }
}
