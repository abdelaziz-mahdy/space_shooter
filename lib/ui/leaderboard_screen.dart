import 'package:flutter/material.dart';

import '../config/env_config.dart';
import '../config/weapon_unlock_config.dart';
import '../game/content_registry.dart';
import '../services/leaderboard_service.dart';
import '../services/score_service.dart';
import 'game_theme.dart';
import 'widgets/game_panel.dart';
import 'widgets/menu_page.dart';
import 'widgets/upgrade_list.dart';

/// Best runs: everyone's, and the ones played on this device.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) => MenuPage(
    title: 'Leaderboard',
    tabs: [
      if (EnvConfig.isLeaderboardEnabled)
        (
          'Global',
          const _RunList(
            load: _loadGlobal,
            emptyTitle: 'No scores yet',
            emptyDetail: 'Finish a run and submit it to be the first.',
          ),
        ),
      (
        'This device',
        const _RunList(
          load: _loadLocal,
          emptyTitle: 'No runs yet',
          emptyDetail: 'Your runs show up here after a game.',
        ),
      ),
    ],
  );

  static Future<List<_Run>> _loadGlobal() async {
    final result = await LeaderboardService.getTopScores(limit: 50);
    if (!result.success) throw const _LoadFailed();
    return [
      for (final (i, entry) in result.entries.indexed)
        _Run(
          rank: i + 1,
          name: entry.playerName,
          score: entry.score,
          wave: entry.wave,
          kills: entry.kills,
          time: entry.formattedTime,
          upgrades: entry.upgrades,
          weaponId: entry.weaponUsed,
          platform: entry.platform,
        ),
    ];
  }

  static Future<List<_Run>> _loadLocal() async {
    final scores = ScoreService();
    await scores.loadScores();
    final best = scores.getTopScores(50);
    return [
      for (final (i, score) in best.indexed)
        _Run(
          rank: i + 1,
          name: _dateOf(score.timestamp),
          score: score.score,
          wave: score.wave,
          kills: score.kills,
          time: score.formattedTime,
          upgrades: score.upgrades,
          weaponId: score.weaponUsed,
        ),
    ];
  }

  static String _dateOf(DateTime date) {
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(date.year, date.month, date.day)).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _LoadFailed implements Exception {
  const _LoadFailed();
}

/// One finished run, from either list.
class _Run {
  const _Run({
    required this.rank,
    required this.name,
    required this.score,
    required this.wave,
    required this.kills,
    required this.time,
    required this.upgrades,
    this.weaponId,
    this.platform,
  });

  final int rank;

  /// Player name, or the date for runs on this device.
  final String name;
  final int score;
  final int wave;
  final int kills;
  final String time;
  final Map<String, int> upgrades;
  final String? weaponId;
  final String? platform;

  static const Map<String, String> _platforms = {
    'ios': 'iOS',
    'android': 'Android',
    'macos': 'macOS',
    'windows': 'Windows',
    'linux': 'Linux',
    'web': 'web',
  };

  /// "macos-web" reads "macOS web".
  String? get platformName => platform
      ?.toLowerCase()
      .split('-')
      .map((part) => _platforms[part] ?? part)
      .join(' ');
}

class _RunList extends StatefulWidget {
  const _RunList({
    required this.load,
    required this.emptyTitle,
    required this.emptyDetail,
  });

  final Future<List<_Run>> Function() load;
  final String emptyTitle;
  final String emptyDetail;

  @override
  State<_RunList> createState() => _RunListState();
}

class _RunListState extends State<_RunList> with AutomaticKeepAliveClientMixin {
  late Future<List<_Run>> _runs = widget.load();

  @override
  bool get wantKeepAlive => true;

  Future<void> _reload() async {
    final next = widget.load();
    setState(() => _runs = next);
    // The list shows the failure itself.
    await next.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder(
      future: _runs,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ListMessage(
            icon: Icons.cloud_off,
            title: "Couldn't load scores",
            detail: 'Check your connection and try again.',
            onRetry: _reload,
          );
        }
        final runs = snapshot.data!;
        if (runs.isEmpty) {
          return ListMessage(
            icon: Icons.emoji_events_outlined,
            title: widget.emptyTitle,
            detail: widget.emptyDetail,
          );
        }
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: runs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _RunRow(runs[i]),
          ),
        );
      },
    );
  }
}

class _RunRow extends StatelessWidget {
  const _RunRow(this.run);

  static const List<Color> _medals = [
    UiColors.gold,
    Color(0xFFC9D4DE),
    Color(0xFFD9915B),
  ];

  final _Run run;

  @override
  Widget build(BuildContext context) {
    final medal = run.rank <= _medals.length ? _medals[run.rank - 1] : null;
    return Material(
      color: UiColors.surface.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(uiRadius),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: SizedBox(
          width: 36,
          child: Center(
            child: medal == null
                ? Text('${run.rank}', style: UiText.heading)
                : Icon(
                    Icons.emoji_events,
                    color: medal,
                    semanticLabel: 'Place ${run.rank}',
                  ),
          ),
        ),
        title: Text(
          run.name,
          style: UiText.heading,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Wave ${run.wave} · ${run.kills} kills · ${run.time}',
          style: UiText.label.copyWith(color: UiColors.muted),
        ),
        trailing: Text(
          '${run.score}',
          style: UiText.heading.copyWith(color: medal ?? UiColors.text),
        ),
        onTap: withClick(() => _showDetails(context)),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    registerContent();
    final weapon = run.weaponId;
    showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => GamePanel(
        title: run.name,
        subtitle: '#${run.rank} · ${run.score} points',
        onClose: () => Navigator.pop(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatLine('Waves cleared', '${run.wave}'),
            StatLine('Kills', '${run.kills}'),
            StatLine('Time', run.time),
            if (weapon != null && weapon.isNotEmpty)
              StatLine('Weapon', WeaponUnlockConfig.getDisplayName(weapon)),
            if (run.platformName case final name?) StatLine('Played on', name),
            const SectionTitle('Upgrades'),
            if (run.upgrades.isEmpty)
              Text(
                'None recorded',
                style: UiText.body.copyWith(color: UiColors.muted),
              )
            else
              UpgradeList(run.upgrades),
          ],
        ),
      ),
    );
  }
}
