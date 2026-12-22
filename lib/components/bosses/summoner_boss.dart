import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/base_enemy.dart';
import '../enemies/enemy_guns.dart';
import 'boss.dart';

/// Slow, but calls in a steady stream of helpers: tougher ones below half
/// health, and a ring of kamikazes with its last breath.
class SummonerBoss extends Boss {
  SummonerBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 350 + wave * 55,
         speed: 25 + wave * 0.4,
         lootValue: 42,
         color: Holo.green,
         size: Vector2.all(64) * scale,
         contactDamage: 25,
       );

  static const String ID = 'summoner';
  static const int maxHelpers = 8;
  static const double summonTime = 1;
  static const double warpHealth = 0.3;
  static const List<String> _helpers = [
    'triangle',
    'square',
    'pentagon',
    'scout',
  ];
  static const List<String> _elites = ['tank', 'ranger'];
  static const Shot _bolt = Shot(
    damage: 20,
    speed: 120,
    diameter: 15,
    life: 5,
    color: Holo.green,
  );

  final List<BaseEnemy> _alive = [];
  final Every _fire = Every(2);
  final Every _call = Every(5, firstIn: 2);
  double _summoningLeft = 0;
  bool _hasWarped = false;

  bool get isSummoning => _summoningLeft > 0;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(5);

  @override
  void updateMovement(double dt) {
    _alive.removeWhere((helper) => helper.isDying);
    if (isSummoning) {
      _summoningLeft -= dt;
      return;
    }
    if (!_hasWarped && healthShare <= warpHealth) {
      _hasWarped = true;
      warp(Boss.randomOffset(250, 400));
    }
    moveAlong(toPlayer, dt);
    faceToward(toPlayer);
    if (_fire.tick(dt)) shootSpread(_bolt, toPlayer, 3, pi / 12);
    if (_alive.length < maxHelpers && _call.tick(dt)) _summonHelpers();
  }

  void _summonHelpers() {
    _summoningLeft = summonTime;
    final pool = [..._helpers, if (healthShare <= 0.5) ..._elites];
    final count = min(2 + Boss.random.nextInt(3), maxHelpers - _alive.length);
    for (int i = 0; i < count; i++) {
      final a = clock + i * 2 * pi / count;
      _alive.add(
        summon(
          pool[Boss.random.nextInt(pool.length)],
          position + Vector2(cos(a), sin(a)) * 100,
          scale: 0.75,
          healthShare: 0.75,
        ),
      );
    }
  }

  @override
  void onDeath() {
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3;
      summon('kamikaze', position + Vector2(cos(a), sin(a)) * 90);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    drawBody(canvas, ID, () => Holo.polygonPath(size, 5), strokeWidth: 2);
    final beat = 0.5 + 0.5 * sin(clock * 3);
    Holo.drawShape(
      canvas,
      Holo.ringPath(middle, radius * 0.6, 5, rotation: clock),
      color: Holo.teal,
      scanlines: false,
    );
    Holo.drawOrb(canvas, middle, radius * (0.16 + 0.06 * beat), Holo.green);
    if (isSummoning) {
      final t = 1 - _summoningLeft / summonTime;
      Holo.drawShape(
        canvas,
        Holo.ringPath(middle, radius + 60 * t, 5),
        color: Holo.green.withValues(alpha: 1 - t),
        fillOpacity: 0,
        scanlines: false,
      );
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Summoner',
      title: 'Voice of the Swarm',
      description: 'Calls in helpers, and a ring of Kamikazes as it falls.',
      tip: 'Back away the moment it dies.',
      color: Holo.green,
      waves: [20],
    ),
    (player, wave, position, scale) => SummonerBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
