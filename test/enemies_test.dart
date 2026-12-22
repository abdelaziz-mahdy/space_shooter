import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/components/bosses/boss.dart';
import 'package:space_shooter/components/enemies/enemy_part.dart';
import 'package:space_shooter/components/bosses/berserker_boss.dart';
import 'package:space_shooter/components/bosses/hydra_boss.dart';
import 'package:space_shooter/components/bosses/nexus_boss.dart';
import 'package:space_shooter/components/bosses/splitter_boss.dart';
import 'package:space_shooter/config/enemy_catalog.dart';
import 'package:space_shooter/factories/enemy_factory.dart';
import 'package:space_shooter/game/content_registry.dart';
import 'dart:math';

import 'support/harness.dart';

void main() {
  registerContent();

  group('every enemy', () {
    for (final id in EnemyFactory.getAllIds()) {
      testWidgets('$id fights for 12 seconds and dies cleanly', (t) async {
        final game = await bootEmptyGame(t);
        game.makePlayerImmortal();
        game.player.damage = 0;
        final enemy = game.spawn(id, Vector2(0, -300), wave: 50, health: 1e8);
        await playSeconds(t, 12);
        expect(t.takeException(), isNull);

        for (int i = 0; i < 40 && game.activeEnemies.isNotEmpty; i++) {
          for (final other in game.activeEnemies.toList()) {
            other.takeDamage(1e12);
          }
          await playSeconds(t, 0.5);
        }
        expect(game.activeEnemies, isEmpty);
        expect(enemy.isRemoved, isTrue);
        expect(t.takeException(), isNull);
        await closeGame(t);
      });
    }

    test('has a name, a description and a tip', () {
      for (final info in [...EnemyCatalog.enemies, ...EnemyCatalog.bosses]) {
        expect(info.name, isNotEmpty);
        expect(info.description, isNotEmpty);
        expect(info.tip, isNotEmpty);
      }
    });
  });

  group('boss waves', () {
    test('every fifth wave up to 50 has its own boss', () {
      final seen = <String>{};
      for (int wave = 5; wave <= 50; wave += 5) {
        seen.addAll(EnemyCatalog.bossesForWave(wave, Random(1)));
      }
      expect(seen, hasLength(10));
    });

    test('later waves only pick registered bosses, never twice', () {
      for (int seed = 0; seed < 50; seed++) {
        final ids = EnemyCatalog.bossesForWave(65, Random(seed), poolCount: 3);
        expect(ids.toSet(), hasLength(3));
        expect(ids.every(EnemyFactory.isRegistered), isTrue);
        expect(ids, isNot(contains(NexusBoss.ID)));
      }
    });
  });

  group('freeze slows', () {
    for (final id in ['triangle', 'scout', 'ranger', 'kamikaze', 'weaver']) {
      testWidgets(id, (t) async {
        final game = await bootEmptyGame(t);
        game.makePlayerImmortal();
        final enemy = game.spawn(id, Vector2(620, 0), wave: 10, health: 1e8);
        await play(t, 3);
        Vector2 from = enemy.position.clone();
        await play(t, 20);
        final free = enemy.position.distanceTo(from);
        enemy.applyFreeze(5);
        from = enemy.position.clone();
        await play(t, 20);
        expect(enemy.position.distanceTo(from), lessThan(free * 0.5));
        await closeGame(t);
      });
    }
  });

  testWidgets('hydra heart is safe until every head is gone', (t) async {
    final game = await bootEmptyGame(t);
    game.makePlayerImmortal();
    game.player.damage = 0;
    final hydra =
        game.spawn(HydraBoss.ID, Vector2(0, -300), wave: 45) as HydraBoss;
    await play(t, 10);
    final full = hydra.health;
    hydra.takeDamage(100);
    expect(hydra.health, full);
    expect(hydra.isTargetable, isFalse);
    for (final head in game.activeEnemies.whereType<EnemyPart>().toList()) {
      head.takeDamage(1e9);
    }
    await play(t, 2);
    expect(hydra.isOpen, isTrue);
    hydra.takeDamage(100);
    expect(hydra.health, full - 100);
    await playSeconds(t, 21);
    expect(hydra.headsAlive, greaterThan(0), reason: 'heads grow back');
    await closeGame(t);
  });

  testWidgets('splitter counts as one boss kill, on the last piece', (t) async {
    final game = await bootEmptyGame(t);
    game.makePlayerImmortal();
    game.player.damage = 0;
    game.spawn(SplitterBoss.ID, Vector2(0, -300), wave: 10);
    await play(t, 3);
    var pieces = 0;
    while (game.activeEnemies.isNotEmpty) {
      expect(game.statsManager.bossesKilled, 0);
      game.activeEnemies.first.takeDamage(1e9);
      pieces++;
      await play(t, 3);
    }
    expect(pieces, 7); // 1 + 2 + 4
    expect(game.statsManager.bossesKilled, 1);
    await closeGame(t);
  });

  testWidgets('nexus shows every form, whatever the damage', (t) async {
    final game = await bootEmptyGame(t);
    game.makePlayerImmortal();
    game.player.damage = 0;
    final nexus =
        game.spawn(NexusBoss.ID, Vector2(0, -300), wave: 50) as NexusBoss;
    await play(t, 3);
    nexus.takeDamage(1e9);
    expect(nexus.formNumber, 2);
    nexus.takeDamage(1e9);
    expect(nexus.formNumber, 2, reason: 'untouchable while it changes');
    await playSeconds(t, 2.2);
    nexus.takeDamage(1e9);
    expect(nexus.formNumber, 3);
    await playSeconds(t, 2.2);
    nexus.takeDamage(nexus.maxHealth * 0.2);
    await play(t, 3);
    expect(
      game.activeEnemies.whereType<Boss>().length,
      greaterThan(1),
      reason: 'calls old bosses for help',
    );
    await closeGame(t);
  });

  testWidgets('berserker gains one rage level per threshold', (t) async {
    final game = await bootEmptyGame(t);
    game.makePlayerImmortal();
    game.player.damage = 0;
    final boss =
        game.spawn(BerserkerBoss.ID, Vector2(0, -300), wave: 35)
            as BerserkerBoss;
    await play(t, 3);
    boss.takeDamage(boss.maxHealth * 0.45);
    expect(boss.rage, 1);
    boss.takeDamage(boss.maxHealth * 0.45);
    expect(boss.rage, 3);
    await closeGame(t);
  });
}
