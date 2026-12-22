import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/components/bosses/leviathan_boss.dart';
import 'package:space_shooter/components/bosses/mirage_boss.dart';
import 'package:space_shooter/components/bosses/singularity_boss.dart';
import 'package:space_shooter/components/bosses/timekeeper_boss.dart';
import 'package:space_shooter/components/bullet.dart';
import 'package:space_shooter/components/enemies/enemy_part.dart';
import 'package:space_shooter/components/enemy_bullet.dart';
import 'package:space_shooter/config/enemy_catalog.dart';
import 'package:space_shooter/game/content_registry.dart';
import 'package:space_shooter/game/space_shooter_game.dart';

import 'support/harness.dart';

/// A game where the player never shoots back, dies or blocks a hit.
Future<SpaceShooterGame> bootArena(WidgetTester t) async {
  final game = await bootEmptyGame(t);
  game.makePlayerImmortal();
  game.player
    ..targetRange = 0
    ..shieldLayers = 0
    ..maxShieldLayers = 0;
  return game;
}

Future<void> playUntil(WidgetTester t, bool Function() ready) async {
  for (int i = 0; i < 1500 && !ready(); i++) {
    await play(t, 1);
  }
  expect(ready(), isTrue, reason: 'it never happened');
}

List<EnemyPart> partsOf(SpaceShooterGame game) =>
    game.activeEnemies.whereType<EnemyPart>().toList();

Vector2 unit(double angle) => Vector2(cos(angle), sin(angle));

void main() {
  registerContent();

  test('bosses that share a wave both get their turn', () {
    for (final (wave, id) in [
      (10, MirageBoss.ID),
      (20, LeviathanBoss.ID),
      (30, SingularityBoss.ID),
      (40, TimekeeperBoss.ID),
    ]) {
      final seen = {
        for (int seed = 0; seed < 40; seed++)
          ...EnemyCatalog.bossesForWave(wave, Random(seed)),
      };
      expect(seen, hasLength(2));
      expect(seen, contains(id));
    }
  });

  group('mirage', () {
    Future<MirageBoss> start(WidgetTester t, SpaceShooterGame game) async {
      final boss =
          game.spawn(MirageBoss.ID, Vector2(0, -300), wave: 10) as MirageBoss;
      await playUntil(t, () => boss.copiesLeft > 0 && boss.presence == 1);
      return boss;
    }

    testWidgets('a copy breaks in three hits and bursts into shots', (t) async {
      final game = await bootArena(t);
      final boss = await start(t, game);
      expect(partsOf(game), hasLength(MirageBoss.copyCount));
      expect(boss.showsHealthBar, isFalse, reason: 'it would give it away');

      final full = boss.health;
      final copy = partsOf(game).first;
      final shotsBefore = game.world.children.whereType<EnemyBullet>().length;
      for (int hit = 0; hit < 3; hit++) {
        expect(copy.isDying, isFalse);
        copy.takeDamage(1);
      }
      expect(copy.isDying, isTrue);
      await play(t, 2);
      expect(
        game.world.children.whereType<EnemyBullet>().length,
        greaterThanOrEqualTo(shotsBefore + 8),
      );
      expect(boss.health, full);
      expect(boss.copiesLeft, 2);
      await closeGame(t);
    });

    testWidgets('is dazed without copies, then makes new ones', (t) async {
      final game = await bootArena(t);
      final boss = await start(t, game);
      final full = boss.health;
      boss.takeDamage(10);
      expect(boss.health, full - 10);

      for (final copy in partsOf(game)) {
        copy.takeDamage(1e9);
      }
      expect(boss.isDazed, isTrue);
      expect(boss.showsHealthBar, isTrue);
      boss.takeDamage(10);
      expect(boss.health, full - 10 - 10 * MirageBoss.dazedDamage);

      await playUntil(t, () => boss.copiesLeft == MirageBoss.copyCount);
      expect(boss.isDazed, isFalse);
      await closeGame(t);
    });

    testWidgets('cannot be hit at the moment of a swap', (t) async {
      final game = await bootArena(t);
      final boss = await start(t, game);
      await playUntil(t, () => boss.presence < 0.3);
      final full = boss.health;
      boss.takeDamage(50);
      expect(boss.health, full);
      expect(boss.isTargetable, isFalse);
      await closeGame(t);
    });
  });

  group('leviathan', () {
    testWidgets('only the tail can be hurt, and it costs the head', (t) async {
      final game = await bootArena(t);
      final boss =
          game.spawn(LeviathanBoss.ID, Vector2(0, -300), wave: 20)
              as LeviathanBoss;
      await playSeconds(t, 1);
      expect(boss.segmentsLeft, LeviathanBoss.segmentCount);

      final open = partsOf(game).where((part) => part.isTargetable).toList();
      expect(open, hasLength(1));
      final tail = open.single;
      for (final plate in partsOf(game).where((part) => part != tail)) {
        plate.takeDamage(1e9);
        expect(plate.health, plate.maxHealth);
      }

      final full = boss.health;
      boss.takeDamage(100);
      expect(boss.health, closeTo(full - 100 * LeviathanBoss.armour, 0.01));
      final before = boss.health;
      tail.takeDamage(1e9);
      expect(boss.segmentsLeft, LeviathanBoss.segmentCount - 1);
      expect(
        boss.health,
        closeTo(before - boss.maxHealth * LeviathanBoss.segmentHealth, 0.01),
      );
      expect(partsOf(game).where((part) => part.isTargetable), hasLength(1));
      await closeGame(t);
    });

    testWidgets('a short body makes it furious and open', (t) async {
      final game = await bootArena(t);
      final boss =
          game.spawn(LeviathanBoss.ID, Vector2(0, -300), wave: 20)
              as LeviathanBoss;
      await playSeconds(t, 0.5);
      while (boss.segmentsLeft > LeviathanBoss.shortBody) {
        expect(boss.isTargetable, isFalse);
        partsOf(game)
            .firstWhere((part) => part.isTargetable && !part.isDying)
            .takeDamage(1e9);
      }
      expect(boss.isFurious, isTrue);
      expect(boss.isTargetable, isTrue);
      final before = boss.health;
      boss.takeDamage(100);
      expect(boss.health, closeTo(before - 100, 0.01));
      boss.takeDamage(1e9);
      await play(t, 3);
      expect(game.activeEnemies, isEmpty);
      expect(game.statsManager.bossesKilled, 1);
      await closeGame(t);
    });

    testWidgets('the body follows the head', (t) async {
      final game = await bootArena(t);
      final boss = game.spawn(LeviathanBoss.ID, Vector2(0, -300), wave: 20);
      await playSeconds(t, 6);
      Vector2 ahead = boss.position;
      for (final part in partsOf(game)) {
        final gap = part.position.distanceTo(ahead);
        expect(gap, greaterThan(boss.size.x * 0.25));
        expect(gap, lessThan(boss.size.x * 0.6));
        ahead = part.position;
      }
      await closeGame(t);
    });
  });

  group('singularity', () {
    Future<SingularityBoss> start(WidgetTester t, SpaceShooterGame game) async {
      final boss =
          game.spawn(SingularityBoss.ID, Vector2(0, -170), wave: 30)
              as SingularityBoss;
      await playSeconds(t, 1);
      return boss;
    }

    testWidgets('pulls the player, who can still fly away', (t) async {
      final game = await bootArena(t);
      final boss = await start(t, game);
      expect(boss.pullSpeed, greaterThan(0));
      final still = game.player.position.clone();
      await play(t, 20);
      expect(game.player.position.y, lessThan(still.y));

      game.player.handleKeyDown(LogicalKeyboardKey.keyS);
      var distance = boss.distanceToPlayer;
      for (int i = 0; i < 10; i++) {
        await play(t, 10);
        expect(boss.pullSpeed, lessThan(game.player.moveSpeed * 0.5));
        expect(boss.distanceToPlayer, greaterThan(distance));
        distance = boss.distanceToPlayer;
      }
      await closeGame(t);
    });

    testWidgets('bends shots that pass near without removing them', (t) async {
      final game = await bootArena(t);
      final boss = await start(t, game);
      Bullet shootAt(Vector2 offset) {
        final bullet = Bullet(
          position: boss.position + offset,
          direction: Vector2(1, 0),
          damage: 0,
          speed: 400,
        );
        game.world.add(bullet);
        return bullet;
      }

      final near = shootAt(Vector2(-60, 90));
      final far = shootAt(Vector2(-60, 400));
      await play(t, 6);
      expect(near.direction.y, lessThan(-0.05), reason: 'drawn to the hole');
      expect(near.direction.length, closeTo(1, 0.001));
      expect(near.isMounted, isTrue);
      expect(far.direction.y, 0);
      await closeGame(t);
    });

    for (final (place, offset, isHurt) in [
      ('in the gap', 0.0, false),
      ('at the edge of the gap', 0.35, false),
      ('just outside the gap', 0.5, true),
      ('on the far side', pi, true),
    ]) {
      testWidgets('ring $place ${isHurt ? 'hurts' : 'is safe'}', (t) async {
        final game = await bootArena(t);
        final boss = await start(t, game);
        await playUntil(t, () => boss.isCollapsing);
        expect(boss.pullSpeed, 0);
        await playUntil(t, () => !boss.isCollapsing);
        expect(boss.isWeak, isTrue);
        game.player.position =
            boss.position + unit(boss.gapAngle + offset) * 150;
        final health = game.player.health;
        await playSeconds(t, 1.2);
        expect(game.player.health, isHurt ? lessThan(health) : health);
        if (isHurt) expect(game.player.lastHitBy, 'Singularity');
        await closeGame(t);
      });
    }

    testWidgets('takes more damage while it is weak', (t) async {
      final game = await bootArena(t);
      final boss = await start(t, game);
      var before = boss.health;
      boss.takeDamage(100);
      expect(boss.health, before - 100);
      await playUntil(t, () => boss.isCollapsing);
      before = boss.health;
      boss.takeDamage(100);
      expect(boss.health, before - 100 * SingularityBoss.weakDamage);
      await closeGame(t);
    });
  });

  group('timekeeper', () {
    testWidgets('beams only hurt once they are solid', (t) async {
      final game = await bootArena(t);
      final boss =
          game.spawn(TimekeeperBoss.ID, Vector2(0, -200), wave: 40)
              as TimekeeperBoss;
      await playUntil(t, () => boss.isWarmingUp);
      // The hour hand stands a quarter turn clockwise from the player.
      final way = -boss.toPlayer;
      final lane = Vector2(way.y, -way.x);
      final health = game.player.health;
      while (boss.isWarmingUp) {
        game.player.position = boss.position + lane * 130;
        await play(t, 1);
      }
      expect(game.player.health, health);
      await play(t, 5);
      expect(game.player.health, lessThan(health));
      expect(game.player.lastHitBy, 'Timekeeper');
      await closeGame(t);
    });

    testWidgets('rewinds once, to where it was, with some health', (t) async {
      final game = await bootArena(t);
      final boss =
          game.spawn(TimekeeperBoss.ID, Vector2(0, -200), wave: 40)
              as TimekeeperBoss;
      await playSeconds(t, 2);
      final past = boss.position.clone();
      await playSeconds(t, TimekeeperBoss.rewindSeconds);
      expect(boss.position.distanceTo(past), greaterThan(40));

      boss.takeDamage(boss.maxHealth * 0.55);
      await play(t, 2);
      expect(boss.isRewinding, isTrue);
      final low = boss.health;
      boss.takeDamage(100);
      expect(boss.health, low, reason: 'untouchable while time runs back');

      await playUntil(t, () => !boss.isRewinding);
      expect(boss.position.distanceTo(past), lessThan(30));
      expect(
        boss.health,
        closeTo(low + boss.maxHealth * TimekeeperBoss.rewindHeal, 0.01),
      );

      boss.takeDamage(boss.maxHealth * 0.3);
      await playSeconds(t, 0.5);
      expect(boss.isRewinding, isFalse);
      await closeGame(t);
    });
  });
}
