import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../collision/layered_broadphase.dart';
import '../config/balance_config.dart';
import '../rendering/holographic.dart';
import 'base_rendered_component.dart';
import 'player_ship.dart';

/// XP orb. Bigger rewards are larger and a different colour.
class Loot extends BaseRenderedComponent
    with CollisionCallbacks
    implements HasCollisionLayer {
  Loot({required super.position, required int xpValue})
    : _xpValue = xpValue,
      super(size: Vector2.all(_Tier.of(xpValue).size)) {
    anchor = Anchor.center;
  }

  int _xpValue;
  int get xpValue => _xpValue;
  set xpValue(int value) {
    _xpValue = value;
    size.setAll(_Tier.of(value).size);
  }

  bool _collecting = false;

  /// Fly to the player from anywhere, e.g. at the end of a wave.
  void collect() => _collecting = true;

  @override
  int get collisionLayer => CollisionLayer.pickup;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());
  }

  @override
  void onRemove() {
    game.forgetLoot(this);
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final player = game.player;
    final radius = player.magnetRadius;
    if (!_collecting &&
        position.distanceToSquared(player.position) >= radius * radius) {
      return;
    }
    final speed = _collecting
        ? BalanceConfig.waveEndCollectionSpeed
        : BalanceConfig.normalAttractionSpeed;
    position.moveToTarget(player.position, speed * dt);
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is! PlayerShip || isRemoving) return;
    removeFromParent();
    game.levelManager.addXP(xpValue);
  }

  @override
  void renderShape(Canvas canvas) => Holo.drawOrb(
    canvas,
    Offset(size.x / 2, size.y / 2),
    size.x / 2,
    _Tier.of(_xpValue).color,
  );
}

class _Tier {
  const _Tier(this.xp, this.size, this.color);

  final int xp;
  final double size;
  final Color color;

  static const List<_Tier> _all = [
    _Tier(250, 24, Holo.purple),
    _Tier(100, 22, Holo.danger),
    _Tier(50, 20, Color(0xFFFF66FF)),
    _Tier(25, 16, Holo.orange),
    _Tier(10, 14, Holo.gold),
    _Tier(5, 12, Holo.green),
    _Tier(0, 10, Holo.teal),
  ];

  static _Tier of(int xp) => _all.firstWhere((tier) => xp >= tier.xp);
}
