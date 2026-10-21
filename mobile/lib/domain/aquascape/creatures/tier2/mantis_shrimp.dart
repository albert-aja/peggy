import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class MantisShrimpCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_mantis_shrimp');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Sharp spring-loaded burst cadence
    final burst = sin(animTime * 4.0) > 0.6 ? 1.5 : 0.8;
    return baseSpeed * burst;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Crawl & dart motion
    component.position.y += sin(animTime * 5.0) * 0.2;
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

    final punchCycle = sin(animTime * 3.0);
    final isPunching = punchCycle > 0.7;
    final punchExtend = isPunching ? (punchCycle - 0.7) / 0.3 * 14.0 : 0.0;

    // --- 1. Tail Fan (Uropods) with Peacock Blue Spots ---
    canvas.save();
    canvas.translate(w * 0.16, center.dy);
    final tailFan = Path()
      ..moveTo(0, 0)
      ..lineTo(-14, -10)
      ..lineTo(-16, 0)
      ..lineTo(-14, 10)
      ..close();
    canvas.drawPath(tailFan, Paint()..color = const Color(0xFF00E5FF));
    // Blue eye spots
    canvas.drawCircle(const Offset(-8, -4), 2.0, Paint()..color = const Color(0xFF1A237E));
    canvas.drawCircle(const Offset(-8, 4), 2.0, Paint()..color = const Color(0xFF1A237E));
    canvas.restore();

    // --- 2. Segmented Emerald & Rainbow Carapace ---
    final segmentColors = [
      const Color(0xFF00C853), // Emerald green
      const Color(0xFF00E5FF), // Cyan
      const Color(0xFF00B0FF), // Azure
      const Color(0xFFFF9100), // Orange
      const Color(0xFFFF3D00), // Scarlet red
    ];

    for (int s = 0; s < 5; s++) {
      final sx = w * 0.22 + (s * 10);
      final sRect = Rect.fromCenter(
        center: Offset(sx, center.dy),
        width: 13,
        height: h * 0.38 - (s == 4 ? 6 : 0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(sRect, const Radius.circular(4)),
        Paint()..color = segmentColors[s % segmentColors.length],
      );
      // Red trim
      canvas.drawRRect(
        RRect.fromRectAndRadius(sRect, const Radius.circular(4)),
        Paint()
          ..color = const Color(0xFFFF1744)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // --- 3. Swimming / Walking Pleopods Underneath ---
    final legPaint = Paint()
      ..color = const Color(0xFFFFAB00)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (int l = 0; l < 4; l++) {
      final lx = w * 0.30 + (l * 10);
      final paddle = sin(animTime * 12.0 + l) * 4.0;
      canvas.drawLine(
        Offset(lx, center.dy + h * 0.16),
        Offset(lx - 4 + paddle, center.dy + h * 0.32),
        legPaint,
      );
    }

    // --- 4. Spring-Loaded Smashing Clubs (Dactyls) ---
    final clubBase = Offset(w * 0.68, center.dy + 4);
    final clubPaint = Paint()..color = const Color(0xFFFF3D00);

    // Folded arm & punching fist
    canvas.drawLine(
      clubBase,
      Offset(clubBase.dx + 4 + punchExtend * 0.5, clubBase.dy + 8),
      Paint()..color = const Color(0xFFFF9100)..strokeWidth = 3.0,
    );
    canvas.drawCircle(
      Offset(clubBase.dx + 6 + punchExtend, clubBase.dy + 6),
      4.0, // The devastating impact hammer club
      clubPaint,
    );
    // Impact spark shockwave if punching
    if (isPunching && punchExtend > 8.0) {
      canvas.drawCircle(
        Offset(clubBase.dx + 6 + punchExtend, clubBase.dy + 6),
        7.0,
        Paint()
          ..color = Colors.white.withOpacity(0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // --- 5. Pivoting Hyper-Spectral Stalk Eyes ---
    final eyeBase = Offset(w * 0.66, center.dy - h * 0.16);
    final eyeAngle = sin(animTime * 4.0) * 0.25;

    // Stalks
    canvas.drawLine(
      eyeBase,
      Offset(eyeBase.dx + cos(eyeAngle) * 8, eyeBase.dy - 8 + sin(eyeAngle) * 4),
      Paint()..color = const Color(0xFF00E676)..strokeWidth = 2.5,
    );

    final eyeCenter = Offset(eyeBase.dx + cos(eyeAngle) * 8, eyeBase.dy - 8 + sin(eyeAngle) * 4);
    // Banded tripartite eye
    canvas.drawOval(
      Rect.fromCenter(center: eyeCenter, width: 7, height: 9),
      Paint()..color = const Color(0xFFFFD600),
    );
    // Midband black horizontal stripe
    canvas.drawLine(
      Offset(eyeCenter.dx - 3.5, eyeCenter.dy),
      Offset(eyeCenter.dx + 3.5, eyeCenter.dy),
      Paint()..color = Colors.black..strokeWidth = 2.0,
    );
    // Eye shine
    canvas.drawCircle(Offset(eyeCenter.dx + 1.5, eyeCenter.dy - 2), 0.8, Paint()..color = Colors.white);

    // Antennae
    final antPaint = Paint()..color = const Color(0xFFFF1744)..strokeWidth = 1.0;
    canvas.drawLine(eyeBase, Offset(eyeBase.dx + 18, eyeBase.dy - 14), antPaint);
    canvas.drawLine(eyeBase, Offset(eyeBase.dx + 16, eyeBase.dy - 20), antPaint);

    canvas.restore();
  }
}
