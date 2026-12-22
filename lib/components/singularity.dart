import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../rendering/holographic.dart';
import '../utils/every.dart';
import '../utils/targeting_system.dart';
import 'base_rendered_component.dart';
import 'blast_effect.dart';
import 'gravity_orb.dart';

/// Open gravity well: drags regular enemies to its middle, hurts everything
/// inside and ends with a blast.
class Singularity extends BaseRenderedComponent {
  Singularity(
    Vector2 at, {
    required this.radius,
    required this.duration,
    required this.tickDamage,
    required this.popDamage,
    this.drift = 0,
  }) : super(position: at.clone(), size: Vector2.zero(), priority: -1);

  static const double tickInterval = 0.4;
  static const double pull = 190; // Pixels per second
  static const double _holdShare = 0.32; // Of the radius
  static const double _caughtSpin = 2.2; // Radians per second
  static const double _openTime = 0.25;
  static const double _swirlSpeed = 3.2;
  static const double _spriteRadius = 110;
  static const double _coreShare = 0.17; // Of the radius
  static const int _arms = 4;
  static const Color _outer = Color(0xFF6A5CFF);
  static final Random _random = Random();

  final double radius;
  final double duration;
  final double tickDamage;
  final double popDamage;

  /// Speed at which it follows the nearest enemy.
  final double drift;

  final Every _tick = Every(tickInterval, firstIn: 0);
  final Every _dust = Every(0.02);
  double _age = 0;
  bool isSpent = false;

  @override
  double get cullMargin => radius;

  @override
  void update(double dt) {
    super.update(dt);
    if (isSpent) return;
    _age += dt;
    if (drift > 0) _follow(dt);
    // Looked up again every time: enemies die and arrive while it is open.
    final inside = TargetingSystem.findEnemiesInRadius(
      game: game,
      center: position,
      radius: radius,
    );
    final isTick = _tick.tick(dt);
    for (final enemy in inside) {
      if (Combat.canMove(enemy)) _drag(enemy.position, dt);
      if (isTick) Combat.strike(game, enemy, tickDamage, spread: false);
    }
    if (_dust.tick(dt)) _addDust();
    if (_age >= duration) pop();
  }

  /// Pull [place] toward the core and swirl it around once it is there, so
  /// caught enemies stay apart instead of piling up on one point.
  void _drag(Vector2 place, double dt) {
    final offset = place - position;
    final hold = radius * _holdShare;
    if (offset.length > hold) {
      offset.length = max(hold, offset.length - pull * dt);
    }
    offset.rotate(_caughtSpin * dt);
    place.setFrom(position + offset);
  }

  void _follow(double dt) {
    final target = TargetingSystem.findNearestEnemy(
      game: game,
      fromPosition: position,
      maxRange: radius * 2,
    );
    if (target != null) position.moveToTarget(target.position, drift * dt);
  }

  /// Sparks that spiral in from the rim.
  void _addDust() {
    final turn = _random.nextDouble() * 2 * pi;
    final out = Vector2(cos(turn), sin(turn));
    game.effects.spark(
      position + out * radius,
      Vector2(-out.y - out.x, out.x - out.y) * (radius * 1.9),
      _random.nextBool() ? Holo.purple : Holo.blue,
      life: 0.6,
      size: 5,
    );
  }

  /// Close with a blast. Safe to call more than once.
  void pop() {
    if (isSpent) return;
    isSpent = true;
    game.world.add(BlastEffect(position, radius, Holo.purple, life: 0.5));
    game.effects.burst(position, Holo.purple, count: 30, speed: 380, size: 6);
    Combat.explode(
      game,
      position,
      radius,
      popDamage,
      crit: Combat.rollCrit(game),
      color: Holo.purple,
    );
    // Last: a well can pop before it is mounted, and loses the game with it.
    removeFromParent();
  }

  @override
  void renderShape(Canvas canvas) {
    final closed = 1 - min(1, _age / _openTime);
    final open = 1 - closed * closed * closed;
    final scale = open * radius / _spriteRadius;
    _disk(canvas, scale, _age * _swirlSpeed, 0.85);
    _disk(canvas, scale * 0.62, _age * _swirlSpeed * 2, 1);

    final core = _spriteRadius * _coreShare;
    canvas
      ..save()
      ..scale(scale * (1 + 0.06 * sin(_age * 14)))
      ..translate(-core, -core);
    GravityOrb.paintHole(canvas, 'gravity_core', core);
    canvas.restore();
  }

  void _disk(Canvas canvas, double scale, double turn, double opacity) {
    canvas
      ..save()
      ..rotate(turn)
      ..scale(scale)
      ..translate(-_spriteRadius, -_spriteRadius);
    Holo.sprite(
      canvas,
      'gravity_disk',
      _spriteRadius * 2,
      _spriteRadius * 2,
      _paintDisk,
      opacity: opacity,
    );
    canvas.restore();
  }

  /// Spiral arms that thin out toward the rim.
  static void _paintDisk(Canvas canvas) {
    const middle = Offset(_spriteRadius, _spriteRadius);
    canvas.drawCircle(
      middle,
      _spriteRadius,
      Paint()
        ..shader = Gradient.radial(
          middle,
          _spriteRadius,
          [
            Holo.purple.withValues(alpha: 0.55),
            _outer.withValues(alpha: 0.2),
            _outer.withValues(alpha: 0.1),
            _outer.withValues(alpha: 0.28),
            _outer.withValues(alpha: 0),
          ],
          const [0, 0.4, 0.8, 0.95, 1],
        ),
    );
    const steps = 26;
    for (int arm = 0; arm < _arms; arm++) {
      final start = arm * 2 * pi / _arms;
      Offset at(double share) =>
          middle +
          Offset.fromDirection(
            start - 2.6 * share,
            _spriteRadius * (0.15 + 0.82 * share),
          );
      for (int i = 0; i < steps; i++) {
        final share = i / steps;
        final piece = Path()
          ..moveTo(at(share).dx, at(share).dy)
          ..lineTo(at(share + 1 / steps).dx, at(share + 1 / steps).dy);
        final tint = Color.lerp(Holo.white, _outer, min(1, share * 1.6))!;
        final width = 7 * (1 - share) + 1.6;
        Holo.strokeGlow(canvas, piece, tint, width, 4);
        canvas.drawPath(
          piece,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = width * 0.5
            ..color = tint.withValues(alpha: 0.95 - 0.4 * share),
        );
      }
    }
  }
}
