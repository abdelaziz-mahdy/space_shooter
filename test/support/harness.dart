import 'dart:io';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_shooter/components/base_rendered_component.dart';
import 'package:space_shooter/components/enemies/base_enemy.dart';
import 'package:space_shooter/components/orbital_drone.dart';
import 'package:space_shooter/components/player_ship.dart';
import 'package:space_shooter/config/env_config.dart';
import 'package:space_shooter/factories/enemy_factory.dart';
import 'package:space_shooter/game/space_shooter_game.dart';

const Duration frame = Duration(milliseconds: 16);

/// Silence the plugins that have no implementation in tests.
Future<void> mockPlugins(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  for (final name in [
    'xyz.luan/audioplayers',
    'xyz.luan/audioplayers.global',
    'plugins.flutter.io/path_provider',
  ]) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel(name),
      (_) async => null,
    );
  }
  await EnvConfig.init();
}

void useScreen(WidgetTester t, Size size, {double pixelRatio = 1}) {
  t.view.physicalSize = size * pixelRatio;
  t.view.devicePixelRatio = pixelRatio;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

/// Advance [frames] frames of 16 ms.
Future<void> play(WidgetTester t, int frames) async {
  for (int i = 0; i < frames; i++) {
    await t.pump(frame);
  }
}

Future<void> playSeconds(WidgetTester t, double seconds) =>
    play(t, (seconds * 1000 / 16).round());

Future<void> waitForGame(WidgetTester t, SpaceShooterGame game) async {
  for (int i = 0; i < 60 && !game.hasLoaded; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await t.pump(frame);
  }
  expect(game.hasLoaded, isTrue, reason: 'the game did not finish loading');
  await t.pump(frame);
}

/// A running game with nothing in it but the player.
Future<SpaceShooterGame> bootEmptyGame(
  WidgetTester t, {
  Size size = const Size(1280, 800),
  double pixelRatio = 1,
}) async {
  await mockPlugins(t);
  useScreen(t, size, pixelRatio: pixelRatio);
  final game = SpaceShooterGame();
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: GameWidget(game: game),
    ),
  );
  await waitForGame(t, game);
  await clearField(t, game);
  return game;
}

/// Stop the waves and remove everything but the player and its drones.
Future<void> clearField(WidgetTester t, SpaceShooterGame game) async {
  game.enemyManager.stopSpawning();
  for (final child in game.world.children.toList()) {
    if (child is BaseRenderedComponent &&
        child is! PlayerShip &&
        child is! OrbitalDrone) {
      child.removeFromParent();
    }
  }
  await play(t, 2);
}

/// Take the game off the tree so its ticker stops.
Future<void> closeGame(WidgetTester t) => t.pumpWidget(const SizedBox());

extension GameTestHelpers on SpaceShooterGame {
  /// The player can't die, and level-ups don't pause the game.
  void makePlayerImmortal() {
    player
      ..maxHealth = 1e9
      ..health = 1e9;
    levelManager.xpToNextLevel = 1 << 40;
  }

  /// Put an enemy [offset] away from the player. [health] makes it a dummy.
  BaseEnemy spawn(String id, Vector2 offset, {int wave = 1, double? health}) {
    final enemy = EnemyFactory.create(
      id,
      player,
      wave,
      player.position + offset,
    );
    if (health != null) {
      enemy
        ..maxHealth = health
        ..health = health;
    }
    world.add(enemy);
    return enemy;
  }
}

/// Real fonts, so screenshots show text instead of boxes.
Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final path in files) {
      final file = File(path);
      if (!file.existsSync()) return;
      loader.addFont(
        Future.value(ByteData.view(file.readAsBytesSync().buffer)),
      );
    }
    await loader.load();
  }

  final fonts = '$root/bin/cache/artifacts/material_fonts';
  final roboto = [
    for (final weight in ['Regular', 'Medium', 'Bold'])
      '$fonts/Roboto-$weight.ttf',
  ];
  await family('Roboto', roboto);
  await family('FlutterTest', roboto);
  await family('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
  await family('Emoji', ['/System/Library/Fonts/Apple Color Emoji.ttc']);
}
