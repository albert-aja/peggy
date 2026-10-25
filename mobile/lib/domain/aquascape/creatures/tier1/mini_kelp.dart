import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class MiniKelpFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_mini_kelp');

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
    final fronds = [
      [-8.0, 38.0, -0.18, 1.4],
      [0.0, 46.0, 0.02, 1.6],
      [8.0, 36.0, 0.16, 1.5],
    ];

    for (final f in fronds) {
      final ox = f[0];
      final fh = f[1];
      final tilt = f[2];
      final spd = f[3];

      final sway = sin(animTime * spd) * 0.14;

      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(tilt + sway);

      // Golden air bladder at base
      canvas.drawCircle(const Offset(0, -6), 2.2, Paint()..color = const Color(0xFFFFD54F));

      // Wavy golden-brown blade
      final blade = Path()
        ..moveTo(-2.5, 0)
        ..cubicTo(-4, -fh * 0.4, -6, -fh * 0.75, 0, -fh)
        ..cubicTo(6, -fh * 0.75, 4, -fh * 0.4, 2.5, 0)
        ..close();

      final bladeGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF6D4C41),
          Color(0xFF8D6E63),
          Color(0xFFA1887F),
        ],
      ).createShader(blade.getBounds());
      canvas.drawPath(blade, Paint()..shader = bladeGrad);

      canvas.restore();
    }

    canvas.restore();
  }
}
