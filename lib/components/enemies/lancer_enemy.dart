import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'base_enemy.dart';

/// Stalks the player, takes aim with a red line, then dashes along it.
class LancerEnemy extends BaseEnemy {
  LancerEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 55 + wave * 3.5,
         speed: 55 + wave * 1.4,
         lootValue: 3,
         color: Holo.purple,
         size: Vector2.all(30) * scale,
         contactDamage: 20,
       );

  static const String ID = 'lancer';
  static const double engageDistance = 320;
  static const double aimTime = 0.7;
  static const double dashTime = 0.45;
  static const double recoverTime = 1.1;
  static const double dashSpeed = 540;

  final Vector2 _lane = Vector2(0, 1);
  late void Function(double dt) _phase = _approach;
  double _timer = 0;

  bool get isAiming => _phase == _aim;
  bool get isDashing => _phase == _dash;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(4);

  @override
  void updateMovement(double dt) {
    _timer += dt;
    _phase(dt);
  }

  void _enter(void Function(double dt) phase) {
    _phase = phase;
    _timer = 0;
  }

  void _approach(double dt) {
    moveAlong(toPlayer, dt);
    faceToward(toPlayer);
    if (distanceToPlayer <= engageDistance) _enter(_aim);
  }

  void _aim(double dt) {
    _lane.setFrom(toPlayer);
    faceToward(_lane);
    moveAlong(_lane, dt, pace: -0.3);
    if (_timer >= aimTime) _enter(_dash);
  }

  void _dash(double dt) {
    final slow = getEffectiveSpeed() / speed;
    position.addScaled(_lane, dashSpeed * slow * dt);
    if (_timer >= dashTime) _enter(_recover);
  }

  void _recover(double dt) {
    if (_timer >= recoverTime) _enter(_approach);
  }

  @override
  void renderShape(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    if (isAiming) {
      // The nose already points along the lane, so "up" is the dash path.
      final progress = (_timer / aimTime).clamp(0.0, 1.0);
      Holo.drawLine(
        canvas,
        center,
        center - Offset(0, dashSpeed * dashTime * progress),
        color: Holo.danger,
        width: 2,
        opacity: 0.3 + 0.5 * progress,
      );
    }
    final hot = isAiming || isDashing;
    drawBody(
      canvas,
      hot ? 'lancer_hot' : 'lancer',
      () => Path()
        ..moveTo(size.x / 2, 0)
        ..lineTo(size.x * 0.82, size.y * 0.62)
        ..lineTo(size.x / 2, size.y)
        ..lineTo(size.x * 0.18, size.y * 0.62)
        ..close(),
      tint: hot ? Holo.danger : color,
    );
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Lancer',
      description: 'Takes aim with a red line, then dashes along it.',
      tip: 'Step off the line, then hit it while it recovers.',
      color: Holo.purple,
      spawnWeight: (wave) => wave < 10 ? 0 : 1.0 + wave * 0.07,
    ),
    (player, wave, position, scale) => LancerEnemy(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
