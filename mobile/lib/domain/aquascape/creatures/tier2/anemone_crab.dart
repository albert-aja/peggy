import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class AnemoneCrabCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_anemone_crab');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Gentle sway anchored in anemone tentacles
    return baseSpeed * (0.9 + 0.2 * sin(animTime * 2.5));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Clinging comfortably to host anemone
    component.position.y += sin(animTime * 2.0) * 0.15;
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
    canvas.scale(item.baseScale, item.baseScale);

    final fanWave = sin(animTime * 5.0) * 0.25;

    // --- 1. Porcelain White Legs with Burgundy Specks ---
    final legPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final legSpotPaint = Paint()..color = const Color(0xFFC2185B);

    for (int i = 0; i < 3; i++) {
      final lx = center.dx - 6 + i * 6.5;
      final wave = sin(animTime * 3.5 + i) * 2.0;
      // Top leg
      final p1 = Path()
        ..moveTo(lx, center.dy - 6)
        ..lineTo(lx - 2, center.dy - 15 + wave)
        ..lineTo(lx - 6, center.dy - 18 + wave);
      canvas.drawPath(p1, legPaint);
      canvas.drawCircle(Offset(lx - 2, center.dy - 15 + wave), 1.0, legSpotPaint);

      // Bottom leg
      final p2 = Path()
        ..moveTo(lx, center.dy + 6)
        ..lineTo(lx - 2, center.dy + 15 - wave)
        ..lineTo(lx - 6, center.dy + 18 - wave);
      canvas.drawPath(p2, legPaint);
      canvas.drawCircle(Offset(lx - 2, center.dy + 15 - wave), 1.0, legSpotPaint);
    }

    // --- 2. Broad Flat Oval Porcelain Carapace ---
    final carapaceRect = Rect.fromCenter(center: center, width: 26, height: 20);
    canvas.drawOval(
      carapaceRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
        ).createShader(carapaceRect),
    );
    canvas.drawOval(
      carapaceRect,
      Paint()
        ..color = const Color(0xFFF48FB1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Burgundy leopard speckles on carapace
    final spots = [
      Offset(center.dx + 5, center.dy - 4),
      Offset(center.dx - 5, center.dy - 4),
      Offset(center.dx, center.dy - 2),
      Offset(center.dx + 6, center.dy + 4),
      Offset(center.dx - 6, center.dy + 4),
      Offset(center.dx, center.dy + 5),
    ];
    for (final s in spots) {
      canvas.drawCircle(s, 1.4, legSpotPaint);
    }

    // --- 3. Fan-like Plankton-Casting Mouthparts (Maxillipeds) ---
    canvas.save();
    canvas.translate(center.dx + 13, center.dy);
    canvas.rotate(fanWave);
    final fanPath = Path()
      ..moveTo(0, 0)
      ..lineTo(6, -6)
      ..lineTo(8, -4)
      ..lineTo(6, 0)
      ..lineTo(8, 4)
      ..lineTo(6, 6)
      ..close();
    canvas.drawPath(fanPath, Paint()..color = const Color(0xFFF48FB1).withAlpha(220));
    canvas.restore();

    // --- 4. Broad Flat Porcelain Claws ---
    // Right claw
    final claw1 = Path()
      ..moveTo(center.dx + 8, center.dy - 7)
      ..lineTo(center.dx + 16, center.dy - 12)
      ..lineTo(center.dx + 22, center.dy - 8)
      ..lineTo(center.dx + 14, center.dy - 2)
      ..close();
    canvas.drawPath(claw1, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(center.dx + 16, center.dy - 8), 1.3, legSpotPaint);

    // Left claw
    final claw2 = Path()
      ..moveTo(center.dx + 8, center.dy + 7)
      ..lineTo(center.dx + 16, center.dy + 12)
      ..lineTo(center.dx + 22, center.dy + 8)
      ..lineTo(center.dx + 14, center.dy + 2)
      ..close();
    canvas.drawPath(claw2, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(center.dx + 16, center.dy + 8), 1.3, legSpotPaint);

    // Stalk eyes
    canvas.drawCircle(Offset(center.dx + 11, center.dy - 5), 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx + 11, center.dy + 5), 1.8, Paint()..color = Colors.black);

    canvas.restore();
  }
}
