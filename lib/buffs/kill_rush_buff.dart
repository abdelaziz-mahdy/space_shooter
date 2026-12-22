import 'dart:ui';

import '../components/player_ship.dart';
import '../rendering/holographic.dart';
import 'buff.dart';

/// Kill Rush: a short burst of speed that every kill starts over.
class KillRushBuff extends Buff {
  const KillRushBuff();

  static const String ID = 'kill_rush';
  static const double boost = 0.3;

  @override
  String get id => ID;
  @override
  String get name => 'Kill Rush';
  @override
  String get description => 'Move and shoot faster';
  @override
  String get icon => '🏃';
  @override
  Color get color => Holo.orange;
  @override
  double get duration => 2;

  @override
  double get fireSpeed => 1 + boost;
  @override
  double get moveSpeed => 1 + boost;

  /// A bright engine flame behind the ship.
  @override
  void renderOnShip(Canvas canvas, PlayerShip player) {
    final width = player.size.x * 0.4, height = player.size.y * 0.8;
    final flicker = (player.game.gameTime * 24).floor().isEven ? 1.0 : 0.8;
    canvas
      ..save()
      ..rotate(player.angle)
      ..translate(-width / 2, player.size.y * 0.26)
      ..scale(1, flicker);
    Holo.sprite(canvas, 'kill_rush_flame', width, height, (c) {
      final flame = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(width * 0.1, height * 0.5, width / 2, height)
        ..quadraticBezierTo(width * 0.9, height * 0.5, width, 0)
        ..close();
      Holo.drawShape(
        c,
        flame,
        color: color,
        fillOpacity: 0.6,
        scanlines: false,
      );
    });
    canvas.restore();
  }
}
