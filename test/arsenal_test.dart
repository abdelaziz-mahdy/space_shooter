import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/buffs/kill_rush_buff.dart';
import 'package:space_shooter/buffs/last_stand_buff.dart';
import 'package:space_shooter/buffs/overdrive_buff.dart';
import 'package:space_shooter/buffs/phase_cloak_buff.dart';
import 'package:space_shooter/buffs/stasis_buff.dart';
import 'package:space_shooter/buffs/xp_surge_buff.dart';
import 'package:space_shooter/combat/combat.dart';
import 'package:space_shooter/components/bosses/fortress_boss.dart';
import 'package:space_shooter/components/bullet.dart';
import 'package:space_shooter/components/enemies/enemy_part.dart';
import 'package:space_shooter/components/enemy_bullet.dart';
import 'package:space_shooter/components/lightning_effect.dart';
import 'package:space_shooter/components/nova_mine.dart';
import 'package:space_shooter/components/power_ups/shield_cell_power_up.dart';
import 'package:space_shooter/components/prism_shot.dart';
import 'package:space_shooter/components/singularity.dart';
import 'package:space_shooter/components/spinning_blade.dart';
import 'package:space_shooter/config/balance_config.dart';
import 'package:space_shooter/factories/power_up_factory.dart';
import 'package:space_shooter/game/content_registry.dart';
import 'package:space_shooter/game/space_shooter_game.dart';
import 'package:space_shooter/upgrades/upgrade_factory.dart';
import 'package:space_shooter/weapons/arc_blade.dart';
import 'package:space_shooter/weapons/gravity_well.dart';
import 'package:space_shooter/weapons/laser_beam.dart';
import 'package:space_shooter/weapons/nova_mines.dart';
import 'package:space_shooter/weapons/prism_bouncer.dart';

import 'support/harness.dart';

const double _tough = 1e7;

extension on SpaceShooterGame {
  void equip(String id) => player.weaponManager
    ..unlockWeapon(id)
    ..switchWeapon(id);

  /// The ship only shoots when told to by [fireOnce].
  void holdFire() => player.targetRange = 0;

  void fireOnce(String id) {
    equip(id);
    final target = activeEnemies.first;
    player.weaponManager.currentWeapon.fire(
      player,
      (target.position - player.position).normalized(),
      target,
    );
  }

  void take(String upgradeId) =>
      UpgradeFactory.find(upgradeId)!.applyTo(player);

  void pickUp(String powerUpId) =>
      PowerUpFactory.create(powerUpId, player.position)
        ..game = this
        ..applyEffect(player);

  Iterable<T> all<T extends Component>() => world.children.whereType<T>();
}

void main() {
  registerContent();

  group('weapons', () {
    testWidgets('Arc Blade cuts once going out and once coming back', (
      t,
    ) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      final enemy = game.spawn('square', Vector2(0, -150), health: _tough);
      game.player.enemyTimeScale = 0;
      await play(t, 2);
      game.player.damage = 100;
      final cut = 100 * game.damageShareOf(ArcBlade.ID);
      game.fireOnce(ArcBlade.ID);
      await play(t, 2);
      final blade = game.all<SpinningBlade>().single;

      while (!blade.isReturning) {
        await t.pump(frame);
      }
      expect(enemy.health, closeTo(_tough - cut, 0.1));
      await playSeconds(t, 2);
      expect(enemy.health, closeTo(_tough - cut * 2, 0.1));
      expect(blade.isRemoved, isTrue, reason: 'the ship catches it');
      await closeGame(t);
    });

    testWidgets('Prism Bouncer bounces on and changes colour', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      final enemies = [
        for (final at in [
          Vector2(0, -150),
          Vector2(130, -190),
          Vector2(20, -300),
        ])
          game.spawn('square', at, health: _tough),
      ];
      await play(t, 2);
      game.fireOnce(PrismBouncer.ID);
      await play(t, 2);
      final shot = game.all<PrismShot>().single;
      final color = shot.color;
      while (shot.bounced == 0) {
        await t.pump(frame);
      }
      expect(shot.color, isNot(color));
      await playSeconds(t, 3);
      expect(enemies.every((enemy) => enemy.health < _tough), isTrue);
      expect(shot.bounced, PrismBouncer.baseBounces);
      expect(shot.isRemoved, isTrue);
      await closeGame(t);
    });

    testWidgets('Gravity Well pulls enemies but not bosses or their parts', (
      t,
    ) async {
      final game = await bootEmptyGame(t);
      game.makePlayerImmortal();
      game.buffs.activate(const StasisBuff());
      final enemy = game.spawn('square', Vector2(300, 80), health: _tough);
      final boss = game.spawn(FortressBoss.ID, Vector2(300, 0), health: _tough);
      await play(t, 3);
      final parts = game.activeEnemies.whereType<EnemyPart>().toList();
      expect(parts, isNotEmpty);
      final held = [boss, ...parts];
      final places = [for (final one in held) one.position.clone()];

      final centre = game.player.position + Vector2(300, 0);
      game.world.add(
        Singularity(
          centre,
          radius: 200,
          duration: 2,
          tickDamage: 1,
          popDamage: 50,
        ),
      );
      await playSeconds(t, 1);
      expect(enemy.position.distanceTo(centre), lessThan(70));
      expect(enemy.health, lessThan(_tough));
      for (int i = 0; i < held.length; i++) {
        expect(held[i].position, places[i]);
      }
      final before = enemy.health;
      await playSeconds(t, 1.3);
      expect(before - enemy.health, greaterThan(50), reason: 'it pops');
      expect(game.all<Singularity>(), isEmpty);
      await closeGame(t);
    });

    testWidgets('enemies can die inside a Gravity Well', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      for (int i = 0; i < 12; i++) {
        game.spawn('square', Vector2(200.0 + i * 8, 0), health: 3);
      }
      game.player.damage = 40;
      game.take('chain_reaction');
      await play(t, 2);
      game.fireOnce(GravityWell.ID);
      await playSeconds(t, 5);
      expect(game.activeEnemies, isEmpty);
      expect(t.takeException(), isNull);
      await closeGame(t);
    });

    testWidgets('Nova Mines arm first, then blast', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      final enemy = game.spawn('square', Vector2(0, -130), health: _tough);
      game.player.enemyTimeScale = 0;
      await play(t, 2);
      game.fireOnce(NovaMines.ID);
      await playSeconds(t, NovaMine.armTime - 0.1);
      expect(game.all<NovaMine>().every((mine) => !mine.isArmed), isTrue);
      expect(enemy.health, _tough);
      await playSeconds(t, 0.4);
      expect(enemy.health, lessThan(_tough));
      final waiting = game.all<NovaMine>().length;
      expect(waiting, greaterThan(0), reason: 'nobody is near the others');
      await playSeconds(t, NovaMine.fuse);
      expect(game.all<NovaMine>(), isEmpty, reason: 'the fuse runs out');
      await closeGame(t);
    });

    for (final id in [
      ArcBlade.ID,
      PrismBouncer.ID,
      GravityWell.ID,
      NovaMines.ID,
    ]) {
      testWidgets('$id stays cheap at full power', (t) async {
        final game = await bootEmptyGame(t);
        game.makePlayerImmortal();
        game.player
          ..projectileCount = BalanceConfig.maxProjectileCount
          ..shootInterval = BalanceConfig.minShootInterval
          ..ricochets = 1;
        game.buffs.activate(const OverdriveBuff());
        game.equip(id);
        for (int i = 0; i < 8; i++) {
          game.spawn('square', Vector2(-160.0 + i * 40, -200), health: _tough);
        }
        var most = 0, wells = 0, mines = 0;
        for (int i = 0; i < 250; i++) {
          await t.pump(frame);
          most = most < game.world.children.length
              ? game.world.children.length
              : most;
          wells = wells < game.all<Singularity>().length
              ? game.all<Singularity>().length
              : wells;
          mines = mines < game.all<NovaMine>().length
              ? game.all<NovaMine>().length
              : mines;
        }
        // ignore: avoid_print
        print('MOST $id $most components, $wells wells, $mines mines');
        expect(wells, lessThanOrEqualTo(GravityWell.maxWells));
        expect(mines, lessThanOrEqualTo(NovaMines.maxMines));
        expect(most, lessThan(400));
        await closeGame(t);
      });
    }
  });

  group('power-ups', () {
    testWidgets('Shield Cell refills the shields and adds one', (t) async {
      final game = await bootEmptyGame(t);
      final player = game.player
        ..maxShieldLayers = 3
        ..shieldLayers = 0;
      game.pickUp(ShieldCellPowerUp.ID);
      expect(player.shieldLayers, 4);
      for (int i = 0; i < 9; i++) {
        game.pickUp(ShieldCellPowerUp.ID);
      }
      expect(player.shieldLayers, 3 + BalanceConfig.maxExtraShieldLayers);
      await closeGame(t);
    });

    testWidgets('Overdrive doubles the fire rate for a while', (t) async {
      final game = await bootEmptyGame(t);
      game.makePlayerImmortal();
      final enemy = game.spawn('square', Vector2(0, -150), health: _tough);
      final place = enemy.position.clone();
      Future<double> damageIn(double seconds) async {
        final before = enemy.health;
        for (int i = 0; i < seconds * 1000 / 16; i++) {
          enemy.position.setFrom(place);
          await t.pump(frame);
        }
        return before - enemy.health;
      }

      await damageIn(1);
      final normal = await damageIn(4);
      game.pickUp(OverdriveBuff.ID);
      expect(await damageIn(4), closeTo(normal * 2, normal * 0.3));
      await damageIn(5);
      expect(game.buffs.isActive(OverdriveBuff.ID), isFalse);
      expect(await damageIn(4), closeTo(normal, normal * 0.3));
      await closeGame(t);
    });

    testWidgets('Stasis stops enemies and their shots, then lets go', (
      t,
    ) async {
      final game = await bootEmptyGame(t);
      game
        ..makePlayerImmortal()
        ..player.damage = 0;
      final enemy = game.spawn('triangle', Vector2(400, 0), health: _tough);
      final bullet = EnemyBullet(
        position: Vector2(0, -350),
        direction: Vector2(1, 0),
        damage: 1,
        speed: 60,
        source: '',
        maxLifetime: 60,
      );
      game.world.add(bullet);
      await play(t, 3);
      game.pickUp(StasisBuff.ID);
      final enemyAt = enemy.position.clone(),
          bulletAt = bullet.position.clone();
      await playSeconds(t, 3.5);
      expect(enemy.position, enemyAt);
      expect(bullet.position, bulletAt);
      await playSeconds(t, 1);
      expect(enemy.position, isNot(enemyAt));
      expect(bullet.position, isNot(bulletAt));
      await closeGame(t);
    });

    testWidgets('XP Surge doubles XP for a while', (t) async {
      final game = await bootEmptyGame(t);
      game.levelManager.xpToNextLevel = 10000;
      game.pickUp(XpSurgeBuff.ID);
      game.levelManager.addXP(10);
      expect(game.levelManager.currentXP, 20);
      await playSeconds(t, 10.5);
      game.levelManager.addXP(10);
      expect(game.levelManager.currentXP, 30);
      await closeGame(t);
    });

    testWidgets('Phase Cloak keeps hits and shoves away for a while', (
      t,
    ) async {
      final game = await bootEmptyGame(t);
      final player = game.player..shieldLayers = 0;
      game.pickUp(PhaseCloakBuff.ID);
      player.takeDamage(30, pushbackDirection: Vector2(1, 0));
      await play(t, 3);
      expect(player.health, 100);
      expect(player.position, Vector2.zero());
      await playSeconds(t, 5.2);
      player.takeDamage(30);
      expect(player.health, 70);
      await closeGame(t);
    });

    testWidgets('no buff survives a restart', (t) async {
      final game = await bootEmptyGame(t);
      for (final id in PowerUpFactory.getAllIds()) {
        game.pickUp(id);
      }
      game
        ..take('last_stand')
        ..take('chain_reaction');
      expect(game.buffs.active, isNotEmpty);
      game
        ..gameOver()
        ..restart();
      await play(t, 3);
      expect(game.buffs.active, isEmpty);
      expect(game.player.hasLastStand, isFalse);
      expect(game.player.chainReactionDamage, 0);
      await closeGame(t);
    });
  });

  group('perks', () {
    testWidgets('Lucky Star makes drops more likely', (t) async {
      final game = await bootEmptyGame(t);
      game.take('lucky_star');
      expect(
        game.player.luck * BalanceConfig.powerUpDropPerLuck,
        closeTo(0.05, 1e-9),
      );
      await closeGame(t);
    });

    testWidgets('Kill Rush speeds up after a kill, then fades', (t) async {
      final game = await bootEmptyGame(t);
      game.take('kill_rush');
      final enemy = game.spawn('square', Vector2(250, 0));
      await play(t, 2);
      expect(game.buffs.moveSpeed, 1);
      enemy.takeDamage(1e9);
      expect(game.buffs.moveSpeed, 1 + KillRushBuff.boost);
      expect(game.buffs.fireSpeed, 1 + KillRushBuff.boost);
      await playSeconds(t, 2.2);
      expect(game.buffs.moveSpeed, 1);
      await closeGame(t);
    });

    testWidgets('Last Stand saves the ship once per wave', (t) async {
      final game = await bootEmptyGame(t);
      final player = game.player..shieldLayers = 0;
      game.take('last_stand');
      player.takeDamage(500);
      final floor = player.maxHealth * BalanceConfig.lastStandHealth;
      expect(player.health, floor);
      await playSeconds(t, 1);
      player.takeDamage(500);
      expect(player.health, floor);
      await playSeconds(t, LastStandBuff.safeTime);

      game.enemyManager.currentWave++;
      player.takeDamage(500);
      expect(player.health, floor);
      await playSeconds(t, LastStandBuff.safeTime + 0.5);
      player.takeDamage(500);
      expect(game.isGameOver, isTrue);
      await closeGame(t);
    });

    testWidgets('Double Tap fires a second shot right behind', (t) async {
      final game = await bootEmptyGame(t);
      game.makePlayerImmortal();
      Future<int> shotsInOneSecond() async {
        final seen = <Bullet>{};
        for (int i = 0; i < 62; i++) {
          await t.pump(frame);
          seen.addAll(game.all<Bullet>());
        }
        return seen.length;
      }

      game.spawn('square', Vector2(0, -280), health: _tough);
      await playSeconds(t, 0.2);
      final normal = await shotsInOneSecond();
      for (int i = 0; i < 9; i++) {
        game.take('double_tap');
      }
      expect(game.player.doubleTapChance, BalanceConfig.maxDoubleTapChance);
      var doubled = 0;
      for (int i = 0; i < 6; i++) {
        doubled += await shotsInOneSecond();
      }
      expect(doubled, greaterThan(normal * 6));
      await closeGame(t);
    });

    testWidgets('Ricochet Rounds bounce a shot once', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      final near = game.spawn('square', Vector2(0, -120), health: _tough);
      final side = game.spawn('square', Vector2(160, -140), health: _tough);
      final last = game.spawn('square', Vector2(300, 0), health: _tough);
      game.player.enemyTimeScale = 0;
      game.take('ricochet_rounds');
      await play(t, 2);
      game.fireOnce(game.player.weaponManager.currentWeapon.id);
      await playSeconds(t, 2);
      expect(near.health, closeTo(_tough - 10, 0.1));
      expect(side.health, closeTo(_tough - 10, 0.1));
      expect(last.health, _tough);
      await closeGame(t);
    });

    testWidgets('Storm Core strikes by itself every few seconds', (t) async {
      final game = await bootEmptyGame(t);
      game
        ..makePlayerImmortal()
        ..holdFire();
      final enemy = game.spawn('square', Vector2(300, 0), health: _tough);
      game.take('storm_core');
      await playSeconds(t, BalanceConfig.stormInterval - 0.2);
      expect(enemy.health, _tough);
      await playSeconds(t, 0.3);
      expect(enemy.health, closeTo(_tough - 30, 0.1));
      expect(game.all<LightningEffect>(), hasLength(1));
      await closeGame(t);
    });

    testWidgets('Shield Burst hurts and pushes when a layer breaks', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      game.take('shield_burst');
      game.buffs.activate(const StasisBuff());
      final enemy = game.spawn('square', Vector2(90, 0), health: _tough);
      final boss = game.spawn(
        FortressBoss.ID,
        Vector2(-120, 0),
        health: _tough,
      );
      await play(t, 2);
      final bossAt = boss.position.clone();
      game.player.takeDamage(10);
      expect(game.player.health, 100);
      expect(enemy.health, closeTo(_tough - 30, 0.1));
      await playSeconds(t, 0.6);
      expect(enemy.position.x, greaterThan(150));
      expect(boss.position, bossAt);
      await closeGame(t);
    });

    testWidgets('Executioner hits weak enemies harder', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      final enemy = game.spawn('square', Vector2(300, 0), health: 1000);
      await play(t, 2);
      game.take('executioner');
      Combat.strike(game, enemy, 100);
      expect(enemy.health, 900);
      enemy.health = 240;
      Combat.strike(game, enemy, 100);
      expect(enemy.health, closeTo(80, 0.1));
      await closeGame(t);
    });

    testWidgets('Chain Reaction spreads a few steps and stops', (t) async {
      final game = await bootEmptyGame(t);
      game.holdFire();
      game.buffs.activate(const StasisBuff());
      game.take('chain_reaction');
      final line = [
        for (int i = 0; i < 9; i++)
          game.spawn('square', Vector2(250.0 + i * 80, 0), health: 5),
      ];
      await play(t, 2);
      line.first.takeDamage(1e9);
      expect(line[1].isDying, isFalse, reason: 'the next blast waits');
      await playSeconds(t, 2);
      final killed = line.where((enemy) => enemy.isDying).length;
      expect(killed, 1 + BalanceConfig.maxChainReactionSteps);
      await closeGame(t);
    });

    testWidgets('Chain Reaction survives a big crowd', (t) async {
      final game = await bootEmptyGame(t);
      game.makePlayerImmortal();
      game.take('chain_reaction');
      for (int i = 0; i < 150; i++) {
        game.spawn('square', Vector2(150.0 + i % 15 * 12, i / 2), health: 5);
      }
      await playSeconds(t, 5);
      expect(game.activeEnemies, isEmpty);
      expect(t.takeException(), isNull);
      await closeGame(t);
    });

    testWidgets('Weapon Master also fires the best spare weapon', (t) async {
      final game = await bootEmptyGame(t);
      game.makePlayerImmortal();
      final upgrade = UpgradeFactory.find('weapon_master')!;
      expect(upgrade.canOffer(game.player), isFalse);
      game.player.weaponManager
        ..unlockWeapon(PrismBouncer.ID)
        ..unlockWeapon(LaserBeam.ID);
      expect(upgrade.canOffer(game.player), isTrue);
      expect(game.player.weaponManager.spareWeapon!.id, LaserBeam.ID);
      game.player.weaponManager.unlockWeapon(NovaMines.ID);
      upgrade.applyTo(game.player);
      game.spawn('square', Vector2(0, -250), health: _tough);
      await playSeconds(t, 0.5);
      expect(game.all<Bullet>(), isNotEmpty);
      expect(game.all<NovaMine>(), isNotEmpty);
      await closeGame(t);
    });
  });
}

extension on SpaceShooterGame {
  double damageShareOf(String weaponId) {
    equip(weaponId);
    return player.weaponManager.currentWeapon.damageMultiplier;
  }
}
