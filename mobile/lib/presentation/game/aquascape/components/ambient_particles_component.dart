import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class AmbientBubble {
  double x;
  double y;
  double radius;
  double speed;
  double wobbleSpeed;
  double wobblePhase;
  Color color;

  AmbientBubble({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.wobbleSpeed,
    required this.wobblePhase,
    required this.color,
  });
}

class AmbientParticlesComponent extends PositionComponent {
  final List<AmbientBubble> _bubbles = [];
  final Random _rng = Random(42);
  double currentSpeedMultiplier = 1.0; // modulated by financial flow

  AmbientParticlesComponent({required super.size}) : super(priority: -50) {
    _initParticles();
  }

  void _initParticles() {
    _bubbles.clear();
    // 50 ambient particles across the ocean depth
    for (int i = 0; i < 55; i++) {
      final y = _rng.nextDouble() * size.y;
      final isDeep = y > 2000;
      final color = isDeep
          ? const Color(0xFF80DEEA).withValues(alpha: 0.4)
          : Colors.white.withValues(alpha: 0.35);

      _bubbles.add(
        AmbientBubble(
          x: _rng.nextDouble() * size.x,
          y: y,
          radius: _rng.nextDouble() * 3.5 + 1.5,
          speed: (_rng.nextDouble() * 35 + 20) * (isDeep ? 0.5 : 1.0),
          wobbleSpeed: _rng.nextDouble() * 2.0 + 1.0,
          wobblePhase: _rng.nextDouble() * pi * 2,
          color: color,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final effSpeed = dt * currentSpeedMultiplier;

    for (final b in _bubbles) {
      b.y -= b.speed * effSpeed;
      b.wobblePhase += b.wobbleSpeed * dt;
      b.x += sin(b.wobblePhase) * 0.4;

      // Wrap around when rising past surface
      if (b.y < 0) {
        b.y = size.y + _rng.nextDouble() * 50;
        b.x = _rng.nextDouble() * size.x;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    for (final b in _bubbles) {
      final paint = Paint()
        ..color = b.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(b.x, b.y), b.radius, paint);

      // Highlight shimmer on bubble rim
      final rimPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      canvas.drawCircle(Offset(b.x, b.y), b.radius, rimPaint);
    }
  }
}
