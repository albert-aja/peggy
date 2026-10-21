import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class ClownfishCreature extends BaseCreatureDef {
  @override
  final AquascapeCreatureItem item = const AquascapeCreatureItem(
    id: 'c_clownfish',
    name: 'Clownfish',
    scientificName: 'Amphiprion ocellaris',
    tier: CreatureTier.tier1Common,
    category: CreatureCategory.fish,
    preferredLayer: EcoLayerType.coralReef,
    bodyShape: BodyShapeType.ovalFish,
    description: 'Bright orange with crisp white stripes. Loves soft anemone gardens.',
    primaryColor: Color(0xFFFF6D00),
    secondaryColor: Colors.white,
    accentColor: Colors.black,
    baseScale: 1.0,
    swimSpeed: 45.0,
    oscillationRate: 3.5,
    pearlCost: 10,
    coinCost: 100,
    isDefaultUnlocked: true,
    imageAssetPath: 'assets/img/aquascape/clownfish.jpg',
  );

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Playful dart and flutter burst
    final burst = sin(animTime * 4.0);
    return baseSpeed * (burst > 0.3 ? 1.25 : 0.85);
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

    final wag = sin(animTime * item.oscillationRate * 2.0) * 0.22;
    final flutter = sin(animTime * 8.0) * 0.35;

    // Gentle swimming vertical pitch
    canvas.translate(0, sin(animTime * 4.0) * 1.5);
    canvas.rotate(sin(animTime * 3.5) * 0.04);

    // 1. Soft Rounded Caudal Tail Fin
    final tailPaint = Paint()..color = item.primaryColor;
    final tailPath = Path()
      ..moveTo(-16, 0)
      ..lineTo(-30, -12 + wag * 6)
      ..quadraticBezierTo(-34, 0, -30, 12 - wag * 6)
      ..close();
    canvas.drawPath(tailPath, tailPaint);

    // Black tail fin edge
    final tailEdge = Paint()
      ..color = item.accentColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(tailPath, tailEdge);

    // 2. Dorsal Fin (Top)
    final dorsalPath = Path()
      ..moveTo(-10, -12)
      ..quadraticBezierTo(2, -22, 14, -8)
      ..close();
    canvas.drawPath(dorsalPath, tailPaint);
    canvas.drawPath(dorsalPath, tailEdge);

    // 3. Anal & Pelvic Fins (Bottom)
    final analPath = Path()
      ..moveTo(-8, 12)
      ..quadraticBezierTo(2, 20, 12, 8)
      ..close();
    canvas.drawPath(analPath, tailPaint);
    canvas.drawPath(analPath, tailEdge);

    // 4. Oval Orange Body with Abyssrium Directional Gradient
    final bodyRect = Rect.fromCenter(center: const Offset(0, 0), width: 44, height: 26);
    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFFFB74D), // Sunlit tangerine highlight
        Color(0xFFFF6D00), // Vibrant clownfish orange
        Color(0xFFE65100), // Deep ocean shadow
      ],
    ).createShader(bodyRect);
    canvas.drawOval(bodyRect, Paint()..shader = bodyGradient);

    // Soft dorsal rim sheen
    final dorsalSheen = Paint()
      ..color = Colors.white.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawArc(bodyRect, -pi * 0.85, pi * 0.70, false, dorsalSheen);

    // 5. Three Signature White Stripes with Soft Borders
    void drawStripe(double x, double topY, double botY, double width) {
      final stripePath = Path()
        ..moveTo(x, topY)
        ..quadraticBezierTo(x + 2, 0, x, botY)
        ..lineTo(x + width, botY)
        ..quadraticBezierTo(x + width + 2, 0, x + width, topY)
        ..close();

      final borderStroke = Paint()
        ..color = const Color(0xFF212121).withValues(alpha: 0.5)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      final whiteFill = Paint()..color = item.secondaryColor;

      canvas.drawPath(stripePath, whiteFill);
      canvas.drawPath(stripePath, borderStroke);
    }

    // Stripe 1: Head stripe behind eye
    drawStripe(10, -11, 11, 4.5);
    // Stripe 2: Mid-body curved stripe
    drawStripe(-2, -13, 13, 5.0);
    // Stripe 3: Base of tail stripe
    drawStripe(-14, -8, 8, 3.5);

    // 6. Fluttering Pectoral Fin (Rapid wing flutter)
    canvas.save();
    canvas.translate(2, 2);
    canvas.rotate(flutter);
    final finPaint = Paint()..color = item.primaryColor.withValues(alpha: 0.9);
    final finPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(10, 8, 12, 2)
      ..quadraticBezierTo(8, -6, 0, 0)
      ..close();
    canvas.drawPath(finPath, finPaint);
    canvas.drawPath(finPath, tailEdge);
    canvas.restore();

    // 7. Expressive Eye
    canvas.drawCircle(const Offset(14, -3), 3.2, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(14.5, -3), 2.0, Paint()..color = const Color(0xFFFF6D00));
    canvas.drawCircle(const Offset(15, -3), 1.2, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(14.5, -3.8), 0.7, Paint()..color = Colors.white);

    canvas.restore();
  }
}
