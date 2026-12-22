import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/bullet.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import 'weapon.dart';

/// Pulse Cannon: the balanced starting weapon.
class PulseCannon extends Weapon {
  PulseCannon()
    : super(
        id: ID,
        name: 'Pulse Cannon',
        description: 'Balanced energy weapon',
      );

  static const String ID = 'pulse_cannon';
  static const double _gap = 0.14;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    for (final aim in Weapon.fan(direction, player.projectileCount, _gap)) {
      player.game.world.add(
        Bullet(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: getDamage(player),
          speed: getProjectileSpeed(player),
          diameter: player.bulletSize + 2,
          pierce: player.bulletPierce,
          homing: player.homingStrength,
          crit: crit,
        ),
      );
    }
  }

  static void init() {
    WeaponFactory.register(ID, PulseCannon.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 1, icon: '🔫');
  }
}
