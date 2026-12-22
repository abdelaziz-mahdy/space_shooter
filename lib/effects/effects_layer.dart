import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../config/balance_config.dart';
import '../game/space_shooter_game.dart';
import '../rendering/holographic.dart';

/// Draws every floating number, word, spark and shockwave ring in the world.
///
/// Damage numbers used to be one component each, re-laying out their text on
/// every frame. Here they are entries in fixed pools, drawn from one glyph
/// image with a single draw call however many are alive.
class EffectsLayer extends Component with HasGameReference<SpaceShooterGame> {
  EffectsLayer() : super(priority: 50);

  static const int maxTexts = 140;
  static const int maxSparks = 700;
  static const int maxRings = 48;
  static const int _maxQuads = maxSparks + maxTexts * 12;

  final Random _random = Random();
  final List<_FloatingText> _texts = [];
  final List<_Ring> _rings = [];

  int _sparkCount = 0;
  final Float32List _sx = Float32List(maxSparks);
  final Float32List _sy = Float32List(maxSparks);
  final Float32List _svx = Float32List(maxSparks);
  final Float32List _svy = Float32List(maxSparks);
  final Float32List _sAge = Float32List(maxSparks);
  final Float32List _sLife = Float32List(maxSparks);
  final Float32List _sSize = Float32List(maxSparks);
  final Int32List _sColor = Int32List(maxSparks);

  final Float32List _transforms = Float32List(_maxQuads * 4);
  final Float32List _rects = Float32List(_maxQuads * 4);
  final Int32List _colors = Int32List(_maxQuads);
  final Paint _atlasPaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;

  static _GlyphAtlas? _atlas;

  int get textCount => _texts.length;
  int get sparkCount => _sparkCount;

  static const Color _damage = Color(0xFFFFFFFF);
  static const Color _crit = Color(0xFFFFA940);
  static const Color _hurt = Color(0xFFFF5C7A);
  static const Color _thorns = Color(0xFFFF66FF);

  // === Public API ===

  /// Damage dealt to an enemy.
  void damage(Vector2 at, double amount, {bool isCrit = false}) => _addText(
    _format(amount),
    at,
    color: isCrit ? _crit : _damage,
    size: isCrit ? 21 : 14,
  );

  /// Damage taken by the player.
  void playerHurt(Vector2 at, double amount) =>
      _addText('-${_format(amount)}', at, color: _hurt, size: 18);

  void thorns(Vector2 at, double amount) =>
      _addText(_format(amount), at, color: _thorns, size: 14);

  void heal(Vector2 at, double amount) =>
      _addText('+${_format(amount)}', at, color: Holo.green, size: 14);

  /// Short word such as "BLOCKED". Only A-Z, 0-9, space and + - . ! % x are drawn.
  void word(
    Vector2 at,
    String text, {
    Color color = Holo.white,
    double size = 16,
    double life = 1.1,
  }) => _addText(text.toUpperCase(), at, color: color, size: size, life: life);

  /// Sparks flying out from [at].
  void burst(
    Vector2 at,
    Color color, {
    int count = 10,
    double speed = 140,
    double life = 0.45,
    double size = 5,
  }) {
    final argb = color.toARGB32();
    for (int i = 0; i < count && _sparkCount < maxSparks; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final v = speed * (0.35 + _random.nextDouble() * 0.65);
      _addSpark(
        at.x,
        at.y,
        cos(angle) * v,
        sin(angle) * v,
        life * (0.6 + _random.nextDouble() * 0.4),
        size,
        argb,
      );
    }
  }

  /// One spark with an explicit velocity, for trails and streams.
  void spark(
    Vector2 at,
    Vector2 velocity,
    Color color, {
    double life = 0.4,
    double size = 4,
  }) => _addSpark(
    at.x,
    at.y,
    velocity.x,
    velocity.y,
    life,
    size,
    color.toARGB32(),
  );

  /// Expanding shockwave ring.
  void ring(
    Vector2 at,
    double radius,
    Color color, {
    double life = 0.4,
    double width = 3,
  }) {
    if (_rings.length >= maxRings) _rings.removeAt(0);
    _rings.add(_Ring(at.x, at.y, radius, color, life, width));
  }

  void clear() {
    _texts.clear();
    _rings.clear();
    _sparkCount = 0;
  }

  // === Internals ===

  static String _format(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 10000) return '${(v / 1000).toStringAsFixed(0)}K';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    if (v > 0 && v < 1) return v.toStringAsFixed(1);
    return v.toStringAsFixed(0);
  }

  void _addText(
    String text,
    Vector2 at, {
    required Color color,
    required double size,
    double life = 0.8,
  }) {
    if (_texts.length >= maxTexts) _texts.removeAt(0);
    _texts.add(
      _FloatingText(
        text,
        at.x + (_random.nextDouble() - 0.5) * 14,
        at.y - 8,
        color.toARGB32() & 0x00FFFFFF,
        size,
        life,
      ),
    );
  }

  void _addSpark(
    double x,
    double y,
    double vx,
    double vy,
    double life,
    double size,
    int argb,
  ) {
    if (_sparkCount >= maxSparks) return;
    final i = _sparkCount++;
    _sx[i] = x;
    _sy[i] = y;
    _svx[i] = vx;
    _svy[i] = vy;
    _sAge[i] = 0;
    _sLife[i] = life;
    _sSize[i] = size;
    _sColor[i] = argb & 0x00FFFFFF;
  }

  @override
  void update(double dt) {
    for (int i = _texts.length - 1; i >= 0; i--) {
      final t = _texts[i];
      t.age += dt;
      t.y -= BalanceConfig.floatingTextRise * dt;
      if (t.age >= t.life) _texts.removeAt(i);
    }
    for (int i = _rings.length - 1; i >= 0; i--) {
      _rings[i].age += dt;
      if (_rings[i].age >= _rings[i].life) _rings.removeAt(i);
    }
    final drag = max(0.0, 1 - 2.5 * dt);
    int i = 0;
    while (i < _sparkCount) {
      _sAge[i] += dt;
      if (_sAge[i] >= _sLife[i]) {
        final last = --_sparkCount;
        _sx[i] = _sx[last];
        _sy[i] = _sy[last];
        _svx[i] = _svx[last];
        _svy[i] = _svy[last];
        _sAge[i] = _sAge[last];
        _sLife[i] = _sLife[last];
        _sSize[i] = _sSize[last];
        _sColor[i] = _sColor[last];
        continue;
      }
      _sx[i] += _svx[i] * dt;
      _sy[i] += _svy[i] * dt;
      _svx[i] *= drag;
      _svy[i] *= drag;
      i++;
    }
  }

  @override
  void render(Canvas canvas) {
    for (final r in _rings) {
      final t = r.age / r.life;
      final eased = 1 - (1 - t) * (1 - t);
      canvas.drawCircle(
        Offset(r.x, r.y),
        r.radius * eased,
        _ringPaint
          ..color = r.color.withValues(alpha: (1 - t) * 0.8)
          ..strokeWidth = r.width * (1 - t * 0.6),
      );
    }

    if (_sparkCount == 0 && _texts.isEmpty) return;
    final atlas = _atlas ??= _GlyphAtlas.build();
    int q = 0;

    for (int i = 0; i < _sparkCount; i++) {
      final fade = 1 - _sAge[i] / _sLife[i];
      final scale = _sSize[i] * (0.4 + 0.6 * fade) / _GlyphAtlas.dotSize * 2;
      q = _quad(
        q,
        atlas.dot,
        scale,
        _sx[i],
        _sy[i],
        _sColor[i] | ((fade * 255).round() << 24),
      );
    }

    for (final t in _texts) {
      final progress = t.age / t.life;
      final pop = progress < 0.12 ? 0.7 + progress / 0.12 * 0.3 : 1.0;
      final scale = t.size / _GlyphAtlas.fontSize * pop;
      final alpha = (progress < 0.5 ? 1.0 : (1 - progress) * 2).clamp(0.0, 1.0);
      final color = t.rgb | ((alpha * 255).round() << 24);
      double width = 0;
      for (final code in t.codes) {
        width += atlas.advance(code);
      }
      double x = t.x - width * scale / 2;
      for (final code in t.codes) {
        final glyph = atlas.glyphs[code];
        final advance = atlas.advance(code) * scale;
        if (glyph != null && q < _maxQuads) {
          q = _quad(q, glyph, scale, x + advance / 2, t.y, color);
        }
        x += advance;
      }
    }

    if (q == 0) return;
    canvas.drawRawAtlas(
      atlas.image,
      Float32List.sublistView(_transforms, 0, q * 4),
      Float32List.sublistView(_rects, 0, q * 4),
      Int32List.sublistView(_colors, 0, q),
      BlendMode.modulate,
      null,
      _atlasPaint,
    );
  }

  /// Queue one image cell centred on ([x], [y]).
  int _quad(int q, Rect cell, double scale, double x, double y, int argb) {
    final o = q * 4;
    _transforms[o] = scale;
    _transforms[o + 1] = 0;
    _transforms[o + 2] = x - cell.width / 2 * scale;
    _transforms[o + 3] = y - cell.height / 2 * scale;
    _rects[o] = cell.left;
    _rects[o + 1] = cell.top;
    _rects[o + 2] = cell.right;
    _rects[o + 3] = cell.bottom;
    _colors[q] = argb;
    return q + 1;
  }
}

class _FloatingText {
  _FloatingText(String text, this.x, this.y, this.rgb, this.size, this.life)
    : codes = text.codeUnits;

  final List<int> codes;
  final double x;
  double y;
  final int rgb;
  final double size;
  final double life;
  double age = 0;
}

class _Ring {
  _Ring(this.x, this.y, this.radius, this.color, this.life, this.width);

  final double x, y, radius, life, width;
  final Color color;
  double age = 0;
}

/// White glyphs with a dark outline, plus a soft dot for sparks, packed into
/// one image. Colour and fade are applied when drawing.
class _GlyphAtlas {
  _GlyphAtlas(this.image, this.glyphs, this._advances, this.dot);

  static const double fontSize = 40;
  static const double dotSize = 32;
  static const double _pad = 6;
  static const String _characters =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-.!%x';

  final Image image;
  final Map<int, Rect> glyphs;
  final Map<int, double> _advances;
  final Rect dot;

  double advance(int code) => _advances[code] ?? fontSize * 0.35;

  static _GlyphAtlas build() {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final glyphs = <int, Rect>{};
    final advances = <int, double>{};
    const width = 1024.0;
    double x = 0, y = 0, row = 0;

    for (final code in _characters.codeUnits) {
      TextPainter painter(Paint foreground) => TextPainter(
        text: TextSpan(
          text: String.fromCharCode(code),
          style: TextStyle(
            fontSize: fontSize,
            // Named so that headless screenshots use the loaded font as well.
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            foreground: foreground,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final outline = painter(
        Paint()
          ..color = const Color(0xE6000000)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6,
      );
      final face = painter(Paint()..color = const Color(0xFFFFFFFF));
      final w = face.width + _pad * 2, h = face.height + _pad * 2;
      if (x + w > width) {
        x = 0;
        y += row;
        row = 0;
      }
      outline.paint(canvas, Offset(x + _pad, y + _pad));
      face.paint(canvas, Offset(x + _pad, y + _pad));
      glyphs[code] = Rect.fromLTWH(x, y, w, h);
      advances[code] = face.width;
      x += w;
      row = max(row, h);
      outline.dispose();
      face.dispose();
    }

    if (x + dotSize > width) {
      x = 0;
      y += row;
      row = 0;
    }
    final dot = Rect.fromLTWH(x, y, dotSize, dotSize);
    canvas.drawCircle(
      dot.center,
      dotSize / 2,
      Paint()
        ..shader = Gradient.radial(
          dot.center,
          dotSize / 2,
          const [Color(0xFFFFFFFF), Color(0xCCFFFFFF), Color(0x00FFFFFF)],
          const [0, 0.35, 1],
        ),
    );

    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      width.toInt(),
      (y + max(row, dotSize)).ceil(),
    );
    picture.dispose();
    return _GlyphAtlas(image, glyphs, advances, dot);
  }
}
