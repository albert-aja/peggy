import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BioluminescentSoftCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_bioluminescent_soft_coral');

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

    final pulse = 0.75 + 0.25 * sin(animTime * 2.2);

    // Stalk positions: [offsetX, height, tilt, swaySpeed]
    final stalks = [
      [-18.0, 38.0, -0.22, 1.4],
      [-8.0, 48.0, -0.06, 1.6],
      [4.0, 52.0, 0.08, 1.5],
      [16.0, 42.0, 0.24, 1.8],
      [0.0, 34.0, 0.02, 1.7],
    ];

    for (final s in stalks) {
      final ox = s[0];
      final sh = s[1];
      final tilt = s[2];
      final spd = s[3];

      final sway = sin(animTime * spd) * 0.12;
      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(tilt + sway);

      final fingerPath = Path()
        ..moveTo(-5, 0)
        ..cubicTo(-6, -sh * 0.5, -4, -sh * 0.85, 0, -sh)
        ..cubicTo(4, -sh * 0.85, 6, -sh * 0.5, 5, 0)
        ..close();

      final grad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFF006064),
          const Color(0xFF00E5FF).withAlpha((180 * pulse).toInt()),
          const Color(0xFFE0F7FA),
        ],
      ).createShader(fingerPath.getBounds());
      canvas.drawPath(fingerPath, Paint()..shader = grad);

      // Bioluminescent tip glow
      final tipCenter = Offset(0, -sh);
      final glowPaint = Paint()
        ..color = const Color(0xFF00E5FF).withAlpha((120 * pulse).toInt())
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawCircle(tipCenter, 5.0, glowPaint);
      canvas.drawCircle(tipCenter, 2.5, Paint()..color = Colors.white);

      // Delicate radiating polyps along finger
      for (double y = -sh * 0.25; y > -sh * 0.85; y -= 7.0) {
        final polypPulse = sin(animTime * 3.0 + y) * 1.0;
        canvas.drawCircle(Offset(-5, y), 1.2 + polypPulse * 0.3, Paint()..color = const Color(0xFF18FFFF));
        canvas.drawCircle(Offset(5, y), 1.2 + polypPulse * 0.3, Paint()..color = const Color(0xFF18FFFF));
      }

      canvas.restore();
    }

    canvas.restore();
  }
}
