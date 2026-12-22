import 'package:flame/components.dart';

import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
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

  final Map<String, Weapon> _weapons = {};
  final List<String> unlockedWeapons = [];
  late Weapon currentWeapon;

  @override
  void update(double dt) => currentWeapon.update(dt * game.buffs.fireSpeed);

  void fire(PlayerShip player, Vector2 direction, BaseEnemy target) {
    if (!currentWeapon.isReady) return;
    currentWeapon
      ..fire(player, direction, target)
      ..startCooldown(player);
    game.audioManager.playShoot();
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
  }

  /// Equip the next unlocked weapon.
  void cycleWeapon() {
    final next = unlockedWeapons.indexOf(currentWeapon.id) + 1;
    switchWeapon(unlockedWeapons[next % unlockedWeapons.length]);
  }
}
