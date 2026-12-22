import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../components/spinning_blade.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import 'weapon.dart';

/// Arc Blade: a boomerang that cuts on the way out and again on the way back.
class ArcBlade extends Weapon {
  ArcBlade()
    : super(
        id: ID,
        name: 'Arc Blade',
        description: 'Flies out and back, cutting enemies both ways',
        damageMultiplier: 1.1,
        fireRateMultiplier: 1.7,
        projectileSpeedMultiplier: 1.2,
      );

  static const String ID = 'arc_blade';
  static const double baseReach = 270;
  static const double baseDiameter = 24;

  /// Enemies cut at full strength on each way; piercing adds more.
  static const int sharpHits = 3;
  static const double _gap = 0.4;

  @override
  bool get canRicochet => false;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    for (final aim in Weapon.fan(direction, player.projectileCount, _gap)) {
      player.game.world.add(
        SpinningBlade(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: getDamage(player),
          speed: getProjectileSpeed(player),
          diameter: baseDiameter + player.bulletSize * 2,
          reach: baseReach + player.bladeReach,
          hangTime: player.bladeHang,
          sharpHits: sharpHits + player.bulletPierce,
          homing: player.homingStrength,
          crit: crit,
        ),
      );
    }
  }

  static void init() {
    WeaponFactory.register(ID, ArcBlade.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 8, icon: '🪃');
  }
}
