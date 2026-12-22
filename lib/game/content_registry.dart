import '../components/bosses/architect_boss.dart';
import '../components/bosses/berserker_boss.dart';
import '../components/bosses/fortress_boss.dart';
import '../components/bosses/gunship_boss.dart';
import '../components/bosses/hydra_boss.dart';
import '../components/bosses/leviathan_boss.dart';
import '../components/bosses/mirage_boss.dart';
import '../components/bosses/nexus_boss.dart';
import '../components/bosses/prism_boss.dart';
import '../components/bosses/shielder_boss.dart';
import '../components/bosses/singularity_boss.dart';
import '../components/bosses/splitter_boss.dart';
import '../components/bosses/summoner_boss.dart';
import '../components/bosses/timekeeper_boss.dart';
import '../components/bosses/vortex_boss.dart';
import '../components/enemies/kamikaze_enemy.dart';
import '../components/enemies/lancer_enemy.dart';
import '../components/enemies/pentagon_enemy.dart';
import '../components/enemies/ranger_enemy.dart';
import '../components/enemies/scout_enemy.dart';
import '../components/enemies/splinter_enemy.dart';
import '../components/enemies/square_enemy.dart';
import '../components/enemies/tank_enemy.dart';
import '../components/enemies/triangle_enemy.dart';
import '../components/enemies/weaver_enemy.dart';
import '../components/power_ups/bomb_power_up.dart';
import '../components/power_ups/health_power_up.dart';
import '../components/power_ups/magnet_power_up.dart';
import '../components/power_ups/overdrive_power_up.dart';
import '../components/power_ups/phase_cloak_power_up.dart';
import '../components/power_ups/shield_cell_power_up.dart';
import '../components/power_ups/stasis_power_up.dart';
import '../components/power_ups/xp_surge_power_up.dart';
import '../weapons/arc_blade.dart';
import '../weapons/gravity_well.dart';
import '../weapons/laser_beam.dart';
import '../weapons/missile_launcher.dart';
import '../weapons/nova_mines.dart';
import '../weapons/plasma_spreader.dart';
import '../weapons/prism_bouncer.dart';
import '../weapons/pulse_cannon.dart';
import '../weapons/railgun.dart';
import '../weapons/shotgun_blaster.dart';
import '../weapons/tesla_coil.dart';

bool _registered = false;

/// Register every enemy, boss, weapon and power-up. New content only needs a
/// line here. Safe to call more than once; the menu's codex uses it too.
void registerContent() {
  if (_registered) return;
  _registered = true;

  // Enemies
  TriangleEnemy.init();
  SquareEnemy.init();
  PentagonEnemy.init();
  ScoutEnemy.init();
  TankEnemy.init();
  RangerEnemy.init();
  KamikazeEnemy.init();
  WeaverEnemy.init();
  LancerEnemy.init();
  SplinterEnemy.init();

  // Bosses
  ShielderBoss.init();
  SplitterBoss.init();
  GunshipBoss.init();
  SummonerBoss.init();
  VortexBoss.init();
  FortressBoss.init();
  BerserkerBoss.init();
  ArchitectBoss.init();
  HydraBoss.init();
  NexusBoss.init();
  PrismBoss.init();
  MirageBoss.init();
  LeviathanBoss.init();
  SingularityBoss.init();
  TimekeeperBoss.init();

  // Weapons
  PulseCannon.init();
  PlasmaSpreader.init();
  Railgun.init();
  MissileLauncher.init();
  LaserBeam.init();
  ShotgunBlaster.init();
  TeslaCoil.init();
  ArcBlade.init();
  PrismBouncer.init();
  GravityWell.init();
  NovaMines.init();

  // Power-ups
  HealthPowerUp.init();
  BombPowerUp.init();
  MagnetPowerUp.init();
  ShieldCellPowerUp.init();
  OverdrivePowerUp.init();
  StasisPowerUp.init();
  XpSurgePowerUp.init();
  PhaseCloakPowerUp.init();
}
