import 'dart:math';

import 'package:flame/components.dart';

import '../components/power_ups/base_power_up.dart';

/// Creates power-ups. They register themselves with how common they are.
class PowerUpFactory {
  PowerUpFactory._();

  static final Random _random = Random();
  static final Map<String, _Entry> _entries = {};

  static void register(
    String id,
    BasePowerUp Function(Vector2 position) creator, {
    double weight = 1.0,
  }) => _entries[id] = _Entry(creator, weight);

  static BasePowerUp create(String id, Vector2 position) =>
      _entries[id]!.creator(position);

  static BasePowerUp createRandom(Vector2 position) {
    double roll =
        _random.nextDouble() *
        _entries.values.fold(0.0, (sum, entry) => sum + entry.weight);
    for (final entry in _entries.values) {
      roll -= entry.weight;
      if (roll <= 0) return entry.creator(position);
    }
    return _entries.values.last.creator(position);
  }

  static List<String> getAllIds() => _entries.keys.toList();
}

class _Entry {
  const _Entry(this.creator, this.weight);

  final BasePowerUp Function(Vector2) creator;
  final double weight;
}
