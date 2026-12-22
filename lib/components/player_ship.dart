import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/services.dart';

import '../collision/layered_broadphase.dart';
import '../config/balance_config.dart';
import '../rendering/holographic.dart';
import '../utils/position_util.dart';
import '../utils/targeting_system.dart';
import '../utils/visual_center_mixin.dart';
import '../weapons/weapon_manager.dart';
import 'base_rendered_component.dart';
import 'enemies/base_enemy.dart';
import 'orbital_drone.dart';
import 'player_perks.dart';
import 'player_stats.dart';

/// The player's ship: movement, aiming, taking damage and drawing.
/// Everything upgrades can change lives in [PlayerStats].
class PlayerShip extends BaseRenderedComponent
    with CollisionCallbacks, HasVisualCenter, PlayerStats
    implements HasCollisionLayer {
  PlayerShip({required super.position, double scale = 1.0})
    : super(size: Vector2(30, 30) * scale, priority: 20);

  static const double _turnSpeed = 10;
  static const double _touchRadius = 50;

  static final Set<LogicalKeyboardKey> _upKeys = {
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.arrowUp,
  };
  static final Set<LogicalKeyboardKey> _downKeys = {
    LogicalKeyboardKey.keyS,
    LogicalKeyboardKey.arrowDown,
  };
  static final Set<LogicalKeyboardKey> _leftKeys = {
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.arrowLeft,
  };
  static final Set<LogicalKeyboardKey> _rightKeys = {
    LogicalKeyboardKey.keyD,
    LogicalKeyboardKey.arrowRight,
  };

  /// Keys the ship reacts to; anything else is left for the UI.
  static bool isMovementKey(LogicalKeyboardKey key) =>
      _upKeys.contains(key) ||
      _downKeys.contains(key) ||
      _leftKeys.contains(key) ||
      _rightKeys.contains(key);

  final Random _random = Random();
  final WeaponManager weaponManager = WeaponManager();
  late final PlayerPerks perks = PlayerPerks(this);

  /// Upgrade ID to how many times it was taken.
  final Map<String, int> appliedUpgrades = {};

  BaseEnemy? targetEnemy;
  Vector2 velocity = Vector2.zero();

  /// What dealt the last hit, for the death recap.
  String lastHitBy = '';

  final Set<LogicalKeyboardKey> _pressedKeys = {};
  Vector2? _touchOffset;
  Vector2? _touchStart;

  double _invulnerableFor = 0;
  double _pushProgress = 1;
  final Vector2 _pushFrom = Vector2.zero();
  final Vector2 _pushTo = Vector2.zero();

  final List<OrbitalDrone> _orbitals = [];

  bool get isInvulnerable => _invulnerableFor > 0;
  bool get isPushingBack => _pushProgress < 1;

  @override
  int get collisionLayer => CollisionLayer.player;

  @override
  Vector2 getVisualCenter() => position.clone();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    anchor = Anchor.center;
    addAll([weaponManager, perks]);
    final w = size.x, h = size.y;
    add(
      PolygonHitbox([
        Vector2(w / 2, h / 6),
        Vector2(w, 5 * h / 6),
        Vector2(0, 5 * h / 6),
      ]),
    );
  }

  // === Input ===

  void handleKeyDown(LogicalKeyboardKey key) => _pressedKeys.add(key);

  void handleKeyUp(LogicalKeyboardKey key) => _pressedKeys.remove(key);

  void handleTouchStart(Vector2 at) {
    _touchStart = at.clone();
    _touchOffset = Vector2.zero();
  }

  void handleTouchMove(Vector2 at) {
    final start = _touchStart;
    if (start != null) _touchOffset = at - start;
  }

  void handleTouchEnd() {
    _touchStart = null;
    _touchOffset = null;
  }

  /// Forget held keys and touches. Called on pause, because a key released
  /// while a dialog has focus never reports its release here.
  void clearInput() {
    _pressedKeys.clear();
    handleTouchEnd();
  }

  Vector2 _readInput() {
    final direction = Vector2.zero();
    if (_pressedKeys.any(_upKeys.contains)) direction.y -= 1;
    if (_pressedKeys.any(_downKeys.contains)) direction.y += 1;
    if (_pressedKeys.any(_leftKeys.contains)) direction.x -= 1;
    if (_pressedKeys.any(_rightKeys.contains)) direction.x += 1;
    if (!direction.isZero()) return direction..normalize();

    final touch = _touchOffset;
    if (touch == null) return direction;
    direction.setFrom(touch / _touchRadius);
    if (direction.length > 1) direction.normalize();
    return direction;
  }

  // === Update ===

  @override
  void update(double dt) {
    super.update(dt);
    if (_invulnerableFor > 0) _invulnerableFor -= dt;
    _move(dt);
    _regenerate(dt);
    _syncOrbitals();

    final target = targetEnemy = TargetingSystem.findNearestEnemy(
      game: game,
      fromPosition: position,
      maxRange: targetRange,
    );
    if (target == null) return;

    final toTarget = PositionUtil.getRelativePosition(this, target);
    final goal = atan2(toTarget.y, toTarget.x) + pi / 2;
    final turn = (goal - angle + pi) % (2 * pi) - pi;
    angle += turn * min(1, _turnSpeed * dt);
    weaponManager.fire(this, toTarget.normalized(), target);
  }

  void _move(double dt) {
    if (isPushingBack) {
      _pushProgress = min(
        1,
        _pushProgress + dt / BalanceConfig.pushbackDuration,
      );
      final eased = 1 - pow(1 - _pushProgress, 3).toDouble();
      position = _pushFrom + (_pushTo - _pushFrom) * eased;
      velocity.setZero();
      return;
    }
    velocity = _readInput();
    position += velocity * (moveSpeed * game.buffs.moveSpeed * dt);
  }

  void _regenerate(double dt) {
    if (healthRegen > 0) health = min(health + healthRegen * dt, maxHealth);

    // The timer only runs while a layer is missing, so a fresh hit always
    // waits the full interval.
    if (shieldLayers >= maxShieldLayers) {
      shieldRegenTimer = 0;
      return;
    }
    shieldRegenTimer += dt;
    if (shieldRegenTimer >= shieldRegenInterval) {
      shieldLayers++;
      shieldRegenTimer = 0;
    }
  }

  void _syncOrbitals() {
    if (_orbitals.length == orbitalCount) return;
    for (final drone in _orbitals) {
      drone.removeFromParent();
    }
    _orbitals.clear();
    for (int i = 0; i < orbitalCount; i++) {
      final drone = OrbitalDrone(
        player: this,
        index: i,
        totalOrbitals: orbitalCount,
      );
      _orbitals.add(drone);
      game.world.add(drone);
    }
  }

  // === Health ===

  void heal(double amount, {bool showNumber = true}) {
    final healed = min(amount, maxHealth - health);
    if (healed <= 0) return;
    health += healed;
    if (showNumber && healed >= 1) game.effects.heal(position, healed);
  }

  /// Hurt the player. [source] names the attacker for the death recap.
  void takeDamage(
    double amount, {
    Vector2? pushbackDirection,
    String source = '',
  }) {
    if (game.isGameOver || game.buffs.invulnerable) return;
    if (pushbackDirection != null) _startPushback(pushbackDirection);
    if (amount <= 0 || isInvulnerable) return;
    if (game.debugManager?.isInvincible ?? false) return;

    _invulnerableFor = BalanceConfig.hitInvulnerability;

    if (shieldLayers > 0) {
      shieldLayers--;
      game.effects
        ..word(position, 'BLOCKED', color: Holo.blue)
        ..ring(position, size.x * 1.8, Holo.blue);
      perks.onShieldLost();
      return;
    }

    final taken = amount * (1 - damageReduction);
    if (source.isNotEmpty) lastHitBy = source;
    if (perks.surviveHit(taken)) return;
    health -= taken;
    game.effects
      ..playerHurt(position, taken)
      ..burst(position, Holo.danger, count: 8);
    if (health <= 0) _die();
  }

  /// Called for every enemy the player destroys.
  void onKill(BaseEnemy enemy) {
    perks.onKill(enemy);
    if (nearbyKillHeal > 0 &&
        position.distanceTo(enemy.position) <= BalanceConfig.nearbyKillRadius) {
      heal(nearbyKillHeal + maxHealth * BalanceConfig.nearbyKillHealPercent);
    }
  }

  void _die() {
    if (!hasResurrected &&
        resurrectionChance > 0 &&
        _random.nextDouble() < resurrectionChance) {
      hasResurrected = true;
      health = maxHealth * BalanceConfig.resurrectionHealth;
      game.effects
        ..word(position, 'REBORN', color: Holo.gold, size: 24, life: 1.6)
        ..ring(position, game.size.x * 0.3, Holo.gold, life: 0.8, width: 6);
      return;
    }
    health = 0;
    game.gameOver();
  }

  void _startPushback(Vector2 direction) {
    if (isPushingBack) return;
    _pushProgress = 0;
    _pushFrom.setFrom(position);
    _pushTo
      ..setFrom(direction)
      ..scale(game.size.x * BalanceConfig.pushbackShare)
      ..add(position);
  }

  // === Drawing ===

  static final Paint _barPaint = Paint();
  static final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;
  static const Color _barBack = Color(0xCC1A2530);

  @override
  void renderShape(Canvas canvas) {
    final w = size.x, h = size.y;

    if (velocity.length2 > 0) {
      final flicker = 0.7 + 0.3 * sin(game.gameTime * 40);
      Holo.drawOrb(
        canvas,
        Offset(w * 0.32, h * 0.86),
        3.2 * flicker,
        Holo.blue,
      );
      Holo.drawOrb(
        canvas,
        Offset(w * 0.68, h * 0.86),
        3.2 * flicker,
        Holo.blue,
      );
    }

    final ghost = game.buffs.invulnerable;
    final blink = isInvulnerable && (_invulnerableFor * 20).floor().isEven;
    Holo.sprite(canvas, 'player', w, h, (c) {
      final hull = Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w, h * 0.86)
        ..lineTo(w / 2, h * 0.68)
        ..lineTo(0, h * 0.86)
        ..close();
      Holo.drawShape(
        c,
        hull,
        color: Holo.white,
        strokeWidth: 2,
        fillOpacity: 0.75,
        scanlines: false,
      );
      Holo.drawCircle(
        c,
        Offset(w / 2, h * 0.46),
        w * 0.1,
        color: Holo.teal,
        fillOpacity: 0.9,
        scanlines: false,
      );
    }, opacity: ghost ? 0.4 : (blink ? 0.45 : 1));

    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-angle);
    _renderBuffs(canvas);
    _renderShields(canvas);
    _renderBars(canvas);
    canvas.restore();
  }

  void _renderBuffs(Canvas canvas) {
    for (final entry in game.buffs.active) {
      final isEnding = entry.remaining < BalanceConfig.buffWarningTime;
      if (isEnding && (entry.remaining * 8).floor().isEven) continue;
      entry.buff.renderOnShip(canvas, this);
    }
  }

  void _renderShields(Canvas canvas) {
    for (int i = 0; i < min(shieldLayers, 6); i++) {
      final radius = size.x / 2 + 8 + i * 5.0;
      canvas.drawCircle(
        Offset.zero,
        radius,
        _ringPaint
          ..color = Holo.blue.withValues(alpha: 0.14)
          ..strokeWidth = 6,
      );
      canvas.drawCircle(
        Offset.zero,
        radius,
        _ringPaint
          ..color = Holo.blue.withValues(alpha: 0.6)
          ..strokeWidth = 1.5,
      );
    }
    if (shieldLayers < maxShieldLayers) {
      // A partial arc shows how close the next layer is.
      final radius = size.x / 2 + 8 + min(shieldLayers, 6) * 5.0;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: radius),
        -pi / 2,
        2 * pi * (shieldRegenTimer / shieldRegenInterval),
        false,
        _ringPaint
          ..color = Holo.blue.withValues(alpha: 0.4)
          ..strokeWidth = 1.5,
      );
    }
  }

  void _renderBars(Canvas canvas) {
    final width = size.x + 20;
    final top = size.y / 2 + 14;
    final share = (health / maxHealth).clamp(0.0, 1.0);
    _bar(
      canvas,
      top,
      width,
      4,
      share,
      share > 0.5 ? Holo.green : (share > 0.25 ? Holo.gold : Holo.danger),
    );
    _bar(
      canvas,
      top + 6,
      width,
      3,
      game.levelManager.getXPProgress(),
      Holo.teal,
    );
  }

  void _bar(
    Canvas canvas,
    double top,
    double width,
    double height,
    double share,
    Color color,
  ) {
    canvas.drawRect(
      Rect.fromLTWH(-width / 2, top, width, height),
      _barPaint..color = _barBack,
    );
    canvas.drawRect(
      Rect.fromLTWH(-width / 2, top, width * share.clamp(0.0, 1.0), height),
      _barPaint..color = color,
    );
  }
}
