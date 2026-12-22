import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../game/space_shooter_game.dart';
import '../rendering/holographic.dart';

/// Arrows at the screen edges pointing to enemies outside the view.
class EnemyIndicator extends Component with HasGameReference<SpaceShooterGame> {
  static final Paint _paint = Paint();

  final Path _arrow = Path();
  double _arrowSize = 0;

  void _buildArrow(double size) {
    if (size == _arrowSize) return;
    _arrowSize = size;
    _arrow
      ..reset()
      ..moveTo(0, 0)
      ..lineTo(-size * 0.4, size)
      ..lineTo(0, size * 0.72)
      ..lineTo(size * 0.4, size)
      ..close();
  }

  @override
  void render(Canvas canvas) {
    final screen = game.size;
    final half = screen / 2;
    final inset = min(screen.x, screen.y) * 0.03;
    _buildArrow(min(screen.x, screen.y) * 0.025);

    for (final enemy in game.activeEnemies) {
      if (!enemy.countsForWave) continue;
      final dx = enemy.position.x - game.player.position.x;
      final dy = enemy.position.y - game.player.position.y;
      if (dx.abs() <= half.x && dy.abs() <= half.y) continue;

      final isBoss = enemy.isBoss;
      final distance = sqrt(dx * dx + dy * dy);
      final fade = (1.2 - distance / (screen.x * 2)).clamp(0.35, 1.0);
      canvas.save();
      canvas.translate(
        half.x + dx.clamp(-half.x + inset, half.x - inset),
        half.y + dy.clamp(-half.y + inset, half.y - inset),
      );
      canvas.rotate(atan2(dx, -dy));
      if (isBoss) canvas.scale(1.9);
      canvas.drawPath(
        _arrow,
        _paint
          ..color = (isBoss ? Holo.danger : Holo.gold).withValues(
            alpha: isBoss ? 1 : fade,
          ),
      );
      canvas.restore();
    }
  }
}
