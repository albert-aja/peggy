import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class DolphinCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_dolphin');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Powerful mammalian fluke downstrokes create forward thrust bursts
    final flukeStroke = pow((sin(animTime * 3.5) + 1.0) / 2.0, 2.0);
    return baseSpeed * (0.8 + 0.5 * flukeStroke);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Joyful undulating up-and-down swimming pattern of cetaceans
    final undulation = sin(animTime * 3.5) * 0.45;
    component.position.y += undulation;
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

    // Mammalian vertical fluke flex
    final spinalFlex = sin(animTime * 3.5) * 0.25;

    // --- 1. Fluke (Horizontal Tail Fin) ---
    canvas.save();
    canvas.translate(w * 0.20, center.dy);
    canvas.rotate(spinalFlex);

    final flukePath = Path()
      ..moveTo(0, 0)
      ..cubicTo(-w * 0.08, -h * 0.24, -w * 0.16, -h * 0.30, -w * 0.20, -h * 0.26)
      ..cubicTo(-w * 0.15, -h * 0.08, -w * 0.08, 0, -w * 0.12, 0) // Median notch
      ..cubicTo(-w * 0.08, 0, -w * 0.15, h * 0.08, -w * 0.20, h * 0.26)
      ..cubicTo(-w * 0.16, h * 0.30, -w * 0.08, h * 0.24, 0, 0)
      ..close();
    canvas.drawPath(flukePath, Paint()..color = const Color(0xFF1976D2));
    canvas.restore();

    // --- 2. Hydrodynamic Dolphin Body ---
    final bodyPath = Path()
      ..moveTo(w * 0.90, center.dy) // Rostrum tip
      ..cubicTo(w * 0.86, center.dy - 5, w * 0.78, center.dy - h * 0.25, w * 0.55, center.dy - h * 0.25)
      ..cubicTo(w * 0.38, center.dy - h * 0.22, w * 0.28, center.dy - 6 + spinalFlex * 10, w * 0.18, center.dy - 3 + spinalFlex * 12)
      ..lineTo(w * 0.18, center.dy + 3 + spinalFlex * 12)
      ..cubicTo(w * 0.28, center.dy + 6 + spinalFlex * 10, w * 0.38, center.dy + h * 0.20, w * 0.55, center.dy + h * 0.20)
      ..cubicTo(w * 0.75, center.dy + h * 0.18, w * 0.86, center.dy + 4, w * 0.90, center.dy)
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF1E88E5), // Cerulean dorsal cape
        Color(0xFF64B5F6), // Sky blue flank
        Colors.white,      // Pure white countershaded belly
      ],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Soft dorsal rim sheen (Abyssrium light reflection)
    final dorsalSheen = Path()
      ..moveTo(w * 0.88, center.dy)
      ..cubicTo(w * 0.84, center.dy - 5, w * 0.78, center.dy - h * 0.25, w * 0.55, center.dy - h * 0.25)
      ..cubicTo(w * 0.38, center.dy - h * 0.22, w * 0.28, center.dy - 6 + spinalFlex * 10, w * 0.18, center.dy - 3 + spinalFlex * 12);
    canvas.drawPath(
      dorsalSheen,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    final dorsalPath = Path()
      ..moveTo(w * 0.54, center.dy - h * 0.24)
      ..cubicTo(w * 0.50, center.dy - h * 0.48, w * 0.42, center.dy - h * 0.52, w * 0.38, center.dy - h * 0.46)
      ..cubicTo(w * 0.42, center.dy - h * 0.36, w * 0.44, center.dy - h * 0.22, w * 0.42, center.dy - h * 0.20)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF1565C0));

    // --- 4. Pectoral Flippers ---
    final pectPath = Path()
      ..moveTo(w * 0.65, center.dy + h * 0.08)
      ..cubicTo(w * 0.56, center.dy + h * 0.34, w * 0.50, center.dy + h * 0.36, w * 0.46, center.dy + h * 0.30)
      ..cubicTo(w * 0.52, center.dy + h * 0.18, w * 0.58, center.dy + h * 0.08, w * 0.60, center.dy + h * 0.06)
      ..close();
    canvas.drawPath(pectPath, Paint()..color = const Color(0xFF1976D2));

    // --- 5. Melon Forehead, Blowhole, Eye & Smiling Beak ---
    // Smiling mouth crease
    final smilePaint = Paint()
      ..color = const Color(0xFF0D47A1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final smilePath = Path()
      ..moveTo(w * 0.90, center.dy)
      ..cubicTo(w * 0.85, center.dy + 2, w * 0.80, center.dy + 1, w * 0.76, center.dy - 1);
    canvas.drawPath(smilePath, smilePaint);

    // Friendly dark eye
    final eyePos = Offset(w * 0.77, center.dy - 6);
    canvas.drawCircle(eyePos, 2.6, Paint()..color = const Color(0xFF1A237E));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.9, Paint()..color = Colors.white);

    // Blowhole on top of melon
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.70, center.dy - h * 0.22), width: 3.5, height: 1.5),
      Paint()..color = const Color(0xFF0D47A1),
    );

    canvas.restore();
  }
}
