import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import 'chaser_enemy.dart';

/// Armoured: takes less damage and repairs itself when left alone.
class TankEnemy extends ChaserEnemy {
  TankEnemy({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 150 + wave * 10.0,
         speed: 25 + wave * 0.625,
         lootValue: 3,
         color: Holo.blue,
         size: Vector2.all(40) * scale,
         sides: 8,
         contactDamage: 20,
       );

  static const String ID = 'tank';
  static const double armor = 0.3;
  static const double repairPerSecond = 0.02;
  static const double repairDelay = 3;

  static final Paint _core = Paint();
  double _sinceHit = 0;

  bool get isRepairing => _sinceHit >= repairDelay && health < maxHealth;

  @override
  double get strokeWidth => 2;

  @override
  double modifyIncomingDamage(double damage) {
    _sinceHit = 0;
    return damage * (1 - armor);
  }

  @override
  void updateMovement(double dt) {
    super.updateMovement(dt);
    _sinceHit += dt;
    if (isRepairing) {
      health = min(maxHealth, health + maxHealth * repairPerSecond * dt);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    super.renderShape(canvas);
    final center = Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(
      center,
      size.x / 4,
      _core
        ..color = (isRepairing ? Holo.green : Holo.white).withValues(
          alpha: 0.35,
        ),
    );
  }

  static void init() => EnemyFactory.register(
    EnemyInfo(
      id: ID,
      name: 'Bulwark',
      description:
          'Armour stops ${(armor * 100).round()}% of every hit. Its core turns green while it repairs.',
      tip: 'Keep hitting it. It only repairs when left alone.',
      color: Holo.blue,
      spawnWeight: (wave) => wave < 5 ? 0 : 1.0 + wave * 0.08,
    ),
    (player, wave, position, scale) =>
        TankEnemy(position: position, player: player, wave: wave, scale: scale),
  );
}
