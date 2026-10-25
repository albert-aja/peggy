import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:peggy/presentation/game/aquascape/aquascape_game.dart';

/// Dedicated GPU-isolated canvas wrapper for Aquascape game / interactive aquarium.
///
/// Wrapped in [RepaintBoundary] to isolate continuous 60fps canvas animations,
/// preventing GPU canvas invalidation from bubbling up to parent widgets and
/// scrollable feeds (e.g. home feed scrolling).
class AquascapeCanvas extends StatelessWidget {
  final AquascapeGame? game;
  final Widget? child;

  const AquascapeCanvas({
    super.key,
    this.game,
    this.child,
  }) : assert(game != null || child != null, 'Either game or child must be provided to AquascapeCanvas');

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: child ?? GameWidget(game: game!),
    );
  }
}
