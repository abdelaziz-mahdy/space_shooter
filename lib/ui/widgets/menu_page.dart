import 'package:flutter/material.dart';

import '../game_theme.dart';
import 'space_backdrop.dart';

/// Full-screen page opened from the menu: a title with a back button, optional
/// tabs, and content kept to a readable width.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key, required this.title, required this.tabs});

  final String title;

  /// Tab names with their content. A single one is shown without a tab bar.
  final List<(String, Widget)> tabs;

  static const double _maxWidth = 840;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: tabs.length,
    child: Scaffold(
      body: SpaceBackdrop(
        sector: 1,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
                    child: Row(
                      spacing: 4,
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: withClick(
                            () => Navigator.of(context).pop(),
                          ),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Expanded(child: Text(title, style: UiText.title)),
                      ],
                    ),
                  ),
                  if (tabs.length > 1)
                    TabBar(
                      isScrollable: tabs.length > 3,
                      tabAlignment: tabs.length > 3 ? TabAlignment.start : null,
                      tabs: [for (final (name, _) in tabs) Tab(text: name)],
                    ),
                  Expanded(
                    child: TabBarView(
                      children: [for (final (_, content) in tabs) content],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Centred icon and text for a list that is empty or failed to load.
class ListMessage extends StatelessWidget {
  const ListMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(icon, size: 48, color: UiColors.muted),
          const SizedBox(height: 12),
          Text(title, style: UiText.heading, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            detail,
            style: UiText.body.copyWith(color: UiColors.muted),
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: withClick(onRetry!),
              child: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}
