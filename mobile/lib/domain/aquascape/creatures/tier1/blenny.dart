import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BlennyCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_blenny');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Quick hopping and perching bursts
    final hop = sin(animTime * 4.0) > 0.7 ? 1.5 : 0.8;
    return baseSpeed * hop;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 3.5) * 0.16;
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

    // --- 1. Rounded Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-10, -7)
      ..quadraticBezierTo(-13, 0, -10, 7)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFF8D6E63));
    canvas.restore();

    // --- 2. Mottled Elongated Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 18, center.dy + 2) // Blunt snout / mouth
      ..lineTo(center.dx + 16, center.dy - 7)
      ..lineTo(center.dx - 6, center.dy - 7)
      ..lineTo(center.dx - 18, center.dy)
      ..lineTo(center.dx - 6, center.dy + 7)
      ..lineTo(center.dx + 14, center.dy + 7)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFA1887F),
        Color(0xFF8D6E63),
        Color(0xFF6D4C41),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Mottled algae speckles on flank
    final specklePaint = Paint()..color = const Color(0xFF66BB6A).withAlpha(160);
    canvas.drawCircle(Offset(center.dx + 6, center.dy - 2), 1.2, specklePaint);
    canvas.drawCircle(Offset(center.dx, center.dy + 2), 1.4, specklePaint);
    canvas.drawCircle(Offset(center.dx - 8, center.dy - 3), 1.2, specklePaint);

    // Continuous notched dorsal fin
    final dorsalPath = Path()
      ..moveTo(center.dx + 10, center.dy - 7)
      ..lineTo(center.dx - 14, center.dy - 7)
      ..lineTo(center.dx - 12, center.dy - 3)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF795548));

    // --- 3. Comical Eyelash Cirri & Big Curious Eyes ---
    final eyePos = Offset(center.dx + 12, center.dy - 5);
    canvas.drawCircle(eyePos, 3.0, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.4, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.5, Paint()..color = Colors.white);

    // Eyelash cirri branching on top of eye
    final cirriPath = Path()
      ..moveTo(eyePos.dx, eyePos.dy - 3)
      ..lineTo(eyePos.dx - 2, eyePos.dy - 7)
      ..lineTo(eyePos.dx + 2, eyePos.dy - 7);
    canvas.drawPath(
      cirriPath,
      Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke,
    );

    // Pectoral resting fin
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx + 6, center.dy + 6), width: 7, height: 4),
      Paint()..color = const Color(0xFF8D6E63),
    );

    canvas.restore();
  }
}
