import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class ButterflyfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_butterflyfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Fluttering, graceful reef pecking pace
    return baseSpeed * (1.0 + 0.2 * sin(animTime * 3.6));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.0) * 0.25;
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

    final tailWag = sin(animTime * 6.0) * 0.2;

    // --- 1. Rounded Yellow Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 22, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-14, -10)
      ..quadraticBezierTo(-16, 0, -14, 10)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFD600));
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // --- 2. High Triangular Dorsal & Ventral Fin Extensions ---
    final finPath = Path()
      ..moveTo(center.dx - 5, center.dy - 20)
      ..lineTo(center.dx - 18, center.dy - 26) // Trailing filament
      ..lineTo(center.dx - 20, center.dy - 8)
      ..close();
    canvas.drawPath(finPath, Paint()..color = const Color(0xFFFFD600));

    final ventralFin = Path()
      ..moveTo(center.dx - 2, center.dy + 18)
      ..lineTo(center.dx - 16, center.dy + 14)
      ..lineTo(center.dx - 10, center.dy + 6)
      ..close();
    canvas.drawPath(ventralFin, Paint()..color = const Color(0xFFFFD600));

    // --- 3. Disc-like Compressed White Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 26, center.dy) // Pointed beak
      ..cubicTo(center.dx + 15, center.dy - 22, center.dx - 5, center.dy - 20, center.dx - 22, center.dy)
      ..cubicTo(center.dx - 5, center.dy + 20, center.dx + 15, center.dy + 22, center.dx + 26, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Colors.white,
        Color(0xFFFFF9C4),
        Color(0xFFFFEE58),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Chevron stripes on flank
    final chevronPaint = Paint()
      ..color = const Color(0xFFCFD8DC)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < 3; i++) {
      final cx = center.dx - 8 + i * 6.0;
      final cPath = Path()
        ..moveTo(cx, center.dy - 12)
        ..lineTo(cx + 4, center.dy)
        ..lineTo(cx, center.dy + 12);
      canvas.drawPath(cPath, chevronPaint);
    }

    // Black ocular eye bar
    final ocularBar = Path()
      ..moveTo(center.dx + 16, center.dy - 16)
      ..lineTo(center.dx + 12, center.dy + 16)
      ..lineTo(center.dx + 8, center.dy + 16)
      ..lineTo(center.dx + 12, center.dy - 16)
      ..close();
    canvas.drawPath(ocularBar, Paint()..color = Colors.black);

    // False eye-spot on posterior dorsal
    canvas.drawCircle(Offset(center.dx - 14, center.dy - 12), 3.2, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx - 14, center.dy - 12), 1.2, Paint()..color = Colors.white);

    // Real eye inside ocular bar
    final eyePos = Offset(center.dx + 13, center.dy - 2);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFFFFD600));

    // Delicate beak tip
    canvas.drawCircle(Offset(center.dx + 26, center.dy), 1.5, Paint()..color = Colors.black);

    canvas.restore();
  }
}
