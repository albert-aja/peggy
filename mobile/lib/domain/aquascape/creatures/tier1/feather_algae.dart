import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class FeatherAlgaeFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_feather_algae');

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

    // Stolon runner across seabed
    canvas.drawLine(
      Offset(base.dx - 22, base.dy),
      Offset(base.dx + 22, base.dy),
      Paint()
        ..color = const Color(0xFF33691E)
        ..strokeWidth = 2.0,
    );

    // Three Upright Feather Blades: [ox, height, tilt, spd]
    final fronds = [
      [-12.0, 38.0, -0.15, 1.4],
      [0.0, 48.0, 0.02, 1.6],
      [12.0, 40.0, 0.14, 1.5],
    ];

    for (final f in fronds) {
      final ox = f[0];
      final fh = f[1];
      final tilt = f[2];
      final spd = f[3];

      final sway = sin(animTime * spd) * 0.12;

      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(tilt + sway);

      // Central rachis
      canvas.drawLine(
        Offset.zero,
        Offset(0, -fh),
        Paint()
          ..color = const Color(0xFF558B2F)
          ..strokeWidth = 1.6,
      );

      // Pinnate comb leaflets on both sides
      final leafPaint = Paint()
        ..color = const Color(0xFF7CB342)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;

      for (double y = -6.0; y > -fh; y -= 3.5) {
        final len = (8.0 * (1.0 - ((-y) / (fh * 1.2)))).clamp(2.5, 8.0);
        canvas.drawLine(Offset(0, y), Offset(len, y - 2), leafPaint);
        canvas.drawLine(Offset(0, y), Offset(-len, y - 2), leafPaint);
      }

      // Bright lime apex tip
      canvas.drawCircle(Offset(0, -fh), 1.2, Paint()..color = const Color(0xFFC5E1A5));

      canvas.restore();
    }

    canvas.restore();
  }
}
