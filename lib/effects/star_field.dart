import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../game/space_shooter_game.dart';

/// Look of the space the player is flying through. A new sector starts every
/// [wavesPerSector] waves.
class Sector {
  const Sector(this.name, this.base, this.cloudA, this.cloudB);

  final String name;
  final Color base;
  final Color cloudA;
  final Color cloudB;

  /// Bright version of the cloud colour, readable as text on black.
  Color get accent => Color.lerp(cloudA, const Color(0xFFFFFFFF), 0.55)!;

  static const int wavesPerSector = 10;

  static const List<Sector> all = [
    Sector(
      'Outer Rim',
      Color(0xFF040812),
      Color(0xFF123B6B),
      Color(0xFF0E5C5A),
    ),
    Sector(
      'Violet Drift',
      Color(0xFF0A0614),
      Color(0xFF4B1F7A),
      Color(0xFF1B2F7A),
    ),
    Sector(
      'Ember Belt',
      Color(0xFF110706),
      Color(0xFF7A2E16),
      Color(0xFF5A1440),
    ),
    Sector(
      'Emerald Deep',
      Color(0xFF03100C),
      Color(0xFF0F6146),
      Color(0xFF1A4A6B),
    ),
    Sector(
      'Crimson Core',
      Color(0xFF120409),
      Color(0xFF7A1230),
      Color(0xFF3B1470),
    ),
  ];

  static int indexForWave(int wave) =>
      ((wave - 1) ~/ wavesPerSector) % all.length;

  static Sector forWave(int wave) => all[indexForWave(wave)];
}

/// Draws an endless sky: a tinted nebula and three depths of stars. The game
/// and the menus share it.
///
/// Every layer is one repeating tile, so an infinite sky costs a handful of
/// draw calls instead of one component per star.
class Sky {
  Sky._();

  static const double _tile = 900;
  static const double _nebulaTile = 1400;

  static final List<_StarLayer> _layers = [
    _StarLayer(seed: 11, count: 90, parallax: 0.25, size: 1.1, alpha: 0.45),
    _StarLayer(seed: 23, count: 55, parallax: 0.5, size: 1.7, alpha: 0.7),
    _StarLayer(seed: 37, count: 22, parallax: 0.85, size: 2.6, alpha: 0.95),
  ];
  static final Map<int, Image> _nebulas = {};

  static final Paint _paint = Paint()
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  static final Paint _nebulaPaint = Paint()..filterQuality = FilterQuality.low;

  /// Fill [view], in world coordinates, as seen from [camera].
  static void nebula(
    Canvas canvas,
    Rect view,
    Offset camera,
    int sector, {
    double opacity = 1,
  }) {
    final image = _nebulas[sector] ??= _paintNebula(Sector.all[sector], sector);
    _nebulaPaint.color = Color.fromRGBO(255, 255, 255, opacity);
    _tiled(canvas, view, camera, _nebulaTile, 0.12, () {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        const Rect.fromLTWH(0, 0, _nebulaTile + 1, _nebulaTile + 1),
        _nebulaPaint,
      );
    });
  }

  static void stars(Canvas canvas, Rect view, Offset camera, double time) {
    for (int i = 0; i < _layers.length; i++) {
      final layer = _layers[i];
      final twinkle = 0.85 + 0.15 * sin(time * (0.8 + i * 0.5));
      _paint
        ..color = Color.fromRGBO(226, 240, 255, layer.alpha * twinkle)
        ..strokeWidth = layer.size;
      _tiled(
        canvas,
        view,
        camera,
        _tile,
        layer.parallax,
        () => canvas.drawRawPoints(PointMode.points, layer.points, _paint),
      );
    }
  }

  /// Repeat [draw] over every tile that touches [view].
  static void _tiled(
    Canvas canvas,
    Rect view,
    Offset camera,
    double tile,
    double parallax,
    void Function() draw,
  ) {
    final shiftX = camera.dx * (1 - parallax);
    final shiftY = camera.dy * (1 - parallax);
    final startX = ((view.left - shiftX) / tile).floor() * tile + shiftX;
    final startY = ((view.top - shiftY) / tile).floor() * tile + shiftY;
    for (double x = startX; x < view.right; x += tile) {
      for (double y = startY; y < view.bottom; y += tile) {
        canvas.save();
        canvas.translate(x, y);
        draw();
        canvas.restore();
      }
    }
  }

  static Image _paintNebula(Sector sector, int seed) {
    const resolution = 512.0;
    final random = Random(seed * 71 + 5);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, resolution, resolution),
      Paint()..color = sector.base,
    );
    for (int i = 0; i < 9; i++) {
      final center = Offset(
        random.nextDouble() * resolution,
        random.nextDouble() * resolution,
      );
      final radius = resolution * (0.18 + random.nextDouble() * 0.28);
      final color = i.isEven ? sector.cloudA : sector.cloudB;
      // Draw wrapped copies so the tile has no visible seams.
      for (final dx in const [-resolution, 0.0, resolution]) {
        for (final dy in const [-resolution, 0.0, resolution]) {
          final c = center + Offset(dx, dy);
          canvas.drawCircle(
            c,
            radius,
            Paint()
              ..shader = Gradient.radial(c, radius, [
                color.withValues(alpha: 0.30),
                color.withValues(alpha: 0.0),
              ]),
          );
        }
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(resolution.toInt(), resolution.toInt());
    picture.dispose();
    return image;
  }
}

/// The sky behind the game; cross-fades when a new sector starts.
class StarField extends Component with HasGameReference<SpaceShooterGame> {
  StarField() : super(priority: -100);

  static const double _fadeSeconds = 2.5;

  double _time = 0;
  int _sector = 0;
  int _previousSector = 0;
  double _fade = 1;

  @override
  void update(double dt) {
    _time += dt;
    final next = Sector.indexForWave(game.enemyManager.currentWave);
    if (next != _sector) {
      _previousSector = _sector;
      _sector = next;
      _fade = 0;
    }
    if (_fade < 1) _fade = min(1, _fade + dt / _fadeSeconds);
  }

  @override
  void render(Canvas canvas) {
    final camera = game.camera.viewfinder.position.toOffset();
    final view = Rect.fromCenter(
      center: camera,
      width: game.size.x + 80,
      height: game.size.y + 80,
    );
    if (_fade < 1) Sky.nebula(canvas, view, camera, _previousSector);
    Sky.nebula(canvas, view, camera, _sector, opacity: _fade);
    Sky.stars(canvas, view, camera, _time);
  }
}

class _StarLayer {
  _StarLayer({
    required int seed,
    required int count,
    required this.parallax,
    required this.size,
    required this.alpha,
  }) : points = _scatter(seed, count);

  /// 1 = moves with the world, 0 = fixed to the screen.
  final double parallax;
  final double size;
  final double alpha;
  final Float32List points;

  static Float32List _scatter(int seed, int count) {
    final random = Random(seed);
    final list = Float32List(count * 2);
    for (int i = 0; i < list.length; i++) {
      list[i] = random.nextDouble() * Sky._tile;
    }
    return list;
  }
}
