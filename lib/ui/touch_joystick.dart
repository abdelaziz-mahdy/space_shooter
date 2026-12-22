import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../game/space_shooter_game.dart';
import '../rendering/holographic.dart';

/// Steer by dragging anywhere: the stick appears under the finger.
class TouchJoystick extends PositionComponent
    with DragCallbacks, HasGameReference<SpaceShooterGame> {
  /// How far the thumb moves for full speed.
  static const double _reach = 80;
  static const double _thumbRadius = 25;

  static final Paint _rimPaint = Paint()
    ..color = Holo.white.withValues(alpha: 0.27)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  static final Paint _thumbPaint = Paint()
    ..color = Holo.white.withValues(alpha: 0.5);

  Vector2? _start;
  final Vector2 _offset = Vector2.zero();

  /// The finger that steers; others are ignored.
  int? _pointer;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = game.camera.viewport.size;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_pointer != null || game.isPaused) return;
    _pointer = event.pointerId;
    _start = event.localPosition.clone();
    _offset.setZero();
    game.player.handleTouchStart(_start!);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    final start = _start;
    if (start == null || event.pointerId != _pointer) return;
    _offset
      ..setFrom(event.localEndPosition)
      ..sub(start)
      ..clampLength(0, _reach);
    game.player.handleTouchMove(start + _offset);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (event.pointerId != _pointer) return;
    _pointer = null;
    _start = null;
    game.player.handleTouchEnd();
  }

  @override
  void render(Canvas canvas) {
    final start = _start?.toOffset();
    if (start == null) return;
    canvas
      ..drawCircle(start, _reach, _rimPaint)
      ..drawCircle(start + _offset.toOffset(), _thumbRadius, _thumbPaint);
  }
}
