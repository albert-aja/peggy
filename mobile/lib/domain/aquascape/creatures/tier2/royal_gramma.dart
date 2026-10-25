import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class RoyalGrammaCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_royal_gramma');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Quick, territorial darting
    final burst = sin(animTime * 5.0) > 0.6 ? 1.35 : 0.9;
    return baseSpeed * burst;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Hovering upside down / sideways near cave ceilings
    component.position.y += sin(animTime * 4.0) * 0.2;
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

    final tailWag = sin(animTime * 10.0) * 0.22;

    // --- 1. Golden Yellow Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 22, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-14, -8)
      ..lineTo(-12, 0)
      ..lineTo(-14, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFCA28));
    canvas.restore();

    // --- 2. Two-Tone Body (Violet Front -> Yellow Back) ---
    final bodyPath = Path()
      ..moveTo(center.dx + 24, center.dy) // Snout
      ..cubicTo(center.dx + 16, center.dy - 12, center.dx - 10, center.dy - 11, center.dx - 22, center.dy)
      ..cubicTo(center.dx - 10, center.dy + 11, center.dx + 16, center.dy + 12, center.dx + 24, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.centerRight,
      end: Alignment.centerLeft,
      stops: const [0.0, 0.45, 0.55, 1.0],
      colors: const [
        Color(0xFF8E24AA), // Deep magenta violet front
        Color(0xFFAB47BC),
        Color(0xFFFFD54F), // Bright golden yellow tail
        Color(0xFFFFCA28),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Continuous Dorsal Fin
    final dorsalPath = Path()
      ..moveTo(center.dx + 14, center.dy - 10)
      ..lineTo(center.dx - 20, center.dy - 8)
      ..lineTo(center.dx - 18, center.dy - 5)
      ..close();
    final dorsalGrad = LinearGradient(
      begin: Alignment.centerRight,
      end: Alignment.centerLeft,
      colors: const [Color(0xFFAB47BC), Color(0xFFFFCA28)],
    ).createShader(dorsalPath.getBounds());
    canvas.drawPath(dorsalPath, Paint()..shader = dorsalGrad);

    // Black spot at front of dorsal fin
    canvas.drawCircle(Offset(center.dx + 11, center.dy - 10), 1.5, Paint()..color = Colors.black);

    // Black line through eye to snout
    final ocularLine = Path()
      ..moveTo(center.dx + 24, center.dy)
      ..lineTo(center.dx + 12, center.dy - 5);
    canvas.drawPath(
      ocularLine,
      Paint()
        ..color = Colors.black
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );

    // Eye
    final eyePos = Offset(center.dx + 16, center.dy - 3);
    canvas.drawCircle(eyePos, 2.4, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFFE1BEE7));
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
