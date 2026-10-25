import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class FeatherCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_feather_coral');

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
    final base = Offset(w / 2, h * 0.92);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.92 * (1.0 - item.baseScale) / item.baseScale);

    final sway = sin(animTime * 1.5) * 0.08;
    final pulse = 0.75 + 0.25 * sin(animTime * 2.0);

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(sway);

    // --- 1. Central Peduncle & Rachis (Quill Spine) ---
    final rachisPath = Path()
      ..moveTo(0, 4)
      ..lineTo(-2, -54)
      ..lineTo(0, -60)
      ..lineTo(2, -54)
      ..close();
    canvas.drawPath(rachisPath, Paint()..color = const Color(0xFF512DA8));

    // --- 2. Bilateral Feather Barbs (Pinnules) ---
    const barbsPerSide = 10;
    final barbPaint = Paint()
      ..color = const Color(0xFF7C4DFF)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = const Color(0xFFB388FF).withAlpha((180 * pulse).toInt())
      ..strokeWidth = 1.0;

    for (int i = 0; i < barbsPerSide; i++) {
      final y = -14.0 - i * 4.2;
      final barbLen = (18.0 - (i - 4).abs() * 2.2).clamp(6.0, 18.0);
      final barbWave = sin(animTime * 2.5 + i * 0.4) * 1.5;

      // Right barb
      final rBarb = Path()
        ..moveTo(1, y)
        ..quadraticBezierTo(barbLen * 0.6, y - 4 + barbWave, barbLen, y - 8 + barbWave);
      canvas.drawPath(rBarb, barbPaint);
      canvas.drawPath(rBarb, glowPaint);

      // Bioluminescent tip dot
      canvas.drawCircle(Offset(barbLen, y - 8 + barbWave), 1.2, Paint()..color = const Color(0xFFEDE7F6));

      // Left barb
      final lBarb = Path()
        ..moveTo(-1, y)
        ..quadraticBezierTo(-barbLen * 0.6, y - 4 + barbWave, -barbLen, y - 8 + barbWave);
      canvas.drawPath(lBarb, barbPaint);
      canvas.drawPath(lBarb, glowPaint);

      canvas.drawCircle(Offset(-barbLen, y - 8 + barbWave), 1.2, Paint()..color = const Color(0xFFEDE7F6));
    }

    // Glowing plume crest
    final crest = Offset(0, -60);
    final plumeGlow = Paint()
      ..color = const Color(0xFFB388FF).withAlpha((190 * pulse).toInt())
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    canvas.drawCircle(crest, 4.0, plumeGlow);
    canvas.drawCircle(crest, 1.8, Paint()..color = Colors.white);

    canvas.restore();
    canvas.restore();
  }
}
