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

/// Huge, slow battle station: four corner guns that can be shot off, and a
/// ring of mines that keeps filling up.
class FortressBoss extends Boss {
  FortressBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 450 + wave * 72,
         speed: 24 + wave * 0.3,
         lootValue: 45,
         color: Holo.blue,
         size: Vector2.all(120) * scale,
         contactDamage: 40,
       );

  static const String ID = 'fortress_boss';
  static const int maxMines = 8;
  static const Shot bolt = Shot(damage: 22, speed: 180, life: 4);

  /// Mines by orbit slot; a free slot is null.
  final List<_OrbitMine?> _mines = List.filled(maxMines, null);
  final Every _fire = Every(2.5);
  final Every _layMine = Every(4, firstIn: 1.5);

  @override
  Future<void> addHitbox() async => add(RectangleHitbox());

  @override
  void onMount() {
    super.onMount();
    for (int corner = 0; corner < 4; corner++) {
      game.world.add(_Turret(this, corner));
    }
  }

  /// World position of one of the four corners of the turning hull.
  Vector2 cornerAt(int corner) {
    final a = angle + pi / 4 + corner * pi / 2;
    return position + Vector2(cos(a), sin(a)) * (radius * sqrt2);
  }

  @override
  void updateMovement(double dt) {
    // Drifts closer, and hurries if the player tries to leave it behind.
    if (distanceToPlayer > 300) {
      moveAlong(toPlayer, dt, pace: distanceToPlayer > 700 ? 5 : 1);
    }
    angle += 0.4 * dt;

    if (_fire.tick(dt)) shootRing(bolt, 8, offset: angle);

    for (int i = 0; i < maxMines; i++) {
      if (_mines[i]?.isDying ?? false) _mines[i] = null;
    }
    final free = _mines.indexOf(null);
    if (free >= 0 && _layMine.tick(dt)) {
      game.world.add(_mines[free] = _OrbitMine(this, free));
    }
  }

  @override
  void renderShape(Canvas canvas) {
    drawReticle(canvas);
    drawBody(
      canvas,
      ID,
      () => Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & Size(size.x, size.y),
            Radius.circular(size.x * 0.08),
          ),
        ),
      strokeWidth: 2.4,
    );
    Holo.drawShape(
      canvas,
      Holo.ringPath(middle, radius * 0.62, 8, rotation: clock * -0.8),
      color: Holo.blue,
      scanlines: false,
    );
    Holo.drawCircle(
      canvas,
      middle,
      radius * (0.2 + 0.08 * _fire.progress),
      color: Holo.danger,
      fillOpacity: 0.2 + 0.5 * _fire.progress,
    );
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Fortress',
      title: 'The Walking Wall',
      description:
          'A huge battle station with four corner guns and a ring of mines.',
      tip: 'Shoot the corner guns off and it loses most of its fire.',
      color: Holo.blue,
      waves: [30],
    ),
    (player, wave, position, scale) => FortressBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}

/// Corner gun; fires pairs of shots at the player until destroyed.
class _Turret extends EnemyPart with EnemyGuns {
  _Turret(this._fortress, this._corner)
    : super(
        owner: _fortress,
        position: _fortress.cornerAt(_corner),
        health: 60 + _fortress.wave * 6,
        color: Holo.danger,
        size: Vector2.all(_fortress.size.x * 0.24),
        contactDamage: 10,
      );

  final FortressBoss _fortress;
  final int _corner;
  late final Every _burst = Every(1.6, firstIn: 0.8 + _corner * 0.4);
  final Every _second = Every(0.15);
  bool _secondShot = false;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void updateMovement(double dt) {
    position.setFrom(_fortress.cornerAt(_corner));
    faceToward(toPlayer);
    if (_burst.tick(dt)) {
      shoot(FortressBoss.bolt, toPlayer);
      _secondShot = true;
      _second.reset();
    } else if (_secondShot && _second.tick(dt)) {
      shoot(FortressBoss.bolt, toPlayer);
      _secondShot = false;
    }
  }

  @override
  void renderShape(Canvas canvas) {
    final w = size.x;
    drawBody(
      canvas,
      'fortress_turret',
      () => Path()
        ..addRect(Rect.fromLTWH(w * 0.4, -w * 0.25, w * 0.2, w * 0.5))
        ..addOval(Rect.fromLTWH(w * 0.1, w * 0.1, w * 0.8, w * 0.8)),
    );
  }
}

/// Mine circling the fortress.
class _OrbitMine extends EnemyPart {
  _OrbitMine(this._fortress, this._slot)
    : super(
        owner: _fortress,
        position: _fortress.position.clone(),
        health: 20,
        color: Holo.gold,
        size: Vector2.all(20),
        contactDamage: 25,
      );

  final FortressBoss _fortress;
  final int _slot;
  double _reach = 0;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void updateMovement(double dt) {
    _reach = min(1, _reach + dt);
    final a = _slot * 2 * pi / FortressBoss.maxMines + _fortress.clock * pi / 6;
    position
      ..setValues(cos(a), sin(a))
      ..scale(_fortress.size.x * 1.15 * _reach)
      ..add(_fortress.position);
    angle += dt * 2;
  }

  @override
  void renderShape(Canvas canvas) => drawBody(
    canvas,
    'orbit_mine',
    () => Holo.starPath(
      Offset(size.x / 2, size.y / 2),
      size.x / 2,
      size.x * 0.32,
      8,
    ),
  );
}
