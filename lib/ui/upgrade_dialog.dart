import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/space_shooter_game.dart';
import '../upgrades/upgrade.dart';
import 'game_theme.dart';

/// Level-up: pick one of three upgrades by tapping a card or pressing 1-3.
class UpgradeDialog extends StatefulWidget {
  const UpgradeDialog({super.key, required this.game, required this.onPicked});

  final SpaceShooterGame game;
  final VoidCallback onPicked;

  @override
  State<UpgradeDialog> createState() => _UpgradeDialogState();
}

class _UpgradeDialogState extends State<UpgradeDialog> {
  static const int _choices = 3;

  /// A finger steering the ship must not pick a card that just appeared.
  static const Duration _guard = Duration(milliseconds: 350);

  static final List<LogicalKeyboardKey> _keys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
  ];

  late final List<Upgrade> _offers = widget.game.levelManager.getRandomUpgrades(
    _choices,
  );
  final Stopwatch _open = Stopwatch()..start();
  bool _picked = false;

  void _pick(Upgrade upgrade) {
    if (_picked || _open.elapsed < _guard) return;
    _picked = true;
    upgrade.applyTo(widget.game.player);
    widget.onPicked();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final index = _keys.indexOf(event.logicalKey);
    if (event is! KeyDownEvent || index < 0 || index >= _offers.length) {
      return KeyEventResult.ignored;
    }
    _pick(_offers[index]);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => FocusScope(
    child: Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: ColoredBox(
        color: UiColors.scrim,
        child: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= compactWidth;
              final isShort = constraints.maxHeight < shortHeight;
              final title = isShort ? UiText.title : UiText.hero;
              return Center(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 860 : 440),
                    child: Column(
                      children: [
                        Text(
                          'Level ${widget.game.levelManager.currentLevel}',
                          style: title.copyWith(color: UiColors.accent),
                        ),
                        const SizedBox(height: 4),
                        const Text('Choose an upgrade', style: UiText.heading),
                        SizedBox(height: isShort ? 12 : 24),
                        isWide ? _row(isShort: isShort) : _column(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _row({required bool isShort}) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        for (final (i, upgrade) in _offers.indexed)
          Expanded(child: _card(i, upgrade, isWide: true, isShort: isShort)),
      ],
    ),
  );

  Widget _column() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      for (final (i, upgrade) in _offers.indexed)
        _card(i, upgrade, isWide: false),
    ],
  );

  Widget _card(
    int index,
    Upgrade upgrade, {
    required bool isWide,
    bool isShort = false,
  }) => _UpgradeCard(
    upgrade: upgrade,
    owned: widget.game.player.appliedUpgrades[upgrade.id] ?? 0,
    shortcut: isWide ? '${index + 1}' : null,
    isWide: isWide,
    gap: isShort ? 8 : 16,
    onTap: withClick(() => _pick(upgrade)),
  );
}

class _UpgradeCard extends StatelessWidget {
  const _UpgradeCard({
    required this.upgrade,
    required this.owned,
    required this.isWide,
    required this.gap,
    required this.onTap,
    this.shortcut,
  });

  final Upgrade upgrade;
  final int owned;
  final bool isWide;

  /// Space around the icon of a wide card.
  final double gap;
  final VoidCallback onTap;

  /// Key that picks this card, shown where there is a keyboard.
  final String? shortcut;

  @override
  Widget build(BuildContext context) {
    final color = upgrade.rarity.color;
    final kind = upgrade is WeaponUnlockUpgrade
        ? 'New weapon'
        : upgrade.rarity.name;
    final label = Row(
      children: [
        Expanded(
          child: Text(
            owned > 0 ? '$kind · have $owned' : kind,
            style: UiText.label.copyWith(color: color),
          ),
        ),
        if (shortcut != null)
          Text(shortcut!, style: UiText.label.copyWith(color: UiColors.muted)),
      ],
    );
    final effects = [
      for (final change in upgrade.changes)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(change, style: UiText.body),
        ),
    ];
    return Material(
      color: Color.lerp(UiColors.surface, color, 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(uiRadius),
        side: BorderSide(color: color, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: isWide
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label,
                    SizedBox(height: gap),
                    Text(upgrade.icon, style: const TextStyle(fontSize: 44)),
                    SizedBox(height: gap),
                    Text(upgrade.name, style: UiText.heading),
                    ...effects,
                    const SizedBox(height: 8),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    Text(upgrade.icon, style: const TextStyle(fontSize: 36)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label,
                          Text(upgrade.name, style: UiText.heading),
                          ...effects,
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
