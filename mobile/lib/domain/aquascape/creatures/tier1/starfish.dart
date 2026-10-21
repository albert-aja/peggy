import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class StarfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_starfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) => 0.0; // Static reef flora / benthic life

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Clinging securely to rock / sand substrate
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

    final breathe = sin(animTime * 1.8) * 0.06;

    // --- 1. Five-Pointed Star Arms ---
    final starPath = Path();
    final points = 5;
    final outerRadius = (w * 0.38) * (1.0 + breathe);
    final innerRadius = (w * 0.16) * (1.0 + breathe);

    for (int i = 0; i < points * 2; i++) {
      final a = i * (pi / points) - pi / 2;
      final r = (i % 2 == 0) ? outerRadius : innerRadius;
      final px = center.dx + cos(a) * r;
      final py = center.dy + sin(a) * r;

      if (i == 0) starPath.moveTo(px, py); else starPath.lineTo(px, py);
    }
    starPath.close();

    final starGradient = RadialGradient(
      colors: const [
        Color(0xFFFF8A65), // Coral highlight center
        Color(0xFFFF5722), // Vibrant terracotta
        Color(0xFFD84315), // Deep burnt orange rim
      ],
    ).createShader(starPath.getBounds());
    canvas.drawPath(starPath, Paint()..shader = starGradient);

    // Beaded spine granules along each arm
    final granulePaint = Paint()..color = const Color(0xFFFFCCBC);
    for (int a = 0; a < points; a++) {
      final angle = a * (2 * pi / points) - pi / 2;
      for (double d = innerRadius * 0.8; d < outerRadius * 0.9; d += 5.0) {
        final gx = center.dx + cos(angle) * d;
        final gy = center.dy + sin(angle) * d;
        canvas.drawCircle(Offset(gx, gy), 1.2, granulePaint);
      }
    }

    // Central disc madreporite plate
    canvas.drawCircle(center, 4.0, Paint()..color = const Color(0xFFFFCC80));
    canvas.drawCircle(center, 2.0, Paint()..color = const Color(0xFFD84315));
  }
}
