import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class RibbonEelCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_ribbon_eel');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Smooth serpentine propulsion
    return baseSpeed * (1.0 + 0.15 * sin(animTime * 3.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Serpentine vertical waves
    component.position.y += sin(animTime * 2.5) * 0.3;
  }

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
    final center = Offset(w / 2, h / 2);

    canvas.save();
    if (isFacingLeft) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }

    final waveSpeed = animTime * 3.5;

    // --- 1. Continuous Ribbon Spine Points ---
    final spinePoints = <Offset>[];
    final dorsalPoints = <Offset>[];

    final startX = w * 0.82;
    final endX = w * 0.10;
    final segments = 28;

    for (int i = 0; i <= segments; i++) {
      final frac = i / segments.toDouble();
      final x = startX - frac * (startX - endX);
      final waveAmp = (4.0 + 12.0 * frac);
      final y = center.dy + sin(waveSpeed - frac * pi * 3.0) * waveAmp;

      spinePoints.add(Offset(x, y));
      // Dorsal ribbon crest is slightly above the spine
      dorsalPoints.add(Offset(x, y - 4));
    }

    // --- 2. Yellow Dorsal Ribbon Fin ---
    final finPath = Path()..moveTo(dorsalPoints.first.dx, dorsalPoints.first.dy);
    for (final pt in dorsalPoints) {
      finPath.lineTo(pt.dx, pt.dy);
    }
    final finPaint = Paint()
      ..color = const Color(0xFFFFD600)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(finPath, finPaint);

    // --- 3. Vibrant Electric Cobalt Body ---
    final bodyPath = Path()..moveTo(spinePoints.first.dx, spinePoints.first.dy);
    for (final pt in spinePoints) {
      bodyPath.lineTo(pt.dx, pt.dy);
    }
    final bodyPaint = Paint()
      ..color = const Color(0xFF2979FF)
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(bodyPath, bodyPaint);

    // --- 4. Flared Head with Nostril Horns & Mouth ---
    final headPt = spinePoints.first;
    canvas.save();
    canvas.translate(headPt.dx, headPt.dy);

    // Eel head profile
    final headPath = Path()
      ..moveTo(0, -4)
      ..lineTo(14, -2) // Upper jaw
      ..lineTo(10, 0)  // Gape mouth
      ..lineTo(13, 2)  // Lower jaw
      ..lineTo(0, 4)
      ..close();
    canvas.drawPath(headPath, Paint()..color = const Color(0xFF2979FF));

    // Flared trumpet nostril horns (fan-like)
    final hornPaint = Paint()..color = const Color(0xFFFFD600);
    canvas.drawOval(const Rect.fromLTWH(11, -6, 5, 3), hornPaint);
    canvas.drawOval(const Rect.fromLTWH(11, 3, 5, 3), hornPaint);

    // Bright curious eye
    canvas.drawCircle(const Offset(4, -2), 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(4, -2), 1.2, Paint()..color = const Color(0xFFFFEA00));
    canvas.drawCircle(const Offset(4.5, -2.5), 0.6, Paint()..color = Colors.white);

    canvas.restore();

    canvas.restore();
  }
}
