import 'dart:math';
import 'dart:ui';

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
  static const double beamWidth = 4;

  /// Seconds on one enemy until Burning Focus is at full strength.
  static const double focusTime = 1.5;

  BaseEnemy? _focused;
  double _focusedSince = 0;

  @override
  bool get canRicochet => false;

  @override
  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    final game = player.game;
    final from = Weapon.muzzle(player);
    final focus = player.laserFocus > 0 ? _focusOn(target, game.gameTime) : 0.0;
    final damage = getDamage(player) * (1 + player.laserFocus * focus);
    for (final enemy in TargetingSystem.findEnemiesInBeam(
      game: game,
      beamStart: from,
      beamDirection: direction,
      beamMaxRange: range,
      beamRadius: beamRadius * player.laserWidth,
    )) {
      Combat.strike(game, enemy, damage);
    }
    game.world.add(
      BeamEffect(
        from: from,
        to: from + direction * range,
        color: Color.lerp(Holo.danger, Holo.gold, focus)!,
        width: beamWidth * player.laserWidth * (1 + focus * 0.5),
        life: 0.13,
      ),
    );
  }

  /// 0 on a new target, rising to 1 while the beam stays on it.
  double _focusOn(BaseEnemy target, double now) {
    if (target != _focused) {
      _focused = target;
      _focusedSince = now;
    }
    return min(1, (now - _focusedSince) / focusTime);
  }

  static void init() {
    WeaponFactory.register(ID, LaserBeam.new);
    WeaponUnlockConfig.registerWeapon(ID, unlockLevel: 20, icon: '🔴');
  }
}
