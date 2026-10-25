import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class MoorishIdolCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_moorish_idol');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    return baseSpeed * (1.0 + 0.15 * sin(animTime * 3.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 2.5) * 0.25;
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

    final pennantWave = sin(animTime * 4.0) * 0.15;
    final tailWag = sin(animTime * 5.0) * 0.2;

    // --- 1. Long Trailing White Dorsal Pennant Filament ---
    final pennantPath = Path()
      ..moveTo(center.dx - 2, center.dy - 24)
      ..cubicTo(
        center.dx - 25,
        center.dy - 38 + pennantWave * 15,
        center.dx - 45,
        center.dy - 45 - pennantWave * 10,
        center.dx - 65,
        center.dy - 35 + pennantWave * 20,
      );
    final pennantPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(pennantPath, pennantPaint);

    // --- 2. Black Caudal Tail Fin with White Margin ---
    canvas.save();
    canvas.translate(center.dx - 24, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-14, -12)
      ..lineTo(-12, 0)
      ..lineTo(-14, 12)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = Colors.black);
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // --- 3. High Triangular Disc Body with Extended Beak ---
    final bodyPath = Path()
      ..moveTo(center.dx + 28, center.dy) // Tubular beak tip
      ..lineTo(center.dx + 18, center.dy - 4)
      ..lineTo(center.dx - 2, center.dy - 24) // Dorsal spine apex
      ..lineTo(center.dx - 22, center.dy - 2)
      ..lineTo(center.dx - 24, center.dy)
      ..lineTo(center.dx - 22, center.dy + 2)
      ..lineTo(center.dx - 4, center.dy + 24) // Anal fin apex
      ..lineTo(center.dx + 16, center.dy + 6)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = Colors.white);

    // --- 4. Bold Black & Yellow Vertical Bars ---
    // Bar 1: Ocular bar behind yellow snout
    final ocularBar = Path()
      ..moveTo(center.dx + 16, center.dy - 12)
      ..lineTo(center.dx + 6, center.dy - 20)
      ..lineTo(center.dx + 2, center.dy + 20)
      ..lineTo(center.dx + 10, center.dy + 12)
      ..close();
    canvas.drawPath(ocularBar, Paint()..color = Colors.black);

    // Bar 2: Yellow central saddle
    final yellowBar = Path()
      ..moveTo(center.dx + 6, center.dy - 20)
      ..lineTo(center.dx - 8, center.dy - 22)
      ..lineTo(center.dx - 10, center.dy + 22)
      ..lineTo(center.dx + 2, center.dy + 20)
      ..close();
    canvas.drawPath(yellowBar, Paint()..color = const Color(0xFFFFEB3B));

    // Bar 3: Posterior black flank bar
    final postBar = Path()
      ..moveTo(center.dx - 8, center.dy - 22)
      ..lineTo(center.dx - 18, center.dy - 10)
      ..lineTo(center.dx - 18, center.dy + 10)
      ..lineTo(center.dx - 10, center.dy + 22)
      ..close();
    canvas.drawPath(postBar, Paint()..color = Colors.black);

    // Yellow snout patch with orange saddle
    final snoutPath = Path()
      ..moveTo(center.dx + 28, center.dy)
      ..lineTo(center.dx + 18, center.dy - 4)
      ..lineTo(center.dx + 16, center.dy + 6)
      ..close();
    canvas.drawPath(snoutPath, Paint()..color = const Color(0xFFFFD54F));

    // Eye
    final eyePos = Offset(center.dx + 12, center.dy - 4);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.2, Paint()..color = const Color(0xFF00E5FF));
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
