import 'package:flutter/material.dart';

import '../managers/audio_manager.dart';
import '../rendering/holographic.dart';

/// Colours of every screen outside the playfield.
abstract final class UiColors {
  static const Color background = Holo.bg;
  static const Color surface = Color(0xFF0C1B29);
  static const Color raised = Color(0xFF142A3C);
  static const Color outline = Color(0xFF2A4A60);
  static const Color accent = Holo.teal;
  static const Color onAccent = Color(0xFF04211C);
  static const Color text = Holo.white;
  static const Color muted = Color(0xFFA3BACB);
  static const Color danger = Holo.danger;
  static const Color gold = Holo.gold;
  static const Color scrim = Color(0xC2030A12);
}

/// The type scale. Nothing on screen is smaller than [small].
abstract final class UiText {
  static const TextStyle hero = TextStyle(
    fontSize: 44,
    fontWeight: FontWeight.w800,
    height: 1.1,
  );
  static const TextStyle title = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const TextStyle heading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );
  static const TextStyle body = TextStyle(fontSize: 15, height: 1.35);
  static const TextStyle label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const TextStyle small = TextStyle(
    fontSize: 12,
    height: 1.35,
    color: UiColors.muted,
  );
}

/// Corner radius of cards, panels and buttons.
const double uiRadius = 14;

/// Below this width, screens stack instead of sitting side by side.
const double compactWidth = 640;

/// Below this height (a phone on its side) screens use two columns and the
/// boss intro shrinks to one line.
const double shortHeight = 480;

/// How long an animation runs; nothing when the system asks for less motion.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// [action] with the button sound.
VoidCallback withClick(VoidCallback action) => () {
  AudioManager().playButtonClick();
  action();
};

ThemeData gameTheme() {
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(uiRadius),
  );
  const buttonSize = Size(88, 50);
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: UiColors.accent,
      onPrimary: UiColors.onAccent,
      secondary: UiColors.accent,
      onSecondary: UiColors.onAccent,
      surface: UiColors.surface,
      onSurface: UiColors.text,
      onSurfaceVariant: UiColors.muted,
      outline: UiColors.outline,
      error: UiColors.danger,
    ),
    scaffoldBackgroundColor: UiColors.background,
    dividerColor: UiColors.outline,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        textStyle: buttonText,
        foregroundColor: UiColors.text,
        side: const BorderSide(color: UiColors.outline, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: UiColors.muted,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: UiColors.text,
      unselectedLabelColor: UiColors.muted,
      indicatorColor: UiColors.accent,
      dividerColor: UiColors.outline,
      labelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      unselectedLabelStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: UiColors.raised,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(uiRadius),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(uiRadius),
        borderSide: const BorderSide(color: UiColors.accent, width: 2),
      ),
    ),
  );
}
