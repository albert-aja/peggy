import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SpiralCoralTowerFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_spiral_coral_tower');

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
    final base = Offset(w / 2, h * 0.92);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.92 * (1.0 - item.baseScale) / item.baseScale);

    // Basal rock anchor
    final rockRect = Rect.fromCenter(center: Offset(base.dx, base.dy + 4), width: 28, height: 10);
    canvas.drawOval(rockRect, Paint()..color = const Color(0xFF212121));

    // Corkscrew spiral ascending wire
    final totalHeight = 62.0;
    const loops = 4;
    const spiralRadius = 14.0;

    final spiralPath = Path()..moveTo(base.dx, base.dy);
    final polyps = <Offset>[];

    const steps = 60;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final y = base.dy - (t * totalHeight);
      final angle = t * loops * 2 * pi;
      final sway = sin(animTime * 1.2 + t * 3.0) * 4.0 * t;
      final x = base.dx + cos(angle) * (spiralRadius * (0.6 + 0.4 * (1.0 - t))) + sway;

      if (i == 0) {
        spiralPath.moveTo(x, y);
      } else {
        spiralPath.lineTo(x, y);
      }

      if (i % 4 == 0) {
        polyps.add(Offset(x, y));
      }
    }

    // Shadow wire line
    final shadowWire = Paint()
      ..color = const Color(0xFF212121)
      ..strokeWidth = 3.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(spiralPath, shadowWire);

    // Glowing amber wire spine
    final amberWire = Paint()
      ..color = const Color(0xFFFF6D00)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(spiralPath, amberWire);

    // Golden polyps along corkscrew
    final polypPaint = Paint()..color = const Color(0xFFFFD54F);
    for (int i = 0; i < polyps.length; i++) {
      final p = polyps[i];
      final polypPulse = 1.0 + 0.3 * sin(animTime * 2.5 + i);
      canvas.drawCircle(p, 1.4 * polypPulse, polypPaint);
    }

    // Ascending tip sparkle
    final tip = polyps.isNotEmpty ? polyps.last : base;
    final tipGlow = Paint()
      ..color = const Color(0xFFFFD54F).withAlpha(180)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawCircle(tip, 4.0, tipGlow);
    canvas.drawCircle(tip, 2.0, Paint()..color = Colors.white);

    canvas.restore();
  }
}
