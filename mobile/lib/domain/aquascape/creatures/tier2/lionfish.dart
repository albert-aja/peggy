import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class LionfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_lionfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Regal, slow, deliberate hovering stride
    return baseSpeed * (1.0 + 0.15 * sin(animTime * 2.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Slow hypnotic sway
    component.position.y += sin(animTime * 1.6) * 0.2;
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

    final sway = sin(animTime * 2.2) * 0.15;

    // --- 1. Long Dorsal Venomous Spines (7 quills) ---
    final spinePaint = Paint()
      ..color = const Color(0xFFD32F2F)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    for (int s = 0; s < 7; s++) {
      final sx = w * 0.35 + (s * 6.5);
      final sy = center.dy - h * 0.18;
      final quillLen = (h * 0.40) + sin(s * 0.8) * 8;
      final quillAngle = -0.4 + (s * 0.12) + sin(animTime * 2.5 + s) * 0.08;

      final ex = sx + sin(quillAngle) * quillLen;
      final ey = sy - cos(quillAngle) * quillLen;

      canvas.drawLine(Offset(sx, sy), Offset(ex, ey), spinePaint);

      // White banded segments on quills
      final bandPaint = Paint()..color = Colors.white..strokeWidth = 2.0;
      canvas.drawCircle(Offset(sx + (ex - sx) * 0.4, sy + (ey - sy) * 0.4), 1.2, bandPaint);
      canvas.drawCircle(Offset(sx + (ex - sx) * 0.7, sy + (ey - sy) * 0.7), 1.2, bandPaint);
    }

    // --- 2. Fan-like Pectoral Wing Spines ---
    canvas.save();
    canvas.translate(center.dx + 4, center.dy);
    canvas.rotate(sway);

    final fanPaint = Paint()
      ..color = const Color(0xFFFFCDD2).withOpacity(0.55)
      ..style = PaintingStyle.fill;

    // Translucent fin webbing
    final webPath = Path()..moveTo(0, 0);
    for (int f = 0; f < 6; f++) {
      final a = -0.6 + (f * 0.28);
      final len = 24.0 + sin(f) * 6;
      final px = cos(a) * len - 6;
      final py = sin(a) * len + 6;
      webPath.lineTo(px, py);
    }
    webPath.close();
    canvas.drawPath(webPath, fanPaint);

    // Spine rays across webbing
    for (int f = 0; f < 6; f++) {
      final a = -0.6 + (f * 0.28);
      final len = 26.0 + sin(f) * 6;
      final px = cos(a) * len - 6;
      final py = sin(a) * len + 6;
      canvas.drawLine(Offset.zero, Offset(px, py), spinePaint);
    }
    canvas.restore();

    // --- 3. Body with Red and White Zebra Stripes ---
    final bodyPath = Path()
      ..moveTo(w * 0.80, center.dy) // Snout
      ..cubicTo(w * 0.72, center.dy - h * 0.22, w * 0.45, center.dy - h * 0.24, w * 0.28, center.dy - 6)
      ..lineTo(w * 0.16, center.dy)
      ..lineTo(w * 0.28, center.dy + 6)
      ..cubicTo(w * 0.45, center.dy + h * 0.24, w * 0.72, center.dy + h * 0.22, w * 0.80, center.dy)
      ..close();

    final bodyGradient = LinearGradient(
      colors: const [
        Color(0xFFB71C1C),
        Color(0xFFD32F2F),
        Color(0xFFE57373),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Zebra stripes across body
    final stripePaint = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    for (int st = 0; st < 5; st++) {
      final topX = w * 0.38 + (st * 8);
      final botX = topX - 5;
      final stripePath = Path()
        ..moveTo(topX, center.dy - h * 0.18)
        ..quadraticBezierTo(topX + 2, center.dy, botX, center.dy + h * 0.18);
      canvas.drawPath(stripePath, stripePaint);
    }

    // --- 4. Delicate Tail Fin ---
    final tailWag = sin(animTime * 4.0) * 0.18;
    canvas.save();
    canvas.translate(w * 0.18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-14, -12)
      ..lineTo(-10, 0)
      ..lineTo(-14, 12)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFCDD2).withOpacity(0.7));
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFD32F2F)..style = PaintingStyle.stroke..strokeWidth = 1.0);
    canvas.restore();

    // --- 5. Head Horns & Regal Eye ---
    // Brow crest
    final browPath = Path()
      ..moveTo(w * 0.72, center.dy - 8)
      ..lineTo(w * 0.74, center.dy - 16)
      ..lineTo(w * 0.70, center.dy - 10);
    canvas.drawPath(browPath, spinePaint);

    // Dark ruby eye
    final eyePos = Offset(w * 0.70, center.dy - 4);
    canvas.drawCircle(eyePos, 3.2, Paint()..color = const Color(0xFF212121));
    canvas.drawCircle(eyePos, 1.8, Paint()..color = const Color(0xFFB71C1C));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.8, Paint()..color = Colors.white);

    canvas.restore();
  }
}
