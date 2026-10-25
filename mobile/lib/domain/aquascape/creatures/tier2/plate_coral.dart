import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class PlateCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_plate_coral');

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

    // Basal stem
    final stem = Path()
      ..moveTo(base.dx - 8, base.dy)
      ..lineTo(base.dx + 8, base.dy)
      ..lineTo(base.dx + 5, base.dy - 24)
      ..lineTo(base.dx - 5, base.dy - 24)
      ..close();
    canvas.drawPath(stem, Paint()..color = const Color(0xFFBF360C));

    // Swirling Scroll Shelves: [offsetY, width, height, tilt]
    final plates = [
      [base.dy - 8, 38.0, 12.0, -0.08],
      [base.dy - 20, 32.0, 10.0, 0.06],
      [base.dy - 32, 24.0, 8.0, -0.04],
    ];

    for (int i = 0; i < plates.length; i++) {
      final py = plates[i][0];
      final pw = plates[i][1] * (1.0 + breathe);
      final ph = plates[i][2];
      final tilt = plates[i][3];

      canvas.save();
      canvas.translate(base.dx, py);
      canvas.rotate(tilt);

      final plateRect = Rect.fromCenter(center: Offset.zero, width: pw, height: ph);
      final platePath = Path()..addOval(plateRect);

      final plateGrad = RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: const [
          Color(0xFFFF7043), // Fiery sunburst orange
          Color(0xFFFF5722),
          Color(0xFFD84315),
        ],
      ).createShader(plateRect);
      canvas.drawPath(platePath, Paint()..shader = plateGrad);

      // Fluorescent Purple/Lilac Growth Margin Rim
      final rimPaint = Paint()
        ..color = const Color(0xFFAB47BC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawPath(platePath, rimPaint);

      // Fine coralites
      for (double x = -pw * 0.35; x <= pw * 0.35; x += 6.0) {
        canvas.drawCircle(Offset(x, 0), 0.8, Paint()..color = const Color(0xFFFFCCBC));
      }

      canvas.restore();
    }

    canvas.restore();
  }
}
