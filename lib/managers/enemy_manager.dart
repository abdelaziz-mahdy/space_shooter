import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show VoidCallback;

import '../components/player_ship.dart';
import '../config/enemy_catalog.dart';
import '../effects/star_field.dart';
import '../factories/enemy_factory.dart';
import '../game/game_notice.dart';
import '../game/space_shooter_game.dart';

/// Runs the waves: what spawns, when, and when a wave is over.
class EnemyManager extends Component with HasGameReference<SpaceShooterGame> {
  EnemyManager({required this.player});

  static const int bossEvery = 5;
  static const double waveDelay = 0.3;

  final PlayerShip player;
  final Random random = Random();

  VoidCallback? onWaveComplete;

  int currentWave = 1;
  int enemiesSpawnedInWave = 0;
  int enemiesToSpawnInWave = 0;
  bool isSpawning = false;
  bool isWaveActive = false;
  bool isBossWave = false;

  double _spawnTimer = 0;
  double _waveTimer = 0;
  List<String> _bosses = const [];

  double get spawnInterval => max(0.3, 0.8 - currentWave * 0.02);

  void startSpawning() {
    isSpawning = true;
    startNextWave();
  }

  void stopSpawning() => isSpawning = false;

  /// Bosses after the last fixed boss wave come in groups.
  static int bossCountFor(int wave) => wave <= 50 ? 1 : (wave <= 60 ? 2 : 3);

  void startNextWave() {
    isWaveActive = true;
    enemiesSpawnedInWave = 0;
    _spawnTimer = 0;
    _waveTimer = 0;
    isBossWave = currentWave % bossEvery == 0;

    if (isBossWave) {
      _bosses = EnemyCatalog.bossesForWave(
        currentWave,
        random,
        poolCount: bossCountFor(currentWave),
      );
      enemiesToSpawnInWave = _bosses.length;
      game.audioManager.playBossAppear();
    } else {
      enemiesToSpawnInWave = 5 + currentWave;
    }
    game.statsManager.startWave(currentWave, enemiesToSpawnInWave);

    final sector = Sector.forWave(currentWave);
    if ((currentWave - 1) % Sector.wavesPerSector == 0) {
      game.announce(
        GameNotice(
          sector.name,
          detail: 'Wave $currentWave',
          color: sector.accent,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    if (!isSpawning) return;

    if (!isWaveActive) {
      _waveTimer += dt;
      if (_waveTimer >= waveDelay) startNextWave();
      return;
    }

    if (enemiesSpawnedInWave < enemiesToSpawnInWave) {
      _spawnTimer += dt;
      if (_spawnTimer < spawnInterval) return;
      _spawnTimer = 0;
      if (isBossWave) {
        _spawnBoss(_bosses[enemiesSpawnedInWave]);
      } else {
        game.world.add(
          EnemyFactory.createForWave(
            player,
            currentWave,
            getRandomSpawnPosition(),
            scale: game.entityScale,
          ),
        );
      }
      enemiesSpawnedInWave++;
      return; // The new enemy mounts next frame; don't judge the wave yet.
    }

    if (!game.activeEnemies.any((enemy) => enemy.countsForWave)) {
      isWaveActive = false;
      _waveTimer = 0;
      currentWave++;
      onWaveComplete?.call();
    }
  }

  void _spawnBoss(String id) {
    // Several bosses spread out instead of stacking on one spot.
    final slot = (enemiesSpawnedInWave + 0.5) / _bosses.length - 0.5;
    final position =
        player.position +
        Vector2(slot * game.size.x * 0.6, -game.size.y / 2 - 100);
    game.world.add(
      EnemyFactory.create(
        id,
        player,
        currentWave,
        position,
        scale: game.entityScale,
      ),
    );
    final info = EnemyCatalog.find(id);
    if (info is BossInfo) game.announce(BossNotice(info));
  }

  /// A point just outside a random screen edge.
  Vector2 getRandomSpawnPosition() {
    const margin = 50.0;
    final half = game.size / 2;
    final along = random.nextDouble() * 2 - 1;
    final sign = random.nextBool() ? 1.0 : -1.0;
    return player.position +
        (random.nextBool()
            ? Vector2(along * half.x, sign * (half.y + margin))
            : Vector2(sign * (half.x + margin), along * half.y));
  }
}
