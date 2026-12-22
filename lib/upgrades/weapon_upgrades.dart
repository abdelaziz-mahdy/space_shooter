import '../config/balance_config.dart';
import '../weapons/missile_launcher.dart';
import '../weapons/plasma_spreader.dart';
import '../weapons/pulse_cannon.dart';
import '../weapons/railgun.dart';
import 'upgrade.dart';

/// Upgrades only offered while their weapon is equipped.
final List<Upgrade> weaponUpgrades = [
  // Pulse Cannon
  Upgrade(
    id: 'pulse_cannon_damage',
    weaponId: PulseCannon.ID,
    name: 'Pulse Amplification',
    icon: '🔆',
    changes: ['+8 damage'],
    apply: (player) => player.damage += 8,
  ),
  Upgrade(
    id: 'pulse_cannon_multi_shot',
    weaponId: PulseCannon.ID,
    name: 'Pulse Barrage',
    icon: '🔆',
    rarity: UpgradeRarity.rare,
    changes: ['+1 projectile'],
    apply: (player) => player.projectileCount += 1,
    isUseful: (player) =>
        player.projectileCount < BalanceConfig.maxProjectileCount,
  ),

  // Plasma Spreader
  Upgrade(
    id: 'plasma_spreader_damage',
    weaponId: PlasmaSpreader.ID,
    name: 'Plasma Intensification',
    icon: '🌀',
    changes: ['+6 damage per shot'],
    apply: (player) => player.damage += 6,
  ),
  Upgrade(
    id: 'plasma_spreader_wide_spread',
    weaponId: PlasmaSpreader.ID,
    name: 'Plasma Storm',
    icon: '🌀',
    rarity: UpgradeRarity.rare,
    changes: ['+2 projectiles'],
    apply: (player) => player.projectileCount += 2,
    isUseful: (player) =>
        player.projectileCount < BalanceConfig.maxProjectileCount,
  ),
  Upgrade(
    id: 'plasma_spreader_pierce',
    weaponId: PlasmaSpreader.ID,
    name: 'Plasma Penetration',
    icon: '🌀',
    rarity: UpgradeRarity.rare,
    changes: ['Shots pass through +2 enemies'],
    apply: (player) => player.bulletPierce += 2,
  ),

  // Railgun
  Upgrade(
    id: 'railgun_damage',
    weaponId: Railgun.ID,
    name: 'Railgun Overcharge',
    icon: '🧿',
    rarity: UpgradeRarity.rare,
    changes: ['+15 damage'],
    apply: (player) => player.damage += 15,
  ),
  Upgrade(
    id: 'railgun_explosive',
    weaponId: Railgun.ID,
    name: 'Shockwave Slugs',
    icon: '🧿',
    rarity: UpgradeRarity.epic,
    changes: ['Hits explode', '+80 blast size'],
    apply: (player) => player.explosionRadius += 80,
  ),

  // Missile Launcher
  Upgrade(
    id: 'missile_launcher_damage',
    weaponId: MissileLauncher.ID,
    name: 'Missile Warheads',
    icon: '🚀',
    rarity: UpgradeRarity.rare,
    changes: ['+10 damage'],
    apply: (player) => player.damage += 10,
  ),
  Upgrade(
    id: 'missile_launcher_multi_shot',
    weaponId: MissileLauncher.ID,
    name: 'Missile Barrage',
    icon: '🚀',
    rarity: UpgradeRarity.epic,
    changes: ['+2 missiles'],
    apply: (player) => player.projectileCount += 2,
    isUseful: (player) =>
        player.projectileCount < BalanceConfig.maxProjectileCount,
  ),
  Upgrade(
    id: 'missile_launcher_homing',
    weaponId: MissileLauncher.ID,
    name: 'Advanced Guidance',
    icon: '🚀',
    rarity: UpgradeRarity.rare,
    changes: ['Missiles turn faster'],
    apply: (player) => player.homingStrength += 80,
  ),
  Upgrade(
    id: 'missile_launcher_explosion',
    weaponId: MissileLauncher.ID,
    name: 'Cluster Warheads',
    icon: '🚀',
    rarity: UpgradeRarity.epic,
    changes: ['+50 blast size'],
    apply: (player) => player.explosionRadius += 50,
  ),
];
