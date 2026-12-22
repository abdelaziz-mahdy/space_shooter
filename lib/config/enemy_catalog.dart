import 'dart:math';
import 'dart:ui';

/// What the game knows about an enemy type besides how it behaves: its name,
/// how to beat it and when it appears.
///
/// Spawning, the boss bar, the death recap and the codex all read this, so an
/// enemy is described in exactly one place.
class EnemyInfo {
  const EnemyInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.tip,
    required this.color,
    this.spawnWeight,
  });

  final String id;
  final String name;
  final String description;

  /// How to beat it.
  final String tip;
  final Color color;

  /// How likely this enemy is to be picked in a wave, relative to the others;
  /// 0 while it has not been introduced yet.
  final double Function(int wave)? spawnWeight;

  double weightAt(int wave) => spawnWeight?.call(wave) ?? 0;

  /// First wave this can appear in.
  int get firstWave {
    for (int wave = 1; wave < 100; wave++) {
      if (weightAt(wave) > 0) return wave;
    }
    return 100;
  }
}

/// A boss, which guards specific waves instead of being picked by weight.
class BossInfo extends EnemyInfo {
  const BossInfo({
    required super.id,
    required super.name,
    required this.title,
    required super.description,
    required super.tip,
    required super.color,
    this.waves = const [],
    this.inPool = true,
  });

  /// Short epithet for the boss intro, e.g. "Trickster of the Drift".
  final String title;

  /// Waves this boss can guard. Bosses that share a wave alternate at random.
  final List<int> waves;

  /// Whether this boss joins the random line-up after the last fixed wave.
  final bool inPool;

  @override
  int get firstWave => waves.isEmpty ? 1000 : waves.reduce(min);
}

/// Every registered enemy and boss.
class EnemyCatalog {
  EnemyCatalog._();

  static final Map<String, EnemyInfo> _entries = {};

  static void register(EnemyInfo info) => _entries[info.id] = info;

  static EnemyInfo? find(String id) => _entries[id];

  /// Regular enemies, in the order the player meets them.
  static List<EnemyInfo> get enemies =>
      _entries.values.where((info) => info is! BossInfo).toList()
        ..sort((a, b) => a.firstWave.compareTo(b.firstWave));

  /// Bosses, in the order the player meets them.
  static List<BossInfo> get bosses =>
      _entries.values.whereType<BossInfo>().toList()
        ..sort((a, b) => a.firstWave.compareTo(b.firstWave));

  /// Boss IDs for [wave]: one of the bosses that guard it, or [poolCount]
  /// different ones from the pool when nobody does.
  static List<String> bossesForWave(
    int wave,
    Random random, {
    int poolCount = 1,
  }) {
    final guards = bosses.where((info) => info.waves.contains(wave)).toList();
    if (guards.isNotEmpty) return [guards[random.nextInt(guards.length)].id];
    final pool = bosses.where((info) => info.inPool).toList()..shuffle(random);
    return pool.take(poolCount).map((info) => info.id).toList();
  }
}
