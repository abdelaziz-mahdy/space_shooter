import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import 'enemy_bullet.dart';

/// Rocket fired by a boss that tracks the player.
class EnemyHomingMissile extends EnemyBullet {
  EnemyHomingMissile({
    required super.position,
    required super.direction,
    required super.damage,
    required super.speed,
    required super.source,
    super.color = Holo.orange,
  }) : super(homing: 2.5, maxLifetime: 5.0, size: Vector2(14, 7));

  double _trail = 0;

  @override
  Future<void> addHitbox() async => add(RectangleHitbox());

  @override
  void update(double dt) {
    super.update(dt);
    angle = atan2(direction.y, direction.x);
    _trail += dt;
    if (_trail > 0.05) {
      _trail = 0;
      game.effects.spark(position, direction * -40, color, life: 0.3);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    Holo.sprite(canvas, 'enemy_missile_${color.toARGB32()}', size.x, size.y, (
      c,
    ) {
      final body = Path()
        ..moveTo(size.x, size.y / 2)
        ..lineTo(size.x * 0.6, 0)
        ..lineTo(0, 0)
        ..lineTo(0, size.y)
        ..lineTo(size.x * 0.6, size.y)
        ..close();
      Holo.drawShape(c, body, color: color, fillOpacity: 0.7, scanlines: false);
    });
  }
}
