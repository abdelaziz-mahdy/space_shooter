import 'dart:math';
import 'dart:ui';

import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import '../player_ship.dart';
import 'base_power_up.dart';

/// Pulls in every XP orb on the map.
class MagnetPowerUp extends BasePowerUp {
  MagnetPowerUp({required super.position});

  static const String ID = 'magnet';

  @override
  String get id => ID;
  @override
  String get name => 'Magnet';
  @override
  String get description => 'Pulls in all XP on the map';
  @override
  String get icon => '🧲';
  @override
  Color get color => const Color(0xFFFF66FF);

  @override
  void applyEffect(PlayerShip player) => game.collectAllLoot();

  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    final path = Path()
      ..moveTo(center.dx - radius * 0.7, center.dy - radius)
      ..lineTo(center.dx - radius * 0.7, center.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius * 0.7),
        pi,
        -pi,
        false,
      )
      ..lineTo(center.dx + radius * 0.7, center.dy - radius);
    Holo.drawShape(
      canvas,
      path,
      color: color,
      strokeWidth: 3.5,
      fillOpacity: 0,
      scanlines: false,
    );
  }

  static void init() =>
      PowerUpFactory.register(ID, (at) => MagnetPowerUp(position: at));
}
