import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/gravity_orb.dart';
import '../components/player_ship.dart';
import '../components/singularity.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import 'weapon.dart';

/// Gravity Well: a slow orb that opens into a black hole.
class GravityWell extends Weapon {
  GravityWell()
    : super(
        id: ID,
        name: 'Gravity Well',
        description: 'A black hole pulls enemies in, then pops',
        damageMultiplier: 0.9,
        fireRateMultiplier: 4.5,
        projectileSpeedMultiplier: 0.5,
      );

  static const String ID = 'gravity_well';
  static const int maxWells = 6;
  static const double baseRadius = 100;
  static const double baseDuration = 2.4;
  static const double maxDuration = 4;
  static const double tickDamage = 0.35;
  static const double popDamage = 1.8;
  static const double _gap = 0.45;

  /// How fast a well follows enemies, per point of homing.
  static const double _drift = 0.6;

  final List<Singularity> _wells = [];

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final crit = Combat.rollCrit(player.game);
    for (final aim in Weapon.fan(direction, player.projectileCount, _gap)) {
      player.game.world.add(
        GravityOrb(
          position: Weapon.muzzle(player),
          direction: aim,
          damage: getDamage(player),
          speed: getProjectileSpeed(player),
          diameter: player.bulletSize + 11,
          homing: player.homingStrength,
          crit: crit,
          onOpen: (at) => _open(player, at),
        ),
      );
    }
  }

  /// Open a well at [at]. One too many makes the oldest pop early.
  void _open(PlayerShip player, Vector2 at) {
    _wells.removeWhere((well) => well.isSpent || well.isRemoved);
    if (_wells.length >= maxWells) _wells.removeAt(0).pop();
    final damage = getDamage(player);
    final duration = baseDuration + player.bulletPierce * 0.3;
    final well = Singularity(
      at,
      radius: baseRadius + player.wellRadius + player.explosionRadius,
      duration: duration.clamp(baseDuration, maxDuration),
      tickDamage: damage * tickDamage,
      popDamage: damage * popDamage * (1 + player.wellCollapse),
      drift: player.homingStrength * _drift,
    );
    _wells.add(well);
    player.game.world.add(well);
  }

  static void init() {
    WeaponFactory.register(ID, GravityWell.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 18, icon: '🕳️');
  }
}
