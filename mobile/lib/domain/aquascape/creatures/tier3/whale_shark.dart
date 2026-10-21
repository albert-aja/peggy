import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class WhaleSharkCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_whale_shark');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Gentle steady momentum of a titanic filter-feeder
    return baseSpeed * (1.0 + 0.12 * sin(animTime * 1.4));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Majestic slow vertical heave
    component.position.y += sin(animTime * 1.2) * 0.22;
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

    final caudalWag = sin(animTime * 1.8) * 0.18;
    final mouthOpen = (sin(animTime * 1.5) + 1.0) / 2.0;

    // --- 1. Tail & Crescent Caudal Fin ---
    canvas.save();
    canvas.translate(w * 0.22, center.dy);
    canvas.rotate(caudalWag);

    final finPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(-w * 0.12, -h * 0.45, -w * 0.18, -h * 0.52, -w * 0.25, -h * 0.50)
      ..cubicTo(-w * 0.20, -h * 0.20, -w * 0.14, 0, -w * 0.18, 0)
      ..cubicTo(-w * 0.14, 0, -w * 0.20, h * 0.20, -w * 0.22, h * 0.38)
      ..cubicTo(-w * 0.16, h * 0.38, -w * 0.10, h * 0.28, 0, 0)
      ..close();
    final finPaint = Paint()..color = const Color(0xFF1565C0);
    canvas.drawPath(finPath, finPaint);
    canvas.restore();

    // --- 2. Titanic Streamlined Body ---
    final bodyPath = Path()
      ..moveTo(w * 0.88, center.dy - 6) // Wide flat snout
      ..cubicTo(w * 0.88, center.dy - h * 0.28, w * 0.55, center.dy - h * 0.35, w * 0.40, center.dy - h * 0.22)
      ..lineTo(w * 0.20, center.dy - 6)
      ..lineTo(w * 0.20, center.dy + 6)
      ..cubicTo(w * 0.40, center.dy + h * 0.22, w * 0.65, center.dy + h * 0.28, w * 0.88, center.dy + 6)
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF0D47A1), // Deep navy
        Color(0xFF1976D2), // Ocean blue
        Color(0xFFBBDEFB), // Pale white belly countershading
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Soft dorsal rim sheen (Abyssrium light reflection)
    final dorsalSheen = Path()
      ..moveTo(w * 0.88, center.dy - 6)
      ..cubicTo(w * 0.88, center.dy - h * 0.28, w * 0.55, center.dy - h * 0.35, w * 0.40, center.dy - h * 0.22)
      ..lineTo(w * 0.20, center.dy - 6);
    canvas.drawPath(
      dorsalSheen,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    // Dorsal fin
    final dorsalPath = Path()
      ..moveTo(w * 0.48, center.dy - h * 0.28)
      ..lineTo(w * 0.42, center.dy - h * 0.52)
      ..lineTo(w * 0.36, center.dy - h * 0.46)
      ..lineTo(w * 0.38, center.dy - h * 0.22)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF0D47A1));

    // Pectoral fin (lower paddle)
    final pectPath = Path()
      ..moveTo(w * 0.68, center.dy + h * 0.18)
      ..lineTo(w * 0.52, center.dy + h * 0.46)
      ..lineTo(w * 0.46, center.dy + h * 0.42)
      ..lineTo(w * 0.58, center.dy + h * 0.16)
      ..close();
    canvas.drawPath(pectPath, Paint()..color = const Color(0xFF1565C0));

    // --- 4. Starry Constellation White Spots & Ridges ---
    // Longitudinal ridge lines
    final ridgePaint = Paint()
      ..color = const Color(0xFF64B5F6).withOpacity(0.4)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(w * 0.72, center.dy - h * 0.15), Offset(w * 0.32, center.dy - 8), ridgePaint);
    canvas.drawLine(Offset(w * 0.70, center.dy), Offset(w * 0.30, center.dy), ridgePaint);
    canvas.drawLine(Offset(w * 0.68, center.dy + h * 0.12), Offset(w * 0.34, center.dy + 6), ridgePaint);

    // Dazzling white spots
    final spotPaint = Paint()..color = Colors.white.withOpacity(0.9);
    final spots = [
      Offset(w * 0.76, center.dy - 10), Offset(w * 0.72, center.dy - 16), Offset(w * 0.68, center.dy - 12),
      Offset(w * 0.64, center.dy - 18), Offset(w * 0.60, center.dy - 14), Offset(w * 0.56, center.dy - 20),
      Offset(w * 0.52, center.dy - 15), Offset(w * 0.48, center.dy - 18), Offset(w * 0.44, center.dy - 12),
      Offset(w * 0.74, center.dy - 4), Offset(w * 0.68, center.dy - 5), Offset(w * 0.62, center.dy - 6),
      Offset(w * 0.56, center.dy - 7), Offset(w * 0.50, center.dy - 6), Offset(w * 0.44, center.dy - 5),
      Offset(w * 0.38, center.dy - 6), Offset(w * 0.34, center.dy - 5), Offset(w * 0.30, center.dy - 4),
      Offset(w * 0.72, center.dy + 4), Offset(w * 0.65, center.dy + 6), Offset(w * 0.58, center.dy + 8),
      Offset(w * 0.50, center.dy + 8), Offset(w * 0.42, center.dy + 6), Offset(w * 0.35, center.dy + 4),
    ];
    for (final spot in spots) {
      canvas.drawCircle(spot, 1.8, spotPaint);
    }

    // --- 5. Wide Filter-Feeding Mouth & Tiny Eye ---
    final mouthY = center.dy;
    final mouthGap = 4.0 + 5.0 * mouthOpen;
    final mouthPaint = Paint()
      ..color = const Color(0xFF0D1B2A)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.88, mouthY), width: 6, height: mouthGap),
      mouthPaint,
    );

    // Tiny eye at edge of snout
    final eyePos = Offset(w * 0.83, center.dy - 12);
    canvas.drawCircle(eyePos, 2.4, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.8, Paint()..color = Colors.white);

    // 5 Gill slits
    final gillPaint = Paint()
      ..color = const Color(0xFF0D47A1).withOpacity(0.6)
      ..strokeWidth = 1.2;
    for (int g = 0; g < 5; g++) {
      final gx = w * 0.73 - (g * 3.5);
      canvas.drawLine(Offset(gx, center.dy - 6), Offset(gx, center.dy + 6), gillPaint);
    }

    canvas.restore();
  }
}
