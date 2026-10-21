import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BloomingAnemoneFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_blooming_anemone');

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
    final center = Offset(w / 2, h * 0.62);

    final bloomPhase = (sin(animTime * 2.2) + 1.0) / 2.0;
    final bloomScale = 0.85 + 0.30 * bloomPhase;

    // --- 1. Bioluminescent Glow Halo ---
    final haloPaint = Paint()
      ..color = const Color(0xFFE91E63).withOpacity(0.35 + 0.2 * bloomPhase)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);
    canvas.drawCircle(center, w * 0.40 * bloomScale, haloPaint);

    // --- 2. Base Pedestal Foot ---
    final footRect = Rect.fromCenter(center: Offset(center.dx, h * 0.86), width: 36, height: 16);
    canvas.drawOval(footRect, Paint()..color = const Color(0xFF880E4F));

    // --- 3. Waving Outer Tentacles (24 tentacles) ---
    final tentacleCount = 24;
    final radX = (w * 0.38) * bloomScale;
    final radY = (h * 0.18) * bloomScale;

    final tPaint = Paint()
      ..color = const Color(0xFFE91E63)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final tipPaint = Paint()..color = const Color(0xFF00E676);

    for (int t = 0; t < tentacleCount; t++) {
      final a = (t / tentacleCount.toDouble()) * (2 * pi);
      final ox = center.dx + cos(a) * radX;
      final oy = center.dy + sin(a) * radY;

      final wave = sin(animTime * 4.0 + t * 0.5) * 8.0;
      final tLen = h * 0.32 + sin(t) * 8;

      final tPath = Path()..moveTo(ox, oy);
      final ex = ox + cos(a) * (14 * bloomScale) + wave;
      final ey = oy - tLen;

      tPath.quadraticBezierTo(ox + wave * 0.5, oy - tLen * 0.5, ex, ey);
      canvas.drawPath(tPath, tPaint);

      // Glowing emerald tip
      canvas.drawCircle(Offset(ex, ey), 2.5, tipPaint);
      canvas.drawCircle(Offset(ex, ey), 1.0, Paint()..color = Colors.white);
    }

    // --- 4. Glowing Carpet Disc Core ---
    final discRect = Rect.fromCenter(
      center: center,
      width: (w * 0.45) * bloomScale,
      height: (h * 0.22) * bloomScale,
    );
    final discGrad = RadialGradient(
      colors: const [
        Color(0xFF00E676),
        Color(0xFFE91E63),
        Color(0xFF880E4F),
      ],
    ).createShader(discRect);
    canvas.drawOval(discRect, Paint()..shader = discGrad);

    // Glowing mouth
    canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFFF8BBD0));
  }
}
