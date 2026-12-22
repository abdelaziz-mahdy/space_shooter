import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../effects/star_field.dart';

/// The game's sky behind a menu, drifting slowly.
class SpaceBackdrop extends StatefulWidget {
  const SpaceBackdrop({super.key, required this.child, this.sector = 0});

  final Widget child;
  final int sector;

  @override
  State<SpaceBackdrop> createState() => _SpaceBackdropState();
}

class _SpaceBackdropState extends State<SpaceBackdrop>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _seconds.value = elapsed.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: CustomPaint(painter: _SkyPainter(_seconds, widget.sector)),
      ),
      widget.child,
    ],
  );
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.seconds, this.sector) : super(repaint: seconds);

  final ValueNotifier<double> seconds;
  final int sector;

  @override
  void paint(Canvas canvas, Size size) {
    final camera = Offset(seconds.value * 14, seconds.value * -22);
    final view = Rect.fromCenter(
      center: camera,
      width: size.width,
      height: size.height,
    );
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(-view.left, -view.top);
    Sky.nebula(canvas, view, camera, sector);
    Sky.stars(canvas, view, camera, seconds.value);
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.sector != sector;
}
