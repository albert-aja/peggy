import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GiantBrainCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_giant_brain_coral');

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
    final base = Offset(w / 2, h * 0.88);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.88 * (1.0 - item.baseScale) / item.baseScale);

    final breathe = sin(animTime * 1.0) * 0.03;

    // --- 1. Base Rock Shelf ---
    final rockPath = Path()
      ..moveTo(base.dx - 38, base.dy + 8)
      ..lineTo(base.dx + 38, base.dy + 8)
      ..lineTo(base.dx + 32, base.dy)
      ..lineTo(base.dx - 32, base.dy)
      ..close();
    canvas.drawPath(rockPath, Paint()..color = const Color(0xFF2E7D32));

    // --- 2. Giant Hemispherical Dome ---
    final domeRadius = 34.0 * (1.0 + breathe);
    final domeRect = Rect.fromCircle(center: base, radius: domeRadius);
    final domePath = Path()
      ..addArc(domeRect, pi, pi)
      ..lineTo(base.dx + domeRadius, base.dy)
      ..lineTo(base.dx - domeRadius, base.dy)
      ..close();

    final domeGrad = RadialGradient(
      center: const Alignment(0, -0.4),
      radius: 0.9,
      colors: const [
        Color(0xFF69F0AE), // Luminescent emerald crown
        Color(0xFF00C853), // Rich reef green
        Color(0xFF1B5E20), // Ancient shadowed crevice
      ],
    ).createShader(domeRect);
    canvas.drawPath(domePath, Paint()..shader = domeGrad);

    // --- 3. Labyrinth Meandering Gyri / Ridges ---
    final ridgePaint = Paint()
      ..color = const Color(0xFF004D40)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowRidgePaint = Paint()
      ..color = const Color(0xFFB9F6CA).withAlpha(180)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final ridges = [
      Path()
        ..moveTo(base.dx - 22, base.dy - 6)
        ..cubicTo(base.dx - 18, base.dy - 22, base.dx - 10, base.dy - 28, base.dx - 6, base.dy - 16)
        ..cubicTo(base.dx - 2, base.dy - 8, base.dx - 4, base.dy - 24, base.dx - 12, base.dy - 30),
      Path()
        ..moveTo(base.dx + 4, base.dy - 28)
        ..cubicTo(base.dx + 12, base.dy - 22, base.dx + 6, base.dy - 12, base.dx + 16, base.dy - 10)
        ..cubicTo(base.dx + 24, base.dy - 8, base.dx + 20, base.dy - 20, base.dx + 25, base.dy - 6),
      Path()
        ..moveTo(base.dx - 12, base.dy - 12)
        ..cubicTo(base.dx - 4, base.dy - 6, base.dx + 2, base.dy - 16, base.dx + 8, base.dy - 10),
    ];

    for (final path in ridges) {
      canvas.drawPath(path, ridgePaint);
      canvas.drawPath(path, glowRidgePaint);
    }

    canvas.restore();
  }
}
