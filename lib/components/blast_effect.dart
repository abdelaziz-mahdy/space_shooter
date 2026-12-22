import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import 'base_rendered_component.dart';

/// Flash of light with rays that swells and fades: the hot middle of a blast.
class BlastEffect extends BaseRenderedComponent {
  BlastEffect(Vector2 at, this.radius, this.color, {this.life = 0.4})
    : super(position: at.clone(), size: Vector2.zero(), priority: 15) {
    angle = _random.nextDouble() * 2 * pi;
  }

  static const double _spriteRadius = 100;
  static const int _rays = 11;
  static final Random _random = Random();

  final double radius;
  final Color color;
  final double life;
  double _age = 0;

  @override
  double get cullMargin => radius;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= life) removeFromParent();
  }

  @override
  void renderShape(Canvas canvas) {
    final progress = (_age / life).clamp(0.0, 1.0);
    final swell = 0.45 + 0.55 * (1 - pow(1 - progress, 3));
    canvas
      ..save()
      ..scale(radius * swell / _spriteRadius)
      ..translate(-_spriteRadius, -_spriteRadius);
    Holo.sprite(
      canvas,
      'blast${color.toARGB32()}',
      _spriteRadius * 2,
      _spriteRadius * 2,
      _paintBlast,
      opacity: 1 - progress * progress,
    );
    canvas.restore();
  }

  void _paintBlast(Canvas canvas) {
    const middle = Offset(_spriteRadius, _spriteRadius);
    canvas.drawCircle(
      middle,
      _spriteRadius,
      Paint()
        ..shader = Gradient.radial(
          middle,
          _spriteRadius,
          [
            Holo.white,
            Color.lerp(color, Holo.white, 0.4)!,
            color.withValues(alpha: 0.4),
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0),
          ],
          const [0, 0.16, 0.42, 0.75, 1],
        ),
    );
    final random = Random(_rays);
    for (int i = 0; i < _rays; i++) {
      final turn = (i + random.nextDouble() * 0.7) * 2 * pi / _rays;
      final reach = _spriteRadius * (0.6 + random.nextDouble() * 0.4);
      final ray = Path()
        ..moveTo(middle.dx + cos(turn) * reach, middle.dy + sin(turn) * reach)
        ..lineTo(
          middle.dx + cos(turn + 0.5) * 9,
          middle.dy + sin(turn + 0.5) * 9,
        )
        ..lineTo(
          middle.dx + cos(turn - 0.5) * 9,
          middle.dy + sin(turn - 0.5) * 9,
        )
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..shader = Gradient.radial(middle, reach, [
            Holo.white.withValues(alpha: 0.9),
            color.withValues(alpha: 0),
          ]),
      );
    }
  }
}
