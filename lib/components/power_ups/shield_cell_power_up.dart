import 'dart:math';
import 'dart:ui';

import '../../config/balance_config.dart';
import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import '../player_ship.dart';
import 'base_power_up.dart';

/// Brings every shield layer back and adds a spare one on top.
class ShieldCellPowerUp extends BasePowerUp {
  ShieldCellPowerUp({required super.position});

  static const String ID = 'shield_cell';

  @override
  String get id => ID;
  @override
  String get name => 'Shield Cell';
  @override
  String get description => 'Refills your shields, +1 extra';
  @override
  String get icon => '🛡️';
  @override
  Color get color => Holo.blue;

  @override
  void applyEffect(PlayerShip player) {
    final full = max(player.shieldLayers, player.maxShieldLayers);
    final most = player.maxShieldLayers + BalanceConfig.maxExtraShieldLayers;
    player.shieldLayers = max(full, min(full + 1, most));
    game.effects
      ..word(player.position, 'SHIELDS UP', color: color)
      ..ring(player.position, player.size.x * 2.2, color, width: 5);
  }

  /// A shield with a plus on it.
  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    final wide = radius * 0.9;
    final shield = Path()
      ..moveTo(center.dx, center.dy - radius * 1.1)
      ..lineTo(center.dx + wide, center.dy - radius * 0.7)
      ..quadraticBezierTo(
        center.dx + wide,
        center.dy + radius * 0.6,
        center.dx,
        center.dy + radius * 1.15,
      )
      ..quadraticBezierTo(
        center.dx - wide,
        center.dy + radius * 0.6,
        center.dx - wide,
        center.dy - radius * 0.7,
      )
      ..close();
    Holo.drawShape(
      canvas,
      shield,
      color: color,
      strokeWidth: 2,
      fillOpacity: 0.45,
      scanlines: false,
    );
    final arm = radius * 0.42;
    final plus = Paint()
      ..color = Holo.white
      ..strokeWidth = 2;
    canvas
      ..drawLine(center.translate(-arm, 0), center.translate(arm, 0), plus)
      ..drawLine(center.translate(0, -arm), center.translate(0, arm), plus);
  }

  static void init() => PowerUpFactory.register(
    ID,
    (at) => ShieldCellPowerUp(position: at),
    weight: 0.8,
  );
}
