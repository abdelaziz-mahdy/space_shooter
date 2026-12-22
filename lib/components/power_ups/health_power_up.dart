import 'dart:ui';

import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import '../player_ship.dart';
import 'base_power_up.dart';

/// Restores a share of max health.
class HealthPowerUp extends BasePowerUp {
  HealthPowerUp({required super.position});

  static const String ID = 'health';
  static const double healShare = 0.25;

  @override
  String get id => ID;
  @override
  String get name => 'Repair Kit';
  @override
  String get description => 'Heals ${(healShare * 100).round()}% of max health';
  @override
  String get icon => '💚';
  @override
  Color get color => Holo.green;

  @override
  void applyEffect(PlayerShip player) =>
      player.heal(player.maxHealth * healShare);

  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    Holo.drawLine(
      canvas,
      center.translate(0, -radius),
      center.translate(0, radius),
      color: color,
      width: 3.5,
    );
    Holo.drawLine(
      canvas,
      center.translate(-radius, 0),
      center.translate(radius, 0),
      color: color,
      width: 3.5,
    );
  }

  static void init() => PowerUpFactory.register(
    ID,
    (at) => HealthPowerUp(position: at),
    weight: 2.4,
  );
}
