import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class ChromisCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_chromis');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    final flutter = sin(animTime * 6.0) > 0.5 ? 1.3 : 0.9;
    return baseSpeed * flutter;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 5.0) * 0.18;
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

    final tailWag = sin(animTime * 14.0) * 0.24;

    // --- 1. Deeply Scissored Pale Cyan Forked Tail ---
    canvas.save();
    canvas.translate(center.dx - 18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..lineTo(-7, 0)
      ..lineTo(-12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFF80DEEA));
    canvas.restore();

    // --- 2. Slender Oval Shimmering Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 20, center.dy) // Snout
      ..cubicTo(center.dx + 12, center.dy - 10, center.dx - 4, center.dy - 10, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 4, center.dy + 10, center.dx + 12, center.dy + 10, center.dx + 20, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFE0F7FA), // Pearlescent sunlight crest
        Color(0xFF80DEEA), // Blue-green chromis turquoise
        Color(0xFF26C6DA),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Continuous dorsal fin
    final dorsalPath = Path()
      ..moveTo(center.dx + 4, center.dy - 9)
      ..lineTo(center.dx - 12, center.dy - 9)
      ..lineTo(center.dx - 10, center.dy - 5)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF4DD0E1));

    // Eye
    final eyePos = Offset(center.dx + 13, center.dy - 2);
    canvas.drawCircle(eyePos, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFFE0F7FA));

    canvas.restore();
  }
}
