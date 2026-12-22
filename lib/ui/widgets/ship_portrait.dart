import 'dart:math';

import 'package:flame/components.dart' hide Matrix4;
import 'package:flutter/widgets.dart';

import '../../components/base_rendered_component.dart';
import '../../components/bosses/boss.dart';
import '../../components/player_ship.dart';
import '../../factories/enemy_factory.dart';
import '../../factories/power_up_factory.dart';
import '../../game/space_shooter_game.dart';

/// Picture of a game object, drawn by the object's own code, so it always
/// looks exactly like it does in the game.
class ShipPortrait extends StatefulWidget {
  ShipPortrait.enemy(String id, {super.key, this.seconds})
    : create = (() => EnemyFactory.create(
        id,
        PlayerShip(position: Vector2.zero()),
        1,
        Vector2.zero(),
      ));

  ShipPortrait.powerUp(String id, {super.key, this.seconds})
    : create = (() => PowerUpFactory.create(id, Vector2.zero()));

  final BaseRenderedComponent Function() create;

  /// Animation clock for bosses; null keeps the picture still.
  final ValueNotifier<double>? seconds;

  @override
  State<ShipPortrait> createState() => _ShipPortraitState();
}

class _ShipPortraitState extends State<ShipPortrait> {
  /// Never started; objects only look at it for things like the clock.
  static final SpaceShooterGame _studio = SpaceShooterGame();

  late final BaseRenderedComponent _model = widget.create()..game = _studio;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _PortraitPainter(_model, widget.seconds),
      size: Size.infinite,
    ),
  );
}

class _PortraitPainter extends CustomPainter {
  _PortraitPainter(this.model, this.seconds) : super(repaint: seconds);

  final BaseRenderedComponent model;
  final ValueNotifier<double>? seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final model = this.model;
    if (model is Boss) model.clock = seconds?.value ?? 0;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(min(1.6, size.shortestSide / (model.drawnRadius * 2)))
      ..translate(-model.size.x / 2, -model.size.y / 2);
    model.renderShape(canvas);
  }

  @override
  bool shouldRepaint(_PortraitPainter old) => old.model != model;
}
