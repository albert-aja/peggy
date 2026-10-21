import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class AtlantisKingCreature extends BaseCreatureDef {
  @override
  final AquascapeCreatureItem item = const AquascapeCreatureItem(
    id: 'c_atlantis_king',
    name: 'Atlantis King',
    scientificName: 'Rex atlantidis primus',
    tier: CreatureTier.specialMythical,
    category: CreatureCategory.mythical,
    preferredLayer: EcoLayerType.deepOcean,
    bodyShape: BodyShapeType.atlantisRuler,
    description: 'The ancient sovereign of the Sunken Realm wielding the Trident of Prosperity.',
    primaryColor: Color(0xFF0D47A1),
    secondaryColor: Color(0xFFFFD700),
    accentColor: Color(0xFF00E5FF),
    bioluminescentGlow: Color(0xFF00E5FF),
    baseScale: 1.8,
    swimSpeed: 24.0,
    oscillationRate: 2.0,
    pearlCost: 150,
    coinCost: 1500,
  );

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Majestic, steady sovereign glide
    return baseSpeed * (0.85 + 0.15 * sin(animTime * 1.5));
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
    double animTime, {
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  }) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);

    if (isFacingLeft) {
      canvas.scale(-1.0, 1.0);
    }
    canvas.scale(item.baseScale, item.baseScale);

    // Floating sovereign hover
    final hover = sin(animTime * 2.2) * 3.0;
    canvas.translate(0, hover);

    // 1. Pulsing Divine Aura Halo
    final auraRadius = 32.0 + sin(animTime * 3.0) * 3.5;
    final haloPaint = Paint()
      ..color = item.accentColor.withValues(alpha: 0.35 + 0.15 * sin(animTime * 4.0))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawCircle(Offset.zero, auraRadius, haloPaint);

    // 2. Flowing Royal Cape / Mantle
    final capeSway = sin(animTime * 2.5) * 4.0;
    final capePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF00E5FF)],
      ).createShader(const Rect.fromLTWH(-20, -18, 40, 44));

    final capePath = Path()
      ..moveTo(-8, -12)
      ..cubicTo(-22, 4 + capeSway, -26, 22 - capeSway, -14, 28)
      ..cubicTo(0, 32, 14, 28, 6, 24)
      ..cubicTo(-2, 16, -2, -4, -8, -12)
      ..close();
    canvas.drawPath(capePath, capePaint);

    // 3. Regal Armor / Robe Body
    final robePaint = Paint()..color = const Color(0xFF0A2463);
    final robePath = Path()
      ..moveTo(0, -14)
      ..cubicTo(14, -8, 16, 14, 0, 22)
      ..cubicTo(-16, 14, -14, -8, 0, -14)
      ..close();
    canvas.drawPath(robePath, robePaint);

    // Gold Trim on Armor
    final goldBorder = Paint()
      ..color = item.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawPath(robePath, goldBorder);

    // 4. Regal Head, Flowing White Beard & Hair
    final skinPaint = Paint()..color = const Color(0xFFFFCCBC);
    canvas.drawCircle(const Offset(0, -16), 7, skinPaint);

    // Flowing White Beard
    final beardWave = sin(animTime * 3.0) * 2.0;
    final beardPaint = Paint()..color = const Color(0xFFECEFF1);
    final beardPath = Path()
      ..moveTo(-6, -14)
      ..quadraticBezierTo(-4 + beardWave, -4, 0, -1 + beardWave)
      ..quadraticBezierTo(4 + beardWave, -4, 6, -14)
      ..close();
    canvas.drawPath(beardPath, beardPaint);

    // Glowing Cyan Eyes
    final eyeGlow = Paint()..color = const Color(0xFF00E5FF);
    canvas.drawCircle(const Offset(-2.5, -18), 1.5, eyeGlow);
    canvas.drawCircle(const Offset(2.5, -18), 1.5, eyeGlow);
    canvas.drawCircle(const Offset(-2.5, -18), 2.8, Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.4));
    canvas.drawCircle(const Offset(2.5, -18), 2.8, Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.4));

    // 5. Crown of the Sunken Empire
    final crownPaint = Paint()..color = item.secondaryColor;
    final crownPath = Path()
      ..moveTo(-7, -22)
      ..lineTo(-10, -28)
      ..lineTo(-3, -25)
      ..lineTo(0, -31)
      ..lineTo(3, -25)
      ..lineTo(10, -28)
      ..lineTo(7, -22)
      ..close();
    canvas.drawPath(crownPath, crownPaint);

    // Pearl Jewel on Central Crown Point
    canvas.drawCircle(const Offset(0, -31), 1.5, Paint()..color = Colors.white);

    // 6. Golden Trident with Lightning Energy Sparks!
    final tridentX = 16.0;
    final tridentStaff = Paint()
      ..color = item.secondaryColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    // Staff
    canvas.drawLine(Offset(tridentX, 22), Offset(tridentX, -30), tridentStaff);

    // Trident Crossbar & 3 Prongs
    canvas.drawLine(Offset(tridentX - 6, -26), Offset(tridentX + 6, -26), tridentStaff);
    canvas.drawLine(Offset(tridentX - 6, -26), Offset(tridentX - 6, -34), tridentStaff);
    canvas.drawLine(Offset(tridentX, -28), Offset(tridentX, -38), tridentStaff);
    canvas.drawLine(Offset(tridentX + 6, -26), Offset(tridentX + 6, -34), tridentStaff);

    // Trident Power Sparks (Radiating electric arc motes)
    final sparkPulse = (animTime * 8.0) % 3.0;
    final sparkPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.9)
      ..strokeWidth = 1.2;

    for (int i = 0; i < 3; i++) {
      final sparkAngle = (i * 2.1) + sparkPulse;
      final sx = tridentX + cos(sparkAngle) * 7.0;
      final sy = -35.0 + sin(sparkAngle) * 5.0;
      canvas.drawCircle(Offset(sx, sy), 1.2, sparkPaint);
      canvas.drawLine(Offset(tridentX, -35), Offset(sx, sy), sparkPaint);
    }

    canvas.restore();
  }
}
