import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GoldenSeaFanFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_golden_sea_fan');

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

    final fanSway = sin(animTime * 1.3) * 0.09;

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(fanSway);

    // --- 1. Golden Shimmer Halo ---
    final haloPaint = Paint()
      ..color = const Color(0xFFFFD54F).withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
    canvas.drawCircle(Offset(0, -h * 0.45), w * 0.35, haloPaint);

    // --- 2. Golden Lace Ribs (11 ribs) ---
    final ribCount = 11;
    final fanRadius = h * 0.78;
    final ribPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 2.2;

    final endpoints = <Offset>[];

    for (int r = 0; r < ribCount; r++) {
      final a = -pi * 0.85 + (r * (pi * 0.70 / (ribCount - 1)));
      final rx = cos(a) * fanRadius;
      final ry = sin(a) * fanRadius;
      endpoints.add(Offset(rx, ry));
      canvas.drawLine(Offset.zero, Offset(rx, ry), ribPaint);
    }

    // Interlaced golden netting
    final netPaint = Paint()
      ..color = const Color(0xFFFFE082).withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    for (double ring = 0.25; ring <= 1.0; ring += 0.12) {
      final ringPath = Path();
      for (int r = 0; r < endpoints.length; r++) {
        final pt = endpoints[r] * ring;
        if (r == 0) ringPath.moveTo(pt.dx, pt.dy); else ringPath.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(ringPath, netPaint);
    }

    // White pearl polyps along perimeter
    final pearlPaint = Paint()..color = Colors.white;
    for (final pt in endpoints) {
      canvas.drawCircle(pt, 2.4, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawCircle(pt, 1.2, pearlPaint);
    }

    canvas.restore();
  }
}
