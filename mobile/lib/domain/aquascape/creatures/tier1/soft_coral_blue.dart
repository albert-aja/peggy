import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SoftCoralBlueFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_soft_coral_blue');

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

    // Stalks: [ox, height, tilt, spd]
    final fingers = [
      [-14.0, 36.0, -0.25, 1.4],
      [-5.0, 46.0, -0.08, 1.6],
      [4.0, 48.0, 0.08, 1.5],
      [14.0, 38.0, 0.22, 1.8],
    ];

    for (final f in fingers) {
      final ox = f[0];
      final fh = f[1];
      final tilt = f[2];
      final spd = f[3];

      final sway = sin(animTime * spd) * 0.14;

      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(tilt + sway);

      final fingerPath = Path()
        ..moveTo(-4, 0)
        ..cubicTo(-5, -fh * 0.5, -3, -fh * 0.85, 0, -fh)
        ..cubicTo(3, -fh * 0.85, 5, -fh * 0.5, 4, 0)
        ..close();

      final grad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF00838F),
          Color(0xFF00ACC1),
          Color(0xFF80DEEA), // Translucent cyan tip
        ],
      ).createShader(fingerPath.getBounds());
      canvas.drawPath(fingerPath, Paint()..shader = grad);

      // Fine polyps on tips
      canvas.drawCircle(Offset(0, -fh), 2.2, Paint()..color = const Color(0xFFB2EBF2));

      canvas.restore();
    }

    canvas.restore();
  }
}
