import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class CoralCrabCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_coral_crab');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Quick scuttling sideways bursts
    final scuttle = sin(animTime * 4.0).abs();
    return baseSpeed * (0.8 + 0.4 * scuttle);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Sideways crawling stance
    component.position.x += sin(animTime * 3.0) * 0.2;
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

    final clawWave = sin(animTime * 4.5) * 0.15;

    // --- 1. Walking Legs (4 pairs behind carapace) ---
    final legPaint = Paint()
      ..color = const Color(0xFFFF8A80)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < 3; i++) {
      final lx = center.dx - 8 + i * 7.0;
      final wave = sin(animTime * 6.0 + i) * 2.5;
      // Upper legs
      final topLeg = Path()
        ..moveTo(lx, center.dy - 6)
        ..lineTo(lx - 2, center.dy - 16 + wave)
        ..lineTo(lx - 8, center.dy - 20 + wave);
      canvas.drawPath(topLeg, legPaint);
      // Lower legs
      final botLeg = Path()
        ..moveTo(lx, center.dy + 6)
        ..lineTo(lx - 2, center.dy + 16 - wave)
        ..lineTo(lx - 8, center.dy + 20 - wave);
      canvas.drawPath(botLeg, legPaint);
    }

    // --- 2. Smooth Trapezoidal Carapace ---
    final carapaceRect = Rect.fromCenter(center: center, width: 28, height: 22);
    final carapacePath = Path()
      ..moveTo(center.dx + 12, center.dy - 9)
      ..lineTo(center.dx - 12, center.dy - 9)
      ..lineTo(center.dx - 14, center.dy + 9)
      ..lineTo(center.dx + 14, center.dy + 9)
      ..close();

    final carapaceGrad = RadialGradient(
      center: Alignment.center,
      radius: 0.8,
      colors: const [
        Color(0xFFFFCDD2), // Creamy peach center
        Color(0xFFFF8A80), // Rose terracotta
        Color(0xFFE57373),
      ],
    ).createShader(carapaceRect);
    canvas.drawPath(carapacePath, Paint()..shader = carapaceGrad);

    // Deep red polka dots on carapace
    final spotPaint = Paint()..color = const Color(0xFFD50000);
    final spots = [
      Offset(center.dx + 6, center.dy - 4),
      Offset(center.dx - 6, center.dy - 4),
      Offset(center.dx, center.dy - 2),
      Offset(center.dx + 7, center.dy + 4),
      Offset(center.dx - 7, center.dy + 4),
      Offset(center.dx, center.dy + 5),
    ];
    for (final s in spots) {
      canvas.drawCircle(s, 1.5, spotPaint);
    }

    // --- 3. Large Defensive Chelipeds (Claws) ---
    // Right Claw
    canvas.save();
    canvas.translate(center.dx + 12, center.dy - 8);
    canvas.rotate(clawWave);
    final claw1 = Path()
      ..moveTo(0, 0)
      ..lineTo(8, -4)
      ..lineTo(14, -2)
      ..quadraticBezierTo(16, -6, 20, -5) // Fixed finger
      ..lineTo(14, 2)
      ..close();
    canvas.drawPath(claw1, Paint()..color = const Color(0xFFFF8A80));
    canvas.drawCircle(const Offset(10, -2), 1.3, spotPaint);
    canvas.restore();

    // Left Claw
    canvas.save();
    canvas.translate(center.dx + 12, center.dy + 8);
    canvas.rotate(-clawWave);
    final claw2 = Path()
      ..moveTo(0, 0)
      ..lineTo(8, 4)
      ..lineTo(14, 2)
      ..quadraticBezierTo(16, 6, 20, 5)
      ..lineTo(14, -2)
      ..close();
    canvas.drawPath(claw2, Paint()..color = const Color(0xFFFF8A80));
    canvas.drawCircle(const Offset(10, 2), 1.3, spotPaint);
    canvas.restore();

    // Stalk Eyes
    canvas.drawCircle(Offset(center.dx + 13, center.dy - 6), 2.0, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx + 13, center.dy + 6), 2.0, Paint()..color = Colors.black);

    canvas.restore();
  }
}
