import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, KeyEventResult;

import '../buffs/buff_manager.dart';
import '../collision/layered_broadphase.dart';
import '../components/enemies/base_enemy.dart';
import '../components/enemy_indicator.dart';
import '../components/loot.dart';
import '../components/player_ship.dart';
import '../config/balance_config.dart';
import '../effects/effects_layer.dart';
import '../effects/star_field.dart';
import '../managers/audio_manager.dart';
import '../managers/combo_manager.dart';
import '../managers/debug_manager.dart';
import '../managers/enemy_manager.dart';
import '../managers/level_manager.dart';
import '../managers/stats_manager.dart';
import '../ui/touch_joystick.dart';
import 'content_registry.dart';
import 'game_notice.dart';

class SpaceShooterGame extends FlameGame
    with HasCollisionDetection, KeyboardEvents {
  SpaceShooterGame() {
    collisionDetection = StandardCollisionDetection(
      broadphase: LayeredBroadphase(),
    );
  }

  /// How often the HUD refreshes; numbers changing faster can't be read.
  static const double _hudInterval = 0.1;

  late PlayerShip player;
  late EnemyManager enemyManager;
  late LevelManager levelManager;
  late StatsManager statsManager;
  late ComboManager comboManager;
  late AudioManager audioManager;
  late EffectsLayer effects;
  late BuffManager buffs;

  /// Only in debug builds.
  DebugManager? debugManager;

  bool isGameOver = false;
  bool isPaused = false;

  /// True once the first run is set up and the HUD can be shown.
  final ValueNotifier<bool> runReady = ValueNotifier(false);
  bool get hasLoaded => runReady.value;

  /// Ticks about ten times a second while playing; the HUD listens to it.
  final ValueNotifier<int> hudClock = ValueNotifier(0);

  /// Latest message to show over the playfield.
  final ValueNotifier<GameNotice?> notice = ValueNotifier(null);

  /// Everything shrinks a little on narrow screens.
  double entityScale = 1.0;

  /// Seconds played in this run, excluding pauses.
  double get gameTime => _gameTime;
  double _gameTime = 0;
  double _sinceHud = 0;

  final List<BaseEnemy> _enemies = [];
  final List<Loot> _loot = [];

  VoidCallback? onShowUpgrade;
  VoidCallback? onShowGameOver;

  @override
  Color backgroundColor() => const Color(0xFF000000);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    audioManager = AudioManager();
    await audioManager.initialize();
    registerContent();
    _startRun();
    runReady.value = true;
  }

  // === Enemies and loot ===

  /// Every enemy in the world, boss parts included. Don't modify.
  List<BaseEnemy> get activeEnemies => _enemies;

  Iterable<BaseEnemy> get activeBosses =>
      _enemies.where((enemy) => enemy.isBoss && !enemy.isDying);

  void registerEnemy(BaseEnemy enemy) => _enemies.add(enemy);

  void unregisterEnemy(BaseEnemy enemy) => _enemies.remove(enemy);

  /// Called once by every enemy the player destroys.
  void onEnemyKilled(BaseEnemy enemy) {
    statsManager.recordKill(isBoss: enemy.isBoss);
    comboManager.addKill();
    player.onKill(enemy);
  }

  /// Drop XP at [at], adding it to an orb that is already close by.
  void dropXP(Vector2 at, int amount) {
    const radius = BalanceConfig.lootMergeRadius;
    for (final orb in _loot) {
      if (orb.position.distanceToSquared(at) <= radius * radius) {
        orb.xpValue += amount;
        return;
      }
    }
    final orb = Loot(position: at, xpValue: amount);
    _loot.add(orb);
    world.add(orb);
  }

  void forgetLoot(Loot orb) => _loot.remove(orb);

  void collectAllLoot() {
    for (final orb in _loot) {
      orb.collect();
    }
  }

  // === Loop ===

  @override
  void update(double dt) {
    // After a stall, slow down instead of jumping everything forward.
    final step = min(dt, BalanceConfig.maxFrameTime);
    _gameTime += step;
    super.update(step);
    if (!hasLoaded) return;

    camera.viewfinder.position = player.position;
    _sinceHud += step;
    if (_sinceHud >= _hudInterval) {
      _sinceHud = 0;
      hudClock.value++;
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    camera.viewfinder.visibleGameSize = size;
    camera.viewport.position = size / 2;
  }

  void _startRun() {
    isGameOver = false;
    isPaused = false;
    _gameTime = 0;
    _enemies.clear();
    _loot.clear();
    entityScale = (size.x / 800.0).clamp(0.6, 1.0);

    player = PlayerShip(position: Vector2.zero(), scale: entityScale);
    effects = EffectsLayer();
    buffs = BuffManager();
    statsManager = StatsManager();
    levelManager = LevelManager();
    comboManager = ComboManager();
    enemyManager = EnemyManager(player: player)
      ..onWaveComplete = collectAllLoot;
    if (kDebugMode) debugManager = DebugManager(player: player);

    world.addAll([
      StarField(),
      buffs,
      statsManager,
      levelManager,
      comboManager,
      enemyManager,
      if (debugManager != null) debugManager!,
      player,
      effects,
    ]);

    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = size
      ..position = player.position;
    camera.viewport
      ..anchor = Anchor.center
      ..position = size / 2;
    camera.viewport.add(EnemyIndicator());
    if (_isTouchPlatform) camera.viewport.add(TouchJoystick());

    enemyManager.startSpawning();
  }

  /// On the web this reports the browser's system, so phones count too.
  bool get _isTouchPlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  // === Input ===

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (!hasLoaded || !PlayerShip.isMovementKey(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) player.handleKeyDown(event.logicalKey);
    if (event is KeyUpEvent) player.handleKeyUp(event.logicalKey);
    return KeyEventResult.handled;
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    // Keys released while the window is in the background are never reported.
    if (hasLoaded && state != AppLifecycleState.resumed) player.clearInput();
  }

  // === Run state ===

  void announce(GameNotice message) => notice.value = message;

  void pause() {
    if (isPaused) return;
    isPaused = true;
    player.clearInput();
    pauseEngine();
  }

  void resume() {
    if (!isPaused || isGameOver) return;
    isPaused = false;
    resumeEngine();
    levelManager.offerUpgradeIfReady();
  }

  void showUpgrades() {
    pause();
    onShowUpgrade?.call();
  }

  void gameOver() {
    if (isGameOver) return;
    isGameOver = true;
    pause();
    audioManager.playGameOver();
    onShowGameOver?.call();
  }

  void restart() {
    world.removeAll(world.children);
    camera.viewport.removeAll(camera.viewport.children);
    notice.value = null;
    _startRun();
    resumeEngine();
  }
}
