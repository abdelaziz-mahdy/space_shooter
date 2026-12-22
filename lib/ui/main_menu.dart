import 'package:flutter/material.dart';

import '../models/changelog.dart';
import '../services/score_service.dart';
import '../services/version_service.dart';
import '../utils/game_logger.dart';
import 'changelog_dialog.dart';
import 'game_theme.dart';
import 'widgets/space_backdrop.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  String? _version;
  int? _best;

  @override
  void initState() {
    super.initState();
    _checkForUpdates();
    _loadBest();
  }

  /// Show what changed the first time a new version runs.
  Future<void> _checkForUpdates() async {
    try {
      final versions = await VersionService.create();
      if (mounted) setState(() => _version = versions.getCurrentVersion());

      if (versions.hasNewVersion()) {
        final news = await ChangelogRepository.getChangelogsSince(
          versions.getLastSeenVersion()!,
        );
        if (mounted && news.isNotEmpty) {
          await ChangelogDialog.show(context, news);
        }
      }
      await versions.markCurrentVersionAsSeen();
      if (versions.isFirstLaunch()) await versions.markAsLaunched();
    } catch (e) {
      GameLogger.debug('Error checking for updates: $e', tag: 'MainMenu');
    }
  }

  Future<void> _loadBest() async {
    final scores = ScoreService();
    await scores.loadScores();
    if (mounted) setState(() => _best = scores.getBestScore()?.score);
  }

  Future<void> _showChangelog() async {
    final all = await ChangelogRepository.loadChangelogs();
    if (mounted) await ChangelogDialog.show(context, all);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SpaceBackdrop(
      child: SafeArea(
        minimum: const EdgeInsets.all(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < shortHeight;
            final title = _title(isShort: isShort);
            final actions = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: _actions(),
            );
            return Center(
              child: SingleChildScrollView(
                child: isShort
                    ? Row(
                        spacing: 32,
                        children: [
                          Expanded(child: title),
                          Expanded(child: Center(child: actions)),
                        ],
                      )
                    : Column(spacing: 56, children: [title, actions]),
              ),
            );
          },
        ),
      ),
    ),
  );

  Widget _title({required bool isShort}) => Column(
    children: [
      FittedBox(
        child: Text(
          'SPACE\nSHOOTER',
          textAlign: TextAlign.center,
          style: UiText.hero.copyWith(
            fontSize: isShort ? 52 : 72,
            height: 1,
            letterSpacing: 6,
            shadows: const [Shadow(color: UiColors.accent, blurRadius: 28)],
          ),
        ),
      ),
      if (_best case final best?) ...[
        const SizedBox(height: 20),
        Text(
          'Best score $best',
          style: UiText.heading.copyWith(color: UiColors.gold),
        ),
      ],
    ],
  );

  Widget _actions() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        autofocus: true,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
        onPressed: withClick(
          () => Navigator.of(context).pushReplacementNamed('/game'),
        ),
        child: const Text('Play', style: UiText.title),
      ),
      const SizedBox(height: 12),
      _link(Icons.emoji_events_outlined, 'Leaderboard', '/leaderboard'),
      const SizedBox(height: 12),
      _link(Icons.menu_book_outlined, 'Codex', '/codex'),
      const SizedBox(height: 12),
      TextButton(
        onPressed: withClick(_showChangelog),
        child: Text(
          _version == null ? "What's new" : "What's new in $_version",
        ),
      ),
    ],
  );

  Widget _link(IconData icon, String label, String route) =>
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: UiColors.surface.withValues(alpha: 0.7),
        ),
        onPressed: withClick(() => Navigator.of(context).pushNamed(route)),
        icon: Icon(icon),
        label: Text(label),
      );
}
