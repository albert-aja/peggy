import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class FrogfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_frogfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Sedentary stalker; slow waddling steps with sudden strikes
    final waddle = sin(animTime * 2.0);
    return baseSpeed * (0.8 + 0.3 * (waddle > 0 ? waddle : 0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 1.6) * 0.12;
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

    final lureWiggle = sin(animTime * 6.0) * 0.3;
    final breathe = sin(animTime * 2.0) * 0.04;

    // --- 1. Chunky Fan Caudal Tail ---
    final tailPath = Path()
      ..moveTo(center.dx - 18, center.dy)
      ..lineTo(center.dx - 28, center.dy - 10)
      ..lineTo(center.dx - 26, center.dy)
      ..lineTo(center.dx - 28, center.dy + 10)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFF57F17));

    // --- 2. Illicium & Esca (Fishing Pole & Lure) ---
    final polePath = Path()
      ..moveTo(center.dx + 12, center.dy - 15)
      ..quadraticBezierTo(center.dx + 18, center.dy - 28 + lureWiggle * 5, center.dx + 26, center.dy - 24 + lureWiggle * 8);
    canvas.drawPath(
      polePath,
      Paint()
        ..color = const Color(0xFF795548)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke,
    );

    // Esca bait pom-pom
    final escaPos = Offset(center.dx + 26, center.dy - 24 + lureWiggle * 8);
    canvas.drawCircle(escaPos, 2.5, Paint()..color = const Color(0xFFFF5252));
    canvas.drawCircle(escaPos, 1.2, Paint()..color = Colors.white);

    // --- 3. Lumpy Plump Frog-like Body ---
    final bodyRect = Rect.fromCenter(center: Offset(center.dx, center.dy + 2), width: 38 * (1.0 + breathe), height: 32 * (1.0 + breathe));
    final bodyPath = Path()
      ..moveTo(center.dx + 16, center.dy - 12)
      ..cubicTo(center.dx + 20, center.dy, center.dx + 18, center.dy + 14, center.dx + 6, center.dy + 16)
      ..cubicTo(center.dx - 10, center.dy + 18, center.dx - 18, center.dy + 10, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 18, center.dy - 12, center.dx - 2, center.dy - 16, center.dx + 16, center.dy - 12)
      ..close();

    final bodyGrad = RadialGradient(
      center: const Alignment(-0.2, -0.3),
      radius: 0.9,
      colors: const [
        Color(0xFFFFD54F), // Canary yellow mottled skin
        Color(0xFFFFB300),
        Color(0xFFF57F17), // Deep amber folds
      ],
    ).createShader(bodyRect);
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Mottled Camouflage Spots & Warts
    final wartPaint = Paint()..color = const Color(0xFF795548).withAlpha(150);
    final warts = [
      Offset(center.dx - 8, center.dy - 6),
      Offset(center.dx + 4, center.dy + 2),
      Offset(center.dx - 10, center.dy + 6),
      Offset(center.dx + 10, center.dy - 4),
      Offset(center.dx - 2, center.dy - 10),
    ];
    for (final wt in warts) {
      canvas.drawCircle(wt, 1.8, wartPaint);
    }

    // --- 4. Arm-like Pectoral "Leg-Fin" ---
    final armPath = Path()
      ..moveTo(center.dx + 4, center.dy + 6)
      ..lineTo(center.dx + 2, center.dy + 16)
      ..lineTo(center.dx + 8, center.dy + 18)
      ..lineTo(center.dx + 6, center.dy + 8)
      ..close();
    canvas.drawPath(armPath, Paint()..color = const Color(0xFFFFA000));

    // Big Grumpy Mouth & Disguised Eye
    final mouthPath = Path()
      ..moveTo(center.dx + 18, center.dy + 6)
      ..lineTo(center.dx + 10, center.dy + 10);
    canvas.drawPath(
      mouthPath,
      Paint()
        ..color = const Color(0xFFBF360C)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    final eyePos = Offset(center.dx + 10, center.dy - 6);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = const Color(0xFFF57F17));
    canvas.drawCircle(eyePos, 1.2, Paint()..color = Colors.black);

    canvas.restore();
  }
}
