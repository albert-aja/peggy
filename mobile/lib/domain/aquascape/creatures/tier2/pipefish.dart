import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class PipefishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_pipefish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Rigid horizontal gliding with ribbon oscillations
    return baseSpeed * (1.0 + 0.12 * sin(animTime * 3.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 2.2) * 0.2;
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

    final wave = sin(animTime * 3.5);

    // --- 1. Delicate Crimson & Gold Tail Fan ---
    canvas.save();
    canvas.translate(center.dx - 36, center.dy + wave * 2);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -7)
      ..quadraticBezierTo(-16, 0, -12, 7)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFB71C1C));
    // Gold spot & white margin on tail
    canvas.drawCircle(const Offset(-7, 0), 2.2, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // --- 2. Long Slender Banded Needle Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 38, center.dy) // Long needle snout
      ..lineTo(center.dx + 26, center.dy - 2.5)
      ..lineTo(center.dx - 36, center.dy - 3.5 + wave * 2)
      ..lineTo(center.dx - 36, center.dy + 3.5 + wave * 2)
      ..lineTo(center.dx + 26, center.dy + 2.5)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = Colors.white);

    // Zebra rings along body length
    final ringPaint = Paint()..color = const Color(0xFFB71C1C);
    for (int i = 0; i < 9; i++) {
      final rx = center.dx - 32 + i * 6.5;
      final ry = center.dy + wave * 1.5 * (1.0 - (i / 9));
      canvas.drawRect(Rect.fromLTWH(rx, ry - 3.5, 3.2, 7.0), ringPaint);
    }

    // Needle snout detail
    final snoutPath = Path()
      ..moveTo(center.dx + 26, center.dy - 1.5)
      ..lineTo(center.dx + 42, center.dy - 0.8)
      ..lineTo(center.dx + 42, center.dy + 0.8)
      ..lineTo(center.dx + 26, center.dy + 1.5)
      ..close();
    canvas.drawPath(snoutPath, Paint()..color = const Color(0xFFFFD54F));

    // Tiny rapid-flutter dorsal fin
    final finFlutter = sin(animTime * 16.0) * 0.2;
    canvas.save();
    canvas.translate(center.dx - 12, center.dy - 3.5);
    canvas.rotate(finFlutter);
    final dorsalPath = Path()
      ..moveTo(0, 0)
      ..lineTo(8, -4)
      ..lineTo(14, 0)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = Colors.white.withAlpha(200));
    canvas.restore();

    // Eye
    final eyePos = Offset(center.dx + 24, center.dy - 1.2);
    canvas.drawCircle(eyePos, 2.0, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 0.8, Paint()..color = const Color(0xFFFFD54F));

    canvas.restore();
  }
}
