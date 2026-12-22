import 'dart:math';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'chaser_enemy.dart';

/// Breaks into two smaller copies when destroyed, twice over.
class SplinterEnemy extends ChaserEnemy {
  SplinterEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
    this.splitsLeft = 2,
  }) : _scale = scale,
       super(
         health: (16 + wave * 1.4) * (0.6 + 0.25 * splitsLeft),
         speed: 60 + wave * 1.6,
         lootValue: splitsLeft > 0 ? 1 : 2,
         color: Holo.green,
         size: Vector2.all(14.0 + 7.0 * splitsLeft) * scale,
         sides: 6,
       );

  static const String ID = 'splinter';

  final int splitsLeft;
  final double _scale;

  @override
  void onDeath() {
    if (splitsLeft == 0) return;
    final angle = Random().nextDouble() * 2 * pi;
    final offset = Vector2(cos(angle), sin(angle)) * (size.x * 0.6);
    for (final side in [offset, -offset]) {
      game.world.add(
        SplinterEnemy(
          position: position + side,
          player: player,
          wave: wave,
          scale: _scale,
          splitsLeft: splitsLeft - 1,
        )..typeId = typeId,
      );
    }
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Splinter',
      description: 'Breaks into two smaller ships, and those break again.',
      tip: 'Blasts and lightning clear the pieces in one go.',
      color: Holo.green,
      spawnWeight: (wave) => wave < 8 ? 0 : 0.9 + wave * 0.06,
    ),
    (player, wave, position, scale) => SplinterEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
