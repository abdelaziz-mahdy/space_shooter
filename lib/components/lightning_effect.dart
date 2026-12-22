import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import 'base_rendered_component.dart';

/// Jagged lightning through a list of world points; fades out quickly.
class LightningEffect extends BaseRenderedComponent {
  LightningEffect(
    List<Vector2> points, {
    this.color = Holo.teal,
    this.life = 0.2,
    this.thickness = 2,
  }) : super(
         position: points.first.clone(),
         size: Vector2.zero(),
         priority: 30,
       ) {
    final start = points.first;
    _path.moveTo(0, 0);
    for (int i = 1; i < points.length; i++) {
      _addBolt(points[i - 1] - start, points[i] - start);
    }
  }

  static final Random _random = Random();
  static final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  final Color color;
  final double life;
  final double thickness;
  final Path _path = Path();
  double _age = 0;

  @override
  double get cullMargin => double.infinity;

  void _addBolt(Vector2 from, Vector2 to) {
    final delta = to - from;
    final side = Vector2(-delta.y, delta.x)..normalize();
    final steps = (delta.length / 30).ceil().clamp(2, 8);
    for (int i = 1; i < steps; i++) {
      final p =
          from +
          delta * (i / steps) +
          side * ((_random.nextDouble() - 0.5) * 26);
      _path.lineTo(p.x, p.y);
    }
    _path.lineTo(to.x, to.y);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= life) removeFromParent();
  }

  @override
  void renderShape(Canvas canvas) {
    final fade = (1 - _age / life).clamp(0.0, 1.0);
    canvas.drawPath(
      _path,
      _paint
        ..color = color.withValues(alpha: 0.25 * fade)
        ..strokeWidth = thickness * 4,
    );
    canvas.drawPath(
      _path,
      _paint
        ..color = Holo.white.withValues(alpha: 0.9 * fade)
        ..strokeWidth = thickness,
    );
  }
}
