import 'dart:ui';

import '../../buffs/buff.dart';
import '../../buffs/xp_surge_buff.dart';
import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import 'buff_power_up.dart';

/// Doubles all XP for a while.
class XpSurgePowerUp extends BuffPowerUp {
  XpSurgePowerUp({required super.position});

  @override
  Buff get buff => const XpSurgeBuff();

  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    Holo.drawShape(
      canvas,
      Holo.starPath(center, radius * 1.1, radius * 0.48, 5),
      color: color,
      strokeWidth: 2,
      fillOpacity: 0.6,
      scanlines: false,
    );
  }

  static void init() => PowerUpFactory.register(
    XpSurgeBuff.ID,
    (at) => XpSurgePowerUp(position: at),
    weight: 0.6,
  );
}
