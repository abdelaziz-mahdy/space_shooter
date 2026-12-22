import 'package:flutter/material.dart';

/// Rounded progress bar. [value] runs from 0 to 1.
class Meter extends StatelessWidget {
  const Meter({
    super.key,
    required this.value,
    required this.color,
    this.height = 6,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: LinearProgressIndicator(
      value: value.clamp(0.0, 1.0),
      minHeight: height,
      color: color,
      backgroundColor: const Color(0x99101E2A),
    ),
  );
}
