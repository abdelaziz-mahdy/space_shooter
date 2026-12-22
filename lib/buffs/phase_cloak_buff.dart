import 'dart:math';
import 'dart:ui';

import '../components/player_ship.dart';
import '../rendering/holographic.dart';
import 'buff.dart';

/// Nothing can touch the ship; it flies straight through danger.
class PhaseCloakBuff extends Buff {
  const PhaseCloakBuff();

  static const String ID = 'phase_cloak';

  @override
  String get id => ID;
  @override
  String get name => 'Phase Cloak';
  @override
  String get description => 'Nothing can hurt you';
  @override
  String get icon => '👻';
  @override
  Color get color => Holo.purple;
  @override
  double get duration => 5;

  @override
  bool get invulnerable => true;

  /// A bubble with ripples running outward.
  @override
  void renderOnShip(Canvas canvas, PlayerShip player) {
    final radius = player.size.x * 0.95;
    final wave = player.game.gameTime * 1.4 % 1;
    _bubble(canvas, radius, 1, 1);
    _bubble(canvas, radius, 1 + wave * 0.5, 0.6 * (1 - wave));
  }

  void _bubble(Canvas canvas, double radius, double scale, double opacity) {
    canvas
      ..save()
      ..scale(scale)
      ..translate(-radius, -radius);
    Holo.sprite(canvas, 'phase_aura', radius * 2, radius * 2, (c) {
      final middle = Offset(radius, radius);
      c.drawCircle(
        middle,
        radius,
        Paint()
          ..shader = Gradient.radial(
            middle,
            radius,
            [
              color.withValues(alpha: 0),
              color.withValues(alpha: 0.12),
              color.withValues(alpha: 0.6),
            ],
            const [0, 0.55, 1],
          ),
      );
      // Two highlights make it read as a bubble.
      final shine = Path()
        ..addArc(
          Rect.fromCircle(center: middle, radius: radius * 0.82),
          -pi * 0.85,
          pi * 0.35,
        )
        ..addArc(
          Rect.fromCircle(center: middle, radius: radius * 0.82),
          pi * 0.2,
          pi * 0.12,
        );
      Holo.drawShape(
        c,
        shine,
        color: Holo.white,
        strokeWidth: 1.5,
        glow: 3,
        fillOpacity: 0,
        scanlines: false,
      );
      Holo.drawCircle(
        c,
        middle,
        radius,
        color: color,
        fillOpacity: 0,
        scanlines: false,
      );
    }, opacity: opacity);
    canvas.restore();
  }
}
