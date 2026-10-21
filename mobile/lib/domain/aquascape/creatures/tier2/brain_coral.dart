import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BrainCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_brain_coral');

  @override
  double computeSpeed(double baseSpeed, double animTime) => 0.0;

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {}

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
    final center = Offset(w / 2, h * 0.65);

    final breathe = sin(animTime * 1.0) * 0.04;

    // --- 1. Hemispherical Brain Dome ---
    final domeRect = Rect.fromCenter(
      center: center,
      width: (w * 0.62) * (1.0 + breathe),
      height: (h * 0.52) * (1.0 + breathe),
    );

    final domeGrad = RadialGradient(
      center: const Alignment(0, -0.4),
      radius: 0.8,
      colors: const [
        Color(0xFF80CBC4), // Teal highlight
        Color(0xFF00897B), // Deep sea green
        Color(0xFF004D40), // Dark trench shadow
      ],
    ).createShader(domeRect);
    canvas.drawOval(domeRect, Paint()..shader = domeGrad);

    // --- 2. Labyrinthine Sulci Groves (Meanders) ---
    final groovePaint = Paint()
      ..color = const Color(0xFF004D40).withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final highlightPaint = Paint()
      ..color = const Color(0xFFE0F2F1).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Concentric undulating serpentine brain meanders
    for (int r = 1; r <= 3; r++) {
      final radX = (domeRect.width / 2) * (r * 0.28);
      final radY = (domeRect.height / 2) * (r * 0.28);

      final mPath = Path();
      const numPts = 32;
      for (int i = 0; i <= numPts; i++) {
        final a = i * (2 * pi / numPts);
        final ripple = sin(a * 8.0 + animTime * 0.5) * 3.5;
        final px = center.dx + cos(a) * (radX + ripple);
        final py = center.dy + sin(a) * (radY + ripple);

        if (i == 0) mPath.moveTo(px, py); else mPath.lineTo(px, py);
      }
      canvas.drawPath(mPath, groovePaint);
      canvas.drawPath(mPath, highlightPaint);
    }
  }
}
