import 'dart:math' as math;
import 'dart:typed_data';

/// Dynamic Programming (`O(1)` per frame, Zero-GC) Equatorial Wind & Radial Blast Shockwave Engine
/// for the Living Singularity Valley (`terra_3021_nexus`).
///
/// Combines two exact DP recurrences without per-frame heap allocations:
/// 1. **Chebyshev Harmonic Spatial Recurrence (`O(1)`):** Computes all 8 traveling-wave spatial phases
///    from only 2 seed sinusoids via `s[k] = 2*cos(π/4)*s[k-1] - s[k-2]`.
/// 2. **Temporal Damped Gust & Shockwave Ring Recurrence (`O(1)`):** Updates `gust[t] = decay * gust[t-1] + impulse`
///    and propagates up to [maxShockwaves] radial blast fronts in flat typed arrays (`Float32List`),
///    deflecting multi-canopy `obs_techno_tree` crowns, meadow grasses/wildflowers, bioluminescent pollen,
///    water shimmer, and structural/crater smoke plumes away from explosion epicenters.
class WindFieldDP {
  static const int phaseCount = 8;
  static const int maxShockwaves = 16;

  /// `2 * cos(π / 4) = sqrt(2)` constant for exact Chebyshev recurrence.
  static const double _twoCosPiOver4 = 1.4142135623730951;
  static const double _piOver4 = 0.7853981633974483;

  /// Pre-allocated 8-phase spatial traveling wave table (`px` displacement).
  final Float64List swayTable = Float64List(phaseCount);

  // Zero-GC fixed ring buffer of active radial explosion shockwaves
  final Float32List _epicenterX = Float32List(maxShockwaves);
  final Float32List _epicenterY = Float32List(maxShockwaves);
  final Float32List _frontRadius = Float32List(maxShockwaves);
  final Float32List _maxRadius = Float32List(maxShockwaves);
  final Float32List _amplitudePx = Float32List(maxShockwaves);
  final Uint8List _shockActive = Uint8List(maxShockwaves);

  int _shockHead = 0;
  int _activeShockCount = 0;

  /// Temporal DP global gust envelope (`gust[i] = decay * gust[i-1] + impulse`).
  double gustEnvelope = 0.0;

  /// Prevailing equatorial valley wind unit vector & speed scalar.
  double prevailingDirX = 0.94;
  double prevailingDirY = -0.22;
  double baseAmplitudePx = 2.4;

  int get activeShockwaveCount => _activeShockCount;

  void clear() {
    gustEnvelope = 0.0;
    _shockHead = 0;
    _activeShockCount = 0;
    _shockActive.fillRange(0, maxShockwaves, 0);
    swayTable.fillRange(0, phaseCount, 0.0);
  }

  /// Advances the Chebyshev wave table, global gust DP state, and radial shockwave fronts
  /// in strict `O(1)` time (`8` phases + `<= 16` shockwave slots, Zero-GC).
  void stepFrame(double rawDt, double visualTime) {
    final dt = rawDt.clamp(0.0, 0.12);

    // Smooth equatorial valley breeze direction drift
    final breezeAngle = -0.22 + math.sin(visualTime * 0.23) * 0.18;
    prevailingDirX = math.cos(breezeAngle);
    prevailingDirY = math.sin(breezeAngle);

    // 1. Temporal DP Gust Recurrence: `gust[n] = decay * gust[n-1]`
    if (dt > 0.0 && gustEnvelope > 0.0) {
      final decay = 1.0 / (1.0 + dt * 2.8 + dt * dt * 3.92);
      gustEnvelope *= decay;
      if (gustEnvelope < 0.005) gustEnvelope = 0.0;
    }

    // 2. Chebyshev Harmonic Spatial Recurrence: `s[k] = 2*cos(Δ)*s[k-1] - s[k-2]`
    final amp = baseAmplitudePx * (1.0 + gustEnvelope * 0.55);
    final theta0 = visualTime * 1.95;
    final s0 = math.sin(theta0);
    final s1 = math.sin(theta0 + _piOver4);
    swayTable[0] = s0 * amp;
    swayTable[1] = s1 * amp;
    var prev2 = s0;
    var prev1 = s1;
    for (var k = 2; k < phaseCount; k++) {
      final cur = _twoCosPiOver4 * prev1 - prev2;
      swayTable[k] = cur * amp;
      prev2 = prev1;
      prev1 = cur;
    }

    // 3. Radial Blast Shockwave Propagation & Damping Recurrence (`O(1)`)
    if (_activeShockCount == 0 || dt <= 0.0) return;
    final shockDecay = 1.0 / (1.0 + dt * 3.6 + dt * dt * 6.48);
    var alive = 0;
    for (var s = 0; s < maxShockwaves; s++) {
      if (_shockActive[s] == 0) continue;
      final nextFront = _frontRadius[s] + dt * 11.5;
      final nextAmp = _amplitudePx[s] * shockDecay;
      if (nextFront > _maxRadius[s] || nextAmp < 0.18) {
        _shockActive[s] = 0;
        _amplitudePx[s] = 0.0;
      } else {
        _frontRadius[s] = nextFront;
        _amplitudePx[s] = nextAmp;
        alive++;
      }
    }
    _activeShockCount = alive;
  }

  /// Injects an explosion or Sovereign ability impulse into the DP gust & shockwave field in `O(1)`.
  void injectExplosionGust({
    required double worldX,
    required double worldY,
    required double radiusCells,
    double impulse = 1.0,
  }) {
    if (radiusCells <= 0.05 || impulse <= 0.01) return;
    final clampedImpulse = impulse.clamp(0.1, 3.0);
    gustEnvelope = (gustEnvelope + 0.42 * clampedImpulse).clamp(0.0, 2.8);

    final slot = _shockHead;
    _shockHead = (_shockHead + 1) & (maxShockwaves - 1);
    if (_shockActive[slot] == 0) {
      _activeShockCount++;
    }
    _shockActive[slot] = 1;
    _epicenterX[slot] = worldX;
    _epicenterY[slot] = worldY;
    _frontRadius[slot] = 0.35;
    _maxRadius[slot] = (radiusCells * 2.35).clamp(2.2, 16.0);
    _amplitudePx[slot] = (3.2 + radiusCells * 1.35) * clampedImpulse;
  }

  /// Samples total horizontal sway (`px`) at cell `(cx, cy)` in `O(1)` time,
  /// fast-exiting immediately when `_activeShockCount == 0`.
  double sampleSwayPxAtCell(int cx, int cy) {
    var sway = swayTable[(cx + cy) & (phaseCount - 1)];
    if (_activeShockCount == 0) return sway;

    final wx = cx.toDouble();
    final wy = cy.toDouble();
    for (var s = 0; s < maxShockwaves; s++) {
      if (_shockActive[s] == 0) continue;
      final maxR = _maxRadius[s];
      final dx = wx - _epicenterX[s];
      if (dx.abs() > maxR) continue;
      final dy = wy - _epicenterY[s];
      if (dy.abs() > maxR) continue;
      final distSq = dx * dx + dy * dy;
      if (distSq > maxR * maxR || distSq < 1e-4) continue;
      final dist = math.sqrt(distSq);
      final bandDist = (dist - _frontRadius[s]).abs();
      if (bandDist > 2.6) continue;
      final weight = 1.0 - (bandDist / 2.6);
      sway += (dx / dist) * _amplitudePx[s] * weight;
    }
    return sway.clamp(-9.5, 9.5);
  }

  /// Samples the 2D wind + radial blast deflection vector `(dxPx, dyPx)` at `(wx, wy)` in `O(1)`.
  (double, double) sampleVectorAtWorld(double wx, double wy) {
    final phaseIdx = ((wx.round() + wy.round()) & (phaseCount - 1));
    final harmonic = swayTable[phaseIdx];
    var vx = prevailingDirX * (baseAmplitudePx * 0.65 + harmonic * 0.55);
    var vy = prevailingDirY * (baseAmplitudePx * 0.45 + harmonic * 0.30);

    if (_activeShockCount > 0) {
      for (var s = 0; s < maxShockwaves; s++) {
        if (_shockActive[s] == 0) continue;
        final maxR = _maxRadius[s];
        final dx = wx - _epicenterX[s];
        if (dx.abs() > maxR) continue;
        final dy = wy - _epicenterY[s];
        if (dy.abs() > maxR) continue;
        final distSq = dx * dx + dy * dy;
        if (distSq > maxR * maxR) continue;
        final dist = distSq > 1e-4 ? math.sqrt(distSq) : 1.0;
        final nx = distSq > 1e-4 ? dx / dist : prevailingDirX;
        final ny = distSq > 1e-4 ? dy / dist : prevailingDirY;
        final falloff = (1.0 - dist / maxR).clamp(0.0, 1.0);
        final push = _amplitudePx[s] * falloff;
        vx += nx * push;
        vy += ny * push * 0.64;
      }
    }
    return (vx.clamp(-10.0, 10.0), vy.clamp(-7.0, 7.0));
  }

  /// Quantizes local wind deflection into `0..3` discrete cache states (`-3.5`, `0.0`, `+2.5`, `+5.5` px)
  /// so cached `ui.Picture` 3D display lists remain `O(1)` with zero per-frame allocations!
  int quantizedGustStateAtWorld(double wx, double wy) {
    if (_activeShockCount == 0 && gustEnvelope < 0.35) return 1;
    final (vx, _) = sampleVectorAtWorld(wx, wy);
    if (vx < -1.6) return 0;
    if (vx < 2.2) return 1;
    if (vx < 4.8) return 2;
    return 3;
  }

  static double windOffsetPxForState(int gustQ) {
    return switch (gustQ & 3) {
      0 => -3.4,
      1 => 1.1,
      2 => 3.2,
      _ => 5.6,
    };
  }
}
