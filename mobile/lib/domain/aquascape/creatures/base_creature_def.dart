import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

abstract class BaseCreatureDef {
  AquascapeCreatureItem get item;

  /// Custom speed / thrust calculation based on the creature's swimming animation phase
  double computeSpeed(double baseSpeed, double animTime) => baseSpeed;

  /// Custom movement hook for creature-specific physics (e.g. kicking, hovering, drifting)
  void updateMovement(CreatureComponent component, double dt, double animTime) {}

  /// Custom canvas painting for this creature's unique artwork and animated morphology
  void paint(
    Canvas canvas,
    Size size,
    double animTime, {
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  });
}
