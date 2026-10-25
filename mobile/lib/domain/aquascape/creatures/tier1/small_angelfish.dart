import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SmallAngelfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_small_angelfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    return baseSpeed * (1.0 + 0.18 * sin(animTime * 3.8));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.2) * 0.22;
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

    final tailWag = sin(animTime * 8.0) * 0.22;

    // --- 1. Deep Violet Caudal Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 20, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..quadraticBezierTo(-14, 0, -12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFF4A148C));
    // Electric blue tail edge
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = const Color(0xFF00E5FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // --- 2. High Disc-like Oval Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 22, center.dy) // Snout
      ..cubicTo(center.dx + 12, center.dy - 16, center.dx - 6, center.dy - 15, center.dx - 20, center.dy)
      ..cubicTo(center.dx - 6, center.dy + 15, center.dx + 12, center.dy + 16, center.dx + 22, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: const [
        Color(0xFF4A148C), // Midnight purple tail & head
        Color(0xFFFF6D00), // Vibrant orange coral beauty flank
        Color(0xFF7B1FA2),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Deep purple vertical tiger tiger bars on orange flank
    final barPaint = Paint()
      ..color = const Color(0xFF4A148C)
      ..strokeWidth = 1.6;
    for (int i = 0; i < 4; i++) {
      final bx = center.dx - 4 + i * 4.5;
      canvas.drawLine(Offset(bx, center.dy - 9), Offset(bx, center.dy + 9), barPaint);
    }

    // --- 3. Long Regal Dorsal & Ventral Fins with Electric Cyan Margin ---
    final dorsalPath = Path()
      ..moveTo(center.dx + 6, center.dy - 14)
      ..lineTo(center.dx - 18, center.dy - 12)
      ..lineTo(center.dx - 16, center.dy - 7)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF4A148C));
    canvas.drawPath(
      dorsalPath,
      Paint()
        ..color = const Color(0xFF00E5FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Eye
    final eyePos = Offset(center.dx + 14, center.dy - 2);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFF00E5FF));

    canvas.restore();
  }
}
