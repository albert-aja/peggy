import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BanggaiCardinalfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_banggai_cardinalfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    return baseSpeed * (1.0 + 0.12 * sin(animTime * 2.8));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 2.5) * 0.18;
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

    final finWave = sin(animTime * 5.0) * 0.15;
    final tailWag = sin(animTime * 6.0) * 0.18;

    // --- 1. Deeply Forked Tasseled Caudal Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 22, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-18, -14)
      ..lineTo(-24, -18) // Upper filament
      ..lineTo(-12, 0)
      ..lineTo(-24, 18) // Lower filament
      ..lineTo(-18, 14)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = Colors.black);
    canvas.restore();

    // --- 2. High Trailing Dorsal & Ventral Streamer Fins ---
    final dorsalPath = Path()
      ..moveTo(center.dx - 2, center.dy - 12)
      ..lineTo(center.dx - 12, center.dy - 28 + finWave * 5)
      ..lineTo(center.dx - 14, center.dy - 12)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = Colors.black);

    final analPath = Path()
      ..moveTo(center.dx - 4, center.dy + 12)
      ..lineTo(center.dx - 14, center.dy + 28 - finWave * 5)
      ..lineTo(center.dx - 16, center.dy + 12)
      ..close();
    canvas.drawPath(analPath, Paint()..color = Colors.black);

    // --- 3. Silver Compressed Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 22, center.dy)
      ..cubicTo(center.dx + 14, center.dy - 16, center.dx - 8, center.dy - 15, center.dx - 22, center.dy)
      ..cubicTo(center.dx - 8, center.dy + 15, center.dx + 14, center.dy + 16, center.dx + 22, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFECEFF1), // Shimmering silver
        Color(0xFFCFD8DC),
        Color(0xFF90A4AE),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // --- 4. Vertical Black Bars & White Pearl Dots ---
    final barPaint = Paint()..color = Colors.black;
    // Bar 1 (Eye bar)
    canvas.drawRect(Rect.fromLTWH(center.dx + 10, center.dy - 14, 4.5, 28), barPaint);
    // Bar 2 (Mid-body bar)
    canvas.drawRect(Rect.fromLTWH(center.dx - 2, center.dy - 15, 5.0, 30), barPaint);
    // Bar 3 (Peduncle bar)
    canvas.drawRect(Rect.fromLTWH(center.dx - 16, center.dy - 8, 4.0, 16), barPaint);

    // Shimmering Pearl Specks
    final pearlPaint = Paint()..color = const Color(0xFF80DEEA);
    final pearlOffsets = [
      Offset(center.dx + 12, center.dy - 8),
      Offset(center.dx + 12, center.dy + 8),
      Offset(center.dx, center.dy - 10),
      Offset(center.dx, center.dy),
      Offset(center.dx, center.dy + 10),
      Offset(center.dx - 14, center.dy - 4),
      Offset(center.dx - 14, center.dy + 4),
    ];
    for (final p in pearlOffsets) {
      canvas.drawCircle(p, 1.0, pearlPaint);
      canvas.drawCircle(p, 0.5, Paint()..color = Colors.white);
    }

    // Large nocturnal eye
    final eyePos = Offset(center.dx + 12, center.dy - 1);
    canvas.drawCircle(eyePos, 3.5, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.8, Paint()..color = const Color(0xFF4DD0E1));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.7, Paint()..color = Colors.white);

    canvas.restore();
  }
}
