import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import 'boss.dart';

/// Three shield layers absorb everything until they are broken, and grow back
/// when the player stops shooting. Circles the player and dashes now and then.
class ShielderBoss extends Boss {
  ShielderBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 500 + wave * 75,
         speed: 48 + wave * 0.5,
         lootValue: 40,
         color: Holo.blue,
         size: Vector2.all(64) * scale,
         contactDamage: 35,
       );

  static const String ID = 'shielder_boss';
  static const int maxLayers = 3;
  static const double layerHealth = 100;
  static const double regrowDelay = 5;
  static const double dashSpeed = 200;
  static const double dashTime = 0.8;
  static const Shot _bolt = Shot(
    damage: 20,
    speed: 150,
    diameter: 12,
    color: Holo.blue,
  );

  int layers = maxLayers;
  double _layerHealth = layerHealth;
  double _shieldFlash = 0;
  double _sinceHit = 0;
  double _dashLeft = 0;
  final Vector2 _dashLane = Vector2.zero();

  final Every _regrow = Every(8);
  final Every _dash = Every(5);
  final Every _fire = Every(1.5);

  bool get hasShield => layers > 0;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(12);

  @override
  double modifyIncomingDamage(double damage) {
    _sinceHit = 0;
    _regrow.reset();
    if (!hasShield) return damage;
    _shieldFlash = 1;
    _layerHealth -= damage;
    if (_layerHealth <= 0) {
      layers--;
      _layerHealth = layerHealth;
      game.effects
        ..ring(position, size.x * 1.6, Holo.teal, width: 5)
        ..burst(position, Holo.teal, count: 20, speed: 240);
      if (!hasShield) {
        _fire.interval = 0.8;
        game.effects.word(position, 'SHIELD DOWN', color: Holo.gold, size: 20);
      }
    }
    return 0;
  }

  @override
  void updateMovement(double dt) {
    _shieldFlash = max(0, _shieldFlash - dt * 5);
    _sinceHit += dt;
    if (layers < maxLayers && _sinceHit >= regrowDelay && _regrow.tick(dt)) {
      layers++;
      _fire.interval = 1.5;
    }

    if (_dashLeft > 0) {
      _dashLeft -= dt;
      position.addScaled(
        _dashLane,
        dashSpeed * getEffectiveSpeed() / speed * dt,
      );
    } else {
      keepRange(dt, near: 300, far: 400);
      if (_dash.tick(dt)) {
        _dashLeft = dashTime;
        _dashLane.setFrom(toPlayer);
      }
    }
    faceToward(toPlayer);

    if (_fire.tick(dt)) {
      shootRing(_bolt, 8, offset: atan2(toPlayer.y, toPlayer.x));
    }
  }

  @override
  double get drawnRadius => radius + 40;

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    drawBody(canvas, ID, () => Holo.polygonPath(size, 12), strokeWidth: 2);
    Holo.drawCircle(
      canvas,
      middle,
      radius * 0.35,
      color: hasShield ? Holo.teal : Holo.danger,
      fillOpacity: 0.4,
    );
    for (int i = 0; i < layers; i++) {
      final outermost = i == layers - 1;
      Holo.drawShape(
        canvas,
        Holo.ringPath(
          middle,
          radius + 12 + i * 9,
          6,
          rotation: clock * (i.isEven ? 1.2 : -1.2),
        ),
        color: Holo.teal.withValues(
          alpha: outermost ? 0.35 + 0.65 * _layerHealth / layerHealth : 1,
        ),
        strokeWidth: 2.5,
        fillOpacity: outermost ? 0.05 + 0.25 * _shieldFlash : 0,
        scanlines: false,
      );
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Shielder',
      title: 'Warden of the Rim',
      description: 'Hides behind three shield layers that soak up every hit.',
      tip: 'Never stop shooting. Shields grow back when you do.',
      color: Holo.blue,
      waves: [5],
    ),
    (player, wave, position, scale) => ShielderBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
