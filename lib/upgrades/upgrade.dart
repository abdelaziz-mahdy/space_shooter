import 'dart:ui';

import '../components/player_ship.dart';
import '../config/weapon_unlock_config.dart';

/// How rare an upgrade is: how often it is offered and how its card looks.
class UpgradeRarity {
  const UpgradeRarity._(this.name, this.weight, this.color);

  final String name;

  /// Share of offers, relative to the other rarities.
  final double weight;
  final Color color;

  static const common = UpgradeRarity._('Common', 70, Color(0xFF9DB4C8));
  static const rare = UpgradeRarity._('Rare', 20, Color(0xFF43A0FF));
  static const epic = UpgradeRarity._('Epic', 6, Color(0xFFB16CFF));
  static const legendary = UpgradeRarity._('Legendary', 4, Color(0xFFFFC857));

  static const List<UpgradeRarity> values = [common, rare, epic, legendary];
}

/// A permanent boost picked on level-up.
///
/// Each upgrade is one entry in a list (see `upgrade_catalog.dart`): what the
/// card says in [changes] sits right next to the code that does it.
class Upgrade {
  const Upgrade({
    required this.id,
    required this.name,
    required this.icon,
    required this.changes,
    required void Function(PlayerShip player) apply,
    this.rarity = UpgradeRarity.common,
    this.weaponId,
    this.maxStacks,
    bool Function(PlayerShip player)? isUseful,
  }) : _apply = apply,
       _isUseful = isUseful;

  final String id;
  final String name;
  final String icon;

  /// What the player gets, one short line per effect.
  final List<String> changes;
  final UpgradeRarity rarity;

  /// Only offered while this weapon is equipped; null for every weapon.
  final String? weaponId;

  /// How many times this can be taken; null for no limit.
  final int? maxStacks;

  final void Function(PlayerShip player) _apply;
  final bool Function(PlayerShip player)? _isUseful;

  String get description => changes.join(' · ');

  void applyTo(PlayerShip player) {
    _apply(player);
    player.appliedUpgrades.update(id, (count) => count + 1, ifAbsent: () => 1);
  }

  bool canOffer(PlayerShip player) {
    final limit = maxStacks;
    if (limit != null && (player.appliedUpgrades[id] ?? 0) >= limit) {
      return false;
    }
    if (weaponId != null && player.weaponManager.currentWeapon.id != weaponId) {
      return false;
    }
    return _isUseful?.call(player) ?? true;
  }
}

/// Unlocks a weapon and equips it.
class WeaponUnlockUpgrade extends Upgrade {
  WeaponUnlockUpgrade({required String weaponId})
    : unlocks = weaponId,
      super(
        id: 'weapon_unlock_$weaponId',
        name: WeaponUnlockConfig.getDisplayName(weaponId),
        icon: WeaponUnlockConfig.getIcon(weaponId),
        changes: WeaponUnlockConfig.getDetailedDescription(
          weaponId,
        ).split('\n'),
        rarity: UpgradeRarity.rare,
        maxStacks: 1,
        apply: (player) => player.weaponManager
          ..unlockWeapon(weaponId)
          ..switchWeapon(weaponId),
      );

  final String unlocks;
}
