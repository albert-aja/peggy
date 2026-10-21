import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class SeaTurtleCreature extends BaseCreatureDef {
  @override
  final AquascapeCreatureItem item = const AquascapeCreatureItem(
    id: 'c_sea_turtle',
    name: 'Sea Turtle',
    scientificName: 'Chelonia mydas',
    tier: CreatureTier.tier2Character,
    category: CreatureCategory.invertebrate,
    preferredLayer: EcoLayerType.coralReef,
    bodyShape: BodyShapeType.seaTurtle,
    description: 'Gentle, ancient mariner paddling with graceful stroke-and-glide wing power.',
    primaryColor: Color(0xFF2E7D32),
    secondaryColor: Color(0xFF795548),
    accentColor: Color(0xFFA5D6A7),
    baseScale: 1.6,
    swimSpeed: 30.0,
    oscillationRate: 1.5,
    pearlCost: 45,
    coinCost: 450,
    isDefaultUnlocked: true,
    imageAssetPath: 'assets/img/aquascape/sea_turtle.jpg',
  );

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    final strokeVel = cos(animTime * item.oscillationRate * 2.2);
    final thrust = strokeVel > 0 ? (0.6 + strokeVel * 1.4) : 0.35;
    return baseSpeed * thrust;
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

    final strokeRate = item.oscillationRate * 2.2;
    final stroke = sin(animTime * strokeRate);
    final strokeVel = cos(animTime * strokeRate);

    // Subtle whole-body swimming pitch and heave
    canvas.translate(0, stroke * 1.5);
    canvas.rotate(strokeVel * 0.05);

    const skinGreen = Color(0xFF2E7D32);
    const skinDark = Color(0xFF1B5E20);
    const skinHighlight = Color(0xFFA5D6A7);
    const shellBaseDark = Color(0xFF3E2723);
    const shellAmber = Color(0xFF795548);
    const shellGold = Color(0xFFFFB300);

    // 1. Rear Flippers (Rudders)
    final rearAngle = sin(animTime * strokeRate + 1.2) * 0.22;

    // Left Rear Flipper
    canvas.save();
    canvas.translate(-18, -14);
    canvas.rotate(-0.35 + rearAngle);
    final rearLeftPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-12, -8, -18, -2)
      ..quadraticBezierTo(-14, 6, 0, 4)
      ..close();
    canvas.drawPath(rearLeftPath, Paint()..color = skinDark);
    canvas.drawPath(
      rearLeftPath,
      Paint()
        ..color = skinHighlight.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // Right Rear Flipper
    canvas.save();
    canvas.translate(-18, 14);
    canvas.rotate(0.35 - rearAngle);
    final rearRightPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-12, 8, -18, 2)
      ..quadraticBezierTo(-14, -6, 0, -4)
      ..close();
    canvas.drawPath(rearRightPath, Paint()..color = skinDark);
    canvas.drawPath(
      rearRightPath,
      Paint()
        ..color = skinHighlight.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // Tail
    final tailPath = Path()
      ..moveTo(-22, -3)
      ..lineTo(-29, 0)
      ..lineTo(-22, 3)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = skinDark);

    // 2. Front Flippers (Powerful swimming wing-paddles)
    final leftWingAngle = -0.32 + stroke * 0.42;
    final rightWingAngle = 0.32 - stroke * 0.42;

    void drawWing({required bool isTop}) {
      final sign = isTop ? -1.0 : 1.0;
      final wingPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(12, sign * 14, 28, sign * 26, 42, sign * 16)
        ..quadraticBezierTo(46, sign * 12, 40, sign * 4)
        ..cubicTo(26, sign * 4, 14, sign * 2, 0, 0)
        ..close();

      final wingPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            skinGreen,
            skinDark,
            const Color(0xFF133615),
          ],
        ).createShader(Rect.fromLTWH(0, sign < 0 ? -30 : 0, 48, 30));

      canvas.drawPath(wingPath, wingPaint);

      final rimPaint = Paint()
        ..color = skinHighlight.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawPath(wingPath, rimPaint);

      final dotPaint = Paint()..color = skinHighlight.withValues(alpha: 0.3);
      canvas.drawCircle(Offset(18, sign * 10), 1.8, dotPaint);
      canvas.drawCircle(Offset(28, sign * 14), 1.5, dotPaint);
      canvas.drawCircle(Offset(34, sign * 11), 1.2, dotPaint);
    }

    // Top Front Flipper
    canvas.save();
    canvas.translate(8, -14);
    canvas.rotate(leftWingAngle);
    drawWing(isTop: true);
    canvas.restore();

    // Bottom Front Flipper
    canvas.save();
    canvas.translate(8, 14);
    canvas.rotate(rightWingAngle);
    drawWing(isTop: false);
    canvas.restore();

    // 3. Carapace (Shell)
    const shellRect = Rect.fromLTWH(-24, -20, 50, 40);

    final shellBasePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.1, 0.0),
        radius: 0.85,
        colors: [
          shellGold.withValues(alpha: 0.8),
          shellAmber,
          shellBaseDark,
          const Color(0xFF1B5E20),
        ],
        stops: const [0.0, 0.45, 0.85, 1.0],
      ).createShader(shellRect);

    canvas.drawOval(shellRect, shellBasePaint);

    final rimPaint = Paint()
      ..color = const Color(0xFFA5D6A7).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawOval(shellRect, rimPaint);

    // Sunlit dorsal rim sheen (Abyssrium light reflection)
    final dorsalSheen = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(shellRect, -pi * 0.85, pi * 0.65, false, dorsalSheen);

    // Faceted 3D Scutes with soft ambient occlusion and gold highlights
    final scuteBevel = Paint()
      ..color = const Color(0xFF4E342E).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final scuteFacetFill = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    final scuteHighlight = Paint()
      ..color = const Color(0xFFFFF9C4).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = -1; i <= 1; i++) {
      final cx = i * 13.0;
      final hex = Path()
        ..moveTo(cx - 6, -5)
        ..lineTo(cx + 6, -5)
        ..lineTo(cx + 9, 0)
        ..lineTo(cx + 6, 5)
        ..lineTo(cx - 6, 5)
        ..lineTo(cx - 9, 0)
        ..close();
      canvas.drawPath(hex, scuteFacetFill);
      canvas.drawPath(hex, scuteBevel);
      canvas.drawPath(hex, scuteHighlight);
    }

    canvas.drawLine(const Offset(-7, -5), const Offset(-12, -18), scuteBevel);
    canvas.drawLine(const Offset(6, -5), const Offset(9, -19), scuteBevel);
    canvas.drawLine(const Offset(-7, 5), const Offset(-12, 18), scuteBevel);
    canvas.drawLine(const Offset(6, 5), const Offset(9, 19), scuteBevel);

    // 4. Head & Neck
    final headBob = strokeVel * 1.2;

    canvas.save();
    canvas.translate(24, headBob);

    final neckPath = Path()
      ..moveTo(0, -6)
      ..lineTo(6, -5)
      ..lineTo(6, 5)
      ..lineTo(0, 6)
      ..close();
    canvas.drawPath(neckPath, Paint()..color = skinDark);

    final headPath = Path()
      ..moveTo(4, -6)
      ..cubicTo(12, -7, 18, -4, 18, 0)
      ..cubicTo(18, 4, 12, 7, 4, 6)
      ..close();
    canvas.drawPath(headPath, Paint()..color = skinGreen);
    canvas.drawPath(
      headPath,
      Paint()
        ..color = skinHighlight.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final scalePaint = Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.5);
    canvas.drawCircle(const Offset(9, -3), 1.2, scalePaint);
    canvas.drawCircle(const Offset(11, 2), 1.0, scalePaint);
    canvas.drawCircle(const Offset(7, 3), 1.1, scalePaint);

    canvas.drawCircle(const Offset(12, -2.5), 2.2, Paint()..color = const Color(0xFF1A1A1A));
    canvas.drawCircle(const Offset(11.5, -2.8), 0.9, Paint()..color = Colors.white);

    canvas.restore();
    canvas.restore();
  }
}
