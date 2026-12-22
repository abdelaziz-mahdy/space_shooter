import 'package:flutter/material.dart';

import '../managers/audio_manager.dart';
import 'game_theme.dart';
import 'widgets/game_panel.dart';

/// Shown while paused: sound, stats, and the ways out of a run.
class PauseMenu extends StatefulWidget {
  const PauseMenu({
    super.key,
    required this.onResume,
    required this.onViewStats,
    required this.onSurrender,
    required this.onMainMenu,
  });

  final VoidCallback onResume;
  final VoidCallback onViewStats;
  final VoidCallback onSurrender;
  final VoidCallback onMainMenu;

  @override
  State<PauseMenu> createState() => _PauseMenuState();
}

class _PauseMenuState extends State<PauseMenu> {
  Future<void> _toggleSound() async {
    await AudioManager().toggleMute();
    if (mounted) setState(() {});
  }

  Future<void> _surrender() async {
    final sure = await confirm(
      context,
      title: 'End this run?',
      message: 'Your score so far is saved.',
      stay: 'Keep playing',
      go: 'End run',
    );
    if (sure) widget.onSurrender();
  }

  Future<void> _leave() async {
    final sure = await confirm(
      context,
      title: 'Leave this run?',
      message: 'Your score will not be saved. To save it, end the run instead.',
      stay: 'Keep playing',
      go: 'Leave run',
    );
    if (sure) widget.onMainMenu();
  }

  @override
  Widget build(BuildContext context) {
    final isMuted = AudioManager().isMuted;
    return GamePanel(
      title: 'Paused',
      onClose: widget.onResume,
      actions: [
        OutlinedButton(
          onPressed: withClick(_leave),
          child: const Text('Main menu'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: withClick(widget.onResume),
          child: const Text('Resume'),
        ),
      ],
      child: Material(
        color: UiColors.raised,
        borderRadius: BorderRadius.circular(uiRadius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SwitchListTile(
              secondary: Icon(isMuted ? Icons.volume_off : Icons.volume_up),
              title: const Text('Sound'),
              value: !isMuted,
              onChanged: (_) => _toggleSound(),
            ),
            ListTile(
              leading: const Icon(Icons.query_stats),
              title: const Text('Stats and upgrades'),
              trailing: const Icon(Icons.chevron_right),
              onTap: withClick(widget.onViewStats),
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Surrender'),
              textColor: UiColors.danger,
              iconColor: UiColors.danger,
              onTap: withClick(_surrender),
            ),
          ],
        ),
      ),
    );
  }
}
