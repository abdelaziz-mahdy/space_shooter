import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/lightning_effect.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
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

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final game = player.game;
    final damage = getDamage(player);
    game.world.add(
      LightningEffect([Weapon.muzzle(player), target.position.clone()]),
    );
    Combat.strike(game, target, damage);
    Combat.chain(game, target, damage, jumps, falloff: falloff);
  }

  static void init() {
    WeaponFactory.register(ID, TeslaCoil.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 30, icon: '⚡');
  }
}
