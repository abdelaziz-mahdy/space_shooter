import 'dart:math';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'chaser_enemy.dart';

/// The all-rounder: medium speed, medium health.
class SquareEnemy extends ChaserEnemy {
  SquareEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 40 + wave * 3.0,
         speed: 50 + wave * 1.875,
         lootValue: 2,
         color: Holo.blue,
         size: Vector2.all(35) * scale,
         sides: 4,
         hullRotation: -pi / 4,
       );

  static const String ID = 'square';

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Drifter',
      description: 'Slower than a Dart, but takes twice the hits.',
      tip: 'Thin out the Darts first, then turn on these.',
      color: Holo.blue,
      spawnWeight: (wave) => max(1.0, 3.0 - wave * 0.1),
    ),
    (player, wave, position, scale) => SquareEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
