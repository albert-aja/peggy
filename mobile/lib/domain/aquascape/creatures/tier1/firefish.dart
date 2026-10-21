import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class FirefishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_firefish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Sharp darts followed by still hovering
    final dart = sin(animTime * 5.0) > 0.8 ? 1.7 : 0.8;
    return baseSpeed * dart;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Dartfish vertical holding position
    component.position.y += sin(animTime * 6.0) * 0.18;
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

    // Antenna dorsal flick
    final flickCycle = sin(animTime * 4.0);
    final flickAngle = flickCycle > 0.3 ? -0.4 * (flickCycle - 0.3) / 0.7 : 0.0;

    // --- 1. Fiery Red-Orange Tail Fin ---
    final tailWag = sin(animTime * 12.0) * 0.18;
    canvas.save();
    canvas.translate(w * 0.20, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..lineTo(-14, 0)
      ..lineTo(-12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFD50000));
    canvas.restore();

    // --- 2. Slender Blazing Gradient Body ---
    final bodyPath = Path()
      ..moveTo(w * 0.85, center.dy) // Pointed nose
      ..cubicTo(w * 0.75, center.dy - h * 0.16, w * 0.45, center.dy - h * 0.18, w * 0.20, center.dy - 3)
      ..lineTo(w * 0.20, center.dy + 3)
      ..cubicTo(w * 0.45, center.dy + h * 0.18, w * 0.75, center.dy + h * 0.16, w * 0.85, center.dy)
      ..close();

    final bodyGradient = LinearGradient(
      colors: const [
        Color(0xFFFFFFFF), // Pure white head
        Color(0xFFFFD54F), // Amber transition
        Color(0xFFFF5722), // Blaze orange
        Color(0xFFD50000), // Fiery crimson tail
      ],
      stops: const [0.0, 0.35, 0.7, 1.0],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // --- 3. Long Antenna 1st Dorsal Ray (Flicking Banner) ---
    final bannerBase = Offset(w * 0.65, center.dy - h * 0.16);
    canvas.save();
    canvas.translate(bannerBase.dx, bannerBase.dy);
    canvas.rotate(flickAngle);

    final bannerPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-3, -h * 0.55) // Tall erect spine
      ..lineTo(-1, -h * 0.55)
      ..lineTo(2, 0)
      ..close();
    canvas.drawPath(bannerPath, Paint()..color = const Color(0xFFFF1744));
    // White tip
    canvas.drawCircle(Offset(-2, -h * 0.55), 1.2, Paint()..color = Colors.white);
    canvas.restore();

    // --- 4. Glowing Head Highlights & Eye ---
    final headGlow = Paint()..color = const Color(0xFFBA68C8).withOpacity(0.5);
    canvas.drawCircle(Offset(w * 0.75, center.dy - 4), 2.5, headGlow);

    // Black shiny eye with lavender rim
    final eyePos = Offset(w * 0.76, center.dy - 2);
    canvas.drawCircle(eyePos, 2.6, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.2, Paint()..color = const Color(0xFFE040FB));
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.6, Paint()..color = Colors.white);

    canvas.restore();
  }
}
