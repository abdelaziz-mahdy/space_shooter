import 'dart:ui';

import '../../buffs/buff.dart';
import '../../buffs/overdrive_buff.dart';
import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import 'buff_power_up.dart';

/// Doubles the fire rate for a while.
class OverdrivePowerUp extends BuffPowerUp {
  OverdrivePowerUp({required super.position});

  @override
  Buff get buff => const OverdriveBuff();

  /// Two arrowheads pointing up: faster.
  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    for (final shift in [-0.55, 0.35]) {
      final tip = center.translate(0, shift * radius);
      final arrow = Path()
        ..moveTo(tip.dx - radius * 0.8, tip.dy + radius * 0.6)
        ..lineTo(tip.dx, tip.dy - radius * 0.3)
        ..lineTo(tip.dx + radius * 0.8, tip.dy + radius * 0.6);
      Holo.drawShape(
        canvas,
        arrow,
        color: color,
        strokeWidth: 3,
        fillOpacity: 0,
        scanlines: false,
      );
    }
  }

  static void init() => PowerUpFactory.register(
    OverdriveBuff.ID,
    (at) => OverdrivePowerUp(position: at),
    weight: 0.7,
  );
}
