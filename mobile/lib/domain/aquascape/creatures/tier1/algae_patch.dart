import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class AlgaePatchFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_algae_patch');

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
    final center = Offset(w / 2, h * 0.86);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.86 * (1.0 - item.baseScale) / item.baseScale);

    final breathe = sin(animTime * 1.8) * 0.03;

    // Chaetomorpha Spherical Clump
    final ballRadius = 16.0 * (1.0 + breathe);
    final ballRect = Rect.fromCircle(center: center, radius: ballRadius);
    final ballGrad = RadialGradient(
      center: const Alignment(-0.2, -0.3),
      radius: 0.85,
      colors: const [
        Color(0xFF8BC34A), // Lime green highlight
        Color(0xFF689F38),
        Color(0xFF33691E), // Deep shadow core
      ],
    ).createShader(ballRect);
    canvas.drawCircle(center, ballRadius, Paint()..shader = ballGrad);

    // Tangled spaghetti curly filament rings
    final filamentPaint = Paint()
      ..color = const Color(0xFFAED581).withAlpha(190)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 5; i++) {
      final a = i * (2 * pi / 5);
      final r = ballRadius * 0.7;
      final fx = center.dx + cos(a) * r * 0.5;
      final fy = center.dy + sin(a) * r * 0.5;
      canvas.drawCircle(Offset(fx, fy), r * 0.55, filamentPaint);
    }

    canvas.restore();
  }
}
