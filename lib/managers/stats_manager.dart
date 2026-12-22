import 'package:flame/components.dart';

import '../game/space_shooter_game.dart';

/// Numbers of the current run, for the HUD, score and death recap.
class StatsManager extends Component with HasGameReference<SpaceShooterGame> {
  static const int scorePerKill = 10;
  static const int scorePerWave = 100;

  int enemiesKilled = 0;
  int bossesKilled = 0;
  double damageDealt = 0;
  double timeAlive = 0;
  int currentWave = 1;
  int enemiesInWave = 0;
  int enemiesKilledInWave = 0;

  void recordKill({required bool isBoss}) {
    enemiesKilled++;
    enemiesKilledInWave++;
    if (isBoss) bossesKilled++;
  }

  void startWave(int wave, int enemyCount) {
    currentWave = wave;
    enemiesInWave = enemyCount;
    enemiesKilledInWave = 0;
  }

  @override
  void update(double dt) => timeAlive += dt;

  String getTimeAliveFormatted() {
    final seconds = timeAlive.floor();
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
        '${(seconds % 60).toString().padLeft(2, '0')}';
  }

  int getCurrentScore() =>
      enemiesKilled * scorePerKill +
      (currentWave - 1) * scorePerWave +
      timeAlive.toInt();
}
