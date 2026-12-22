import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../collision/layered_broadphase.dart';
import '../../config/balance_config.dart';
import '../../config/enemy_catalog.dart';
import '../../factories/power_up_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/position_util.dart';
import '../../utils/visual_center_mixin.dart';
import '../base_rendered_component.dart';
import '../player_ship.dart';

/// Base class for every enemy and boss: health, status effects, contact
/// damage, loot and the status overlay above the ship.
abstract class BaseEnemy extends BaseRenderedComponent
    with CollisionCallbacks, HasVisualCenter
    implements HasCollisionLayer {
  BaseEnemy({
    required super.position,
    required this.player,
    required this.wave,
    required this.health,
    required this.speed,
    required this.lootValue,
    required this.color,
    required super.size,
    this.contactDamage = 10.0,
  }) : maxHealth = health;

  /// Enemies with at least this much health survive ramming the player.
  static const double bossHealthThreshold = 100.0;
  static const double bleedDuration = 3.0;
  static const double freezeSpeed = 0.3;

  /// XP orb sizes, biggest first, so a big reward drops few orbs.
  static const List<int> _orbTiers = [250, 100, 50, 25, 10, 5, 1];

  static final Random _random = Random();
  static final Paint _barBack = Paint()..color = const Color(0xCC1A2530);
  static final Paint _barFill = Paint();
  static final Paint _status = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  final PlayerShip player;
  final int wave;
  double health;
  double maxHealth;
  final double speed;
  final int lootValue;
  final Color color;
  double contactDamage;

  /// Factory ID, set when the factory creates this enemy.
  String typeId = '';

  bool isDying = false;

  bool isFrozen = false;
  double freezeTimer = 0;

  bool isBleeding = false;
  double bleedTimer = 0;
  double bleedDamagePerSecond = 0;

  double _lastHitTime = double.negativeInfinity;
  double _lastNumberTime = double.negativeInfinity;
  double _pendingNumber = 0;
  bool _pendingCrit = false;

  /// Damage dealt but not shown as a number yet.
  double get unshownDamage => _pendingNumber;

  // === What subclasses describe ===

  /// Add the hitbox that matches this enemy's shape.
  Future<void> addHitbox();

  /// Move, aim and attack.
  void updateMovement(double dt);

  /// False while weapons should not aim at this enemy (cloaked, shielded).
  bool get isTargetable => true;

  /// False for boss parts and decoys: they don't hold up the wave.
  bool get countsForWave => true;

  /// Whether the bar above the ship is drawn; a disguise may hide it.
  bool get showsHealthBar => isBoss || health < maxHealth;

  /// Ramming the player destroys small ships. Judged by max health, so a
  /// weakened boss still survives the ram.
  bool get diesOnContact => maxHealth < bossHealthThreshold;

  bool get isBoss => EnemyCatalog.find(typeId) is BossInfo;

  String get displayName => EnemyCatalog.find(typeId)?.name ?? 'Unknown ship';

  /// Change incoming damage, e.g. armour or a shield.
  double modifyIncomingDamage(double damage) => damage;

  /// Extra behaviour at the moment of death.
  void onDeath() {}

  @override
  int get collisionLayer => CollisionLayer.enemy;

  @override
  double get cullMargin => isBoss ? 400 : 110;

  @override
  Vector2 getVisualCenter() => position.clone();

  // === Lifecycle ===

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    anchor = Anchor.center;
    await addHitbox();
  }

  @override
  void onMount() {
    super.onMount();
    game.registerEnemy(this);
  }

  @override
  void onRemove() {
    game.unregisterEnemy(this);
    super.onRemove();
  }

  @override
  void updateTree(double dt) => super.updateTree(dt * game.buffs.enemyTime);

  @override
  void update(double dt) {
    super.update(dt);
    if (_pendingNumber > 0 && _numberIsDue) _flushNumber();

    if (isFrozen) {
      freezeTimer -= dt;
      if (freezeTimer <= 0) isFrozen = false;
    }

    if (isBleeding) {
      health -= bleedDamagePerSecond * dt;
      if (health <= 0) {
        die();
        return;
      }
      bleedTimer -= dt;
      if (bleedTimer <= 0) isBleeding = false;
    }

    updateMovement(dt);
  }

  /// Movement speed after freezing and the player's slow effects.
  double getEffectiveSpeed() =>
      speed * (isFrozen ? freezeSpeed : 1.0) * player.enemyTimeScale;

  // === Movement helpers ===

  Vector2 get toPlayer => (player.position - position).normalized();

  double get distanceToPlayer => position.distanceTo(player.position);

  /// Move along [direction] at [pace] times the effective speed.
  void moveAlong(Vector2 direction, double dt, {double pace = 1}) =>
      position.addScaled(direction, getEffectiveSpeed() * pace * dt);

  /// Turn the nose toward [direction].
  void faceToward(Vector2 direction) =>
      angle = atan2(direction.y, direction.x) + pi / 2;

  /// Stay between [near] and [far] from the player, circling in between.
  void keepRange(
    double dt, {
    required double near,
    required double far,
    double strafe = 1,
  }) {
    final direction = toPlayer;
    final distance = distanceToPlayer;
    if (distance < near) {
      moveAlong(direction, dt, pace: -1);
    } else if (distance > far) {
      moveAlong(direction, dt);
    } else {
      moveAlong(Vector2(-direction.y, direction.x), dt, pace: strafe);
    }
  }

  /// Regular-polygon hitbox filling this enemy's box.
  void addPolygonHitbox(int sides, {double rotation = -pi / 2}) {
    add(
      PolygonHitbox([
        for (int i = 0; i < sides; i++)
          Vector2(
            size.x / 2 * (1 + cos(rotation + i * 2 * pi / sides)),
            size.y / 2 * (1 + sin(rotation + i * 2 * pi / sides)),
          ),
      ]),
    );
  }

  // === Damage ===

  void applyFreeze(double duration) {
    isFrozen = true;
    freezeTimer = max(freezeTimer, duration);
  }

  void applyBleed(double damagePerSecond) {
    if (damagePerSecond <= 0) return;
    isBleeding = true;
    bleedTimer = bleedDuration;
    bleedDamagePerSecond = damagePerSecond;
  }

  /// Hurt this enemy and show the number. Weapons should go through
  /// `Combat.strike`, which adds crits, lifesteal and on-hit effects.
  void takeDamage(
    double damage, {
    bool isCrit = false,
    bool showDamageNumber = true,
  }) {
    if (isDying) return;
    final amount = modifyIncomingDamage(damage);
    health -= amount;
    if (amount > 0) {
      _lastHitTime = game.gameTime;
      game.statsManager.damageDealt += min(amount, health + amount);
    }

    if (showDamageNumber && amount > 0) _showNumber(amount, isCrit);

    if (player.bleedDamage > 0 && amount > 0) {
      final waveScale =
          1.0 +
          (game.enemyManager.currentWave - 1) *
              BalanceConfig.bleedDamageWaveMultiplier;
      applyBleed(player.bleedDamage * waveScale);
    }

    if (health <= 0) die();
  }

  bool get _numberIsDue =>
      game.gameTime - _lastNumberTime >= BalanceConfig.damageNumberCooldown;

  /// Rapid hits add up into one number instead of a wall of text. [update]
  /// shows what is left when no further hit follows.
  void _showNumber(double amount, bool isCrit) {
    _pendingNumber += amount;
    _pendingCrit = _pendingCrit || isCrit;
    if (health <= 0 || _numberIsDue) _flushNumber();
  }

  void _flushNumber() {
    game.effects.damage(position, _pendingNumber, isCrit: _pendingCrit);
    _lastNumberTime = game.gameTime;
    _pendingNumber = 0;
    _pendingCrit = false;
  }

  /// The one way an enemy dies: effects, loot, kill count, removal.
  void die() {
    if (isDying) return;
    isDying = true;

    game.audioManager.playExplosion();
    _playDeathEffect();
    onDeath();
    _dropXP(lootValue);
    _dropPowerUps();
    game.onEnemyKilled(this);
    removeFromParent();
  }

  void _playDeathEffect() {
    game.effects.burst(
      position,
      color,
      count: isBoss ? 70 : (6 + size.x / 4).round(),
      speed: isBoss ? 340 : 150,
      life: isBoss ? 1.1 : 0.5,
      size: isBoss ? 9 : 5,
    );
    game.effects.ring(
      position,
      size.x * (isBoss ? 3 : 1.1),
      color,
      life: isBoss ? 0.8 : 0.35,
      width: isBoss ? 6 : 2.5,
    );
  }

  void _dropPowerUps() {
    final chance =
        BalanceConfig.powerUpDropChance +
        player.luck * BalanceConfig.powerUpDropPerLuck;
    final guaranteed = isBoss ? BalanceConfig.bossPowerUpDrops : 0;
    for (int i = 0; i < guaranteed; i++) {
      final offset =
          Vector2(_random.nextDouble() - 0.5, _random.nextDouble() - 0.5) * 90;
      game.world.add(PowerUpFactory.createRandom(position + offset));
    }
    if (guaranteed == 0 && _random.nextDouble() < chance) {
      game.world.add(PowerUpFactory.createRandom(position.clone()));
    }
  }

  void _dropXP(int total) {
    int remaining = total;
    for (final tier in _orbTiers) {
      while (remaining >= tier) {
        final drop =
            position +
            Vector2(_random.nextDouble() - 0.5, _random.nextDouble() - 0.5) *
                20;
        game.dropXP(drop, tier);
        remaining -= tier;
      }
    }
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is! PlayerShip || isDying) return;

    if (contactDamage > 0) {
      other.takeDamage(
        contactDamage,
        pushbackDirection: PositionUtil.getDirectionTo(this, other),
        source: displayName,
      );
      if (player.thornsPercent > 0) {
        final thorns = contactDamage * player.thornsPercent;
        game.effects.thorns(position, thorns);
        takeDamage(thorns, showDamageNumber: false);
      }
    }
    if (diesOnContact) die();
  }

  // === Drawing ===

  /// 1 right after a hit, fading to 0.
  double get hitFlash =>
      (1 - (game.gameTime - _lastHitTime) * 5).clamp(0.0, 1.0);

  /// Draw a holographic body whose shape never changes. It is painted once per
  /// [key] and size, then reused; only the hit flash draws it live.
  void drawBody(
    Canvas canvas,
    String key,
    Path Function() path, {
    Color? tint,
    double strokeWidth = 1.6,
    double opacity = 1,
  }) {
    final bodyColor = tint ?? color;
    Holo.sprite(canvas, key, size.x, size.y, (c) {
      Holo.drawShape(c, path(), color: bodyColor, strokeWidth: strokeWidth);
    }, opacity: opacity);
    final flash = hitFlash * opacity;
    if (flash > 0) {
      Holo.drawShape(
        canvas,
        path(),
        color: Holo.white.withValues(alpha: flash),
        strokeWidth: strokeWidth + 0.6,
        glow: 0,
        fillOpacity: 0.35 * flash,
        scanlines: false,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _renderStatus(canvas);
  }

  /// Health bar and status rings, kept upright however the ship is turned.
  void _renderStatus(Canvas canvas) {
    final showBar = showsHealthBar;
    if (!showBar && !isFrozen && !isBleeding) return;

    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.rotate(-angle);
    final radius = size.x / 2;

    if (isFrozen) {
      canvas.drawCircle(
        Offset.zero,
        radius + 4,
        _status..color = const Color(0xCC9BE8FF),
      );
    }
    if (isBleeding) {
      canvas.drawCircle(
        Offset.zero,
        radius + 7,
        _status..color = const Color(0x99FF4D6D),
      );
    }
    if (showBar) {
      final width = max(size.x, 24.0);
      final share = (health / maxHealth).clamp(0.0, 1.0);
      final top = -radius - 12;
      canvas.drawRect(Rect.fromLTWH(-width / 2, top, width, 3), _barBack);
      canvas.drawRect(
        Rect.fromLTWH(-width / 2, top, width * share, 3),
        _barFill
          ..color = share > 0.5
              ? Holo.green
              : (share > 0.25 ? Holo.gold : Holo.danger),
      );
    }
    canvas.restore();
  }
}
