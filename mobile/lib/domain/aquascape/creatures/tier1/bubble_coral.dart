import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BubbleCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_bubble_coral');

  @override
  double computeSpeed(double baseSpeed, double animTime) => 0.0;

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {}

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
    final center = Offset(w / 2, h * 0.55);

    // --- 1. Stony Skeleton Base ---
    final rockPath = Path()
      ..moveTo(center.dx - 22, h * 0.88)
      ..lineTo(center.dx - 18, h * 0.65)
      ..lineTo(center.dx + 18, h * 0.65)
      ..lineTo(center.dx + 22, h * 0.88)
      ..close();
    canvas.drawPath(rockPath, Paint()..color = const Color(0xFF6D4C41));

    // --- 2. Translucent Expanding Bubble Vesicles ---
    final bubbleCoords = [
      Offset(center.dx - 16, center.dy + 4),
      Offset(center.dx, center.dy + 6),
      Offset(center.dx + 16, center.dy + 4),
      Offset(center.dx - 10, center.dy - 10),
      Offset(center.dx + 10, center.dy - 10),
      Offset(center.dx, center.dy - 20), // Top pinnacle
      Offset(center.dx - 22, center.dy - 4),
      Offset(center.dx + 22, center.dy - 4),
    ];

    for (int b = 0; b < bubbleCoords.length; b++) {
      final pos = bubbleCoords[b];
      final expand = (sin(animTime * 1.5 + b * 0.7) + 1.0) / 2.0;
      final radius = 7.0 + 3.0 * expand;

      // Glow halo
      final glowPaint = Paint()
        ..color = const Color(0xFFA5D6A7).withOpacity(0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawCircle(pos, radius + 2, glowPaint);

      // Translucent vesicle body
      final vesicleGrad = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 0.8,
        colors: [
          Colors.white.withOpacity(0.9),
          const Color(0xFFA5D6A7).withOpacity(0.75),
          const Color(0xFF66BB6A).withOpacity(0.85),
        ],
      ).createShader(Rect.fromCircle(center: pos, radius: radius));
      canvas.drawCircle(pos, radius, Paint()..shader = vesicleGrad);

      // Pearlescent highlight curved streak
      final shinePaint = Paint()
        ..color = Colors.white.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawArc(
        Rect.fromCircle(center: pos, radius: radius * 0.65),
        -pi * 0.75,
        pi * 0.45,
        false,
        shinePaint,
      );
    }
  }
}
