import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class MantaRayCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_manta_ray');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Powerful downward wing flap generates forward surge, followed by long smooth glide
    final flapPhase = (sin(animTime * 1.5) + 1.0) / 2.0;
    return baseSpeed * (0.7 + 0.6 * pow(flapPhase, 2.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Gentle vertical lift during downward wing downstrokes
    final lift = sin(animTime * 1.5) * 0.28;
    component.position.y += lift;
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

    final wingFlap = sin(animTime * 1.5);
    final wingOffsetY = wingFlap * (h * 0.14);

    // --- 1. Long Whip Tail ---
    final tailPath = Path()
      ..moveTo(w * 0.22, center.dy)
      ..cubicTo(
        w * 0.12,
        center.dy + sin(animTime * 2.0) * 8,
        w * 0.04,
        center.dy - sin(animTime * 2.0) * 10,
        -w * 0.15,
        center.dy + sin(animTime * 1.8) * 12,
      );
    final tailPaint = Paint()
      ..color = const Color(0xFF263238)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(tailPath, tailPaint);

    // --- 2. Hydrofoil Pectoral Wings ---
    final bodyPath = Path()
      ..moveTo(w * 0.82, center.dy) // Rostrum / Head center
      // Top wing
      ..cubicTo(
        w * 0.70,
        center.dy - h * 0.35 + wingOffsetY * 0.5,
        w * 0.52,
        center.dy - h * 0.55 + wingOffsetY,
        w * 0.40,
        center.dy - h * 0.52 + wingOffsetY,
      )
      ..cubicTo(
        w * 0.32,
        center.dy - h * 0.45 + wingOffsetY,
        w * 0.28,
        center.dy - h * 0.15,
        w * 0.22,
        center.dy,
      )
      // Bottom wing
      ..cubicTo(
        w * 0.28,
        center.dy + h * 0.15,
        w * 0.32,
        center.dy + h * 0.45 - wingOffsetY,
        w * 0.40,
        center.dy + h * 0.52 - wingOffsetY,
      )
      ..cubicTo(
        w * 0.52,
        center.dy + h * 0.55 - wingOffsetY,
        w * 0.70,
        center.dy + h * 0.35 - wingOffsetY * 0.5,
        w * 0.82,
        center.dy,
      )
      ..close();

    // Stealth black-slate gradient on dorsal side
    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF37474F), // Slate gray
        Color(0xFF212121), // Velvet stealth black
        Color(0xFF1B2428), // Deep onyx
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // White shoulder chevron markings
    final chevronPaint = Paint()
      ..color = const Color(0xFFECEFF1).withOpacity(0.85)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final topChevron = Path()
      ..moveTo(w * 0.65, center.dy - 6)
      ..lineTo(w * 0.52, center.dy - h * 0.25 + wingOffsetY * 0.4);
    canvas.drawPath(topChevron, chevronPaint);

    final botChevron = Path()
      ..moveTo(w * 0.65, center.dy + 6)
      ..lineTo(w * 0.52, center.dy + h * 0.25 - wingOffsetY * 0.4);
    canvas.drawPath(botChevron, chevronPaint);

    // --- 3. Cephalic Horns (Front Feeding Lobes) ---
    final hornPaint = Paint()..color = const Color(0xFF263238);
    final topHorn = Path()
      ..moveTo(w * 0.80, center.dy - 6)
      ..cubicTo(w * 0.88, center.dy - 10, w * 0.94, center.dy - 8, w * 0.92, center.dy - 4)
      ..close();
    canvas.drawPath(topHorn, hornPaint);

    final botHorn = Path()
      ..moveTo(w * 0.80, center.dy + 6)
      ..cubicTo(w * 0.88, center.dy + 10, w * 0.94, center.dy + 8, w * 0.92, center.dy + 4)
      ..close();
    canvas.drawPath(botHorn, hornPaint);

    // Eyes on lateral edges of head
    final eyePaint = Paint()..color = const Color(0xFF00E5FF);
    canvas.drawCircle(Offset(w * 0.77, center.dy - 9), 2.2, eyePaint);
    canvas.drawCircle(Offset(w * 0.77, center.dy + 9), 2.2, eyePaint);
    canvas.drawCircle(Offset(w * 0.77, center.dy - 9), 1.0, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(w * 0.77, center.dy + 9), 1.0, Paint()..color = Colors.black);

    // Leading edge rim sheen (Abyssrium water reflection)
    final leadingEdgeSheen = Paint()
      ..color = const Color(0xFF80D8FF).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(bodyPath, leadingEdgeSheen);

    // Cyan bioluminescent edge shimmer in deep water
    if (isNightOrDeep) {
      final glowPaint = Paint()
        ..color = const Color(0xFF00E5FF).withOpacity(0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 4.0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawPath(bodyPath, glowPaint);
    }

    canvas.restore();
  }
}
