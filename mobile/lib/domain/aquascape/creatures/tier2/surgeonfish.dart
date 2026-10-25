import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SurgeonfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_surgeonfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Energetic, nimble burst swimming
    return baseSpeed * (1.0 + 0.25 * sin(animTime * 4.5));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.8) * 0.22;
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

    final tailWag = sin(animTime * 8.0) * 0.25;

    // --- 1. Bright Yellow Triangular Caudal Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 24, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-18, -14)
      ..lineTo(-14, 0)
      ..lineTo(-18, 14)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFEA00));
    // Black tail margins
    final marginPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(tailPath, marginPaint);
    canvas.restore();

    // --- 2. Royal Blue Oval Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 25, center.dy) // Snout
      ..cubicTo(center.dx + 16, center.dy - 18, center.dx - 8, center.dy - 17, center.dx - 24, center.dy)
      ..cubicTo(center.dx - 8, center.dy + 17, center.dx + 16, center.dy + 18, center.dx + 25, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF2979FF), // Vibrant electric highlight
        Color(0xFF1976D2), // Royal blue body
        Color(0xFF0D47A1), // Abyssal shadow
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // --- 3. Iconic Black Palette Curve & Yellow Wedge ---
    // Black marking loops from eye back towards tail
    final blackMarking = Path()
      ..moveTo(center.dx + 14, center.dy - 6)
      ..cubicTo(center.dx + 2, center.dy - 14, center.dx - 12, center.dy - 14, center.dx - 20, center.dy - 4)
      ..lineTo(center.dx - 22, center.dy + 2)
      ..cubicTo(center.dx - 16, center.dy + 10, center.dx - 2, center.dy + 10, center.dx + 10, center.dy + 2)
      ..cubicTo(center.dx - 2, center.dy + 4, center.dx - 12, center.dy - 4, center.dx + 14, center.dy - 6)
      ..close();
    canvas.drawPath(blackMarking, Paint()..color = Colors.black);

    // Yellow wedge encroaching into the tail peduncle
    final yellowWedge = Path()
      ..moveTo(center.dx - 14, center.dy - 8)
      ..lineTo(center.dx - 24, center.dy)
      ..lineTo(center.dx - 14, center.dy + 8)
      ..close();
    canvas.drawPath(yellowWedge, Paint()..color = const Color(0xFFFFEA00));

    // Dorsal & anal fins (dark with royal blue edge)
    final dorsalPath = Path()
      ..moveTo(center.dx + 6, center.dy - 16)
      ..lineTo(center.dx - 18, center.dy - 14)
      ..lineTo(center.dx - 16, center.dy - 10)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF0D47A1));

    // Pectoral Fin flutter
    final pecFlap = sin(animTime * 10.0) * 0.2;
    canvas.save();
    canvas.translate(center.dx + 5, center.dy + 2);
    canvas.rotate(pecFlap);
    final pecPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-8, 6)
      ..lineTo(-6, 8)
      ..close();
    canvas.drawPath(pecPath, Paint()..color = const Color(0xFFFFEA00));
    canvas.restore();

    // Eye
    final eyePos = Offset(center.dx + 16, center.dy - 4);
    canvas.drawCircle(eyePos, 2.8, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.2, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
