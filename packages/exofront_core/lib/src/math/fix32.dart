/// Q16.16 deterministic fixed-point number for cross-platform bit-exact RTS simulation
/// across ARM64/x64 (Android/iOS) and WebAssembly/JavaScript browsers.
class Fix32 implements Comparable<Fix32> {
  static const int shift = 16;
  static const int scaleFactor = 1 << shift; // 65536
  static const int halfRaw = 1 << (shift - 1); // 32768

  static const Fix32 zero = Fix32._(0);
  static const Fix32 one = Fix32._(scaleFactor);
  static const Fix32 half = Fix32._(halfRaw);
  static const Fix32 two = Fix32._(scaleFactor * 2);

  final int raw;

  const Fix32._(this.raw);

  const Fix32.fromRaw(this.raw);

  factory Fix32.fromInt(int value) => Fix32._(value * scaleFactor);

  /// Only use [fromDouble] at configuration/input boundaries, never inside simulation ticks.
  factory Fix32.fromDouble(double value) =>
      Fix32._((value * scaleFactor).round());

  factory Fix32.fromMilli(int milliValue) =>
      Fix32._((milliValue * scaleFactor) ~/ 1000);

  double toDouble() => raw / scaleFactor;

  int toIntFloor() => raw >> shift;

  int toIntRound() => (raw + halfRaw) >> shift;

  Fix32 operator +(Fix32 other) => Fix32._(raw + other.raw);

  Fix32 operator -(Fix32 other) => Fix32._(raw - other.raw);

  Fix32 operator -() => Fix32._(-raw);

  Fix32 operator *(Fix32 other) => Fix32._((raw * other.raw) ~/ scaleFactor);

  Fix32 operator /(Fix32 other) {
    if (other.raw == 0) {
      return raw >= 0 ? const Fix32._(0x7FFFFFFF) : const Fix32._(-0x7FFFFFFF);
    }
    return Fix32._((raw * scaleFactor) ~/ other.raw);
  }

  bool operator <(Fix32 other) => raw < other.raw;
  bool operator <=(Fix32 other) => raw <= other.raw;
  bool operator >(Fix32 other) => raw > other.raw;
  bool operator >=(Fix32 other) => raw >= other.raw;

  Fix32 abs() => raw < 0 ? Fix32._(-raw) : this;

  Fix32 clamp(Fix32 minVal, Fix32 maxVal) {
    if (raw < minVal.raw) return minVal;
    if (raw > maxVal.raw) return maxVal;
    return this;
  }

  static Fix32 min(Fix32 a, Fix32 b) => a.raw <= b.raw ? a : b;
  static Fix32 max(Fix32 a, Fix32 b) => a.raw >= b.raw ? a : b;

  /// Deterministic integer square root on Q16.16 values (bit-by-bit algorithm).
  static Fix32 sqrt(Fix32 value) {
    if (value.raw <= 0) return zero;
    int n = value.raw * scaleFactor;
    int x = n;
    int y = (x + 1) ~/ 2;
    while (y < x) {
      x = y;
      y = (x + n ~/ x) ~/ 2;
    }
    return Fix32._(x);
  }

  /// Integer square root of a raw integer >= 0 (used for fast fixed-point vector lengths).
  static int isqrt(int n) {
    if (n <= 0) return 0;
    int x = n;
    int y = (x + 1) ~/ 2;
    while (y < x) {
      x = y;
      y = (x + n ~/ x) ~/ 2;
    }
    return x;
  }

  @override
  int compareTo(Fix32 other) => raw.compareTo(other.raw);

  @override
  bool operator ==(Object other) => other is Fix32 && other.raw == raw;

  @override
  int get hashCode => raw.hashCode;

  @override
  String toString() => toDouble().toStringAsFixed(3);
}

/// Deterministic 2D vector backed by [Fix32] coordinates.
class FixVec2 {
  static const FixVec2 zero = FixVec2(Fix32.zero, Fix32.zero);

  final Fix32 x;
  final Fix32 y;

  const FixVec2(this.x, this.y);

  factory FixVec2.fromInts(int x, int y) =>
      FixVec2(Fix32.fromInt(x), Fix32.fromInt(y));

  factory FixVec2.fromRaw(int rawX, int rawY) =>
      FixVec2(Fix32.fromRaw(rawX), Fix32.fromRaw(rawY));

  FixVec2 operator +(FixVec2 other) => FixVec2(x + other.x, y + other.y);

  FixVec2 operator -(FixVec2 other) => FixVec2(x - other.x, y - other.y);

  FixVec2 scale(Fix32 factor) => FixVec2(x * factor, y * factor);

  Fix32 length() {
    // Scale down to milli-precision intermediate to avoid overflow on large distances
    final int dx = x.raw ~/ 256;
    final int dy = y.raw ~/ 256;
    final int distScaled = Fix32.isqrt(dx * dx + dy * dy);
    return Fix32.fromRaw(distScaled * 256);
  }

  Fix32 distanceTo(FixVec2 other) => (this - other).length();

  /// Zero-allocation bit-exact Q16.16 Euclidean distance between two raw coordinate pairs.
  /// Produces the exact same raw integer as `FixVec2.fromRaw(rawX0, rawY0).distanceTo(FixVec2.fromRaw(rawX1, rawY1)).raw`.
  static int distanceRaw(int rawX0, int rawY0, int rawX1, int rawY1) {
    final int dx = (rawX0 - rawX1) ~/ 256;
    final int dy = (rawY0 - rawY1) ~/ 256;
    return Fix32.isqrt(dx * dx + dy * dy) * 256;
  }

  FixVec2 normalized() {
    final len = length();
    if (len.raw == 0) return zero;
    return FixVec2(x / len, y / len);
  }

  @override
  bool operator ==(Object other) =>
      other is FixVec2 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '(${x.toString()}, ${y.toString()})';
}
