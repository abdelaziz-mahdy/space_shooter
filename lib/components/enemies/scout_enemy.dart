import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'base_enemy.dart';

/// Tiny and very fast. Zigzags in, runs when hurt, and once it has run far
/// enough turns around for one last charge.
class ScoutEnemy extends BaseEnemy {
  ScoutEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 10 + wave * 1.0,
         speed: 150 + wave * 3.75,
         lootValue: 1,
         color: Holo.teal,
         size: Vector2.all(15) * scale,
         contactDamage: 8,
       );

  static const String ID = 'scout';
  static const double maxFleeDistance = 600;
  static const double fleeHealth = 0.3;

  double _clock = 0;
  bool _isCharging = false;

  bool get isFleeing => !_isCharging && health < maxHealth * fleeHealth;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(4);

  @override
  void updateMovement(double dt) {
    _clock += dt;
    var direction = toPlayer;
    if (isFleeing) {
      if (distanceToPlayer > maxFleeDistance) _isCharging = true;
      direction = -direction;
      moveAlong(direction, dt);
    } else if (_isCharging) {
      moveAlong(direction, dt, pace: 1.3);
    } else {
      final sideways = Vector2(-direction.y, direction.x);
      moveAlong(
        (direction + sideways * (sin(_clock * 5) * 0.5)).normalized(),
        dt,
      );
    }
    faceToward(direction);
  }

  @override
  void renderShape(Canvas canvas) {
    final tint = _isCharging ? Holo.danger : (isFleeing ? Holo.gold : color);
    drawBody(
      canvas,
      'scout_${tint.toARGB32()}',
      () => Holo.polygonPath(size, 4),
      tint: tint,
      strokeWidth: 1.4,
    );
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Scout',
      description:
          'Zigzags in fast. Turns yellow and runs when hurt, then comes back red for a last charge.',
      tip: 'Finish it off before it gets away.',
      color: Holo.teal,
      spawnWeight: (wave) => wave < 2 ? 0 : 2.0 + wave * 0.1,
    ),
    (player, wave, position, scale) => ScoutEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
