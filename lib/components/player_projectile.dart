import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../collision/layered_broadphase.dart';
import '../combat/combat.dart';
import '../utils/targeting_system.dart';
import '../utils/visual_center_mixin.dart';
import 'base_rendered_component.dart';
import 'enemies/base_enemy.dart';

/// Anything the player launches that flies and hits enemies.
///
/// Handles flight, homing, lifetime, pierce and "never hit the same enemy
/// twice". Subclasses add the hitbox and drawing, and may change [onHit].
abstract class PlayerProjectile extends BaseRenderedComponent
    with CollisionCallbacks, HasVisualCenter
    implements HasCollisionLayer {
  PlayerProjectile({
    required super.position,
    required Vector2 direction,
    required this.damage,
    required this.speed,
    required super.size,
    this.pierce = 0,
    this.homing = 0,
    this.crit,
    this.maxLifetime = 3.0,
  }) : direction = direction.normalized();

  static const double homingRange = 400;

  final Vector2 direction;
  final double damage;
  double speed;
  int pierce;

  /// How hard this turns toward the nearest enemy; 0 flies straight.
  final double homing;

  /// Fixed crit result for this projectile, or null to roll on each hit.
  final bool? crit;
  final double maxLifetime;

  double lifetime = 0;
  final Set<BaseEnemy> hitEnemies = {};

  @override
  int get collisionLayer => CollisionLayer.playerShot;

  @override
  Vector2 getVisualCenter() => position.clone();

  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    anchor = Anchor.center;
    await addHitbox();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (homing > 0) _steer(dt);
    position.addScaled(direction, speed * dt);
    lifetime += dt;
    if (lifetime >= maxLifetime) onExpire();
  }

  void _steer(double dt) {
    final target = TargetingSystem.findNearestEnemy(
      game: game,
      fromPosition: position,
      maxRange: homingRange,
      exclude: hitEnemies,
    );
    if (target == null) return;
    final toTarget = target.position - position;
    // Fly straight once inside the body; steering at its centre would make the
    // shot circle or jitter there.
    if (toTarget.length <= max(target.size.x * 0.5, 20.0)) return;
    toTarget.normalize();
    direction
      ..addScaled(toTarget - direction, (homing * dt * 0.05).clamp(0.0, 1.0))
      ..normalize();
  }

  /// Called when the projectile runs out of time.
  void onExpire() => removeFromParent();

  /// Called once for each enemy this touches.
  void onHit(BaseEnemy enemy) => Combat.strike(game, enemy, damage, crit: crit);

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is! BaseEnemy || other.isDying || isRemoving) return;
    if (!hitEnemies.add(other)) return;
    game.audioManager.playHit();
    onHit(other);
    if (pierce-- <= 0) removeFromParent();
  }
}
