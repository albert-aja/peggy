import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SmallRockCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_small_rock_coral');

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

    // Mound dome path
    final moundPath = Path()
      ..moveTo(base.dx - 22, base.dy + 2)
      ..cubicTo(base.dx - 24, base.dy - 12, base.dx - 14, base.dy - 24, base.dx, base.dy - 26)
      ..cubicTo(base.dx + 14, base.dy - 24, base.dx + 24, base.dy - 12, base.dx + 22, base.dy + 2)
      ..close();

    final moundGrad = RadialGradient(
      center: const Alignment(0, -0.4),
      radius: 0.85,
      colors: const [
        Color(0xFFFFE082), // Golden sunlit dome
        Color(0xFFFFD54F),
        Color(0xFF8D6E63), // Limestone base shadow
      ],
    ).createShader(moundPath.getBounds());
    canvas.drawPath(moundPath, Paint()..shader = moundGrad);

    // Porous corallite craters
    final craterPaint = Paint()..color = const Color(0xFFF57F17).withAlpha(160);
    final craters = [
      Offset(base.dx - 10, base.dy - 16),
      Offset(base.dx - 2, base.dy - 20),
      Offset(base.dx + 6, base.dy - 18),
      Offset(base.dx + 12, base.dy - 10),
      Offset(base.dx - 6, base.dy - 8),
      Offset(base.dx + 2, base.dy - 10),
    ];
    for (final c in craters) {
      canvas.drawCircle(c, 1.3, craterPaint);
      canvas.drawCircle(c, 0.6, Paint()..color = const Color(0xFFFFF9C4));
    }

    canvas.restore();
  }
}
