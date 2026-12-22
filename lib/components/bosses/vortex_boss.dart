import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import 'boss.dart';

/// Warps around the player and bursts on arrival. Three warps empty its drive,
/// which leaves it stuck in normal space for a while.
class VortexBoss extends Boss {
  VortexBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 420 + wave * 62,
         speed: 60 + wave * 1.2,
         lootValue: 40,
         color: Holo.teal,
         size: Vector2.all(64) * scale,
         contactDamage: 32,
       );

  static const String ID = 'vortex_boss';
  static const double warpTime = 0.5;
  static const double rechargeTime = 6;
  static const int warpsPerCharge = 3;
  static const Shot _bolt = Shot(damage: 18, speed: 200, color: Holo.teal);

  final Every _warp = Every(4);
  final Every _missile = Every(1.2);
  final Every _trail = Every(0.05);
  double _warpLeft = 0;
  bool _hasJumped = false;
  int _charges = warpsPerCharge;
  double _rechargeLeft = 0;

  bool get isWarping => _warpLeft > 0;
  bool get isRecharging => _rechargeLeft > 0;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(6);

  @override
  double modifyIncomingDamage(double damage) => isWarping ? 0 : damage;

  @override
  void updateMovement(double dt) {
    if (isWarping) return _updateWarp(dt);

    if (isRecharging) {
      _rechargeLeft -= dt;
      if (!isRecharging) _charges = warpsPerCharge;
    } else if (_warp.tick(dt)) {
      _warpLeft = warpTime;
      _hasJumped = false;
      return;
    }

    moveAlong(toPlayer, dt);
    faceToward(toPlayer);
    if (_trail.tick(dt)) {
      game.effects.spark(position, Vector2.zero(), color, life: 0.5, size: 14);
    }
    if (_missile.tick(dt)) shootMissile(toPlayer, damage: 22, speed: 150);
  }

  void _updateWarp(double dt) {
    _warpLeft -= dt;
    if (!_hasJumped && _warpLeft <= warpTime / 2) {
      _hasJumped = true;
      // Never on top of the player, where there would be no time to react.
      warp(Boss.randomOffset(180, 400));
    }
    if (isWarping) return;
    shootRing(_bolt, 8);
    _warp.interval =
        (healthShare < 0.4 ? 0.6 : 1) * (3 + Boss.random.nextDouble() * 2);
    if (--_charges == 0) _rechargeLeft = rechargeTime;
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    final shrink = isWarping
        ? (2 * _warpLeft / warpTime - 1).abs().clamp(0.05, 1.0)
        : 1.0;
    canvas
      ..save()
      ..translate(middle.dx, middle.dy)
      ..scale(shrink)
      ..rotate(clock * (isWarping ? 14 : 0.8))
      ..translate(-middle.dx, -middle.dy);
    drawBody(
      canvas,
      ID,
      () => Path()
        ..addPath(Holo.polygonPath(size, 3), Offset.zero)
        ..addPath(Holo.polygonPath(size, 3, rotation: pi / 2), Offset.zero),
      strokeWidth: 2,
    );
    canvas.restore();
    if (isRecharging) {
      drawTimer(canvas, 1 - _rechargeLeft / rechargeTime, Holo.gold);
    } else {
      for (int i = 0; i < _charges; i++) {
        Holo.drawOrb(
          canvas,
          middle + Offset((i - (_charges - 1) / 2) * 9, 0),
          3,
          Holo.white,
        );
      }
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Vortex',
      title: 'The Shifting Star',
      description: 'Warps around you and bursts wherever it lands.',
      tip: 'After three warps its drive recharges. Unload everything then.',
      color: Holo.teal,
      waves: [25],
    ),
    (player, wave, position, scale) => VortexBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
