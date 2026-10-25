import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class LobsterCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_lobster');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Backward tail kick burst when retreating, otherwise slow crawl
    final kick = sin(animTime * 3.0) < -0.8 ? 1.5 : 0.85;
    return baseSpeed * kick;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 2.0) * 0.15;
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

    final antSway = sin(animTime * 3.5) * 0.15;
    final tailCurl = sin(animTime * 3.0) * 0.12;

    // --- 1. Long White & Black Banded Antennae ---
    final ant1 = Path()
      ..moveTo(center.dx + 18, center.dy - 6)
      ..cubicTo(center.dx + 40, center.dy - 22 + antSway * 10, center.dx + 65, center.dy - 28 + antSway * 15, center.dx + 85, center.dy - 24 + antSway * 20);
    final ant2 = Path()
      ..moveTo(center.dx + 18, center.dy - 2)
      ..cubicTo(center.dx + 42, center.dy - 12 - antSway * 8, center.dx + 70, center.dy - 16 - antSway * 12, center.dx + 88, center.dy - 10 - antSway * 15);

    final antPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    canvas.drawPath(ant1, antPaint);
    canvas.drawPath(ant2, antPaint);

    // --- 2. Segmented Abdomen Tail Fan (Backward) ---
    canvas.save();
    canvas.translate(center.dx - 8, center.dy);
    canvas.rotate(tailCurl);
    final tailFan = Path()
      ..moveTo(-16, 0)
      ..lineTo(-26, -10)
      ..lineTo(-30, 0)
      ..lineTo(-26, 10)
      ..close();
    canvas.drawPath(tailFan, Paint()..color = const Color(0xFF004D40));
    canvas.drawPath(
      tailFan,
      Paint()
        ..color = const Color(0xFFFFB300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Segment rings
    for (int i = 0; i < 4; i++) {
      final sx = -4.0 - i * 5.0;
      final segRect = Rect.fromCenter(center: Offset(sx, 0), width: 6.0, height: 16.0 - i * 2.0);
      canvas.drawRRect(RRect.fromRectAndRadius(segRect, const Radius.circular(3)), Paint()..color = const Color(0xFF00695C));
      canvas.drawCircle(Offset(sx, 0), 1.2, Paint()..color = Colors.white);
    }
    canvas.restore();

    // --- 3. Carapace (Thorax) ---
    final carapaceRect = Rect.fromCenter(center: Offset(center.dx + 6, center.dy), width: 22, height: 18);
    final carapaceGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF00BFA5), // Teal highlight
        Color(0xFF00897B), // Spiny lobster green
        Color(0xFF004D40), // Carapace shade
      ],
    ).createShader(carapaceRect);
    canvas.drawRRect(RRect.fromRectAndRadius(carapaceRect, const Radius.circular(6)), Paint()..shader = carapaceGrad);

    // Carapace spines & white markings
    final spinePaint = Paint()..color = const Color(0xFFFFB300);
    canvas.drawCircle(Offset(center.dx + 4, center.dy - 6), 1.2, spinePaint);
    canvas.drawCircle(Offset(center.dx + 10, center.dy - 5), 1.2, spinePaint);
    canvas.drawCircle(Offset(center.dx + 4, center.dy + 6), 1.2, spinePaint);
    canvas.drawCircle(Offset(center.dx + 10, center.dy + 5), 1.2, spinePaint);

    // --- 4. Walking Legs (5 Pairs with white joints) ---
    final legPaint = Paint()
      ..color = const Color(0xFF004D40)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final jointPaint = Paint()..color = Colors.white;

    for (int i = 0; i < 4; i++) {
      final lx = center.dx - 2 + i * 5.0;
      final legWave = sin(animTime * 4.0 + i) * 2.5;

      // Bottom legs
      final legPath = Path()
        ..moveTo(lx, center.dy + 7)
        ..lineTo(lx - 2, center.dy + 16 + legWave)
        ..lineTo(lx + 4, center.dy + 22 + legWave);
      canvas.drawPath(legPath, legPaint);
      canvas.drawCircle(Offset(lx - 2, center.dy + 16 + legWave), 1.0, jointPaint);
    }

    // Beady stalk eyes
    canvas.drawCircle(Offset(center.dx + 16, center.dy - 5), 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(center.dx + 16, center.dy + 5), 2.2, Paint()..color = Colors.black);

    canvas.restore();
  }
}
