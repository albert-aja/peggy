import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GoldenTurtleCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_golden_turtle');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Powerful, majestic stroke-and-glide
    final stroke = (sin(animTime * 1.6) + 1.0) / 2.0;
    return baseSpeed * (0.6 + 0.8 * pow(stroke, 2.5));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Royal buoyancy lift
    component.position.y += sin(animTime * 1.6) * 0.26;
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

    final flipperCycle = sin(animTime * 1.6);
    final flipperAngle = flipperCycle * 0.38;

    // --- 1. Golden Aurora Radiance Glow ---
    final auraPaint = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.35 + 0.15 * sin(animTime * 3.0))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: w * 0.70, height: h * 0.55),
      auraPaint,
    );

    // Floating golden prosperity dust
    for (int i = 0; i < 5; i++) {
      final sx = center.dx + sin(animTime * 2.5 + i * 2) * (w * 0.35);
      final sy = center.dy + cos(animTime * 2.0 + i) * (h * 0.30);
      final sSize = (sin(animTime * 4.0 + i * 1.5).abs() * 2.2).clamp(0.8, 3.0);
      canvas.drawCircle(Offset(sx, sy), sSize, Paint()..color = const Color(0xFFFFF9C4));
    }

    // --- 2. Hind Flippers & Tail ---
    final hindPaint = Paint()..color = const Color(0xFFFFB300);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.22, center.dy - 12), width: 14, height: 7),
      hindPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.22, center.dy + 12), width: 14, height: 7),
      hindPaint,
    );
    // Pointed tail
    final tailPath = Path()
      ..moveTo(w * 0.20, center.dy - 3)
      ..lineTo(w * 0.10, center.dy)
      ..lineTo(w * 0.20, center.dy + 3)
      ..close();
    canvas.drawPath(tailPath, hindPaint);

    // --- 3. Large Front Wing Flippers ---
    // Top flipper
    canvas.save();
    canvas.translate(w * 0.65, center.dy - h * 0.18);
    canvas.rotate(-flipperAngle);
    final topFlipper = Path()
      ..moveTo(0, 0)
      ..cubicTo(w * 0.08, -h * 0.35, w * 0.18, -h * 0.50, w * 0.28, -h * 0.48)
      ..cubicTo(w * 0.22, -h * 0.30, w * 0.10, -h * 0.12, 0, 0)
      ..close();
    final flipperGrad = LinearGradient(
      colors: const [Color(0xFFFFD600), Color(0xFFFFB300), Color(0xFFFF8F00)],
    ).createShader(topFlipper.getBounds());
    canvas.drawPath(topFlipper, Paint()..shader = flipperGrad);
    canvas.restore();

    // Bottom flipper
    canvas.save();
    canvas.translate(w * 0.65, center.dy + h * 0.18);
    canvas.rotate(flipperAngle);
    final botFlipper = Path()
      ..moveTo(0, 0)
      ..cubicTo(w * 0.08, h * 0.35, w * 0.18, h * 0.50, w * 0.28, h * 0.48)
      ..cubicTo(w * 0.22, h * 0.30, w * 0.10, h * 0.12, 0, 0)
      ..close();
    canvas.drawPath(botFlipper, Paint()..shader = flipperGrad);
    canvas.restore();

    // --- 4. Golden Shell (Carapace) ---
    final shellRect = Rect.fromCenter(
      center: Offset(center.dx - 4, center.dy),
      width: w * 0.55,
      height: h * 0.46,
    );
    final shellGrad = RadialGradient(
      center: const Alignment(0.1, -0.2),
      radius: 0.8,
      colors: const [
        Color(0xFFFFF9C4), // White gold highlight
        Color(0xFFFFD600), // Pure gold
        Color(0xFFFF8F00), // Amber gold shadow
      ],
    ).createShader(shellRect);
    canvas.drawOval(shellRect, Paint()..shader = shellGrad);

    // Shell border rim with golden studs
    final rimPaint = Paint()
      ..color = const Color(0xFFD4AF37)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawOval(shellRect, rimPaint);

    // Intricate geometric scutes
    final scutePaint = Paint()
      ..color = const Color(0xFFB8860B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (int s = -1; s <= 1; s++) {
      final scuteCenter = Offset(center.dx - 4 + s * 16, center.dy);
      final scutePath = Path();
      for (int i = 0; i < 6; i++) {
        final a = i * (pi / 3);
        final px = scuteCenter.dx + cos(a) * 7.5;
        final py = scuteCenter.dy + sin(a) * 6.5;
        if (i == 0) scutePath.moveTo(px, py); else scutePath.lineTo(px, py);
      }
      scutePath.close();
      canvas.drawPath(scutePath, scutePaint);
    }

    // --- 5. Ancient Wise Turtle Head ---
    final headCenter = Offset(w * 0.78, center.dy);
    final headPaint = Paint()..color = const Color(0xFFFFD600);
    canvas.drawOval(
      Rect.fromCenter(center: headCenter, width: 18, height: 13),
      headPaint,
    );

    // Golden jewel eye
    final eyePos = Offset(headCenter.dx + 2, headCenter.dy - 3);
    canvas.drawCircle(eyePos, 2.5, Paint()..color = const Color(0xFF5D4037));
    canvas.drawCircle(eyePos, 1.2, Paint()..color = const Color(0xFFFFD700));
    canvas.drawCircle(Offset(eyePos.dx + 0.4, eyePos.dy - 0.4), 0.6, Paint()..color = Colors.white);

    canvas.restore();
  }
}
