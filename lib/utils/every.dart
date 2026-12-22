/// Repeating timer for attacks: `if (_fire.tick(dt)) shoot();`
class Every {
  Every(this.interval, {double? firstIn}) : _left = firstIn ?? interval;

  /// Seconds between two ticks; may change at any time.
  double interval;
  double _left;

  /// 0 right after a tick, 1 just before the next one.
  double get progress => (1 - _left / interval).clamp(0.0, 1.0);

  /// Advance by [dt] and report whether the interval has passed.
  bool tick(double dt) {
    _left -= dt;
    if (_left > 0) return false;
    _left = interval;
    return true;
  }

  void reset() => _left = interval;
}
