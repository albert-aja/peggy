import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class MarlinSharkCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_marlin_shark');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Lightning-fast pelagic hunter with burst surges
    final surge = sin(animTime * 3.5);
    return baseSpeed * (surge > 0.4 ? 1.4 : 0.9);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 2.8) * 0.35;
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

    final tailWag = sin(animTime * 7.0) * 0.22;

    // --- 1. Crescent Caudal Fin (Tail) ---
    canvas.save();
    canvas.translate(center.dx - 45, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-26, -24)
      ..quadraticBezierTo(-18, 0, -26, 24)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFF0D47A1));
    canvas.restore();

    // --- 2. High Cobalt Sail Dorsal Fin ---
    final sailPath = Path()
      ..moveTo(center.dx - 22, center.dy - 10)
      ..quadraticBezierTo(center.dx - 5, center.dy - 35, center.dx + 18, center.dy - 12)
      ..close();
    final sailGrad = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: const [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF82B1FF)],
    ).createShader(sailPath.getBounds());
    canvas.drawPath(sailPath, Paint()..shader = sailGrad);

    // Sail spines
    final spinePaint = Paint()
      ..color = const Color(0xFF82B1FF).withAlpha(180)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 5; i++) {
      final sx = center.dx - 18 + i * 7.0;
      canvas.drawLine(Offset(sx, center.dy - 10), Offset(sx + 3, center.dy - 26), spinePaint);
    }

    // --- 3. Streamlined Pelagic Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 52, center.dy) // Rostrum tip
      ..lineTo(center.dx + 28, center.dy - 7)
      ..cubicTo(center.dx + 10, center.dy - 15, center.dx - 20, center.dy - 13, center.dx - 45, center.dy)
      ..cubicTo(center.dx - 20, center.dy + 13, center.dx + 10, center.dy + 12, center.dx + 28, center.dy + 5)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF0D47A1), // Deep ocean cobalt
        Color(0xFF1976D2), // Royal blue lateral band
        Color(0xFFECEFF1), // Silver countershaded belly
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Lateral iridescent stripes
    final stripePaint = Paint()
      ..color = const Color(0xFF82B1FF).withAlpha(140)
      ..strokeWidth = 1.5;
    for (int i = 0; i < 4; i++) {
      final x = center.dx - 12 + i * 9.0;
      canvas.drawLine(Offset(x, center.dy - 7), Offset(x - 4, center.dy + 5), stripePaint);
    }

    // --- 4. Long Sharp Rostrum (Spear) ---
    final spearPath = Path()
      ..moveTo(center.dx + 28, center.dy - 2)
      ..lineTo(center.dx + 65, center.dy - 1)
      ..lineTo(center.dx + 28, center.dy + 1)
      ..close();
    canvas.drawPath(spearPath, Paint()..color = const Color(0xFF0A347B));

    // --- 5. Pectoral Fin ---
    final pecPath = Path()
      ..moveTo(center.dx + 12, center.dy + 4)
      ..lineTo(center.dx - 10, center.dy + 18)
      ..lineTo(center.dx - 4, center.dy + 6)
      ..close();
    canvas.drawPath(pecPath, Paint()..color = const Color(0xFF1565C0));

    // Eye
    final eyePos = Offset(center.dx + 22, center.dy - 2);
    canvas.drawCircle(eyePos, 3.0, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.4, Paint()..color = const Color(0xFF82B1FF));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.6, Paint()..color = Colors.white);

    canvas.restore();
  }
}
