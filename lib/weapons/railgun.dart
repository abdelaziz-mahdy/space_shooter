import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/beam_effect.dart';
import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import '../utils/targeting_system.dart';
import 'weapon.dart';

/// Railgun: a slow, instant shot through everything in line.
class Railgun extends Weapon {
  Railgun()
    : super(
        id: ID,
        name: 'Railgun',
        description: 'Instant beam that pierces every enemy in line',
        damageMultiplier: 4.0,
        fireRateMultiplier: 2.5,
      );

  static const String ID = 'railgun';
  static const double range = 1000;

  @override
  bool get canRicochet => false;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final game = player.game;
    final from = Weapon.muzzle(player);
    final damage = getDamage(player);
    final crit = Combat.rollCrit(game);
    // Stronger shots are visibly thicker, and hit as wide as they look.
    final width = (4 + damage / 20).clamp(4.0, 12.0);
    for (final enemy in TargetingSystem.findEnemiesInBeam(
      game: game,
      beamStart: from,
      beamDirection: direction,
      beamMaxRange: range,
      beamRadius: width,
    )) {
      Combat.strike(game, enemy, damage, crit: crit);
    }
    game.audioManager.playHit();
    game.world.add(
      BeamEffect(
        from: from,
        to: from + direction * range,
        width: width,
        life: 0.25,
      ),
    );
  }

  static void init() {
    WeaponFactory.register(ID, Railgun.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 10, icon: '⚡');
  }
}
