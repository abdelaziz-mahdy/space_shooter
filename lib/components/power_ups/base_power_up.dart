import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../collision/layered_broadphase.dart';
import '../../game/game_notice.dart';
import '../../rendering/holographic.dart';
import '../base_rendered_component.dart';
import '../player_ship.dart';

/// Item dropped by an enemy and collected by flying over it.
abstract class BasePowerUp extends BaseRenderedComponent
    with CollisionCallbacks
    implements HasCollisionLayer {
  BasePowerUp({required super.position, this.lifespan = 12.0})
    : super(size: Vector2.all(30)) {
    anchor = Anchor.center;
  }

  final double lifespan;
  double lifetime = 0;

  String get id;
  String get name;

  /// What it does, in a few words.
  String get description;

  /// Emoji for the pickup message and codex.
  String get icon;
  Color get color;

  void applyEffect(PlayerShip player);

  /// Draw the symbol inside the capsule, within [radius] of [center].
  void renderIcon(Canvas canvas, Offset center, double radius);

  @override
  int get collisionLayer => CollisionLayer.pickup;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    lifetime += dt;
    if (lifetime >= lifespan) removeFromParent();
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is! PlayerShip || isRemoving) return;
    removeFromParent();
    game.audioManager.playPowerUp();
    game.effects
      ..burst(position, color, count: 16, speed: 180)
      ..ring(position, size.x * 1.6, color);
    game.announce(
      GameNotice(name, detail: description, icon: icon, color: color),
    );
    applyEffect(other);
  }

  @override
  void renderShape(Canvas canvas) {
    // Blink during the last third, so nothing vanishes without a warning.
    final isEnding = lifetime > lifespan * 0.7;
    if (isEnding && (lifetime * 8).floor().isEven) return;

    final center = Offset(size.x / 2, size.y / 2);
    final radius = size.x / 2;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1 + 0.06 * sin(lifetime * 5));
    canvas.translate(-center.dx, -center.dy);
    Holo.sprite(canvas, 'power_up_$id', size.x, size.y, (c) {
      Holo.drawShape(
        c,
        Holo.ringPath(center, radius, 6),
        color: color,
        strokeWidth: 2,
        scanlines: false,
      );
      renderIcon(c, center, radius * 0.6);
    });
    canvas.restore();
  }
}
