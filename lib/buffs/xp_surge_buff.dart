import 'dart:math';
import 'dart:ui';

import '../components/player_ship.dart';
import '../rendering/holographic.dart';
import 'buff.dart';

/// Every XP orb counts twice.
class XpSurgeBuff extends Buff {
  const XpSurgeBuff();

  static const String ID = 'xp_surge';
  static const int _stars = 4;
  static const double _starSize = 11;

  @override
  String get id => ID;
  @override
  String get name => 'XP Surge';
  @override
  String get description => '${xp.round()}x XP';
  @override
  String get icon => '🌟';
  @override
  Color get color => Holo.teal;
  @override
  double get duration => 10;

  @override
  double get xp => 2;

  /// Little stars circling the ship.
  @override
  void renderOnShip(Canvas canvas, PlayerShip player) {
    final orbit = player.size.x * 1.15;
    for (int i = 0; i < _stars; i++) {
      final turn = player.game.gameTime * 2.5 + i * 2 * pi / _stars;
      final at = Offset.fromDirection(turn, orbit);
      canvas
        ..save()
        ..translate(at.dx - _starSize / 2, at.dy - _starSize / 2);
      Holo.sprite(canvas, 'xp_surge_star', _starSize, _starSize, (c) {
        Holo.drawShape(
          c,
          Holo.starPath(
            const Offset(_starSize / 2, _starSize / 2),
            _starSize / 2,
            _starSize / 4.5,
            5,
          ),
          color: color,
          strokeWidth: 1.2,
          fillOpacity: 0.9,
          scanlines: false,
        );
      });
      canvas.restore();
    }
  }
}
