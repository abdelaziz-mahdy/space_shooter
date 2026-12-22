import 'dart:math';

import 'package:flame/components.dart';

import '../components/enemies/base_enemy.dart';
import '../components/player_ship.dart';
import '../config/enemy_catalog.dart';

typedef EnemyCreator =
    BaseEnemy Function(
      PlayerShip player,
      int wave,
      Vector2 position,
      double scale,
    );

/// Creates enemies by string ID. Enemies register themselves together with
/// their [EnemyInfo].
class EnemyFactory {
  EnemyFactory._();

  static final Map<String, EnemyCreator> _creators = {};
  static final Random _random = Random();

  static void register(EnemyInfo info, EnemyCreator creator) {
    _creators[info.id] = creator;
    EnemyCatalog.register(info);
  }

  static BaseEnemy create(
    String id,
    PlayerShip player,
    int wave,
    Vector2 position, {
    double scale = 1.0,
  }) {
    final creator = _creators[id];
    if (creator == null) {
      throw ArgumentError(
        'Unknown enemy "$id". Known: ${_creators.keys.join(', ')}',
      );
    }
    return creator(player, wave, position, scale)..typeId = id;
  }

  /// A regular enemy picked by its spawn weight for [wave].
  static BaseEnemy createForWave(
    PlayerShip player,
    int wave,
    Vector2 position, {
    double scale = 1.0,
  }) {
    final candidates = EnemyCatalog.enemies
        .where((info) => info.weightAt(wave) > 0)
        .toList();
    double roll =
        _random.nextDouble() *
        candidates.fold(0.0, (sum, info) => sum + info.weightAt(wave));
    for (final info in candidates) {
      roll -= info.weightAt(wave);
      if (roll <= 0)
        return create(info.id, player, wave, position, scale: scale);
    }
    return create(candidates.last.id, player, wave, position, scale: scale);
  }

  static List<String> getAllIds() => _creators.keys.toList();

  static bool isRegistered(String id) => _creators.containsKey(id);
}
