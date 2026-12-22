import '../weapons/weapon.dart';

/// Creates weapons by string ID. Weapons register themselves.
class WeaponFactory {
  WeaponFactory._();

  static final Map<String, Weapon Function()> _creators = {};

  static void register(String id, Weapon Function() creator) =>
      _creators[id] = creator;

  static Weapon create(String id) {
    final creator = _creators[id];
    if (creator == null) {
      throw ArgumentError(
        'Unknown weapon "$id". Known: ${_creators.keys.join(', ')}',
      );
    }
    return creator();
  }

  static List<String> getAllIds() => _creators.keys.toList();

  static bool isRegistered(String id) => _creators.containsKey(id);
}
