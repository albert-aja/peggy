import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SandSiftingGobyCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_sand_sifting_goby');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Low, hovering, scooping dart
    final dart = sin(animTime * 4.5) > 0.6 ? 1.35 : 0.85;
    return baseSpeed * dart;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.5) * 0.15;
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

    final tailWag = sin(animTime * 10.0) * 0.22;

    // --- 1. Rounded White Caudal Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 22, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..quadraticBezierTo(-15, 0, -12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = Colors.white);
    canvas.restore();

    // --- 2. Chalk-White Elongated Goby Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 24, center.dy) // Blunt snout / mouth
      ..lineTo(center.dx + 18, center.dy - 7)
      ..lineTo(center.dx - 6, center.dy - 7)
      ..lineTo(center.dx - 22, center.dy)
      ..lineTo(center.dx - 6, center.dy + 7)
      ..lineTo(center.dx + 18, center.dy + 7)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.centerRight,
      end: Alignment.centerLeft,
      colors: const [
        Color(0xFFFFF9C4), // Golden sunny head wash
        Colors.white,
        Color(0xFFECEFF1),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // --- 3. Brilliant Electric Cyan Cheek Stripes ---
    final stripePaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final s1 = Path()
      ..moveTo(center.dx + 23, center.dy + 2)
      ..lineTo(center.dx + 12, center.dy + 3);
    canvas.drawPath(s1, stripePaint);

    final s2 = Path()
      ..moveTo(center.dx + 21, center.dy - 3)
      ..lineTo(center.dx + 14, center.dy - 4);
    canvas.drawPath(s2, stripePaint);

    // Cyan opercle spot
    canvas.drawCircle(Offset(center.dx + 8, center.dy + 1), 1.5, Paint()..color = const Color(0xFF00E5FF));

    // Dorsal fins (tall sail-like first dorsal)
    final dorsalPath = Path()
      ..moveTo(center.dx + 10, center.dy - 7)
      ..lineTo(center.dx + 4, center.dy - 16)
      ..lineTo(center.dx + 2, center.dy - 7)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = Colors.white);

    // Pectoral fin
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx + 8, center.dy + 5), width: 7, height: 4),
      Paint()..color = Colors.white.withAlpha(200),
    );

    // Eye
    final eyePos = Offset(center.dx + 16, center.dy - 4);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.2, Paint()..color = const Color(0xFF00E5FF));
    canvas.drawCircle(Offset(eyePos.dx + 0.4, eyePos.dy - 0.4), 0.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
