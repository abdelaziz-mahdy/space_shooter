import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../rendering/holographic.dart';
import '../utils/targeting_system.dart';
import 'base_rendered_component.dart';
import 'bullet.dart';
import 'player_ship.dart';

/// Drone that circles the player and shoots on its own.
class OrbitalDrone extends BaseRenderedComponent {
  OrbitalDrone({
    required this.player,
    required this.index,
    required this.totalOrbitals,
  }) : _orbitAngle = index / totalOrbitals * 2 * pi,
       // Spread the first shots so a full ring doesn't fire in one frame.
       _shootTimer = index / totalOrbitals * player.shootInterval,
       super(position: player.position.clone(), size: Vector2.all(14)) {
    anchor = Anchor.center;
  }

  static const double orbitRadius = 60;
  static const double orbitSpeed = 2.0; // Radians per second
  static const double damageShare = 0.5; // Of the player's damage

  final PlayerShip player;
  final int index;
  final int totalOrbitals;
  double _orbitAngle;
  double _shootTimer;

  @override
  void update(double dt) {
    super.update(dt);
    _orbitAngle = (_orbitAngle + orbitSpeed * dt) % (2 * pi);
    position.setValues(
      player.position.x + cos(_orbitAngle) * orbitRadius,
      player.position.y + sin(_orbitAngle) * orbitRadius,
    );

    _shootTimer += dt * game.buffs.fireSpeed;
    if (_shootTimer < player.shootInterval) return;
    final target = TargetingSystem.findNearestEnemy(
      game: game,
      fromPosition: position,
      maxRange: player.targetRange,
    );
    if (target == null) return;
    _shootTimer = 0;
    game.world.add(
      Bullet(
        position: position.clone(),
        direction: target.position - position,
        damage: player.attackDamage * damageShare,
        speed: player.bulletSpeed,
        color: Holo.teal,
        diameter: 6,
        homing: player.homingStrength,
      ),
    );
  }

  @override
  void renderShape(Canvas canvas) => Holo.drawOrb(
    canvas,
    Offset(size.x / 2, size.y / 2),
    size.x / 2,
    Holo.teal,
  );
}
