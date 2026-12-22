import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/combat/combat.dart';
import 'package:space_shooter/config/balance_config.dart';
import 'package:space_shooter/factories/power_up_factory.dart';
import 'package:space_shooter/factories/weapon_factory.dart';
import 'package:space_shooter/game/content_registry.dart';
import 'package:space_shooter/upgrades/upgrade_factory.dart';

import 'support/harness.dart';

void main() {
  registerContent();

  group('XP', () {
    testWidgets('boosts and combos multiply it', (t) async {
      final game = await bootEmptyGame(t);
      game.levelManager
        ..xpToNextLevel = 10000
        ..addXP(10);
      expect(game.levelManager.currentXP, 10);
      game.player.xpMultiplier = 2;
      game.levelManager.addXP(10);
      expect(game.levelManager.currentXP, 30);
      for (int i = 0; i < 50; i++) {
        game.comboManager.addKill();
      }
      game.levelManager.addXP(10);
      expect(game.levelManager.currentXP, 60);
      await closeGame(t);
    });

    testWidgets('a big orb gives every level it is worth', (t) async {
      final game = await bootEmptyGame(t);
      var offers = 0;
      game.onShowUpgrade = () => offers++;
      game.levelManager.addXP(250);
      while (game.isPaused) {
        game.resume();
      }
      expect(offers, greaterThan(5));
      expect(game.levelManager.currentLevel, offers + 1);
      expect(
        game.levelManager.currentXP,
        lessThan(game.levelManager.xpToNextLevel),
      );
      await closeGame(t);
    });
  });

  testWidgets('pausing freezes the wave instead of restarting it', (t) async {
    final game = await bootEmptyGame(t);
    game.makePlayerImmortal();
    game.enemyManager
      ..currentWave = 24
      ..startSpawning();
    await playSeconds(t, 3);
    final spawned = game.enemyManager.enemiesSpawnedInWave;
    expect(spawned, greaterThan(2));
    game
      ..pause()
      ..resume();
    await t.pump(frame);
    expect(
      game.enemyManager.enemiesSpawnedInWave,
      greaterThanOrEqualTo(spawned),
    );
    expect(game.enemyManager.currentWave, 24);
    await closeGame(t);
  });

  testWidgets('waves run on past 50 without getting stuck', (t) async {
    final game = await bootEmptyGame(t);
    game.makePlayerImmortal();
    game.enemyManager
      ..currentWave = 54
      ..startSpawning();
    for (int i = 0; i < 1600 && game.enemyManager.currentWave < 61; i++) {
      await play(t, 12);
      if (game.isPaused) game.resume();
      for (final enemy in game.activeEnemies.toList()) {
        enemy.takeDamage(1e12);
      }
    }
    expect(game.enemyManager.currentWave, 61);
    expect(t.takeException(), isNull);
    await closeGame(t);
  });

  testWidgets('held keys are forgotten on pause', (t) async {
    final game = await bootEmptyGame(t);
    game.player.handleKeyDown(LogicalKeyboardKey.keyD);
    await play(t, 5);
    expect(game.player.position.x, greaterThan(0));
    game
      ..pause()
      ..resume();
    final x = game.player.position.x;
    await play(t, 10);
    expect(game.player.position.x, x);
    await closeGame(t);
  });

  testWidgets('restarting starts from a clean run', (t) async {
    final game = await bootEmptyGame(t);
    game.spawn('tank', Vector2(200, 0));
    game.player.damage = 500;
    await playSeconds(t, 1);
    game
      ..gameOver()
      ..restart();
    await play(t, 3);
    expect(game.player.damage, 10);
    expect(game.enemyManager.currentWave, 1);
    expect(game.statsManager.enemiesKilled, 0);
    expect(game.activeEnemies.length, lessThan(3));
    expect(game.isPaused, isFalse);
    await closeGame(t);
  });

  group('upgrades', () {
    testWidgets('each one changes something and none crashes', (t) async {
      final game = await bootEmptyGame(t);
      for (final upgrade in [
        ...UpgradeFactory.getAllUpgrades(),
        ...UpgradeFactory.getAllWeaponUnlocks(),
      ]) {
        expect(upgrade.changes, isNotEmpty, reason: upgrade.id);
        expect(upgrade.description, isNot(contains('.0 ')), reason: upgrade.id);
        upgrade.applyTo(game.player);
        expect(game.player.appliedUpgrades[upgrade.id], 1);
      }
      await playSeconds(t, 1);
      expect(t.takeException(), isNull);
      await closeGame(t);
    });

    testWidgets('IDs are unique', (t) async {
      final ids = UpgradeFactory.getAllUpgrades().map((u) => u.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    testWidgets('respect every cap however often they are taken', (t) async {
      final game = await bootEmptyGame(t);
      final player = game.player;
      for (int i = 0; i < 40; i++) {
        for (final upgrade in UpgradeFactory.getAllUpgrades()) {
          if (upgrade.canOffer(player)) upgrade.applyTo(player);
        }
      }
      expect(
        player.projectileCount,
        lessThanOrEqualTo(BalanceConfig.maxProjectileCount),
      );
      expect(player.critChance, lessThanOrEqualTo(BalanceConfig.maxCritChance));
      expect(player.critDamage, lessThanOrEqualTo(BalanceConfig.maxCritDamage));
      expect(
        player.orbitalCount,
        lessThanOrEqualTo(BalanceConfig.maxOrbitalDrones),
      );
      expect(player.lifesteal, lessThanOrEqualTo(BalanceConfig.maxLifesteal));
      expect(
        player.damageReduction,
        lessThanOrEqualTo(BalanceConfig.maxDamageReduction),
      );
      expect(
        player.shootInterval,
        greaterThanOrEqualTo(BalanceConfig.minShootInterval),
      );
      expect(
        player.enemyTimeScale,
        greaterThanOrEqualTo(BalanceConfig.minEnemyTimeScale),
      );
      expect(
        player.shieldRegenInterval,
        greaterThanOrEqualTo(BalanceConfig.minShieldRegenInterval),
      );
      await closeGame(t);
    });

    testWidgets('offers are different and usable', (t) async {
      final game = await bootEmptyGame(t);
      for (int i = 0; i < 100; i++) {
        final offer = game.levelManager.getRandomUpgrades(3);
        expect(offer.map((u) => u.id).toSet(), hasLength(3));
        expect(offer.every((u) => u.canOffer(game.player)), isTrue);
      }
      await closeGame(t);
    });

    testWidgets('Glass Cannon doubles damage exactly once', (t) async {
      final game = await bootEmptyGame(t);
      final before = game.player.attackDamage;
      UpgradeFactory.find('glass_cannon')!.applyTo(game.player);
      expect(game.player.attackDamage, before * 2);
      expect(game.player.maxHealth, 50);
      await closeGame(t);
    });

    testWidgets('Berserker Rage only works when hurt', (t) async {
      final game = await bootEmptyGame(t);
      final before = game.player.attackDamage;
      UpgradeFactory.find('berserker_rage')!.applyTo(game.player);
      expect(game.player.attackDamage, before);
      game.player.health = 20;
      expect(game.player.attackDamage, before * 1.5);
      await closeGame(t);
    });

    testWidgets('Vampiric Aura heals on close kills', (t) async {
      final game = await bootEmptyGame(t);
      UpgradeFactory.find('vampiric_aura')!.applyTo(game.player);
      game.player
        ..damage = 0
        ..health = 50;
      final near = game.spawn('square', Vector2(100, 0));
      await play(t, 2);
      near.takeDamage(1e9);
      expect(game.player.health, greaterThan(50));
      await closeGame(t);
    });
  });

  group('weapons', () {
    for (final id in WeaponFactory.getAllIds()) {
      testWidgets('$id damages a target at its own rate', (t) async {
        final game = await bootEmptyGame(t);
        game.makePlayerImmortal();
        final player = game.player;
        player.weaponManager
          ..unlockWeapon(id)
          ..switchWeapon(id);
        final targets = [
          for (final at in [
            Vector2(0, -190),
            Vector2(70, -200),
            Vector2(-80, -170),
          ])
            game.spawn('square', at, health: 1e7),
        ];
        final places = [for (final target in targets) target.position.clone()];
        for (int i = 0; i < 625; i++) {
          for (int k = 0; k < targets.length; k++) {
            targets[k].position.setFrom(places[k]);
          }
          await t.pump(frame);
        }
        final dealt = targets.fold(0.0, (sum, e) => sum + 1e7 - e.health);
        // Printed so the balance can be read off a test run.
        printOnFailure('$id ${dealt / 10} damage per second');
        // ignore: avoid_print
        print('DPS ${id.padRight(18)} ${(dealt / 10).toStringAsFixed(1)}');
        expect(dealt / 10, inInclusiveRange(8, 80));
        expect(t.takeException(), isNull);
        await closeGame(t);
      });
    }

    testWidgets('lightning never hits the same enemy twice', (t) async {
      final game = await bootEmptyGame(t);
      game.player.damage = 0;
      final a = game.spawn('square', Vector2(300, 0), health: 1000);
      final b = game.spawn('square', Vector2(350, 0), health: 1000);
      await play(t, 2);
      final before = b.health;
      Combat.chain(game, a, 100, 5);
      expect(b.health, before - 100);
      expect(a.health, 1000);
      await closeGame(t);
    });
  });

  testWidgets('every power-up can be picked up', (t) async {
    final game = await bootEmptyGame(t);
    for (final id in PowerUpFactory.getAllIds()) {
      game.notice.value = null;
      final item = PowerUpFactory.create(id, game.player.position.clone());
      expect(item.description, isNotEmpty);
      game.world.add(item);
      await play(t, 6);
      expect(item.isRemoved, isTrue, reason: '$id was not collected');
      expect(game.notice.value?.title, item.name);
    }
    await playSeconds(t, 15);
    expect(t.takeException(), isNull);
    await closeGame(t);
  });

  testWidgets('the death recap knows who did it', (t) async {
    final game = await bootEmptyGame(t);
    var over = false;
    game.onShowGameOver = () => over = true;
    game.player
      ..damage = 0
      ..shieldLayers = 0
      ..health = 5;
    game.spawn('square', Vector2(60, 0));
    await playSeconds(t, 2);
    expect(over, isTrue);
    expect(game.player.lastHitBy, 'Drifter');
    await closeGame(t);
  });
}
