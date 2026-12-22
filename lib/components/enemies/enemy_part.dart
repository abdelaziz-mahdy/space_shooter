import 'base_enemy.dart';

/// A shootable piece of a boss: turret, shield core, segment, mine or decoy.
///
/// Parts live in the world like any enemy, so weapons aim at them and hit them
/// normally. They give no loot, don't count as kills, don't hold up the wave,
/// and disappear with their [owner].
abstract class EnemyPart extends BaseEnemy {
  EnemyPart({
    required this.owner,
    required super.position,
    required super.health,
    required super.color,
    required super.size,
    super.contactDamage,
    super.speed = 0,
  }) : super(player: owner.player, wave: owner.wave, lootValue: 0);

  final BaseEnemy owner;

  @override
  bool get countsForWave => false;

  @override
  bool get isBoss => false;

  @override
  String get displayName => owner.displayName;

  @override
  void update(double dt) {
    if (owner.isDying || owner.isRemoved) {
      vanish();
      return;
    }
    super.update(dt);
  }

  /// Remove without the death sequence, e.g. when the owner is gone.
  void vanish() {
    if (isDying) return;
    isDying = true;
    game.effects.burst(position, color, count: 8);
    removeFromParent();
  }

  @override
  void die() {
    if (isDying) return;
    isDying = true;
    game.audioManager.playExplosion();
    game.effects
      ..burst(position, color, count: 18, speed: 200)
      ..ring(position, size.x * 1.4, color);
    onDeath();
    removeFromParent();
  }
}
