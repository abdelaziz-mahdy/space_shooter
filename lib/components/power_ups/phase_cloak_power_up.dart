import 'dart:math';
import 'dart:ui';

import '../../buffs/buff.dart';
import '../../buffs/phase_cloak_buff.dart';
import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import 'buff_power_up.dart';

/// Turns the ship into a ghost that nothing can hurt.
class PhaseCloakPowerUp extends BuffPowerUp {
  PhaseCloakPowerUp({required super.position});

  @override
  Buff get buff => const PhaseCloakBuff();

  /// A little ghost with a wavy hem and two eyes.
  @override
  void renderIcon(Canvas canvas, Offset center, double radius) {
    final wide = radius * 0.8;
    final hem = center.dy + radius;
    final ghost = Path()
      ..moveTo(center.dx - wide, hem)
      ..lineTo(center.dx - wide, center.dy - radius * 0.2)
      ..arcTo(
        Rect.fromCircle(
          center: center.translate(0, -radius * 0.2),
          radius: wide,
        ),
        pi,
        pi,
        false,
      )
      ..lineTo(center.dx + wide, hem);
    for (final x in [0.5, 0.0, -0.5, -1.0]) {
      final isDip = x == 0.5 || x == -0.5;
      ghost.lineTo(center.dx + wide * x, hem - (isDip ? radius * 0.4 : 0));
    }
    Holo.drawShape(
      canvas,
      ghost..close(),
      color: color,
      strokeWidth: 1.8,
      fillOpacity: 0.55,
      scanlines: false,
    );
    final eye = Paint()..color = Holo.white;
    for (final side in [-1, 1]) {
      canvas.drawCircle(
        center.translate(side * radius * 0.32, -radius * 0.2),
        radius * 0.17,
        eye,
      );
    }
  }

  static void init() => PowerUpFactory.register(
    PhaseCloakBuff.ID,
    (at) => PhaseCloakPowerUp(position: at),
    weight: 0.5,
  );
}
