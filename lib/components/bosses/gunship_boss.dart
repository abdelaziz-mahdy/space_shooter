import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import 'boss.dart';

/// One of the gunship's firing modes; its tips glow in [color].
class _Pattern {
  const _Pattern(this.color, this.interval, this.fire);

  final Color color;
  final double interval;
  final void Function() fire;
}

/// Long-range gunner that cycles through three firing patterns. After each one
/// its guns overheat and it takes double damage for a moment.
class GunshipBoss extends Boss {
  GunshipBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 450 + wave * 65,
         speed: 40 + wave * 0.8,
         lootValue: 38,
         color: Holo.orange,
         size: Vector2.all(70) * scale,
         contactDamage: 28,
       );

  static const String ID = 'gunship_boss';
  static const double patternTime = 6;
  static const double overheatTime = 1.5;
  static const Shot _bolt = Shot(damage: 20, speed: 180, color: Holo.orange);

  late final List<_Pattern> _patterns = [
    _Pattern(Holo.teal, 1.1, _fireSpiral),
    _Pattern(Holo.gold, 0.5, _fireStream),
    _Pattern(Holo.danger, 1.6, _fireCone),
  ];

  int _cycle = 0;
  double _overheatLeft = 0;
  double _spiral = 0;
  final Every _switch = Every(patternTime);
  late final Every _fire = Every(_pattern.interval);

  _Pattern get _pattern => _patterns[_cycle % _patterns.length];
  bool get isOverheated => _overheatLeft > 0;

  /// Shots get faster with every pattern it finishes.
  double get _pace => min(1.8, 1 + _cycle * 0.08);

  @override
  Future<void> addHitbox() async => addPolygonHitbox(5);

  @override
  double modifyIncomingDamage(double damage) =>
      isOverheated ? damage * 2 : damage;

  @override
  void updateMovement(double dt) {
    keepRange(dt, near: 340, far: 460, strafe: 0.8);
    faceToward(toPlayer);

    if (isOverheated) {
      _overheatLeft -= dt;
      if (!isOverheated) {
        _cycle++;
        _fire
          ..interval = _pattern.interval
          ..reset();
      }
      return;
    }
    if (_switch.tick(dt)) {
      _overheatLeft = overheatTime;
      game.effects.word(position, 'OVERHEATED', color: Holo.gold, size: 20);
      return;
    }
    if (_fire.tick(dt)) _pattern.fire();
  }

  void _fireSpiral() {
    shootRing(_bolt, 12, offset: _spiral, pace: _pace);
    _spiral += pi / 12;
  }

  void _fireStream() => shootSpread(_bolt, toPlayer, 3, pi / 16, pace: _pace);

  void _fireCone() => shootSpread(_bolt, toPlayer, 11, pi / 26, pace: _pace);

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    drawBody(
      canvas,
      isOverheated ? 'gunship_hot' : ID,
      () => Holo.starPath(middle, radius, radius * 0.5, 5),
      tint: isOverheated ? Holo.gold : color,
      strokeWidth: 2,
    );
    if (isOverheated) {
      drawTimer(canvas, _overheatLeft / overheatTime, Holo.gold);
      return;
    }
    final glow = 3 + 2.5 * _fire.progress;
    for (int i = 0; i < 5; i++) {
      final a = -pi / 2 + i * 2 * pi / 5;
      Holo.drawOrb(
        canvas,
        middle + Offset(cos(a), sin(a)) * radius,
        glow,
        _pattern.color,
      );
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Gunship',
      title: 'Storm of the Rim',
      description: 'Cycles through three firing patterns, faster every time.',
      tip: 'It overheats after each pattern and takes double damage.',
      color: Holo.orange,
      waves: [15],
    ),
    (player, wave, position, scale) => GunshipBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
