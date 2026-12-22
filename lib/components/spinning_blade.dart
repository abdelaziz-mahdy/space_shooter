import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../rendering/holographic.dart';
import '../utils/every.dart';
import '../utils/targeting_system.dart';
import 'enemies/base_enemy.dart';
import 'player_projectile.dart';

/// Boomerang: slows down until it has flown [reach], then races back to the
/// ship. Each enemy can be cut once on each way.
class SpinningBlade extends PlayerProjectile {
  SpinningBlade({
    required super.position,
    required super.direction,
    required super.damage,
    required super.speed,
    required double diameter,
    required this.reach,
    required this.hangTime,
    required this.sharpHits,
    super.homing,
    super.crit,
  }) : _launchSpeed = speed,
       _hangLeft = hangTime,
       super(
         size: Vector2.all(diameter),
         pierce: PlayerProjectile.endlessPierce,
         maxLifetime: 10,
       );

  static const double _spin = 17; // Radians per second
  static const double _slowest = 50;
  static const double _returnSpeed = 1.4; // Of the launch speed
  static const double _dullDamage = 0.5;
  static const double _sawInterval = 0.15;
  static const double _sawDamage = 0.4;
  static const double _trailInterval = 0.025;

  final double reach;

  /// Seconds it saws away at the far end before coming back.
  final double hangTime;

  /// Enemies cut at full strength on each way; the blade is dull after that.
  final int sharpHits;

  final double _launchSpeed;
  final Every _saw = Every(_sawInterval, firstIn: 0);
  final Every _trail = Every(_trailInterval);
  double _flown = 0;
  double _hangLeft;
  bool isReturning = false;

  @override
  void update(double dt) {
    if (isReturning) {
      speed = min(speed + _launchSpeed * 3 * dt, _launchSpeed * _returnSpeed);
    } else if (_flown < reach) {
      speed = max(_slowest, _launchSpeed * sqrt(1 - _flown / reach));
      _flown += speed * dt;
    } else if (_hangLeft > 0) {
      speed = 0;
      _hangLeft -= dt;
      if (_saw.tick(dt)) _sawAround();
    } else {
      isReturning = true;
      hitEnemies.clear();
    }
    super.update(dt);
    angle += _spin * dt;
    if (_trail.tick(dt)) {
      final edge = Vector2(cos(angle), sin(angle)) * (size.x * 0.45);
      game.effects
        ..spark(
          position - direction * (size.x * 0.4),
          Vector2.zero(),
          Holo.blue,
          life: 0.3,
          size: size.x / 4,
        )
        ..spark(position + edge, direction * -20, Holo.white, life: 0.4)
        ..spark(position - edge, direction * -20, Holo.teal, life: 0.4);
    }
  }

  @override
  void steer(double dt) {
    if (!isReturning) return super.steer(dt);
    final toShip = game.player.position - position;
    if (toShip.length < max(size.x, speed * dt)) {
      game.effects.ring(position, size.x, Holo.blue, life: 0.2);
      removeFromParent();
      return;
    }
    direction
      ..setFrom(toShip)
      ..normalize();
  }

  @override
  void onHit(BaseEnemy enemy) {
    final isDull = hitEnemies.length > sharpHits;
    game.effects.burst(position, Holo.white, count: 5, speed: 160, size: 4);
    Combat.strike(
      game,
      enemy,
      isDull ? damage * _dullDamage : damage,
      crit: crit,
    );
  }

  void _sawAround() {
    game.effects.burst(position, Holo.blue, count: 6, speed: 260);
    for (final enemy in TargetingSystem.findEnemiesInRadius(
      game: game,
      center: position,
      radius: size.x,
    )) {
      Combat.strike(game, enemy, damage * _sawDamage, crit: crit);
    }
  }

  @override
  void renderShape(Canvas canvas) =>
      Holo.sprite(canvas, 'arc_blade', size.x, size.y, _paintBlade);

  /// Three curved blades around a hub, inside the blur of their own spin.
  void _paintBlade(Canvas canvas) {
    final radius = size.x / 2;
    final middle = Offset(radius, radius);
    canvas.drawCircle(
      middle,
      radius * 1.15,
      Paint()
        ..shader = Gradient.radial(
          middle,
          radius * 1.15,
          [
            Holo.blue.withValues(alpha: 0.1),
            Holo.blue.withValues(alpha: 0.35),
            Holo.blue.withValues(alpha: 0),
          ],
          const [0, 0.8, 1],
        ),
    );
    const blades = 3;
    for (int i = 0; i < blades; i++) {
      final turn = i * 2 * pi / blades;
      Offset at(double angle, double reach) =>
          middle + Offset.fromDirection(turn + angle, radius * reach);
      final root = at(-0.5, 0.25), tip = at(1.0, 1.1), heel = at(0.9, 0.25);
      final outer = at(0.1, 1.05), inner = at(0.75, 0.6);
      final blade = Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo(outer.dx, outer.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(inner.dx, inner.dy, heel.dx, heel.dy)
        ..close();
      Holo.drawShape(
        canvas,
        blade,
        color: Holo.white,
        strokeWidth: 1.4,
        glow: 4,
        fillOpacity: 0.7,
        scanlines: false,
      );
    }
    Holo.drawCircle(
      canvas,
      middle,
      radius * 0.28,
      color: Holo.blue,
      fillOpacity: 0.9,
      scanlines: false,
    );
  }
}
