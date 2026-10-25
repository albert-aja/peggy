import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class YellowtailDamselfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_yellowtail_damselfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    final dart = sin(animTime * 6.5) > 0.6 ? 1.4 : 0.9;
    return baseSpeed * dart;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 6.0) * 0.2;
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

    final tailWag = sin(animTime * 14.0) * 0.25;

    // --- 1. Dazzling Sun-Yellow Forked Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -9)
      ..lineTo(-8, 0)
      ..lineTo(-12, 9)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFD600));
    canvas.restore();

    // --- 2. Deep Royal Blue Oval Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 22, center.dy) // Snout
      ..cubicTo(center.dx + 14, center.dy - 12, center.dx - 6, center.dy - 12, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 6, center.dy + 12, center.dx + 14, center.dy + 12, center.dx + 22, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF1976D2), // Royal cobalt blue
        Color(0xFF1565C0),
        Color(0xFF0D47A1), // Deep navy underbelly
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Yellow peduncle patch meeting the tail
    final pedunclePatch = Path()
      ..moveTo(center.dx - 10, center.dy - 6)
      ..lineTo(center.dx - 18, center.dy)
      ..lineTo(center.dx - 10, center.dy + 6)
      ..close();
    canvas.drawPath(pedunclePatch, Paint()..color = const Color(0xFFFFD600));

    // Dorsal & anal fins
    final dorsalPath = Path()
      ..moveTo(center.dx + 6, center.dy - 10)
      ..lineTo(center.dx - 12, center.dy - 11)
      ..lineTo(center.dx - 10, center.dy - 6)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF0D47A1));

    // Eye
    final eyePos = Offset(center.dx + 14, center.dy - 2);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.2, Paint()..color = const Color(0xFF00E5FF));
    canvas.drawCircle(Offset(eyePos.dx + 0.4, eyePos.dy - 0.4), 0.4, Paint()..color = Colors.white);

    canvas.restore();
  }
}
