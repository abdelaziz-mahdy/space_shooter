import 'dart:ui';

import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import 'base_rendered_component.dart';

/// Straight beam between two world points; fades out quickly.
class BeamEffect extends BaseRenderedComponent {
  BeamEffect({
    required Vector2 from,
    required Vector2 to,
    this.color = Holo.teal,
    this.width = 4.0,
    this.life = 0.15,
  }) : _to = Offset(to.x - from.x, to.y - from.y),
       super(position: from.clone(), size: Vector2.zero(), priority: 10);

  final Offset _to;
  final Color color;
  final double width;
  final double life;
  double _age = 0;

  @override
  double get cullMargin => double.infinity;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= life) removeFromParent();
  }

  @override
  void renderShape(Canvas canvas) {
    Holo.drawLine(
      canvas,
      Offset.zero,
      _to,
      color: color,
      width: width,
      opacity: (1 - _age / life).clamp(0.0, 1.0),
    );
  }
}
