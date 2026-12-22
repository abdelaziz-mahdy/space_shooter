import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

/// Which side of the fight a hitbox belongs to.
///
/// Only pairs that can affect each other are ever compared, so hundreds of
/// enemies, orbs and bullets no longer test against their own kind.
class CollisionLayer {
  CollisionLayer._();

  static const int player = 0;
  static const int playerShot = 1;
  static const int enemy = 2;
  static const int enemyShot = 3;
  static const int pickup = 4;
  static const int count = 5;

  /// For each layer, the layers it is compared with.
  static const List<List<int>> partners = [
    [enemy, enemyShot, pickup], // player
    [enemy], // playerShot
    [player, playerShot], // enemy
    [player], // enemyShot
    [player], // pickup
  ];
}

/// Implemented by every component that owns a hitbox.
abstract interface class HasCollisionLayer {
  int get collisionLayer;
}

/// Sweep-and-prune broadphase that keeps one active list per
/// [CollisionLayer] and only emits pairs from layers that interact.
class LayeredBroadphase extends Broadphase<ShapeHitbox> {
  @override
  final List<ShapeHitbox> items = [];

  final Map<ShapeHitbox, int> _layers = Map.identity();
  final List<List<ShapeHitbox>> _active = List.generate(
    CollisionLayer.count,
    (_) => <ShapeHitbox>[],
  );
  final List<CollisionProspect<ShapeHitbox>> _pool = [];
  final List<CollisionProspect<ShapeHitbox>> _pairs = [];

  @override
  void add(ShapeHitbox item) {
    final PositionComponent parent = item.hitboxParent;
    if (parent is! HasCollisionLayer) return; // decorative, never collides
    // Flame's hitboxes are hollow: only crossing outlines count as a hit. A shot
    // that lands fully inside an enemy between two frames would pass through.
    item.isSolid = true;
    items.add(item);
    _layers[item] = (parent as HasCollisionLayer).collisionLayer;
  }

  @override
  void remove(ShapeHitbox item) {
    if (_layers.remove(item) != null) items.remove(item);
  }

  @override
  void update() {
    // Insertion sort: positions barely change between frames, so the list is
    // already almost ordered.
    for (int i = 1; i < items.length; i++) {
      final item = items[i];
      final x = item.aabb.min.x;
      int j = i - 1;
      while (j >= 0 && items[j].aabb.min.x > x) {
        items[j + 1] = items[j];
        j--;
      }
      items[j + 1] = item;
    }
  }

  @override
  Iterable<CollisionProspect<ShapeHitbox>> query() {
    for (final list in _active) {
      list.clear();
    }
    _pairs.clear();

    for (final item in items) {
      if (item.collisionType == CollisionType.inactive) continue;
      final layer = _layers[item]!;
      final box = item.aabb;
      for (final other in CollisionLayer.partners[layer]) {
        final list = _active[other];
        for (int i = list.length - 1; i >= 0; i--) {
          final candidate = list[i];
          final candidateBox = candidate.aabb;
          if (candidateBox.max.x < box.min.x) {
            list[i] = list.last;
            list.removeLast();
          } else if (candidateBox.max.y >= box.min.y &&
              candidateBox.min.y <= box.max.y) {
            _emit(item, candidate);
          }
        }
      }
      _active[layer].add(item);
    }
    return _pairs;
  }

  void _emit(ShapeHitbox a, ShapeHitbox b) {
    if (_pool.length <= _pairs.length) {
      _pool.add(CollisionProspect(a, b));
    }
    _pairs.add(_pool[_pairs.length]..set(a, b));
  }
}
