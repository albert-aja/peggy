import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class CleanerWrasseCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_cleaner_wrasse');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Energetic dancing swimming motion typical of cleaner wrasses inspecting clients
    final dance = sin(animTime * 6.5) > 0.5 ? 1.3 : 0.85;
    return baseSpeed * dance;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Bobbing and weaving cleaning dance
    component.position.y += sin(animTime * 5.0) * 0.28;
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

    final tailWag = sin(animTime * 12.0) * 0.25;

    // --- 1. Caudal Tail Fin with Expanding Black Wedge ---
    canvas.save();
    canvas.translate(center.dx - 22, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..lineTo(-12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = Colors.black);
    // Cyan outer tail corners
    canvas.drawCircle(const Offset(-11, -7), 2.0, Paint()..color = const Color(0xFF00B0FF));
    canvas.drawCircle(const Offset(-11, 7), 2.0, Paint()..color = const Color(0xFF00B0FF));
    canvas.restore();

    // --- 2. Slender Fusiform Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 25, center.dy) // Pointed beak
      ..cubicTo(center.dx + 16, center.dy - 8, center.dx - 8, center.dy - 8, center.dx - 22, center.dy)
      ..cubicTo(center.dx - 8, center.dy + 8, center.dx + 16, center.dy + 8, center.dx + 25, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF00E5FF), // Brilliant electric cyan dorsal
        Color(0xFF00B0FF),
        Colors.white, // Pearlescent white ventral belly
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // --- 3. Expanding Black Racing Stripe ---
    // Runs from snout through eye and widens towards tail
    final stripePath = Path()
      ..moveTo(center.dx + 25, center.dy)
      ..lineTo(center.dx + 16, center.dy - 1)
      ..lineTo(center.dx - 6, center.dy - 3)
      ..lineTo(center.dx - 22, center.dy - 6)
      ..lineTo(center.dx - 22, center.dy + 6)
      ..lineTo(center.dx - 6, center.dy + 3)
      ..lineTo(center.dx + 16, center.dy + 1)
      ..close();
    canvas.drawPath(stripePath, Paint()..color = Colors.black);

    // Continuous low dorsal fin
    final dorsalPath = Path()
      ..moveTo(center.dx + 4, center.dy - 7)
      ..lineTo(center.dx - 18, center.dy - 7)
      ..lineTo(center.dx - 16, center.dy - 4)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF00B0FF));

    // Eye
    final eyePos = Offset(center.dx + 17, center.dy);
    canvas.drawCircle(eyePos, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFF00E5FF));
    canvas.drawCircle(Offset(eyePos.dx + 0.4, eyePos.dy - 0.4), 0.4, Paint()..color = Colors.white);

    canvas.restore();
  }
}
