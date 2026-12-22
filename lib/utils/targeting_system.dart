import 'package:flame/components.dart';

import '../components/enemies/base_enemy.dart';
import '../game/space_shooter_game.dart';

/// Finds enemies for weapons, homing shots and area effects.
/// Dying and untargetable enemies are always skipped.
class TargetingSystem {
  TargetingSystem._();

  static bool _isValid(BaseEnemy enemy) => !enemy.isDying && enemy.isTargetable;

  /// The nearest enemy whose centre is within [maxRange], or null.
  static BaseEnemy? findNearestEnemy({
    required SpaceShooterGame game,
    required Vector2 fromPosition,
    double maxRange = double.infinity,
    Set<BaseEnemy> exclude = const {},
  }) {
    BaseEnemy? nearest;
    double best = maxRange * maxRange;
    for (final enemy in game.activeEnemies) {
      final distance = fromPosition.distanceToSquared(enemy.position);
      if (distance >= best || !_isValid(enemy) || exclude.contains(enemy)) {
        continue;
      }
      best = distance;
      nearest = enemy;
    }
    return nearest;
  }

  /// Every enemy whose body reaches into the circle.
  static List<BaseEnemy> findEnemiesInRadius({
    required SpaceShooterGame game,
    required Vector2 center,
    required double radius,
  }) {
    final found = <BaseEnemy>[];
    for (final enemy in game.activeEnemies) {
      final reach = radius + enemy.size.x / 2;
      if (center.distanceToSquared(enemy.position) <= reach * reach &&
          _isValid(enemy)) {
        found.add(enemy);
      }
    }
    return found;
  }

  /// Every enemy whose body touches a beam [beamRadius] wide on each side.
  /// [beamDirection] must be normalized.
  static List<BaseEnemy> findEnemiesInBeam({
    required SpaceShooterGame game,
    required Vector2 beamStart,
    required Vector2 beamDirection,
    required double beamMaxRange,
    required double beamRadius,
  }) {
    final found = <BaseEnemy>[];
    for (final enemy in game.activeEnemies) {
      final dx = enemy.position.x - beamStart.x;
      final dy = enemy.position.y - beamStart.y;
      final body = enemy.size.x / 2;
      final along = dx * beamDirection.x + dy * beamDirection.y;
      if (along < -body || along > beamMaxRange + body) continue;
      final aside = (dx * beamDirection.y - dy * beamDirection.x).abs();
      if (aside <= beamRadius + body && _isValid(enemy)) found.add(enemy);
    }
    return found;
  }
}
