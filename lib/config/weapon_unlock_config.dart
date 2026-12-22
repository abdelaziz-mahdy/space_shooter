import '../factories/weapon_factory.dart';

/// When each weapon unlocks and which icon it uses. Names and descriptions
/// come from the weapon itself.
class WeaponUnlockConfig {
  WeaponUnlockConfig._();

  static final Map<String, _Unlock> _unlocks = {};

  static void registerWeapon(
    String id, {
    required int unlockLevel,
    required String icon,
  }) => _unlocks[id] = _Unlock(unlockLevel, icon);

  static int getUnlockLevel(String id) => _unlocks[id]!.level;

  static String getIcon(String id) => _unlocks[id]?.icon ?? '🔫';

  static String getDisplayName(String id) =>
      WeaponFactory.isRegistered(id) ? WeaponFactory.create(id).name : id;

  static String getDescription(String id) => WeaponFactory.isRegistered(id)
      ? WeaponFactory.create(id).description
      : '';

  static String getDetailedDescription(String id) =>
      WeaponFactory.isRegistered(id)
      ? WeaponFactory.create(id).getDetailedDescription()
      : '';

  /// All weapon IDs, earliest unlock first.
  static List<String> getAllWeaponIds() =>
      _unlocks.keys.toList()
        ..sort((a, b) => getUnlockLevel(a).compareTo(getUnlockLevel(b)));

  static List<String> getWeaponsForLevel(int level) =>
      getAllWeaponIds().where((id) => getUnlockLevel(id) <= level).toList();
}

class _Unlock {
  const _Unlock(this.level, this.icon);

  final int level;
  final String icon;
}
