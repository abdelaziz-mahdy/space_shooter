import 'dart:math';

import '../buffs/kill_rush_buff.dart';
import '../buffs/last_stand_buff.dart';
import '../config/balance_config.dart';
import 'upgrade.dart';

String _percent(double share) => '${(share * 100).round()}%';

/// Upgrades that work with every weapon.
final List<Upgrade> generalUpgrades = [
  // Common
  Upgrade(
    id: 'damage',
    name: 'Increased Damage',
    icon: '⚔️',
    changes: ['+5 damage'],
    apply: (player) => player.damage += 5,
  ),
  Upgrade(
    id: 'fire_rate',
    name: 'Faster Fire Rate',
    icon: '⚡',
    changes: ['0.1s less between shots'],
    apply: (player) => player.shootInterval -= 0.1,
    isUseful: (player) =>
        player.shootInterval > BalanceConfig.minShootInterval + 0.001,
  ),
  Upgrade(
    id: 'range',
    name: 'Longer Range',
    icon: '🔭',
    changes: ['+50 range'],
    apply: (player) => player.targetRange += 50,
  ),
  Upgrade(
    id: 'move_speed',
    name: 'Afterburners',
    icon: '💨',
    changes: ['+50 move speed'],
    apply: (player) => player.moveSpeed += 50,
  ),
  Upgrade(
    id: 'max_health',
    name: 'Reinforced Hull',
    icon: '❤️',
    changes: ['+20 max health', 'Heals 20'],
    apply: (player) => player
      ..maxHealth += 20
      ..health += 20,
  ),
  Upgrade(
    id: 'magnet',
    name: 'XP Magnet',
    icon: '🧲',
    changes: ['+100 pickup range'],
    apply: (player) => player.magnetRadius += 100,
  ),
  Upgrade(
    id: 'health_regen',
    name: 'Nanobots',
    icon: '💚',
    changes: ['+2 health per second'],
    apply: (player) => player.healthRegen += 2,
  ),
  Upgrade(
    id: 'crit_chance',
    name: 'Critical Strikes',
    icon: '💥',
    changes: ['+10% crit chance'],
    apply: (player) => player.critChance += 0.1,
    isUseful: (player) => player.critChance < BalanceConfig.maxCritChance,
  ),
  Upgrade(
    id: 'crit_damage',
    name: 'Devastating Crits',
    icon: '💢',
    changes: ['+50% crit damage'],
    apply: (player) => player.critDamage += 0.5,
    isUseful: (player) =>
        player.critChance > 0 &&
        player.critDamage < BalanceConfig.maxCritDamage,
  ),
  Upgrade(
    id: 'lifesteal',
    name: 'Lifesteal',
    icon: '🩸',
    changes: ['Heal 5% of damage dealt'],
    apply: (player) => player.lifesteal += 0.05,
    maxStacks: 3,
  ),
  Upgrade(
    id: 'xp_boost',
    name: 'XP Boost',
    icon: '📈',
    changes: ['+25% XP'],
    apply: (player) => player.xpMultiplier += 0.25,
  ),
  Upgrade(
    id: 'armor',
    name: 'Armor Plating',
    icon: '🛡️',
    changes: ['Take 10% less damage'],
    apply: (player) => player.damageReduction += 0.1,
    isUseful: (player) =>
        player.damageReduction < BalanceConfig.maxDamageReduction,
  ),
  Upgrade(
    id: 'max_shield',
    name: 'Shield Capacity',
    icon: '🔷',
    changes: ['+1 shield layer to recharge'],
    apply: (player) => player.maxShieldLayers += 1,
  ),
  Upgrade(
    id: 'shield',
    name: 'Energy Shield',
    icon: '🔵',
    changes: ['+1 shield layer, ready now'],
    apply: (player) => player
      ..maxShieldLayers += 1
      ..shieldLayers += 1,
  ),
  Upgrade(
    id: 'resilient_shields',
    name: 'Resilient Shields',
    icon: '♻️',
    changes: ['Shields recharge 3s faster'],
    apply: (player) => player.shieldRegenInterval = max(
      BalanceConfig.minShieldRegenInterval,
      player.shieldRegenInterval - 3,
    ),
    isUseful: (player) =>
        player.shieldRegenInterval > BalanceConfig.minShieldRegenInterval,
  ),
  Upgrade(
    id: 'pierce',
    name: 'Piercing Shots',
    icon: '🔱',
    changes: ['Shots pass through +1 enemy'],
    apply: (player) => player.bulletPierce += 1,
  ),
  Upgrade(
    id: 'orbital',
    name: 'Orbital Drone',
    icon: '🛸',
    changes: ['+1 drone that shoots for you'],
    apply: (player) => player.orbitalCount += 1,
    isUseful: (player) => player.orbitalCount < BalanceConfig.maxOrbitalDrones,
  ),
  Upgrade(
    id: 'homing',
    name: 'Smart Bullets',
    icon: '🎯',
    changes: ['Shots steer toward enemies'],
    apply: (player) => player.homingStrength += 50,
    isUseful: (player) => player.homingStrength == 0,
  ),
  Upgrade(
    id: 'freeze',
    name: 'Frost Rounds',
    icon: '❄️',
    changes: ['+15% chance to freeze'],
    apply: (player) => player.freezeChance += 0.15,
    isUseful: (player) => player.freezeChance < 1,
  ),
  Upgrade(
    id: 'explosive_shots',
    name: 'Explosive Rounds',
    icon: '💣',
    changes: ['Hits explode', '+30 blast size'],
    apply: (player) => player.explosionRadius += 30,
  ),
  Upgrade(
    id: 'focused_fire',
    name: 'Focused Fire',
    icon: '🔎',
    changes: ['+15% damage', '-1 projectile'],
    apply: (player) => player
      ..damageMultiplier += 0.15
      ..projectileCount -= 1,
    isUseful: (player) => player.projectileCount > 1,
  ),

  Upgrade(
    id: 'lucky_star',
    name: 'Lucky Star',
    icon: '🍀',
    changes: ['Enemies drop more power-ups', '+5% drop chance'],
    apply: (player) => player.luck += 0.05 / BalanceConfig.powerUpDropPerLuck,
    maxStacks: 4,
  ),
  Upgrade(
    id: 'big_shots',
    name: 'Big Shots',
    icon: '🎈',
    changes: ['Bigger shots', '+3 damage'],
    apply: (player) => player
      ..bulletSize += 3
      ..damage += 3,
    isUseful: (player) => player.bulletSize < BalanceConfig.maxBulletSize,
  ),

  // Rare
  Upgrade(
    id: 'multi_shot',
    name: 'Multi Shot',
    icon: '🔫',
    rarity: UpgradeRarity.rare,
    changes: ['+2 projectiles'],
    apply: (player) => player.projectileCount += 2,
    isUseful: (player) =>
        player.projectileCount < BalanceConfig.maxProjectileCount,
  ),
  Upgrade(
    id: 'berserker_rage',
    name: 'Berserker Rage',
    icon: '😡',
    rarity: UpgradeRarity.rare,
    changes: ['+50% damage below 30% health'],
    apply: (player) => player.berserkMultiplier += 0.5,
    maxStacks: 1,
  ),
  Upgrade(
    id: 'thorns_armor',
    name: 'Thorns Armor',
    icon: '🌵',
    rarity: UpgradeRarity.rare,
    changes: ['Ramming enemies take 20% back'],
    apply: (player) =>
        player.thornsPercent = min(0.5, player.thornsPercent + 0.2),
    isUseful: (player) => player.thornsPercent < 0.5,
  ),
  Upgrade(
    id: 'chain_lightning',
    name: 'Chain Lightning',
    icon: '🌩️',
    rarity: UpgradeRarity.rare,
    changes: ['Hits jump to +2 enemies'],
    apply: (player) => player.chainCount += 2,
  ),
  Upgrade(
    id: 'bleeding_edge',
    name: 'Bleeding Edge',
    icon: '🗡️',
    rarity: UpgradeRarity.rare,
    changes: ['Hits bleed for 5 damage per second, 3s'],
    apply: (player) => player.bleedDamage += 5,
  ),

  Upgrade(
    id: 'kill_rush',
    name: 'Kill Rush',
    icon: '🏃',
    rarity: UpgradeRarity.rare,
    changes: [
      'Kills make you ${_percent(KillRushBuff.boost)} faster for '
          '${const KillRushBuff().duration.round()}s',
    ],
    apply: (player) => player.hasKillRush = true,
    maxStacks: 1,
  ),
  Upgrade(
    id: 'double_tap',
    name: 'Double Tap',
    icon: '✌️',
    rarity: UpgradeRarity.rare,
    changes: ['+20% chance to shoot twice'],
    apply: (player) => player.doubleTapChance += 0.2,
    isUseful: (player) =>
        player.doubleTapChance < BalanceConfig.maxDoubleTapChance,
  ),
  Upgrade(
    id: 'ricochet_rounds',
    name: 'Ricochet Rounds',
    icon: '🎱',
    rarity: UpgradeRarity.rare,
    changes: ['Shots bounce to 1 more enemy'],
    apply: (player) => player.ricochets += 1,
    maxStacks: 1,
    isUseful: (player) => player.weaponManager.currentWeapon.canRicochet,
  ),
  Upgrade(
    id: 'executioner',
    name: 'Executioner',
    icon: '🪓',
    rarity: UpgradeRarity.rare,
    changes: [
      '+60% damage to enemies below '
          '${_percent(BalanceConfig.executeThreshold)} health',
    ],
    apply: (player) => player.executeBonus += 0.6,
    maxStacks: 2,
  ),
  Upgrade(
    id: 'storm_core',
    name: 'Storm Core',
    icon: '⛈️',
    rarity: UpgradeRarity.rare,
    changes: [
      '+1 lightning strike every ${BalanceConfig.stormInterval.round()}s',
    ],
    apply: (player) => player.stormStrikes += 1,
    maxStacks: 4,
  ),

  // Epic
  Upgrade(
    id: 'vampiric_aura',
    name: 'Vampiric Aura',
    icon: '🦇',
    rarity: UpgradeRarity.epic,
    changes: ['Heal from kills close to you', '+100 pickup range'],
    apply: (player) => player
      ..nearbyKillHeal += 1
      ..magnetRadius += 100,
    maxStacks: 1,
  ),
  Upgrade(
    id: 'time_dilation',
    name: 'Time Dilation',
    icon: '⏰',
    rarity: UpgradeRarity.epic,
    changes: ['Enemies move 30% slower'],
    apply: (player) => player.enemyTimeScale *= 0.7,
    isUseful: (player) =>
        player.enemyTimeScale > BalanceConfig.minEnemyTimeScale,
  ),
  Upgrade(
    id: 'bullet_storm',
    name: 'Bullet Storm',
    icon: '🌪️',
    rarity: UpgradeRarity.epic,
    changes: ['+2 projectiles', '+20% damage'],
    apply: (player) => player
      ..projectileCount += 2
      ..damageMultiplier *= 1.2,
    isUseful: (player) =>
        player.projectileCount < BalanceConfig.maxProjectileCount,
  ),
  Upgrade(
    id: 'phoenix_rebirth',
    name: 'Phoenix Rebirth',
    icon: '🔥',
    rarity: UpgradeRarity.epic,
    changes: ['25% chance to survive a deadly hit, once'],
    apply: (player) => player.resurrectionChance = 0.25,
    maxStacks: 1,
  ),

  Upgrade(
    id: 'last_stand',
    name: 'Last Stand',
    icon: '🦁',
    rarity: UpgradeRarity.epic,
    changes: [
      'Almost dead? Nothing hurts you for ${LastStandBuff.safeTime.round()}s',
      'Once per wave',
    ],
    apply: (player) => player.hasLastStand = true,
    maxStacks: 1,
  ),
  Upgrade(
    id: 'shield_burst',
    name: 'Shield Burst',
    icon: '🫧',
    rarity: UpgradeRarity.epic,
    changes: ['Broken shields blast enemies away', '3x damage'],
    apply: (player) => player.shieldBurstDamage += 3,
    maxStacks: 2,
  ),
  Upgrade(
    id: 'chain_reaction',
    name: 'Chain Reaction',
    icon: '🧨',
    rarity: UpgradeRarity.epic,
    changes: ['Destroyed enemies explode', '1.5x damage'],
    apply: (player) => player.chainReactionDamage += 1.5,
    maxStacks: 2,
  ),

  // Legendary
  Upgrade(
    id: 'weapon_master',
    name: 'Weapon Master',
    icon: '🤹',
    rarity: UpgradeRarity.legendary,
    changes: [
      'Your best spare weapon shoots too',
      'At ${_percent(BalanceConfig.secondWeaponRate)} speed',
    ],
    apply: (player) => player.secondWeaponRate = BalanceConfig.secondWeaponRate,
    maxStacks: 1,
    isUseful: (player) => player.weaponManager.spareWeapon != null,
  ),
  Upgrade(
    id: 'infinity_orbitals',
    name: 'Infinity Orbitals',
    icon: '🌌',
    rarity: UpgradeRarity.legendary,
    changes: ['+5 drones that shoot for you'],
    apply: (player) => player.orbitalCount += 5,
    isUseful: (player) => player.orbitalCount < BalanceConfig.maxOrbitalDrones,
  ),
  Upgrade(
    id: 'perfect_harmony',
    name: 'Perfect Harmony',
    icon: '✨',
    rarity: UpgradeRarity.legendary,
    changes: ['+10% to damage, health, speed, crits and regen'],
    apply: (player) => player
      ..damage *= 1.1
      ..maxHealth *= 1.1
      ..health *= 1.1
      ..moveSpeed *= 1.1
      ..bulletSpeed *= 1.1
      ..critChance *= 1.1
      ..critDamage *= 1.1
      ..healthRegen *= 1.1,
  ),
  Upgrade(
    id: 'glass_cannon',
    name: 'Glass Cannon',
    icon: '💔',
    rarity: UpgradeRarity.legendary,
    changes: ['Double damage', 'Half max health'],
    apply: (player) => player
      ..damageMultiplier *= 2
      ..maxHealth *= 0.5
      ..health = min(player.health, player.maxHealth),
  ),
  Upgrade(
    id: 'immovable_object',
    name: 'Immovable Object',
    icon: '🗿',
    rarity: UpgradeRarity.legendary,
    changes: ['Triple health', 'Take 50% less damage', '-30% move speed'],
    apply: (player) => player
      ..maxHealth *= 3
      ..health *= 3
      ..damageReduction += 0.5
      ..moveSpeed *= 0.7,
    isUseful: (player) =>
        player.damageReduction < BalanceConfig.maxDamageReduction,
  ),
  Upgrade(
    id: 'critical_cascade',
    name: 'Critical Cascade',
    icon: '💫',
    rarity: UpgradeRarity.legendary,
    changes: ['Crits jump to 3 enemies at half damage', '+10% crit chance'],
    apply: (player) => player
      ..critChance += 0.1
      ..critChainCount += 3,
  ),
];
