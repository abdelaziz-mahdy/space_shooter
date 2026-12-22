import 'dart:math';

import 'package:flame/components.dart';

import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';

/// Base class for all weapons. A weapon owns its cooldown, so each one fires
/// at its own real rate.
abstract class Weapon {
  Weapon({
    required this.id,
    required this.name,
    required this.description,
    this.damageMultiplier = 1.0,
    this.fireRateMultiplier = 1.0,
    this.projectileSpeedMultiplier = 1.0,
  });

  final String id;
  final String name;
  final String description;

  /// Share of the player's damage each hit deals.
  final double damageMultiplier;

  /// Multiplies the time between shots; above 1 is slower.
  final double fireRateMultiplier;
  final double projectileSpeedMultiplier;

  double _cooldown = 0;

  /// Fire once along [direction] (normalized) at [target].
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target);

  /// False when it fires nothing that can bounce off an enemy.
  bool get canRicochet => true;

  void update(double dt) => _cooldown = max(-dt, _cooldown - dt);

  bool get isReady => _cooldown <= 0;

  /// Carries over the leftover time, so fast weapons keep their exact rate.
  void startCooldown(PlayerShip player) => _cooldown += getInterval(player);

  double getInterval(PlayerShip player) =>
      player.shootInterval * fireRateMultiplier;

  double getDamage(PlayerShip player) =>
      player.attackDamage * damageMultiplier * player.game.buffs.damage;

  double getProjectileSpeed(PlayerShip player) =>
      player.bulletSpeed * projectileSpeedMultiplier;

  /// World position of the ship's nose.
  static Vector2 muzzle(PlayerShip player) =>
      player.position +
      Vector2(sin(player.angle), -cos(player.angle)) * (player.size.y / 2);

  /// [count] directions fanned around [direction], [gap] radians apart.
  /// An odd count has one shot dead centre; an even count straddles it.
  static List<Vector2> fan(Vector2 direction, int count, double gap) {
    final base = atan2(direction.y, direction.x);
    return List.generate(count, (i) {
      final angle = base + (i - (count - 1) / 2) * gap;
      return Vector2(cos(angle), sin(angle));
    });
  }

  /// Description plus the numbers that differ from the basic cannon.
  String getDetailedDescription() => [
    description,
    if (damageMultiplier != 1.0) '${_trim(damageMultiplier)}x damage',
    if (fireRateMultiplier != 1.0)
      '${_trim(1 / fireRateMultiplier)}x fire rate',
  ].join('\n');

  static String _trim(double value) =>
      value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
}
