import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/enemy_catalog.dart';
import '../config/weapon_unlock_config.dart';
import '../factories/power_up_factory.dart';
import '../game/space_shooter_game.dart';
import '../managers/debug_manager.dart';
import '../upgrades/upgrade.dart';
import '../upgrades/upgrade_factory.dart';
import 'game_theme.dart';
import 'widgets/game_panel.dart';
import 'widgets/upgrade_list.dart';

/// Developer panel, only in debug builds: jump to waves, spawn anything, take
/// any upgrade. Its lists come from the game's content, so they never go stale.
class TestingGroundOverlay extends StatefulWidget {
  const TestingGroundOverlay({super.key, required this.game});

  final SpaceShooterGame game;

  @override
  State<TestingGroundOverlay> createState() => _TestingGroundOverlayState();
}

class _TestingGroundOverlayState extends State<TestingGroundOverlay> {
  final TextEditingController _wave = TextEditingController();
  bool _isOpen = false;

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  SpaceShooterGame get game => widget.game;

  @override
  Widget build(BuildContext context) {
    final debug = game.debugManager;
    if (debug == null) return const SizedBox.shrink();
    return SafeArea(
      minimum: const EdgeInsets.all(12),
      child: Align(
        alignment: Alignment.bottomRight,
        child: _isOpen
            ? _panel(debug)
            : IconButton.filledTonal(
                tooltip: 'Testing ground',
                onPressed: () => setState(() => _isOpen = true),
                icon: const Icon(Icons.science_outlined),
              ),
      ),
    );
  }

  Widget _panel(DebugManager debug) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400, maxHeight: 460),
    child: Material(
      color: UiColors.surface.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(uiRadius),
      clipBehavior: Clip.antiAlias,
      child: DefaultTabController(
        length: 4,
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: TabBar(
                    labelPadding: EdgeInsets.zero,
                    tabs: [
                      Tab(text: 'Wave'),
                      Tab(text: 'Spawn'),
                      Tab(text: 'Upgrade'),
                      Tab(text: 'Player'),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => setState(() => _isOpen = false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _page(_waveTab(debug)),
                  _page(_spawnTab(debug)),
                  _page(_upgradeTab(debug)),
                  _page(_playerTab(debug)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _page(List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    children: children,
  );

  Widget _buttons(
    Iterable<(String, VoidCallback)> actions, {
    int longPressRepeats = 1,
  }) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final (label, action) in actions)
        InkWell(
          onLongPress: longPressRepeats == 1
              ? null
              : () => setState(() {
                  for (int i = 0; i < longPressRepeats; i++) {
                    action();
                  }
                }),
          child: ActionChip(
            label: Text(label),
            onPressed: () => setState(action),
          ),
        ),
    ],
  );

  List<Widget> _waveTab(DebugManager debug) {
    void jump() {
      final wave = int.tryParse(_wave.text);
      if (wave == null || wave < 1) return;
      setState(() => debug.jumpToWave(wave));
      _wave.clear();
    }

    return [
      SectionTitle('Now on wave ${game.enemyManager.currentWave}'),
      TextField(
        controller: _wave,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => jump(),
        decoration: InputDecoration(
          labelText: 'Wave',
          suffixIcon: TextButton(onPressed: jump, child: const Text('Jump')),
        ),
      ),
      const SectionTitle('Boss waves'),
      _buttons([
        for (final wave in {
          for (final boss in EnemyCatalog.bosses) ...boss.waves,
        }.toList()..sort())
          ('Wave $wave', () => debug.jumpToWave(wave)),
      ]),
    ];
  }

  List<Widget> _spawnTab(DebugManager debug) => [
    const SectionTitle('Enemies'),
    _buttons([
      for (final enemy in EnemyCatalog.enemies)
        (enemy.name, () => debug.spawnEnemy(enemy.id)),
    ]),
    const SectionTitle('Bosses'),
    _buttons([
      for (final boss in EnemyCatalog.bosses)
        (boss.name, () => debug.spawnEnemy(boss.id)),
    ]),
    const SectionTitle('Power-ups'),
    _buttons([
      for (final id in PowerUpFactory.getAllIds())
        (id, () => debug.spawnPowerUp(id)),
    ]),
    const SizedBox(height: 16),
    OutlinedButton(
      onPressed: () => setState(debug.killAllEnemies),
      child: const Text('Kill all enemies'),
    ),
  ];

  List<Widget> _upgradeTab(DebugManager debug) => [
    const SectionTitle('Weapon'),
    _buttons([
      for (final id in WeaponUnlockConfig.getAllWeaponIds())
        (WeaponUnlockConfig.getDisplayName(id), () => debug.changeWeapon(id)),
    ]),
    for (final rarity in UpgradeRarity.values) ...[
      SectionTitle('${rarity.name} (hold for 5)'),
      _buttons([
        for (final upgrade in UpgradeFactory.getAllUpgrades())
          if (upgrade.rarity == rarity)
            (upgrade.name, () => debug.grantUpgrade(upgrade.id)),
      ], longPressRepeats: 5),
    ],
  ];

  List<Widget> _playerTab(DebugManager debug) {
    final player = game.player;
    return [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Invincible'),
        value: debug.isInvincible,
        onChanged: (_) => setState(debug.toggleInvincibility),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Show hitboxes'),
        value: debug.showHitboxes,
        onChanged: (_) => setState(debug.toggleHitboxes),
      ),
      _buttons([
        ('Heal', debug.healToFull),
        for (final amount in const [100, 500, 1000, 5000])
          ('+$amount XP', () => debug.addXP(amount)),
        for (final amount in const [100, 1000])
          ('Drop $amount XP', () => debug.addLoot(amount)),
      ]),
      const SectionTitle('Upgrades'),
      UpgradeList(player.appliedUpgrades),
    ];
  }
}
