import 'dart:math';
import 'dart:ui';

import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/targeting_system.dart';
import '../player_ship.dart';
import 'base_power_up.dart';

/// Destroys regular enemies around the player and hurts bosses.
class BombPowerUp extends BasePowerUp {
  BombPowerUp({required super.position});

  static const String ID = 'bomb';
  static const double radius = 350;
  static const double bossShare = 0.15; // Of the boss's max health

  @override
  String get id => ID;
  @override
  String get name => 'Bomb';
  @override
  String get description => 'Clears nearby enemies';
  @override
  String get icon => '💣';
  @override
  Color get color => Holo.orange;

  @override
  void applyEffect(PlayerShip player) {
    game.effects
      ..ring(player.position, radius, Holo.white, life: 0.5, width: 8)
      ..ring(player.position, radius, color, life: 0.75, width: 14)
      ..burst(
        player.position,
        color,
        count: 60,
        speed: 520,
        life: 0.7,
        size: 8,
      );
    for (final enemy in TargetingSystem.findEnemiesInRadius(
      game: game,
      center: player.position,
      radius: radius,
    )) {
      enemy.takeDamage(
        enemy.isBoss ? enemy.maxHealth * bossShare : enemy.maxHealth * 2,
      ); // Enough to get through armour
    }
  }

  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    for (int i = 0; i < 8; i++) {
      final ray = Offset(cos(i * pi / 4), sin(i * pi / 4));
      Holo.drawLine(
        canvas,
        center + ray * radius * 0.45,
        center + ray * radius,
        color: color,
        width: 2.5,
      );
    }
    Holo.drawOrb(canvas, center, radius * 0.3, color);
  }

  static void init() =>
      PowerUpFactory.register(ID, (at) => BombPowerUp(position: at));
}
