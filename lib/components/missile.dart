import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../rendering/holographic.dart';
import 'enemies/base_enemy.dart';
import 'player_projectile.dart';

/// Homing rocket: a direct hit plus a blast around the impact.
class Missile extends PlayerProjectile {
  Missile({
    required super.position,
    required super.direction,
    required super.damage,
    required super.speed,
    required this.blastRadius,
    required super.homing,
    super.crit,
  }) : super(size: Vector2(14, 7), maxLifetime: 5.0);

  /// Share of the direct damage dealt to everything else in the blast.
  static const double blastDamage = 0.8;

  final double blastRadius;
  double _trail = 0;

  @override
  Future<void> addHitbox() async => add(RectangleHitbox());

  @override
  void update(double dt) {
    super.update(dt);
    angle = atan2(direction.y, direction.x);
    _trail += dt;
    if (_trail > 0.03) {
      _trail = 0;
      game.effects.spark(position, direction * -60, Holo.orange, life: 0.3);
    }
  }

  @override
  void onHit(BaseEnemy enemy) {
    super.onHit(enemy);
    Combat.explode(
      game,
      position,
      blastRadius,
      damage * blastDamage,
      except: enemy,
    );
  }

  @override
  void renderShape(Canvas canvas) {
    Holo.sprite(canvas, 'missile', size.x, size.y, (c) {
      final body = Path()
        ..moveTo(size.x, size.y / 2)
        ..lineTo(size.x * 0.65, 0)
        ..lineTo(0, 0)
        ..lineTo(size.x * 0.2, size.y / 2)
        ..lineTo(0, size.y)
        ..lineTo(size.x * 0.65, size.y)
        ..close();
      Holo.drawShape(
        c,
        body,
        color: Holo.orange,
        fillOpacity: 0.7,
        scanlines: false,
      );
    });
  }
}
