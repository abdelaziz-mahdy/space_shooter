import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/missile.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import 'weapon.dart';

/// Missile Launcher: homing rockets with splash damage.
class MissileLauncher extends Weapon {
  MissileLauncher()
    : super(
        id: ID,
        name: 'Missile Launcher',
        description: 'Homing missiles with area damage',
        damageMultiplier: 1.5,
        fireRateMultiplier: 1.4,
        projectileSpeedMultiplier: 0.7,
      );

  static const String ID = 'missile_launcher';
  static const double baseHoming = 150;
  static const double baseBlast = 45;
  static const double _gap = 0.25;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    for (final aim in Weapon.fan(direction, player.projectileCount, _gap)) {
      player.game.world.add(
        Missile(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: getDamage(player),
          speed: getProjectileSpeed(player),
          blastRadius: baseBlast + player.explosionRadius,
          homing: baseHoming + player.homingStrength,
          crit: crit,
        ),
      );
    }
  }

  static void init() {
    WeaponFactory.register(ID, MissileLauncher.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 15, icon: '🚀');
  }
}
