import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class TubeCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_tube_coral');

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
    final base = Offset(w / 2, h * 0.88);

    // Coral tube definitions: (offsetX, height, tiltAngle)
    final tubes = [
      [-16.0, h * 0.45, -0.22],
      [-6.0, h * 0.58, -0.08],
      [8.0, h * 0.52, 0.12],
      [18.0, h * 0.40, 0.25],
    ];

    for (int i = 0; i < tubes.length; i++) {
      final t = tubes[i];
      final ox = t[0];
      final th = t[1];
      final tilt = t[2];

      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(tilt);

      // --- Calcite Orange Tube ---
      final tubePath = Path()
        ..moveTo(-7, 0)
        ..lineTo(-5, -th)
        ..lineTo(5, -th)
        ..lineTo(7, 0)
        ..close();

      final tubeGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFFE65100),
          Color(0xFFFF6D00),
          Color(0xFFFF9E80),
        ],
      ).createShader(tubePath.getBounds());
      canvas.drawPath(tubePath, Paint()..shader = tubeGrad);

      // Tube rim
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -th), width: 10, height: 4),
        Paint()..color = const Color(0xFFBF360C),
      );

      // --- Sunburst Yellow Feeding Tentacles ---
      final tentaclePaint = Paint()
        ..color = const Color(0xFFFFD600)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;

      for (int ten = 0; ten < 7; ten++) {
        final a = -pi * 0.85 + (ten * (pi * 0.70 / 6));
        final tenLen = 8.0 + sin(animTime * 3.0 + i + ten) * 2.5;
        final tx = cos(a) * tenLen;
        final ty = -th + sin(a) * tenLen;
        canvas.drawLine(Offset(0, -th), Offset(tx, ty), tentaclePaint);
      }

      // Yellow glowing oral center
      canvas.drawCircle(Offset(0, -th), 2.0, Paint()..color = const Color(0xFFFFF59D));

      canvas.restore();
    }
  }
}
