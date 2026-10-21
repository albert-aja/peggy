import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SoftCoralPinkFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_soft_coral_pink');

  @override
  double computeSpeed(double baseSpeed, double animTime) => 0.0; // Anchored flora

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Rooted to reef bedrock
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
    final base = Offset(w / 2, h * 0.90);

    final tidalSway = sin(animTime * 1.8);

    // --- 1. Main Trunk Stalk (Translucent Fleshy Pink) ---
    final stalkPath = Path()
      ..moveTo(base.dx - 8, base.dy)
      ..cubicTo(
        base.dx - 6,
        base.dy - h * 0.35,
        base.dx - 4 + tidalSway * 6,
        base.dy - h * 0.60,
        base.dx + tidalSway * 10,
        base.dy - h * 0.75,
      )
      ..cubicTo(
        base.dx + 4 + tidalSway * 6,
        base.dy - h * 0.60,
        base.dx + 6,
        base.dy - h * 0.35,
        base.dx + 8,
        base.dy,
      )
      ..close();

    final stalkGradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: const [
        Color(0xFFC2185B), // Deep rose base
        Color(0xFFEC407A), // Carnation pink
        Color(0xFFF8BBD0), // Pastel bloom tip
      ],
    ).createShader(stalkPath.getBounds());
    canvas.drawPath(stalkPath, Paint()..shader = stalkGradient);

    // --- 2. Branching Feathery Tufts (5 clusters) ---
    final tuftPositions = [
      Offset(base.dx - 18 + tidalSway * 8, base.dy - h * 0.50),
      Offset(base.dx + 18 + tidalSway * 8, base.dy - h * 0.55),
      Offset(base.dx - 14 + tidalSway * 10, base.dy - h * 0.72),
      Offset(base.dx + 14 + tidalSway * 10, base.dy - h * 0.75),
      Offset(base.dx + tidalSway * 12, base.dy - h * 0.82), // Top crown
    ];

    final blossomPaint = Paint()..color = const Color(0xFFF48FB1);
    final polypCenterPaint = Paint()..color = Colors.white;

    for (int t = 0; t < tuftPositions.length; t++) {
      final pos = tuftPositions[t];
      final tuftBreathe = sin(animTime * 2.5 + t) * 1.5;

      // Draw cluster of flower polyps
      for (int p = 0; p < 6; p++) {
        final a = p * (pi / 3);
        final r = 6.0 + tuftBreathe;
        final px = pos.dx + cos(a) * r;
        final py = pos.dy + sin(a) * r;

        canvas.drawCircle(Offset(px, py), 3.2, blossomPaint);
        canvas.drawCircle(Offset(px, py), 1.2, polypCenterPaint);
      }
      canvas.drawCircle(pos, 4.0, blossomPaint);
      canvas.drawCircle(pos, 1.8, polypCenterPaint);
    }
  }
}
