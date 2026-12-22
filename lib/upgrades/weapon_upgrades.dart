import '../config/balance_config.dart';
import '../weapons/arc_blade.dart';
import '../weapons/gravity_well.dart';
import '../weapons/laser_beam.dart';
import '../weapons/missile_launcher.dart';
import '../weapons/nova_mines.dart';
import '../weapons/plasma_spreader.dart';
import '../weapons/prism_bouncer.dart';
import '../weapons/pulse_cannon.dart';
import '../weapons/railgun.dart';
import '../weapons/shotgun_blaster.dart';
import '../weapons/tesla_coil.dart';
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

  // Laser Beam
  Upgrade(
    id: 'laser_beam_width',
    weaponId: LaserBeam.ID,
    name: 'Wide Lens',
    icon: '🔴',
    changes: ['The beam is 75% wider'],
    apply: (player) => player.laserWidth += 0.75,
    maxStacks: 2,
  ),
  Upgrade(
    id: 'laser_beam_focus',
    weaponId: LaserBeam.ID,
    name: 'Burning Focus',
    icon: '🔴',
    rarity: UpgradeRarity.rare,
    changes: ['Stay on one enemy: up to +60% damage'],
    apply: (player) => player.laserFocus += 0.6,
    maxStacks: 2,
  ),

  // Shotgun Blaster
  Upgrade(
    id: 'shotgun_blaster_pellets',
    weaponId: ShotgunBlaster.ID,
    name: 'Extra Shells',
    icon: '💥',
    changes: ['+2 pellets'],
    apply: (player) => player.shotgunPellets += 2,
    maxStacks: 3,
  ),
  Upgrade(
    id: 'shotgun_blaster_point_blank',
    weaponId: ShotgunBlaster.ID,
    name: 'Point Blank',
    icon: '💥',
    rarity: UpgradeRarity.rare,
    changes: ['+75% damage to enemies right in front of you'],
    apply: (player) => player.pointBlankBonus += 0.75,
    maxStacks: 2,
  ),

  // Tesla Coil
  Upgrade(
    id: 'tesla_coil_jumps',
    weaponId: TeslaCoil.ID,
    name: 'Longer Arcs',
    icon: '⚡',
    changes: ['Lightning jumps to +2 enemies'],
    apply: (player) => player.teslaJumps += 2,
    maxStacks: 3,
  ),
  Upgrade(
    id: 'tesla_coil_fork',
    weaponId: TeslaCoil.ID,
    name: 'Forked Lightning',
    icon: '⚡',
    rarity: UpgradeRarity.epic,
    changes: ['+1 bolt at ${(TeslaCoil.forkDamage * 100).round()}% damage'],
    apply: (player) => player.teslaForks += 1,
    maxStacks: 2,
  ),

  // Arc Blade
  Upgrade(
    id: 'arc_blade_reach',
    weaponId: ArcBlade.ID,
    name: 'Long Throw',
    icon: '🪃',
    changes: ['Blades fly 30% farther'],
    apply: (player) => player.bladeReach += ArcBlade.baseReach * 0.3,
    maxStacks: 2,
  ),
  Upgrade(
    id: 'arc_blade_buzzsaw',
    weaponId: ArcBlade.ID,
    name: 'Buzzsaw',
    icon: '🪃',
    rarity: UpgradeRarity.rare,
    changes: ['Blades keep sawing for 0.5s before they turn back'],
    apply: (player) => player.bladeHang += 0.5,
    maxStacks: 2,
  ),

  // Prism Bouncer
  Upgrade(
    id: 'prism_bouncer_bounces',
    weaponId: PrismBouncer.ID,
    name: 'Extra Facets',
    icon: '🔺',
    changes: ['+2 bounces'],
    apply: (player) => player.prismBounces += 2,
    maxStacks: 3,
  ),
  Upgrade(
    id: 'prism_bouncer_charge',
    weaponId: PrismBouncer.ID,
    name: 'Rainbow Charge',
    icon: '🔺',
    rarity: UpgradeRarity.rare,
    changes: ['Each bounce hits 20% harder'],
    apply: (player) => player.prismCharge += 0.2,
    maxStacks: 2,
  ),

  // Gravity Well
  Upgrade(
    id: 'gravity_well_radius',
    weaponId: GravityWell.ID,
    name: 'Event Horizon',
    icon: '🕳️',
    changes: ['Black holes are 30% bigger'],
    apply: (player) => player.wellRadius += GravityWell.baseRadius * 0.3,
    maxStacks: 2,
  ),
  Upgrade(
    id: 'gravity_well_collapse',
    weaponId: GravityWell.ID,
    name: 'Big Collapse',
    icon: '🕳️',
    rarity: UpgradeRarity.epic,
    changes: ['The last pop hits twice as hard'],
    apply: (player) => player.wellCollapse += 1,
    maxStacks: 1,
  ),

  // Nova Mines
  Upgrade(
    id: 'nova_mines_shards',
    weaponId: NovaMines.ID,
    name: 'Star Shards',
    icon: '🌠',
    rarity: UpgradeRarity.rare,
    changes: ['Mines throw +5 shots when they blow up'],
    apply: (player) => player.mineShards += 5,
    maxStacks: 2,
  ),
  Upgrade(
    id: 'nova_mines_freeze',
    weaponId: NovaMines.ID,
    name: 'Ice Mines',
    icon: '🌠',
    rarity: UpgradeRarity.epic,
    changes: ['Mine blasts freeze enemies'],
    apply: (player) => player.minesFreeze = true,
    maxStacks: 1,
  ),
];
