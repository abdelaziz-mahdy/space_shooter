import 'package:flutter/material.dart';

import '../components/enemies/base_enemy.dart';
import '../config/weapon_unlock_config.dart';
import '../game/game_notice.dart';
import '../game/space_shooter_game.dart';
import 'game_theme.dart';
import 'widgets/meter.dart';

/// Everything shown over the playfield: wave, boss health, score, combo,
/// ship status, active power-ups and short messages.
///
/// It listens to [SpaceShooterGame.hudClock], so it rebuilds ten times a
/// second instead of on every frame, and stands still while paused.
class GameHud extends StatelessWidget {
  const GameHud({super.key, required this.game, required this.onPause});

  final SpaceShooterGame game;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.all(12),
    child: Stack(
      fit: StackFit.expand,
      children: [
        // Touches go through to the game, except on the pause button.
        IgnorePointer(
          child: DefaultTextStyle.merge(
            style: const TextStyle(
              color: UiColors.text,
              shadows: [Shadow(blurRadius: 4), Shadow(blurRadius: 2)],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => ListenableBuilder(
                listenable: game.hudClock,
                builder: (context, _) =>
                    _layout(isCompact: constraints.maxWidth < compactWidth),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topRight,
          child: IconButton.filledTonal(
            tooltip: 'Pause',
            style: IconButton.styleFrom(
              backgroundColor: UiColors.surface.withValues(alpha: 0.8),
              foregroundColor: UiColors.text,
            ),
            onPressed: withClick(onPause),
            icon: const Icon(Icons.pause),
          ),
        ),
      ],
    ),
  );

  Widget _layout({required bool isCompact}) {
    final bosses = _BossBars(game);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _WaveStatus(game)),
            if (!isCompact) Expanded(flex: 2, child: bosses),
            Expanded(child: _ScoreStatus(game)),
            const SizedBox(width: 60),
          ],
        ),
        if (isCompact)
          Padding(padding: const EdgeInsets.only(top: 12), child: bosses),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _Messages(game),
        ),
        const Spacer(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: _ShipStatus(game)),
            Expanded(flex: isCompact ? 1 : 2, child: _Buffs(game)),
            if (!isCompact) const Spacer(),
          ],
        ),
      ],
    );
  }
}

class _WaveStatus extends StatelessWidget {
  const _WaveStatus(this.game);

  final SpaceShooterGame game;

  @override
  Widget build(BuildContext context) {
    final stats = game.statsManager;
    final isBossWave = game.enemyManager.isBossWave;
    final color = isBossWave ? UiColors.danger : UiColors.accent;
    final total = stats.enemiesInWave;
    // Summoned helpers count as kills too, so cap at the wave's own size.
    final killed = stats.enemiesKilledInWave.clamp(0, total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Wave ${stats.currentWave}', style: UiText.title),
        const SizedBox(height: 6),
        if (isBossWave)
          Text('Boss wave', style: UiText.label.copyWith(color: color))
        else ...[
          FractionallySizedBox(
            widthFactor: 0.8,
            child: Meter(value: total == 0 ? 0 : killed / total, color: color),
          ),
          const SizedBox(height: 4),
          Text('$killed of $total', style: UiText.label),
        ],
      ],
    );
  }
}

class _ScoreStatus extends StatelessWidget {
  const _ScoreStatus(this.game);

  final SpaceShooterGame game;

  @override
  Widget build(BuildContext context) {
    final stats = game.statsManager;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FittedBox(
          child: Text(
            '${stats.getCurrentScore()}',
            style: UiText.title.copyWith(color: UiColors.gold),
          ),
        ),
        Text(
          '${stats.getTimeAliveFormatted()}\n${stats.enemiesKilled} kills',
          style: UiText.label,
          textAlign: TextAlign.end,
        ),
        _Combo(game),
      ],
    );
  }
}

/// Kill streak and what it adds to XP. The bar is the time left to keep it.
class _Combo extends StatelessWidget {
  const _Combo(this.game);

  static const int _shownFrom = 5;

  final SpaceShooterGame game;

  @override
  Widget build(BuildContext context) {
    final combo = game.comboManager;
    if (combo.combo < _shownFrom) return const SizedBox.shrink();
    final heat = (combo.combo / 100).clamp(0.0, 1.0);
    final color = Color.lerp(UiColors.gold, UiColors.danger, heat)!;
    final bonus = ((combo.getXPMultiplier() - 1) * 100).round();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${combo.combo} combo',
              style: UiText.heading.copyWith(color: color),
            ),
            Text('+$bonus% XP', style: UiText.label),
            const SizedBox(height: 4),
            Meter(value: combo.getResetProgress(), color: color, height: 4),
          ],
        ),
      ),
    );
  }
}

/// One health bar per kind of boss; pieces of the same boss share theirs.
class _BossBars extends StatelessWidget {
  const _BossBars(this.game);

  final SpaceShooterGame game;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<BaseEnemy>>{};
    for (final boss in game.activeBosses) {
      groups.putIfAbsent(boss.typeId, () => []).add(boss);
    }
    return Column(
      spacing: 8,
      children: [
        for (final pieces in groups.values)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                Text(
                  pieces.first.displayName,
                  style: UiText.heading.copyWith(color: pieces.first.color),
                ),
                const SizedBox(height: 4),
                Meter(
                  value:
                      pieces.fold(0.0, (sum, boss) => sum + boss.health) /
                      pieces.fold(0.0, (sum, boss) => sum + boss.maxHealth),
                  color: pieces.first.color,
                  height: 10,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ShipStatus extends StatelessWidget {
  const _ShipStatus(this.game);

  final SpaceShooterGame game;

  @override
  Widget build(BuildContext context) {
    final player = game.player;
    final weapon = player.weaponManager.currentWeapon;
    final share = player.health / player.maxHealth;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${WeaponUnlockConfig.getIcon(weapon.id)} ${weapon.name}',
            style: UiText.label,
          ),
          const SizedBox(height: 6),
          Text(
            '${player.health.ceil()} / ${player.maxHealth.round()} health',
            style: UiText.label,
          ),
          const SizedBox(height: 2),
          Meter(
            value: share,
            color: share > 0.25 ? const Color(0xFF5CFF9D) : UiColors.danger,
          ),
          const SizedBox(height: 6),
          Text('Level ${game.levelManager.currentLevel}', style: UiText.label),
          const SizedBox(height: 2),
          Meter(
            value: game.levelManager.getXPProgress(),
            color: UiColors.accent,
            height: 4,
          ),
        ],
      ),
    );
  }
}

/// Active power-ups with the time they have left.
class _Buffs extends StatelessWidget {
  const _Buffs(this.game);

  final SpaceShooterGame game;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      for (final entry in game.buffs.active)
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 40,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: entry.progress,
                    color: entry.buff.color,
                    backgroundColor: UiColors.surface.withValues(alpha: 0.8),
                    strokeWidth: 3,
                  ),
                  Center(
                    child: Text(
                      entry.buff.icon,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text('${entry.remaining.ceil()} s', style: UiText.label),
          ],
        ),
    ],
  );
}

/// The latest [GameNotice]: a small toast, or a big title for a boss. Timed by
/// the game's clock, so a message never runs out during a pause.
class _Messages extends StatefulWidget {
  const _Messages(this.game);

  final SpaceShooterGame game;

  @override
  State<_Messages> createState() => _MessagesState();
}

class _MessagesState extends State<_Messages> {
  static const double _toastSeconds = 2.2;
  static const double _bossSeconds = 3;

  GameNotice? _shown;
  double _until = 0;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final latest = game.notice.value;
    if (latest != _shown) {
      _shown = latest;
      _until =
          game.gameTime + (latest is BossNotice ? _bossSeconds : _toastSeconds);
    }
    // Paused means a menu is on top, and big letters would shine through it.
    final isVisible = game.gameTime < _until && !game.isPaused;
    final notice = isVisible ? latest : null;
    return AnimatedSwitcher(
      duration: motion(context, 220),
      child: notice == null
          ? const SizedBox.shrink()
          : KeyedSubtree(
              key: ObjectKey(notice),
              child: notice is! BossNotice
                  ? _toast(notice)
                  : MediaQuery.sizeOf(context).height < shortHeight
                  ? _bossLine(notice)
                  : _boss(notice),
            ),
    );
  }

  Widget _boss(BossNotice notice) => Column(
    children: [
      FittedBox(
        child: Text(
          notice.title.toUpperCase(),
          style: UiText.hero.copyWith(color: notice.color, letterSpacing: 6),
        ),
      ),
      Text(notice.detail, style: UiText.heading),
      const SizedBox(height: 4),
      Text(notice.boss.tip, style: UiText.body, textAlign: TextAlign.center),
    ],
  );

  /// One line for short screens, where the full intro would cover the ship.
  Widget _bossLine(BossNotice notice) => Text(
    '${notice.title}: ${notice.boss.tip}',
    style: UiText.label.copyWith(color: notice.color),
    textAlign: TextAlign.center,
  );

  Widget _toast(GameNotice notice) => Center(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: UiColors.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(uiRadius),
        border: Border.all(color: notice.color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          if (notice.icon.isNotEmpty)
            Text(notice.icon, style: const TextStyle(fontSize: 22)),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notice.title,
                  style: UiText.heading.copyWith(color: notice.color),
                ),
                if (notice.detail.isNotEmpty)
                  Text(notice.detail, style: UiText.label),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
