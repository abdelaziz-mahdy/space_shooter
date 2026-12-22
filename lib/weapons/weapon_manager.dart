import 'dart:math';

import 'package:flame/components.dart';

import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/balance_config.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/weapon_factory.dart';
import '../game/space_shooter_game.dart';
import '../utils/game_logger.dart';
import 'weapon.dart';

/// Owns the player's weapons: which are unlocked, which one is equipped, and
/// when it fires.
class WeaponManager extends Component with HasGameReference<SpaceShooterGame> {
  WeaponManager() {
    for (final id in WeaponFactory.getAllIds()) {
      _weapons[id] = WeaponFactory.create(id);
    }
    unlockedWeapons.addAll(WeaponUnlockConfig.getWeaponsForLevel(1));
    currentWeapon = _weapons[unlockedWeapons.first]!;
  }

  static final Random _random = Random();

  final Map<String, Weapon> _weapons = {};
  final List<String> unlockedWeapons = [];
  late Weapon currentWeapon;

  /// Time until the second shot of a Double Tap, or null when none is coming.
  double? _doubleTapIn;

  /// The best weapon that is unlocked but not equipped, or null.
  Weapon? get spareWeapon {
    Weapon? best;
    int bestLevel = 0;
    for (final id in unlockedWeapons) {
      final level = WeaponUnlockConfig.getUnlockLevel(id);
      if (id == currentWeapon.id || level <= bestLevel) continue;
      best = _weapons[id];
      bestLevel = level;
    }
    return best;
  }

  @override
  void update(double dt) {
    final step = dt * game.buffs.fireSpeed;
    currentWeapon.update(step);
    final secondRate = game.player.secondWeaponRate;
    if (secondRate > 0) spareWeapon?.update(step * secondRate);
    final wait = _doubleTapIn;
    if (wait != null) _doubleTapIn = wait - step;
  }

  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    if (_doubleTapIn case final wait? when wait <= 0) {
      _doubleTapIn = null;
      currentWeapon.fire(player, direction, target);
    }
    if (player.secondWeaponRate > 0) {
      _fireIfReady(spareWeapon, player, direction, target);
    }
    if (!_fireIfReady(currentWeapon, player, direction, target)) return;
    game.audioManager.playShoot();
    if (_random.nextDouble() < player.doubleTapChance) {
      _doubleTapIn = min(
        BalanceConfig.doubleTapDelay,
        currentWeapon.getInterval(player) / 2,
      );
    }
  }

  /// Fires every shot that is due, so very fast weapons aren't held back to
  /// one shot per frame.
  bool _fireIfReady(
    Weapon? weapon,
    PlayerShip player,
    Vector2 direction,
    BaseEnemy target,
  ) {
    if (weapon == null || !weapon.isReady) return false;
    while (weapon.isReady) {
      weapon
        ..fire(player, direction, target)
        ..startCooldown(player);
    }
    return true;
  }

  bool isUnlocked(String id) => unlockedWeapons.contains(id);

  void unlockWeapon(String id) {
    if (!isUnlocked(id)) unlockedWeapons.add(id);
  }

  void switchWeapon(String id) {
    final weapon = _weapons[id];
    if (weapon == null || !isUnlocked(id)) {
      GameLogger.warning('Cannot equip $id', tag: 'WeaponManager');
      return;
    }
    currentWeapon = weapon;
    _doubleTapIn = null;
  }

  /// Equip the next unlocked weapon.
  void cycleWeapon() {
    final next = unlockedWeapons.indexOf(currentWeapon.id) + 1;
    switchWeapon(unlockedWeapons[next % unlockedWeapons.length]);
  }
}
