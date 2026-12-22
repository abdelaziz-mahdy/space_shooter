import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flame/components.dart' show Vector2;

import '../config/enemy_catalog.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/power_up_factory.dart';
import '../game/content_registry.dart';
import '../upgrades/upgrade.dart';
import '../upgrades/upgrade_factory.dart';
import 'game_theme.dart';
import 'widgets/menu_page.dart';
import 'widgets/ship_portrait.dart';

/// Everything in the game and how it works. All of it is read from the game's
/// own content, so new weapons and enemies appear here by themselves.
class CodexScreen extends StatefulWidget {
  const CodexScreen({super.key});

  @override
  State<CodexScreen> createState() => _CodexScreenState();
}

class _CodexScreenState extends State<CodexScreen>
    with SingleTickerProviderStateMixin {
  /// Drives the boss portraits.
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _seconds.value = elapsed.inMicroseconds / 1e6,
  );

  @override
  void initState() {
    super.initState();
    registerContent();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MenuPage(
    title: 'Codex',
    tabs: [
      ('Weapons', _entries(_weapons())),
      ('Bosses', _entries(_bosses())),
      ('Enemies', _entries(_enemies())),
      ('Power-ups', _entries(_powerUps())),
      ('Upgrades', _entries(_upgrades())),
    ],
  );

  Widget _entries(List<_Entry> entries) => ListView.separated(
    padding: const EdgeInsets.all(16),
    itemCount: entries.length,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (_, i) => entries[i],
  );

  List<_Entry> _weapons() => [
    for (final id in WeaponUnlockConfig.getAllWeaponIds())
      _Entry(
        picture: _Emoji(WeaponUnlockConfig.getIcon(id)),
        name: WeaponUnlockConfig.getDisplayName(id),
        note: WeaponUnlockConfig.getUnlockLevel(id) <= 1
            ? 'From the start'
            : 'From level ${WeaponUnlockConfig.getUnlockLevel(id)}',
        lines: WeaponUnlockConfig.getDetailedDescription(id).split('\n'),
      ),
  ];

  List<_Entry> _bosses() => [
    for (final boss in EnemyCatalog.bosses)
      _Entry(
        picture: ShipPortrait.enemy(boss.id, seconds: _seconds),
        pictureSize: 112,
        name: boss.name,
        color: boss.color,
        note: boss.waves.isEmpty
            ? 'After wave 50'
            : 'Wave ${boss.waves.join(', ')}',
        lines: [boss.description],
        tip: boss.tip,
      ),
  ];

  List<_Entry> _enemies() => [
    for (final enemy in EnemyCatalog.enemies)
      _Entry(
        picture: ShipPortrait.enemy(enemy.id),
        name: enemy.name,
        color: enemy.color,
        note: 'From wave ${enemy.firstWave}',
        lines: [enemy.description],
        tip: enemy.tip,
      ),
  ];

  List<_Entry> _powerUps() => [
    for (final powerUp in PowerUpFactory.getAllIds().map(
      (id) => PowerUpFactory.create(id, Vector2.zero()),
    ))
      _Entry(
        picture: ShipPortrait.powerUp(powerUp.id),
        name: powerUp.name,
        color: powerUp.color,
        lines: [powerUp.description],
      ),
  ];

  List<_Entry> _upgrades() => [
    for (final rarity in UpgradeRarity.values)
      for (final upgrade in UpgradeFactory.getAllUpgrades())
        if (upgrade.rarity == rarity)
          _Entry(
            picture: _Emoji(upgrade.icon),
            name: upgrade.name,
            color: rarity.color,
            note: switch (upgrade.weaponId) {
              null => rarity.name,
              final id =>
                '${rarity.name} · ${WeaponUnlockConfig.getDisplayName(id)}',
            },
            lines: upgrade.changes,
          ),
  ];
}

class _Emoji extends StatelessWidget {
  const _Emoji(this.symbol);

  final String symbol;

  @override
  Widget build(BuildContext context) =>
      Center(child: Text(symbol, style: const TextStyle(fontSize: 34)));
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.picture,
    required this.name,
    required this.lines,
    this.note,
    this.tip,
    this.color = UiColors.text,
    this.pictureSize = 64,
  });

  final Widget picture;
  final double pictureSize;
  final String name;
  final String? note;
  final List<String> lines;

  /// How to beat it.
  final String? tip;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: UiColors.surface.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(uiRadius),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        SizedBox.square(dimension: pictureSize, child: picture),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: UiText.heading.copyWith(color: color)),
              if (note != null) Text(note!, style: UiText.small),
              const SizedBox(height: 4),
              for (final line in lines) Text(line, style: UiText.body),
              if (tip != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Tip: $tip',
                    style: UiText.body.copyWith(color: UiColors.muted),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
