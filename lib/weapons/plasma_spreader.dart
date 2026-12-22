import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/bullet.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import '../rendering/holographic.dart';
import 'weapon.dart';

/// Plasma Spreader: a wide fan of weaker shots for crowds.
class PlasmaSpreader extends Weapon {
  PlasmaSpreader()
    : super(
        id: ID,
        name: 'Plasma Spreader',
        description: 'Wide spread for crowd control',
        damageMultiplier: 0.6,
      );

  static const String ID = 'plasma_spreader';
  static const int extraShots = 2;
  static const double _gap = 0.2;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    final shots = player.projectileCount + extraShots;
    for (final aim in Weapon.fan(direction, shots, _gap)) {
      player.game.world.add(
        Bullet(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: getDamage(player),
          speed: getProjectileSpeed(player),
          color: Holo.teal,
          diameter: player.bulletSize + 1,
          pierce: player.bulletPierce,
          homing: player.homingStrength,
          crit: crit,
        ),
      );
    }
  }

  static void init() {
    WeaponFactory.register(ID, PlasmaSpreader.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 5, icon: '💠');
  }
}
