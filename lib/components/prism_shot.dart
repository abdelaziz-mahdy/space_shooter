import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../rendering/holographic.dart';
import '../utils/every.dart';
import 'beam_effect.dart';
import 'enemies/base_enemy.dart';
import 'player_projectile.dart';

/// Crystal that bounces between enemies, a new colour each time. It leaves a
/// ray of light behind on every leg.
class PrismShot extends PlayerProjectile {
  PrismShot({
    required super.position,
    required super.direction,
    required super.damage,
    required super.speed,
    required double diameter,
    required super.bounces,
    required this.charge,
    super.homing,
    super.crit,
  }) : _legStart = position.clone(),
       super(size: Vector2.all(diameter), maxLifetime: 1.5);

  static const double _spin = 9; // Radians per second
  static const double _rayWidth = 4;
  static const double _rayLife = 0.4;
  static const double _trailInterval = 0.03;
  static const List<Color> _colors = [
    Holo.teal,
    Holo.green,
    Holo.gold,
    Holo.orange,
    Color(0xFFFF66FF),
    Holo.purple,
    Holo.blue,
  ];

  /// Damage share gained with each bounce.
  final double charge;
  final Vector2 _legStart;
  final Every _trail = Every(_trailInterval);
  int bounced = 0;

  Color get color => _colors[bounced % _colors.length];

  @override
  void update(double dt) {
    super.update(dt);
    angle += _spin * dt;
    if (_trail.tick(dt)) {
      game.effects.spark(position, Vector2.zero(), color, life: 0.3, size: 6);
    }
  }

  @override
  void onHit(BaseEnemy enemy) {
    game.world.add(
      BeamEffect(
        from: _legStart,
        to: position,
        color: color,
        width: _rayWidth,
        life: _rayLife,
      ),
    );
    _legStart.setFrom(position);
    game.effects
      ..burst(position, color, count: 8, speed: 200)
      ..ring(position, size.x * 1.6, color, life: 0.25, width: 2);
    Combat.strike(game, enemy, damage * (1 + charge * bounced), crit: crit);
  }

  @override
  void onBounce(BaseEnemy from) => bounced++;

  @override
  void renderShape(Canvas canvas) {
    final tint = color;
    Holo.sprite(canvas, 'prism${tint.toARGB32()}', size.x, size.y, (c) {
      final middle = Offset(size.x / 2, size.y / 2);
      final radius = size.x / 2;
      c.drawCircle(
        middle,
        radius * 1.5,
        Paint()
          ..shader = Gradient.radial(middle, radius * 1.5, [
            tint.withValues(alpha: 0.6),
            tint.withValues(alpha: 0),
          ]),
      );
      Holo.drawShape(
        c,
        Holo.ringPath(middle, radius, 3),
        color: tint,
        strokeWidth: 2,
        fillOpacity: 0.6,
        scanlines: false,
      );
      // Facets from the middle to each corner.
      final facets = Path();
      for (int i = 0; i < 3; i++) {
        final corner =
            middle + Offset.fromDirection(-pi / 2 + i * 2 * pi / 3, radius);
        facets
          ..moveTo(middle.dx, middle.dy)
          ..lineTo(corner.dx, corner.dy);
      }
      Holo.drawShape(
        c,
        facets,
        color: Holo.white,
        strokeWidth: 1,
        glow: 1,
        fillOpacity: 0,
        scanlines: false,
      );
    });
  }
}
