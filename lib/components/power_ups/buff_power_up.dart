import 'dart:ui';

import '../../buffs/buff.dart';
import '../player_ship.dart';
import 'base_power_up.dart';

/// Power-up that starts a timed [Buff]. Everything it says about itself comes
/// from the buff, so the capsule, the message and the HUD always agree.
abstract class BuffPowerUp extends BasePowerUp {
  BuffPowerUp({required super.position});

  Buff get buff;

  @override
  String get id => buff.id;
  @override
  String get name => buff.name;
  @override
  String get description => '${buff.description} for ${buff.duration.round()}s';
  @override
  String get icon => buff.icon;
  @override
  Color get color => buff.color;

  @override
  void applyEffect(PlayerShip player) => game.buffs.activate(buff);
}
