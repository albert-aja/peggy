import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';
import 'package:peggy/domain/aquascape/services/aquascape_storage.dart';
import 'package:peggy/presentation/game/aquascape/components/ambient_particles_component.dart';
import 'package:peggy/presentation/game/aquascape/components/continuous_ocean_background.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';
import 'package:peggy/presentation/game/aquascape/components/flora_component.dart';
import 'package:peggy/presentation/game/aquascape/components/sunlight_caustics_component.dart';
import 'package:peggy/presentation/game/aquascape/components/whale_event_component.dart';

class AquascapeGame extends FlameGame {
  final void Function(AquascapeCreatureItem) onCreatureTapped;

  static const double worldWidth = 1200.0;
  static const double worldHeight = 3200.0;

  late ContinuousOceanBackground _background;
  late SunlightCausticsComponent _caustics;
  late AmbientParticlesComponent _particles;
  late WhaleEventComponent _whale;
  final List<Component> _livingInhabitants = [];

  AquascapeGame({required this.onCreatureTapped});

  @override
  Color backgroundColor() => const Color(0xFF0D1B2A);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // 1. Setup Ocean World & Background
    _background = ContinuousOceanBackground(size: Vector2(worldWidth, worldHeight));
    await world.add(_background);

    _caustics = SunlightCausticsComponent(size: Vector2(worldWidth, 800));
    await world.add(_caustics);

    _particles = AmbientParticlesComponent(size: Vector2(worldWidth, worldHeight));
    await world.add(_particles);

    _whale = WhaleEventComponent();
    await world.add(_whale);

    // 2. Setup Central Camera
    camera.viewfinder.anchor = Anchor.center;
    camera.viewfinder.position = Vector2(worldWidth / 2, 1250); // Center on Coral Reef
    camera.viewfinder.zoom = 1.0;

    // 3. Populate Inhabitants
    refreshInhabitants();
  }

  void refreshInhabitants() {
    for (final c in _livingInhabitants) {
      c.removeFromParent();
    }
    _livingInhabitants.clear();

    final storage = AquascapeStorage();
    final owned = storage.ownedCreatures;
    final rng = Random(1234);

    for (final item in owned) {
      final layer = EcoLayerConfig.all.firstWhere(
        (l) => l.type == item.preferredLayer,
        orElse: () => EcoLayerConfig.all[1],
      );

      final count = item.quantity.clamp(1, 4);
      for (int i = 0; i < count; i++) {
        final x = rng.nextDouble() * (worldWidth - 240) + 120;
        final y = rng.nextDouble() * (layer.height * 0.75) + layer.startY + 60;

        if (item.isFlora) {
          final flora = FloraComponent(
            item: item,
            position: Vector2(x, y),
            onTapCallback: onCreatureTapped,
          );
          _livingInhabitants.add(flora);
          world.add(flora);
        } else {
          final creature = CreatureComponent(
            item: item,
            initialPosition: Vector2(x, y),
            onTapCallback: onCreatureTapped,
          );
          _livingInhabitants.add(creature);
          world.add(creature);
        }
      }
    }
  }

  Vector2? _targetCameraPos;

  EcoLayerType get currentZone => EcoLayerConfig.fromY(camera.viewfinder.position.y).type;

  /// Smoothly glide camera to a target ocean depth zone
  void scrollToZone(EcoLayerType layer) {
    double targetY;
    switch (layer) {
      case EcoLayerType.surface:
        targetY = 400.0;
        break;
      case EcoLayerType.coralReef:
        targetY = 1250.0;
        break;
      case EcoLayerType.twilight:
        targetY = 2075.0;
        break;
      case EcoLayerType.deepOcean:
        targetY = 2825.0;
        break;
    }
    _targetCameraPos = Vector2(worldWidth / 2, targetY);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_targetCameraPos != null) {
      final current = camera.viewfinder.position;
      final diff = _targetCameraPos! - current;
      if (diff.length < 2.0) {
        camera.viewfinder.position = _targetCameraPos!;
        _targetCameraPos = null;
      } else {
        camera.viewfinder.position += diff * (dt * 5.0).clamp(0.0, 1.0);
      }
    }
  }

  /// Pan camera smoothly by screen delta
  void panCamera(Vector2 delta) {
    _targetCameraPos = null; // Cancel auto glide if user drags
    final zoom = camera.viewfinder.zoom;
    final scaledDelta = delta / zoom;

    final newPos = camera.viewfinder.position - scaledDelta;
    newPos.x = newPos.x.clamp(200.0, worldWidth - 200.0);
    newPos.y = newPos.y.clamp(250.0, worldHeight - 250.0);
    camera.viewfinder.position = newPos;
  }

  /// Scale zoom smoothly with min/max clamp
  void zoomCamera(double factor) {
    _targetCameraPos = null;
    final newZoom = (camera.viewfinder.zoom * factor).clamp(0.65, 1.85);
    camera.viewfinder.zoom = newZoom;
  }

  /// Center back on the lively central reef
  void resetCameraToCentralReef() {
    camera.viewfinder.position = Vector2(worldWidth / 2, 1250);
    camera.viewfinder.zoom = 1.0;
  }

  /// Change time of day (day/sunset/night)
  void setTimeMode(TimeOfDayMode mode) {
    _background.setTimeMode(mode);
    if (mode == TimeOfDayMode.night) {
      _caustics.intensity = 0.1;
    } else if (mode == TimeOfDayMode.sunset) {
      _caustics.intensity = 0.5;
    } else {
      _caustics.intensity = 1.0;
    }
  }

  /// Update particle current speed tied to financial flow
  void setFinancialFlowMultiplier(double multiplier) {
    _particles.currentSpeedMultiplier = multiplier;
  }

  /// Trigger whale passage
  void triggerWhale() {
    _whale.triggerWhalePassage();
  }
}
