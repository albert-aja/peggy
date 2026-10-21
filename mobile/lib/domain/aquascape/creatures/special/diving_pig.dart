import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class DivingPigCreature extends BaseCreatureDef {
  @override
  final AquascapeCreatureItem item = const AquascapeCreatureItem(
    id: 'c_diving_pig',
    name: 'Diving Pig',
    scientificName: 'Porcus submarinus',
    tier: CreatureTier.specialMythical,
    category: CreatureCategory.mythical,
    preferredLayer: EcoLayerType.surface,
    bodyShape: BodyShapeType.mythicalPig,
    description: 'Peggy herself in a retro brass diving suit paddling and blowing cheerful bubbles.',
    primaryColor: Color(0xFFF48FB1),
    secondaryColor: Color(0xFFFFD54F),
    accentColor: Color(0xFF80D8FF),
    baseScale: 1.5,
    swimSpeed: 35.0,
    oscillationRate: 2.5,
    pearlCost: 120,
    coinCost: 1200,
    imageAssetPath: 'assets/img/aquascape/diving_pig.jpg',
  );

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Little bursts of paddling propulsion
    final kick = sin(animTime * 5.0);
    return baseSpeed * (1.0 + kick * 0.25);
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

    // Swimming body wobble
    final bob = sin(animTime * 4.0) * 2.0;
    canvas.translate(0, bob);
    canvas.rotate(sin(animTime * 3.0) * 0.06);

    // 1. Air Tank Backpack on back
    final tankPaint = Paint()..color = const Color(0xFF546E7A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-24, -14, 12, 28),
        const Radius.circular(5),
      ),
      tankPaint,
    );
    // Tank Brass Band
    canvas.drawRect(
      const Rect.fromLTWH(-24, -6, 12, 4),
      Paint()..color = const Color(0xFFFFD54F),
    );

    // 2. Kicking Hoof Legs
    final kick1 = sin(animTime * 6.0) * 6.0;
    final kick2 = -sin(animTime * 6.0) * 6.0;
    final legPaint = Paint()..color = item.primaryColor;

    // Top Leg
    canvas.save();
    canvas.translate(-16, -16 + kick1);
    canvas.drawOval(const Rect.fromLTWH(0, 0, 12, 8), legPaint);
    canvas.drawCircle(const Offset(12, 4), 3, Paint()..color = const Color(0xFFD81B60));
    canvas.restore();

    // Bottom Leg
    canvas.save();
    canvas.translate(-16, 10 + kick2);
    canvas.drawOval(const Rect.fromLTWH(0, 0, 12, 8), legPaint);
    canvas.drawCircle(const Offset(12, 4), 3, Paint()..color = const Color(0xFFD81B60));
    canvas.restore();

    // 3. Cute Curly Pig Tail
    final tailPaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    final tailPath = Path()
      ..moveTo(-18, 0)
      ..cubicTo(-26, -4, -30, 4, -26, 8)
      ..cubicTo(-22, 12, -26, 16, -30, 12);
    canvas.drawPath(tailPath, tailPaint);

    // 4. Chubby Pink Pig Body
    final bodyPaint = Paint()..color = item.primaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 36, height: 28),
      bodyPaint,
    );

    // 5. Retro Brass Diving Helmet
    final helmetRect = Rect.fromCenter(center: const Offset(12, -4), width: 26, height: 26);
    final brassPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.2, -0.3),
        radius: 0.9,
        colors: [Color(0xFFFFEE58), Color(0xFFFFB300), Color(0xFFF57F17)],
      ).createShader(helmetRect);
    canvas.drawOval(helmetRect, brassPaint);

    // Helmet Rivet Rim
    final rimPaint = Paint()
      ..color = const Color(0xFFB57C1E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawOval(helmetRect, rimPaint);

    // Glass Porthole Window
    final glassRect = Rect.fromCenter(center: const Offset(15, -4), width: 15, height: 15);
    final glassPaint = Paint()
      ..color = const Color(0xFF80D8FF).withValues(alpha: 0.85);
    canvas.drawOval(glassRect, glassPaint);

    // Glass Reflection Glint
    final glintPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 1.8;
    canvas.drawLine(const Offset(11, -8), const Offset(17, -2), glintPaint);

    // Pig Snout & Eyes visible inside glass
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(17, -3), width: 8, height: 5),
      Paint()..color = const Color(0xFFFF80AB),
    );
    canvas.drawCircle(const Offset(15.5, -3), 0.8, Paint()..color = const Color(0xFF880E4F));
    canvas.drawCircle(const Offset(18.5, -3), 0.8, Paint()..color = const Color(0xFF880E4F));

    // Pig Ear poking out of helmet slot
    final earPath = Path()
      ..moveTo(6, -14)
      ..lineTo(2, -22)
      ..lineTo(12, -18)
      ..close();
    canvas.drawPath(earPath, Paint()..color = item.primaryColor);

    // 6. Snorkel Tube & Rising Bubble Stream!
    final tubePaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final tubePath = Path()
      ..moveTo(10, -16)
      ..lineTo(10, -26)
      ..quadraticBezierTo(10, -32, 16, -32);
    canvas.drawPath(tubePath, tubePaint);

    // Rising Air Bubbles
    for (int i = 0; i < 4; i++) {
      final bubbleCycle = (animTime * 2.0 + i * 0.7) % 2.5;
      final bx = 16.0 + sin(bubbleCycle * 4.0) * 3.0;
      final by = -32.0 - bubbleCycle * 18.0;
      final bRadius = 2.0 + (i % 2) * 1.2;

      final bubblePaint = Paint()
        ..color = const Color(0xFFE0F7FA).withValues(alpha: (1.0 - bubbleCycle / 2.5).clamp(0.0, 0.8))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(Offset(bx, by), bRadius, bubblePaint);

      // Bubble highlight glint
      canvas.drawCircle(
        Offset(bx - 0.6, by - 0.6),
        0.6,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }

    canvas.restore();
  }
}
