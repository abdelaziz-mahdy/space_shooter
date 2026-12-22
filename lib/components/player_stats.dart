import 'dart:math';

import '../config/balance_config.dart';

/// Every number an upgrade can change. Stats with a limit clamp themselves, so
/// no upgrade can push the player past a cap in [BalanceConfig].
mixin PlayerStats {
  static const double baseShootInterval = 0.5;

  // Basic
  double _shootInterval = baseShootInterval;
  double get shootInterval => _shootInterval;
  set shootInterval(double value) =>
      _shootInterval = value < BalanceConfig.minShootInterval
      ? BalanceConfig.minShootInterval
      : value;
  double targetRange = 300;
  double moveSpeed = 162.5;
  double damage = 10;
  double damageMultiplier = 1.0;
  double bulletSpeed = 400;
  double _bulletSize = 5.0;
  double get bulletSize => _bulletSize;
  set bulletSize(double value) =>
      _bulletSize = min(value, BalanceConfig.maxBulletSize);
  double maxHealth = 100;
  double health = 100;
  double magnetRadius = 100;

  int _projectileCount = 1;
  int get projectileCount => _projectileCount;
  set projectileCount(int value) =>
      _projectileCount = value.clamp(1, BalanceConfig.maxProjectileCount);

  // Offence
  int bulletPierce = 0;
  double explosionRadius = 0;
  double homingStrength = 0;
  double freezeChance = 0;
  int chainCount = 0;

  /// Extra chain targets on critical hits only.
  int critChainCount = 0;
  double bleedDamage = 0;
  double berserkThreshold = 0.3;

  /// Extra damage share while berserk, e.g. 0.5 for +50%.
  double berserkMultiplier = 0;

  double _critChance = 0;
  double get critChance => _critChance;
  set critChance(double value) =>
      _critChance = value.clamp(0.0, BalanceConfig.maxCritChance);

  double _critDamage = 2.0;
  double get critDamage => _critDamage;
  set critDamage(double value) =>
      _critDamage = value.clamp(1.0, BalanceConfig.maxCritDamage);

  /// Extra damage share against enemies that are almost dead.
  double executeBonus = 0;

  /// How often a spent shot flies on to another enemy.
  int ricochets = 0;

  double _doubleTapChance = 0;
  double get doubleTapChance => _doubleTapChance;
  set doubleTapChance(double value) =>
      _doubleTapChance = value.clamp(0.0, BalanceConfig.maxDoubleTapChance);

  /// Fire rate of the second weapon; 0 while only one weapon fires.
  double secondWeaponRate = 0;

  int _orbitalCount = 0;
  int get orbitalCount => _orbitalCount;
  set orbitalCount(int value) =>
      _orbitalCount = value.clamp(0, BalanceConfig.maxOrbitalDrones);

  // Perks, see `PlayerPerks`
  bool hasKillRush = false;
  bool hasLastStand = false;

  /// Lightning strikes each time the storm goes off.
  int stormStrikes = 0;

  /// Damage of the blast from a lost shield layer; 0 for no blast.
  double shieldBurstDamage = 0;

  /// Damage of the blast from a destroyed enemy; 0 for no blast.
  double chainReactionDamage = 0;

  // One weapon only
  double laserWidth = 1;

  /// Extra damage share of the laser after burning one enemy for a while.
  double laserFocus = 0;
  int shotgunPellets = 0;

  /// Extra damage share of the shotgun against a target close by.
  double pointBlankBonus = 0;
  int teslaJumps = 0;
  int teslaForks = 0;
  double bladeReach = 0;

  /// Seconds a thrown blade saws away at its turning point.
  double bladeHang = 0;
  int prismBounces = 0;

  /// Damage share a prism shot gains with each bounce.
  double prismCharge = 0;
  double wellRadius = 0;

  /// Extra damage share of the blast that ends a gravity well.
  double wellCollapse = 0;
  int mineShards = 0;
  bool minesFreeze = false;

  // Defence
  double healthRegen = 0;
  double thornsPercent = 0;
  double resurrectionChance = 0;
  bool hasResurrected = false;

  /// Flat part of the heal for each enemy killed close to the player.
  double nearbyKillHeal = 0;

  double _lifesteal = 0;
  double get lifesteal => _lifesteal;
  set lifesteal(double value) =>
      _lifesteal = value.clamp(0.0, BalanceConfig.maxLifesteal);

  double _damageReduction = 0;
  double get damageReduction => _damageReduction;
  set damageReduction(double value) =>
      _damageReduction = value.clamp(0.0, BalanceConfig.maxDamageReduction);

  // Shields
  int shieldLayers = 1;
  int maxShieldLayers = 1;
  double shieldRegenTimer = 0;
  double shieldRegenInterval = BalanceConfig.baseShieldRegenInterval;

  // Utility
  double xpMultiplier = 1.0;

  /// Each point adds 10% to the chance that an enemy drops a power-up.
  double luck = 0;

  /// Movement speed of enemies, never below [BalanceConfig.minEnemyTimeScale].
  double _enemyTimeScale = 1.0;
  double get enemyTimeScale => _enemyTimeScale;
  set enemyTimeScale(double value) =>
      _enemyTimeScale = value.clamp(BalanceConfig.minEnemyTimeScale, 1.0);

  bool get isBerserk =>
      berserkMultiplier > 0 && health / maxHealth < berserkThreshold;

  /// Damage of one shot before the weapon's own multiplier and crits.
  double get attackDamage =>
      damage * damageMultiplier * (isBerserk ? 1 + berserkMultiplier : 1);
}
