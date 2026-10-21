import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class RainbowCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_rainbow_coral_cluster');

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

    final shift = (sin(animTime * 1.5) + 1.0) / 2.0;

    // --- 1. Spectral Rainbow Aura ---
    final auraPaint = Paint()
      ..color = Color.lerp(
        const Color(0xFFFF4081).withOpacity(0.35),
        const Color(0xFF00E5FF).withOpacity(0.35),
        shift,
      )!
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
    canvas.drawCircle(Offset(base.dx, base.dy - h * 0.45), w * 0.38, auraPaint);

    // --- 2. Branching Antler Structure (Acropora) ---
    final branches = [
      [-18.0, h * 0.50, -0.35],
      [-10.0, h * 0.70, -0.16],
      [0.0, h * 0.80, 0.0],
      [10.0, h * 0.72, 0.16],
      [18.0, h * 0.52, 0.35],
    ];

    final branchColors = [
      const Color(0xFFFF4081), // Neon magenta
      const Color(0xFFE040FB), // Purple
      const Color(0xFF00E5FF), // Cyan
      const Color(0xFF00E676), // Lime green
      const Color(0xFFFFD700), // Amber
    ];

    for (int b = 0; b < branches.length; b++) {
      final br = branches[b];
      final ox = br[0];
      final bh = br[1];
      final tilt = br[2];

      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(tilt);

      final branchPath = Path()
        ..moveTo(-5, 0)
        ..lineTo(-3, -bh)
        ..lineTo(3, -bh)
        ..lineTo(5, 0)
        ..close();

      final branchGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          branchColors[b % branchColors.length],
          branchColors[(b + 2) % branchColors.length],
          Colors.white,
        ],
      ).createShader(branchPath.getBounds());
      canvas.drawPath(branchPath, Paint()..shader = branchGrad);

      // Glowing tip polyp
      canvas.drawCircle(Offset(0, -bh), 3.0, Paint()..color = const Color(0xFF00E5FF));
      canvas.drawCircle(Offset(0, -bh), 1.4, Paint()..color = Colors.white);

      // Sub-branches
      if (b % 2 == 1) {
        canvas.drawLine(
          Offset(0, -bh * 0.6),
          Offset(8, -bh * 0.75),
          Paint()..color = branchColors[(b + 1) % branchColors.length]..strokeWidth = 3.0..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(8, -bh * 0.75), 2.2, Paint()..color = Colors.white);
      }

      canvas.restore();
    }
  }
}
