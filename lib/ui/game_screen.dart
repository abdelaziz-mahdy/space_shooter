import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/space_shooter_game.dart';
import 'game_over_screen.dart';
import 'game_theme.dart';
import 'hud.dart';
import 'pause_menu.dart';
import 'stats_panel.dart';
import 'testing_ground_overlay.dart';
import 'upgrade_dialog.dart';

/// The game with its HUD and at most one overlay on top.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.game});

  /// For tests; normally the screen creates its own game.
  @visibleForTesting
  final SpaceShooterGame? game;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final SpaceShooterGame game = widget.game ?? SpaceShooterGame();
  final FocusNode _gameFocus = FocusNode(debugLabel: 'game');

  /// Builds what is on top of the game right now; null while playing.
  Widget Function()? _overlay;

  @override
  void initState() {
    super.initState();
    game
      ..onShowUpgrade = (() => _show(_upgrades))
      ..onShowGameOver = (() => _show(_gameOver));
  }

  @override
  void dispose() {
    game
      ..onShowUpgrade = null
      ..onShowGameOver = null;
    if (game.hasLoaded) game.audioManager.stopMusic();
    _gameFocus.dispose();
    super.dispose();
  }

  void _show(Widget Function() overlay) {
    if (mounted) setState(() => _overlay = overlay);
  }

  void _pause() {
    if (!game.hasLoaded || _overlay != null) return;
    game.pause();
    _show(_pauseMenu);
  }

  void _openStats() {
    if (!game.hasLoaded || _overlay != null) return;
    game.pause();
    _show(() => _stats(onClose: _resume));
  }

  void _resume() {
    setState(() => _overlay = null);
    _gameFocus.requestFocus();
    // May open the next level-up straight away.
    game.resume();
  }

  void _restart() {
    setState(() => _overlay = null);
    _gameFocus.requestFocus();
    game.restart();
  }

  void _mainMenu() => Navigator.of(context).pushReplacementNamed('/');

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !game.hasLoaded) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (_overlay != null) {
      final canClose = _overlay != _upgrades && _overlay != _gameOver;
      if (key != LogicalKeyboardKey.escape || !canClose) {
        return KeyEventResult.ignored;
      }
      _resume();
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.keyP) {
      _pause();
    } else if (key == LogicalKeyboardKey.tab) {
      _openStats();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _upgrades() => UpgradeDialog(
    // A new level needs a new set of cards.
    key: ValueKey(game.levelManager.currentLevel),
    game: game,
    onPicked: _resume,
  );

  Widget _pauseMenu() => PauseMenu(
    onResume: _resume,
    onViewStats: () => _show(() => _stats(onClose: () => _show(_pauseMenu))),
    onSurrender: game.gameOver,
    onMainMenu: _mainMenu,
  );

  Widget _stats({required VoidCallback onClose}) =>
      StatsPanel(game: game, onClose: onClose);

  Widget _gameOver() =>
      GameOverScreen(game: game, onRestart: _restart, onMainMenu: _mainMenu);

  @override
  Widget build(BuildContext context) => PopScope(
    // Back pauses first, so a stray swipe can't throw a run away.
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _pause();
    },
    child: Scaffold(
      resizeToAvoidBottomInset: true,
      body: Focus(
        canRequestFocus: false,
        onKeyEvent: _onKey,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(game: game, focusNode: _gameFocus),
            ValueListenableBuilder(
              valueListenable: game.runReady,
              builder: (context, isReady, _) =>
                  isReady ? _hud() : const _Loading(),
            ),
            if (_overlay case final overlay?) overlay(),
          ],
        ),
      ),
    ),
  );

  Widget _hud() => Stack(
    fit: StackFit.expand,
    children: [
      GameHud(game: game, onPause: _pause),
      if (kDebugMode && _overlay == null) TestingGroundOverlay(game: game),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: UiColors.background,
    child: Center(
      child: CircularProgressIndicator(semanticsLabel: 'Loading the game'),
    ),
  );
}
