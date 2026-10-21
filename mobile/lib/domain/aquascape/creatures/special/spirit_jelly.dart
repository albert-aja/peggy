import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/special_mythical_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SpiritJellyCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      specialMythicalItems.firstWhere((i) => i.id == 'c_spirit_jelly');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Graceful celestial contraction and cosmic drift
    final pulse = pow((sin(animTime * 2.2) + 1.0) / 2.0, 2.5);
    return baseSpeed * (0.3 + 1.2 * pulse);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Gentle vertical hover with horizontal cosmic drift
    component.position.y += sin(animTime * 1.5) * 0.35;
    component.position.x += cos(animTime * 1.1) * 0.2;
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

    final pulseCycle = sin(animTime * 2.2);
    final contraction = (pulseCycle + 1.0) / 2.0;
    final bellW = (w * 0.55) * (0.85 + 0.15 * contraction);
    final bellH = (h * 0.40) * (1.15 - 0.15 * contraction);
    final bellTop = center.dy - bellH * 0.6;

    // --- 1. Cosmic Starlight Glow Halo ---
    final haloPaint = Paint()
      ..color = const Color(0xFFE040FB).withOpacity(0.35 + 0.25 * contraction)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);
    canvas.drawCircle(Offset(center.dx, center.dy - 6), w * 0.35, haloPaint);

    // --- 2. Trailing Ethereal Star Tentacles (8 tentacles) ---
    final tentacleColors = [
      const Color(0xFFE1BEE7),
      const Color(0xFFBA68C8),
      const Color(0xFFE040FB),
      Colors.white,
    ];

    for (int i = 0; i < 8; i++) {
      final tFrac = i / 7.0;
      final startX = (center.dx - bellW / 2 + 4) + tFrac * (bellW - 8);
      final startY = bellTop + bellH * 0.88;

      final tPath = Path()..moveTo(startX, startY);
      final waveOffset = i * 0.7;
      final tLen = h * 0.55 + (sin(i) * 10);

      for (double y = 0; y <= tLen; y += 8) {
        final xDisp = sin(animTime * 3.0 - (y * 0.04) + waveOffset) * (6.0 + y * 0.08);
        tPath.lineTo(startX + xDisp, startY + y);
      }

      final tPaint = Paint()
        ..color = tentacleColors[i % tentacleColors.length].withOpacity(0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawPath(tPath, tPaint);
    }

    // Floating starlight dust particles
    for (int p = 0; p < 6; p++) {
      final px = center.dx + sin(animTime * 3.5 + p * 2) * (bellW * 0.6);
      final py = bellTop + bellH + ((animTime * 25 + p * 18) % 45);
      final pSize = (1.5 - (py - bellTop - bellH) / 45 * 1.2).clamp(0.5, 2.5);
      canvas.drawCircle(Offset(px, py), pSize, Paint()..color = Colors.white.withOpacity(0.8));
    }

    // --- 3. Translucent Ghost Bell ---
    final bellPath = Path()
      ..moveTo(center.dx - bellW / 2, bellTop + bellH * 0.9)
      ..cubicTo(
        center.dx - bellW / 2,
        bellTop,
        center.dx + bellW / 2,
        bellTop,
        center.dx + bellW / 2,
        bellTop + bellH * 0.9,
      )
      ..quadraticBezierTo(
        center.dx,
        bellTop + bellH * 0.75,
        center.dx - bellW / 2,
        bellTop + bellH * 0.9,
      )
      ..close();

    final bellGradient = RadialGradient(
      center: const Alignment(0, -0.3),
      radius: 0.8,
      colors: [
        Colors.white.withOpacity(0.85),
        const Color(0xFFE1BEE7).withOpacity(0.60),
        const Color(0xFFBA68C8).withOpacity(0.40),
        const Color(0xFFE040FB).withOpacity(0.15),
      ],
    ).createShader(bellPath.getBounds());
    canvas.drawPath(bellPath, Paint()..shader = bellGradient);

    // Bell rim luminescent edge
    canvas.drawPath(
      bellPath,
      Paint()
        ..color = Colors.white.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // --- 4. Cosmic Inner Constellation Gonads ---
    final coreGlow = Paint()
      ..color = const Color(0xFFEA80FC)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    final coreCenter = Offset(center.dx, bellTop + bellH * 0.45);

    for (int c = 0; c < 4; c++) {
      final angle = c * (pi / 2) + animTime * 0.5;
      final cx = coreCenter.dx + cos(angle) * 7;
      final cy = coreCenter.dy + sin(angle) * 5;
      canvas.drawCircle(Offset(cx, cy), 3.2, coreGlow);
      canvas.drawCircle(Offset(cx, cy), 1.5, Paint()..color = Colors.white);
    }

    canvas.restore();
  }
}
