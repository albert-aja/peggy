import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class KelpTallFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_kelp_tall');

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
    final base = Offset(w / 2, h * 0.94);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.94 * (1.0 - item.baseScale) / item.baseScale);

    // Holdfast anchor rock
    canvas.drawOval(
      Rect.fromCenter(center: Offset(base.dx, base.dy + 3), width: 22, height: 8),
      Paint()..color = const Color(0xFF1B5E20),
    );

    // Soaring Central Stipe
    const stipeHeight = 68.0;
    final stipePath = Path()..moveTo(base.dx, base.dy);

    const steps = 30;
    for (int i = 1; i <= steps; i++) {
      final t = i / steps;
      final y = base.dy - (t * stipeHeight);
      final sway = sin(animTime * 1.8 + t * 2.5) * 8.0 * t;
      stipePath.lineTo(base.dx + sway, y);
    }

    final stipePaint = Paint()
      ..color = const Color(0xFF33691E)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(stipePath, stipePaint);

    // Flowing Kelp Blades (Fronds) & Golden Pneumatocysts (Air Bladders)
    const frondCount = 6;
    for (int i = 1; i <= frondCount; i++) {
      final t = i / (frondCount + 1);
      final y = base.dy - (t * stipeHeight);
      final sway = sin(animTime * 1.8 + t * 2.5) * 8.0 * t;
      final stipePos = Offset(base.dx + sway, y);

      final isRight = i % 2 == 0;
      final dir = isRight ? 1.0 : -1.0;
      final frondSway = sin(animTime * 2.2 + i) * 0.15;

      canvas.save();
      canvas.translate(stipePos.dx, stipePos.dy);
      canvas.rotate(dir * 0.35 + frondSway);

      // Gas bladder bulb
      canvas.drawCircle(Offset(dir * 4, -1), 2.2, Paint()..color = const Color(0xFFFFD54F));

      // Elongated rippling frond blade
      final frondPath = Path()
        ..moveTo(dir * 5, 0)
        ..cubicTo(dir * 16, -6, dir * 26, 4, dir * 36, -2)
        ..cubicTo(dir * 26, 10, dir * 16, 6, dir * 5, 2)
        ..close();

      final bladeGrad = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0xFF558B2F), // Sunlit olive
          Color(0xFF33691E), // Forest kelp green
          Color(0xFF1B5E20),
        ],
      ).createShader(frondPath.getBounds());
      canvas.drawPath(frondPath, Paint()..shader = bladeGrad);

      canvas.restore();
    }

    canvas.restore();
  }
}
