import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class HermitCrabCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_hermit_crab');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Scurry-pause scuttle
    final step = (sin(animTime * 3.5) + 1.0) / 2.0;
    return baseSpeed * (0.3 + 0.8 * step);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Little scuttle along bottom
    component.position.y += sin(animTime * 7.0) * 0.12;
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

    final walkStep = sin(animTime * 10.0);

    // --- 1. Spiral Turbo Snail Shell on Back ---
    final shellCenter = Offset(w * 0.42, center.dy - 2);
    final shellRect = Rect.fromCenter(center: shellCenter, width: w * 0.48, height: h * 0.45);

    final shellGradient = RadialGradient(
      center: const Alignment(-0.3, -0.3),
      radius: 0.8,
      colors: const [
        Color(0xFFFFF8E1), // Cream highlight
        Color(0xFFFFCC80), // Warm sand
        Color(0xFF8D6E63), // Brown spiral shadow
      ],
    ).createShader(shellRect);
    canvas.drawOval(shellRect, Paint()..shader = shellGradient);

    // Spiral swirl ridges on shell
    final spiralPaint = Paint()
      ..color = const Color(0xFF6D4C41).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final spiralPath = Path()
      ..moveTo(shellCenter.dx - 12, shellCenter.dy + 4)
      ..cubicTo(
        shellCenter.dx - 16,
        shellCenter.dy - 12,
        shellCenter.dx + 2,
        shellCenter.dy - 16,
        shellCenter.dx + 12,
        shellCenter.dy - 6,
      )
      ..cubicTo(
        shellCenter.dx + 16,
        shellCenter.dy + 4,
        shellCenter.dx + 8,
        shellCenter.dy + 12,
        shellCenter.dx - 2,
        shellCenter.dy + 10,
      );
    canvas.drawPath(spiralPath, spiralPaint);

    // --- 2. Scurrying Walking Legs Peeking Out ---
    final legPaint = Paint()
      ..color = const Color(0xFFFF7043)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (int l = 0; l < 3; l++) {
      final lx = w * 0.60 + (l * 8);
      final step = (l % 2 == 0) ? walkStep : -walkStep;
      canvas.drawLine(
        Offset(lx, center.dy + 6),
        Offset(lx - 2 + step * 3, center.dy + 16),
        legPaint,
      );
    }

    // --- 3. Crab Head, Claws & Stalk Eyes Emerging from Shell Opening ---
    final crabHeadX = w * 0.70;
    final crabHeadY = center.dy + 2;

    // Orange crab torso
    canvas.drawOval(
      Rect.fromCenter(center: Offset(crabHeadX, crabHeadY), width: 14, height: 10),
      Paint()..color = const Color(0xFFFF5722),
    );

    // Big claw
    final clawPinch = sin(animTime * 4.0) * 0.15;
    canvas.save();
    canvas.translate(crabHeadX + 8, crabHeadY + 2);
    canvas.rotate(clawPinch);
    final clawPath = Path()
      ..moveTo(0, 0)
      ..lineTo(8, -4)
      ..lineTo(10, 0)
      ..lineTo(8, 4)
      ..close();
    canvas.drawPath(clawPath, Paint()..color = const Color(0xFFFF7043));
    canvas.restore();

    // Stalk eyes peering out
    final eyeBase = Offset(crabHeadX + 2, crabHeadY - 4);
    canvas.drawLine(eyeBase, Offset(eyeBase.dx + 3, eyeBase.dy - 7), legPaint);
    canvas.drawLine(eyeBase, Offset(eyeBase.dx + 7, eyeBase.dy - 6), legPaint);

    canvas.drawCircle(Offset(eyeBase.dx + 3, eyeBase.dy - 8), 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyeBase.dx + 4, eyeBase.dy - 8.5), 0.6, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(eyeBase.dx + 7, eyeBase.dy - 7), 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyeBase.dx + 8, eyeBase.dy - 7.5), 0.6, Paint()..color = Colors.white);

    canvas.restore();
  }
}
