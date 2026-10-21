import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/special_mythical_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class TreasureCrabCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      specialMythicalItems.firstWhere((i) => i.id == 'c_treasure_crab');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Scurry-stop-scurry cadence of a loaded crustacean
    final scurryPhase = (sin(animTime * 3.5) + 1.0) / 2.0;
    return baseSpeed * (0.3 + 0.9 * scurryPhase);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Little scuttle hop along the seabed
    component.position.y += sin(animTime * 7.0) * 0.15;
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

    final legStep = sin(animTime * 12.0);
    final chestOpenCycle = sin(animTime * 2.0);
    final isOpen = chestOpenCycle > 0.2;
    final lidAngle = isOpen ? -0.45 * (chestOpenCycle.clamp(0.2, 1.0) - 0.2) / 0.8 : 0.0;

    // --- 1. Scurrying Walking Legs (6 legs) ---
    final legPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 3; i++) {
      final legX = center.dx - 16 + (i * 14);
      final legY = center.dy + 8;
      final step = (i % 2 == 0) ? legStep : -legStep;

      // Left side legs
      canvas.drawLine(
        Offset(legX, legY),
        Offset(legX - 10 + step * 3, legY + 14),
        legPaint,
      );
      // Right side legs
      canvas.drawLine(
        Offset(legX + 8, legY),
        Offset(legX + 18 - step * 3, legY + 14),
        legPaint,
      );
    }

    // --- 2. Golden Crab Body Carapace ---
    final bodyRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 4),
      width: w * 0.52,
      height: h * 0.36,
    );
    final goldGrad = LinearGradient(
      colors: const [
        Color(0xFFFFEA00),
        Color(0xFFFFB300),
        Color(0xFFFF8F00),
      ],
    ).createShader(bodyRect);
    canvas.drawOval(bodyRect, Paint()..shader = goldGrad);

    // Carapace rim
    canvas.drawOval(
      bodyRect,
      Paint()
        ..color = const Color(0xFFD4AF37)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // --- 3. Claws (Chelae) ---
    final clawPaint = Paint()..color = const Color(0xFFFFC107);
    final clawPinch = sin(animTime * 5.0) * 0.2;

    // Left claw
    canvas.save();
    canvas.translate(center.dx - 22, center.dy + 2);
    canvas.rotate(-0.3 + clawPinch);
    canvas.drawOval(const Rect.fromLTWH(-12, -8, 14, 10), clawPaint);
    canvas.drawOval(const Rect.fromLTWH(-12, 0, 12, 6), clawPaint);
    canvas.restore();

    // Right claw
    canvas.save();
    canvas.translate(center.dx + 22, center.dy + 2);
    canvas.rotate(0.3 - clawPinch);
    canvas.drawOval(const Rect.fromLTWH(-2, -8, 14, 10), clawPaint);
    canvas.drawOval(const Rect.fromLTWH(0, 0, 12, 6), clawPaint);
    canvas.restore();

    // --- 4. Stalk Eyes ---
    final eyeStalkPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 2.5;
    canvas.drawLine(
      Offset(center.dx - 6, center.dy - 6),
      Offset(center.dx - 8, center.dy - 14),
      eyeStalkPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 6, center.dy - 6),
      Offset(center.dx + 8, center.dy - 14),
      eyeStalkPaint,
    );

    // Black shiny eye beads
    canvas.drawCircle(Offset(center.dx - 8, center.dy - 15), 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx - 9, center.dy - 16), 0.8, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(center.dx + 8, center.dy - 15), 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx + 7, center.dy - 16), 0.8, Paint()..color = Colors.white);

    // --- 5. Overflowing Treasure Chest Mounted on Back ---
    final chestBaseX = center.dx - 16;
    final chestBaseY = center.dy - 16;
    final chestW = 32.0;
    final chestH = 14.0;

    // Wood & brass chest base
    final chestWoodPaint = Paint()..color = const Color(0xFF6D4C41);
    final chestTrimPaint = Paint()..color = const Color(0xFFFFD700);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(chestBaseX, chestBaseY, chestW, chestH),
        const Radius.circular(2),
      ),
      chestWoodPaint,
    );
    // Brass iron bands
    canvas.drawRect(Rect.fromLTWH(chestBaseX + 4, chestBaseY, 3, chestH), chestTrimPaint);
    canvas.drawRect(Rect.fromLTWH(chestBaseX + chestW - 7, chestBaseY, 3, chestH), chestTrimPaint);

    // Keyhole
    canvas.drawCircle(Offset(center.dx, chestBaseY + 7), 1.5, Paint()..color = Colors.black);

    // Gold coins & gems inside chest
    if (isOpen) {
      // Golden hoard glow
      final hoardGlow = Paint()
        ..color = const Color(0xFFFFEA00).withOpacity(0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawCircle(Offset(center.dx, chestBaseY - 2), 10, hoardGlow);

      // Gold coins pile
      final coinPaint = Paint()..color = const Color(0xFFFFD700);
      canvas.drawCircle(Offset(center.dx - 5, chestBaseY - 1), 3.0, coinPaint);
      canvas.drawCircle(Offset(center.dx + 4, chestBaseY - 2), 3.2, coinPaint);
      canvas.drawCircle(Offset(center.dx, chestBaseY - 4), 2.8, coinPaint);

      // Ruby & emerald gems
      canvas.drawCircle(Offset(center.dx - 8, chestBaseY - 3), 2.2, Paint()..color = const Color(0xFFFF1744));
      canvas.drawCircle(Offset(center.dx + 7, chestBaseY - 4), 2.0, Paint()..color = const Color(0xFF00E676));
      canvas.drawCircle(Offset(center.dx + 1, chestBaseY - 6), 2.0, Paint()..color = const Color(0xFF00E5FF));

      // Twinkling coin sparkles
      for (int i = 0; i < 3; i++) {
        final sparkX = center.dx + sin(animTime * 8 + i * 2) * 14;
        final sparkY = chestBaseY - 8 - cos(animTime * 6 + i) * 8;
        final sparkSize = (sin(animTime * 10 + i * 3).abs() * 3.0).clamp(0.5, 3.5);
        canvas.drawCircle(Offset(sparkX, sparkY), sparkSize * 0.5, Paint()..color = Colors.white);
      }
    }

    // Chest Lid (hinged at the back)
    canvas.save();
    canvas.translate(chestBaseX, chestBaseY);
    canvas.rotate(lidAngle);
    final lidPath = Path()
      ..moveTo(0, 0)
      ..arcToPoint(const Offset(32, 0), radius: const Radius.circular(16), clockwise: false)
      ..lineTo(32, 2)
      ..lineTo(0, 2)
      ..close();
    canvas.drawPath(lidPath, chestWoodPaint);
    canvas.drawPath(
      lidPath,
      Paint()
        ..color = const Color(0xFFFFD700)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.restore();

    canvas.restore();
  }
}
