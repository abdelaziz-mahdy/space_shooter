import 'dart:math';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'chaser_enemy.dart';

/// Slow and sturdy.
class PentagonEnemy extends ChaserEnemy {
  PentagonEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 60 + wave * 4.0,
         speed: 37.5 + wave * 1.25,
         lootValue: 3,
         color: Holo.purple,
         size: Vector2.all(27) * scale,
         sides: 5,
       );

  static const String ID = 'pentagon';

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Hulk',
      description: 'Slow and sturdy, and worth the most XP early on.',
      tip: 'Circle around it. It will not catch you.',
      color: Holo.purple,
      spawnWeight: (wave) => max(1.0, 3.0 - wave * 0.1),
    ),
    (player, wave, position, scale) => PentagonEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
