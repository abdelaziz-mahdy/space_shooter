import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import '../enemies/enemy_part.dart';
import 'boss.dart';
import 'gunship_boss.dart';
import 'shielder_boss.dart';
import 'splitter_boss.dart';
import 'summoner_boss.dart';
import 'vortex_boss.dart';

/// One form of the Nexus: its hull, its speed and what it does each frame.
class _Form {
  const _Form({
    required this.until,
    required this.sides,
    required this.color,
    required this.pace,
    required this.act,
  });

  /// Health share at which it gives way to the next form.
  final double until;
  final int sides;
  final Color color;
  final double pace;
  final void Function(double dt) act;
}

/// The wave 50 finale. Changes form twice, untouchable while it does, and
/// calls two old bosses for help near the end.
class NexusBoss extends Boss {
  NexusBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 700 + wave * 90,
         speed: 34,
         lootValue: 55,
         color: Holo.blue,
         size: Vector2.all(84) * scale,
         contactDamage: 38,
       );

  static const String ID = 'nexus_boss';
  static const double morphTime = 2;
  static const double helpHealth = 0.15;
  static const int maxMines = 6;
  static const int xpPerForm = 20;
  static const List<String> _helpers = [
    ShielderBoss.ID,
    GunshipBoss.ID,
    VortexBoss.ID,
    SplitterBoss.ID,
    SummonerBoss.ID,
  ];
  static const Shot _spiral = Shot(
    damage: 20,
    speed: 140,
    life: 4,
    color: Holo.blue,
  );
  static const Shot _rapid = Shot(damage: 18, speed: 220, color: Holo.purple);

  late final List<_Form> _forms = [
    _Form(until: 0.66, sides: 3, color: Holo.blue, pace: 1, act: _actCalm),
    _Form(
      until: 0.33,
      sides: 4,
      color: Holo.danger,
      pace: 1.6,
      act: _actHunter,
    ),
    _Form(until: 0, sides: 5, color: Holo.purple, pace: 2.2, act: _actFury),
  ];

  final Every _burst = Every(1.4);
  final Every _missiles = Every(1.5);
  final Every _warp = Every(4);
  final Every _shots = Every(0.4);
  final Every _layMine = Every(3, firstIn: 1);
  final List<_AreaMine> _mines = [];

  int _formIndex = 0;
  double _morphLeft = 0;
  bool _calledHelp = false;

  _Form get _form => _forms[_formIndex];
  bool get isMorphing => _morphLeft > 0;

  /// 1, 2 or 3.
  int get formNumber => _formIndex + 1;

  // A circle fits all three hulls, so it never has to be rebuilt.
  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  double modifyIncomingDamage(double damage) {
    if (isMorphing) return 0;
    // One huge hit can't skip a form.
    final floor = _form.until * maxHealth;
    return floor > 0 ? min(damage, max(0.0, health - floor + 1)) : damage;
  }

  @override
  void takeDamage(
    double damage, {
    bool isCrit = false,
    bool showDamageNumber = true,
  }) {
    super.takeDamage(
      damage,
      isCrit: isCrit,
      showDamageNumber: showDamageNumber,
    );
    if (isDying || isMorphing) return;
    if (_formIndex < _forms.length - 1 &&
        health <= _form.until * maxHealth + 1) {
      _morph();
    } else if (!_calledHelp && healthShare <= helpHealth) {
      _callHelp();
    }
  }

  void _morph() {
    _formIndex++;
    _morphLeft = morphTime;
    game
      ..dropXP(position + Vector2(0, size.y), xpPerForm)
      ..effects.ring(position, size.x * 3, _form.color, life: 0.9, width: 8)
      ..effects.word(
        position,
        'FORM $formNumber',
        color: _form.color,
        size: 24,
      );
  }

  void _callHelp() {
    _calledHelp = true;
    final picks = List.of(_helpers)..shuffle(Boss.random);
    for (int i = 0; i < 2; i++) {
      summon(
        picks[i],
        position + Vector2(i == 0 ? -220 : 220, 0),
        scale: 0.7,
        healthShare: 0.4,
      );
    }
  }

  @override
  void updateMovement(double dt) {
    angle += dt;
    if (isMorphing) {
      _morphLeft -= dt;
      return;
    }
    moveAlong(toPlayer, dt, pace: _form.pace);
    _form.act(dt);
  }

  void _actCalm(double dt) {
    if (_burst.tick(dt)) shootRing(_spiral, 10, offset: angle);
  }

  void _actHunter(double dt) {
    if (_warp.tick(dt)) warp(Boss.randomOffset(300, 450));
    if (_missiles.tick(dt)) {
      for (final side in [-pi / 8, pi / 8]) {
        shootMissile(toPlayer..rotate(side), damage: 25, speed: 180);
      }
    }
  }

  void _actFury(double dt) {
    if (_shots.tick(dt)) shoot(_rapid, toPlayer);
    _mines.removeWhere((mine) => mine.isDying);
    if (_mines.length < maxMines && _layMine.tick(dt)) {
      final mine = _AreaMine(this);
      _mines.add(mine);
      game.world.add(mine);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas, tint: _form.color);
    final morph = isMorphing ? 1 - _morphLeft / morphTime : 0.0;
    if (isMorphing) {
      for (int i = 0; i < 3; i++) {
        final t = (morph * 2 + i / 3) % 1.0;
        Holo.drawShape(
          canvas,
          Holo.ringPath(middle, radius * (1 + 1.5 * t), _form.sides),
          color: _form.color.withValues(alpha: 1 - t),
          fillOpacity: 0,
          scanlines: false,
        );
      }
    }
    drawBody(
      canvas,
      'nexus_$_formIndex',
      () => Holo.polygonPath(size, _form.sides),
      tint: _form.color,
      strokeWidth: 2.4,
    );
    for (int i = 1; i <= 2; i++) {
      Holo.drawShape(
        canvas,
        Holo.ringPath(
          middle,
          radius * (0.75 - 0.25 * i),
          _form.sides,
          rotation: -clock * (1 + i * 0.6),
        ),
        color: Color.lerp(_form.color, Holo.white, 0.3 * i)!,
        scanlines: false,
      );
    }
    Holo.drawOrb(
      canvas,
      middle,
      radius * (0.1 + 0.03 * sin(clock * 5)),
      Holo.white,
    );
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Nexus',
      title: 'Heart of the Void',
      description: 'Changes form twice, and calls old bosses for help.',
      tip: 'It cannot be hurt while it changes. Use that time to heal.',
      color: Holo.white,
      waves: [50],
      inPool: false,
    ),
    (player, wave, position, scale) =>
        NexusBoss(position: position, player: player, wave: wave, scale: scale),
  );
}

/// Mine left behind by the last form; fades after a while.
class _AreaMine extends EnemyPart {
  _AreaMine(NexusBoss nexus)
    : super(
        owner: nexus,
        position: nexus.position.clone(),
        health: 40,
        color: Holo.purple,
        size: Vector2.all(26),
        contactDamage: 30,
      );

  double _left = 12;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void updateMovement(double dt) {
    angle += dt;
    _left -= dt;
    if (_left <= 0) vanish();
  }

  @override
  void renderShape(Canvas canvas) {
    final middle = Offset(size.x / 2, size.y / 2);
    drawBody(
      canvas,
      'area_mine',
      () => Holo.starPath(middle, size.x / 2, size.x * 0.3, 6),
    );
    Holo.drawOrb(canvas, middle, 3 + sin(_left * 6), Holo.danger);
  }
}
