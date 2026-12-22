/// Global balance configuration for easy tuning
class BalanceConfig {
  // Projectile System
  static const int maxProjectileCount =
      7; // Raised from 5 so multi-shot builds have late-game headroom

  // Damage Reduction
  static const double maxDamageReduction = 0.60; // 60% cap

  // Lifesteal (heal-on-hit) - capped to keep sustain in check
  static const double maxLifesteal = 0.15; // 15% of damage dealt, max

  // Damage Numbers (Performance)
  static const double damageNumberCooldown = 0.05; // Show every 50ms (20/sec)

  // Crit System
  static const double maxCritChance = 0.75; // 75% cap
  static const double maxCritDamage = 5.0; // 5x cap

  // Orbital Drones
  static const int maxOrbitalDrones = 10;

  // XP Collection
  static const double waveEndCollectionSpeed =
      800; // Speed for wave-end XP pull
  static const double normalAttractionSpeed = 200; // Normal magnet speed

  // Loot Merging (Performance)
  static const double lootMergeRadius =
      60.0; // Drops merge if another loot is within this range

  // Wave Scaling
  static const double bleedDamageWaveMultiplier =
      0.3; // Bleed damage increases 0.3x per wave after wave 1

  // Shields
  static const double baseShieldRegenInterval = 15.0; // Seconds per layer
  static const double minShieldRegenInterval = 5.0;

  // Frame pacing: a stall (hidden tab, slow device) never becomes one huge step
  static const double maxFrameTime = 0.05;

  // Floating combat text
  static const double floatingTextRise = 50; // Pixels per second

  // Drops
  static const double powerUpDropChance = 0.08;
  static const double powerUpDropPerLuck = 0.1;
  static const int bossPowerUpDrops = 2; // Guaranteed drops from a boss
  static const int maxExtraShieldLayers = 3; // From Shield Cells, above the max

  // Healing from kills close to the player
  static const double nearbyKillRadius = 200;
  static const double nearbyKillHealPercent =
      0.01; // Of max health, on top of the flat part

  // Enemy slow-down from upgrades never goes below this share of full speed
  static const double minEnemyTimeScale = 0.4;

  // Player hits
  static const double hitInvulnerability = 0.3; // Seconds between two hits
  static const double buffWarningTime = 1.5; // A buff blinks before it ends
  static const double pushbackShare = 0.15; // Of the screen width
  static const double pushbackDuration = 0.5;
  static const double resurrectionHealth = 0.25; // Of max health

  // Fire rate: the fastest any upgrade can make the base interval
  static const double minShootInterval = 0.1;

  // On-hit effects
  static const double freezeDuration = 2.0;
  static const double chainRange = 200.0;
  static const double chainDamage = 0.7; // Of the hit that started the chain
  static const double critChainDamage = 0.5;
  static const double explosionDamage = 0.5; // Of the direct hit

  // Shots
  static const double maxBulletSize = 17;
  static const double ricochetRange = 260;
  static const double maxDoubleTapChance = 0.6;
  static const double doubleTapDelay = 0.08; // Seconds behind the first shot
  static const double secondWeaponRate = 0.5; // Of its normal fire rate

  // Perks. Damage is a share of the player's damage.
  static const double executeThreshold = 0.25; // Of the enemy's max health
  static const double lastStandHealth = 0.15; // Of max health
  static const double stormInterval = 3; // Seconds between strikes
  static const double stormRange = 420;
  static const double stormDamage = 3;
  static const double shieldBurstRadius = 170;
  static const double shieldBurstPush = 140; // Pixels
  static const double chainReactionRadius = 80;
  static const double chainReactionDelay = 0.12;

  /// A blast that kills sets off the next blast, at most this many in a row.
  static const int maxChainReactionSteps = 4;
  static const int maxPendingBlasts = 24;

  // Combo
  static const double comboResetTime = 3.0;
  static const double comboXpPerKill = 0.01;
  static const double maxComboXpBonus = 1.0; // Double XP at most
}
