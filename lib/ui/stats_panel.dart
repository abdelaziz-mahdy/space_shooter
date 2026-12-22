import 'package:flutter/material.dart';

import '../components/player_ship.dart';
import '../game/space_shooter_game.dart';
import 'widgets/game_panel.dart';
import 'widgets/upgrade_list.dart';

/// Every number of the ship and all upgrades taken so far.
class StatsPanel extends StatelessWidget {
  const StatsPanel({super.key, required this.game, required this.onClose});

  final SpaceShooterGame game;
  final VoidCallback onClose;

  static String _percent(double share) => '${(share * 100).round()}%';

  static String _number(double value) =>
      value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  @override
  Widget build(BuildContext context) {
    final player = game.player;
    final taken = player.appliedUpgrades.values.fold(0, (a, b) => a + b);
    return GamePanel(
      title: 'Your ship',
      subtitle:
          'Level ${game.levelManager.currentLevel} · '
          '${player.weaponManager.currentWeapon.name}',
      maxWidth: 680,
      onClose: onClose,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final attack = _section('Attack', _attack(player));
          final other = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _section('Defence', _defence(player)),
              _section('Utility', _utility(player)),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (constraints.maxWidth > 520)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 32,
                  children: [
                    Expanded(child: attack),
                    Expanded(child: other),
                  ],
                )
              else ...[
                attack,
                other,
              ],
              SectionTitle(taken == 0 ? 'Upgrades' : 'Upgrades ($taken)'),
              UpgradeList(player.appliedUpgrades),
            ],
          );
        },
      ),
    );
  }

  Widget _section(String title, List<(String, String)> lines) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title),
      for (final (label, value) in lines) StatLine(label, value),
    ],
  );

  List<(String, String)> _attack(PlayerShip player) {
    final weapon = player.weaponManager.currentWeapon;
    return [
      ('Damage per hit', _number(weapon.getDamage(player))),
      ('Shots per second', _number(1 / weapon.getInterval(player))),
      ('Projectiles', '${player.projectileCount}'),
      ('Critical chance', _percent(player.critChance)),
      ('Critical damage', _percent(player.critDamage)),
      ('Range', _number(player.targetRange)),
      ('Passes through', '${player.bulletPierce}'),
      if (player.explosionRadius > 0)
        ('Blast size', _number(player.explosionRadius)),
      if (player.homingStrength > 0) ('Homing', _number(player.homingStrength)),
      if (player.freezeChance > 0)
        ('Freeze chance', _percent(player.freezeChance)),
      if (player.bleedDamage > 0)
        ('Bleed per second', _number(player.bleedDamage)),
      if (player.chainCount > 0) ('Lightning jumps', '${player.chainCount}'),
      if (player.orbitalCount > 0) ('Drones', '${player.orbitalCount}'),
    ];
  }

  List<(String, String)> _defence(PlayerShip player) => [
    ('Health', '${player.health.ceil()} / ${player.maxHealth.round()}'),
    ('Shields', '${player.shieldLayers} / ${player.maxShieldLayers}'),
    ('Armour', _percent(player.damageReduction)),
    if (player.healthRegen > 0)
      ('Healing per second', _number(player.healthRegen)),
    if (player.lifesteal > 0) ('Lifesteal', _percent(player.lifesteal)),
    if (player.thornsPercent > 0) ('Thorns', _percent(player.thornsPercent)),
    if (player.resurrectionChance > 0)
      ('Revive chance', _percent(player.resurrectionChance)),
  ];

  List<(String, String)> _utility(PlayerShip player) => [
    ('Speed', _number(player.moveSpeed)),
    ('Pickup range', _number(player.magnetRadius)),
    ('XP', '${_number(game.levelManager.xpMultiplier)}x'),
    if (player.luck > 0) ('Luck', _number(player.luck)),
  ];
}
