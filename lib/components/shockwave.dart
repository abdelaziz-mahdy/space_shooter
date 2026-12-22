import 'dart:ui';

import 'package:flame/components.dart';

import '../combat/combat.dart';
import '../rendering/holographic.dart';
import '../utils/targeting_system.dart';
import 'base_rendered_component.dart';

/// Wave of force that rolls out from a point and carries regular enemies
/// along. It only pushes; the damage is up to whoever sets it off.
class Shockwave extends BaseRenderedComponent {
  Shockwave(Vector2 at, this.radius, {required this.push})
    : super(position: at.clone(), size: Vector2.zero(), priority: 10);

  static const double _life = 0.45;
  static const double _spriteRadius = 100;

  final double radius;

  /// How far an enemy is pushed in all.
  final double push;
  double _age = 0;

  double get _progress => (_age / _life).clamp(0.0, 1.0);

  @override
  double get cullMargin => radius;

  @override
  void update(double dt) {
    super.update(dt);
    // Strong at first, then fading to nothing over the wave's life.
    final step = push * 2 * (1 - _progress) * dt / _life;
    _age += dt;
    for (final enemy in TargetingSystem.findEnemiesInRadius(
      game: game,
      center: position,
      radius: radius,
    )) {
      if (!Combat.canMove(enemy)) continue;
      final away = (enemy.position - position)..normalize();
      enemy.position.addScaled(away, step);
    }
    if (_age >= _life) removeFromParent();
  }

  @override
  void renderShape(Canvas canvas) {
    final left = 1 - _progress;
    canvas
      ..save()
      ..scale(radius * (1 - left * left * left) / _spriteRadius)
      ..translate(-_spriteRadius, -_spriteRadius);
    Holo.sprite(
      canvas,
      'shockwave',
      _spriteRadius * 2,
      _spriteRadius * 2,
      _paintWave,
      opacity: left,
    );
    canvas.restore();
  }

  static void _paintWave(Canvas canvas) {
    const middle = Offset(_spriteRadius, _spriteRadius);
    canvas.drawCircle(
      middle,
      _spriteRadius,
      Paint()
        ..shader = Gradient.radial(
          middle,
          _spriteRadius,
          [
            Holo.blue.withValues(alpha: 0),
            Holo.blue.withValues(alpha: 0.1),
            Holo.blue.withValues(alpha: 0.55),
            Holo.white,
            Holo.blue.withValues(alpha: 0),
          ],
          const [0, 0.45, 0.85, 0.95, 1],
        ),
    );
    Holo.drawShape(
      canvas,
      Holo.ringPath(middle, _spriteRadius * 0.8, 6),
      color: Holo.blue,
      fillOpacity: 0,
      scanlines: false,
    );
  }
}
