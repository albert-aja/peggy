import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class DeepBluePlateCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_deep_blue_plate_coral');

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
    final base = Offset(w / 2, h * 0.90);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.90 * (1.0 - item.baseScale) / item.baseScale);

    final breathe = sin(animTime * 1.0) * 0.02;

    // Basal rock stem
    final rockPath = Path()
      ..moveTo(base.dx - 14, base.dy)
      ..lineTo(base.dx + 14, base.dy)
      ..lineTo(base.dx + 8, base.dy - 35)
      ..lineTo(base.dx - 8, base.dy - 35)
      ..close();
    canvas.drawPath(rockPath, Paint()..color = const Color(0xFF0D1B2A));

    // Three Tiered Pagoda Plate Shelves: [offsetY, width, height, tilt]
    final tiers = [
      [base.dy - 12, 48.0, 14.0, -0.05],
      [base.dy - 26, 40.0, 12.0, 0.08],
      [base.dy - 40, 30.0, 10.0, -0.04],
    ];

    for (int t = 0; t < tiers.length; t++) {
      final shelfY = tiers[t][0];
      final shelfW = tiers[t][1] * (1.0 + breathe);
      final shelfH = tiers[t][2];
      final tilt = tiers[t][3];

      canvas.save();
      canvas.translate(base.dx, shelfY);
      canvas.rotate(tilt);

      final shelfRect = Rect.fromCenter(center: Offset.zero, width: shelfW, height: shelfH);
      final platePath = Path()..addOval(shelfRect);

      final plateGrad = RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: const [
          Color(0xFF283593), // Midnight indigo center
          Color(0xFF1A237E),
          Color(0xFF0D47A1),
        ],
      ).createShader(shelfRect);
      canvas.drawPath(platePath, Paint()..shader = plateGrad);

      // Bioluminescent Cyan Rim Growth Edge
      final rimPaint = Paint()
        ..color = const Color(0xFF00E5FF).withAlpha(210)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawPath(platePath, rimPaint);

      // Fluorescent edge polyps
      const dotCount = 8;
      for (int i = 0; i < dotCount; i++) {
        final angle = i * (2 * pi / dotCount);
        final dx = cos(angle) * (shelfW / 2);
        final dy = sin(angle) * (shelfH / 2);
        canvas.drawCircle(Offset(dx, dy), 1.0, Paint()..color = const Color(0xFF8C9EFF));
      }

      canvas.restore();
    }

    canvas.restore();
  }
}
