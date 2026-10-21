import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class FanCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_fan_coral');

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

    final fanSway = sin(animTime * 1.2) * 0.08;

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(fanSway);

    // --- 1. Base Trunk Attachment ---
    canvas.drawRect(
      const Rect.fromLTWH(-6, -8, 12, 10),
      Paint()..color = const Color(0xFF4A148C),
    );

    // --- 2. Fan Fan Ribs & Lace Lattice ---
    final ribCount = 9;
    final fanRadius = h * 0.75;
    final ribPaint = Paint()
      ..color = const Color(0xFF8E24AA)
      ..strokeWidth = 2.0;

    final ribEndpoints = <Offset>[];

    for (int r = 0; r < ribCount; r++) {
      final a = -pi * 0.82 + (r * (pi * 0.64 / (ribCount - 1)));
      final rx = cos(a) * fanRadius;
      final ry = sin(a) * fanRadius;
      ribEndpoints.add(Offset(rx, ry));
      canvas.drawLine(Offset.zero, Offset(rx, ry), ribPaint);
    }

    // Concentric web arches connecting the ribs
    final latticePaint = Paint()
      ..color = const Color(0xFFCE93D8).withOpacity(0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    for (double ring = 0.3; ring <= 1.0; ring += 0.14) {
      final ringPath = Path();
      for (int r = 0; r < ribEndpoints.length; r++) {
        final pt = ribEndpoints[r] * ring;
        if (r == 0) ringPath.moveTo(pt.dx, pt.dy); else ringPath.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(ringPath, latticePaint);
    }

    // Outer rim lace polyps
    final polypPaint = Paint()..color = const Color(0xFFF3E5F5);
    for (final pt in ribEndpoints) {
      canvas.drawCircle(pt, 2.2, polypPaint);
    }

    canvas.restore();
  }
}
