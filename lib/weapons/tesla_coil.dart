import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/lightning_effect.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import '../utils/targeting_system.dart';
import 'weapon.dart';

/// Tesla Coil: lightning that jumps from enemy to enemy.
class TeslaCoil extends Weapon {
  TeslaCoil()
    : super(
        id: ID,
        name: 'Tesla Coil',
        description: 'Lightning that arcs through $jumps more enemies',
        damageMultiplier: 1.2,
        fireRateMultiplier: 1.2,
      );

  static const String ID = 'tesla_coil';
  static const int jumps = 5;
  static const double falloff = 0.9; // Damage kept on each jump
  static const double forkDamage = 0.5; // Of the main bolt

  @override
  bool get canRicochet => false;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final damage = getDamage(player);
    _zap(player, target, damage);

    final hit = {target};
    for (int i = 0; i < player.teslaForks; i++) {
      final next = TargetingSystem.findNearestEnemy(
        game: player.game,
        fromPosition: player.position,
        maxRange: player.targetRange,
        exclude: hit,
      );
      if (next == null) return;
      hit.add(next);
      _zap(player, next, damage * forkDamage);
    }
  }

  void _zap(PlayerShip player, BaseEnemy target, double damage) {
    final game = player.game;
    game.world.add(
      LightningEffect([Weapon.muzzle(player), target.position.clone()]),
    );
    Combat.strike(game, target, damage);
    Combat.chain(
      game,
      target,
      damage,
      jumps + player.teslaJumps,
      falloff: falloff,
    );
  }

  static void init() {
    WeaponFactory.register(ID, TeslaCoil.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 30, icon: '⚡');
  }
}
