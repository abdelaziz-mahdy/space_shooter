import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../components/prism_shot.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import 'weapon.dart';

/// Prism Bouncer: a crystal that jumps from enemy to enemy.
class PrismBouncer extends Weapon {
  PrismBouncer()
    : super(
        id: ID,
        name: 'Prism Bouncer',
        description: 'Bounces to $baseBounces more enemies',
        damageMultiplier: 0.5,
        fireRateMultiplier: 1.5,
        projectileSpeedMultiplier: 1.3,
      );

  static const String ID = 'prism_bouncer';
  static const int baseBounces = 4;

  /// Enough steering to still catch an enemy that moved after a bounce.
  static const double baseHoming = 60;
  static const double _gap = 0.3;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    for (final aim in Weapon.fan(direction, player.projectileCount, _gap)) {
      player.game.world.add(
        PrismShot(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: getDamage(player),
          speed: getProjectileSpeed(player),
          diameter: player.bulletSize + 12,
          // A crystal can't fly through anything, so piercing adds bounces.
          bounces: baseBounces + player.prismBounces + player.bulletPierce,
          charge: player.prismCharge,
          homing: baseHoming + player.homingStrength,
          crit: crit,
        ),
      );
    }
  }

  static void init() {
    WeaponFactory.register(ID, PrismBouncer.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 12, icon: '🔺');
  }
}
