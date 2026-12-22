import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../config/balance_config.dart';
import '../rendering/holographic.dart';
import '../utils/targeting_system.dart';
import 'base_rendered_component.dart';
import 'blast_effect.dart';
import 'bullet.dart';
import 'enemies/base_enemy.dart';

/// Mine that is thrown to a spot, arms itself, creeps toward enemies and blows
/// up when one is close or its fuse runs out.
class NovaMine extends BaseRenderedComponent {
  NovaMine({
    required Vector2 from,
    required Vector2 to,
    required this.damage,
    required double diameter,
    required this.blastRadius,
    required this.triggerRadius,
    required this.creep,
    required this.shards,
    required this.freezes,
    required this.crit,
  }) : _from = from.clone(),
       _to = to.clone(),
       super(position: from.clone(), size: Vector2.all(diameter)) {
    anchor = Anchor.center;
  }

  static const double throwTime = 0.35;
  static const double armTime = 0.6; // The throw included
  static const double fuse = 4;

  /// Share of the direct damage dealt to everything else in the blast.
  static const double blastDamage = 0.7;
  static const double _shardDamage = 0.35;
  static const double _shardSpeed = 380;
  static const double _creepRange = 170;
  static const double _spin = 1.6;
  static const int _spikes = 8;

  final Vector2 _from;
  final Vector2 _to;
  final double damage;
  final double blastRadius;
  final double triggerRadius;
  final double creep;

  /// Small shots the blast throws in all directions.
  final int shards;
  final bool freezes;
  final bool crit;

  double _age = 0;
  bool isSpent = false;

  bool get isArmed => _age >= armTime;

  @override
  double get cullMargin => blastRadius;

  @override
  void update(double dt) {
    super.update(dt);
    if (isSpent) return;
    _age += dt;
    angle += _spin * dt;
    if (_age < throwTime) {
      final eased = 1 - pow(1 - _age / throwTime, 3).toDouble();
      position.setFrom(_from + (_to - _from) * eased);
    }
    if (!isArmed) return;

    final near = TargetingSystem.findEnemiesInRadius(
      game: game,
      center: position,
      radius: triggerRadius,
    );
    if (near.isNotEmpty) return detonate(near.first);
    if (_age >= fuse) return detonate();
    final target = TargetingSystem.findNearestEnemy(
      game: game,
      fromPosition: position,
      maxRange: _creepRange,
    );
    if (target != null) position.moveToTarget(target.position, creep * dt);
  }

  /// Blow up, with the full hit on [closest]. Safe to call more than once.
  void detonate([BaseEnemy? closest]) {
    if (isSpent) return;
    isSpent = true;
    game.audioManager.playHit();
    game.world.add(BlastEffect(position, blastRadius, Holo.gold, life: 0.45));
    game.effects.burst(position, Holo.gold, count: 14, speed: 320, size: 6);
    if (freezes) _freezeAround();
    if (closest != null) Combat.strike(game, closest, damage, crit: crit);
    Combat.explode(
      game,
      position,
      blastRadius,
      damage * blastDamage,
      except: closest,
      crit: crit,
      color: Holo.gold,
    );
    _throwShards();
    // Last: a mine can go off before it is mounted, and loses the game with it.
    removeFromParent();
  }

  void _freezeAround() {
    const ice = Color(0xFF9BE8FF);
    game.effects.ring(position, blastRadius * 1.15, ice, width: 6);
    for (final enemy in TargetingSystem.findEnemiesInRadius(
      game: game,
      center: position,
      radius: blastRadius,
    )) {
      enemy.applyFreeze(BalanceConfig.freezeDuration);
    }
  }

  void _throwShards() {
    for (int i = 0; i < shards; i++) {
      final turn = angle + i * 2 * pi / shards;
      game.world.add(
        Bullet(
          position: position.clone(),
          direction: Vector2(cos(turn), sin(turn)),
          damage: damage * _shardDamage,
          speed: _shardSpeed,
          crit: crit,
        ),
      );
    }
  }

  @override
  void renderShape(Canvas canvas) {
    Holo.sprite(canvas, 'nova_mine', size.x, size.y, _paintMine);
    if (!isArmed) return;
    // The core blinks faster as the fuse burns down.
    final heat = _age / fuse;
    final blink = 0.5 + 0.5 * sin(_age * (8 + 22 * heat * heat));
    Holo.drawOrb(
      canvas,
      Offset(size.x / 2, size.y / 2),
      size.x * (0.16 + 0.1 * blink),
      Holo.gold,
    );
    _renderTriggerRing(canvas, blink);
  }

  void _renderTriggerRing(Canvas canvas, double blink) {
    final ring = triggerRadius;
    canvas
      ..save()
      ..translate(size.x / 2 - ring, size.y / 2 - ring);
    Holo.sprite(canvas, 'mine_trigger', ring * 2, ring * 2, (c) {
      final bounds = Rect.fromCircle(center: Offset(ring, ring), radius: ring);
      final dashes = Path();
      const count = 12;
      for (int i = 0; i < count; i++) {
        dashes.addArc(bounds, i * 2 * pi / count, pi / count);
      }
      Holo.drawShape(
        c,
        dashes,
        color: Holo.gold,
        strokeWidth: 1,
        glow: 3,
        fillOpacity: 0,
        scanlines: false,
      );
    }, opacity: 0.3 + 0.5 * blink);
    canvas.restore();
  }

  /// A spiked ball: easy to tell from a round XP orb.
  void _paintMine(Canvas canvas) {
    final middle = Offset(size.x / 2, size.y / 2);
    final radius = size.x / 2;
    Holo.drawShape(
      canvas,
      Holo.starPath(middle, radius * 1.15, radius * 0.7, _spikes),
      color: Holo.blue,
      strokeWidth: 1.8,
      fillOpacity: 0.6,
      scanlines: false,
    );
    Holo.drawCircle(
      canvas,
      middle,
      radius * 0.5,
      color: Holo.white,
      strokeWidth: 1.2,
      glow: 2,
      fillOpacity: 0.15,
      scanlines: false,
    );
  }
}
