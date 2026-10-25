import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class LeatherCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_leather_coral');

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

    final breathe = sin(animTime * 1.2) * 0.03;
    final marginRuffle = sin(animTime * 2.0) * 0.05;

    // --- 1. Thick Fleshy Toadstool Pedicel (Stalk) ---
    final stalkPath = Path()
      ..moveTo(base.dx - 12, base.dy)
      ..lineTo(base.dx + 12, base.dy)
      ..cubicTo(base.dx + 10, base.dy - 12, base.dx + 8, base.dy - 22, base.dx + 10, base.dy - 30)
      ..lineTo(base.dx - 10, base.dy - 30)
      ..cubicTo(base.dx - 8, base.dy - 22, base.dx - 10, base.dy - 12, base.dx - 12, base.dy)
      ..close();

    final stalkGrad = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: const [
        Color(0xFF6D4C41),
        Color(0xFF8D6E63),
        Color(0xFFA1887F),
      ],
    ).createShader(stalkPath.getBounds());
    canvas.drawPath(stalkPath, Paint()..shader = stalkGrad);

    // --- 2. Broad Undulating Mushroom Cap (Capitulum) ---
    final capCenter = Offset(base.dx, base.dy - 30);
    final capWidth = 46.0 * (1.0 + breathe);
    final capHeight = 16.0 * (1.0 + marginRuffle);

    final capRect = Rect.fromCenter(center: capCenter, width: capWidth, height: capHeight);
    final capGrad = RadialGradient(
      center: Alignment.center,
      radius: 0.85,
      colors: const [
        Color(0xFFD7CCC8), // Silvery tan dome
        Color(0xFFBCAAA4),
        Color(0xFF8D6E63), // Fold shadow
      ],
    ).createShader(capRect);
    canvas.drawOval(capRect, Paint()..shader = capGrad);

    // Ruffled scalloped rim edge
    final rimPaint = Paint()
      ..color = const Color(0xFF6D4C41)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawOval(capRect, rimPaint);

    // --- 3. Crown of Tiny Extended Flower Polyps ---
    final polypPaint = Paint()..color = const Color(0xFF81C784); // Pale mint green polyps
    final polypOffsets = [
      Offset(capCenter.dx - 14, capCenter.dy - 3),
      Offset(capCenter.dx - 8, capCenter.dy - 5),
      Offset(capCenter.dx, capCenter.dy - 4),
      Offset(capCenter.dx + 8, capCenter.dy - 5),
      Offset(capCenter.dx + 14, capCenter.dy - 3),
      Offset(capCenter.dx - 10, capCenter.dy + 2),
      Offset(capCenter.dx - 2, capCenter.dy + 3),
      Offset(capCenter.dx + 6, capCenter.dy + 2),
    ];

    for (int i = 0; i < polypOffsets.length; i++) {
      final p = polypOffsets[i];
      final polypPulse = 1.0 + 0.3 * sin(animTime * 3.0 + i);

      // Tiny polyp stalk & star tip
      canvas.drawLine(p, Offset(p.dx, p.dy - 3 * polypPulse), Paint()..color = Colors.white..strokeWidth = 0.8);
      canvas.drawCircle(Offset(p.dx, p.dy - 3 * polypPulse), 1.2, polypPaint);
    }

    canvas.restore();
  }
}
