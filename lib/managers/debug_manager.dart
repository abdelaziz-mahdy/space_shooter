import 'package:flame/components.dart';

import '../components/player_ship.dart';
import '../factories/enemy_factory.dart';
import '../factories/power_up_factory.dart';
import '../game/space_shooter_game.dart';
import '../upgrades/upgrade_factory.dart';
import '../utils/game_logger.dart';

/// Testing ground: jump to waves, spawn anything, grant upgrades.
/// Only exists in debug builds.
class DebugManager extends Component with HasGameReference<SpaceShooterGame> {
  DebugManager({required this.player});

  final PlayerShip player;
  bool isInvincible = false;
  bool showHitboxes = false;

  void jumpToWave(int wave) {
    if (wave < 1) return;
    for (final enemy in game.activeEnemies.toList()) {
      enemy.removeFromParent();
    }
    game.enemyManager
      ..currentWave = wave
      ..startNextWave();
  }

  void spawnEnemy(String id, {Vector2? position}) => game.world.add(
    EnemyFactory.create(
      id,
      player,
      game.enemyManager.currentWave,
      position ?? _abovePlayer(),
      scale: game.entityScale,
    ),
  );

  void spawnPowerUp(String id) =>
      game.world.add(PowerUpFactory.create(id, _abovePlayer()));

  void grantUpgrade(String id) {
    final upgrade = UpgradeFactory.find(id);
    if (upgrade != null) return upgrade.applyTo(player);
    GameLogger.warning('No upgrade called $id', tag: 'DebugManager');
  }

  void addXP(int amount) => game.levelManager.addXP(amount);

  void addLoot(int amount) => game.dropXP(_abovePlayer(), amount);

  void toggleInvincibility() => isInvincible = !isInvincible;

  void toggleHitboxes() => showHitboxes = !showHitboxes;

  void healToFull() => player.health = player.maxHealth;

  void killAllEnemies() {
    for (final enemy in game.activeEnemies.toList()) {
      enemy.takeDamage(double.maxFinite, showDamageNumber: false);
    }
  }

  void changeWeapon(String id) => player.weaponManager
    ..unlockWeapon(id)
    ..switchWeapon(id);

  Vector2 _abovePlayer() => player.position + Vector2(0, -game.size.y * 0.3);
}
