import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BranchCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_branch_coral');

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

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.90 * (1.0 - item.baseScale) / item.baseScale);

    // Coral stem base
    final stem = Path()
      ..moveTo(base.dx - 12, base.dy)
      ..lineTo(base.dx + 12, base.dy)
      ..lineTo(base.dx + 6, base.dy - 14)
      ..lineTo(base.dx - 6, base.dy - 14)
      ..close();
    canvas.drawPath(stem, Paint()..color = const Color(0xFF00838F));

    // Staghorn Antler Branch Architecture
    final branches = [
      // (startX, startY, endX, endY, strokeWidth)
      [base.dx - 2, base.dy - 14, base.dx - 18, base.dy - 36, 5.0],
      [base.dx - 18, base.dy - 36, base.dx - 26, base.dy - 54, 3.8],
      [base.dx - 18, base.dy - 36, base.dx - 12, base.dy - 52, 3.5],

      [base.dx + 2, base.dy - 14, base.dx + 16, base.dy - 34, 5.0],
      [base.dx + 16, base.dy - 34, base.dx + 26, base.dy - 52, 3.8],
      [base.dx + 16, base.dy - 34, base.dx + 10, base.dy - 56, 3.6],

      [base.dx, base.dy - 14, base.dx, base.dy - 44, 4.5],
      [base.dx, base.dy - 44, base.dx - 4, base.dy - 60, 3.2],
    ];

    for (final b in branches) {
      final p1 = Offset(b[0], b[1]);
      final p2 = Offset(b[2], b[3]);
      final sw = b[4];

      final branchGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF00ACC1),
          Color(0xFF00E5FF),
          Color(0xFF80D8FF),
        ],
      ).createShader(Rect.fromPoints(p1, p2));

      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..shader = branchGrad
          ..strokeWidth = sw
          ..strokeCap = StrokeCap.round,
      );
    }

    // Luminescent Axial Coralite Growth Tips (Pure White / Cyan Glowing Beads)
    final tipOffsets = [
      Offset(base.dx - 26, base.dy - 54),
      Offset(base.dx - 12, base.dy - 52),
      Offset(base.dx + 26, base.dy - 52),
      Offset(base.dx + 10, base.dy - 56),
      Offset(base.dx - 4, base.dy - 60),
    ];

    for (final tip in tipOffsets) {
      canvas.drawCircle(tip, 2.5, Paint()..color = const Color(0xFF00E5FF));
      canvas.drawCircle(tip, 1.4, Paint()..color = const Color(0xFFE0F7FA));
      canvas.drawCircle(tip, 0.7, Paint()..color = Colors.white);
    }

    canvas.restore();
  }
}
