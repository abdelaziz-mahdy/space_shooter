import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/beam_effect.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import '../rendering/holographic.dart';
import '../utils/targeting_system.dart';
import 'weapon.dart';

/// Laser Beam: a near-continuous beam of small, fast ticks.
class LaserBeam extends Weapon {
  LaserBeam()
    : super(
        id: ID,
        name: 'Laser Beam',
        description: 'Continuous beam that burns through a line of enemies',
        damageMultiplier: 0.45,
        fireRateMultiplier: 0.22,
      );

  static const String ID = 'laser_beam';
  static const double range = 380;
  static const double beamRadius = 8;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final game = player.game;
    final from = Weapon.muzzle(player);
    for (final enemy in TargetingSystem.findEnemiesInBeam(
      game: game,
      beamStart: from,
      beamDirection: direction,
      beamMaxRange: range,
      beamRadius: beamRadius,
    )) {
      Combat.strike(game, enemy, getDamage(player));
    }
    game.world.add(
      BeamEffect(
        from: from,
        to: from + direction * range,
        color: Holo.danger,
        width: 4,
        life: 0.13,
      ),
    );
  }

  static void init() {
    WeaponFactory.register(ID, LaserBeam.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 20, icon: '🔴');
  }
}
