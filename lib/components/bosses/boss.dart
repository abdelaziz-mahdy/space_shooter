import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../enemies/base_enemy.dart';
import '../enemies/enemy_guns.dart';

/// What every boss has on top of a regular enemy: a clock for animation, the
/// targeting brackets, warping around the player and calling in help.
///
/// Guns, mines and other pieces that can be shot off extend `EnemyPart`.
abstract class Boss extends BaseEnemy with EnemyGuns {
  Boss({
    required super.position,
    required super.player,
    required super.wave,
    required super.health,
    required super.speed,
    required super.lootValue,
    required super.color,
    required super.size,
    required super.contactDamage,
  });

  static final Random random = Random();
  static final Paint _arc = Paint()..style = PaintingStyle.stroke;

  /// Seconds since it appeared.
  double clock = 0;

  double get healthShare => (health / maxHealth).clamp(0.0, 1.0);

  /// Centre of this boss on its own canvas.
  Offset get middle => Offset(size.x / 2, size.y / 2);

  double get radius => size.x / 2;

  /// 1 at normal speed, less while frozen or slowed. For motion that is not a
  /// plain [moveAlong]: turning, pulling, sweeping.
  double get tempo => getEffectiveSpeed() / speed;

  @override
  void update(double dt) {
    clock += dt;
    super.update(dt);
  }

  /// Jump to [offset] from the player, with rings at both ends.
  void warp(Vector2 offset) {
    game.effects.ring(position, size.x, color, life: 0.4);
    position.setFrom(player.position + offset);
    game.effects
      ..ring(position, size.x * 1.4, color, life: 0.5, width: 5)
      ..burst(position, color, count: 18, speed: 220);
  }

  /// A random offset between [near] and [far] pixels long.
  static Vector2 randomOffset(double near, double far) {
    final angle = random.nextDouble() * 2 * pi;
    final distance = near + random.nextDouble() * (far - near);
    return Vector2(cos(angle), sin(angle)) * distance;
  }

  /// Bring another ship into the fight at [at].
  BaseEnemy summon(
    String id,
    Vector2 at, {
    double scale = 1,
    double healthShare = 1,
  }) {
    final ship = EnemyFactory.create(
      id,
      player,
      wave,
      at,
      scale: game.entityScale * scale,
    );
    ship
      ..maxHealth *= healthShare
      ..health = ship.maxHealth;
    game.world.add(ship);
    game.effects.ring(at, ship.size.x * 1.5, ship.color);
    return ship;
  }

  /// Rotating brackets that mark this ship as a boss.
  void drawReticle(Canvas canvas, {Color? tint}) => Holo.reticle(
    canvas,
    middle,
    radius + 14,
    color: tint ?? color,
    rotation: clock * 0.6 - angle,
  );

  /// Arc around the hull showing [share] of a timer.
  void drawTimer(Canvas canvas, double share, Color tint, {double gap = 8}) {
    canvas.drawArc(
      Rect.fromCircle(center: middle, radius: radius + gap),
      -pi / 2 - angle,
      2 * pi * share.clamp(0.0, 1.0),
      false,
      _arc
        ..color = tint.withValues(alpha: 0.8)
        ..strokeWidth = 3,
    );
  }
}

/// For bosses that do one thing after another. A phase is a method that runs
/// every frame until it calls [enter] with the next one.
mixin BossPhases on Boss {
  late void Function(double dt) _phase = firstPhase;

  /// Seconds since the current phase began.
  double phaseTime = 0;

  void firstPhase(double dt);

  void enter(void Function(double dt) phase) {
    _phase = phase;
    phaseTime = 0;
  }

  bool isIn(void Function(double dt) phase) => _phase == phase;

  @override
  void updateMovement(double dt) {
    phaseTime += dt;
    _phase(dt);
  }
}
