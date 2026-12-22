import 'dart:math';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'chaser_enemy.dart';

/// Fast and weak: the first enemy the player meets.
class TriangleEnemy extends ChaserEnemy {
  TriangleEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 20 + wave * 2.0,
         speed: 75 + wave * 2.5,
         lootValue: 1,
         color: Holo.teal,
         size: Vector2.all(25) * scale,
         sides: 3,
       );

  static const String ID = 'triangle';

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Dart',
      description: 'Quick and fragile. Flies straight at you.',
      tip: 'Keep moving and let your guns do the work.',
      color: Holo.teal,
      spawnWeight: (wave) => max(1.0, 3.0 - wave * 0.1),
    ),
    (player, wave, position, scale) => TriangleEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
