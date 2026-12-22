import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/game/space_shooter_game.dart';
import 'package:space_shooter/ui/codex_screen.dart';
import 'package:space_shooter/ui/game_over_screen.dart';
import 'package:space_shooter/ui/game_screen.dart';
import 'package:space_shooter/ui/game_theme.dart';
import 'package:space_shooter/ui/hud.dart';
import 'package:space_shooter/ui/leaderboard_screen.dart';
import 'package:space_shooter/ui/main_menu.dart';
import 'package:space_shooter/ui/pause_menu.dart';
import 'package:space_shooter/ui/stats_panel.dart';
import 'package:space_shooter/ui/upgrade_dialog.dart';

import 'support/harness.dart';

const Size phone = Size(390, 844);
const Size landscapePhone = Size(844, 390);
const Size desktop = Size(1280, 800);

Widget app(Widget home) => MaterialApp(
  theme: gameTheme(),
  home: home,
  routes: {'/menu': (_) => const SizedBox()},
);

/// The real game screen with the waves stopped and nothing on the field.
Future<SpaceShooterGame> openGame(WidgetTester t, {Size size = desktop}) async {
  await mockPlugins(t);
  useScreen(t, size);
  final game = SpaceShooterGame();
  await t.pumpWidget(app(GameScreen(game: game)));
  await waitForGame(t, game);
  await clearField(t, game);
  return game;
}

Future<void> settle(WidgetTester t) => playSeconds(t, 0.6);

void main() {
  testWidgets('Tab opens the stats and closing them resumes the same wave', (
    t,
  ) async {
    final game = await openGame(t);
    game.enemyManager.isSpawning = true;
    game.enemyManager.enemiesSpawnedInWave = 3;

    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await settle(t);
    expect(find.byType(StatsPanel), findsOneWidget);
    expect(game.isPaused, isTrue);

    await t.tap(find.byTooltip('Close'));
    await t.pump();
    expect(find.byType(StatsPanel), findsNothing);
    expect(game.isPaused, isFalse);
    expect(game.enemyManager.enemiesSpawnedInWave, 3);
    await closeGame(t);
  });

  testWidgets('the ship still steers after an overlay closes', (t) async {
    final game = await openGame(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(find.byType(PauseMenu), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(find.byType(PauseMenu), findsNothing);

    final before = game.player.position.x;
    await t.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    await playSeconds(t, 0.5);
    await t.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    expect(game.player.position.x, greaterThan(before + 20));
    await closeGame(t);
  });

  testWidgets('pause, stats, back to pause, resume', (t) async {
    final game = await openGame(t);
    await t.tap(find.byTooltip('Pause'));
    await settle(t);
    await t.tap(find.text('Stats and upgrades'));
    await settle(t);
    await t.tap(find.byTooltip('Close'));
    await settle(t);
    expect(find.byType(PauseMenu), findsOneWidget);
    await t.tap(find.text('Resume'));
    await t.pump();
    expect(game.isPaused, isFalse);
    await closeGame(t);
  });

  testWidgets('sound can be switched off and on', (t) async {
    final game = await openGame(t);
    await t.tap(find.byTooltip('Pause'));
    await settle(t);
    final before = game.audioManager.isMuted;
    await t.tap(find.text('Sound'));
    await settle(t);
    expect(game.audioManager.isMuted, !before);
    await t.tap(find.text('Sound'));
    await settle(t);
    expect(game.audioManager.isMuted, before);
    await closeGame(t);
  });

  testWidgets('surrender asks first, then ends and saves the run', (t) async {
    final game = await openGame(t);
    await t.tap(find.byTooltip('Pause'));
    await settle(t);
    await t.tap(find.text('Surrender'));
    await settle(t);
    await t.tap(find.text('Keep playing'));
    await settle(t);
    expect(game.isGameOver, isFalse);
    await t.tap(find.text('Surrender'));
    await settle(t);
    await t.tap(find.text('End run'));
    await settle(t);
    expect(find.byType(GameOverScreen), findsOneWidget);

    await t.tap(find.text('Play again'));
    await settle(t);
    expect(game.isGameOver, isFalse);
    expect(game.isPaused, isFalse);
    expect(find.byType(GameOverScreen), findsNothing);
    await closeGame(t);
  });

  testWidgets('a big orb gives one new set of cards per level', (t) async {
    final game = await openGame(t);
    game.levelManager.addXP(25); // 10 for level 2, 12 for level 3
    await settle(t);
    expect(find.text('Level 2'), findsWidgets);
    final first = t.state(find.byType(UpgradeDialog));

    Future<void> pickFirst() async {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 400)));
      await t.sendKeyEvent(LogicalKeyboardKey.digit1);
      await settle(t);
    }

    await pickFirst();
    expect(game.levelManager.currentLevel, 3);
    expect(t.state(find.byType(UpgradeDialog)), isNot(same(first)));
    await pickFirst();
    expect(find.byType(UpgradeDialog), findsNothing);
    expect(game.isPaused, isFalse);
    expect(game.player.appliedUpgrades.values.fold(0, (a, b) => a + b), 2);
    await closeGame(t);
  });

  testWidgets('a tap right as the cards appear picks nothing', (t) async {
    final game = await openGame(t, size: phone);
    game.levelManager.addXP(10);
    await t.pump();
    await t.tapAt(phone.center(Offset.zero));
    await t.pump();
    expect(find.byType(UpgradeDialog), findsOneWidget);
    expect(game.player.appliedUpgrades, isEmpty);
    await closeGame(t);
  });

  testWidgets('game over says what destroyed the ship', (t) async {
    final game = await openGame(t);
    game.player
      ..lastHitBy = 'Lancer'
      ..health = 0;
    game.gameOver();
    await settle(t);
    expect(find.text('Destroyed by Lancer'), findsOneWidget);
    await closeGame(t);
  });

  testWidgets('the HUD rebuilds about ten times a second', (t) async {
    final game = await openGame(t);
    int ticks = 0;
    game.hudClock.addListener(() => ticks++);
    await playSeconds(t, 2);
    expect(ticks, inInclusiveRange(15, 21));
    await closeGame(t);
  });

  for (final size in [phone, landscapePhone, desktop, const Size(320, 568)]) {
    final name = '${size.width.round()}x${size.height.round()}';

    testWidgets('every overlay fits on $name', (t) async {
      final game = await openGame(t, size: size);
      for (int i = 0; i < 6; i++) {
        game.comboManager.addKill();
      }
      game.spawn('gunship_boss', Vector2(0, -150));
      await playSeconds(t, 0.4);
      expect(find.byType(GameHud), findsOneWidget);
      await t.tap(find.byTooltip('Pause'));
      await settle(t);
      await t.tap(find.text('Stats and upgrades'));
      await settle(t);
      await t.tap(find.byTooltip('Close'));
      await settle(t);
      await t.tap(find.text('Resume'));
      await t.pump();
      game.levelManager.addXP(10);
      await settle(t);
      expect(find.byType(UpgradeDialog), findsOneWidget);
      game.gameOver();
      await settle(t);
      expect(find.byType(GameOverScreen), findsOneWidget);
      await closeGame(t);
    });

    testWidgets('every menu page fits on $name', (t) async {
      await mockPlugins(t);
      useScreen(t, size);
      for (final page in const [
        MainMenu(),
        LeaderboardScreen(),
        CodexScreen(),
      ]) {
        await t.pumpWidget(app(page));
        await settle(t);
      }
      for (final tab in ['Bosses', 'Enemies', 'Power-ups', 'Upgrades']) {
        await t.ensureVisible(find.widgetWithText(Tab, tab));
        await t.tap(find.widgetWithText(Tab, tab));
        await settle(t);
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('menus grow with larger system text', (t) async {
    await mockPlugins(t);
    useScreen(t, phone);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final page in const [MainMenu(), LeaderboardScreen(), CodexScreen()]) {
      await t.pumpWidget(app(page));
      await settle(t);
    }
    await t.pumpWidget(const SizedBox());
  });
}
