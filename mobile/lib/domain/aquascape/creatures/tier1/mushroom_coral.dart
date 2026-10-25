import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class MushroomCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_mushroom_coral');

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

    final breathe = sin(animTime * 1.5) * 0.04;

    // Disc Shape
    final discRect = Rect.fromCenter(center: Offset(base.dx, base.dy - 6), width: 34 * (1.0 + breathe), height: 16 * (1.0 + breathe));
    final discGrad = RadialGradient(
      center: Alignment.center,
      radius: 0.85,
      colors: const [
        Color(0xFF69F0AE), // Fluorescent green center
        Color(0xFF00E676),
        Color(0xFF1B5E20), // Folded scalloped rim
      ],
    ).createShader(discRect);
    canvas.drawOval(discRect, Paint()..shader = discGrad);

    // Pimpled radioactive-green surface vesicles
    final pimplePaint = Paint()..color = const Color(0xFFB9F6CA);
    const pimpleCount = 10;
    for (int i = 0; i < pimpleCount; i++) {
      final angle = i * (2 * pi / pimpleCount);
      final r = 9.0 * (1.0 + breathe);
      final px = base.dx + cos(angle) * r;
      final py = (base.dy - 6) + sin(angle) * (r * 0.45);
      canvas.drawCircle(Offset(px, py), 1.2, pimplePaint);
    }

    // Central oral slit
    canvas.drawOval(
      Rect.fromCenter(center: Offset(base.dx, base.dy - 6), width: 4.0, height: 2.0),
      Paint()..color = const Color(0xFF004D40),
    );

    canvas.restore();
  }
}
