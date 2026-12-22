import 'dart:math';

import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';
import 'upgrade.dart';
import 'upgrade_catalog.dart';
import 'weapon_upgrades.dart';

/// Finds upgrades by ID and picks the ones to offer on a level-up.
class UpgradeFactory {
  UpgradeFactory._();

  static final Random _random = Random();

  static List<Upgrade> getAllUpgrades() => [
    ...generalUpgrades,
    ...weaponUpgrades,
  ];

  static List<Upgrade> getAllWeaponUnlocks() => [
    for (final id in WeaponUnlockConfig.getAllWeaponIds())
      WeaponUnlockUpgrade(weaponId: id),
  ];

  static Upgrade? find(String id) {
    for (final upgrade in [...getAllUpgrades(), ...getAllWeaponUnlocks()]) {
      if (upgrade.id == id) return upgrade;
    }
    return null;
  }

  /// [count] different upgrades [player] can use. Each pick rolls a rarity
  /// first; rarities with nothing left to offer are skipped.
  static List<Upgrade> pick(int count, PlayerShip player) {
    final pool = getAllUpgrades().where((u) => u.canOffer(player)).toList();
    final picked = <Upgrade>[];
    while (picked.length < count && pool.isNotEmpty) {
      final rarity = _rollRarity(pool);
      final options = pool.where((u) => u.rarity == rarity).toList();
      final choice = options[_random.nextInt(options.length)];
      picked.add(choice);
      pool.remove(choice);
    }
    return picked;
  }

  static UpgradeRarity _rollRarity(List<Upgrade> pool) {
    final available = UpgradeRarity.values
        .where((rarity) => pool.any((u) => u.rarity == rarity))
        .toList();
    double roll =
        _random.nextDouble() *
        available.fold(0.0, (sum, rarity) => sum + rarity.weight);
    for (final rarity in available) {
      roll -= rarity.weight;
      if (roll <= 0) return rarity;
    }
    return available.last;
  }
}
