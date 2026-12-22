import 'package:flutter/material.dart';

import '../models/changelog.dart';
import 'game_theme.dart';
import 'widgets/game_panel.dart';

/// What changed in one or more versions, newest first.
class ChangelogDialog extends StatelessWidget {
  const ChangelogDialog({super.key, required this.changelogs});

  final List<ChangelogEntry> changelogs;

  static Future<void> show(
    BuildContext context,
    List<ChangelogEntry> changelogs,
  ) async {
    if (changelogs.isEmpty) return;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (_) => ChangelogDialog(changelogs: changelogs),
    );
  }

  @override
  Widget build(BuildContext context) => GamePanel(
    title: "What's new",
    maxWidth: 620,
    onClose: () => Navigator.pop(context),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, entry) in changelogs.indexed) ...[
          if (i > 0) const Divider(height: 40),
          Text(entry.title, style: UiText.heading),
          Text('${entry.version} · ${entry.date}', style: UiText.small),
          for (final section in entry.sections) _section(section),
        ],
      ],
    ),
  );

  Widget _section(ChangelogSection section) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(
        section.emoji == null
            ? section.title
            : '${section.emoji} ${section.title}',
      ),
      for (final item in section.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text('•', style: UiText.body.copyWith(color: UiColors.muted)),
              Expanded(child: Text(item, style: UiText.body)),
            ],
          ),
        ),
    ],
  );
}
