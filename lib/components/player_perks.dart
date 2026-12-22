import 'dart:math';

import 'package:flame/components.dart';

import '../buffs/kill_rush_buff.dart';
import '../buffs/last_stand_buff.dart';
import '../combat/combat.dart';
import '../config/balance_config.dart';
import '../game/space_shooter_game.dart';
import '../rendering/holographic.dart';
import '../utils/every.dart';
import '../utils/targeting_system.dart';
import 'blast_effect.dart';
import 'enemies/base_enemy.dart';
import 'lightning_effect.dart';
import 'player_ship.dart';
import 'player_stats.dart';
import 'shockwave.dart';

/// Upgrade rules that react to something: a kill, a lost shield layer, a
/// deadly hit or time passing. Each one sleeps until its number in
/// [PlayerStats] is raised.
class PlayerPerks extends Component with HasGameReference<SpaceShooterGame> {
  PlayerPerks(this.player);

  /// Of the screen height, so lightning always comes from outside the picture.
  static const double _boltHeight = 0.7;

  final PlayerShip player;
  final Random _random = Random();
  final Every _storm = Every(BalanceConfig.stormInterval);
  final List<_PendingBlast> _blasts = [];

  /// How many chain reaction blasts led to the kills happening right now.
  int _step = 0;
  int _lastStandWave = 0;

  @override
  void update(double dt) {
    if (player.stormStrikes > 0 && _storm.tick(dt)) _strikeLightning();
    _runBlasts(dt);
  }

  // === Kills ===

  void onKill(BaseEnemy enemy) {
    if (player.hasKillRush) game.buffs.activate(const KillRushBuff());
    if (player.chainReactionDamage > 0 &&
        _step < BalanceConfig.maxChainReactionSteps &&
        _blasts.length < BalanceConfig.maxPendingBlasts) {
      _blasts.add(_PendingBlast(enemy.position.clone(), _step + 1));
    }
  }

  /// Blasts wait a moment instead of going off inside the kill that caused
  /// them, so a chain rolls through a crowd and can never recurse.
  void _runBlasts(double dt) {
    if (_blasts.isEmpty) return;
    for (final blast in _blasts) {
      blast.delay -= dt;
    }
    final due = _blasts.where((blast) => blast.delay <= 0).toList();
    _blasts.removeWhere((blast) => blast.delay <= 0);
    for (final blast in due) {
      _step = blast.step;
      game.world.add(
        BlastEffect(blast.at, BalanceConfig.chainReactionRadius, Holo.orange),
      );
      Combat.explode(
        game,
        blast.at,
        BalanceConfig.chainReactionRadius,
        player.attackDamage * player.chainReactionDamage,
      );
    }
    _step = 0;
  }

  // === Storm Core ===

  void _strikeLightning() {
    final targets = TargetingSystem.findEnemiesInRadius(
      game: game,
      center: player.position,
      radius: BalanceConfig.stormRange,
    )..shuffle(_random);
    for (final enemy in targets.take(player.stormStrikes)) {
      final at = enemy.position.clone();
      final cloud =
          at +
          Vector2(
            (_random.nextDouble() - 0.5) * 120,
            -_boltHeight * game.size.y,
          );
      game.world.addAll([
        LightningEffect(
          [cloud, at],
          color: Holo.blue,
          life: 0.35,
          thickness: 3.5,
        ),
        BlastEffect(at, enemy.size.x * 1.5, Holo.blue),
      ]);
      game.effects.burst(at, Holo.white, count: 12, speed: 220);
      Combat.strike(
        game,
        enemy,
        player.attackDamage * BalanceConfig.stormDamage,
      );
    }
  }

  // === Getting hit ===

  void onShieldLost() {
    if (player.shieldBurstDamage <= 0) return;
    const radius = BalanceConfig.shieldBurstRadius;
    final at = player.position.clone();
    game.world.add(Shockwave(at, radius, push: BalanceConfig.shieldBurstPush));
    Combat.explode(
      game,
      at,
      radius,
      player.attackDamage * player.shieldBurstDamage,
      color: Holo.blue,
    );
  }

  /// Last Stand: once per wave, a hit that would leave the ship almost dead
  /// is survived with a few safe seconds. True when that happened.
  bool surviveHit(double damage) {
    final wave = game.enemyManager.currentWave;
    final floor = player.maxHealth * BalanceConfig.lastStandHealth;
    if (!player.hasLastStand ||
        wave == _lastStandWave ||
        player.health - damage >= floor) {
      return false;
    }
    _lastStandWave = wave;
    player.health = floor;
    game.buffs.activate(const LastStandBuff());
    game.effects
      ..word(player.position, 'LAST STAND', color: Holo.gold, size: 22)
      ..ring(player.position, player.size.x * 4, Holo.gold, width: 5);
    return true;
  }
}

/// An enemy that blows up in a moment, [step] blasts into a chain reaction.
class _PendingBlast {
  _PendingBlast(this.at, this.step);

  final Vector2 at;
  final int step;
  double delay = BalanceConfig.chainReactionDelay;
}
