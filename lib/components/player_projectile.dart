import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../collision/layered_broadphase.dart';
import '../combat/combat.dart';
import '../config/balance_config.dart';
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
    this.bounces = 0,
    this.homing = 0,
    this.crit,
    this.maxLifetime = 3.0,
  }) : direction = direction.normalized();

  static const double homingRange = 400;

  /// [pierce] of a projectile that no enemy can stop.
  static const int endlessPierce = 1 << 30;

  final Vector2 direction;
  final double damage;
  double speed;
  int pierce;

  /// How often this flies on to another enemy after its last hit.
  int bounces;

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
    bounces += game.player.ricochets;
    await addHitbox();
  }

  @override
  void update(double dt) {
    super.update(dt);
    steer(dt);
    _fly(speed * dt);
    if (isRemoving) return;
    lifetime += dt;
    if (lifetime >= maxLifetime) onExpire();
  }

  /// Move [distance] ahead. A step longer than this shot could jump over a
  /// small enemy, so everything on the way is hit first, nearest first.
  void _fly(double distance) {
    if (distance > size.x) {
      final start = position.clone();
      for (final (enemy, at) in _enemiesOnPath(distance)) {
        position
          ..setFrom(start)
          ..addScaled(direction, at);
        final bouncesLeft = bounces;
        _touch(enemy);
        // Gone, or on its way to another enemy.
        if (isRemoving || bounces != bouncesLeft) return;
      }
      position.setFrom(start);
    }
    position.addScaled(direction, distance);
  }

  /// Enemies within the next [distance], with how far away each one is.
  List<(BaseEnemy, double)> _enemiesOnPath(double distance) {
    final found = <(BaseEnemy, double)>[];
    for (final enemy in game.activeEnemies) {
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final along = dx * direction.x + dy * direction.y;
      final body = max(enemy.size.x, enemy.size.y) / 2;
      if (along < -body || along > distance + body) continue;
      final aside = (dx * direction.y - dy * direction.x).abs();
      if (aside > body || enemy.isDying || hitEnemies.contains(enemy)) continue;
      final nearest = along.clamp(0.0, distance);
      final point = position + direction * nearest;
      if (enemy.children.any(
        (hitbox) => hitbox is ShapeHitbox && hitbox.containsPoint(point),
      )) {
        found.add((enemy, nearest));
      }
    }
    return found..sort((a, b) => a.$2.compareTo(b.$2));
  }

  /// Turn toward the nearest enemy that was not hit yet.
  void steer(double dt) {
    if (homing <= 0) return;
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

  /// Called after turning from [from] toward the next enemy.
  void onBounce(BaseEnemy from) {}

  BaseEnemy? _nextBounce(Set<BaseEnemy> exclude) =>
      TargetingSystem.findNearestEnemy(
        game: game,
        fromPosition: position,
        maxRange: BalanceConfig.ricochetRange,
        exclude: exclude,
      );

  /// Fly on to a fresh enemy, or back to an earlier one when there is none.
  bool _bounceOff(BaseEnemy enemy) {
    if (bounces <= 0) return false;
    var next = _nextBounce(hitEnemies);
    if (next == null) {
      hitEnemies
        ..clear()
        ..add(enemy);
      next = _nextBounce(hitEnemies);
    }
    if (next == null) return false;
    bounces--;
    lifetime = 0;
    direction
      ..setFrom(next.position - position)
      ..normalize();
    onBounce(enemy);
    return true;
  }

  // Not onCollisionStart: after a bounce or a turn, an enemy this already
  // overlaps has to count again.
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is BaseEnemy) _touch(other);
  }

  void _touch(BaseEnemy enemy) {
    if (enemy.isDying || isRemoving) return;
    if (!hitEnemies.add(enemy)) return;
    game.audioManager.playHit();
    onHit(enemy);
    if (pierce-- <= 0 && !_bounceOff(enemy)) removeFromParent();
  }
}
