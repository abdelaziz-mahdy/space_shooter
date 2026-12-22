import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../components/enemies/base_enemy.dart';
import '../components/enemies/enemy_part.dart';
import '../components/lightning_effect.dart';
import '../config/balance_config.dart';
import '../game/space_shooter_game.dart';
import '../rendering/holographic.dart';
import '../utils/targeting_system.dart';

/// The one path from "a player attack touched an enemy" to damage.
///
/// Every weapon, drone and blast goes through here, so crits, lifesteal,
/// freezing, chaining and explosions behave the same for all of them.
class Combat {
  Combat._();

  static final Random _random = Random();

  static bool rollCrit(SpaceShooterGame game) =>
      _random.nextDouble() < game.player.critChance;

  /// Hit [enemy] for [damage] before crits.
  ///
  /// [crit] fixes the crit result, so pellets of one shot agree. Splash and
  /// arcs pass [spread] false: they never set off more splash or arcs.
  static void strike(
    SpaceShooterGame game,
    BaseEnemy enemy,
    double damage, {
    bool? crit,
    bool spread = true,
  }) {
    if (enemy.isDying) return;
    final player = game.player;
    final isCrit = crit ?? rollCrit(game);
    var dealt = isCrit ? damage * player.critDamage : damage;
    if (enemy.health < enemy.maxHealth * BalanceConfig.executeThreshold) {
      dealt *= 1 + player.executeBonus;
    }
    final at = enemy.position.clone();

    enemy.takeDamage(dealt, isCrit: isCrit);

    if (player.lifesteal > 0) {
      player.heal(dealt * player.lifesteal, showNumber: false);
    }
    if (player.freezeChance > 0 && _random.nextDouble() < player.freezeChance) {
      enemy.applyFreeze(BalanceConfig.freezeDuration);
    }
    if (!spread) return;

    if (player.chainCount > 0) {
      chain(game, enemy, dealt * BalanceConfig.chainDamage, player.chainCount);
    }
    if (isCrit && player.critChainCount > 0) {
      chain(
        game,
        enemy,
        dealt * BalanceConfig.critChainDamage,
        player.critChainCount,
      );
    }
    if (player.explosionRadius > 0) {
      explode(
        game,
        at,
        player.explosionRadius,
        dealt * BalanceConfig.explosionDamage,
        except: enemy,
      );
    }
  }

  /// Lightning that jumps from [from] to up to [jumps] different enemies.
  static void chain(
    SpaceShooterGame game,
    BaseEnemy from,
    double damage,
    int jumps, {
    double falloff = 1.0,
    double range = BalanceConfig.chainRange,
  }) {
    final hit = <BaseEnemy>{from};
    final path = <Vector2>[from.position.clone()];
    var current = from;
    var amount = damage;
    for (int i = 0; i < jumps; i++) {
      final next = TargetingSystem.findNearestEnemy(
        game: game,
        fromPosition: current.position,
        maxRange: range,
        exclude: hit,
      );
      if (next == null) break;
      amount *= falloff;
      hit.add(next);
      path.add(next.position.clone());
      strike(game, next, amount, crit: false, spread: false);
      current = next;
    }
    if (path.length > 1) game.world.add(LightningEffect(path));
  }

  /// Whether pulls and shockwaves move [enemy]. Bosses and their parts stay.
  static bool canMove(BaseEnemy enemy) =>
      !enemy.isBoss && enemy is! EnemyPart && !enemy.isDying;

  /// Damage every enemy within [radius] of [at].
  static void explode(
    SpaceShooterGame game,
    Vector2 at,
    double radius,
    double damage, {
    BaseEnemy? except,
    bool crit = false,
    Color color = Holo.orange,
  }) {
    game.effects.ring(at, radius, color, life: 0.3);
    for (final enemy in TargetingSystem.findEnemiesInRadius(
      game: game,
      center: at,
      radius: radius,
    )) {
      if (enemy == except) continue;
      strike(game, enemy, damage, crit: crit, spread: false);
    }
  }
}
