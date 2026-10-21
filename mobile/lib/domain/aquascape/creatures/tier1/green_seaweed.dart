import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GreenSeaweedFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_green_seaweed');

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
    final base = Offset(w / 2, h * 0.92);

    final tidalSway = sin(animTime * 1.6);

    // Multi-strand kelp blades (5 blades)
    final bladeOffsets = [-14.0, -7.0, 0.0, 8.0, 15.0];
    final bladeHeights = [h * 0.55, h * 0.72, h * 0.85, h * 0.68, h * 0.50];

    final bladeColors = [
      const Color(0xFF2E7D32),
      const Color(0xFF388E3C),
      const Color(0xFF43A047),
      const Color(0xFF4CAF50),
    ];

    for (int b = 0; b < bladeOffsets.length; b++) {
      final startX = base.dx + bladeOffsets[b];
      final bladeLen = bladeHeights[b];
      final waveOffset = b * 0.6;

      final bladePath = Path()..moveTo(startX, base.dy);
      final steps = 14;

      for (int s = 1; s <= steps; s++) {
        final frac = s / steps.toDouble();
        final sway = sin(animTime * 2.0 - frac * pi * 1.8 + waveOffset) * (8.0 * frac) + tidalSway * (12.0 * frac);
        final x = startX + sway;
        final y = base.dy - (bladeLen * frac);
        bladePath.lineTo(x, y);
      }

      final bladePaint = Paint()
        ..color = bladeColors[b % bladeColors.length].withOpacity(0.85)
        ..strokeWidth = 3.8 - (b % 2 == 0 ? 0.8 : 0.0)
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawPath(bladePath, bladePaint);
    }
  }
}
