import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BoxfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_boxfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Rigid box hovering with rapid tiny fin propulsion
    return baseSpeed * (1.0 + 0.1 * sin(animTime * 6.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Micro-wobble typical of ostraciiform locomotion
    component.position.y += sin(animTime * 4.0) * 0.18;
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

    final finFlutter = sin(animTime * 14.0) * 0.35;
    final tailWag = sin(animTime * 7.0) * 0.22;

    // --- 1. Tiny Rounded Fan Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..quadraticBezierTo(-14, 0, -12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFD600));
    canvas.drawCircle(const Offset(-8, 0), 1.2, Paint()..color = Colors.black);
    canvas.restore();

    // --- 2. Rigid Cubic / Boxy Carapace ---
    final boxRect = Rect.fromCenter(center: center, width: 34, height: 26);
    final boxPath = Path()
      ..moveTo(center.dx + 16, center.dy - 10)
      ..lineTo(center.dx - 14, center.dy - 12)
      ..lineTo(center.dx - 18, center.dy)
      ..lineTo(center.dx - 14, center.dy + 12)
      ..lineTo(center.dx + 16, center.dy + 10)
      ..lineTo(center.dx + 18, center.dy)
      ..close();

    final boxGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFFFFF00), // Sunny yellow carapace
        Color(0xFFFFEA00),
        Color(0xFFFFC400), // Shaded underbelly
      ],
    ).createShader(boxRect);
    canvas.drawPath(boxPath, Paint()..shader = boxGrad);

    // Carapace outline ridge
    final ridgePaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(boxPath, ridgePaint);

    // --- 3. Bold Black Polka Dots ---
    final dotOffsets = [
      Offset(center.dx + 6, center.dy - 5),
      Offset(center.dx - 4, center.dy - 6),
      Offset(center.dx + 10, center.dy + 4),
      Offset(center.dx, center.dy + 2),
      Offset(center.dx - 10, center.dy - 2),
      Offset(center.dx - 6, center.dy + 6),
    ];
    for (final p in dotOffsets) {
      canvas.drawCircle(p, 1.8, Paint()..color = Colors.black);
      canvas.drawCircle(Offset(p.dx + 0.3, p.dy - 0.3), 0.6, Paint()..color = Colors.white);
    }

    // --- 4. Fluttering Pectoral & Dorsal Fins ---
    canvas.save();
    canvas.translate(center.dx + 2, center.dy + 4);
    canvas.rotate(finFlutter);
    final pecPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-6, 4)
      ..lineTo(-5, 6)
      ..close();
    canvas.drawPath(pecPath, Paint()..color = const Color(0xFFFFD600).withAlpha(200));
    canvas.restore();

    // Dorsal & anal tiny fins
    canvas.drawCircle(Offset(center.dx - 10, center.dy - 12), 2.5, Paint()..color = const Color(0xFFFFD600));
    canvas.drawCircle(Offset(center.dx - 10, center.dy + 12), 2.5, Paint()..color = const Color(0xFFFFD600));

    // --- 5. Cute Puckered Lips & Big Curious Eye ---
    // Pouty mouth
    canvas.drawCircle(Offset(center.dx + 19, center.dy), 2.0, Paint()..color = const Color(0xFFFFAB00));
    canvas.drawCircle(Offset(center.dx + 19, center.dy), 1.0, Paint()..color = const Color(0xFFBF360C));

    // Eye
    final eyePos = Offset(center.dx + 11, center.dy - 4);
    canvas.drawCircle(eyePos, 3.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.5, Paint()..color = const Color(0xFFFFD600));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.6, Paint()..color = Colors.white);

    canvas.restore();
  }
}
