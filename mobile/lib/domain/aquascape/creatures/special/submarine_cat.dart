import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/special_mythical_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SubmarineCatCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      specialMythicalItems.firstWhere((i) => i.id == 'c_submarine_cat');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Constant diesel engine hum with slight buoyancy rhythm
    return baseSpeed * (1.0 + 0.15 * sin(animTime * 2.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Gentle vertical submarine hover drift
    component.position.y += sin(animTime * 1.8) * 0.25;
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

    // --- 1. Propeller at the rear ---
    final propX = w * 0.14;
    final propY = center.dy;
    final propSpin = animTime * 18.0;

    // Propeller shaft
    final shaftPaint = Paint()..color = const Color(0xFFB8860B);
    canvas.drawRect(Rect.fromLTWH(propX, propY - 3, w * 0.08, 6), shaftPaint);

    // Spinning propeller blades
    final bladePaint = Paint()
      ..color = const Color(0xFFFFD700)
      ..style = PaintingStyle.fill;
    canvas.save();
    canvas.translate(propX, propY);
    final bladeStretch = sin(propSpin);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: 6,
        height: 22 * bladeStretch.abs().clamp(0.2, 1.0),
      ),
      bladePaint,
    );
    canvas.restore();

    // Propeller bubbles trailing behind
    final bubblePaint = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 4; i++) {
      final bOffset = ((animTime * 45 + i * 20) % 50);
      final bx = propX - bOffset;
      final by = propY + sin(animTime * 8 + i) * 6;
      final bRadius = (2.5 - (bOffset / 50) * 1.8).clamp(0.8, 3.0);
      canvas.drawCircle(Offset(bx, by), bRadius, bubblePaint);
    }

    // --- 2. Yellow Brass Submarine Hull ---
    final hullRect = Rect.fromCenter(
      center: Offset(center.dx + 4, center.dy),
      width: w * 0.65,
      height: h * 0.52,
    );
    final hullGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFFFEE58), // bright sun yellow top highlight
        Color(0xFFFFB300), // brass amber
        Color(0xFFFF8F00), // deep brass shadow
      ],
    ).createShader(hullRect);

    final hullPaint = Paint()
      ..shader = hullGradient
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(hullRect, Radius.circular(hullRect.height / 2)),
      hullPaint,
    );

    // Hull border & rivets
    final borderPaint = Paint()
      ..color = const Color(0xFFB8860B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(hullRect, Radius.circular(hullRect.height / 2)),
      borderPaint,
    );

    // --- 3. Top Periscope Tower & Periscope ---
    final towerRect = Rect.fromLTWH(w * 0.48, h * 0.16, w * 0.14, h * 0.15);
    canvas.drawRRect(
      RRect.fromRectAndRadius(towerRect, const Radius.circular(3)),
      hullPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(towerRect, const Radius.circular(3)),
      borderPaint,
    );

    // Periscope tube & lens
    final periPath = Path()
      ..moveTo(w * 0.55, h * 0.16)
      ..lineTo(w * 0.55, h * 0.06)
      ..lineTo(w * 0.62, h * 0.06)
      ..lineTo(w * 0.62, h * 0.10)
      ..lineTo(w * 0.57, h * 0.10);
    final periPaint = Paint()
      ..color = const Color(0xFF8D6E63)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(periPath, periPaint);

    // Periscope blue glass lens
    final lensPaint = Paint()..color = const Color(0xFF00E5FF);
    canvas.drawCircle(Offset(w * 0.63, h * 0.08), 2.5, lensPaint);

    // --- 4. Submarine Glass Porthole Window ---
    final portholeCenter = Offset(w * 0.60, center.dy);
    final portholeRadius = h * 0.20;

    // Brass porthole rim
    final rimPaint = Paint()
      ..color = const Color(0xFFD4AF37)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawCircle(portholeCenter, portholeRadius, rimPaint);

    // Water glass backing
    final glassPaint = Paint()
      ..color = const Color(0xFF001E3C).withOpacity(0.85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(portholeCenter, portholeRadius - 1.5, glassPaint);

    // --- 5. Ginger Cat inside the Porthole ---
    canvas.save();
    canvas.clipPath(
      Path()
        ..addOval(
          Rect.fromCircle(
            center: portholeCenter,
            radius: portholeRadius - 1.5,
          ),
        ),
    );

    final catCenter = Offset(portholeCenter.dx, portholeCenter.dy + 4);
    // Cat ears
    final earPaint = Paint()..color = const Color(0xFFFF9800);
    final earInner = Paint()..color = const Color(0xFFFFCDD2);

    final leftEar = Path()
      ..moveTo(catCenter.dx - 12, catCenter.dy - 6)
      ..lineTo(catCenter.dx - 8, catCenter.dy - 17)
      ..lineTo(catCenter.dx - 3, catCenter.dy - 8)
      ..close();
    canvas.drawPath(leftEar, earPaint);
    final leftEarIn = Path()
      ..moveTo(catCenter.dx - 10, catCenter.dy - 7)
      ..lineTo(catCenter.dx - 8, catCenter.dy - 14)
      ..lineTo(catCenter.dx - 4, catCenter.dy - 9)
      ..close();
    canvas.drawPath(leftEarIn, earInner);

    final rightEar = Path()
      ..moveTo(catCenter.dx + 3, catCenter.dy - 8)
      ..lineTo(catCenter.dx + 8, catCenter.dy - 17)
      ..lineTo(catCenter.dx + 12, catCenter.dy - 6)
      ..close();
    canvas.drawPath(rightEar, earPaint);
    final rightEarIn = Path()
      ..moveTo(catCenter.dx + 4, catCenter.dy - 9)
      ..lineTo(catCenter.dx + 8, catCenter.dy - 14)
      ..lineTo(catCenter.dx + 10, catCenter.dy - 7)
      ..close();
    canvas.drawPath(rightEarIn, earInner);

    // Cat head
    final catHeadPaint = Paint()..color = const Color(0xFFFFB74D);
    canvas.drawCircle(catCenter, 13.0, catHeadPaint);

    // Cheeks
    final muzzlePaint = Paint()..color = const Color(0xFFFFF3E0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(catCenter.dx, catCenter.dy + 4),
        width: 14,
        height: 8,
      ),
      muzzlePaint,
    );

    // Tiny pink nose
    final nosePaint = Paint()..color = const Color(0xFFF06292);
    canvas.drawCircle(Offset(catCenter.dx, catCenter.dy + 2), 1.8, nosePaint);

    // Big green cat eyes
    final eyePaint = Paint()..color = const Color(0xFF00E676);
    final pupilPaint = Paint()..color = const Color(0xFF212121);
    final eyeY = catCenter.dy - 1;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(catCenter.dx - 4.5, eyeY), width: 4.5, height: 6),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(catCenter.dx + 4.5, eyeY), width: 4.5, height: 6),
      eyePaint,
    );

    // Slit pupils
    canvas.drawOval(
      Rect.fromCenter(center: Offset(catCenter.dx - 4.5, eyeY), width: 1.5, height: 4.5),
      pupilPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(catCenter.dx + 4.5, eyeY), width: 1.5, height: 4.5),
      pupilPaint,
    );

    // Whiskers
    final whiskerPaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(catCenter.dx - 5, catCenter.dy + 3),
      Offset(catCenter.dx - 14, catCenter.dy + 2),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(catCenter.dx - 5, catCenter.dy + 5),
      Offset(catCenter.dx - 13, catCenter.dy + 6),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(catCenter.dx + 5, catCenter.dy + 3),
      Offset(catCenter.dx + 14, catCenter.dy + 2),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(catCenter.dx + 5, catCenter.dy + 5),
      Offset(catCenter.dx + 13, catCenter.dy + 6),
      whiskerPaint,
    );

    // Porthole glass curved reflection highlight
    final glassShine = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(
      Rect.fromCircle(center: portholeCenter, radius: portholeRadius - 3),
      -pi * 0.75,
      pi * 0.45,
      false,
      glassShine,
    );
    canvas.restore();

    // --- 6. Front Headlight Beam ---
    final lightOrigin = Offset(hullRect.right - 2, center.dy);
    final beamPath = Path()
      ..moveTo(lightOrigin.dx, lightOrigin.dy - 3)
      ..lineTo(w * 1.05, lightOrigin.dy - 18)
      ..lineTo(w * 1.05, lightOrigin.dy + 18)
      ..lineTo(lightOrigin.dx, lightOrigin.dy + 3)
      ..close();
    final beamGradient = LinearGradient(
      colors: [
        const Color(0xFFFFF9C4).withOpacity(0.55),
        const Color(0xFFFFF9C4).withOpacity(0.0),
      ],
    ).createShader(beamPath.getBounds());
    canvas.drawPath(beamPath, Paint()..shader = beamGradient);

    canvas.restore();
  }
}
