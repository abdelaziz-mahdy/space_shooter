import 'package:flutter/material.dart';

import '../game_theme.dart';

/// The one card used for every dialog and overlay: a title, an optional ✕, a
/// scrolling body and up to two buttons, "stop" on the left and "go" on the
/// right.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.onClose,
    this.actions = const [],
    this.maxWidth = 440,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final VoidCallback? onClose;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => FocusScope(
    autofocus: true,
    child: ColoredBox(
      color: UiColors.scrim,
      child: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: _Entrance(
              child: Material(
                color: UiColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(uiRadius + 6),
                  side: const BorderSide(color: UiColors.outline),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        child: child,
                      ),
                    ),
                    if (actions.isNotEmpty) _footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: UiText.title),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: UiText.body.copyWith(color: UiColors.muted),
                ),
            ],
          ),
        ),
        if (onClose != null)
          IconButton(
            tooltip: 'Close',
            onPressed: withClick(onClose!),
            icon: const Icon(Icons.close),
          )
        else
          const SizedBox(height: 48),
      ],
    ),
  );

  Widget _footer() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
    child: Row(
      spacing: 12,
      children: [for (final action in actions) Expanded(child: action)],
    ),
  );
}

/// Grows and fades a panel in.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: motion(context, 180),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
    ),
  );
}

/// Ask before something that can't be undone. True when the user goes ahead.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String stay,
  required String go,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => GamePanel(
        title: title,
        actions: [
          OutlinedButton(
            autofocus: true,
            onPressed: withClick(() => Navigator.pop(context, false)),
            child: Text(stay),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: UiColors.danger,
              foregroundColor: const Color(0xFF2B0008),
            ),
            onPressed: withClick(() => Navigator.pop(context, true)),
            child: Text(go),
          ),
        ],
        child: Text(message, style: UiText.body),
      ),
    ) ??
    false;

/// Small heading inside a panel.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Text(text, style: UiText.label.copyWith(color: UiColors.accent)),
  );
}

/// A name on the left and its value on the right.
class StatLine extends StatelessWidget {
  const StatLine(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: UiText.body.copyWith(color: UiColors.muted),
          ),
        ),
        Text(value, style: UiText.body.copyWith(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

/// A big number with its name underneath.
class StatTile extends StatelessWidget {
  const StatTile(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: UiText.heading),
      ),
      Text(label, style: UiText.small, textAlign: TextAlign.center),
    ],
  );
}
