import 'package:flame/components.dart';

import '../game/space_shooter_game.dart';
import 'buff.dart';

/// Runs the player's timed buffs. Picking up a buff that is already active
/// restarts its timer instead of stacking.
class BuffManager extends Component with HasGameReference<SpaceShooterGame> {
  final List<ActiveBuff> active = [];

  void activate(Buff buff) {
    for (final entry in active) {
      if (entry.buff.id == buff.id) {
        entry.remaining = buff.duration;
        return;
      }
    }
    active.add(ActiveBuff(buff));
    buff.onStart(game.player);
  }

  bool isActive(String id) => active.any((entry) => entry.buff.id == id);

  double get fireSpeed => _product((buff) => buff.fireSpeed);
  double get damage => _product((buff) => buff.damage);
  double get moveSpeed => _product((buff) => buff.moveSpeed);
  double get xp => _product((buff) => buff.xp);
  double get enemyTime => _product((buff) => buff.enemyTime);
  bool get invulnerable => active.any((entry) => entry.buff.invulnerable);

  double _product(double Function(Buff) read) {
    double value = 1;
    for (final entry in active) {
      value *= read(entry.buff);
    }
    return value;
  }

  @override
  void update(double dt) {
    for (int i = active.length - 1; i >= 0; i--) {
      final entry = active[i];
      entry.remaining -= dt;
      if (entry.remaining <= 0) {
        active.removeAt(i);
        entry.buff.onEnd(game.player);
      }
    }
  }
}
