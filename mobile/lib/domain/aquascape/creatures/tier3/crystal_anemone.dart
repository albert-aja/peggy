import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class CrystalAnemoneFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_crystal_anemone');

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
    final base = Offset(w / 2, h * 0.90);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.90 * (1.0 - item.baseScale) / item.baseScale);

    final breathe = sin(animTime * 2.2) * 0.08;

    // --- 1. Quartz Disc Pedestal ---
    final discRect = Rect.fromCenter(center: Offset(base.dx, base.dy - 6), width: 32, height: 12);
    canvas.drawOval(
      discRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF80DEEA), Color(0xFF00ACC1)],
        ).createShader(discRect),
    );

    // --- 2. Crystalline Faceted Tentacles (12 Radiating Quartz Spokes) ---
    const tentacleCount = 12;
    for (int i = 0; i < tentacleCount; i++) {
      final angle = -pi + (i * (pi / (tentacleCount - 1)));
      final wave = sin(animTime * 2.5 + i * 0.8) * 0.15;
      final curAngle = angle + wave;

      final length = (28.0 + (i % 3) * 6.0) * (1.0 + breathe);

      canvas.save();
      canvas.translate(base.dx, base.dy - 8);
      canvas.rotate(curAngle);

      final tentaclePath = Path()
        ..moveTo(-3, 0)
        ..lineTo(-2, -length * 0.6)
        ..lineTo(-4, -length * 0.85) // Crystalline facet bulge
        ..lineTo(0, -length) // Sharp quartz tip
        ..lineTo(4, -length * 0.85)
        ..lineTo(2, -length * 0.6)
        ..lineTo(3, 0)
        ..close();

      final tentacleGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFFE0F7FA).withAlpha(190),
          const Color(0xFF80DEEA).withAlpha(220),
          Colors.white,
        ],
      ).createShader(tentaclePath.getBounds());
      canvas.drawPath(tentaclePath, Paint()..shader = tentacleGrad);

      // Crystalline refraction facet edge
      final ridgePaint = Paint()
        ..color = const Color(0xFF80D8FF).withAlpha(180)
        ..strokeWidth = 1.0;
      canvas.drawLine(const Offset(0, 0), Offset(0, -length), ridgePaint);

      // Bioluminescent Prismatic Tip Bulb
      final tipGlow = Paint()
        ..color = const Color(0xFF80D8FF).withAlpha(160)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
      canvas.drawCircle(Offset(0, -length), 3.0, tipGlow);
      canvas.drawCircle(Offset(0, -length), 1.5, Paint()..color = Colors.white);

      canvas.restore();
    }

    // Glowing crystal core orb
    final coreGlow = Paint()
      ..color = const Color(0xFF00E5FF).withAlpha(150)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawCircle(Offset(base.dx, base.dy - 8), 6.0, coreGlow);
    canvas.drawCircle(Offset(base.dx, base.dy - 8), 3.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
