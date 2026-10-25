import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class TorchCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_torch_coral');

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

    // Basal corallite skeleton
    final skeleton = Path()
      ..moveTo(base.dx - 12, base.dy)
      ..lineTo(base.dx + 12, base.dy)
      ..lineTo(base.dx + 8, base.dy - 16)
      ..lineTo(base.dx - 8, base.dy - 16)
      ..close();
    canvas.drawPath(skeleton, Paint()..color = const Color(0xFF5D4037));

    // Long Flowing Torch Tentacles with Glowing Spherical Tips
    const tentacleCount = 10;
    for (int i = 0; i < tentacleCount; i++) {
      final spreadAngle = -pi * 0.85 + (i * (pi * 0.7 / (tentacleCount - 1)));
      final wave = sin(animTime * 2.8 + i * 0.7) * 0.2;
      final curAngle = spreadAngle + wave;

      final tLength = 26.0 + (i % 3) * 5.0;

      canvas.save();
      canvas.translate(base.dx, base.dy - 16);
      canvas.rotate(curAngle);

      // Tentacle stalk
      final tentaclePath = Path()
        ..moveTo(-2.0, 0)
        ..cubicTo(-2.5, -tLength * 0.5, -1.5, -tLength * 0.8, 0, -tLength)
        ..cubicTo(1.5, -tLength * 0.8, 2.5, -tLength * 0.5, 2.0, 0)
        ..close();

      final stalkGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF33691E), // Olive bronze fleshy stem
          Color(0xFF689F38),
          Color(0xFF76FF03), // Fluorescent green tip transition
        ],
      ).createShader(tentaclePath.getBounds());
      canvas.drawPath(tentaclePath, Paint()..shader = stalkGrad);

      // Radioactive Gold / Lime Glowing Sphere Tip
      final tipPos = Offset(0, -tLength);
      final glowPaint = Paint()
        ..color = const Color(0xFFFFD600).withAlpha(190)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(tipPos, 3.5, glowPaint);
      canvas.drawCircle(tipPos, 2.4, Paint()..color = const Color(0xFFFFD600));
      canvas.drawCircle(Offset(tipPos.dx + 0.4, tipPos.dy - 0.4), 0.8, Paint()..color = Colors.white);

      canvas.restore();
    }

    canvas.restore();
  }
}
