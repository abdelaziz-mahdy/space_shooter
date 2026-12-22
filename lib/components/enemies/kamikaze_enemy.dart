import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'base_enemy.dart';

/// Flying bomb: speeds up close to the player and blows up however it dies.
/// Touching it does nothing by itself; the blast is the damage.
class KamikazeEnemy extends BaseEnemy {
  KamikazeEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 25 + wave * 1.5,
         speed: 100 + wave * 3.75,
         lootValue: 1,
         color: Holo.danger,
         size: Vector2.all(18) * scale,
         contactDamage: 0,
       );

  static const String ID = 'kamikaze';
  static const double blastRadius = 60;
  static const double blastDamage = 20;
  static const double sprintDistance = 200;

  static final Paint _warning = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  double _clock = 0;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void updateMovement(double dt) {
    _clock += dt;
    final closeness = max(0.0, 1 - distanceToPlayer / sprintDistance);
    moveAlong(toPlayer, dt, pace: 1 + closeness * 1.5);
  }

  @override
  void onDeath() {
    game.effects
      ..ring(position, blastRadius, Holo.orange, life: 0.35, width: 5)
      ..burst(position, Holo.orange, count: 16, speed: 200);
    if (distanceToPlayer <= blastRadius) {
      player.takeDamage(
        blastDamage,
        pushbackDirection: toPlayer,
        source: displayName,
      );
    }
  }

  @override
  void renderShape(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    drawBody(
      canvas,
      'kamikaze',
      () =>
          Path()..addOval(Rect.fromCircle(center: center, radius: size.x / 2)),
    );
    // Blinks faster the closer it gets.
    final rate = distanceToPlayer < sprintDistance ? 18 : 6;
    final pulse = 0.5 + 0.5 * sin(_clock * rate);
    canvas.drawCircle(
      center,
      size.x / 2 + 3 + pulse * 3,
      _warning..color = Holo.gold.withValues(alpha: 0.2 + 0.5 * pulse),
    );
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Kamikaze',
      description: 'A flying bomb that sprints when it gets close.',
      tip: 'It explodes when shot down too, so do it from a distance.',
      color: Holo.danger,
      spawnWeight: (wave) => wave < 7 ? 0 : 1.2 + wave * 0.1,
    ),
    (player, wave, position, scale) => KamikazeEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
