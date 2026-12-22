import 'dart:math';

import 'package:flame/components.dart';

import '../config/weapon_unlock_config.dart';
import '../game/space_shooter_game.dart';
import '../upgrades/upgrade.dart';
import '../upgrades/upgrade_factory.dart';

/// XP, levels and the upgrades offered on each level.
class LevelManager extends Component with HasGameReference<SpaceShooterGame> {
  /// A level-up never offers two new weapons at once.
  static const int maxWeaponUpgradesPerSelection = 1;
  static const double _growth = 1.2;

  int currentLevel = 1;
  int currentXP = 0;
  int xpToNextLevel = 10;
  double _fraction = 0;

  /// Everything that multiplies XP right now: upgrades, combo and buffs.
  double get xpMultiplier =>
      game.player.xpMultiplier *
      game.comboManager.getXPMultiplier() *
      game.buffs.xp;

  void addXP(int amount) {
    final gained = amount * xpMultiplier + _fraction;
    currentXP += gained.floor();
    _fraction = gained - gained.floor();
    offerUpgradeIfReady();
  }

  /// Level up once if there is enough XP. A big orb can be worth several
  /// levels; the game calls this again after each upgrade is chosen.
  void offerUpgradeIfReady() {
    if (game.isPaused || game.isGameOver || currentXP < xpToNextLevel) return;
    currentLevel++;
    currentXP -= xpToNextLevel;
    xpToNextLevel = (xpToNextLevel * _growth).round();
    game.audioManager.playLevelUp();
    game.showUpgrades();
  }

  List<Upgrade> getRandomUpgrades(int count) {
    final weapons = _newWeapons()..shuffle();
    final unlocks = weapons.take(maxWeaponUpgradesPerSelection).toList();
    final others = UpgradeFactory.pick(count - unlocks.length, game.player);
    return [...unlocks, ...others]..shuffle();
  }

  List<Upgrade> _newWeapons() => [
    for (final id in WeaponUnlockConfig.getWeaponsForLevel(currentLevel))
      if (!game.player.weaponManager.isUnlocked(id))
        WeaponUnlockUpgrade(weaponId: id),
  ];

  double getXPProgress() => min(1, currentXP / xpToNextLevel);
}
