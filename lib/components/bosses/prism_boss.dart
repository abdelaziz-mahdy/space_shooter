import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/base_enemy.dart';
import '../enemies/enemy_guns.dart';
import '../enemies/weaver_enemy.dart';
import 'boss.dart';

/// Circles the player firing turning rings of bolts, with Weavers for company.
/// Speeds up below half health.
class PrismBoss extends Boss {
  PrismBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 600 + wave * 80,
         speed: 40 + wave * 0.6,
         lootValue: 55,
         color: Holo.purple,
         size: Vector2.all(76) * scale,
         contactDamage: 32,
       );

  static const String ID = 'prism_boss';
  static const int maxHelpers = 4;
  static const Shot _bolt = Shot(
    damage: 18,
    speed: 165,
    diameter: 11,
    life: 4,
    color: Holo.purple,
  );

  final List<BaseEnemy> _helpers = [];
  final Every _fire = Every(2.2);
  final Every _call = Every(7);
  double _ring = 0;

  bool get isEnraged => healthShare < 0.5;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(6);

  @override
  void updateMovement(double dt) {
    keepRange(dt, near: 280, far: 380);
    _fire.interval = isEnraged ? 1.3 : 2.2;
    if (_fire.tick(dt)) {
      shootRing(_bolt, isEnraged ? 14 : 10, offset: _ring);
      _ring += 0.4;
    }
    _helpers.removeWhere((helper) => helper.isDying);
    if (_helpers.length < maxHelpers && _call.tick(dt)) {
      for (int i = 0; i < min(2, maxHelpers - _helpers.length); i++) {
        _helpers.add(
          summon(
            WeaverEnemy.ID,
            position + Boss.randomOffset(size.x, size.x * 1.6),
          ),
        );
      }
    }
  }

  @override
  void renderShape(Canvas canvas) {
    final spin = clock * (isEnraged ? 1.6 : 0.9);
    drawReticle(canvas);
    Holo.drawShape(
      canvas,
      Holo.ringPath(middle, radius, 6, rotation: spin),
      color: isEnraged ? Holo.danger : color,
      strokeWidth: 2,
      glow: 8,
      hit: hitFlash,
    );
    Holo.drawShape(
      canvas,
      Holo.ringPath(middle, radius * 0.6, 3, rotation: -spin * 1.3),
      color: Holo.teal,
      scanlines: false,
      hit: hitFlash,
    );
    Holo.drawOrb(
      canvas,
      middle,
      radius * (0.17 + 0.03 * sin(clock * 4)),
      Holo.white,
    );
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Aegis Prism',
      title: 'Light of the Far Side',
      description: 'Fires turning rings of light, faster below half health.',
      tip: 'Follow the gaps. They always turn the same way.',
      color: Holo.purple,
    ),
    (player, wave, position, scale) =>
        PrismBoss(position: position, player: player, wave: wave, scale: scale),
  );
}
