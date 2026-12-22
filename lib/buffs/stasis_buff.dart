import 'dart:math';
import 'dart:ui';

import '../components/player_ship.dart';
import '../rendering/holographic.dart';
import 'buff.dart';

/// Time stands still for enemies and their shots.
class StasisBuff extends Buff {
  const StasisBuff();

  static const String ID = 'stasis';
  static const double _markSize = 60;

  @override
  String get id => ID;
  @override
  String get name => 'Stasis';
  @override
  String get description => 'Enemies and their shots stop';
  @override
  String get icon => '⏳';
  @override
  Color get color => const Color(0xFF9BE8FF);
  @override
  double get duration => 4;

  @override
  double get enemyTime => 0;

  @override
  void onStart(PlayerShip player) {
    final game = player.game;
    final reach = game.size.length / 2;
    game.effects
      ..ring(player.position, reach, color, life: 0.7, width: 10)
      ..ring(player.position, reach * 0.8, Holo.white, life: 0.7);
  }

  /// A clock face around the ship, and ice around everything it holds.
  @override
  void renderOnShip(Canvas canvas, PlayerShip player) {
    final radius = player.size.x * 1.25;
    canvas
      ..save()
      ..translate(-radius, -radius);
    Holo.sprite(
      canvas,
      'stasis_aura',
      radius * 2,
      radius * 2,
      (c) => _paintClock(c, radius),
    );
    canvas.restore();

    for (final enemy in player.game.activeEnemies) {
      if (enemy.isDying || !enemy.isOnScreen) continue;
      final offset = enemy.position - player.position;
      canvas
        ..save()
        ..translate(offset.x, offset.y)
        ..scale(max(enemy.size.x, enemy.size.y) * 1.9 / _markSize)
        ..translate(-_markSize / 2, -_markSize / 2);
      Holo.sprite(canvas, 'stasis_mark', _markSize, _markSize, _paintIce);
      canvas.restore();
    }
  }

  void _paintClock(Canvas canvas, double radius) {
    final middle = Offset(radius, radius);
    Holo.drawCircle(
      canvas,
      middle,
      radius,
      color: color,
      strokeWidth: 1.2,
      fillOpacity: 0.06,
      scanlines: false,
    );
    for (int i = 0; i < 12; i++) {
      final out = Offset.fromDirection(i * pi / 6);
      Holo.drawLine(
        canvas,
        middle + out * radius * (i % 3 == 0 ? 0.78 : 0.88),
        middle + out * radius,
        color: color,
        width: 1.5,
      );
    }
  }

  void _paintIce(Canvas canvas) {
    const middle = Offset(_markSize / 2, _markSize / 2);
    Holo.drawShape(
      canvas,
      Holo.starPath(middle, _markSize / 2, _markSize * 0.36, 6),
      color: color,
      fillOpacity: 0.22,
      scanlines: false,
    );
    Holo.drawShape(
      canvas,
      Holo.ringPath(middle, _markSize * 0.36, 6),
      color: Holo.white,
      strokeWidth: 0.8,
      glow: 2,
      fillOpacity: 0,
      scanlines: false,
    );
  }
}
