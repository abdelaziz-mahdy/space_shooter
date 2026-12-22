import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

/// Shared sci-fi HOLOGRAPHIC rendering system.
///
/// Every enemy/boss routes its shape through this so the whole roster reads as
/// one cohesive look: a translucent holo-fill, faint scanlines, a soft glow halo
/// and a bright wireframe outline. Keeping the drawing here (instead of each
/// component hand-rolling Paints) is the single source of truth for the style -
/// retuning the palette or glow updates every enemy at once.
///
/// Shapes that never change (regular enemies, bullets) should go through
/// [sprite], which paints them once and then draws the cached image. Shapes
/// that animate (boss parts) call [drawShape] directly.
class Holo {
  Holo._();

  // Palette (teal / blue / purple on deep navy)
  static const Color teal = Color(0xFF38F9D7);
  static const Color blue = Color(0xFF43A0FF);
  static const Color purple = Color(0xFFB16CFF);
  static const Color bg = Color(0xFF05101A);
  static const Color white = Color(0xFFEAFBFF);
  static const Color danger = Color(0xFFFF5C7A); // telegraph / enraged accents
  static const Color gold = Color(0xFFFFC857); // rewards / legendary
  static const Color green = Color(0xFF5CFF9D); // healing
  static const Color orange = Color(0xFFFF9A4D); // heat / explosives

  static final Paint _fill = Paint()..style = PaintingStyle.fill;
  static final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  static final Paint _blur = Paint()..style = PaintingStyle.stroke;
  static final Paint _image = Paint()..filterQuality = FilterQuality.medium;

  /// True while painting into a cached sprite, where a real blur is affordable
  /// because it runs once instead of every frame.
  static bool _baking = false;

  static final Map<(String, int, int), Image> _sprites = {};
  static const double _spritePad = 20;

  /// Draw a shape that never changes, painting it once and reusing the image.
  /// [key] must identify the look (shape + colour); [paint] draws into a
  /// [width] x [height] box with a top-left origin and may overflow it by 20px.
  static void sprite(
    Canvas canvas,
    String key,
    double width,
    double height,
    void Function(Canvas canvas) paint, {
    double opacity = 1.0,
  }) {
    final id = (key, (width * 4).round(), (height * 4).round());
    final image = _sprites[id] ??= _bake(width, height, paint);
    _image.color = Color.fromRGBO(255, 255, 255, opacity);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        -_spritePad,
        -_spritePad,
        width + _spritePad * 2,
        height + _spritePad * 2,
      ),
      _image,
    );
  }

  static double get _pixelRatio {
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) return 2;
    return views.first.devicePixelRatio.clamp(1.5, 3.0);
  }

  static Image _bake(double w, double h, void Function(Canvas) paint) {
    final ratio = _pixelRatio;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(ratio)
      ..translate(_spritePad, _spritePad);
    _baking = true;
    paint(canvas);
    _baking = false;
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      ((w + _spritePad * 2) * ratio).ceil(),
      ((h + _spritePad * 2) * ratio).ceil(),
    );
    picture.dispose();
    return image;
  }

  /// Build a regular-polygon [Path] centred in a [size] box (top-left origin).
  /// [rotation] of -pi/2 puts the first vertex at the top (matches the existing
  /// enemy shapes).
  static Path polygonPath(
    Vector2 size,
    int sides, {
    double rotation = -pi / 2,
  }) {
    return ringPath(
      Offset(size.x / 2, size.y / 2),
      size.x / 2,
      sides,
      rotation: rotation,
      radiusY: size.y / 2,
    );
  }

  /// Regular polygon around [center].
  static Path ringPath(
    Offset center,
    double radius,
    int sides, {
    double rotation = -pi / 2,
    double? radiusY,
  }) {
    final path = Path();
    final ry = radiusY ?? radius;
    for (int i = 0; i < sides; i++) {
      final a = (i * 2 * pi / sides) + rotation;
      final x = center.dx + cos(a) * radius;
      final y = center.dy + sin(a) * ry;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Star polygon with [points] tips around [center].
  static Path starPath(
    Offset center,
    double outer,
    double inner,
    int points, {
    double rotation = -pi / 2,
  }) {
    final path = Path();
    for (int i = 0; i < points * 2; i++) {
      final a = rotation + i * pi / points;
      final r = i.isEven ? outer : inner;
      final x = center.dx + cos(a) * r;
      final y = center.dy + sin(a) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Draw a holographic shape: glow halo + translucent fill + faint scanlines +
  /// bright wireframe outline.
  ///
  /// [hit] (0..1) flashes the shape toward white for damage feedback - pass a
  /// decaying value from the component.
  static void drawShape(
    Canvas canvas,
    Path path, {
    Color color = teal,
    double strokeWidth = 1.6,
    double glow = 6.0,
    double fillOpacity = 0.16,
    bool scanlines = true,
    double hit = 0.0,
    Rect? bounds,
  }) {
    final flash = hit.clamp(0.0, 1.0);
    final lineColor = flash == 0
        ? color
        : (Color.lerp(color, white, flash) ?? color);

    // Translucent holo fill
    if (fillOpacity > 0) {
      canvas.drawPath(
        path,
        _fill
          ..color = color.withValues(alpha: min(1, fillOpacity + 0.25 * flash)),
      );
    }

    // Scanlines clipped to the shape
    if (scanlines) {
      final b = bounds ?? path.getBounds();
      if (b.height > 4) {
        const spacing = 4.0;
        final rows = (b.height / spacing).floor() + 1;
        final points = Float32List(rows * 4);
        for (int i = 0; i < rows; i++) {
          final y = b.top + i * spacing;
          points[i * 4] = b.left;
          points[i * 4 + 1] = y;
          points[i * 4 + 2] = b.right;
          points[i * 4 + 3] = y;
        }
        canvas.save();
        canvas.clipPath(path);
        canvas.drawRawPoints(
          PointMode.lines,
          points,
          _stroke
            ..color = color.withValues(alpha: 0.16)
            ..strokeWidth = 1.0,
        );
        canvas.restore();
      }
    }

    if (glow > 0) strokeGlow(canvas, path, lineColor, strokeWidth, glow);

    // Bright wireframe
    canvas.drawPath(
      path,
      _stroke
        ..color = lineColor
        ..strokeWidth = strokeWidth,
    );
  }

  /// Soft halo around a stroke. Live drawing layers two wide translucent
  /// strokes, which looks close to a blur at a fraction of the cost.
  static void strokeGlow(
    Canvas canvas,
    Path path,
    Color color,
    double strokeWidth,
    double glow,
  ) {
    if (_baking) {
      canvas.drawPath(
        path,
        _blur
          ..color = color.withValues(alpha: 0.45 * color.a)
          ..strokeWidth = strokeWidth + 1.5
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow),
      );
      return;
    }
    canvas.drawPath(
      path,
      _stroke
        ..color = color.withValues(alpha: 0.10 * color.a)
        ..strokeWidth = strokeWidth + glow * 1.6,
    );
    canvas.drawPath(
      path,
      _stroke
        ..color = color.withValues(alpha: 0.20 * color.a)
        ..strokeWidth = strokeWidth + glow * 0.7,
    );
  }

  /// Holographic circle (uses [drawShape] with a circle path).
  static void drawCircle(
    Canvas canvas,
    Offset center,
    double radius, {
    Color color = teal,
    double strokeWidth = 1.6,
    double glow = 6.0,
    double fillOpacity = 0.16,
    bool scanlines = true,
    double hit = 0.0,
  }) {
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    drawShape(
      canvas,
      path,
      color: color,
      strokeWidth: strokeWidth,
      glow: glow,
      fillOpacity: fillOpacity,
      scanlines: scanlines,
      hit: hit,
    );
  }

  /// Glowing beam or bolt segment.
  static void drawLine(
    Canvas canvas,
    Offset from,
    Offset to, {
    Color color = teal,
    double width = 2,
    double opacity = 1,
  }) {
    _stroke.strokeCap = StrokeCap.round;
    canvas.drawLine(
      from,
      to,
      _stroke
        ..color = color.withValues(alpha: 0.18 * opacity)
        ..strokeWidth = width * 4,
    );
    canvas.drawLine(
      from,
      to,
      _stroke
        ..color = color.withValues(alpha: 0.85 * opacity)
        ..strokeWidth = width,
    );
    canvas.drawLine(
      from,
      to,
      _stroke
        ..color = white.withValues(alpha: opacity)
        ..strokeWidth = width * 0.4,
    );
    _stroke.strokeCap = StrokeCap.butt;
  }

  /// Glowing dot used for projectiles; cached per colour and size.
  static void drawOrb(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx - radius, center.dy - radius);
    sprite(canvas, 'orb${color.toARGB32()}', radius * 2, radius * 2, (c) {
      final middle = Offset(radius, radius);
      c.drawCircle(
        middle,
        radius * 1.3,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius),
      );
      c.drawCircle(middle, radius, Paint()..color = color);
      c.drawCircle(middle, radius * 0.5, Paint()..color = white);
    });
    canvas.restore();
  }

  /// Targeting brackets that frame a boss - four rotating corner arcs.
  static void reticle(
    Canvas canvas,
    Offset center,
    double radius, {
    Color color = purple,
    double rotation = 0.0,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    const arc = 0.32; // radians per bracket
    for (int q = 0; q < 4; q++) {
      final base = rotation + q * pi / 2 - arc / 2;
      canvas.drawArc(
        rect,
        base,
        arc,
        false,
        _stroke
          ..color = color.withValues(alpha: 0.22)
          ..strokeWidth = 5,
      );
      canvas.drawArc(
        rect,
        base,
        arc,
        false,
        _stroke
          ..color = color.withValues(alpha: 0.85)
          ..strokeWidth = 1.5,
      );
    }
  }
}
