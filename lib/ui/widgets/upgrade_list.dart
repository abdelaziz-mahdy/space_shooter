import 'package:flutter/material.dart';

import '../../upgrades/upgrade.dart';
import '../../upgrades/upgrade_factory.dart';
import '../game_theme.dart';

/// Upgrades of a run as chips, rarest first. [counts] maps ID to how many.
class UpgradeList extends StatelessWidget {
  const UpgradeList(this.counts, {super.key});

  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final owned = <(Upgrade, int)>[
      for (final entry in counts.entries)
        // Old scores can contain upgrades that no longer exist.
        if (UpgradeFactory.find(entry.key) case final upgrade?)
          (upgrade, entry.value),
    ]..sort((a, b) => a.$1.rarity.weight.compareTo(b.$1.rarity.weight));

    if (owned.isEmpty) {
      return Text(
        'No upgrades yet',
        style: UiText.body.copyWith(color: UiColors.muted),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [for (final (upgrade, count) in owned) _chip(upgrade, count)],
    );
  }

  Widget _chip(Upgrade upgrade, int count) => Tooltip(
    message: upgrade.description,
    triggerMode: TooltipTriggerMode.tap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: UiColors.raised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: upgrade.rarity.color.withValues(alpha: 0.6)),
      ),
      child: Text(
        '${upgrade.icon} ${upgrade.name}${count > 1 ? '  ×$count' : ''}',
        style: UiText.label,
      ),
    ),
  );
}
