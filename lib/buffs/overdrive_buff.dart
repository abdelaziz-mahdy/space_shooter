import 'dart:math';
import 'dart:ui';

import '../components/player_ship.dart';
import '../rendering/holographic.dart';
import 'buff.dart';

/// Every weapon and drone fires twice as fast.
class OverdriveBuff extends Buff {
  const OverdriveBuff();

  static const String ID = 'overdrive';
  static const int _blades = 3;

  @override
  String get id => ID;
  @override
  String get name => 'Overdrive';
  @override
  String get description => 'Shoot ${fireSpeed.round()}x as fast';
  @override
  String get icon => '🔥';
  @override
  Color get color => Holo.gold;
  @override
  double get duration => 8;

  @override
  double get fireSpeed => 2;

  /// A spinning turbine around the hull.
  @override
  void renderOnShip(Canvas canvas, PlayerShip player) {
    final radius = player.size.x * 0.85;
    canvas
      ..save()
      ..rotate(player.game.gameTime * 9)
      ..translate(-radius, -radius);
    Holo.sprite(canvas, 'overdrive_aura', radius * 2, radius * 2, (c) {
      final middle = Offset(radius, radius);
      for (int i = 0; i < _blades; i++) {
        final start = i * 2 * pi / _blades;
        final arc = Path()
          ..addArc(Rect.fromCircle(center: middle, radius: radius), start, 1.4)
          ..arcTo(
            Rect.fromCircle(center: middle, radius: radius * 0.72),
            start + 1.4,
            -1.1,
            false,
          )
          ..close();
        Holo.drawShape(
          c,
          arc,
          color: color,
          fillOpacity: 0.55,
          scanlines: false,
        );
      }
    });
    canvas.restore();
  }
}
