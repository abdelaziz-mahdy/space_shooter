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

/// Clock whose two hands grow into long sweeping beams. Between sweeps it
/// lights up the hour marks and fires them. The hands sometimes run backwards,
/// and once, at half health, it turns back time for itself.
class TimekeeperBoss extends Boss with BossPhases {
  TimekeeperBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 520 + wave * 70,
         speed: 36 + wave * 0.4,
         lootValue: 48,
         color: Holo.white,
         size: Vector2.all(104) * scale,
         contactDamage: 34,
       );

  static const String ID = 'timekeeper_boss';
  static const double restTime = 3.6;
  static const double warmUpTime = 1.3;
  static const double sweepTime = 7.5;
  static const double reverseWarning = 1;
  static const double rewindTime = 1;

  /// Roughly how far back in time it jumps, and the health that gives back.
  static const double rewindSeconds = 4;
  static const double rewindHeal = 0.15;

  static const double _beamDamage = 21;
  static const double _swingTime = 0.6;
  static const double _markTime = 1.4;
  static const double _snapshotGap = 0.1;
  static const Shot _hour = Shot(damage: 18, speed: 175, color: Holo.gold);

  final _Hand _hourHand = _Hand(pace: 0.17, width: 11, color: Holo.gold);
  final _Hand _minuteHand = _Hand(pace: 0.42, width: 7, color: Holo.danger);
  late final List<_Hand> _hands = [_hourHand, _minuteHand];

  /// Where it was, oldest first, one entry per [_snapshotGap].
  final List<Vector2> _past = [];
  final Every _snapshot = Every(_snapshotGap, firstIn: 0);
  int _sweeps = 0;

  /// 1 clockwise, -1 backwards, in between while the hands turn around.
  double _flow = 1;
  double _direction = 1;
  bool _hasFired = false;
  bool _hasReversed = false;
  bool hasRewound = false;

  bool get isSweeping => isIn(_sweep);
  bool get isWarmingUp => isIn(_warmUp);
  bool get isRewinding => isIn(_rewind);

  /// Every second sweep changes direction halfway.
  bool get _isReversing =>
      isSweeping &&
      _sweeps.isEven &&
      phaseTime >= sweepTime * 0.4 &&
      phaseTime < sweepTime * 0.4 + reverseWarning;

  @override
  double get cullMargin => game.size.length;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  double modifyIncomingDamage(double damage) => isRewinding ? 0 : damage;

  double _reachOf(_Hand hand) => hand == _minuteHand
      ? max(game.size.x, game.size.y) * 0.62
      : min(game.size.x, game.size.y) * 0.5;

  @override
  void updateMovement(double dt) {
    if (!hasRewound && healthShare <= 0.5) {
      hasRewound = true;
      game.effects
        ..word(position, 'REWIND', color: Holo.teal, size: 28, life: 1.6)
        ..ring(position, size.x * 1.6, Holo.teal, life: 0.6, width: 5);
      enter(_rewind);
    }
    super.updateMovement(dt);
    if (isRewinding) return;

    final shortest = min(game.size.x, game.size.y);
    keepRange(
      dt,
      near: shortest * 0.3,
      far: shortest * 0.42,
      strafe: isSweeping ? 0.3 : 0.7,
    );
    if (_snapshot.tick(dt)) {
      _past.add(position.clone());
      if (_past.length > rewindSeconds / _snapshotGap) _past.removeAt(0);
    }
  }

  // === Phases ===

  /// Rest: the hands are short and harmless while the hour marks light up.
  @override
  void firstPhase(double dt) {
    _turnHands(dt, 0.6);
    if (!_hasFired && phaseTime >= _markTime + 0.8) {
      _hasFired = true;
      _fireHours();
    }
    if (phaseTime < restTime - _swingTime) return;

    // One hand on each side of the player, never on top of it.
    final toShip = atan2(toPlayer.y, toPlayer.x);
    _hourHand.swingTo(toShip + pi / 2, dt);
    _minuteHand.swingTo(toShip - pi / 2, dt);
    if (phaseTime < restTime) return;
    enter(_warmUp);
  }

  void _warmUp(double dt) {
    if (phaseTime < warmUpTime) return;
    _sweeps++;
    _hasReversed = false;
    enter(_sweep);
  }

  void _sweep(double dt) {
    if (_isReversing) {
      if (!_hasReversed) {
        _hasReversed = true;
        _direction = -_direction;
        game.effects.word(position, 'REVERSE', color: Holo.gold, size: 24);
      }
      // Slow to a stop during the warning, then run the other way.
      final passed = phaseTime.remap(sweepTime * 0.4, reverseWarning);
      _flow = -_direction * (1 - passed);
    } else {
      final step = 3 * dt;
      _flow += (_direction - _flow).clamp(-step, step);
    }
    _turnHands(dt, hasRewound ? 1.25 : 1);
    for (final hand in _hands) {
      if (_touchesPlayer(hand)) {
        player.takeDamage(_beamDamage, source: displayName);
      }
    }
    if (phaseTime < sweepTime) return;
    _flow = _direction;
    _hasFired = false;
    enter(firstPhase);
  }

  void _rewind(double dt) {
    if (phaseTime < rewindTime) {
      if (_past.isNotEmpty) position.setFrom(_past[_pastIndex]);
      for (final hand in _hands) {
        hand.angle -= 14 * dt;
      }
      return;
    }
    if (_past.isNotEmpty) position.setFrom(_past.first);
    _past.clear();
    _flow = _direction;
    health = min(maxHealth, health + maxHealth * rewindHeal);
    game.effects
      ..ring(position, size.x * 1.8, Holo.teal, life: 0.6, width: 5)
      ..burst(position, Holo.teal, count: 24, speed: 240);
    _hasFired = false;
    enter(firstPhase);
  }

  /// Runs from the newest entry to the oldest while rewinding.
  int get _pastIndex {
    final left = 1 - (phaseTime / rewindTime).clamp(0.0, 1.0);
    return ((_past.length - 1) * left).round();
  }

  void _turnHands(double dt, double pace) {
    for (final hand in _hands) {
      hand.angle += hand.pace * pace * _flow * tempo * dt;
    }
  }

  void _fireHours() {
    for (int hour = 0; hour < 12; hour++) {
      final mark = _markAt(hour);
      shoot(
        _hour,
        Vector2(mark.dx, mark.dy),
        from: position + Vector2(mark.dx, mark.dy),
        pace: hour.isEven ? 1 : 0.72,
      );
    }
  }

  /// Spot of an hour mark, seen from the middle of the clock.
  Offset _markAt(int hour) =>
      Offset.fromDirection(hour * pi / 6 - pi / 2, radius * 1.2 + 22);

  bool _touchesPlayer(_Hand hand) {
    final way = player.position - position;
    final along = way.x * cos(hand.angle) + way.y * sin(hand.angle);
    final aside = way.y * cos(hand.angle) - way.x * sin(hand.angle);
    return along > 0 &&
        along < _reachOf(hand) &&
        aside.abs() < hand.width / 2 + player.size.x * 0.3;
  }

  // === Drawing ===

  @override
  void renderShape(Canvas canvas) {
    if (isRewinding) _drawGhosts(canvas);
    drawReticle(canvas, tint: isRewinding ? Holo.teal : color);

    canvas
      ..save()
      ..translate(middle.dx, middle.dy)
      ..rotate(clock * (isRewinding ? -6 : 0.25))
      ..translate(-middle.dx, -middle.dy);
    drawBody(
      canvas,
      isRewinding ? 'timekeeper_rewind' : ID,
      () => _cog(middle, radius * 1.08, 24),
      tint: isRewinding ? Holo.teal : color,
      strokeWidth: 2,
    );
    canvas.restore();
    Holo.sprite(canvas, 'timekeeper_face', size.x, size.y, _paintFace);
    _drawGear(canvas, Offset(-0.24, 0.2), 0.24, clock);
    _drawGear(canvas, Offset(0.21, 0.24), 0.17, -clock * 1.4);
    if (isSweeping || isWarmingUp) _drawBeams(canvas);
    if (!isSweeping) {
      for (final hand in _hands) {
        _drawShortHand(canvas, hand);
      }
    }
    Holo.drawOrb(canvas, middle, radius * 0.12, Holo.gold);
    if (isIn(firstPhase) && !_hasFired) _drawMarks(canvas);
    if (_isReversing) {
      final left = phaseTime.remap(sweepTime * 0.4, reverseWarning);
      drawTimer(canvas, 1 - left, Holo.gold, gap: 12);
    }
  }

  void _drawBeams(Canvas canvas) {
    for (final hand in _hands) {
      final way = Offset.fromDirection(hand.angle);
      if (isWarmingUp) {
        final share = phaseTime / warmUpTime;
        Holo.drawLine(
          canvas,
          middle,
          middle + way * (_reachOf(hand) * min(1, share * 2.5)),
          color: hand.color,
          width: 1.2,
          opacity: 0.3 + 0.35 * share,
        );
        continue;
      }
      // Grows to full width in a blink and thins out again at the end.
      final open = min(
        phaseTime.remap(0, 0.12),
        (sweepTime - phaseTime).remap(0, 0.25),
      );
      final flicker = _isReversing ? 0.75 + 0.25 * sin(clock * 40) : 1.0;
      Holo.drawLine(
        canvas,
        middle,
        middle + way * _reachOf(hand),
        color: hand.color,
        width: hand.width * open,
        opacity: flicker,
      );
      Holo.drawOrb(canvas, middle + way * _reachOf(hand), 6, hand.color);
    }
  }

  void _drawShortHand(Canvas canvas, _Hand hand) {
    final way = Offset.fromDirection(hand.angle);
    Holo.drawLine(
      canvas,
      middle - way * (radius * 0.18),
      middle + way * (radius * (hand == _minuteHand ? 0.86 : 0.58)),
      color: hand.color,
      width: hand == _minuteHand ? 4 : 6,
    );
  }

  /// Marks light up one by one, clockwise, before they fly off.
  void _drawMarks(Canvas canvas) {
    final lit = phaseTime / _markTime * 12;
    for (int hour = 0; hour < 12 && hour < lit; hour++) {
      final grow = (lit - hour).clamp(0.0, 1.0);
      final all = lit > 12 ? 1 + 0.25 * sin(clock * 22) : 1.0;
      Holo.drawOrb(canvas, middle + _markAt(hour), 5 * grow * all, Holo.gold);
    }
  }

  /// Copies of the clock along the way back, clearest at the far end.
  void _drawGhosts(Canvas canvas) {
    final now = _pastIndex;
    for (int i = 0; i < now; i += 5) {
      final offset = _past[i] - position;
      canvas
        ..save()
        ..translate(offset.x, offset.y);
      Holo.sprite(
        canvas,
        'timekeeper_ghost',
        size.x,
        size.y,
        (c) => Holo.drawShape(
          c,
          _cog(middle, radius * 1.08, 24),
          color: Holo.teal,
          strokeWidth: 2,
        ),
        opacity: i == 0 ? 0.8 : 0.22,
      );
      canvas.restore();
    }
  }

  void _drawGear(Canvas canvas, Offset at, double share, double turn) {
    final gear = radius * share;
    canvas
      ..save()
      ..translate(middle.dx + at.dx * radius, middle.dy + at.dy * radius)
      ..rotate(turn)
      ..translate(-gear, -gear);
    Holo.sprite(canvas, 'timekeeper_gear', gear * 2, gear * 2, (c) {
      final centre = Offset(gear, gear);
      Holo.drawShape(
        c,
        _cog(centre, gear, 9)
          ..addOval(Rect.fromCircle(center: centre, radius: gear * 0.35)),
        color: Holo.gold,
        strokeWidth: 1.2,
        glow: 3,
        scanlines: false,
      );
    }, opacity: 0.7);
    canvas.restore();
  }

  /// Wheel with [teeth] square teeth.
  static Path _cog(Offset centre, double outer, int teeth) {
    final path = Path();
    for (int i = 0; i < teeth * 4; i++) {
      final out = i % 4 < 2;
      final point =
          centre +
          Offset.fromDirection(
            (i + (out ? 0.25 : 0)) * 2 * pi / (teeth * 4),
            out ? outer : outer * (teeth > 12 ? 0.91 : 0.76),
          );
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  /// Dial with twelve marks; the quarters are bigger.
  void _paintFace(Canvas canvas) {
    Holo.drawCircle(
      canvas,
      middle,
      radius * 0.84,
      color: Holo.blue,
      strokeWidth: 1.4,
      fillOpacity: 0.22,
      scanlines: false,
    );
    final marks = Path();
    for (int hour = 0; hour < 12; hour++) {
      final way = Offset.fromDirection(hour * pi / 6);
      final aside = Offset(-way.dy, way.dx);
      final isQuarter = hour % 3 == 0;
      final inner = middle + way * (radius * (isQuarter ? 0.58 : 0.68));
      final outer = middle + way * (radius * 0.78);
      final half = aside * (radius * (isQuarter ? 0.045 : 0.018));
      marks.addPolygon([
        inner - half * 0.4,
        outer - half,
        outer + half,
        inner + half * 0.4,
      ], true);
    }
    Holo.drawShape(
      canvas,
      marks,
      color: Holo.white,
      strokeWidth: 1.2,
      glow: 4,
      fillOpacity: 0.9,
      scanlines: false,
    );
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Timekeeper',
      title: 'Master of the Last Hour',
      description: 'A giant clock whose hands turn into sweeping beams.',
      tip: 'Run ahead of the beams, and be ready when they turn back.',
      color: Holo.white,
      waves: [40],
    ),
    (player, wave, position, scale) => TimekeeperBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}

/// One hand of the clock.
class _Hand {
  _Hand({required this.pace, required this.width, required this.color});

  /// Radians per second.
  final double pace;

  /// Width of the beam.
  final double width;
  final Color color;
  double angle = -pi / 2;

  /// Swing toward [goal] the short way round.
  void swingTo(double goal, double dt) {
    final turn = (goal - angle + pi) % (2 * pi) - pi;
    angle += turn * min(1, 9 * dt);
  }
}

extension on double {
  /// 0 at [start], 1 after another [length], clamped.
  double remap(double start, double length) =>
      ((this - start) / length).clamp(0.0, 1.0);
}
