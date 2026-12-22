import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import '../enemies/enemy_part.dart';
import 'boss.dart';

/// Cannot be hurt while any of its three heads lives. With all of them gone it
/// is open to attack for a while, then the heads grow back one by one.
class HydraBoss extends Boss {
  HydraBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 300 + wave * 50,
         speed: 42 + wave * 0.8,
         lootValue: 50,
         color: Holo.purple,
         size: Vector2.all(76) * scale,
         contactDamage: 35,
       );

  static const String ID = 'hydra_boss';
  static const int headCount = 3;
  static const double openTime = 15;
  static const double regrownHealth = 0.75;

  /// Heads by slot; a missing head is null.
  final List<_HydraHead?> _heads = List.filled(headCount, null);
  final Every _regrow = Every(5);
  double _openLeft = 0;

  bool get isOpen => _openLeft > 0;
  int get headsAlive => _heads.where((head) => head != null).length;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(6);

  @override
  void onMount() {
    super.onMount();
    for (int slot = 0; slot < headCount; slot++) {
      _grow(slot, 1);
    }
  }

  void _grow(int slot, double healthShare) =>
      game.world.add(_heads[slot] = _HydraHead(this, slot, healthShare));

  void _loseHead(int slot) {
    _heads[slot] = null;
    if (headsAlive > 0) return;
    _openLeft = openTime;
    game.effects.word(position, 'EXPOSED', color: Holo.gold, size: 22);
  }

  @override
  bool get isTargetable => headsAlive == 0;

  @override
  double modifyIncomingDamage(double damage) => headsAlive > 0 ? 0 : damage;

  @override
  void updateMovement(double dt) {
    if (isOpen) {
      _openLeft -= dt;
    } else {
      final missing = _heads.indexOf(null);
      if (missing >= 0 && _regrow.tick(dt)) _grow(missing, regrownHealth);
    }
    moveAlong(toPlayer, dt);
    faceToward(toPlayer);
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    // Necks. The canvas is turned with the hull, the heads are in the world.
    for (final head in _heads) {
      if (head == null) continue;
      final to = (head.position - position)..rotate(-angle);
      Holo.drawLine(
        canvas,
        middle,
        middle + Offset(to.x, to.y),
        color: Holo.purple,
        width: 3,
        opacity: 0.35,
      );
    }
    drawBody(
      canvas,
      isOpen ? 'hydra_open' : ID,
      () => Holo.polygonPath(size, 6),
      tint: isOpen ? Holo.danger : color,
      strokeWidth: 2.2,
    );
    Holo.drawOrb(
      canvas,
      middle,
      radius * (isOpen ? 0.3 : 0.16),
      isOpen ? Holo.danger : Holo.purple,
    );
    if (isOpen) drawTimer(canvas, _openLeft / openTime, Holo.gold);
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Hydra',
      title: 'Three Heads, One Heart',
      description: 'Its heart cannot be hurt while any head is alive.',
      tip: 'Take out all three heads quickly, then hit the heart.',
      color: Holo.purple,
      waves: [45],
    ),
    (player, wave, position, scale) =>
        HydraBoss(position: position, player: player, wave: wave, scale: scale),
  );
}

/// Orbiting head; fires at the player on its own.
class _HydraHead extends EnemyPart with EnemyGuns {
  _HydraHead(this._hydra, this._slot, double healthShare)
    : super(
        owner: _hydra,
        position: _hydra.position.clone(),
        health: (150 + _hydra.wave * 25) * healthShare,
        color: Holo.purple,
        size: Vector2.all(_hydra.size.x * 0.5),
        contactDamage: 25,
      );

  static const Shot _bolt = Shot(
    damage: 18,
    speed: 160,
    life: 4,
    color: Holo.purple,
  );

  final HydraBoss _hydra;
  final int _slot;
  double _reach = 0;
  late final Every _fire = Every(1.4, firstIn: 0.8 + _slot * 0.45);

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void onDeath() => _hydra._loseHead(_slot);

  @override
  void updateMovement(double dt) {
    _reach = min(1, _reach + dt * 1.5);
    final turn = _hydra.clock;
    final a = _slot * 2 * pi / HydraBoss.headCount + turn;
    final distance = _hydra.size.x * (2.1 + 0.6 * sin(turn * 2)) * _reach;
    position
      ..setValues(cos(a), sin(a))
      ..scale(distance)
      ..add(_hydra.position);
    faceToward(toPlayer);
    if (_fire.tick(dt)) shoot(_bolt, toPlayer);
  }

  @override
  void renderShape(Canvas canvas) {
    final w = size.x, h = size.y;
    drawBody(
      canvas,
      'hydra_head',
      () => Path()
        ..moveTo(w * 0.5, 0)
        ..lineTo(w, h * 0.55)
        ..lineTo(w * 0.72, h)
        ..lineTo(w * 0.28, h)
        ..lineTo(0, h * 0.55)
        ..close(),
      strokeWidth: 2,
    );
    Holo.drawOrb(
      canvas,
      Offset(w * 0.5, h * 0.45),
      3 + 2 * _fire.progress,
      Holo.danger,
    );
  }
}
