import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import '../utils/every.dart';
import 'enemies/base_enemy.dart';
import 'player_projectile.dart';

/// Slow dark orb. It opens a well on the first enemy it touches, or where it
/// runs out of time.
class GravityOrb extends PlayerProjectile {
  GravityOrb({
    required super.position,
    required super.direction,
    required super.damage,
    required super.speed,
    required double diameter,
    required this.onOpen,
    super.homing,
    super.crit,
  }) : super(size: Vector2.all(diameter), maxLifetime: 1.6);

  static const double _trailInterval = 0.04;
  static const double _swirlSpeed = 7;

  final void Function(Vector2 at) onOpen;
  final Every _trail = Every(_trailInterval);

  @override
  void update(double dt) {
    super.update(dt);
    angle -= _swirlSpeed * dt;
    if (_trail.tick(dt)) {
      final side =
          Vector2(-direction.y, direction.x) * (sin(lifetime * 14) * 6);
      game.effects.spark(position + side, direction * -30, Holo.purple);
    }
  }

  @override
  void onHit(BaseEnemy enemy) {
    super.onHit(enemy);
    onOpen(position.clone());
  }

  @override
  void onExpire() {
    onOpen(position.clone());
    super.onExpire();
  }

  @override
  void renderShape(Canvas canvas) =>
      paintHole(canvas, 'gravity_orb', size.x / 2);

  /// A black disc in a bright ring of light.
  static void paintHole(Canvas canvas, String key, double radius) =>
      Holo.sprite(canvas, key, radius * 2, radius * 2, (c) {
        final middle = Offset(radius, radius);
        final glow = min(radius * 1.9, radius + 18);
        c
          ..drawCircle(
            middle,
            glow,
            Paint()
              ..shader = Gradient.radial(
                middle,
                glow,
                [
                  Holo.purple.withValues(alpha: 0.9),
                  Holo.purple.withValues(alpha: 0.55),
                  Holo.purple.withValues(alpha: 0),
                ],
                const [0, 0.55, 1],
              ),
          )
          ..drawCircle(middle, radius * 0.86, Paint()..color = Holo.bg);
        Holo.drawCircle(
          c,
          middle,
          radius * 0.86,
          color: Holo.white,
          strokeWidth: 1.6,
          glow: 4,
          fillOpacity: 0,
          scanlines: false,
        );
      });
}
