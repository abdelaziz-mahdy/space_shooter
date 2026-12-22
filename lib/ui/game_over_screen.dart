import 'package:flutter/material.dart';

import '../config/env_config.dart';
import '../game/space_shooter_game.dart';
import '../services/leaderboard_service.dart';
import '../services/score_service.dart';
import 'game_theme.dart';
import 'widgets/game_panel.dart';

/// End of a run: what happened, and a place to send the score.
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({
    super.key,
    required this.game,
    required this.onRestart,
    required this.onMainMenu,
  });

  final SpaceShooterGame game;
  final VoidCallback onRestart;
  final VoidCallback onMainMenu;

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> {
  /// Copied once: the numbers must not change if the game restarts.
  late final GameScore _result = _readResult();
  bool _isBest = false;

  @override
  void initState() {
    super.initState();
    _saveLocally();
  }

  GameScore _readResult() {
    final game = widget.game;
    return GameScore(
      score: game.statsManager.getCurrentScore(),
      wave: game.enemyManager.currentWave - 1,
      kills: game.statsManager.enemiesKilled,
      timeAlive: game.statsManager.timeAlive,
      timestamp: DateTime.now(),
      upgrades: Map.of(game.player.appliedUpgrades),
      weaponUsed: game.player.weaponManager.currentWeapon.id,
    );
  }

  Future<void> _saveLocally() async {
    final scores = ScoreService();
    await scores.loadScores();
    final best = scores.getBestScore();
    await scores.saveScore(_result);
    if (mounted && best != null && _result.score > best.score) {
      setState(() => _isBest = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final killer = widget.game.player.lastHitBy;
    final died = widget.game.player.health <= 0 && killer.isNotEmpty;
    return GamePanel(
      title: 'Game over',
      subtitle: died ? 'Destroyed by $killer' : null,
      maxWidth: EnvConfig.isLeaderboardEnabled ? 760 : 460,
      actions: [
        OutlinedButton(
          onPressed: withClick(widget.onMainMenu),
          child: const Text('Main menu'),
        ),
        FilledButton(
          onPressed: withClick(widget.onRestart),
          child: const Text('Play again'),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final recap = _recap();
          if (!EnvConfig.isLeaderboardEnabled) return recap;
          final submit = _SubmitScore(result: _result);
          return constraints.maxWidth > 560
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 32,
                  children: [
                    Expanded(child: recap),
                    Expanded(child: submit),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 24,
                  children: [recap, submit],
                );
        },
      ),
    );
  }

  Widget _recap() {
    final game = widget.game;
    final stats = [
      ('Waves cleared', '${_result.wave}'),
      ('Kills', '${_result.kills}'),
      ('Time', _result.formattedTime),
      ('Bosses beaten', '${game.statsManager.bossesKilled}'),
      ('Best combo', '${game.comboManager.highestCombo}'),
      ('Level', '${game.levelManager.currentLevel}'),
    ];
    return Column(
      children: [
        Text(
          '${_result.score}',
          style: UiText.hero.copyWith(color: UiColors.gold),
        ),
        Text(
          _isBest ? 'New best score!' : 'Score',
          style: UiText.label.copyWith(
            color: _isBest ? UiColors.gold : UiColors.muted,
          ),
        ),
        const SizedBox(height: 20),
        for (int row = 0; row < stats.length; row += 3)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value) in stats.skip(row).take(3))
                  Expanded(child: StatTile(label, value)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Expected global rank and the form that sends the score.
class _SubmitScore extends StatefulWidget {
  const _SubmitScore({required this.result});

  final GameScore result;

  @override
  State<_SubmitScore> createState() => _SubmitScoreState();
}

class _SubmitScoreState extends State<_SubmitScore> {
  static const int _maxNameLength = 20;
  static final RegExp _allowed = RegExp(r'^[a-zA-Z0-9\s]+$');

  final TextEditingController _name = TextEditingController();
  int? _rank;
  bool _isLoadingRank = true;
  bool _isSending = false;
  bool _isSent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadName();
    _predictRank();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadName() async {
    final saved = await LeaderboardService.getSavedPlayerName();
    if (mounted && saved != null && _name.text.isEmpty) _name.text = saved;
  }

  Future<void> _predictRank() async {
    final rank = await LeaderboardService.getPredictedRank(widget.result.score);
    if (!mounted) return;
    setState(() {
      // A slow prediction must not replace the real rank.
      if (!_isSent) _rank = rank;
      _isLoadingRank = false;
    });
  }

  String? _problemWith(String name) {
    if (name.isEmpty) return 'Enter a name first';
    if (!_allowed.hasMatch(name)) return 'Use only letters, numbers and spaces';
    return null;
  }

  Future<void> _send() async {
    final name = _name.text.trim();
    final problem = _problemWith(name);
    setState(() => _error = problem);
    if (problem != null || _isSending) return;

    setState(() => _isSending = true);
    final result = widget.result;
    final answer = await LeaderboardService.submitScore(
      LeaderboardEntry(
        playerName: name,
        score: result.score,
        wave: result.wave,
        kills: result.kills,
        timeAlive: result.timeAlive,
        upgrades: result.upgrades,
        weaponUsed: result.weaponUsed,
      ),
    );
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _isSent = answer.success;
      _rank = answer.entry?.rank ?? _rank;
      _error = answer.success ? null : answer.error;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Material(
        color: UiColors.raised,
        borderRadius: BorderRadius.circular(uiRadius),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(
            _isSent ? Icons.check_circle : Icons.emoji_events,
            color: _isSent ? UiColors.accent : UiColors.gold,
          ),
          title: Text(_rankText()),
          subtitle: const Text('See the leaderboard'),
          trailing: const Icon(Icons.chevron_right),
          onTap: withClick(
            () => Navigator.of(context).pushNamed('/leaderboard'),
          ),
        ),
      ),
      if (!_isSent) ...[
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          maxLength: _maxNameLength,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
          decoration: InputDecoration(
            labelText: 'Your name',
            errorText: _error,
            errorMaxLines: 2,
            counterText: '',
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: UiColors.accent),
                onPressed: _isSending ? null : withClick(_send),
                child: Text(_isSending ? 'Sending' : 'Submit score'),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  String _rankText() {
    final rank = _rank;
    if (_isSent) return rank == null ? 'Score sent' : 'Score sent · #$rank';
    if (_isLoadingRank) return 'Checking your rank';
    return rank == null ? 'Global leaderboard' : 'This would be #$rank';
  }
}
