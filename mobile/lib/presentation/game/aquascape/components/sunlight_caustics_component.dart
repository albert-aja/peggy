import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class SunlightCausticsComponent extends PositionComponent {
  double _time = 0.0;
  double intensity = 1.0; // modulated by day/night

  SunlightCausticsComponent({required super.size}) : super(priority: -80);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (intensity <= 0.05) return;

    final rayPaint = Paint()
      ..color = const Color(0xFFFFF9C4).withValues(alpha: 0.12 * intensity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24);

    // 5 Shimmering God Rays reaching from surface downwards
    for (int i = 0; i < 5; i++) {
      final sway = sin(_time * 0.8 + i * 1.4) * 45;
      final startX = (i + 1) * (size.x / 6) + sway * 0.5;
      final bottomX = startX + (i - 2) * 80 + sway;

      final path = Path()
        ..moveTo(startX - 25, 0)
        ..lineTo(startX + 25, 0)
        ..lineTo(bottomX + 90, 750)
        ..lineTo(bottomX - 90, 750)
        ..close();
      canvas.drawPath(path, rayPaint);
    }
  }
}
