import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';

class CreatureSpritePainter {
  /// Renders stylized 2D creatures onto a Canvas with smooth skeletal/sinusoidal animation
  static void paintCreature({
    required Canvas canvas,
    required Size size,
    required AquascapeCreatureItem item,
    required double animTime,
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  }) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);

    if (isFacingLeft) {
      canvas.scale(-1.0, 1.0);
    }

    final double scale = item.baseScale;
    canvas.scale(scale, scale);

    // Bioluminescent glow backdrop
    if ((item.bioluminescentGlow != null || isNightOrDeep) && item.bioluminescentGlow != null) {
      final glowPaint = Paint()
        ..color = item.bioluminescentGlow!.withValues(alpha: 0.35 + 0.15 * sin(animTime * 3))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
      canvas.drawCircle(Offset.zero, size.width * 0.45, glowPaint);
    }

    switch (item.bodyShape) {
      case BodyShapeType.ovalFish:
        _drawOvalFish(canvas, item, animTime);
        break;
      case BodyShapeType.streamlinedFish:
        _drawStreamlinedFish(canvas, item, animTime);
        break;
      case BodyShapeType.tetraSmall:
        _drawNeonTetra(canvas, item, animTime);
        break;
      case BodyShapeType.angelfishTriangular:
        _drawAngelfish(canvas, item, animTime);
        break;
      case BodyShapeType.seaTurtle:
        _drawSeaTurtle(canvas, item, animTime);
        break;
      case BodyShapeType.pufferfishRound:
        _drawPufferfish(canvas, item, animTime);
        break;
      case BodyShapeType.seahorseVertical:
        _drawSeahorse(canvas, item, animTime);
        break;
      case BodyShapeType.jellyfishBell:
        _drawJellyfish(canvas, item, animTime);
        break;
      case BodyShapeType.mantaRayWinged:
        _drawMantaRay(canvas, item, animTime);
        break;
      case BodyShapeType.sharkApex:
        _drawShark(canvas, item, animTime);
        break;
      case BodyShapeType.octopusTentacled:
        _drawOctopus(canvas, item, animTime);
        break;
      case BodyShapeType.anglerfishLuminous:
        _drawAnglerfish(canvas, item, animTime);
        break;
      case BodyShapeType.coralBranch:
        _drawCoralBranch(canvas, item, animTime);
        break;
      case BodyShapeType.coralBrain:
        _drawCoralBrain(canvas, item, animTime);
        break;
      case BodyShapeType.coralFan:
        _drawCoralFan(canvas, item, animTime);
        break;
      case BodyShapeType.kelpForest:
        _drawKelp(canvas, item, animTime);
        break;
      case BodyShapeType.mythicalPig:
        _drawDivingPig(canvas, item, animTime);
        break;
      case BodyShapeType.mythicalCat:
        _drawSubmarineCat(canvas, item, animTime);
        break;
      case BodyShapeType.whaleSilhouette:
        _drawWhaleSilhouette(canvas, item, animTime);
        break;
      case BodyShapeType.crustaceanShrimp:
        _drawShrimp(canvas, item, animTime);
        break;
      case BodyShapeType.crabCrawling:
        _drawCrab(canvas, item, animTime);
        break;
      case BodyShapeType.snailShell:
        _drawSnail(canvas, item, animTime);
        break;
      case BodyShapeType.seaUrchinSpiny:
        _drawSeaUrchin(canvas, item, animTime);
        break;
      case BodyShapeType.starfishRadial:
        _drawStarfish(canvas, item, animTime);
        break;
      case BodyShapeType.ribbonEelLong:
        _drawRibbonEel(canvas, item, animTime);
        break;
      case BodyShapeType.dolphinMammal:
        _drawDolphin(canvas, item, animTime);
        break;
      case BodyShapeType.orcaApex:
        _drawOrca(canvas, item, animTime);
        break;
      case BodyShapeType.anemoneTentacles:
        _drawAnemone(canvas, item, animTime);
        break;
      case BodyShapeType.squidElongated:
        _drawSquid(canvas, item, animTime);
        break;
      case BodyShapeType.ancientRockMound:
        _drawAncientRock(canvas, item, animTime);
        break;
      case BodyShapeType.atlantisRuler:
        _drawAtlantisRuler(canvas, item, animTime);
        break;
    }

    canvas.restore();
  }

  // =========================================================================
  // INDIVIDUAL CREATURE RENDERERS
  // =========================================================================

  static void _drawOvalFish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * item.oscillationRate) * 0.25;

    // Tail Fin
    final tailPaint = Paint()..color = item.secondaryColor;
    final tailPath = Path()
      ..moveTo(-22, 0)
      ..lineTo(-38 + sin(animTime * 4) * 3, -14 + wag * 8)
      ..lineTo(-32, 0)
      ..lineTo(-38 + sin(animTime * 4) * 3, 14 - wag * 8)
      ..close();
    canvas.drawPath(tailPath, tailPaint);

    // Body with Abyssrium Directional Sunlit Gradient
    final bodyRect = Rect.fromCenter(center: const Offset(0, 0), width: 50, height: 32);
    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(item.primaryColor, Colors.white, 0.38)!,
        item.primaryColor,
        Color.lerp(item.primaryColor, const Color(0xFF001E3C), 0.45)!,
      ],
    ).createShader(bodyRect);
    canvas.drawOval(bodyRect, Paint()..shader = bodyGradient);

    // Soft dorsal rim sheen
    final rimSheen = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawArc(bodyRect, -pi * 0.85, pi * 0.70, false, rimSheen);

    // Clownfish White Stripes
    if (item.id.contains('clownfish')) {
      final stripePaint = Paint()
        ..color = item.secondaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5;
      final borderPaint = Paint()
        ..color = item.accentColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;

      final p1 = Path()..moveTo(2, -14)..quadraticBezierTo(5, 0, 2, 14);
      final p2 = Path()..moveTo(-10, -11)..quadraticBezierTo(-8, 0, -10, 11);
      canvas.drawPath(p1, stripePaint);
      canvas.drawPath(p1, borderPaint);
      canvas.drawPath(p2, stripePaint);
      canvas.drawPath(p2, borderPaint);
    }

    // Eye
    final eyeWhite = Paint()..color = Colors.white;
    final pupil = Paint()..color = Colors.black;
    canvas.drawCircle(const Offset(14, -5), 4, eyeWhite);
    canvas.drawCircle(const Offset(15, -5), 2.2, pupil);
    canvas.drawCircle(const Offset(16, -6), 0.8, eyeWhite); // highlight

    // Pectoral Fin
    final finPaint = Paint()..color = item.secondaryColor.withValues(alpha: 0.85);
    final finPath = Path()
      ..moveTo(0, 4)
      ..quadraticBezierTo(-6, 14 + wag * 4, 4, 10)
      ..close();
    canvas.drawPath(finPath, finPaint);
  }

  static void _drawStreamlinedFish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * item.oscillationRate) * 0.2;

    // Tail
    final tailPaint = Paint()..color = item.secondaryColor;
    final tailPath = Path()
      ..moveTo(-26, 0)
      ..lineTo(-44, -12 + wag * 6)
      ..lineTo(-36, 0)
      ..lineTo(-44, 12 - wag * 6)
      ..close();
    canvas.drawPath(tailPath, tailPaint);

    // Streamlined body with Abyssrium Directional Sunlit Gradient
    final bodyPath = Path()
      ..moveTo(26, 0)
      ..quadraticBezierTo(0, -16, -26, 0)
      ..quadraticBezierTo(0, 16, 26, 0)
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(item.primaryColor, Colors.white, 0.40)!,
        item.primaryColor,
        Color.lerp(item.primaryColor, const Color(0xFF001E3C), 0.45)!,
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Dorsal rim sheen
    final dorsalSheenPath = Path()
      ..moveTo(24, -1)
      ..quadraticBezierTo(0, -16, -24, -1);
    canvas.drawPath(
      dorsalSheenPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Dorsal Fin
    final dorsalPaint = Paint()..color = item.accentColor;
    final dorsalPath = Path()
      ..moveTo(-12, -13)
      ..lineTo(6, -22)
      ..lineTo(14, -11)
      ..close();
    canvas.drawPath(dorsalPath, dorsalPaint);

    // Eye
    canvas.drawCircle(const Offset(16, -4), 3.5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(17, -4), 2.0, Paint()..color = Colors.black);
  }

  static void _drawNeonTetra(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * item.oscillationRate) * 0.22;

    // Tail
    final tailPaint = Paint()..color = item.primaryColor.withValues(alpha: 0.8);
    final tail = Path()
      ..moveTo(-20, 0)
      ..lineTo(-32, -9 + wag * 5)
      ..lineTo(-26, 0)
      ..lineTo(-32, 9 - wag * 5)
      ..close();
    canvas.drawPath(tail, tailPaint);

    // Top silver body
    final topBody = Paint()..color = const Color(0xFFE0F7FA);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 44, height: 20),
      topBody,
    );

    // Neon Blue Stripe
    final blueStripe = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-16, -2), const Offset(18, -2), blueStripe);

    // Crimson Lower Body
    final redPaint = Paint()..color = item.secondaryColor;
    final redPath = Path()
      ..moveTo(-18, 0)
      ..lineTo(4, 0)
      ..quadraticBezierTo(-6, 9, -18, 0)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // Eye
    canvas.drawCircle(const Offset(14, -3), 2.5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(14.5, -3), 1.5, Paint()..color = Colors.black);
  }

  static void _drawAngelfish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * item.oscillationRate) * 0.15;

    // Tail
    final tailPaint = Paint()..color = item.secondaryColor;
    final tail = Path()
      ..moveTo(-16, 0)
      ..lineTo(-32, -10 + wag * 4)
      ..lineTo(-26, 0)
      ..lineTo(-32, 10 - wag * 4)
      ..close();
    canvas.drawPath(tail, tailPaint);

    // Tall Triangular Body with Abyssrium Directional Gradient
    final bodyPath = Path()
      ..moveTo(22, 0)
      ..lineTo(-4, -28)
      ..lineTo(-18, 0)
      ..lineTo(-4, 28)
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(item.primaryColor, Colors.white, 0.42)!,
        item.primaryColor,
        Color.lerp(item.primaryColor, const Color(0xFF001E3C), 0.50)!,
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Dorsal edge sheen
    final dorsalSheen = Path()
      ..moveTo(20, -1)
      ..lineTo(-4, -28);
    canvas.drawPath(
      dorsalSheen,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Stripes
    final stripePaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-6, -18), const Offset(-6, 18), stripePaint);
    canvas.drawLine(const Offset(6, -12), const Offset(6, 12), stripePaint);

    // Eye
    canvas.drawCircle(const Offset(12, -4), 3.5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(13, -4), 2.0, Paint()..color = Colors.black);
  }

  static void _drawSeaTurtle(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final strokeRate = item.oscillationRate * 2.2;
    final stroke = sin(animTime * strokeRate);
    final strokeVel = cos(animTime * strokeRate);

    canvas.save();
    // Subtle whole-body swimming pitch and heave
    canvas.translate(0, stroke * 1.5);
    canvas.rotate(strokeVel * 0.05);

    // Color definitions
    const skinGreen = Color(0xFF2E7D32);
    const skinDark = Color(0xFF1B5E20);
    const skinHighlight = Color(0xFFA5D6A7);
    const shellBaseDark = Color(0xFF3E2723);
    const shellAmber = Color(0xFF795548);
    const shellGold = Color(0xFFFFB300);

    // 1. Rear Flippers (Rudders - drawn behind shell)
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

      // Wing fill gradient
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

      // Edge scale highlights on flipper
      final rimPaint = Paint()
        ..color = skinHighlight.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawPath(wingPath, rimPaint);

      // Pale mottled scale dots on flippers
      final dotPaint = Paint()..color = skinHighlight.withValues(alpha: 0.3);
      canvas.drawCircle(Offset(18, sign * 10), 1.8, dotPaint);
      canvas.drawCircle(Offset(28, sign * 14), 1.5, dotPaint);
      canvas.drawCircle(Offset(34, sign * 11), 1.2, dotPaint);
    }

    // Top (Left) Front Flipper
    canvas.save();
    canvas.translate(8, -14);
    canvas.rotate(leftWingAngle);
    drawWing(isTop: true);
    canvas.restore();

    // Bottom (Right) Front Flipper
    canvas.save();
    canvas.translate(8, 14);
    canvas.rotate(rightWingAngle);
    drawWing(isTop: false);
    canvas.restore();

    // 3. Carapace (Shell) - Multi-layered & Hydrodynamic
    const shellRect = Rect.fromLTWH(-24, -20, 50, 40);

    // Carapace Base Gradient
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

    // Carapace Rim / Marginal Scutes
    final rimPaint = Paint()
      ..color = const Color(0xFF81C784).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawOval(shellRect, rimPaint);

    // Shell Scute Plates (Vertebral central ridge & costal shields)
    final scuteOutline = Paint()
      ..color = const Color(0xFF261814)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final scuteHighlight = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Central vertebral scutes (hexagons)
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
      canvas.drawPath(hex, scuteOutline);
      canvas.drawPath(hex, scuteHighlight);
    }

    // Lateral radiating scute ridges
    canvas.drawLine(const Offset(-7, -5), const Offset(-12, -18), scuteOutline);
    canvas.drawLine(const Offset(6, -5), const Offset(9, -19), scuteOutline);
    canvas.drawLine(const Offset(-7, 5), const Offset(-12, 18), scuteOutline);
    canvas.drawLine(const Offset(6, 5), const Offset(9, 19), scuteOutline);

    // 4. Head & Neck (With breathing bob and reptilian eye)
    final headBob = strokeVel * 1.2;

    canvas.save();
    canvas.translate(24, headBob);

    // Neck
    final neckPath = Path()
      ..moveTo(0, -6)
      ..lineTo(6, -5)
      ..lineTo(6, 5)
      ..lineTo(0, 6)
      ..close();
    canvas.drawPath(neckPath, Paint()..color = skinDark);

    // Head profile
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

    // Head scale dots
    final scalePaint = Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.5);
    canvas.drawCircle(const Offset(9, -3), 1.2, scalePaint);
    canvas.drawCircle(const Offset(11, 2), 1.0, scalePaint);
    canvas.drawCircle(const Offset(7, 3), 1.1, scalePaint);

    // Eye with specular gleam
    canvas.drawCircle(const Offset(12, -2.5), 2.2, Paint()..color = const Color(0xFF1A1A1A));
    canvas.drawCircle(const Offset(11.5, -2.8), 0.9, Paint()..color = Colors.white);

    canvas.restore();
    canvas.restore();
  }

  static void _drawPufferfish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final finWag = sin(animTime * 8) * 0.3;

    // Round Body
    final bodyPaint = Paint()..color = item.primaryColor;
    canvas.drawCircle(const Offset(0, 0), 22, bodyPaint);

    // Tiny Spikes / Dots
    final spotPaint = Paint()..color = item.secondaryColor;
    for (int i = 0; i < 6; i++) {
      final angle = i * (pi / 3);
      final r = 14.0;
      canvas.drawCircle(Offset(cos(angle) * r, sin(angle) * r), 2.2, spotPaint);
    }

    // Tiny Tail
    final tailPaint = Paint()..color = item.secondaryColor;
    canvas.save();
    canvas.translate(-22, 0);
    canvas.rotate(finWag);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-8, 0), width: 14, height: 10),
      tailPaint,
    );
    canvas.restore();

    // Big Cute Eyes
    canvas.drawCircle(const Offset(10, -6), 5.5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(12, -6), 3.2, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(13, -7), 1.2, Paint()..color = Colors.white);

    // Smiling Beak
    final beak = Paint()
      ..color = const Color(0xFFE65100)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(19, 4), width: 6, height: 6),
      0,
      pi,
      false,
      beak,
    );
  }

  static void _drawSeahorse(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final bob = sin(animTime * 3) * 2;

    final bodyPaint = Paint()..color = item.primaryColor;

    // Curved body path
    final path = Path()
      ..moveTo(6, -18 + bob) // crown
      ..lineTo(0, -14 + bob)
      ..lineTo(8, -12 + bob) // snout
      ..lineTo(4, -8 + bob)
      ..quadraticBezierTo(12, 0, 4, 8) // belly
      ..quadraticBezierTo(-4, 16, -2, 24) // tail curl
      ..quadraticBezierTo(2, 28, 6, 24)
      ..close();
    canvas.drawPath(path, bodyPaint);

    // Fluttering Dorsal Fin
    final finWag = sin(animTime * 12) * 2;
    final finPaint = Paint()..color = item.accentColor.withValues(alpha: 0.8);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-3 + finWag, 2), width: 6, height: 12),
      finPaint,
    );

    // Eye
    canvas.drawCircle(Offset(2, -11 + bob), 2.2, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(2.5, -11 + bob), 1.2, Paint()..color = Colors.black);
  }

  static void _drawJellyfish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final pulse = sin(animTime * 2.5);
    final bellScaleY = 1.0 + pulse * 0.15;
    final bellScaleX = 1.0 - pulse * 0.1;

    // Translucent Bell
    final bellPaint = Paint()..color = item.primaryColor.withValues(alpha: 0.7);
    canvas.save();
    canvas.scale(bellScaleX, bellScaleY);
    final bellPath = Path()
      ..moveTo(-20, 0)
      ..quadraticBezierTo(0, -28, 20, 0)
      ..quadraticBezierTo(0, 4, -20, 0)
      ..close();
    canvas.drawPath(bellPath, bellPaint);
    canvas.restore();

    // Trailing Tentacles
    final tentaclePaint = Paint()
      ..color = item.secondaryColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (int i = -3; i <= 3; i++) {
      final x = i * 5.0;
      final wave = sin(animTime * 4 + i) * 6;
      final tPath = Path()
        ..moveTo(x, 2)
        ..quadraticBezierTo(x + wave, 18, x - wave * 0.5, 34);
      canvas.drawPath(tPath, tentaclePaint);
    }
  }

  static void _drawMantaRay(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wingUndulate = sin(animTime * 2) * 8;

    final rayPaint = Paint()..color = item.primaryColor;
    final wingPath = Path()
      ..moveTo(30, 0) // snout
      ..quadraticBezierTo(0, -32 + wingUndulate, -22, -4)
      ..lineTo(-30, 0)
      ..lineTo(-22, 4)
      ..quadraticBezierTo(0, 32 - wingUndulate, 30, 0)
      ..close();
    canvas.drawPath(wingPath, rayPaint);

    // Pale underbelly shimmer
    final bellyPaint = Paint()..color = item.secondaryColor.withValues(alpha: 0.4);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 0), width: 28, height: 16),
      bellyPaint,
    );

    // Whip Tail
    final tailPaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final tailWave = sin(animTime * 3) * 4;
    canvas.drawLine(const Offset(-30, 0), Offset(-60, tailWave), tailPaint);
  }

  static void _drawShark(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * 3.5) * 0.18;

    // Dorsal Fin
    final dorsalPaint = Paint()..color = item.primaryColor;
    final dorsal = Path()
      ..moveTo(-4, -12)
      ..lineTo(6, -26)
      ..lineTo(14, -10)
      ..close();
    canvas.drawPath(dorsal, dorsalPaint);

    // Tail Fin
    final tail = Path()
      ..moveTo(-32, 0)
      ..lineTo(-54, -20 + wag * 8)
      ..lineTo(-42, 0)
      ..lineTo(-52, 16 - wag * 6)
      ..close();
    canvas.drawPath(tail, dorsalPaint);

    // Sleek Body
    final bodyPath = Path()
      ..moveTo(38, 0) // nose
      ..quadraticBezierTo(8, -14, -32, 0)
      ..quadraticBezierTo(8, 14, 38, 0)
      ..close();
    canvas.drawPath(bodyPath, dorsalPaint);

    // White belly
    final bellyPaint = Paint()..color = item.secondaryColor.withValues(alpha: 0.85);
    final bellyPath = Path()
      ..moveTo(36, 0)
      ..quadraticBezierTo(8, 12, -26, 0)
      ..close();
    canvas.drawPath(bellyPath, bellyPaint);

    // Gills
    final gillPaint = Paint()
      ..color = Colors.black26
      ..strokeWidth = 1.5;
    canvas.drawLine(const Offset(6, -4), const Offset(6, 4), gillPaint);
    canvas.drawLine(const Offset(10, -3), const Offset(10, 3), gillPaint);

    // Eye
    canvas.drawCircle(const Offset(24, -4), 2.5, Paint()..color = Colors.black);
  }

  static void _drawOctopus(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    // Head / Mantle
    final headPaint = Paint()..color = item.primaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -8), width: 34, height: 30),
      headPaint,
    );

    // Big Eyes
    canvas.drawCircle(const Offset(8, -4), 5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(10, -4), 2.8, Paint()..color = Colors.black);

    // Curling Tentacles
    final tentaclePaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = -3; i <= 3; i++) {
      final tX = i * 4.5;
      final wave = sin(animTime * 3 + i) * 8;
      final path = Path()
        ..moveTo(tX, 4)
        ..quadraticBezierTo(tX + wave, 18, tX - wave * 0.6, 28);
      canvas.drawPath(path, tentaclePaint);
    }
  }

  static void _drawAnglerfish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * 2.5) * 0.2;

    // Body
    final bodyPaint = Paint()..color = item.primaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 44, height: 34),
      bodyPaint,
    );

    // Tail
    final tailPaint = Paint()..color = item.secondaryColor;
    final tail = Path()
      ..moveTo(-22, 0)
      ..lineTo(-36, -10 + wag * 6)
      ..lineTo(-30, 0)
      ..lineTo(-36, 10 - wag * 6)
      ..close();
    canvas.drawPath(tail, tailPaint);

    // Sharp Teeth
    final teethPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0;
    canvas.drawLine(const Offset(16, 2), const Offset(14, 8), teethPaint);
    canvas.drawLine(const Offset(20, 2), const Offset(18, 9), teethPaint);

    // Bioluminescent Esca (Lure stalk and bulb)
    final lureStalk = Paint()
      ..color = Colors.white70
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final stalkPath = Path()
      ..moveTo(8, -16)
      ..quadraticBezierTo(20, -32, 28, -22);
    canvas.drawPath(stalkPath, lureStalk);

    final glowBulb = Paint()..color = item.accentColor;
    canvas.drawCircle(const Offset(28, -22), 4.5, glowBulb);

    // Esca halo
    final escaHalo = Paint()
      ..color = item.accentColor.withValues(alpha: 0.4 + 0.2 * sin(animTime * 6))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(const Offset(28, -22), 12, escaHalo);

    // Eye
    canvas.drawCircle(const Offset(12, -6), 3.5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(13, -6), 1.8, Paint()..color = Colors.black);
  }

  static void _drawDivingPig(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final swimWag = sin(animTime * 3) * 0.2;

    // Pink Pig Body
    final bodyPaint = Paint()..color = item.primaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 44, height: 32),
      bodyPaint,
    );

    // Snout
    final snoutPaint = Paint()..color = item.secondaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20, 2), width: 14, height: 10),
      snoutPaint,
    );
    canvas.drawCircle(const Offset(18, 2), 1.5, Paint()..color = Colors.black45);
    canvas.drawCircle(const Offset(22, 2), 1.5, Paint()..color = Colors.black45);

    // Goggles
    final goggleGlass = Paint()..color = const Color(0xFF80D8FF).withValues(alpha: 0.8);
    final goggleFrame = Paint()
      ..color = Colors.black87
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(const Offset(10, -5), 6, goggleGlass);
    canvas.drawCircle(const Offset(10, -5), 6, goggleFrame);

    // Snorkel Tube
    final snorkelPaint = Paint()
      ..color = item.accentColor
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;
    final snorkel = Path()
      ..moveTo(6, 4)
      ..lineTo(14, 4)
      ..lineTo(14, -20)
      ..quadraticBezierTo(14, -26, 20, -26);
    canvas.drawPath(snorkel, snorkelPaint);

    // Swim Flippers (Yellow)
    final flipperPaint = Paint()..color = item.accentColor;
    canvas.save();
    canvas.translate(-22, 4);
    canvas.rotate(swimWag);
    final flipPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-16, -8)
      ..lineTo(-12, 0)
      ..lineTo(-16, 8)
      ..close();
    canvas.drawPath(flipPath, flipperPaint);
    canvas.restore();
  }

  static void _drawSubmarineCat(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    // Glass Bubble Dome
    final glassPaint = Paint()..color = const Color(0xFFB3E5FC).withValues(alpha: 0.6);
    final brassRing = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(const Offset(0, 0), 24, glassPaint);
    canvas.drawCircle(const Offset(0, 0), 24, brassRing);

    // Cat Face inside dome
    final catPaint = Paint()..color = item.primaryColor;
    canvas.drawCircle(const Offset(0, 2), 12, catPaint);

    // Cat Ears
    final earPath = Path()
      ..moveTo(-10, -6)
      ..lineTo(-14, -16)
      ..lineTo(-4, -12)
      ..close();
    canvas.drawPath(earPath, catPaint);

    final earPath2 = Path()
      ..moveTo(4, -12)
      ..lineTo(14, -16)
      ..lineTo(10, -6)
      ..close();
    canvas.drawPath(earPath2, catPaint);

    // Eyes
    canvas.drawCircle(const Offset(-4, 0), 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(4, 0), 2.2, Paint()..color = Colors.black);

    // Propeller spinning behind
    final propSpin = animTime * 15;
    final propPaint = Paint()..color = const Color(0xFFFFB300);
    canvas.save();
    canvas.translate(-24, 0);
    canvas.rotate(propSpin);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 4, height: 18), propPaint);
    canvas.restore();
  }

  static void _drawWhaleSilhouette(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * 1.5) * 0.1;
    final whalePaint = Paint()..color = item.primaryColor.withValues(alpha: 0.25);

    final body = Path()
      ..moveTo(60, 0)
      ..quadraticBezierTo(20, -32, -40, -10)
      ..lineTo(-70, -20 + wag * 8)
      ..lineTo(-62, 0)
      ..lineTo(-70, 20 - wag * 8)
      ..quadraticBezierTo(10, 32, 60, 0)
      ..close();
    canvas.drawPath(body, whalePaint);
  }

  // =========================================================================
  // FLORA RENDERERS
  // =========================================================================

  static void _drawCoralBranch(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final sway = sin(animTime * item.oscillationRate) * 0.08;
    final paint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.save();
    canvas.translate(0, 20);
    canvas.rotate(sway);

    // Main stem
    canvas.drawLine(const Offset(0, 0), const Offset(0, -36), paint);

    // Branches
    final bPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(const Offset(0, -18), const Offset(-16, -32), bPaint);
    canvas.drawLine(const Offset(0, -24), const Offset(16, -38), bPaint);
    canvas.drawLine(const Offset(-16, -32), const Offset(-22, -44), bPaint);

    canvas.restore();
  }

  static void _drawCoralBrain(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final domePaint = Paint()..color = item.primaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 56, height: 42),
      domePaint,
    );

    final linePaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 4; i++) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(0, i * 4.0 - 6), width: 40 - i * 6.0, height: 26),
        0,
        pi,
        false,
        linePaint,
      );
    }
  }

  static void _drawCoralFan(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final sway = sin(animTime * item.oscillationRate) * 0.06;
    canvas.save();
    canvas.rotate(sway);

    final fanPaint = Paint()
      ..color = item.primaryColor.withValues(alpha: 0.8)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    for (int i = -4; i <= 4; i++) {
      final angle = (i * 18.0) * (pi / 180);
      canvas.drawLine(
        const Offset(0, 16),
        Offset(sin(angle) * 36, -cos(angle) * 36),
        fanPaint,
      );
    }

    final rimPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, 16), width: 70, height: 70),
      pi + 0.4,
      pi - 0.8,
      false,
      rimPaint,
    );
    canvas.restore();
  }

  static void _drawKelp(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final sway = sin(animTime * item.oscillationRate) * 14;

    final kelpPaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, 40)
      ..cubicTo(sway * 0.5, 10, -sway * 0.8, -20, sway, -50);
    canvas.drawPath(path, kelpPaint);

    final leafPaint = Paint()..color = item.secondaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(sway * 0.5 + 8, 10), width: 18, height: 8),
      leafPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-sway * 0.8 - 8, -16), width: 18, height: 8),
      leafPaint,
    );
  }

  static void _drawShrimp(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wag = sin(animTime * item.oscillationRate * 2.0);

    // Antennae (long waving curves)
    final antennaPaint = Paint()
      ..color = item.accentColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    final antenna1 = Path()
      ..moveTo(18, -4)
      ..cubicTo(32, -14 + wag * 3, 44, -18, 56, -24 + wag * 5);
    final antenna2 = Path()
      ..moveTo(18, 0)
      ..cubicTo(30, 4 - wag * 2, 42, 8, 54, 6 - wag * 4);
    canvas.drawPath(antenna1, antennaPaint);
    canvas.drawPath(antenna2, antennaPaint);

    // Segmented curved body
    final bodyPaint = Paint()..color = item.primaryColor;
    final bodyPath = Path()
      ..moveTo(18, -4)
      ..cubicTo(10, -12, -4, -10, -14, -2)
      ..cubicTo(-22, 6, -18, 14, -8, 12)
      ..cubicTo(4, 10, 16, 4, 18, -4)
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);

    // White / Accent Striping
    final stripePaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(4, -8), const Offset(4, 8), stripePaint);
    canvas.drawLine(const Offset(-4, -6), const Offset(-4, 10), stripePaint);
    canvas.drawLine(const Offset(-12, -2), const Offset(-10, 10), stripePaint);

    // Tail Fan
    final tailPaint = Paint()..color = item.secondaryColor;
    final tail = Path()
      ..moveTo(-18, 2)
      ..lineTo(-28, -4 + wag * 2)
      ..lineTo(-30, 4)
      ..lineTo(-28, 10 - wag * 2)
      ..close();
    canvas.drawPath(tail, tailPaint);

    // Eye
    canvas.drawCircle(const Offset(14, -6), 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(13.5, -6.5), 0.8, Paint()..color = Colors.white);
  }

  static void _drawCrab(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final clawSnap = sin(animTime * item.oscillationRate) * 0.2;

    // Legs (left and right sides)
    final legPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = -1; i <= 1; i++) {
      final legX = i * 10.0;
      final legWiggle = sin(animTime * 4.0 + i) * 2.0;
      // Top legs
      canvas.drawLine(Offset(legX, -10), Offset(legX + 6, -20 + legWiggle), legPaint);
      // Bottom legs
      canvas.drawLine(Offset(legX, 10), Offset(legX + 6, 20 - legWiggle), legPaint);
    }

    // Left and Right Claws
    void drawClaw({required bool isTop}) {
      final sign = isTop ? -1.0 : 1.0;
      canvas.save();
      canvas.translate(14, sign * 14);
      canvas.rotate(sign * (0.3 + clawSnap));
      final clawPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(8, sign * 4, 16, sign * 2, 20, sign * 8)
        ..cubicTo(16, sign * 14, 4, sign * 10, 0, 0)
        ..close();
      canvas.drawPath(clawPath, Paint()..color = item.primaryColor);
      canvas.restore();
    }

    drawClaw(isTop: true);
    drawClaw(isTop: false);

    // Oval Carapace Shell
    final shellPaint = Paint()..color = item.primaryColor;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 34, height: 26),
      shellPaint,
    );

    // Shell Accent Rim
    final rimPaint = Paint()
      ..color = item.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 0), width: 28, height: 20),
      rimPaint,
    );

    // Eye stalks
    final eyePaint = Paint()..color = Colors.black;
    canvas.drawCircle(const Offset(10, -5), 2.2, eyePaint);
    canvas.drawCircle(const Offset(10, 5), 2.2, eyePaint);
    canvas.drawCircle(const Offset(10.5, -5.5), 0.8, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(10.5, 4.5), 0.8, Paint()..color = Colors.white);
  }

  static void _drawSnail(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    // Snail Soft Foot
    final footPaint = Paint()..color = item.secondaryColor;
    final footPath = Path()
      ..moveTo(-18, 10)
      ..quadraticBezierTo(0, 14, 20, 10)
      ..quadraticBezierTo(22, 6, 16, 2)
      ..lineTo(-16, 2)
      ..close();
    canvas.drawPath(footPath, footPaint);

    // Eye Stalks
    final stalkBob = sin(animTime * 2.0) * 2.0;
    final stalkPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(16, 4), Offset(24, -4 + stalkBob), stalkPaint);
    canvas.drawCircle(Offset(24, -4 + stalkBob), 1.8, Paint()..color = Colors.black);

    // Spiral Shell
    final shellPaint = Paint()..color = item.primaryColor;
    canvas.drawCircle(const Offset(-2, -4), 16, shellPaint);

    // Concentric Spiral Rings
    final spiralPaint = Paint()
      ..color = item.accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(const Offset(-2, -4), 11, spiralPaint);
    canvas.drawCircle(const Offset(-2, -4), 6, spiralPaint);
  }

  static void _drawSeaUrchin(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final pulse = sin(animTime * 2.5) * 1.5;

    // Radiating Spines
    final spinePaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 20; i++) {
      final angle = i * (pi * 2 / 20);
      final r = 24.0 + pulse + (i % 2 == 0 ? 4.0 : 0.0);
      canvas.drawLine(
        Offset.zero,
        Offset(cos(angle) * r, sin(angle) * r),
        spinePaint,
      );
    }

    // Central Sphere
    final corePaint = Paint()..color = item.secondaryColor;
    canvas.drawCircle(Offset.zero, 12, corePaint);

    // Glowing Mote / Highlight
    canvas.drawCircle(
      const Offset(-2, -2),
      4,
      Paint()..color = item.accentColor.withValues(alpha: 0.8),
    );
  }

  static void _drawStarfish(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wave = sin(animTime * 1.5) * 0.08;

    canvas.save();
    canvas.rotate(wave);

    final path = Path();
    const int points = 5;
    const double outerR = 26.0;
    const double innerR = 10.0;

    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = i * pi / points - pi / 2;
      final x = cos(angle) * r;
      final y = sin(angle) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    // Body
    canvas.drawPath(path, Paint()..color = item.primaryColor);

    // Textured Ridge
    final ridgePaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, ridgePaint);

    // Center Madreporite Bead
    canvas.drawCircle(Offset.zero, 3.5, Paint()..color = item.accentColor);
    canvas.restore();
  }

  static void _drawRibbonEel(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    // Long ribbon body path
    final eelPath = Path();
    eelPath.moveTo(-46, 0);
    for (double x = -46; x <= 36; x += 4) {
      final y = sin(animTime * 3.5 + (x / 14)) * 9.0;
      eelPath.lineTo(x, y);
    }

    // Ribbon fill stroke
    final eelPaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(eelPath, eelPaint);

    // Dorsal Yellow/Accent Fin
    final finPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(eelPath, finPaint);

    // Head & Open Beak Jaw
    final headY = sin(animTime * 3.5 + (36 / 14)) * 9.0;
    canvas.drawCircle(Offset(38, headY), 4.5, Paint()..color = item.primaryColor);

    // Flared nostrils / Beak
    canvas.drawLine(
      Offset(40, headY - 1),
      Offset(46, headY - 4),
      Paint()
        ..color = item.accentColor
        ..strokeWidth = 1.5,
    );

    // Eye
    canvas.drawCircle(Offset(36, headY - 2), 2.0, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(35.5, headY - 2.5), 0.8, Paint()..color = Colors.white);
  }

  static void _drawDolphin(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final flukeWave = sin(animTime * item.oscillationRate) * 8.0;

    // Body
    final bodyPaint = Paint()..color = item.primaryColor;
    final dolphinPath = Path()
      ..moveTo(38, 0) // rostrum
      ..cubicTo(26, -12, 4, -14, -14, -6)
      ..cubicTo(-30, 0, -42, flukeWave * 0.6, -50, flukeWave)
      ..cubicTo(-40, flukeWave + 6, -26, 8, -10, 8)
      ..cubicTo(12, 8, 28, 4, 38, 0)
      ..close();
    canvas.drawPath(dolphinPath, bodyPaint);

    // Pale Belly (Ventral)
    final bellyPaint = Paint()..color = item.accentColor;
    final bellyPath = Path()
      ..moveTo(24, 2)
      ..cubicTo(10, 8, -12, 8, -26, 4)
      ..cubicTo(-10, 3, 10, 2, 24, 2)
      ..close();
    canvas.drawPath(bellyPath, bellyPaint);

    // Dorsal Fin
    final dorsal = Path()
      ..moveTo(-4, -13)
      ..cubicTo(-2, -24, -10, -26, -14, -22)
      ..lineTo(-12, -10)
      ..close();
    canvas.drawPath(dorsal, bodyPaint);

    // Pectoral Flipper
    final flipper = Path()
      ..moveTo(6, 2)
      ..cubicTo(4, 14, -4, 18, -8, 14)
      ..lineTo(2, 4)
      ..close();
    canvas.drawPath(flipper, bodyPaint);

    // Tail Fluke
    final fluke = Path()
      ..moveTo(-50, flukeWave)
      ..lineTo(-60, flukeWave - 10)
      ..lineTo(-56, flukeWave)
      ..lineTo(-60, flukeWave + 10)
      ..close();
    canvas.drawPath(fluke, bodyPaint);

    // Eye
    canvas.drawCircle(const Offset(22, -3), 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(21.5, -3.5), 0.8, Paint()..color = Colors.white);
  }

  static void _drawOrca(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final flukeWave = sin(animTime * item.oscillationRate) * 7.0;

    // Black Body
    final bodyPaint = Paint()..color = item.primaryColor;
    final orcaPath = Path()
      ..moveTo(44, 0)
      ..cubicTo(32, -16, 8, -18, -16, -8)
      ..cubicTo(-36, 0, -48, flukeWave * 0.7, -58, flukeWave)
      ..cubicTo(-46, flukeWave + 8, -28, 12, -8, 12)
      ..cubicTo(14, 12, 34, 6, 44, 0)
      ..close();
    canvas.drawPath(orcaPath, bodyPaint);

    // White Belly Patch
    final whitePaint = Paint()..color = item.secondaryColor;
    final whiteBelly = Path()
      ..moveTo(30, 2)
      ..cubicTo(16, 12, -14, 12, -34, 4)
      ..cubicTo(-14, 4, 14, 3, 30, 2)
      ..close();
    canvas.drawPath(whiteBelly, whitePaint);

    // White Eye Oval Patch
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20, -7), width: 12, height: 6),
      whitePaint,
    );

    // Tall Triangular Dorsal Fin
    final dorsal = Path()
      ..moveTo(-2, -16)
      ..lineTo(-8, -36)
      ..lineTo(-18, -12)
      ..close();
    canvas.drawPath(dorsal, bodyPaint);

    // Tail Fluke
    final fluke = Path()
      ..moveTo(-58, flukeWave)
      ..lineTo(-70, flukeWave - 14)
      ..lineTo(-64, flukeWave)
      ..lineTo(-70, flukeWave + 14)
      ..close();
    canvas.drawPath(fluke, bodyPaint);

    // Eye
    canvas.drawCircle(const Offset(26, -3), 2.0, Paint()..color = Colors.black);
  }

  static void _drawAnemone(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    // Pedicle / Base Stalk
    final stalkPaint = Paint()..color = item.secondaryColor;
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(0, 16), width: 22, height: 16),
      stalkPaint,
    );

    // Undulating Tentacles
    final tentaclePaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = -6; i <= 6; i++) {
      final sway = sin(animTime * item.oscillationRate + i * 0.5) * 8.0;
      final startX = i * 3.5;
      final path = Path()
        ..moveTo(startX, 8)
        ..cubicTo(startX + sway * 0.5, -4, startX - sway * 0.5, -18, startX + sway, -32);
      canvas.drawPath(path, tentaclePaint);

      // Glowing tips
      canvas.drawCircle(
        Offset(startX + sway, -32),
        2.5,
        Paint()..color = item.accentColor,
      );
    }
  }

  static void _drawSquid(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final wave = sin(animTime * item.oscillationRate * 2.0);

    // Torpedo Mantle Body
    final bodyPaint = Paint()..color = item.primaryColor;
    final mantle = Path()
      ..moveTo(28, 0)
      ..cubicTo(18, -12, -10, -12, -24, 0)
      ..cubicTo(-10, 12, 18, 12, 28, 0)
      ..close();
    canvas.drawPath(mantle, bodyPaint);

    // Side Triangular Fins
    final finPaint = Paint()..color = item.secondaryColor;
    final leftFin = Path()
      ..moveTo(24, -4)
      ..lineTo(38, -14 + wave * 2)
      ..lineTo(14, -10)
      ..close();
    final rightFin = Path()
      ..moveTo(24, 4)
      ..lineTo(38, 14 - wave * 2)
      ..lineTo(14, 10)
      ..close();
    canvas.drawPath(leftFin, finPaint);
    canvas.drawPath(rightFin, finPaint);

    // Trailing Tentacles
    final tentaclePaint = Paint()
      ..color = item.primaryColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = -3; i <= 3; i++) {
      final tWave = sin(animTime * 3.0 + i) * 6.0;
      final tPath = Path()
        ..moveTo(-24, i * 2.5)
        ..cubicTo(-36, i * 3.0 + tWave, -48, i * 2.0 - tWave, -58, i * 4.0 + tWave);
      canvas.drawPath(tPath, tentaclePaint);
    }

    // Large Eye
    canvas.drawCircle(const Offset(-16, -3), 3.0, Paint()..color = Colors.black);
    canvas.drawCircle(const Offset(-15.5, -3.5), 1.2, Paint()..color = item.accentColor);
  }

  static void _drawAncientRock(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    // Rocky Mound Structure
    final rockPaint = Paint()..color = item.primaryColor;
    final rockPath = Path()
      ..moveTo(-34, 20)
      ..lineTo(-24, -10)
      ..lineTo(-6, -22)
      ..lineTo(16, -18)
      ..lineTo(32, 20)
      ..close();
    canvas.drawPath(rockPath, rockPaint);

    // Moss / Algae highlights
    final mossPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-22, -8), const Offset(-8, -20), mossPaint);
    canvas.drawLine(const Offset(-4, -20), const Offset(14, -16), mossPaint);

    // Crystal Mineral Shimmer
    final shimmer = (sin(animTime * 2.0) * 0.5 + 0.5);
    final crystalPaint = Paint()
      ..color = item.accentColor.withValues(alpha: 0.4 + shimmer * 0.5);
    canvas.drawCircle(const Offset(4, -8), 3.0, crystalPaint);
    canvas.drawCircle(const Offset(-12, 4), 2.5, crystalPaint);
  }

  static void _drawAtlantisRuler(Canvas canvas, AquascapeCreatureItem item, double animTime) {
    final aura = sin(animTime * 3.0) * 2.0;

    // Glowing Divinity Halo
    final haloPaint = Paint()
      ..color = item.accentColor.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(Offset.zero, 28 + aura, haloPaint);

    // Regal Mantle / Robe
    final robePaint = Paint()..color = item.primaryColor;
    final robePath = Path()
      ..moveTo(0, -18)
      ..cubicTo(18, -10, 22, 16, 0, 24)
      ..cubicTo(-22, 16, -18, -10, 0, -18)
      ..close();
    canvas.drawPath(robePath, robePaint);

    // Golden Crown & Beard
    final goldPaint = Paint()..color = item.secondaryColor;
    // Crown
    final crown = Path()
      ..moveTo(-8, -20)
      ..lineTo(-12, -28)
      ..lineTo(-4, -24)
      ..lineTo(0, -30)
      ..lineTo(4, -24)
      ..lineTo(12, -28)
      ..lineTo(8, -20)
      ..close();
    canvas.drawPath(crown, goldPaint);

    // Golden Trident in Hand
    final tridentPaint = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(18, 22), const Offset(18, -32), tridentPaint);
    // Trident prongs
    canvas.drawLine(const Offset(12, -26), const Offset(12, -34), tridentPaint);
    canvas.drawLine(const Offset(18, -28), const Offset(18, -38), tridentPaint);
    canvas.drawLine(const Offset(24, -26), const Offset(24, -34), tridentPaint);
    canvas.drawLine(const Offset(12, -26), const Offset(24, -26), tridentPaint);

    // Glowing Eyes
    canvas.drawCircle(const Offset(-3, -12), 1.8, Paint()..color = item.accentColor);
    canvas.drawCircle(const Offset(3, -12), 1.8, Paint()..color = item.accentColor);
  }
}

