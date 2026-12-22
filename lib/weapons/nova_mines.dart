import 'dart:math';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../components/enemies/base_enemy.dart';
import '../components/nova_mine.dart';
import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import 'weapon.dart';

/// Nova Mines: a ring of mines thrown around the ship. One always lands on
/// the side of the target, the rest guard the ship's other sides.
class NovaMines extends Weapon {
  NovaMines()
    : super(
        id: ID,
        name: 'Nova Mines',
        description: 'Drops mines that blow up when enemies come close',
        damageMultiplier: 3,
        fireRateMultiplier: 2.3,
      );

  static const String ID = 'nova_mines';
  static const int maxMines = 16;
  static const int extraMines = 2;
  static const double throwDistance = 120;
  static const double baseBlast = 85;
  static const double baseTrigger = 55;

  /// Speed at which armed mines creep toward enemies.
  static const double baseCreep = 35;

  /// Extra blast radius for each enemy a shot could pierce.
  static const double _pierceBlast = 10;
  static final Random _random = Random();

  final List<NovaMine> _mines = [];

  @override
  bool get canRicochet => false;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    _mines.removeWhere((mine) => mine.isSpent || mine.isRemoved);
    final crit = Combat.rollCrit(player.game);
    final count = player.projectileCount + extraMines;
    for (int i = 0; i < count; i++) {
      final side = direction.clone()..rotate(i * 2 * pi / count);
      // One mine too many sets off the oldest.
      if (_mines.length >= maxMines) _mines.removeAt(0).detonate();
      final distance = throwDistance * (0.9 + _random.nextDouble() * 0.2);
      final mine = NovaMine(
        from: player.position,
        to: player.position + side * distance,
        damage: getDamage(player),
        diameter: player.bulletSize + 19,
        blastRadius:
            baseBlast +
            player.explosionRadius +
            player.bulletPierce * _pierceBlast,
        triggerRadius: baseTrigger + player.bulletSize,
        creep: baseCreep + player.homingStrength,
        shards: player.mineShards,
        freezes: player.minesFreeze,
        crit: crit,
      );
      _mines.add(mine);
      player.game.world.add(mine);
    }
  }

  static void init() {
    WeaponFactory.register(ID, NovaMines.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 23, icon: '🌠');
  }
}
