import 'dart:math';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/bullet.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import '../rendering/holographic.dart';
import 'weapon.dart';

/// Shotgun Blaster: a tight cone of pellets that shreds anything close.
class ShotgunBlaster extends Weapon {
  ShotgunBlaster()
    : super(
        id: ID,
        name: 'Shotgun Blaster',
        description: '$pellets pellets in a tight cone, deadly up close',
        damageMultiplier: 1.5,
        fireRateMultiplier: 1.8,
        projectileSpeedMultiplier: 1.2,
      );

  static const String ID = 'shotgun_blaster';
  static const int pellets = 8;
  static const double _gap = 0.05;

  /// Point Blank counts for targets closer than this.
  static const double closeRange = 130;
  static final Random _random = Random();

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    final count = pellets + player.shotgunPellets + player.projectileCount - 1;
    final isClose =
        player.pointBlankBonus > 0 &&
        target.position.distanceTo(player.position) <
            closeRange + target.size.x / 2;
    final damage =
        getDamage(player) * (isClose ? 1 + player.pointBlankBonus : 1);
    for (final aim in Weapon.fan(direction, count, _gap)) {
      player.game.world.add(
        Bullet(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: damage,
          speed:
              getProjectileSpeed(player) * (0.9 + _random.nextDouble() * 0.2),
          color: isClose ? Holo.danger : Holo.orange,
          diameter: player.bulletSize + (isClose ? 3 : 0),
          pierce: player.bulletPierce,
          homing: player.homingStrength,
          crit: crit,
        ),
      );
    }
  }

  static void init() {
    WeaponFactory.register(ID, ShotgunBlaster.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 25, icon: '💥');
  }
}
