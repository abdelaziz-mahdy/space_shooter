import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import 'boss.dart';

/// Charges in straight lines and gets angrier as it loses health: every rage
/// level makes it faster, stronger and bigger.
class BerserkerBoss extends Boss {
  BerserkerBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : _calmSize = 60 * scale,
       super(
         health: 480 + wave * 70,
         speed: 90 + wave * 1.6,
         lootValue: 43,
         color: Holo.danger,
         size: Vector2.all(60) * scale,
         contactDamage: calmDamage,
       );

  static const String ID = 'berserker';
  static const double calmDamage = 30;
  static const double aimTime = 1.2;
  static const double chargeTime = 2;

  /// Health shares at which it gets angrier.
  static const List<double> rageLevels = [0.6, 0.35, 0.15];
  static const Shot _bolt = Shot(damage: 20, speed: 180);

  final double _calmSize;
  int rage = 0;
  bool isCharging = false;
  double _phaseLeft = aimTime;
  final Vector2 _lane = Vector2(0, 1);
  final Every _fire = Every(0.55);

  @override
  Future<void> addHitbox() async => add(
    PolygonHitbox([
      Vector2(size.x / 2, 0),
      Vector2(size.x, size.y * 0.9),
      Vector2(0, size.y * 0.9),
    ]),
  );

  @override
  void takeDamage(
    double damage, {
    bool isCrit = false,
    bool showDamageNumber = true,
  }) {
    super.takeDamage(
      damage,
      isCrit: isCrit,
      showDamageNumber: showDamageNumber,
    );
    while (!isDying &&
        rage < rageLevels.length &&
        healthShare <= rageLevels[rage]) {
      _enrage();
    }
  }

  void _enrage() {
    rage++;
    contactDamage = calmDamage * (1 + 0.35 * rage);
    size = Vector2.all(_calmSize * (1 + 0.15 * rage));
    // The hitbox was built for the old size.
    children.whereType<ShapeHitbox>().toList().forEach(
      (box) => box.removeFromParent(),
    );
    addHitbox();
    game.effects
      ..word(position, 'RAGE!', color: Holo.danger, size: 24)
      ..ring(position, size.x * 2.5, Holo.danger, life: 0.6, width: 7);
    shootRing(_bolt, 8 + rage * 4);
  }

  @override
  void updateMovement(double dt) {
    _phaseLeft -= dt;
    if (isCharging) {
      moveAlong(_lane, dt, pace: 2 + 0.5 * rage);
      if (rage > 0 && _fire.tick(dt)) {
        shoot(_bolt, Vector2(-_lane.y, _lane.x));
        shoot(_bolt, Vector2(_lane.y, -_lane.x));
      }
    } else {
      _lane.setFrom(toPlayer);
      if (_fire.tick(dt)) shootSpread(_bolt, _lane, 3 + rage, pi / 12);
    }
    faceToward(_lane);

    if (_phaseLeft <= 0) {
      isCharging = !isCharging;
      _phaseLeft = (isCharging ? chargeTime : aimTime) / (1 + 0.2 * rage);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    if (!isCharging) {
      final t = (1 - _phaseLeft / aimTime).clamp(0.0, 1.0);
      Holo.drawLine(
        canvas,
        middle,
        middle - Offset(0, 420 * t),
        color: Holo.danger,
        width: 3,
        opacity: 0.2 + 0.5 * t,
      );
    }
    final w = size.x, h = size.y;
    drawBody(
      canvas,
      '${ID}_$rage',
      () => Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w * 0.72, h * 0.5)
        ..lineTo(w, h * 0.9)
        ..lineTo(w / 2, h * 0.7)
        ..lineTo(0, h * 0.9)
        ..lineTo(w * 0.28, h * 0.5)
        ..close(),
      strokeWidth: 2 + rage * 0.6,
    );
    // One burning vent per rage level.
    for (int i = 0; i < rage; i++) {
      Holo.drawOrb(
        canvas,
        middle + Offset((i - (rage - 1) / 2) * 12, h * 0.05),
        4 + sin(clock * 12 + i),
        Holo.orange,
      );
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Berserker',
      title: 'Fury Without End',
      description: 'Charges in straight lines and gets angrier as it is hurt.',
      tip: 'Dodge sideways, never backwards.',
      color: Holo.danger,
      waves: [35],
    ),
    (player, wave, position, scale) => BerserkerBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
