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

/// Trickster that hides among copies of itself. They circle the player, fade
/// and swap places. With every copy gone it is dazed for a while, then makes
/// new ones.
class MirageBoss extends Boss with BossPhases, _Mask {
  MirageBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 380 + wave * 58,
         speed: 82 + wave * 0.8,
         lootValue: 36,
         color: Holo.purple,
         size: Vector2.all(68) * scale,
         contactDamage: 28,
       );

  static const String ID = 'mirage_boss';
  static const int copyCount = 3;
  static const double fadeTime = 0.5;
  static const double danceTime = 5;
  static const double dazedTime = 4.5;
  static const double dazedDamage = 1.5;

  /// How long the brackets give the real one away after a swap.
  static const double reticleTime = 1.3;

  final List<_Copy> _copies = [];

  /// Place in the circle for each mask, the real one first.
  final List<int> _places = List.generate(copyCount + 1, (i) => i);
  double _turn = 0;

  int get copiesLeft => _copies.length;
  bool get isDazed => isIn(_dazed);

  @override
  MirageBoss get _real => this;

  @override
  int get _seat => 0;

  /// 1 while the masks can be seen and hit, 0 at the moment they swap.
  double get presence {
    final faded = (phaseTime / fadeTime).clamp(0.0, 1.0);
    if (isIn(_fadeOut)) return 1 - faded;
    if (isIn(_fadeIn)) return faded;
    return 1;
  }

  /// Same distance on every side, inside the screen and within gun range.
  double get _reach => min(250, min(game.size.x, game.size.y) * 0.36);

  Vector2 _placeOf(int seat) {
    final a = _turn + _places[seat] * 2 * pi / _places.length;
    return player.position + Vector2(cos(a), sin(a)) * _reach;
  }

  @override
  bool get showsHealthBar => _copies.isEmpty && presence == 1;

  @override
  double modifyIncomingDamage(double damage) =>
      super.modifyIncomingDamage(damage) * (isDazed ? dazedDamage : 1);

  // === Phases ===

  /// Flies in alone, so the player sees who to look for.
  @override
  void firstPhase(double dt) {
    moveAlong(toPlayer, dt);
    if (distanceToPlayer > _reach && phaseTime < 5) return;
    game.effects.word(position, 'FIND ME', color: Holo.gold, size: 22);
    enter(_fadeOut);
  }

  void _fadeOut(double dt) {
    if (phaseTime < fadeTime) return;
    if (_copies.isEmpty) _makeCopies();
    _swap();
    enter(_fadeIn);
  }

  void _fadeIn(double dt) {
    _circle(dt);
    if (phaseTime >= fadeTime) enter(_dance);
  }

  void _dance(double dt) {
    _circle(dt);
    takeSeat(dt);
    if (phaseTime >= danceTime) enter(_fadeOut);
  }

  void _dazed(double dt) {
    moveAlong(toPlayer, dt, pace: 0.25);
    if (phaseTime >= dazedTime) enter(_fadeOut);
  }

  void _circle(double dt) => _turn += 0.3 * tempo * dt;

  void _makeCopies() {
    for (int seat = 1; seat <= copyCount; seat++) {
      final copy = _Copy(this, seat);
      _copies.add(copy);
      game.world.add(copy);
    }
  }

  void _swap() {
    _places.shuffle(Boss.random);
    _turn += Boss.random.nextDouble() * pi / 2;
    for (final _Mask mask in [this, ..._copies]) {
      game.effects.burst(mask.position, color, count: 8, speed: 90);
      mask.position.setFrom(_placeOf(mask._seat));
    }
  }

  void _loseCopy(_Copy copy) {
    _copies.remove(copy);
    if (_copies.isNotEmpty) return;
    game.effects.word(position, 'FOUND', color: Holo.gold, size: 24);
    enter(_dazed);
  }

  // === Drawing ===

  /// The core of the real one blinks gold; the copies never do.
  bool get _isBlinking => clock % 1.5 < 0.45;

  @override
  void renderShape(Canvas canvas) {
    final justSwapped = isIn(_dance) && phaseTime < reticleTime;
    if (justSwapped || isDazed || isIn(firstPhase)) {
      drawReticle(canvas, tint: Holo.gold);
    }
    drawMask(canvas, core: isDazed || _isBlinking ? Holo.gold : Holo.purple);
    if (!isDazed) return;
    drawTimer(canvas, 1 - phaseTime / dazedTime, Holo.gold);
    for (int i = 0; i < 3; i++) {
      final a = clock * 4 + i * 2 * pi / 3;
      Holo.drawOrb(
        canvas,
        middle + Offset(cos(a) * radius * 0.7, sin(a) * 6 - radius * 0.95),
        2.5,
        Holo.gold,
      );
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Mirage',
      title: 'The Laughing Mask',
      description: 'Hides among three copies of itself and keeps swapping.',
      tip: 'The real one blinks gold. A wrong guess bursts into shots.',
      color: Holo.purple,
      waves: [10],
    ),
    (player, wave, position, scale) => MirageBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}

/// What the real Mirage and its copies share: the seat in the circle, the gun
/// and the look, so nothing but the tell sets them apart.
mixin _Mask on EnemyGuns {
  static const Shot bolt = Shot(
    damage: 15,
    speed: 150,
    life: 4,
    color: Holo.purple,
  );
  static const double _aimTime = 0.6;

  MirageBoss get _real;
  int get _seat;

  late final Every _fire = Every(2.8, firstIn: 1 + _seat * 0.7);

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  /// Half gone is out of reach, for the guns as well as for the damage.
  @override
  bool get isTargetable => _real.presence > 0.5;

  @override
  double modifyIncomingDamage(double damage) => isTargetable ? damage : 0;

  void takeSeat(double dt) {
    final way = _real._placeOf(_seat) - position;
    final distance = way.length;
    if (distance > 1) {
      moveAlong(way / distance, dt, pace: min(1, distance / 12));
    }
    if (_fire.tick(dt)) shoot(bolt, toPlayer);
  }

  void drawMask(Canvas canvas, {required Color core}) {
    final w = size.x;
    final opacity = _real.presence;
    if (opacity <= 0) return;

    canvas
      ..save()
      ..translate(w / 2, w / 2)
      ..rotate(0.12 * sin(_real.clock * 2.2 + _seat))
      ..translate(-w / 2, -w / 2);
    drawBody(
      canvas,
      MirageBoss.ID,
      () => _outline(w),
      strokeWidth: 2,
      opacity: opacity,
    );
    Holo.sprite(canvas, 'mirage_face', w, w, _paintFace, opacity: opacity);
    if (opacity > 0.5) {
      Holo.drawOrb(canvas, Offset(w / 2, w * 0.37), w * 0.055, core);
      final left = (1 - _fire.progress) * _fire.interval;
      if (left < _aimTime) {
        final charge = 1 - left / _aimTime;
        Holo.drawOrb(
          canvas,
          Offset(w / 2, w * 0.76),
          w * 0.09 * charge,
          Holo.danger,
        );
      }
    }
    canvas.restore();
  }

  /// Jester mask: a pointed face under a hat with three horns.
  static Path _outline(double w) => Path()
    ..moveTo(w * 0.5, w)
    ..quadraticBezierTo(w * 0.22, w * 0.88, w * 0.24, w * 0.5)
    ..quadraticBezierTo(w * 0.14, w * 0.4, w * 0.02, w * 0.6)
    ..quadraticBezierTo(w * -0.02, w * 0.16, w * 0.34, w * 0.2)
    ..quadraticBezierTo(w * 0.44, w * 0.16, w * 0.5, w * -0.06)
    ..quadraticBezierTo(w * 0.56, w * 0.16, w * 0.66, w * 0.2)
    ..quadraticBezierTo(w * 1.02, w * 0.16, w * 0.98, w * 0.6)
    ..quadraticBezierTo(w * 0.86, w * 0.4, w * 0.76, w * 0.5)
    ..quadraticBezierTo(w * 0.78, w * 0.88, w * 0.5, w)
    ..close();

  /// The teal half, bells, eyes and grin.
  void _paintFace(Canvas canvas) {
    final w = size.x;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(w / 2, -20, w / 2 + 20, w + 40));
    Holo.drawShape(
      canvas,
      _outline(w),
      color: Holo.teal,
      strokeWidth: 2,
      fillOpacity: 0.3,
    );
    canvas.restore();

    for (final bell in [
      Offset(w * 0.02, w * 0.62),
      Offset(w * 0.5, w * -0.07),
      Offset(w * 0.98, w * 0.62),
    ]) {
      canvas.drawCircle(bell, w * 0.055, Paint()..color = Holo.white);
    }

    final brim = Path()
      ..moveTo(w * 0.24, w * 0.5)
      ..quadraticBezierTo(w * 0.5, w * 0.4, w * 0.76, w * 0.5);
    final grin = Path()
      ..moveTo(w * 0.33, w * 0.7)
      ..quadraticBezierTo(w * 0.5, w * 0.92, w * 0.67, w * 0.7)
      ..quadraticBezierTo(w * 0.5, w * 0.82, w * 0.33, w * 0.7)
      ..close();
    Holo.drawShape(canvas, brim, color: Holo.white, fillOpacity: 0);
    Holo.drawShape(canvas, grin, color: Holo.white, fillOpacity: 0.9);
    for (final side in [-1, 1]) {
      Offset at(double x, double y) => Offset(w * (0.5 + side * x), w * y);
      final outer = at(0.2, 0.52), inner = at(0.05, 0.62);
      final top = at(0.1, 0.51), bottom = at(0.15, 0.64);
      Holo.drawShape(
        canvas,
        Path()
          ..moveTo(outer.dx, outer.dy)
          ..quadraticBezierTo(top.dx, top.dy, inner.dx, inner.dy)
          ..quadraticBezierTo(bottom.dx, bottom.dy, outer.dx, outer.dy)
          ..close(),
        color: Holo.white,
        strokeWidth: 1,
        fillOpacity: 0.95,
        scanlines: false,
      );
    }
  }
}

/// False Mirage. Three hits break it, and it answers with a ring of shots.
class _Copy extends EnemyPart with EnemyGuns, _Mask {
  _Copy(this._real, this._seat)
    : super(
        owner: _real,
        position: _real.position.clone(),
        health: 30,
        color: Holo.purple,
        size: _real.size.clone(),
        speed: _real.speed,
        contactDamage: 15,
      );

  static const int hitsToBreak = 3;
  static const Shot _shard = Shot(damage: 15, speed: 130, life: 4);

  @override
  final MirageBoss _real;

  @override
  final int _seat;

  @override
  bool get showsHealthBar => false;

  /// Weak shots count as a full hit, so guessing never takes long.
  @override
  double modifyIncomingDamage(double damage) {
    final taken = super.modifyIncomingDamage(damage);
    return taken > 0 ? max(taken, maxHealth / hitsToBreak) : 0;
  }

  @override
  void onDeath() {
    if (_real.isDying) return;
    shootRing(_shard, 8, offset: _real.clock);
    _real._loseCopy(this);
  }

  @override
  void updateMovement(double dt) {
    if (_real.presence == 1) takeSeat(dt);
  }

  @override
  void renderShape(Canvas canvas) => drawMask(canvas, core: Holo.purple);
}
