import 'dart:math';

/// Xorshift32 random generator that gives exactly the same numbers on Android, iOS and Web.
/// (dart:math Random(seed) is not guaranteed to match between the app and the web build.)
class SeededRandom implements Random {
  static const int _mask = 0xFFFFFFFF;
  int _s;

  SeededRandom(int seed) : _s = (seed & _mask) == 0 ? 0x9E3779B9 : (seed & _mask);

  int _next() {
    var x = _s;
    x ^= (x << 13) & _mask;
    x ^= x >> 17;
    x ^= (x << 5) & _mask;
    x &= _mask;
    _s = x;
    return x;
  }

  @override
  int nextInt(int max) {
    if (max <= 0) throw RangeError.range(max, 1, null, 'max');
    return _next() % max;
  }

  @override
  double nextDouble() => _next() / 4294967296.0;

  @override
  bool nextBool() => (_next() & 1) == 1;
}
