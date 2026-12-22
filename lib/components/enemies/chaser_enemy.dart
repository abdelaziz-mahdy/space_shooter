import 'dart:math';
import 'dart:ui';

import '../../rendering/holographic.dart';
import 'base_enemy.dart';

/// An enemy with a regular-polygon hull that flies straight at the player.
abstract class ChaserEnemy extends BaseEnemy {
  ChaserEnemy({
    required super.position,
    required super.player,
    required super.wave,
    required super.health,
    required super.speed,
    required super.lootValue,
    required super.color,
    required super.size,
    required this.sides,
    this.hullRotation = -pi / 2,
    super.contactDamage,
  });

  final int sides;
  final double hullRotation;

  double get strokeWidth => 1.6;

  @override
  Future<void> addHitbox() async =>
      addPolygonHitbox(sides, rotation: hullRotation);

  @override
  void updateMovement(double dt) {
    final direction = toPlayer;
    moveAlong(direction, dt);
    faceToward(direction);
  }

  @override
  void renderShape(Canvas canvas) => drawBody(
    canvas,
    'chaser_${sides}_${color.toARGB32()}',
    () => Holo.polygonPath(size, sides, rotation: hullRotation),
    strokeWidth: strokeWidth,
  );
}
