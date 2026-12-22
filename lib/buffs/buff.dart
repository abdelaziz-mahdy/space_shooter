import 'dart:ui';

import '../components/player_ship.dart';

/// A timed effect on the player, usually granted by a power-up.
///
/// Subclasses only override the modifiers they change; [BuffManager] combines
/// the modifiers of every active buff.
abstract class Buff {
  const Buff();

  String get id;
  String get name;

  /// One line for the HUD and codex, e.g. "Double fire rate".
  String get description;
  String get icon;
  Color get color;
  double get duration;

  double get fireSpeed => 1.0;
  double get damage => 1.0;
  double get moveSpeed => 1.0;
  double get xp => 1.0;

  /// Speed of time for enemies and their shots; 0 stops them.
  double get enemyTime => 1.0;
  bool get invulnerable => false;

  /// Draw what marks the ship while this runs. The origin is the ship's
  /// centre and the canvas stays upright however the ship is turned.
  void renderOnShip(Canvas canvas, PlayerShip player) {}

  void onStart(PlayerShip player) {}
  void onEnd(PlayerShip player) {}
}

/// A running buff and the time it has left.
class ActiveBuff {
  ActiveBuff(this.buff) : remaining = buff.duration;

  final Buff buff;
  double remaining;

  double get progress => (remaining / buff.duration).clamp(0.0, 1.0);
}
