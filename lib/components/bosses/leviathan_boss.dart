import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/base_enemy.dart';
import '../enemies/enemy_guns.dart';
import '../enemies/enemy_part.dart';
import 'boss.dart';

/// Armoured serpent that swims in long curves through the player's area. Only
/// the glowing tail can be hurt; each lost tail takes its share of the boss's
/// health. Once the body is short the armour is gone and it turns furious.
class LeviathanBoss extends Boss with _Plated {
  LeviathanBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 400 + wave * 58,
         speed: 92 + wave * 0.8,
         lootValue: 42,
         color: Holo.teal,
         size: Vector2.all(78) * scale,
         contactDamage: 35,
       );

  static const String ID = 'leviathan_boss';
  static const int segmentCount = 10;

  /// It turns furious with this many segments left.
  static const int shortBody = 3;

  /// Share of the boss's health that sits in each segment.
  static const double segmentHealth = 0.06;
  static const double armour = 0.15;
  static const double _breathWarning = 0.6;
  static const Shot _breath = Shot(damage: 18, speed: 190, color: Holo.danger);

  final List<_Segment> _body = [];
  late final _Trail _trail;
  late double _course = atan2(toPlayer.y, toPlayer.x);
  final Every _breathe = Every(2.4);
  final Every _newGoal = Every(5, firstIn: 0);
  final Vector2 _goal = Vector2.zero();
  double _side = Boss.random.nextDouble() * 2 * pi;

  int get segmentsLeft => _body.length;

  /// Outside a fight, as in the codex, it has no body yet and is calm.
  bool get isFurious => isMounted && _body.length <= shortBody;

  /// Distance between two segments along the body.
  double get _spacing => size.x * 0.48;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void onMount() {
    super.onMount();
    _trail = _Trail(position, -toPlayer, _spacing * (segmentCount + 1));
    for (int i = 0; i < segmentCount; i++) {
      final segment = _Segment(this, i);
      _body.add(segment);
      game.world.add(segment);
    }
  }

  /// Guns aim at the tail until the head is worth shooting.
  @override
  bool get isTargetable => isFurious;

  @override
  double modifyIncomingDamage(double damage) =>
      isFurious ? damage : damage * armour;

  void _loseSegment(_Segment segment) {
    if (isDying) return;
    final wasFurious = isFurious;
    _body.remove(segment);
    health -= segment.maxHealth;
    if (health <= 0) return die();
    if (isFurious && !wasFurious) {
      game.effects
        ..word(position, 'FURIOUS', color: Holo.danger, size: 24)
        ..ring(position, size.x * 3, Holo.danger, life: 0.7, width: 5);
      _breathe.reset();
    }
  }

  // === Swimming ===

  @override
  void updateMovement(double dt) {
    if (_newGoal.tick(dt) || position.distanceTo(_target) < size.x) {
      _pickGoal();
    }
    final way = _target - position;
    final turn = (atan2(way.y, way.x) - _course + pi) % (2 * pi) - pi;
    final limit = (isFurious ? 2.2 : 1.3) * tempo * dt;
    _course += turn.clamp(-limit, limit);

    final heading = _course + 0.4 * sin(clock * 2.4);
    final direction = Vector2(cos(heading), sin(heading));
    final isFar = distanceToPlayer > game.size.length * 0.7;
    moveAlong(direction, dt, pace: isFar ? 2.5 : (isFurious ? 1.65 : 1));
    faceToward(direction);
    _trail.follow(position);

    if (isFurious && _breathe.tick(dt)) {
      shootSpread(_breath, toPlayer, 3, 0.28);
    }
  }

  Vector2 get _target => player.position + _goal;

  /// A point on the other side of the player, so the way there leads past it.
  void _pickGoal() {
    _newGoal.reset();
    _side += pi * (0.65 + Boss.random.nextDouble() * 0.5);
    _goal.setValues(
      cos(_side) * min(330, game.size.x * 0.4),
      sin(_side) * min(330, game.size.y * 0.38),
    );
  }

  // === Drawing ===

  @override
  void renderShape(Canvas canvas) {
    final w = size.x;
    final eye = isFurious ? Holo.danger : Holo.gold;
    drawReticle(canvas, tint: isFurious ? Holo.danger : color);
    if (isFurious) {
      // Fast now, so show where it is about to be.
      Holo.drawLine(
        canvas,
        Offset(w / 2, 0),
        Offset(w / 2, -w * 1.8),
        color: Holo.danger,
        width: 1.5,
        opacity: 0.6 + 0.25 * sin(clock * 12),
      );
    }
    _drawPlate(
      canvas,
      isFurious ? 'leviathan_furious' : ID,
      () => _skull(w),
      tint: isFurious ? Holo.danger : color,
      strokeWidth: 2.2,
    );
    Holo.sprite(canvas, 'leviathan_ridges', w, w, _paintRidges);
    for (final side in [-1, 1]) {
      Holo.drawOrb(canvas, Offset(w * (0.5 + side * 0.17), w * 0.4), 3.5, eye);
    }
    final left = (1 - _breathe.progress) * _breathe.interval;
    if (isFurious && left < _breathWarning) {
      final charge = 1 - left / _breathWarning;
      Holo.drawOrb(canvas, Offset(w / 2, 0), w * 0.14 * charge, Holo.danger);
    }
  }

  /// Seen from above, nose up: snout, cheeks and two horns swept back.
  static Path _skull(double w) {
    final path = Path()..moveTo(w * 0.42, 0);
    path
      ..lineTo(w * 0.58, 0)
      ..quadraticBezierTo(w * 0.72, w * 0.16, w * 0.74, w * 0.36)
      ..quadraticBezierTo(w * 0.98, w * 0.5, w * 1.04, w * 1.08)
      ..quadraticBezierTo(w * 0.86, w * 0.76, w * 0.72, w * 0.74)
      ..lineTo(w * 0.62, w * 0.96)
      ..lineTo(w * 0.38, w * 0.96)
      ..lineTo(w * 0.28, w * 0.74)
      ..quadraticBezierTo(w * 0.14, w * 0.76, w * -0.04, w * 1.08)
      ..quadraticBezierTo(w * 0.02, w * 0.5, w * 0.26, w * 0.36)
      ..quadraticBezierTo(w * 0.28, w * 0.16, w * 0.42, 0)
      ..close();
    return path;
  }

  void _paintRidges(Canvas canvas) {
    final w = size.x;
    final ridge = Path()
      ..moveTo(w * 0.5, w * 0.12)
      ..lineTo(w * 0.57, w * 0.5)
      ..lineTo(w * 0.5, w * 0.86)
      ..lineTo(w * 0.43, w * 0.5)
      ..close();
    Holo.drawShape(
      canvas,
      ridge,
      color: Holo.white,
      strokeWidth: 1.2,
      fillOpacity: 0.25,
      scanlines: false,
    );
    final brows = Path();
    for (final side in [-1, 1]) {
      brows
        ..moveTo(w * (0.5 + side * 0.08), w * 0.36)
        ..lineTo(w * (0.5 + side * 0.25), w * 0.28);
    }
    Holo.drawShape(canvas, brows, color: Holo.white, fillOpacity: 0);
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Leviathan',
      title: 'Serpent of the Deep Dark',
      description: 'A long space snake with armour everywhere but its tail.',
      tip: 'Shoot the glowing tail bit by bit. A short snake is a fast snake!',
      color: Holo.teal,
      waves: [20],
    ),
    (player, wave, position, scale) => LeviathanBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}

/// Body on a dark backing, so overlapping pieces cover each other.
mixin _Plated on BaseEnemy {
  void _drawPlate(
    Canvas canvas,
    String key,
    Path Function() path, {
    required Color tint,
    required double strokeWidth,
  }) {
    Holo.sprite(canvas, '${key}_backing', size.x, size.y, (c) {
      c.drawPath(path(), Paint()..color = Holo.bg);
    });
    drawBody(canvas, key, path, tint: tint, strokeWidth: strokeWidth);
  }
}

/// One piece of the body. Armoured until it is the last one left.
class _Segment extends EnemyPart with EnemyGuns, _Plated {
  _Segment(this._leviathan, this._index)
    : super(
        owner: _leviathan,
        position: _leviathan.position.clone(),
        health: _leviathan.maxHealth * LeviathanBoss.segmentHealth,
        color: Holo.teal,
        size: Vector2.all(_leviathan.size.x * (0.68 - _index * 0.026)),
        contactDamage: 18,
      ) {
    // Each piece slides under the one before it, all of them under the head.
    priority = -1 - _index;
  }

  static const double _aimTime = 0.7;
  static const Shot _spine = Shot(damage: 16, speed: 150, color: Holo.teal);

  final LeviathanBoss _leviathan;
  final int _index;

  /// Volleys run down the body from head to tail.
  late final Every _fire = Every(3.4, firstIn: 2 + _index * 0.2);

  bool get isTail => _leviathan._body.lastOrNull == this;
  bool get _hasGuns => _index % 3 == 1;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  bool get isTargetable => isTail;

  @override
  bool get diesOnContact => false;

  @override
  double modifyIncomingDamage(double damage) => isTail ? damage : 0;

  /// Freezing the tail slows the whole snake.
  @override
  void applyFreeze(double duration) {
    super.applyFreeze(duration);
    _leviathan.applyFreeze(duration);
  }

  @override
  void onDeath() => _leviathan._loseSegment(this);

  @override
  void updateMovement(double dt) {
    final behind = _leviathan._spacing * (_index + 1);
    _leviathan._trail.read(behind, position);
    final ahead = Vector2.zero();
    _leviathan._trail.read(behind - size.x * 0.4, ahead);
    final direction = ahead - position;
    faceToward(direction);

    if (_hasGuns && _fire.tick(dt)) {
      direction.normalize();
      final side = Vector2(-direction.y, direction.x);
      shoot(_spine, side);
      shoot(_spine, -side);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    final w = size.x;
    if (isTail) {
      final pulse = 0.5 + 0.5 * sin(_leviathan.clock * 6);
      _drawPlate(
        canvas,
        'leviathan_tail',
        () => _fluke(w),
        tint: Holo.gold,
        strokeWidth: 2.2,
      );
      Holo.drawOrb(
        canvas,
        Offset(w / 2, w * 0.42),
        w * (0.16 + 0.07 * pulse),
        Holo.gold,
      );
    } else {
      final isFurious = _leviathan.isFurious;
      _drawPlate(
        canvas,
        isFurious ? 'leviathan_plate_furious' : 'leviathan_plate',
        () => _plate(w),
        tint: isFurious ? Holo.danger : color,
        strokeWidth: 1.8,
      );
      Holo.sprite(canvas, 'leviathan_spine', w, w, _paintSpine);
    }
    final left = (1 - _fire.progress) * _fire.interval;
    if (_hasGuns && left < _aimTime) {
      final charge = 1 - left / _aimTime;
      for (final x in [0.0, w]) {
        Holo.drawOrb(canvas, Offset(x, w * 0.55), 5 * charge, Holo.danger);
      }
    }
  }

  /// Arrow-shaped plate with a fin on each side.
  static Path _plate(double w) => Path()
    ..moveTo(w * 0.5, w * -0.04)
    ..quadraticBezierTo(w * 0.82, w * 0.04, w * 0.86, w * 0.36)
    ..lineTo(w * 1.16, w * 0.86)
    ..lineTo(w * 0.8, w * 0.72)
    ..lineTo(w * 0.5, w * 1.02)
    ..lineTo(w * 0.2, w * 0.72)
    ..lineTo(w * -0.16, w * 0.86)
    ..lineTo(w * 0.14, w * 0.36)
    ..quadraticBezierTo(w * 0.18, w * 0.04, w * 0.5, w * -0.04)
    ..close();

  void _paintSpine(Canvas canvas) => Holo.drawShape(
    canvas,
    Holo.ringPath(
      Offset(size.x / 2, size.x * 0.44),
      size.x * 0.13,
      4,
      radiusY: size.x * 0.3,
    ),
    color: Holo.white,
    strokeWidth: 1.2,
    fillOpacity: 0.3,
    scanlines: false,
  );

  /// The soft end: a round body with a forked fin.
  static Path _fluke(double w) => Path()
    ..moveTo(w * 0.5, w * -0.04)
    ..quadraticBezierTo(w * 0.94, w * 0.1, w * 0.8, w * 0.6)
    ..quadraticBezierTo(w * 0.68, w * 0.84, w * 0.6, w * 0.96)
    ..quadraticBezierTo(w * 0.84, w * 1.0, w * 1.06, w * 1.36)
    ..quadraticBezierTo(w * 0.72, w * 1.18, w * 0.5, w * 1.16)
    ..quadraticBezierTo(w * 0.28, w * 1.18, w * -0.06, w * 1.36)
    ..quadraticBezierTo(w * 0.16, w * 1.0, w * 0.4, w * 0.96)
    ..quadraticBezierTo(w * 0.32, w * 0.84, w * 0.2, w * 0.6)
    ..quadraticBezierTo(w * 0.06, w * 0.1, w * 0.5, w * -0.04)
    ..close();
}

/// The way the head has come, as evenly spaced points, so that every segment
/// follows it exactly.
class _Trail {
  _Trail(Vector2 head, Vector2 back, double length)
    : _points = List.generate(
        (length / _step).ceil() + 2,
        (i) => head + back * (i * _step),
      );

  static const double _step = 6;

  /// Used in a circle, so nothing is allocated while swimming.
  final List<Vector2> _points;
  int _newest = 0;

  /// How far the head is past the newest point.
  double _ahead = 0;

  void follow(Vector2 head) {
    while (true) {
      final last = _points[_newest];
      _ahead = head.distanceTo(last);
      if (_ahead < _step) return;
      _newest = (_newest - 1) % _points.length;
      _points[_newest]
        ..setFrom(head)
        ..sub(last)
        ..scale(_step / _ahead)
        ..add(last);
    }
  }

  /// Put the point [behind] pixels behind the head into [out].
  void read(double behind, Vector2 out) {
    final steps = max(0.0, (behind - _ahead) / _step);
    final whole = min(steps.floor(), _points.length - 2);
    final from = _points[(_newest + whole) % _points.length];
    final to = _points[(_newest + whole + 1) % _points.length];
    out
      ..setFrom(to)
      ..sub(from)
      ..scale(min(1, steps - whole))
      ..add(from);
  }
}
