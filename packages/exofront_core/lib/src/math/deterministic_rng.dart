/// Platform-independent 31-bit deterministic pseudo-random number generator.
/// Never use `dart:math Random` inside simulation logic.
class DeterministicRng {
  int _state;

  DeterministicRng(int seed)
      : _state = (seed & 0x7FFFFFFF) == 0 ? 0x13579BDF : (seed & 0x7FFFFFFF);

  int get state => _state;

  /// Advances state using Park-Miller / LCG within safe 53-bit integer arithmetic
  /// so Dart VM, WasmGC, and JS produce bit-identical sequences.
  int nextUint31() {
    _state = ((_state * 48271) % 2147483647) & 0x7FFFFFFF;
    return _state;
  }

  /// Returns a deterministic integer in `[0, maxExclusive)`.
  int nextRange(int maxExclusive) {
    if (maxExclusive <= 1) return 0;
    return nextUint31() % maxExclusive;
  }

  /// Returns a deterministic integer in `[minInclusive, maxInclusive]`.
  int nextBetween(int minInclusive, int maxInclusive) {
    if (maxInclusive <= minInclusive) return minInclusive;
    return minInclusive + nextRange(maxInclusive - minInclusive + 1);
  }
}
