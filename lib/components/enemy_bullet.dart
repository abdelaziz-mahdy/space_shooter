import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../collision/layered_broadphase.dart';
import '../rendering/holographic.dart';
import 'base_rendered_component.dart';
import 'player_ship.dart';

/// Shot fired by an enemy.
class EnemyBullet extends BaseRenderedComponent
    with CollisionCallbacks
    implements HasCollisionLayer {
  EnemyBullet({
    required super.position,
    required Vector2 direction,
    required this.damage,
    required this.speed,
    required this.source,
    this.color = Holo.danger,
    this.homing = 0,
    this.maxLifetime = 3.0,
    double diameter = 9,
    Vector2? size,
  }) : direction = direction.normalized(),
       super(size: size ?? Vector2.all(diameter)) {
    anchor = Anchor.center;
  }

  final Vector2 direction;
  final double damage;
  double speed;

  /// Name of the ship that fired this, for the death recap.
  final String source;
  final Color color;

  /// How hard this turns toward the player; 0 flies straight.
  final double homing;
  final double maxLifetime;
  double lifetime = 0;

  @override
  int get collisionLayer => CollisionLayer.enemyShot;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await addHitbox();
  }

  Future<void> addHitbox() async => add(CircleHitbox());

  /// Power-ups that slow or stop enemies affect their shots too.
  @override
  void updateTree(double dt) => super.updateTree(dt * game.buffs.enemyTime);

  @override
  void update(double dt) {
    super.update(dt);
    if (homing > 0) {
      final toPlayer = (game.player.position - position)..normalize();
      direction
        ..addScaled(toPlayer, homing * dt)
        ..normalize();
    }
    position.addScaled(direction, speed * dt);
    lifetime += dt;
    if (lifetime >= maxLifetime) removeFromParent();
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is! PlayerShip || isRemoving) return;
    other.takeDamage(damage, source: source);
    removeFromParent();
  }

  @override
  void renderShape(Canvas canvas) =>
      Holo.drawOrb(canvas, Offset(size.x / 2, size.y / 2), size.x / 2, color);
}
