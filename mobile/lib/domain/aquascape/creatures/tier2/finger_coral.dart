import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class FingerCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_finger_coral');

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

    // Rock mound foundation
    final rock = Path()
      ..moveTo(base.dx - 24, base.dy + 4)
      ..lineTo(base.dx + 24, base.dy + 4)
      ..lineTo(base.dx + 20, base.dy - 6)
      ..lineTo(base.dx - 20, base.dy - 6)
      ..close();
    canvas.drawPath(rock, Paint()..color = const Color(0xFF4E342E));

    // Dense Cluster of Upright Columnar Fingers: [ox, height, width, tilt]
    final fingers = [
      [-16.0, 32.0, 7.0, -0.15],
      [-9.0, 42.0, 8.0, -0.06],
      [-2.0, 48.0, 8.5, 0.02],
      [6.0, 44.0, 8.0, 0.08],
      [14.0, 36.0, 7.5, 0.16],
    ];

    for (final f in fingers) {
      final ox = f[0];
      final fh = f[1];
      final fw = f[2];
      final tilt = f[3];

      canvas.save();
      canvas.translate(base.dx + ox, base.dy - 4);
      canvas.rotate(tilt);

      final fingerRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-fw / 2, -fh, fw, fh),
        Radius.circular(fw / 2),
      );

      final fingerGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF5D4037),
          Color(0xFF795548),
          Color(0xFFBCAAA4), // Pale beige growth tip
        ],
      ).createShader(fingerRect.outerRect);
      canvas.drawRRect(fingerRect, Paint()..shader = fingerGrad);

      // Fine golden porites polyps
      final tipCenter = Offset(0, -fh + fw / 2);
      canvas.drawCircle(tipCenter, 1.8, Paint()..color = const Color(0xFFFFD54F));

      // Side polyp specks
      for (double y = -fh + 8; y < -4; y += 6.0) {
        canvas.drawCircle(Offset(-fw * 0.25, y), 0.8, Paint()..color = const Color(0xFFFFE082));
        canvas.drawCircle(Offset(fw * 0.25, y + 3), 0.8, Paint()..color = const Color(0xFFFFE082));
      }

      canvas.restore();
    }

    canvas.restore();
  }
}
