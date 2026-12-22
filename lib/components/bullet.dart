import 'dart:ui';

import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import 'player_projectile.dart';

/// Glowing round shot used by most weapons and the drones.
class Bullet extends PlayerProjectile {
  Bullet({
    required super.position,
    required super.direction,
    required super.damage,
    required super.speed,
    this.color = Holo.gold,
    double diameter = 8,
    super.pierce,
    super.homing,
    super.crit,
  }) : super(size: Vector2.all(diameter * (crit ?? false ? critScale : 1)));

  /// Crit shots are bigger, and hit as wide as they look.
  static const double critScale = 1.5;

  final Color color;

  @override
  void renderShape(Canvas canvas) => Holo.drawOrb(
    canvas,
    Offset(size.x / 2, size.y / 2),
    size.x / 2,
    crit ?? false ? Holo.orange : color,
  );
}
