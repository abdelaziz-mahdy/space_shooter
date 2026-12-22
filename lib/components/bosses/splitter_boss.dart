import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/enemy_catalog.dart';
import '../../factories/enemy_factory.dart';
import '../../rendering/holographic.dart';
import '../../utils/every.dart';
import '../enemies/enemy_guns.dart';
import 'boss.dart';

/// Breaks in two when badly hurt, and the halves break again. Smaller pieces
/// are faster. The boss only counts as beaten when the last piece is gone.
class SplitterBoss extends Boss {
  SplitterBoss({
    required super.position,
    required super.player,
    required super.wave,
    double scale = 1.0,
    this.generation = 0,
    double? pieceHealth,
    Set<SplitterBoss>? pieces,
  }) : _scale = scale,
       _pieces = pieces ?? {},
       super(
         health: pieceHealth ?? 400 + wave * 60,
         speed: (45 + wave * 1.0) * (generation == 0 ? 1 : 1.5),
         lootValue: 35,
         color: Holo.purple,
         size: Vector2.all(80 - generation * 20) * scale,
         contactDamage: const [30.0, 20.0, 15.0][generation],
       ) {
    _pieces.add(this);
  }

  static const String ID = 'splitter_boss';
  static const int _lastGeneration = 2;

  /// Health share at which a piece breaks, and what each half gets.
  static const double splitAt = 0.5;
  static const double halfHealth = 0.35;
  static const Shot _bolt = Shot(
    damage: 15,
    speed: 150,
    homing: 0.5,
    life: 5,
    color: Holo.purple,
  );

  /// 0 for the whole boss, 1 for a half, 2 for a quarter.
  final int generation;
  final double _scale;

  /// Every piece still alive, shared between all of them.
  final Set<SplitterBoss> _pieces;

  final Vector2 _heading = Vector2(0, 1);
  final Every _turn = Every(1.2, firstIn: 0);
  final Every _fire = Every(1);

  bool get _canSplit => generation < _lastGeneration;

  @override
  Future<void> addHitbox() async => addPolygonHitbox(4);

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
    if (!isDying && _canSplit && healthShare <= splitAt) _split();
  }

  void _split() {
    isDying = true;
    _pieces.remove(this);
    game.effects
      ..ring(position, size.x * 1.8, color, width: 5)
      ..burst(position, color, count: 26, speed: 260);
    final side = Vector2(-toPlayer.y, toPlayer.x) * (size.x * 0.6);
    for (final offset in [side, -side]) {
      game.world.add(
        SplitterBoss(
          position: position + offset,
          player: player,
          wave: wave,
          scale: _scale,
          generation: generation + 1,
          pieceHealth: maxHealth * halfHealth,
          pieces: _pieces,
        )..typeId = typeId,
      );
    }
    removeFromParent();
  }

  /// A hit strong enough to destroy a whole piece still splits it. Only the
  /// last piece dies as the boss.
  @override
  void die() {
    if (isDying) return;
    if (_canSplit) return _split();
    _pieces.remove(this);
    if (_pieces.isEmpty) return super.die();
    isDying = true;
    game.audioManager.playExplosion();
    game.effects
      ..burst(position, color, count: 24, speed: 240)
      ..ring(position, size.x * 1.6, color);
    removeFromParent();
  }

  @override
  void updateMovement(double dt) {
    if (_turn.tick(dt)) {
      _heading
        ..setFrom(toPlayer)
        ..rotate((Boss.random.nextDouble() - 0.5) * pi / 2);
    }
    moveAlong(_heading, dt, pace: healthShare <= 0.7 ? 1.4 : 1);
    faceToward(_heading);
    if (_fire.tick(dt)) shootSpread(_bolt, toPlayer, 3 - generation, pi / 12);
  }

  @override
  void renderShape(Canvas canvas) {
    if (generation == 0) drawReticle(canvas);
    drawBody(canvas, ID, () => Holo.polygonPath(size, 4), strokeWidth: 2);
    // The seam widens as the hull is about to give.
    final strain = _canSplit ? 1 - healthShare : 0.0;
    final gap = radius * 0.5 * strain;
    for (final side in [-1.0, 1.0]) {
      Holo.drawLine(
        canvas,
        Offset(middle.dx + side * gap, middle.dy - radius * 0.7),
        Offset(middle.dx + side * gap, middle.dy + radius * 0.7),
        color: Holo.danger,
        width: 1.5,
        opacity: 0.35 + strain,
      );
    }
    Holo.drawCircle(
      canvas,
      middle,
      radius * 0.18,
      color: Holo.white,
      fillOpacity: 0.5,
      scanlines: false,
    );
  }

  static void init() => EnemyFactory.register(
    const BossInfo(
      id: ID,
      name: 'Splitter',
      title: 'The Broken Diamond',
      description: 'Breaks in two when badly hurt, and the halves break again.',
      tip: 'Clear one half completely before you turn to the other.',
      color: Holo.purple,
      waves: [10],
    ),
    (player, wave, position, scale) => SplitterBoss(
      position: position,
      player: player,
      wave: wave,
      scale: scale,
    ),
  );
}
