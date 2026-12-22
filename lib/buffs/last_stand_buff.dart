import 'dart:math';
import 'dart:ui';

import '../components/player_ship.dart';
import '../rendering/holographic.dart';
import 'buff.dart';

/// Last Stand: the safe seconds after a hit that was almost deadly.
class LastStandBuff extends Buff {
  const LastStandBuff();

  static const String ID = 'last_stand';
  static const double safeTime = 3;

  @override
  String get id => ID;
  @override
  String get name => 'Last Stand';
  @override
  String get description => 'Nothing can hurt you';
  @override
  String get icon => '🦁';
  @override
  Color get color => Holo.gold;
  @override
  double get duration => safeTime;

  @override
  bool get invulnerable => true;

  /// A golden shield that beats like a heart.
  @override
  void renderOnShip(Canvas canvas, PlayerShip player) {
    final radius = player.size.x;
    canvas
      ..save()
      ..scale(1 + 0.08 * sin(player.game.gameTime * 12))
      ..translate(-radius, -radius);
    Holo.sprite(canvas, 'last_stand_aura', radius * 2, radius * 2, (c) {
      final middle = Offset(radius, radius);
      Holo.drawShape(
        c,
        Holo.ringPath(middle, radius, 6),
        color: color,
        strokeWidth: 2.5,
        scanlines: false,
      );
    });
    canvas.restore();
  }
}
