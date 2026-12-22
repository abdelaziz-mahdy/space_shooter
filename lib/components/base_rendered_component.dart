import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../game/space_shooter_game.dart';

/// Base class for everything that lives in the game world.
///
/// It takes care of three things so subclasses never have to:
/// 1. Pause: nothing below this component updates while the game is paused.
/// 2. Culling: components far outside the screen are not drawn.
/// 3. Hitbox outlines when the testing ground turns them on.
///
/// Subclasses draw in [renderShape], from a top-left (0, 0) origin; Flame has
/// already applied position, rotation and anchor.
abstract class BaseRenderedComponent extends PositionComponent
    with HasGameReference<SpaceShooterGame> {
  BaseRenderedComponent({
    required Vector2 position,
    required Vector2 size,
    super.priority,
  }) : super(position: position, size: size);

  static final Paint _hitboxPaint = Paint()
    ..color = const Color(0xB300FF00)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  /// How far past the screen edge this component may still draw something.
  /// Return [double.infinity] for components that draw far from [position].
  double get cullMargin => 80;

  /// How far the drawing reaches from its middle, glows included. The codex
  /// uses it to fit the whole picture into a frame.
  double get drawnRadius => max(size.x, size.y) / 2 + 18;

  bool get isOnScreen {
    final camera = game.camera.viewfinder.position;
    final margin = cullMargin + size.x / 2;
    return (position.x - camera.x).abs() <= game.size.x / 2 + margin &&
        (position.y - camera.y).abs() <= game.size.y / 2 + margin;
  }

  @override
  void updateTree(double dt) {
    if (game.isPaused) return;
    super.updateTree(dt);
  }

  @override
  void renderTree(Canvas canvas) {
    // Only direct children of the world have world coordinates to test.
    if (parent == game.world && !isOnScreen) return;
    super.renderTree(canvas);
  }

  @override
  void render(Canvas canvas) {
    renderShape(canvas);
    if (game.debugManager?.showHitboxes ?? false) _renderHitboxes(canvas);
  }

  void _renderHitboxes(Canvas canvas) {
    for (final child in children) {
      if (child is CircleHitbox) {
        final topLeft = child.positionOfAnchor(Anchor.topLeft);
        canvas.drawCircle(
          Offset(topLeft.x + child.radius, topLeft.y + child.radius),
          child.radius,
          _hitboxPaint,
        );
      } else if (child is PolygonHitbox) {
        final path = Path();
        for (int i = 0; i < child.vertices.length; i++) {
          final v = child.vertices[i] + child.topLeftPosition;
          i == 0 ? path.moveTo(v.x, v.y) : path.lineTo(v.x, v.y);
        }
        canvas.drawPath(path..close(), _hitboxPaint);
      }
    }
  }

  /// Draw this component. The canvas origin is its top-left corner.
  void renderShape(Canvas canvas);
}
