import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class NeonTetraCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_neon_tetra');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // High-speed schooling twitch
    final burst = sin(animTime * 7.0) > 0.4 ? 1.4 : 0.85;
    return baseSpeed * burst;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 6.5) * 0.18;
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
    canvas.scale(item.baseScale, item.baseScale);

    final tailWag = sin(animTime * 16.0) * 0.28;

    // --- 1. Translucent Forked Caudal Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-10, -7)
      ..lineTo(-7, 0)
      ..lineTo(-10, 7)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = Colors.white.withAlpha(190));
    canvas.restore();

    // --- 2. Slender Torpedo Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 18, center.dy) // Snout
      ..cubicTo(center.dx + 10, center.dy - 7, center.dx - 4, center.dy - 7, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 4, center.dy + 7, center.dx + 10, center.dy + 7, center.dx + 18, center.dy)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFFCFD8DC).withAlpha(150));

    // --- 3. Iridescent Cyan Lateral Neon Stripe ---
    final neonPath = Path()
      ..moveTo(center.dx + 15, center.dy - 1)
      ..lineTo(center.dx - 6, center.dy - 1)
      ..lineTo(center.dx - 17, center.dy - 0.5);

    final neonGlow = Paint()
      ..color = const Color(0xFF00E5FF).withAlpha(200)
      ..strokeWidth = 2.4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5)
      ..style = PaintingStyle.stroke;
    canvas.drawPath(neonPath, neonGlow);

    final neonCore = Paint()
      ..color = const Color(0xFF84FFFF)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(neonPath, neonCore);

    // --- 4. Radiant Crimson Ventral Belly & Peduncle ---
    final crimsonPath = Path()
      ..moveTo(center.dx - 2, center.dy)
      ..lineTo(center.dx - 18, center.dy)
      ..cubicTo(center.dx - 12, center.dy + 6, center.dx - 4, center.dy + 6, center.dx - 2, center.dy)
      ..close();
    canvas.drawPath(crimsonPath, Paint()..color = const Color(0xFFFF1744));

    // Eye (Electric blue pupil ring)
    final eyePos = Offset(center.dx + 12, center.dy - 1);
    canvas.drawCircle(eyePos, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFF00E5FF));

    canvas.restore();
  }
}
