import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../base_rendered_component.dart';
import '../enemies/enemy_guns.dart';
import '../enemies/enemy_part.dart';
import '../player_projectile.dart';
import 'boss.dart';

/// Black hole that pulls the player in, bends shots and is guarded by rocks.
/// Every few seconds it swallows the rocks, collapses and sends out a ring
/// with one gap. It is weak from the collapse until it lights up again.
class SingularityBoss extends Boss with BossPhases {
  SingularityBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
  }) : super(
         health: 430 + wave * 70,
         speed: 28 + wave * 0.3,
         lootValue: 46,
         color: Holo.orange,
         size: Vector2.all(84) * scale,
         contactDamage: 38,
       );

  static const String ID = 'singularity_boss';
  static const int rockCount = 6;
  static const double feedTime = 6.5;
  static const double collapseTime = 1.5;
  static const double drainedTime = 2.8;
  static const double weakDamage = 1.6;

  /// Strongest pull, as a share of the player's own speed.
  static const double maxPull = 0.42;
  static const Shot _bolt = Shot(
    damage: 17,
    speed: 130,
    life: 5,
    color: Holo.orange,
  );

  /// Rocks by orbit slot; a free slot is null.
  final List<_Rock?> _rocks = List.filled(rockCount, null);
  final Every _throwRock = Every(1.1, firstIn: 0.2);
  final Every _fire = Every(0.55);
  final Every _stream = Every(0.03);
  double _spin = 0;
  double _boltAngle = 0;
  double _gapAngle = 0;

  bool get isCollapsing => isIn(_collapse);
  bool get isWeak => isCollapsing || isIn(_drained);

  /// Direction of the gap in the coming ring.
  double get gapAngle => _gapAngle;

  /// 1 while the disc shines, 0 when it is burnt out.
  double get _glow {
    if (isCollapsing) return 1 - _ease(phaseTime / collapseTime);
    if (isIn(_drained)) return 0;
    if (!isMounted) return 1; // A picture in the codex.
    return _ease(phaseTime / 0.8);
  }

  static double _ease(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  /// Speed at which the player is drawn in: weaker farther out, and never
  /// close to what the ship can do itself.
  double get pullSpeed {
    if (isWeak) return 0;
    final reach = game.size.length * 0.6;
    final closeness = (1 - distanceToPlayer / reach).clamp(0.0, 1.0);
    return player.moveSpeed * maxPull * closeness * tempo * _glow;
  }

  @override
  double get drawnRadius => size.x * 1.7;

  double get _bendReach => size.x * 1.9;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  double modifyIncomingDamage(double damage) =>
      isWeak ? damage * weakDamage : damage;

  @override
  void updateMovement(double dt) {
    _spin += dt * tempo * (isCollapsing ? 5 : 0.9);
    super.updateMovement(dt);
    if (!isWeak) _bendShots(dt);
  }

  // === Phases ===

  /// Feeding: pulls, bends, gathers rocks and leaks a slow spiral of shots.
  @override
  void firstPhase(double dt) {
    final distance = distanceToPlayer;
    if (distance > min(280, game.size.x * 0.5)) {
      moveAlong(toPlayer, dt, pace: distance > 700 ? 5 : 1);
    }
    player.position.addScaled(toPlayer, -pullSpeed * dt);

    if (_stream.tick(dt)) _streamIn(size.x * 1.9, 90);
    if (_throwRock.tick(dt)) {
      for (int i = 0; i < rockCount; i++) {
        if (_rocks[i]?.isDying ?? false) _rocks[i] = null;
      }
      final free = _rocks.indexOf(null);
      if (free >= 0) game.world.add(_rocks[free] = _Rock(this, free));
    }
    if (_fire.tick(dt)) {
      final out = Vector2(cos(_boltAngle), sin(_boltAngle));
      for (final way in [out, -out]) {
        shoot(_bolt, way, from: position + way * radius);
      }
      _boltAngle += 0.42;
    }
    if (phaseTime < (healthShare < 0.4 ? feedTime * 0.65 : feedTime)) return;

    // Near the player, but never where it already is.
    final toShip = atan2(toPlayer.y, toPlayer.x);
    final aside = 0.45 + Boss.random.nextDouble() * 0.5;
    _gapAngle = toShip + (Boss.random.nextBool() ? aside : -aside);
    enter(_collapse);
  }

  void _collapse(double dt) {
    if (_stream.tick(dt)) _streamIn(size.x * 2.6, 330);
    if (phaseTime < collapseTime) return;
    for (int i = 0; i < rockCount; i++) {
      _rocks[i]?.vanish();
      _rocks[i] = null;
    }
    game.world.add(_Shockwave(this, _gapAngle));
    game.effects.burst(position, Holo.white, count: 40, speed: 420, size: 7);
    enter(_drained);
  }

  void _drained(double dt) {
    if (phaseTime >= drainedTime) enter(firstPhase);
  }

  /// Shots that pass near are drawn in and swept along with the disc.
  void _bendShots(double dt) {
    for (final shot in game.world.children) {
      if (shot is! PlayerProjectile) continue;
      final inward = position - shot.position;
      final distance = inward.length;
      if (distance > _bendReach || distance < 1) continue;
      inward.scale(1 / distance);
      final strength = (1.4 - distance / _bendReach) * 3.2 * tempo * dt;
      shot.direction
        ..addScaled(inward, strength)
        ..addScaled(Vector2(-inward.y, inward.x), strength * 0.6)
        ..normalize();
    }
  }

  /// A spark falling into the hole from [from] pixels out.
  void _streamIn(double from, double speed) {
    final a = Boss.random.nextDouble() * 2 * pi;
    final out = Vector2(cos(a), sin(a));
    game.effects.spark(
      position + out * (from * (0.7 + Boss.random.nextDouble() * 0.3)),
      Vector2(-out.y - out.x, out.x - out.y) * speed,
      isCollapsing ? Holo.white : Holo.orange,
      life: 0.6,
      size: isCollapsing ? 5 : 4,
    );
  }

  // === Drawing ===

  static final Paint _hole = Paint()..color = const Color(0xFF000000);
  static final Paint _lane = Paint();

  @override
  void renderShape(Canvas canvas) {
    final glow = _glow;
    if (isCollapsing) _drawLane(canvas);
    drawReticle(canvas, tint: isWeak ? Holo.gold : color);

    if (glow > 0) {
      final reach = size.x * 2.3;
      canvas
        ..save()
        ..translate(middle.dx, middle.dy)
        ..scale(0.35 + 0.65 * glow)
        ..rotate(_spin)
        ..translate(-reach, -reach);
      Holo.sprite(
        canvas,
        'singularity_disc',
        reach * 2,
        reach * 2,
        _paintDisc,
        opacity: min(1, glow * 1.6),
      );
      canvas.restore();
    }

    final shake = isCollapsing ? 2 * sin(clock * 70) * (1 - glow) : 0.0;
    final centre = middle + Offset(shake, 0);
    canvas.drawCircle(centre, radius * 0.8, _hole);
    final edge = isWeak ? Holo.gold : Holo.white;
    Holo.drawCircle(
      canvas,
      centre,
      radius * 0.8,
      color: edge,
      strokeWidth: 2 + 1.5 * glow,
      glow: 6 + 6 * glow,
      fillOpacity: hitFlash * 0.4,
      scanlines: false,
      hit: hitFlash,
    );
    if (isIn(_drained)) {
      // The bare core shows until the disc lights up again.
      Holo.drawOrb(
        canvas,
        centre,
        radius * (0.26 + 0.05 * sin(clock * 9)),
        Holo.gold,
      );
      drawTimer(canvas, 1 - phaseTime / drainedTime, Holo.gold, gap: 4);
    }
    if (isCollapsing) {
      drawTimer(canvas, phaseTime / collapseTime, Holo.danger, gap: 4);
    }
  }

  /// Green wedge where the coming ring will be open.
  void _drawLane(Canvas canvas) {
    final share = _ease(phaseTime / 0.4);
    final reach = min(game.size.x, game.size.y) * 0.62 * share;
    const half = _Shockwave.gapHalf;
    canvas.drawArc(
      Rect.fromCircle(center: middle, radius: reach),
      _gapAngle - half,
      half * 2,
      true,
      _lane
        ..color = Holo.green.withValues(alpha: 0.09 + 0.04 * sin(clock * 14)),
    );
    for (final side in const [-half, half]) {
      final way = Offset.fromDirection(_gapAngle + side);
      Holo.drawLine(
        canvas,
        middle + way * (radius * 1.3),
        middle + way * reach,
        color: Holo.green,
        width: 1.5,
        opacity: 0.6 * share,
      );
    }
  }

  /// Glowing disc of gas: a soft halo with streaks winding into the hole.
  void _paintDisc(Canvas canvas) {
    final reach = size.x * 2.3;
    final centre = Offset(reach, reach);
    final hole = radius * 0.8;
    canvas.drawCircle(
      centre,
      reach,
      Paint()
        ..shader = Gradient.radial(
          centre,
          reach,
          [
            Holo.white.withValues(alpha: 0.95),
            Holo.gold.withValues(alpha: 0.65),
            Holo.orange.withValues(alpha: 0.34),
            Holo.danger.withValues(alpha: 0.12),
            Holo.purple.withValues(alpha: 0),
          ],
          [hole / reach, hole / reach * 1.3, 0.38, 0.62, 1],
        ),
    );
    final random = Random(7);
    final streak = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 130; i++) {
      final start = random.nextDouble() * 2 * pi;
      final from = hole * 1.05 + pow(random.nextDouble(), 1.6) * reach * 0.72;
      final sweep = 0.5 + random.nextDouble() * 1.3;
      final path = Path();
      for (int step = 0; step <= 14; step++) {
        final t = step / 14;
        final point =
            centre +
            Offset.fromDirection(start + sweep * t, from * (1 - 0.2 * t));
        step == 0
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      final heat = (1 - (from - hole) / (reach * 0.72)).clamp(0.0, 1.0);
      canvas.drawPath(
        path,
        streak
          ..color = Color.lerp(
            Holo.danger,
            Holo.white,
            heat * heat * (0.6 + 0.4 * random.nextDouble()),
          )!.withValues(alpha: 0.12 + 0.5 * heat)
          ..strokeWidth = 0.6 + 2.2 * random.nextDouble() * (0.4 + heat),
      );
    }
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Singularity',
      title: 'The Hungry Dark',
      description: 'A black hole that pulls you in and bends your shots.',
      tip: 'When it shrinks, fly to the green gap and hit it hard.',
      color: Holo.orange,
      waves: [30],
    ),
    (player, wave, position, scale) => SingularityBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}

/// Rock circling the black hole. It gets in the way of shots and is swallowed
/// in the collapse.
class _Rock extends EnemyPart {
  _Rock(this._hole, this._slot)
    : super(
        owner: _hole,
        position: _hole.position.clone(),
        health: 14 + _hole.wave * 1.6,
        color: Holo.orange,
        size: Vector2.all(_hole.size.x * (_slot.isEven ? 0.3 : 0.23)),
        contactDamage: 15,
      );

  final SingularityBoss _hole;
  final int _slot;
  double _reach = 0;

  @override
  Future<void> addHitbox() async => add(CircleHitbox());

  @override
  void updateMovement(double dt) {
    _reach = min(1, _reach + dt);
    final a = _slot * 2 * pi / SingularityBoss.rockCount + _hole._spin * 0.8;
    final orbit = _hole.size.x * (_slot.isEven ? 1.2 : 1.6);
    position
      ..setValues(cos(a), sin(a))
      ..scale(orbit * _reach * (_hole.isCollapsing ? _hole._glow : 1))
      ..add(_hole.position);
    angle += dt * (_slot.isEven ? 1.4 : -1.8);
  }

  @override
  void renderShape(Canvas canvas) {
    final kind = _slot % 3;
    drawBody(canvas, 'singularity_rock$kind', () => _outline(size.x, kind));
  }

  /// Uneven boulder; [kind] picks one of three shapes.
  static Path _outline(double w, int kind) {
    const bumps = [1.0, 0.8, 0.96, 0.72, 1.0, 0.86, 0.94, 0.76, 0.9];
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final point =
          Offset(w / 2, w / 2) +
          Offset.fromDirection(
            i * pi / 4,
            w / 2 * bumps[(i * (kind + 1) + kind) % bumps.length],
          );
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }
}

/// Ring that grows out of the collapsed hole. It hurts everywhere except in
/// its one gap, which is judged by the middle of the player's ship.
class _Shockwave extends BaseRenderedComponent {
  _Shockwave(this._hole, this._gapAngle)
    : _radius = _hole.radius,
      super(
        position: _hole.position.clone(),
        size: Vector2.zero(),
        priority: 5,
      );

  /// Half the width of the gap, in radians.
  static const double gapHalf = 0.42;
  static const double _speed = 185;
  static const double _halfWidth = 7;
  static const double _damage = 26;

  final SingularityBoss _hole;
  final double _gapAngle;
  double _radius;
  bool _hasHit = false;

  @override
  double get cullMargin => double.infinity;

  /// Power-ups that slow enemies slow the ring too.
  @override
  void updateTree(double dt) => super.updateTree(dt * game.buffs.enemyTime);

  @override
  void update(double dt) {
    super.update(dt);
    if (_hole.isDying || _hole.isRemoved) return removeFromParent();
    final before = _radius;
    _radius += _speed * _hole.tempo * dt;
    if (!_hasHit && _touchesPlayer(before)) {
      _hasHit = true;
      game.player.takeDamage(_damage, source: _hole.displayName);
    }
    if (_radius > game.size.length * 0.75) removeFromParent();
  }

  /// True when the ring swept over the player between [before] and now.
  bool _touchesPlayer(double before) {
    final way = game.player.position - position;
    final distance = way.length;
    if (distance < before - _halfWidth || distance > _radius + _halfWidth) {
      return false;
    }
    final off = (atan2(way.y, way.x) - _gapAngle + pi) % (2 * pi) - pi;
    return off.abs() > gapHalf;
  }

  static final Paint _stroke = Paint()..style = PaintingStyle.stroke;

  @override
  void renderShape(Canvas canvas) {
    final box = Rect.fromCircle(center: Offset.zero, radius: _radius);
    void arc(Color color, double width, [double shrink = 0]) => canvas.drawArc(
      box.deflate(shrink),
      _gapAngle + gapHalf,
      2 * (pi - gapHalf),
      false,
      _stroke
        ..color = color
        ..strokeWidth = width,
    );
    // A fading wake behind the ring shows which way it moves.
    arc(Holo.danger.withValues(alpha: 0.07), 18, 40);
    arc(Holo.danger.withValues(alpha: 0.14), 18, 22);
    arc(Holo.danger.withValues(alpha: 0.24), _halfWidth * 3.4);
    arc(Holo.orange, _halfWidth * 2);
    arc(Holo.white, 3);
    for (final side in const [-gapHalf, gapHalf]) {
      Holo.drawOrb(
        canvas,
        Offset.fromDirection(_gapAngle + side, _radius),
        8,
        Holo.green,
      );
    }
  }
}
