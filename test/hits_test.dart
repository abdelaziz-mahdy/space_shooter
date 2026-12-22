import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/buffs/stasis_buff.dart';
import 'package:space_shooter/components/bullet.dart';
import 'package:space_shooter/components/enemy_bullet.dart';
import 'package:space_shooter/components/loot.dart';
import 'package:space_shooter/config/enemy_catalog.dart';
import 'package:space_shooter/game/space_shooter_game.dart';

import 'support/harness.dart';

/// Keep every enemy exactly where it is.
void holdEnemies(SpaceShooterGame game) {
  game.buffs.activate(const StasisBuff());
  game.buffs.active.single.remaining = double.infinity;
}

/// Every hit that a player can see has to count, also on a slow phone where
/// a shot moves further than its own size between two frames.
void main() {
  Future<SpaceShooterGame> boot(WidgetTester t) async {
    final game = await bootEmptyGame(t);
    game.enemyManager.stopSpawning();
    game.player
      ..maxHealth = 1e9
      ..health = 1e9;
    return game;
  }

  for (final (speed, ms) in [
    (400.0, 16),
    (400.0, 33),
    (900.0, 16),
    (900.0, 33),
    (900.0, 50),
  ]) {
    testWidgets('shots at $speed px/s hit everything at $ms ms a frame', (
      t,
    ) async {
      final game = await boot(t);
      holdEnemies(game);
      final random = Random(1);
      final missed = <String>[];
      for (final info in EnemyCatalog.enemies) {
        await clearField(t, game);
        final enemy = game.spawn(info.id, Vector2(600, 0));
        await t.pump(frame);
        enemy.health = enemy.maxHealth = 1e12;
        final shots = <Bullet>[];
        for (int i = 0; i < 40; i++) {
          final direction = Vector2(1, 0)..rotate(random.nextDouble() * 2 * pi);
          final aside = (random.nextDouble() - 0.5) * 0.4 * enemy.size.x;
          shots.add(
            Bullet(
              position:
                  enemy.position -
                  direction * (enemy.size.x + 40 + random.nextDouble() * 40) +
                  Vector2(-direction.y, direction.x) * aside,
              direction: direction,
              damage: 1,
              speed: speed,
              pierce: 1000,
            ),
          );
        }
        game.world.addAll(shots);
        final flight = (enemy.size.x * 3 + 160) / speed;
        for (double time = 0; time < flight; time += ms / 1000) {
          await t.pump(Duration(milliseconds: ms));
        }
        final misses = shots.where((shot) => !shot.hitEnemies.contains(enemy));
        if (misses.isNotEmpty) missed.add('${info.name}: ${misses.length}/40');
      }
      expect(missed, isEmpty);
      await closeGame(t);
    });
  }

  testWidgets('a shot fired from inside an enemy hits it', (t) async {
    final game = await boot(t);
    holdEnemies(game);
    final boss = game.spawn('gunship_boss', Vector2(600, 0));
    await t.pump(frame);
    final shot = Bullet(
      position: boss.position.clone(),
      direction: Vector2(1, 0),
      damage: 1,
      speed: 400,
    );
    game.world.add(shot);
    await play(t, 3);
    expect(shot.hitEnemies, contains(boss));
    await closeGame(t);
  });

  testWidgets('a fast shot does not hit what it only passes by', (t) async {
    final game = await boot(t);
    holdEnemies(game);
    final enemy = game.spawn('square', Vector2(600, 0));
    await t.pump(frame);
    final shot = Bullet(
      position: enemy.position + Vector2(-150, enemy.size.y),
      direction: Vector2(1, 0),
      damage: 1,
      speed: 900,
    );
    game.world.add(shot);
    for (int i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 33));
    }
    expect(shot.hitEnemies, isEmpty);
    await closeGame(t);
  });

  testWidgets('fast enemy shots cannot skip past the ship', (t) async {
    final game = await boot(t);
    for (int i = 0; i < 20; i++) {
      final before = game.player.health;
      game.player.shieldLayers = 0;
      game.world.add(
        EnemyBullet(
          position: game.player.position + Vector2(-120.0 - i * 2, 0),
          direction: Vector2(1, 0),
          damage: 1000,
          speed: 420, // The fastest any enemy fires.
          source: 'Test',
        ),
      );
      for (int f = 0; f < 60; f++) {
        await t.pump(const Duration(milliseconds: 33));
      }
      expect(game.player.health, lessThan(before), reason: 'shot $i');
    }
    await closeGame(t);
  });

  testWidgets('orbs that reach the ship are always collected', (t) async {
    final game = await boot(t);
    game.levelManager.xpToNextLevel = 1 << 40;
    final orbs = [
      for (int i = 0; i < 40; i++)
        Loot(
          position:
              game.player.position +
              (Vector2(150.0 + i * 3, 0)..rotate(i * 0.7)),
          xpValue: 1,
        ),
    ];
    game.world.addAll(orbs);
    await t.pump(frame);
    for (final orb in orbs) {
      orb.collect();
    }
    await playSeconds(t, 2);
    expect(orbs.where((orb) => !orb.isRemoved), isEmpty);
    await closeGame(t);
  });

  testWidgets('a crit shot hits as wide as it is drawn', (t) async {
    Bullet shot({required bool crit}) => Bullet(
      position: Vector2.zero(),
      direction: Vector2(1, 0),
      damage: 1,
      speed: 0,
      crit: crit,
    );
    expect(shot(crit: true).size.x, shot(crit: false).size.x * 1.5);
  });

  testWidgets('one fast shot hits a row of enemies front to back', (t) async {
    final game = await boot(t);
    holdEnemies(game);
    final row = [
      for (int i = 0; i < 3; i++)
        game.spawn('scout', Vector2(600.0 + i * 12, 0)),
    ];
    await t.pump(frame);
    for (final enemy in row) {
      enemy.health = enemy.maxHealth = 1e6;
    }
    final shot = Bullet(
      position: Vector2(540, 0),
      direction: Vector2(1, 0),
      damage: 1,
      speed: 2400,
      pierce: 1,
    );
    game.world.add(shot);
    for (int i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(shot.hitEnemies.toList(), row.take(2).toList());
    expect(shot.isRemoved, isTrue);
    await closeGame(t);
  });

  testWidgets('every hit of a volley ends up in a damage number', (t) async {
    final game = await boot(t);
    final enemy = game.spawn('gunship_boss', Vector2(600, 0));
    await t.pump(frame);
    enemy.health = enemy.maxHealth = 1e6;
    enemy.takeDamage(10);
    enemy.takeDamage(7);
    expect(enemy.unshownDamage, 7);
    await playSeconds(t, 0.2);
    expect(enemy.unshownDamage, 0);
    await closeGame(t);
  });
}
