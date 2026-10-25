import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class AncientReefRockFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_ancient_reef_rock');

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

    // --- 1. Craggy Volcanic Basalt Silhouette ---
    final rockPath = Path()
      ..moveTo(base.dx - 40, base.dy + 4)
      ..lineTo(base.dx - 45, base.dy - 12)
      ..lineTo(base.dx - 32, base.dy - 32)
      ..lineTo(base.dx - 18, base.dy - 40)
      ..lineTo(base.dx - 4, base.dy - 48)
      ..lineTo(base.dx + 16, base.dy - 44)
      ..lineTo(base.dx + 34, base.dy - 26)
      ..lineTo(base.dx + 44, base.dy - 14)
      ..lineTo(base.dx + 42, base.dy + 4)
      ..close();

    final rockGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [
        Color(0xFF455A64), // Basalt crag highlight
        Color(0xFF37474F), // Slate granite
        Color(0xFF212121), // Abyssal shadow
      ],
    ).createShader(rockPath.getBounds());
    canvas.drawPath(rockPath, Paint()..shader = rockGrad);

    // Basalt facet lines
    final facetPaint = Paint()
      ..color = const Color(0xFF1E282D)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(base.dx - 18, base.dy - 40), Offset(base.dx - 10, base.dy - 14), facetPaint);
    canvas.drawLine(Offset(base.dx - 4, base.dy - 48), Offset(base.dx + 12, base.dy - 20), facetPaint);
    canvas.drawLine(Offset(base.dx + 16, base.dy - 44), Offset(base.dx + 28, base.dy - 10), facetPaint);

    // --- 2. Ancient Encrusting Calcareous Algae Patches ---
    final algaePaint = Paint()..color = const Color(0xFFE91E63).withAlpha(160);
    canvas.drawOval(Rect.fromCenter(center: Offset(base.dx - 22, base.dy - 24), width: 14, height: 8), algaePaint);
    canvas.drawOval(Rect.fromCenter(center: Offset(base.dx + 20, base.dy - 18), width: 16, height: 9), algaePaint);

    // --- 3. Cyan Bioluminescent Mineral Seam & Crystal Geode ---
    final pulse = 0.7 + 0.3 * sin(animTime * 1.8);
    final gemSeam = Path()
      ..moveTo(base.dx - 14, base.dy - 28)
      ..lineTo(base.dx - 6, base.dy - 22)
      ..lineTo(base.dx + 4, base.dy - 26);
    canvas.drawPath(
      gemSeam,
      Paint()
        ..color = const Color(0xFF00E5FF).withAlpha((200 * pulse).toInt())
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke,
    );

    // Embedded sparkling gems
    final gemPaint = Paint()..color = Colors.white.withAlpha((220 * pulse).toInt());
    canvas.drawCircle(Offset(base.dx - 6, base.dy - 22), 2.2, gemPaint);
    canvas.drawCircle(Offset(base.dx + 2, base.dy - 25), 1.5, gemPaint);

    canvas.restore();
  }
}
