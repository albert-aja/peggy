import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class OctopusCreature extends BaseCreatureDef {
  @override
  final AquascapeCreatureItem item = const AquascapeCreatureItem(
    id: 'c_octopus',
    name: 'Octopus',
    scientificName: 'Octopus cyanea',
    tier: CreatureTier.tier2Character,
    category: CreatureCategory.invertebrate,
    preferredLayer: EcoLayerType.twilight,
    bodyShape: BodyShapeType.octopusTentacled,
    description: 'Master of camouflage with eight sinuous curling tentacles and hyper-intelligent eyes.',
    primaryColor: Color(0xFFD84315),
    secondaryColor: Color(0xFFFF7043),
    accentColor: Color(0xFFFFCCBC),
    baseScale: 1.4,
    swimSpeed: 30.0,
    oscillationRate: 2.2,
    pearlCost: 55,
    coinCost: 550,
  );

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Siphon jet propulsion: pauses, then pushes with tentacles trailing
    final jet = sin(animTime * item.oscillationRate * 1.8);
    return baseSpeed * (jet > 0 ? (0.5 + jet * 1.4) : 0.3);
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
    double animTime, {
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  }) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);

    if (isFacingLeft) {
      canvas.scale(-1.0, 1.0);
    }
    canvas.scale(item.baseScale, item.baseScale);

    final breathe = sin(animTime * 3.0) * 0.08;

    // 1. Eight Sinuous Curling Tentacles
    final tentaclePaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final suctionPaint = Paint()..color = item.accentColor;

    for (int i = 0; i < 8; i++) {
      final spread = (i - 3.5) * 4.5;
      final tPhase = animTime * 3.0 + i * 0.7;
      final wave1 = sin(tPhase) * 12.0;
      final wave2 = cos(tPhase * 0.8) * 10.0;

      final tPath = Path()
        ..moveTo(-4, spread * 0.6)
        ..cubicTo(-14, spread - 6 + wave1, -26, spread + wave2, -38, spread + wave1 * 0.8);
      canvas.drawPath(tPath, tentaclePaint);

      // Suction Cup Dots along tentacle
      for (int s = 1; s <= 3; s++) {
        final tRatio = s / 3.5;
        final sx = -4 - tRatio * 30.0;
        final sy = spread * 0.6 + tRatio * (spread + wave2);
        canvas.drawCircle(Offset(sx, sy), 1.2, suctionPaint);
      }
    }

    // 2. Large Bulbous Mantle Head
    canvas.save();
    canvas.scale(1.0 + breathe, 1.0 - breathe);

    final headRect = const Rect.fromLTWH(-8, -16, 32, 32);
    final headPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.2),
        radius: 0.85,
        colors: [
          item.secondaryColor,
          item.primaryColor,
          const Color(0xFFBF360C),
        ],
      ).createShader(headRect);
    canvas.drawOval(headRect, headPaint);

    // Mottled Camouflage Chromatophore Texture Dots
    final spotPaint = Paint()..color = const Color(0xFFBF360C).withValues(alpha: 0.6);
    canvas.drawCircle(const Offset(4, -8), 2.0, spotPaint);
    canvas.drawCircle(const Offset(12, -6), 2.5, spotPaint);
    canvas.drawCircle(const Offset(10, 4), 1.8, spotPaint);
    canvas.drawCircle(const Offset(2, 6), 2.2, spotPaint);

    canvas.restore();

    // 3. Intelligent Eyes with Horizontal Bar Slits
    final eyeWhite = Paint()..color = Colors.white;
    final eyeBlack = Paint()..color = Colors.black;

    // Left/Top Eye
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, -8), width: 7, height: 6),
      eyeWhite,
    );
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(4, -8), width: 4.5, height: 1.8),
      eyeBlack,
    );

    // Right/Bottom Eye
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 8), width: 7, height: 6),
      eyeWhite,
    );
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(4, 8), width: 4.5, height: 1.8),
      eyeBlack,
    );

    // Siphon Funnel on side
    final siphonPaint = Paint()..color = const Color(0xFFBF360C);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-2, 12), width: 8, height: 5),
      siphonPaint,
    );

    canvas.restore();
  }
}
