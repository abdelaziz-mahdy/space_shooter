import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import 'base_enemy.dart';
import 'enemy_guns.dart';

/// Keeps its distance and shoots.
class RangerEnemy extends BaseEnemy with EnemyGuns {
  RangerEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 35 + wave * 2.5,
         speed: 56.25 + wave * 1.875,
         lootValue: 2,
         color: Holo.orange,
         size: Vector2.all(27) * scale,
         contactDamage: 12,
       );

  static const String ID = 'ranger';
  static const double minDistance = 250;
  static const double maxDistance = 400;
  static const Shot _bolt = Shot(damage: 15, speed: 200, color: Holo.orange);

  static final Paint _aim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  final Every _fire = Every(2);

  @override
  Future<void> addHitbox() async => addPolygonHitbox(5);

  @override
  void updateMovement(double dt) {
    keepRange(dt, near: minDistance, far: maxDistance, strafe: 0.7);
    faceToward(toPlayer);
    if (distanceToPlayer > maxDistance) return;
    if (_fire.tick(dt)) shoot(_bolt, toPlayer);
  }

  @override
  void renderShape(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    drawBody(
      canvas,
      'ranger',
      () => Holo.starPath(center, size.x / 2, size.x * 0.22, 5),
    );
    // The ring closes in as the next shot gets ready.
    final charge = (_fire.progress - 0.7) / 0.3;
    if (charge > 0) {
      canvas.drawCircle(
        center,
        size.x * (1 - charge * 0.4),
        _aim..color = Holo.orange.withValues(alpha: 0.7 * charge),
      );
    }
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Ranger',
      description: 'Keeps its distance and shoots every two seconds.',
      tip: 'Chase it down, or sidestep when its ring closes.',
      color: Holo.orange,
      spawnWeight: (wave) => wave < 4 ? 0 : 1.5 + wave * 0.1,
    ),
    (player, wave, position, scale) => RangerEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
