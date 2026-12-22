import 'dart:math';

import 'package:flame/components.dart';

import '../config/balance_config.dart';
import '../game/game_notice.dart';
import '../game/space_shooter_game.dart';
import '../rendering/holographic.dart';

/// Kill streak: every kill within [resetTime] of the last adds one, and a
/// longer streak earns more XP.
class ComboManager extends Component with HasGameReference<SpaceShooterGame> {
  static const double resetTime = BalanceConfig.comboResetTime;
  static const List<int> milestones = [10, 25, 50, 100, 200, 500];

  int combo = 0;
  int highestCombo = 0;
  double timeSinceLastKill = 0;

  @override
  void update(double dt) {
    if (combo == 0) return;
    timeSinceLastKill += dt;
    if (timeSinceLastKill >= resetTime) combo = 0;
  }

  void addKill() {
    combo++;
    timeSinceLastKill = 0;
    highestCombo = max(highestCombo, combo);
    if (milestones.contains(combo)) {
      final bonus = ((getXPMultiplier() - 1) * 100).round();
      game
        ..announce(
          GameNotice(
            '$combo COMBO',
            detail: '+$bonus% XP',
            icon: '🔥',
            color: Holo.gold,
          ),
        )
        ..effects.ring(
          game.player.position,
          game.size.x * 0.25,
          Holo.gold,
          life: 0.6,
          width: 4,
        );
    }
  }

  double getXPMultiplier() =>
      1 +
      min(combo * BalanceConfig.comboXpPerKill, BalanceConfig.maxComboXpBonus);

  /// Share of the reset time left: 1 right after a kill, 0 when it runs out.
  double getResetProgress() =>
      combo == 0 ? 0 : max(0, 1 - timeSinceLastKill / resetTime);
}
