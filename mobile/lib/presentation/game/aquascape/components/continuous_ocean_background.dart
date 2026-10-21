import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

enum TimeOfDayMode {
  autoRealTime,
  day,
  sunset,
  night,
}

class ContinuousOceanBackground extends PositionComponent {
  TimeOfDayMode timeMode = TimeOfDayMode.autoRealTime;
  double _timeOfDayRatio = 0.0; // 0 = day, 0.5 = sunset, 1.0 = night

  ContinuousOceanBackground({required super.size}) : super(priority: -100);

  void setTimeMode(TimeOfDayMode mode) {
    timeMode = mode;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (timeMode == TimeOfDayMode.autoRealTime) {
      final hour = DateTime.now().hour + DateTime.now().minute / 60.0;
      if (hour >= 6 && hour < 17) {
        _timeOfDayRatio = 0.0; // Day
      } else if (hour >= 17 && hour < 19.5) {
        _timeOfDayRatio = (hour - 17.0) / 2.5; // Sunset transition
      } else {
        _timeOfDayRatio = 1.0; // Night
      }
    } else if (timeMode == TimeOfDayMode.day) {
      _timeOfDayRatio = 0.0;
    } else if (timeMode == TimeOfDayMode.sunset) {
      _timeOfDayRatio = 0.5;
    } else {
      _timeOfDayRatio = 1.0;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Continuous 4-layer gradient from y=0 to y=3200
    final stops = [0.0, 0.25, 0.53, 0.76, 1.0];
    final colors = [
      _blendLayerColor(EcoLayerConfig.all[0], isTop: true),
      _blendLayerColor(EcoLayerConfig.all[0], isTop: false),
      _blendLayerColor(EcoLayerConfig.all[1], isTop: false),
      _blendLayerColor(EcoLayerConfig.all[2], isTop: false),
      _blendLayerColor(EcoLayerConfig.all[3], isTop: false),
    ];

    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: stops,
      colors: colors,
    );

    final paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);

    // Draw Organic Marine Features along the ocean depths
    _drawSurfaceWaterLine(canvas);
    _drawCentralReefFormations(canvas);
    _drawDeepSeaTrenches(canvas);
  }

  Color _blendLayerColor(EcoLayerConfig cfg, {required bool isTop}) {
    Color day = isTop ? cfg.dayTopColor : cfg.dayBottomColor;
    Color sunset = isTop ? cfg.sunsetTopColor : cfg.sunsetBottomColor;
    Color night = isTop ? cfg.nightTopColor : cfg.nightBottomColor;

    if (_timeOfDayRatio <= 0.5) {
      return Color.lerp(day, sunset, _timeOfDayRatio * 2)!;
    } else {
      return Color.lerp(sunset, night, (_timeOfDayRatio - 0.5) * 2)!;
    }
  }

  void _drawSurfaceWaterLine(Canvas canvas) {
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(0, 15);
    for (double x = 0; x <= size.x; x += 40) {
      path.quadraticBezierTo(x + 20, 24, x + 40, 15);
    }
    canvas.drawPath(path, wavePaint);
  }

  void _drawCentralReefFormations(Canvas canvas) {
    // Coral Reef backdrop ridges (y: 1100 to 1650)
    final ridgePaint = Paint()
      ..color = const Color(0xFF003056).withValues(alpha: 0.25);

    final path = Path()
      ..moveTo(0, 1650)
      ..lineTo(0, 1400)
      ..quadraticBezierTo(250, 1280, 500, 1380)
      ..quadraticBezierTo(800, 1220, 1050, 1350)
      ..lineTo(size.x, 1420)
      ..lineTo(size.x, 1650)
      ..close();
    canvas.drawPath(path, ridgePaint);
  }

  void _drawDeepSeaTrenches(Canvas canvas) {
    // Deep Ocean Abyssal Rocks & Caves (y: 2800 to 3200)
    final abyssPaint = Paint()
      ..color = const Color(0xFF010408).withValues(alpha: 0.7);

    final path = Path()
      ..moveTo(0, size.y)
      ..lineTo(0, 2900)
      ..quadraticBezierTo(300, 2950, 550, 2820)
      ..quadraticBezierTo(850, 2920, size.x, 2850)
      ..lineTo(size.x, size.y)
      ..close();
    canvas.drawPath(path, abyssPaint);
  }
}
