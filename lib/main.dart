import 'package:flutter/material.dart';

import 'config/env_config.dart';
import 'ui/codex_screen.dart';
import 'ui/game_screen.dart';
import 'ui/game_theme.dart';
import 'ui/leaderboard_screen.dart';
import 'ui/main_menu.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EnvConfig.init();
  runApp(const GameApp());
}

class GameApp extends StatelessWidget {
  const GameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Space Shooter',
      debugShowCheckedModeBanner: false,
      theme: gameTheme(),
      initialRoute: '/',
      routes: {
        '/': (context) => const MainMenu(),
        '/game': (context) => const GameScreen(),
        '/leaderboard': (context) => const LeaderboardScreen(),
        '/codex': (context) => const CodexScreen(),
      },
    );
  }
}
