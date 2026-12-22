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

/// Jumps along the corners of invisible shapes around the player and hides
/// behind walls that stop shots. The walls grow guns when it is hurt.
class ArchitectBoss extends Boss {
  ArchitectBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 520 + wave * 72,
         speed: 38 + wave * 0.7,
         lootValue: 48,
         color: Holo.gold,
         size: Vector2.all(76) * scale,
         contactDamage: 33,
       );

  static const String ID = 'architect_boss';
  static const int wallCount = 3;
  static const double _jumpWarning = 0.5;
  static const Shot _bolt = Shot(damage: 20, speed: 160, color: Holo.gold);

  /// Corner counts of the shapes it traces, one after the other.
  static const List<int> _shapes = [4, 3, 5];

  final List<_Wall> _walls = [];
  final Every _jump = Every(3);
  final Every _fire = Every(2);
  final Every _rebuild = Every(15, firstIn: 0);
  int _shape = 0;
  int _corner = 0;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(10);

  Vector2 get _nextCorner {
    final a = -pi / 2 + _corner * 2 * pi / _shapes[_shape];
    final reach = min(300.0, game.size.x * 0.4);
    return Vector2(cos(a), sin(a)) * reach;
  }

  @override
  void updateMovement(double dt) {
    angle += 0.8 * dt;
    if (_jump.tick(dt)) {
      warp(_nextCorner);
      if (++_corner >= _shapes[_shape]) {
        _corner = 0;
        _shape = (_shape + 1) % _shapes.length;
      }
    }
    if (_fire.tick(dt)) {
      shootRing(_bolt, _shapes[_shape] * 4, offset: clock);
    }
    if (_rebuild.tick(dt)) _buildWalls();
  }

  void _buildWalls() {
    for (final wall in _walls) {
      wall.vanish();
    }
    _walls.clear();
    for (int i = 0; i < wallCount; i++) {
      final wall = _Wall(this, i);
      _walls.add(wall);
      game.world.add(wall);
    }
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    drawBody(
      canvas,
      ID,
      () => Holo.starPath(middle, radius, radius * 0.76, 10),
      strokeWidth: 2,
    );
    Holo.drawShape(
      canvas,
      Holo.ringPath(
        middle,
        radius * 0.5,
        _shapes[_shape],
        rotation: -angle - pi / 2,
      ),
      color: Holo.white,
      scanlines: false,
    );
    final left = (1 - _jump.progress) * _jump.interval;
    if (left < _jumpWarning) {
      drawTimer(canvas, 1 - left / _jumpWarning, Holo.white, gap: 5);
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Architect',
      title: 'Builder of Cages',
      description: 'Jumps around you in perfect shapes and hides behind walls.',
      tip: 'Shoot between the walls, or break them before they grow guns.',
      color: Holo.gold,
      waves: [40],
    ),
    (player, wave, position, scale) => ArchitectBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}

/// Wall circling the architect. Stops shots until it breaks.
class _Wall extends EnemyPart with EnemyGuns {
  _Wall(this._architect, this._slot)
    : super(
        owner: _architect,
        position: _architect.position.clone(),
        health: 100 + _architect.wave * 5,
        color: Holo.gold,
        size: Vector2(_architect.size.x * 0.95, 14),
        contactDamage: 15,
      );

  static const Shot _bolt = Shot(damage: 18, speed: 140, color: Holo.gold);

  final ArchitectBoss _architect;
  final int _slot;
  final Every _fire = Every(1.5);

  bool get isArmed => _architect.healthShare <= 0.5;

  @override
  Future<void> addHitbox() async => add(RectangleHitbox());

  @override
  void updateMovement(double dt) {
    final a = _slot * 2 * pi / ArchitectBoss.wallCount + _architect.clock * 0.7;
    final out = Vector2(cos(a), sin(a));
    position
      ..setFrom(out)
      ..scale(_architect.size.x * 1.15)
      ..add(_architect.position);
    faceToward(out);
    if (isArmed && _fire.tick(dt)) shoot(_bolt, toPlayer);
  }

  @override
  void renderShape(Canvas canvas) {
    drawBody(
      canvas,
      'architect_wall',
      () => Path()..addRect(Offset.zero & Size(size.x, size.y)),
      strokeWidth: 2,
    );
    if (isArmed) {
      Holo.drawOrb(
        canvas,
        Offset(size.x / 2, size.y / 2),
        3 + 2 * _fire.progress,
        Holo.danger,
      );
    }
  }
}
