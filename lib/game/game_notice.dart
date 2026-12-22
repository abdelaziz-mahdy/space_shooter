import 'dart:ui';

import '../config/enemy_catalog.dart';
import '../rendering/holographic.dart';

/// Short message the HUD shows over the playfield: a pickup, a combo
/// milestone, a new sector.
class GameNotice {
  const GameNotice(
    this.title, {
    this.detail = '',
    this.icon = '',
    this.color = Holo.teal,
  });

  final String title;
  final String detail;
  final String icon;
  final Color color;
}

/// A boss has arrived; the HUD gives it a full-width intro.
class BossNotice extends GameNotice {
  BossNotice(this.boss)
    : super(boss.name, detail: boss.title, color: boss.color);

  final BossInfo boss;
}
