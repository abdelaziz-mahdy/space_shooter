import 'dart:ui';

import '../../buffs/buff.dart';
import '../../buffs/stasis_buff.dart';
import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import 'buff_power_up.dart';

/// Stops all enemies and their shots for a moment.
class StasisPowerUp extends BuffPowerUp {
  StasisPowerUp({required super.position});

  @override
  Buff get buff => const StasisBuff();

  /// An hourglass.
  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    final wide = radius * 0.72;
    final glass = Path()
      ..moveTo(center.dx - wide, center.dy - radius)
      ..lineTo(center.dx + wide, center.dy - radius)
      ..lineTo(center.dx - wide, center.dy + radius)
      ..lineTo(center.dx + wide, center.dy + radius)
      ..close();
    Holo.drawShape(
      canvas,
      glass,
      color: color,
      strokeWidth: 2.2,
      fillOpacity: 0.5,
      scanlines: false,
    );
  }

  static void init() => PowerUpFactory.register(
    StasisBuff.ID,
    (at) => StasisPowerUp(position: at),
    weight: 0.5,
  );
}
