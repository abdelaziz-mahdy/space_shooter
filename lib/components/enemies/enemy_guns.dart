import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../rendering/holographic.dart';
import '../enemy_bullet.dart';
import '../enemy_homing_missile.dart';
import 'base_enemy.dart';

/// One kind of enemy shot. Declare it once per attack and fire it in any
/// pattern [EnemyGuns] offers.
class Shot {
  const Shot({
    required this.damage,
    required this.speed,
    this.color = Holo.danger,
    this.diameter = 9,
    this.homing = 0,
    this.life = 3,
  });

  final double damage;
  final double speed;
  final Color color;
  final double diameter;

  /// How hard it turns toward the player; 0 flies straight.
  final double homing;
  final double life;
}

/// Firing patterns shared by shooting enemies, bosses and their parts.
mixin EnemyGuns on BaseEnemy {
  void shoot(Shot shot, Vector2 direction, {Vector2? from, double pace = 1}) {
    game.world.add(
      EnemyBullet(
        position: (from ?? position).clone(),
        direction: direction,
        damage: shot.damage,
        speed: shot.speed * pace,
        source: displayName,
        color: shot.color,
        diameter: shot.diameter,
        homing: shot.homing,
        maxLifetime: shot.life,
      ),
    );
  }

  /// [count] shots fanned around [direction], [gap] radians apart.
  void shootSpread(
    Shot shot,
    Vector2 direction,
    int count,
    double gap, {
    double pace = 1,
  }) {
    final base = atan2(direction.y, direction.x);
    for (int i = 0; i < count; i++) {
      final angle = base + (i - (count - 1) / 2) * gap;
      shoot(shot, Vector2(cos(angle), sin(angle)), pace: pace);
    }
  }

  /// [count] shots in a full circle, the first one at [offset] radians.
  void shootRing(Shot shot, int count, {double offset = 0, double pace = 1}) {
    for (int i = 0; i < count; i++) {
      final angle = offset + i * 2 * pi / count;
      shoot(shot, Vector2(cos(angle), sin(angle)), pace: pace);
    }
  }

  /// A rocket that chases the player.
  void shootMissile(
    Vector2 direction, {
    required double damage,
    required double speed,
  }) {
    game.world.add(
      EnemyHomingMissile(
        position: position.clone(),
        direction: direction,
        damage: damage,
        speed: speed,
        source: displayName,
      ),
    );
  }
}
