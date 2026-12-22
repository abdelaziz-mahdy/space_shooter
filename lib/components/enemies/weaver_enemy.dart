import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'base_enemy.dart';

/// Swings from side to side on its way in, so straight shots miss.
class WeaverEnemy extends BaseEnemy {
  WeaverEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 24 + wave * 2.0,
         speed: 95 + wave * 2.2,
         lootValue: 2,
         color: Holo.blue,
         size: Vector2.all(24) * scale,
         contactDamage: 12,
       );

  static const String ID = 'weaver';

  /// Sideways speed compared to its forward speed.
  static const double weaveWidth = 1.3;
  static const double weaveRate = 7;

  // A random start keeps a group from swinging in lockstep.
  double _phase = Random().nextDouble() * 2 * pi;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(3);

  @override
  void updateMovement(double dt) {
    _phase += weaveRate * dt;
    final direction = toPlayer;
    moveAlong(direction, dt);
    moveAlong(
      Vector2(-direction.y, direction.x),
      dt,
      pace: sin(_phase) * weaveWidth,
    );
    faceToward(direction);
  }

  @override
  void renderShape(Canvas canvas) {
    final w = size.x, h = size.y;
    drawBody(
      canvas,
      'weaver',
      () => Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w, h * 0.9)
        ..lineTo(w / 2, h * 0.6)
        ..lineTo(0, h * 0.9)
        ..close(),
    );
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Weaver',
      description: 'Swings from side to side, so straight shots miss.',
      tip: 'Spread shots and beams make short work of it.',
      color: Holo.blue,
      spawnWeight: (wave) => wave < 6 ? 0 : 1.2 + wave * 0.08,
    ),
    (player, wave, position, scale) => WeaverEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
