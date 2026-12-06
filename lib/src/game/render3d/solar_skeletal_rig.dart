import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'iso_volumetric_primitives.dart';

/// Bottom-Up Dynamic Programming (DP) Memoization & Topological Forward Kinematics Engine
/// for **Personagem 1 — Aurélio Vance & Ordem Noosférica Helioprisma (`solarHuman`)**.
///
/// ### Complexity & Determinism Guarantees
/// - **Lookup Complexity:** Strict `O(1)` direct integer array indexing into contiguous
///   `Float64List` tables precomputed once at class load via bottom-up periodic DP recurrences.
/// - **Forward Kinematics (FK):** Strict `O(B)` over fixed bone count (`B <= 27`, i.e. `O(1)`
///   bounded constant work per model record) in topological order (`parentIndex[i] < i`),
///   reusing already-solved parent 3D coordinates without recursion or heap allocation.
/// - **Memory / GC:** 100% Zero-GC per frame — all bone offsets, solved 3D coordinates, and
///   projected 2D screen coordinates live in pre-allocated static `Int32List`/`Float64List` buffers.
/// - **Simulation Isolation:** Client-only visual layer; never touches `Fix32` (`Q16.16`)
///   or `SimulationWorld.stateHashHex`.
class SolarDpKinematics {
  static const int phaseBins = 64;
  static const int phaseMask = phaseBins - 1;
  static const int phaseStride = phaseBins + 1; // +1 sentinel for S[N] == S[0]
  static const int channelCount = 12;
  static const int recoilBins = 32;

  static const double _twoPi = 2.0 * math.pi;
  static const double _invTwoPi = 1.0 / _twoPi;

  // Periodic DP Channel IDs
  static const int chStrideFootX = 0;
  static const int chStrideKneeZ = 1;
  static const int chCapeMidWave = 2;
  static const int chCapeHemWhip = 3;
  static const int chWingShoulder = 4;
  static const int chWingCarpal = 5;
  static const int chWingFeatherTip = 6;
  static const int chSuspensionFront = 7;
  static const int chSuspensionMid = 8;
  static const int chSuspensionRear = 9;
  static const int chCraneBoom = 10;
  static const int chCraneForearm = 11;

  /// Contiguous `[channelCount * phaseStride]` Bottom-Up DP table with exact periodic closure
  /// `dpTable[ch * phaseStride + phaseBins] == dpTable[ch * phaseStride + 0]`.
  static final Float64List dpTable = _buildPeriodicDpTable();

  /// Contiguous `[recoilBins + 1]` 2nd-order critically-damped recoil DP envelope (`0.0 .. 1.0`).
  static final Float64List recoilDpTable = _buildRecoilDpTable();

  static Float64List _buildPeriodicDpTable() {
    final table = Float64List(channelCount * phaseStride);
    final scratch = Float64List(phaseBins);

    void storeClosedChannel(int ch, Float64List src) {
      final base = ch * phaseStride;
      for (var k = 0; k < phaseBins; k++) {
        table[base + k] = src[k];
      }
      table[base + phaseBins] = src[0]; // Exact periodic closure S[N] = S[0]
    }

    // Helper: periodic Bellman C^2 smoothing pass `dp[k] = (1 - 2w)*s[k] + w*(s[k-1] + s[k+1])`
    void smoothPeriodic(Float64List buf, double weight, int passes) {
      for (var p = 0; p < passes; p++) {
        for (var k = 0; k < phaseBins; k++) {
          final prev = buf[(k - 1) & phaseMask];
          final next = buf[(k + 1) & phaseMask];
          scratch[k] = (1.0 - 2.0 * weight) * buf[k] + weight * (prev + next);
        }
        for (var k = 0; k < phaseBins; k++) {
          buf[k] = scratch[k];
        }
      }
    }

    // Helper: causal periodic state-space DP recurrence `x[k] = alpha * x[k-1] + (1 - alpha) * u[k]`
    // iterated over 3 wraps around S^1 so periodic steady-state converges to machine precision.
    void solvePeriodicFirstOrderLag(
      Float64List out,
      int driverCh,
      double alpha,
      double gain,
    ) {
      final driverBase = driverCh * phaseStride;
      var state = 0.0;
      for (var wrap = 0; wrap < 3; wrap++) {
        for (var k = 0; k < phaseBins; k++) {
          final input = table[driverBase + k] * gain;
          state = alpha * state + (1.0 - alpha) * input;
          out[k] = state;
        }
      }
    }

    final work = Float64List(phaseBins);

    // 0 & 1: Bipedal Archon Contraposto Stride X & Ground-Cleared Knee Lift Z
    for (var k = 0; k < phaseBins; k++) {
      final theta = (k / phaseBins) * _twoPi;
      // Asymmetric push-off / swing curve
      work[k] = math.sin(theta) + 0.14 * math.sin(2.0 * theta);
    }
    smoothPeriodic(work, 0.18, 2);
    storeClosedChannel(chStrideFootX, work);

    for (var k = 0; k < phaseBins; k++) {
      final theta = (k / phaseBins) * _twoPi;
      // Non-negative swing lift; stance half [pi, 2pi) stays planted on Z = 0
      final rawLift = math.max(0.0, math.cos(theta - math.pi * 0.42));
      work[k] = rawLift * rawLift;
    }
    smoothPeriodic(work, 0.20, 3);
    storeClosedChannel(chStrideKneeZ, work);

    // 2 & 3: 2-Link Pendular Photonic Cloak Chain (`cape_anchor -> cape_mid -> cape_hem`)
    for (var k = 0; k < phaseBins; k++) {
      final theta = (k / phaseBins) * _twoPi;
      work[k] = math.sin(theta) + 0.22 * math.cos(2.0 * theta);
    }
    smoothPeriodic(work, 0.16, 2);
    storeClosedChannel(chCapeMidWave, work);

    solvePeriodicFirstOrderLag(work, chCapeMidWave, 0.68, 1.38);
    smoothPeriodic(work, 0.12, 1);
    storeClosedChannel(chCapeHemWhip, work);

    // 4, 5 & 6: 3-Link Aeroelastic Wing Chain (`shoulder -> carpal -> feather_tip`)
    for (var k = 0; k < phaseBins; k++) {
      final theta = (k / phaseBins) * _twoPi;
      // Powerful downstroke + brisk feathered upstroke recovery
      work[k] = math.sin(theta) - 0.18 * math.sin(2.0 * theta);
    }
    smoothPeriodic(work, 0.15, 2);
    storeClosedChannel(chWingShoulder, work);

    solvePeriodicFirstOrderLag(work, chWingShoulder, 0.58, 1.24);
    storeClosedChannel(chWingCarpal, work);

    solvePeriodicFirstOrderLag(work, chWingCarpal, 0.62, 1.32);
    storeClosedChannel(chWingFeatherTip, work);

    // 7, 8 & 9: 6x6 Engineer Terrain Bogie Suspension (120° phase-staggered axles)
    for (var axle = 0; axle < 3; axle++) {
      final phaseShift = axle * (_twoPi / 3.0);
      for (var k = 0; k < phaseBins; k++) {
        final theta = (k / phaseBins) * _twoPi - phaseShift;
        work[k] = 0.72 * math.sin(theta) + 0.28 * math.sin(2.0 * theta);
      }
      smoothPeriodic(work, 0.20, 2);
      storeClosedChannel(chSuspensionFront + axle, work);
    }

    // 10 & 11: 3-DOF Synaptic Crane Boom & Forearm Precision Arc
    for (var k = 0; k < phaseBins; k++) {
      final theta = (k / phaseBins) * _twoPi;
      work[k] = math.sin(theta) + 0.20 * math.sin(3.0 * theta);
    }
    smoothPeriodic(work, 0.22, 3);
    storeClosedChannel(chCraneBoom, work);

    solvePeriodicFirstOrderLag(work, chCraneBoom, 0.64, 1.25);
    storeClosedChannel(chCraneForearm, work);

    return table;
  }

  static Float64List _buildRecoilDpTable() {
    final table = Float64List(recoilBins + 1);
    // Discrete 2nd-order critically-damped spring-mass recoil recurrence (`r = 0.88`,
    // `c1 = 2*r = 1.76`, `c2 = r^2 = 0.7744`, discriminant = 0 -> zero premature zero-crossing):
    // brisk initial kick followed by smooth positive asymptotic return across [0, recoilBins].
    table[0] = 0.0;
    table[1] = 1.0;
    const c1 = 1.76;
    const c2 = 0.7744;
    var peak = 1.0;
    for (var k = 2; k <= recoilBins; k++) {
      final next = math.max(0.0, c1 * table[k - 1] - c2 * table[k - 2]);
      table[k] = next;
      if (next > peak) peak = next;
    }
    final invPeak = peak > 1e-9 ? (1.0 / peak) : 1.0;
    for (var k = 0; k <= recoilBins; k++) {
      // Taper final sample cleanly to exact zero
      final window = 1.0 - (k / recoilBins);
      table[k] = table[k] * invPeak * window;
    }
    table[0] = 0.0;
    table[recoilBins] = 0.0;
    return table;
  }

  /// Strict `O(1)` nearest-bin periodic DP lookup without heap allocation or trig calls.
  static double lookupPeriodicO1(int channel, double phaseRad) {
    final norm = phaseRad * _invTwoPi;
    final frac = norm - norm.floorToDouble();
    final idx = (frac * phaseBins).floor() & phaseMask;
    return dpTable[channel * phaseStride + idx];
  }

  /// Strict `O(1)` piecewise-linear periodic DP lookup leveraging `S[N] == S[0]`.
  static double lookupPeriodicLerpO1(int channel, double phaseRad) {
    final norm = phaseRad * _invTwoPi;
    final frac = norm - norm.floorToDouble();
    final scaled = frac * phaseBins;
    final idx = scaled.floor() & phaseMask;
    final t = scaled - scaled.floorToDouble();
    final base = channel * phaseStride + idx;
    final a = dpTable[base];
    final b = dpTable[base + 1];
    return a + (b - a) * t;
  }

  /// Strict `O(1)` damped weapon recoil lookup for `progress` in `[0.0, 1.0]`
  /// (`0.0` = idle, `> 0.0` = active recoil envelope).
  static double lookupRecoilO1(double progress) {
    if (progress <= 0.0 || progress >= 1.0) return 0.0;
    final scaled = progress * recoilBins;
    final idx = scaled.floor().clamp(0, recoilBins - 1);
    final t = scaled - idx;
    final a = recoilDpTable[idx];
    final b = recoilDpTable[idx + 1];
    return a + (b - a) * t;
  }

  /// Shortest signed angular delta in `[-\pi, \pi)` computed in `O(1)` without trig calls.
  static double shortestAngleDelta(double fromRad, double toRad) {
    return ((toRad - fromRad + math.pi) % _twoPi) - math.pi;
  }
}

/// Base flat Struct-of-Arrays topological bone tree (`parentIndices[i] < i`).
/// Solves Forward Kinematics (FK) in a single bottom-up topological pass with Zero-GC.
abstract class SolarTopologicalSkeleton {
  final int boneCount;
  final List<String> boneNames;
  final Int32List parentIndices;
  final Float64List restLocal3D;
  final Float64List animDelta3D;
  final Float64List worldLocal3D;
  final Float64List screen2D;

  SolarTopologicalSkeleton({
    required this.boneNames,
    required List<int> parents,
    required List<double> restOffsets,
  })  : assert(boneNames.length == parents.length),
        assert(restOffsets.length == boneNames.length * 3),
        boneCount = boneNames.length,
        parentIndices = Int32List.fromList(parents),
        restLocal3D = Float64List.fromList(restOffsets),
        animDelta3D = Float64List(boneNames.length * 3),
        worldLocal3D = Float64List(boneNames.length * 3),
        screen2D = Float64List(boneNames.length * 2) {
    assert(_verifyTopologicalInvariant());
  }

  bool _verifyTopologicalInvariant() {
    if (boneCount == 0 || parentIndices[0] != -1) return false;
    for (var i = 1; i < boneCount; i++) {
      final p = parentIndices[i];
      if (p < -1 || p >= i) return false;
    }
    return true;
  }

  /// Verifies at runtime/tests that every bone satisfies `parent < child`.
  bool get isTopologicallyOrdered => _verifyTopologicalInvariant();

  void resetDeltas() {
    animDelta3D.fillRange(0, animDelta3D.length, 0.0);
  }

  void setBoneDelta(int bone, double dLx, double dLy, double dLz) {
    final o = bone * 3;
    animDelta3D[o] = dLx;
    animDelta3D[o + 1] = dLy;
    animDelta3D[o + 2] = dLz;
  }

  /// Solves 3D Forward Kinematics and dimetric 2D screen projection in one `O(B)`
  /// topological DP sweep (`parent < child`), scaling normalized rig units by [scaleR].
  void solveFkTopological({
    required double cx,
    required double cy,
    required double scaleR,
    required double baseAltitudeZ,
    required double cosYaw,
    required double sinYaw,
  }) {
    for (var i = 0; i < boneCount; i++) {
      final o3 = i * 3;
      final p = parentIndices[i];
      double lx = (restLocal3D[o3] + animDelta3D[o3]) * scaleR;
      double ly = (restLocal3D[o3 + 1] + animDelta3D[o3 + 1]) * scaleR;
      double lz = (restLocal3D[o3 + 2] + animDelta3D[o3 + 2]) * scaleR;
      if (p >= 0) {
        final p3 = p * 3;
        lx += worldLocal3D[p3];
        ly += worldLocal3D[p3 + 1];
        lz += worldLocal3D[p3 + 2];
      } else {
        lz += baseAltitudeZ;
      }
      worldLocal3D[o3] = lx;
      worldLocal3D[o3 + 1] = ly;
      worldLocal3D[o3 + 2] = lz;

      final wx = lx * cosYaw - ly * sinYaw;
      final wy = lx * sinYaw + ly * cosYaw;
      final o2 = i * 2;
      screen2D[o2] = cx + wx;
      screen2D[o2 + 1] = cy + wy * Iso3D.tiltY - lz * Iso3D.zScale;
    }
  }

  double worldLx(int bone) => worldLocal3D[bone * 3];
  double worldLy(int bone) => worldLocal3D[bone * 3 + 1];
  double worldLz(int bone) => worldLocal3D[bone * 3 + 2];

  double screenX(int bone) => screen2D[bone * 2];
  double screenY(int bone) => screen2D[bone * 2 + 1];
  Offset screenPt(int bone) => Offset(screen2D[bone * 2], screen2D[bone * 2 + 1]);
}

/// 1. **`SolarArchonRig` (`hero_solar` — Solo, Montado, Supremo):**
/// Complete 27-bone topological hierarchy for **Aurélio Vance**.
class SolarArchonRig extends SolarTopologicalSkeleton {
  static const int bRootPelvis = 0;
  static const int bSpineThorax = 1;
  static const int bNeckHead = 2;
  static const int bNoosphericCrown = 3;
  static const int bClavicleL = 4;
  static const int bShoulderL = 5;
  static const int bElbowL = 6;
  static const int bGauntletL = 7;
  static const int bClavicleR = 8;
  static const int bShoulderR = 9;
  static const int bElbowR = 10;
  static const int bGauntletR = 11;
  static const int bAlvoradaLanceRig = 12;
  static const int bOmegaHalo = 13;
  static const int bGyroCore = 14;
  static const int bPlasmaTip = 15;
  static const int bHipL = 16;
  static const int bKneeL = 17;
  static const int bAnkleGreaveL = 18;
  static const int bHipR = 19;
  static const int bKneeR = 20;
  static const int bAnkleGreaveR = 21;
  static const int bCapeAnchor = 22;
  static const int bCapeMidL = 23;
  static const int bCapeHemL = 24;
  static const int bCapeMidR = 25;
  static const int bCapeHemR = 26;

  SolarArchonRig()
      : super(
          boneNames: const <String>[
            'root_pelvis',
            'spine_thorax',
            'neck_head',
            'noospheric_crown',
            'clavicle_L',
            'shoulder_L',
            'elbow_L',
            'gauntlet_L',
            'clavicle_R',
            'shoulder_R',
            'elbow_R',
            'gauntlet_R',
            'alvorada_lance_rig',
            'omega_halo',
            'gyro_core',
            'plasma_tip',
            'hip_L',
            'knee_L',
            'ankle_greave_L',
            'hip_R',
            'knee_R',
            'ankle_greave_R',
            'cape_anchor',
            'cape_mid_L',
            'cape_hem_L',
            'cape_mid_R',
            'cape_hem_R',
          ],
          parents: const <int>[
            -1, // 0 root_pelvis
            0, // 1 spine_thorax
            1, // 2 neck_head
            2, // 3 noospheric_crown
            1, // 4 clavicle_L
            4, // 5 shoulder_L
            5, // 6 elbow_L
            6, // 7 gauntlet_L
            1, // 8 clavicle_R
            8, // 9 shoulder_R
            9, // 10 elbow_R
            10, // 11 gauntlet_R
            11, // 12 alvorada_lance_rig
            12, // 13 omega_halo
            12, // 14 gyro_core
            14, // 15 plasma_tip
            0, // 16 hip_L
            16, // 17 knee_L
            17, // 18 ankle_greave_L
            0, // 19 hip_R
            19, // 20 knee_R
            20, // 21 ankle_greave_R
            1, // 22 cape_anchor
            22, // 23 cape_mid_L
            23, // 24 cape_hem_L
            22, // 25 cape_mid_R
            25, // 26 cape_hem_R
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.80, // 0 root_pelvis
            0.02, 0.00, 0.38, // 1 spine_thorax
            0.06, 0.00, 0.40, // 2 neck_head
            -0.02, 0.00, 0.62, // 3 noospheric_crown
            0.00, -0.34, 0.24, // 4 clavicle_L
            0.02, -0.36, -0.02, // 5 shoulder_L
            0.16, -0.06, -0.20, // 6 elbow_L
            0.22, -0.02, -0.14, // 7 gauntlet_L
            0.00, 0.34, 0.24, // 8 clavicle_R
            0.02, 0.36, -0.02, // 9 shoulder_R
            0.16, 0.06, -0.18, // 10 elbow_R
            0.22, -0.02, -0.10, // 11 gauntlet_R
            0.26, -0.06, 0.06, // 12 alvorada_lance_rig
            -0.78, 0.06, 0.22, // 13 omega_halo (behind shoulder guard!)
            0.44, -0.06, 0.10, // 14 gyro_core
            0.94, -0.08, 0.16, // 15 plasma_tip
            0.00, -0.26, 0.02, // 16 hip_L
            0.04, -0.03, -0.38, // 17 knee_L
            -0.04, -0.02, -0.42, // 18 ankle_greave_L
            0.00, 0.26, 0.02, // 19 hip_R
            0.04, 0.03, -0.38, // 20 knee_R
            -0.04, 0.02, -0.42, // 21 ankle_greave_R
            -0.28, 0.00, 0.26, // 22 cape_anchor
            -0.30, -0.34, -0.34, // 23 cape_mid_L
            -0.38, -0.18, -0.44, // 24 cape_hem_L
            -0.30, 0.34, -0.34, // 25 cape_mid_R
            -0.38, 0.18, -0.44, // 26 cape_hem_R
          ],
        );

  void solveArchonPose({
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    double recoilProgress = 0.0,
  }) {
    resetDeltas();
    final hoverBob = 0.03 * math.sin(visualTime);
    final crownBob = 0.05 * math.sin(visualTime * 2.0);
    final recoil = SolarDpKinematics.lookupRecoilO1(recoilProgress);

    setBoneDelta(bRootPelvis, 0.0, 0.0, (mounted ? -0.50 : 0.0) + hoverBob);
    setBoneDelta(bNoosphericCrown, 0.0, 0.0, crownBob);

    if (mounted) {
      // Anatomical seated posture in the Light-Woven Throne atop Aether-IX
      setBoneDelta(bKneeL, 0.22, -0.12, 0.12);
      setBoneDelta(bAnkleGreaveL, 0.04, -0.06, 0.30);
      setBoneDelta(bKneeR, 0.22, 0.12, 0.12);
      setBoneDelta(bAnkleGreaveR, 0.04, 0.06, 0.30);
      setBoneDelta(bGauntletL, 0.08, 0.14, -0.04);
    } else {
      final strideL = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chStrideFootX,
            walkPhase,
          ) *
          0.26;
      final liftL = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chStrideKneeZ,
            walkPhase,
          ) *
          0.14;
      final strideR = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chStrideFootX,
            walkPhase + math.pi,
          ) *
          0.26;
      final liftR = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chStrideKneeZ,
            walkPhase + math.pi,
          ) *
          0.14;

      setBoneDelta(bKneeL, strideL * 0.55, 0.0, liftL);
      setBoneDelta(bAnkleGreaveL, strideL * 0.45, 0.0, liftL * 0.35);
      setBoneDelta(bKneeR, strideR * 0.55, 0.0, liftR);
      setBoneDelta(bAnkleGreaveR, strideR * 0.45, 0.0, liftR * 0.35);

      // Contraposto arm counter-swing
      setBoneDelta(bElbowL, -strideL * 0.32, 0.0, 0.02);
      if (!hasUlt) {
        setBoneDelta(bElbowR, -strideR * 0.32, 0.0, 0.02 - recoil * 0.06);
        setBoneDelta(bGauntletR, -recoil * 0.12, 0.0, 0.0);
      }
    }

    if (hasUlt) {
      // Braced Alvorada-Omega stance + damped orbital recoil kickback
      setBoneDelta(bElbowR, 0.06 - recoil * 0.10, -0.02, 0.04);
      setBoneDelta(bAlvoradaLanceRig, -recoil * 0.18, 0.0, recoil * 0.03);
    }

    // 2-Link Pendular Photonic Cloak solved from DP wave channels
    final midWave = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chCapeMidWave,
          visualTime,
        ) *
        0.08;
    final hemWhip = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chCapeHemWhip,
          visualTime,
        ) *
        0.13;
    setBoneDelta(bCapeMidL, -0.03 * hemWhip.abs(), -midWave, 0.02 * midWave);
    setBoneDelta(bCapeHemL, -0.05 * hemWhip.abs(), -hemWhip, 0.04 * hemWhip);
    setBoneDelta(bCapeMidR, -0.03 * hemWhip.abs(), midWave, -0.02 * midWave);
    setBoneDelta(bCapeHemR, -0.05 * hemWhip.abs(), hemWhip, -0.04 * hemWhip);

    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: baseAlt,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 2. **`SolarGriffinRig` (`mnt_solar` & `hero_solar` Montado):**
/// 25-bone topological rig for **Grifo Fotônico Aether-IX** with 4 aeroelastic wings,
/// golden front talons, armored leonine hind paws, tail plume & light-woven throne.
class SolarGriffinRig extends SolarTopologicalSkeleton {
  static const int bThoraxCore = 0;
  static const int bThroneSaddle = 1;
  static const int bNeckBase = 2;
  static const int bEagleHeadBeak = 3;
  static const int bWingShoulderL = 4;
  static const int bWingCarpalL = 5;
  static const int bWingPrimariesL = 6;
  static const int bWingShoulderR = 7;
  static const int bWingCarpalR = 8;
  static const int bWingPrimariesR = 9;
  static const int bSecWingRootL = 10;
  static const int bSecWingTipL = 11;
  static const int bSecWingRootR = 12;
  static const int bSecWingTipR = 13;
  static const int bForeTalonHipL = 14;
  static const int bForeTalonClawL = 15;
  static const int bForeTalonHipR = 16;
  static const int bForeTalonClawR = 17;
  static const int bHindLegHipL = 18;
  static const int bHindLegPawL = 19;
  static const int bHindLegHipR = 20;
  static const int bHindLegPawR = 21;
  static const int bTailBase = 22;
  static const int bTailMid = 23;
  static const int bTailPlume = 24;

  SolarGriffinRig()
      : super(
          boneNames: const <String>[
            'thorax_core',
            'throne_saddle',
            'neck_base',
            'eagle_head_beak',
            'wing_shoulder_L',
            'wing_carpal_L',
            'wing_primaries_L',
            'wing_shoulder_R',
            'wing_carpal_R',
            'wing_primaries_R',
            'sec_wing_root_L',
            'sec_wing_tip_L',
            'sec_wing_root_R',
            'sec_wing_tip_R',
            'fore_talon_hip_L',
            'fore_talon_claw_L',
            'fore_talon_hip_R',
            'fore_talon_claw_R',
            'hind_leg_hip_L',
            'hind_leg_paw_L',
            'hind_leg_hip_R',
            'hind_leg_paw_R',
            'tail_base',
            'tail_mid',
            'tail_plume',
          ],
          parents: const <int>[
            -1, // 0 thorax_core
            0, // 1 throne_saddle
            0, // 2 neck_base
            2, // 3 eagle_head_beak
            0, // 4 wing_shoulder_L
            4, // 5 wing_carpal_L
            5, // 6 wing_primaries_L
            0, // 7 wing_shoulder_R
            7, // 8 wing_carpal_R
            8, // 9 wing_primaries_R
            0, // 10 sec_wing_root_L
            10, // 11 sec_wing_tip_L
            0, // 12 sec_wing_root_R
            12, // 13 sec_wing_tip_R
            0, // 14 fore_talon_hip_L
            14, // 15 fore_talon_claw_L
            0, // 16 fore_talon_hip_R
            16, // 17 fore_talon_claw_R
            0, // 18 hind_leg_hip_L
            18, // 19 hind_leg_paw_L
            0, // 20 hind_leg_hip_R
            20, // 21 hind_leg_paw_R
            0, // 22 tail_base
            22, // 23 tail_mid
            23, // 24 tail_plume
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.24, // 0 thorax_core
            -0.14, 0.00, 0.34, // 1 throne_saddle
            0.52, 0.00, 0.16, // 2 neck_base
            0.52, 0.00, 0.14, // 3 eagle_head_beak
            0.22, -0.30, 0.16, // 4 wing_shoulder_L
            -0.10, -0.66, 0.34, // 5 wing_carpal_L
            -0.44, -0.74, 0.22, // 6 wing_primaries_L
            0.22, 0.30, 0.16, // 7 wing_shoulder_R
            -0.10, 0.66, 0.34, // 8 wing_carpal_R
            -0.44, 0.74, 0.22, // 9 wing_primaries_R
            -0.18, -0.28, 0.08, // 10 sec_wing_root_L
            -0.54, -0.94, 0.28, // 11 sec_wing_tip_L
            -0.18, 0.28, 0.08, // 12 sec_wing_root_R
            -0.54, 0.94, 0.28, // 13 sec_wing_tip_R
            0.40, -0.34, -0.10, // 14 fore_talon_hip_L
            0.14, -0.06, -0.30, // 15 fore_talon_claw_L
            0.40, 0.34, -0.10, // 16 fore_talon_hip_R
            0.14, 0.06, -0.30, // 17 fore_talon_claw_R
            -0.48, -0.36, -0.08, // 18 hind_leg_hip_L
            -0.16, -0.06, -0.30, // 19 hind_leg_paw_L
            -0.48, 0.36, -0.08, // 20 hind_leg_hip_R
            -0.16, 0.06, -0.30, // 21 hind_leg_paw_R
            -0.78, 0.00, 0.04, // 22 tail_base
            -0.42, 0.00, -0.04, // 23 tail_mid
            -0.36, 0.00, 0.14, // 24 tail_plume
          ],
        );

  void solveGriffinPose({
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
  }) {
    resetDeltas();
    final wingPhase = visualTime * 2.0;
    final shFlap = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingShoulder,
          wingPhase,
        ) *
        0.16;
    final carpalFlap = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingCarpal,
          wingPhase,
        ) *
        0.24;
    final tipWhip = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingFeatherTip,
          wingPhase,
        ) *
        0.26;
    final secFlap = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingCarpal,
          wingPhase - 0.55,
        ) *
        0.28;

    setBoneDelta(bThoraxCore, 0.0, 0.0, -shFlap * 0.22);
    setBoneDelta(bEagleHeadBeak, 0.02, 0.0, shFlap * 0.14);

    setBoneDelta(bWingCarpalL, 0.0, 0.04 * shFlap, carpalFlap);
    setBoneDelta(bWingPrimariesL, 0.0, 0.06 * carpalFlap, tipWhip);
    setBoneDelta(bWingCarpalR, 0.0, -0.04 * shFlap, carpalFlap);
    setBoneDelta(bWingPrimariesR, 0.0, -0.06 * carpalFlap, tipWhip);

    setBoneDelta(bSecWingTipL, 0.0, 0.0, secFlap);
    setBoneDelta(bSecWingTipR, 0.0, 0.0, secFlap);

    final talonTuck = 0.05 * math.sin(wingPhase);
    setBoneDelta(bForeTalonClawL, talonTuck, 0.0, -talonTuck * 0.5);
    setBoneDelta(bForeTalonClawR, -talonTuck, 0.0, talonTuck * 0.5);

    final tailWave = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chCapeMidWave,
          visualTime * 2.0,
        ) *
        0.12;
    final tailWhip = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chCapeHemWhip,
          visualTime * 2.0,
        ) *
        0.16;
    setBoneDelta(bTailMid, 0.0, tailWave, 0.02 * tailWave);
    setBoneDelta(bTailPlume, 0.0, tailWhip, 0.08 * tailWave.abs());

    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: alt,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 3. **`LumenEngineerRig` (`bld_solar` — Engenheiro Sináptico Lúmen-4):**
/// 10-bone 6x6 chassis suspension + 3-DOF roof-left robotic crane + dual rear capacitors.
class LumenEngineerRig extends SolarTopologicalSkeleton {
  static const int bChassis6x6 = 0;
  static const int bPanoramicCab = 1;
  static const int bAxleFrontWheels = 2;
  static const int bAxleMidWheels = 3;
  static const int bAxleRearWheels = 4;
  static const int bRearCapacitorPods = 5;
  static const int bCraneTurretMount = 6;
  static const int bCraneBoom = 7;
  static const int bCraneForearm = 8;
  static const int bSynapticGripper = 9;

  LumenEngineerRig()
      : super(
          boneNames: const <String>[
            'chassis_6x6',
            'panoramic_cab',
            'axle_front_wheels',
            'axle_mid_wheels',
            'axle_rear_wheels',
            'rear_capacitor_pods',
            'crane_turret_mount',
            'crane_boom',
            'crane_forearm',
            'synaptic_gripper',
          ],
          parents: const <int>[
            -1, // 0 chassis_6x6
            0, // 1 panoramic_cab
            0, // 2 axle_front_wheels
            0, // 3 axle_mid_wheels
            0, // 4 axle_rear_wheels
            0, // 5 rear_capacitor_pods
            0, // 6 crane_turret_mount
            6, // 7 crane_boom
            7, // 8 crane_forearm
            8, // 9 synaptic_gripper
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.22, // 0 chassis_6x6
            0.54, 0.00, 0.34, // 1 panoramic_cab
            0.66, 0.00, -0.06, // 2 axle_front_wheels
            -0.06, 0.00, -0.06, // 3 axle_mid_wheels
            -0.68, 0.00, -0.06, // 4 axle_rear_wheels
            -0.50, 0.00, 0.38, // 5 rear_capacitor_pods
            0.16, -0.44, 0.44, // 6 crane_turret_mount (roof-left!)
            0.30, -0.18, 0.42, // 7 crane_boom
            0.38, 0.06, -0.22, // 8 crane_forearm
            0.18, 0.08, -0.18, // 9 synaptic_gripper
          ],
        );

  void solveEngineerPose({
    required double cx,
    required double cy,
    required double r,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
    required double walkPhase,
  }) {
    resetDeltas();
    final hFront = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chSuspensionFront,
          walkPhase,
        ) *
        0.04;
    final hMid = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chSuspensionMid,
          walkPhase,
        ) *
        0.04;
    final hRear = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chSuspensionRear,
          walkPhase,
        ) *
        0.04;
    final boomArc = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chCraneBoom,
          visualTime,
        ) *
        0.10;
    final forearmArc = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chCraneForearm,
          visualTime,
        ) *
        0.11;

    setBoneDelta(bChassis6x6, 0.0, 0.0, (hFront + hMid + hRear) * 0.35);
    setBoneDelta(bAxleFrontWheels, 0.0, 0.0, hFront);
    setBoneDelta(bAxleMidWheels, 0.0, 0.0, hMid);
    setBoneDelta(bAxleRearWheels, 0.0, 0.0, hRear);
    setBoneDelta(bCraneBoom, 0.04 * boomArc, -0.05 * boomArc, boomArc);
    setBoneDelta(bCraneForearm, 0.08 * forearmArc, 0.04 * forearmArc, -forearmArc * 0.6);
    setBoneDelta(bSynapticGripper, 0.04 * forearmArc, 0.0, -0.03 * boomArc);

    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: 0.0,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 4. **`SeraphimRig` (`mon_solar` — Serafim de Plasma Vivente):**
/// 19-bone sculpted humanoid-angelic rig + 6 harmonic plasma wings + 2 Ophanim rings.
class SeraphimRig extends SolarTopologicalSkeleton {
  static const int bAstralPelvis = 0;
  static const int bHumanoidTorso = 1;
  static const int bHeadHalo = 2;
  static const int bArmL = 3;
  static const int bForearmHandL = 4;
  static const int bArmR = 5;
  static const int bForearmHandR = 6;
  static const int bLegL = 7;
  static const int bShinFootL = 8;
  static const int bLegR = 9;
  static const int bShinFootR = 10;
  static const int bWingPairUpperL = 11;
  static const int bWingPairUpperR = 12;
  static const int bWingPairMidL = 13;
  static const int bWingPairMidR = 14;
  static const int bWingPairLowerL = 15;
  static const int bWingPairLowerR = 16;
  static const int bOphanimRingA = 17;
  static const int bOphanimRingB = 18;

  SeraphimRig()
      : super(
          boneNames: const <String>[
            'astral_pelvis',
            'humanoid_torso',
            'head_halo',
            'arm_L',
            'forearm_hand_L',
            'arm_R',
            'forearm_hand_R',
            'leg_L',
            'shin_foot_L',
            'leg_R',
            'shin_foot_R',
            'wing_pair_upper_L',
            'wing_pair_upper_R',
            'wing_pair_mid_L',
            'wing_pair_mid_R',
            'wing_pair_lower_L',
            'wing_pair_lower_R',
            'ophanim_ring_A',
            'ophanim_ring_B',
          ],
          parents: const <int>[
            -1, // 0 astral_pelvis
            0, // 1 humanoid_torso
            1, // 2 head_halo
            1, // 3 arm_L
            3, // 4 forearm_hand_L
            1, // 5 arm_R
            5, // 6 forearm_hand_R
            0, // 7 leg_L
            7, // 8 shin_foot_L
            0, // 9 leg_R
            9, // 10 shin_foot_R
            1, // 11 wing_pair_upper_L
            1, // 12 wing_pair_upper_R
            1, // 13 wing_pair_mid_L
            1, // 14 wing_pair_mid_R
            1, // 15 wing_pair_lower_L
            1, // 16 wing_pair_lower_R
            1, // 17 ophanim_ring_A
            0, // 18 ophanim_ring_B
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.42, // 0 astral_pelvis
            0.02, 0.00, 0.36, // 1 humanoid_torso
            0.04, 0.00, 0.36, // 2 head_halo
            0.02, -0.34, 0.14, // 3 arm_L
            0.12, -0.24, -0.32, // 4 forearm_hand_L
            0.02, 0.34, 0.14, // 5 arm_R
            0.12, 0.24, -0.32, // 6 forearm_hand_R
            0.04, -0.16, -0.14, // 7 leg_L
            -0.06, -0.02, -0.34, // 8 shin_foot_L
            0.08, 0.16, -0.10, // 9 leg_R (slightly bent angelic hover knee)
            -0.10, 0.02, -0.26, // 10 shin_foot_R
            -0.30, -1.28, 0.78, // 11 wing_pair_upper_L
            -0.30, 1.28, 0.78, // 12 wing_pair_upper_R
            -0.24, -1.58, 0.22, // 13 wing_pair_mid_L
            -0.24, 1.58, 0.22, // 14 wing_pair_mid_R
            -0.34, -1.24, -0.26, // 15 wing_pair_lower_L
            -0.34, 1.24, -0.26, // 16 wing_pair_lower_R
            0.00, 0.00, 0.04, // 17 ophanim_ring_A (upper chest orbit)
            0.00, 0.00, -0.10, // 18 ophanim_ring_B (lower hip/thigh orbit)
          ],
        );

  void solveSeraphimPose({
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
  }) {
    resetDeltas();
    final wUpper = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingShoulder,
          visualTime * 2.0,
        ) *
        0.22;
    final wMid = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingCarpal,
          visualTime * 2.0 - 0.55,
        ) *
        0.24;
    final wLower = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chWingFeatherTip,
          visualTime * 2.0 - 1.10,
        ) *
        0.20;
    final breath = 0.05 * math.sin(visualTime);

    setBoneDelta(bAstralPelvis, 0.0, 0.0, breath);
    setBoneDelta(bForearmHandL, 0.0, -0.05 * breath, 0.08 * wMid);
    setBoneDelta(bForearmHandR, 0.0, 0.05 * breath, 0.08 * wMid);
    setBoneDelta(bWingPairUpperL, 0.0, 0.04 * wUpper, wUpper);
    setBoneDelta(bWingPairUpperR, 0.0, -0.04 * wUpper, wUpper);
    setBoneDelta(bWingPairMidL, 0.0, 0.05 * wMid, wMid);
    setBoneDelta(bWingPairMidR, 0.0, -0.05 * wMid, wMid);
    setBoneDelta(bWingPairLowerL, 0.0, 0.03 * wLower, wLower);
    setBoneDelta(bWingPairLowerR, 0.0, -0.03 * wLower, wLower);

    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: alt,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 5. **`PrismTitanTankRig` (`mac_solar` — Colosso Prisma-Titã MK-IX):**
/// 6-bone tracked siege chassis + independent 360° turret + central crystal barrel DP recoil.
class PrismTitanTankRig extends SolarTopologicalSkeleton {
  static const int bTrackedHull = 0;
  static const int bBogieRollersL = 1;
  static const int bBogieRollersR = 2;
  static const int bTurretRing = 3;
  static const int bCentralCrystalBarrelRecoil = 4;
  static const int bDualSiegeCannonsRecoil = 5;

  PrismTitanTankRig()
      : super(
          boneNames: const <String>[
            'tracked_hull',
            'bogie_rollers_L',
            'bogie_rollers_R',
            'turret_ring',
            'central_crystal_barrel_recoil',
            'dual_siege_cannons_recoil',
          ],
          parents: const <int>[
            -1, // 0 tracked_hull
            0, // 1 bogie_rollers_L
            0, // 2 bogie_rollers_R
            0, // 3 turret_ring
            3, // 4 central_crystal_barrel_recoil
            3, // 5 dual_siege_cannons_recoil
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.22, // 0 tracked_hull
            0.00, -0.78, -0.08, // 1 bogie_rollers_L
            0.00, 0.78, -0.08, // 2 bogie_rollers_R
            -0.08, 0.00, 0.48, // 3 turret_ring
            0.94, 0.00, 0.14, // 4 central_crystal_barrel_recoil
            0.86, 0.00, 0.18, // 5 dual_siege_cannons_recoil
          ],
        );

  double lastCrystalRecoil = 0.0;
  double lastSiegeRecoil = 0.0;

  void solveTankPose({
    required double cx,
    required double cy,
    required double r,
    required double cosYaw,
    required double sinYaw,
    required double walkPhase,
    double recoilProgress = 0.0,
  }) {
    resetDeltas();
    final hullVib = SolarDpKinematics.lookupPeriodicO1(
          SolarDpKinematics.chSuspensionMid,
          walkPhase * 2.0,
        ) *
        0.02;
    final rec = SolarDpKinematics.lookupRecoilO1(recoilProgress);
    lastCrystalRecoil = rec * 0.28;
    lastSiegeRecoil = rec * 0.18;

    setBoneDelta(bTrackedHull, 0.0, 0.0, hullVib);
    setBoneDelta(bCentralCrystalBarrelRecoil, -lastCrystalRecoil, 0.0, 0.0);
    setBoneDelta(bDualSiegeCannonsRecoil, -lastSiegeRecoil, 0.0, 0.0);

    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: 0.0,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 6. **`HeliosInterceptorRig` (`air_solar` — Interceptador Delta Hélios-V):**
/// 7-bone aerodynamic delta fuselage + canards + canted twin rudders + dual afterburners.
class HeliosInterceptorRig extends SolarTopologicalSkeleton {
  static const int bDeltaFuselage = 0;
  static const int bCanardFinsL = 1;
  static const int bCanardFinsR = 2;
  static const int bTwinRuddersL = 3;
  static const int bTwinRuddersR = 4;
  static const int bAfterburnerNozzlesL = 5;
  static const int bAfterburnerNozzlesR = 6;

  HeliosInterceptorRig()
      : super(
          boneNames: const <String>[
            'delta_fuselage',
            'canard_fins_L',
            'canard_fins_R',
            'twin_rudders_L',
            'twin_rudders_R',
            'afterburner_nozzles_L',
            'afterburner_nozzles_R',
          ],
          parents: const <int>[
            -1, // 0 delta_fuselage
            0, // 1 canard_fins_L
            0, // 2 canard_fins_R
            0, // 3 twin_rudders_L
            0, // 4 twin_rudders_R
            0, // 5 afterburner_nozzles_L
            0, // 6 afterburner_nozzles_R
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.22, // 0 delta_fuselage
            0.76, -0.64, -0.02, // 1 canard_fins_L
            0.76, 0.64, -0.02, // 2 canard_fins_R
            -0.68, -0.52, 0.44, // 3 twin_rudders_L
            -0.68, 0.52, 0.44, // 4 twin_rudders_R
            -0.86, -0.24, 0.02, // 5 afterburner_nozzles_L
            -0.86, 0.24, 0.02, // 6 afterburner_nozzles_R
          ],
        );

  void solveInterceptorPose({
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
  }) {
    resetDeltas();
    final bank = 0.06 * math.sin(visualTime);
    setBoneDelta(bCanardFinsL, 0.0, 0.0, bank);
    setBoneDelta(bCanardFinsR, 0.0, 0.0, -bank);
    setBoneDelta(bTwinRuddersL, 0.0, 0.0, bank * 0.7);
    setBoneDelta(bTwinRuddersR, 0.0, 0.0, -bank * 0.7);

    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: alt,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 7. **`AlvoradaRelicRig` (`ult_solar` — Lança Orbital "Alvorada-Ω" Standalone):**
/// 7-bone levitating orbital spear with 3 coprime gyroscopic rings & central singularity.
class AlvoradaRelicRig extends SolarTopologicalSkeleton {
  static const int bSingularityNexus = 0;
  static const int bAxialShaft = 1;
  static const int bGyroRingInner = 2;
  static const int bGyroRingMid = 3;
  static const int bGyroRingOuter = 4;
  static const int bSpearheadPrism = 5;
  static const int bCounterPommel = 6;

  AlvoradaRelicRig()
      : super(
          boneNames: const <String>[
            'singularity_nexus',
            'axial_shaft',
            'gyro_ring_inner',
            'gyro_ring_mid',
            'gyro_ring_outer',
            'spearhead_prism',
            'counter_pommel',
          ],
          parents: const <int>[
            -1, // 0 singularity_nexus
            0, // 1 axial_shaft
            1, // 2 gyro_ring_inner
            1, // 3 gyro_ring_mid
            1, // 4 gyro_ring_outer
            1, // 5 spearhead_prism
            1, // 6 counter_pommel
          ],
          restOffsets: const <double>[
            0.00, 0.00, 0.54, // 0 singularity_nexus
            0.00, 0.00, 0.00, // 1 axial_shaft
            0.44, 0.00, 0.03, // 2 gyro_ring_inner (front collar)
            0.00, 0.00, 0.00, // 3 gyro_ring_mid (central singularity ring)
            -0.58, 0.00, -0.04, // 4 gyro_ring_outer (rear gyro collar)
            1.44, 0.00, 0.12, // 5 spearhead_prism
            -1.34, 0.00, -0.10, // 6 counter_pommel
          ],
        );

  void solveRelicPose({
    required double cx,
    required double cy,
    required double r,
    required double hoverAlt,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
  }) {
    resetDeltas();
    final pulse = 0.03 * math.sin(visualTime * 2.0);
    setBoneDelta(bSingularityNexus, 0.0, 0.0, pulse);
    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: hoverAlt,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

/// 8. **Architectural Kinetic Rigs (`bas_solar`, `rea_solar`, `str_crystal_solar`, `wep_solar`):**
/// Captures dynamic levitation, 360° orbital focus rings, tripod clamps & twin reactor plumes.
class SolarArchitecturalRigs {
  // `wep_solar` — Obelisco Refrator Hélio-Sentinela
  static final HelioSentinelObeliskRig obelisk = HelioSentinelObeliskRig();

  // `str_crystal_solar` — Cristal Solar Helioprisma
  static final HelioprismCrystalRig crystal = HelioprismCrystalRig();
}

class HelioSentinelObeliskRig extends SolarTopologicalSkeleton {
  static const int bPlinthBase = 0;
  static const int bTaperedObelisk = 1;
  static const int bPyramidionApex = 2;
  static const int bFocusLensEye = 3;
  static const int bOrbitalRing360 = 4;

  HelioSentinelObeliskRig()
      : super(
          boneNames: const <String>[
            'plinth_base',
            'tapered_obelisk',
            'pyramidion_apex',
            'focus_lens_eye',
            'orbital_ring_360',
          ],
          parents: const <int>[-1, 0, 1, 2, 1],
          restOffsets: const <double>[
            0.00, 0.00, 0.00, // 0 plinth_base
            0.00, 0.00, 0.44, // 1 tapered_obelisk
            0.00, 0.00, 1.02, // 2 pyramidion_apex
            0.22, 0.00, -0.14, // 3 focus_lens_eye
            0.00, 0.00, 0.84, // 4 orbital_ring_360
          ],
        );

  void solveObeliskPose({
    required double cx,
    required double cy,
    required double r,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
    double recoilProgress = 0.0,
  }) {
    resetDeltas();
    final rec = SolarDpKinematics.lookupRecoilO1(recoilProgress);
    setBoneDelta(bOrbitalRing360, 0.0, 0.0, 0.03 * math.sin(visualTime));
    setBoneDelta(bFocusLensEye, -0.04 * rec, 0.0, 0.0);
    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: 0.0,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }
}

class HelioprismCrystalRig extends SolarTopologicalSkeleton {
  static const int bTerraveinAnchor = 0;
  static const int bTripodClawA = 1;
  static const int bTripodClawB = 2;
  static const int bTripodClawC = 3;
  static const int bEmitterCollar = 4;
  static const int bLevitatingOctahedron = 5;

  HelioprismCrystalRig()
      : super(
          boneNames: const <String>[
            'terravein_anchor',
            'tripod_claw_A',
            'tripod_claw_B',
            'tripod_claw_C',
            'emitter_collar',
            'levitating_octahedron',
          ],
          parents: const <int>[-1, 0, 0, 0, 0, 4],
          restOffsets: const <double>[
            0.00, 0.00, 0.00, // 0 terravein_anchor
            0.96, 0.00, 0.06, // 1 tripod_claw_A (front)
            -0.48, -0.83, 0.06, // 2 tripod_claw_B (rear-left)
            -0.48, 0.83, 0.06, // 3 tripod_claw_C (rear-right)
            0.00, 0.00, 0.36, // 4 emitter_collar
            0.00, 0.00, 0.82, // 5 levitating_octahedron
          ],
        );

  void solveCrystalPose({
    required double cx,
    required double cy,
    required double r,
    required double visualTime,
  }) {
    resetDeltas();
    final hover = 0.09 * math.sin(visualTime * 2.0);
    setBoneDelta(bLevitatingOctahedron, 0.0, 0.0, hover);
    solveFkTopological(
      cx: cx,
      cy: cy,
      scaleR: r,
      baseAltitudeZ: 0.0,
      cosYaw: 1.0,
      sinYaw: 0.0,
    );
  }
}

/// Shared Zero-GC singleton facade for all `solarHuman` Hierarchical Skeletal Rigs.
class SolarSkeletalRig {
  static final SolarArchonRig archon = SolarArchonRig();
  static final SolarGriffinRig griffin = SolarGriffinRig();
  static final LumenEngineerRig engineer = LumenEngineerRig();
  static final SeraphimRig seraphim = SeraphimRig();
  static final PrismTitanTankRig prismTitan = PrismTitanTankRig();
  static final HeliosInterceptorRig heliosJet = HeliosInterceptorRig();
  static final AlvoradaRelicRig alvoradaRelic = AlvoradaRelicRig();
  static final HelioSentinelObeliskRig obelisk =
      SolarArchitecturalRigs.obelisk;
  static final HelioprismCrystalRig crystal = SolarArchitecturalRigs.crystal;

  static List<SolarTopologicalSkeleton> get allRigs =>
      <SolarTopologicalSkeleton>[
        archon,
        griffin,
        engineer,
        seraphim,
        prismTitan,
        heliosJet,
        alvoradaRelic,
        obelisk,
        crystal,
      ];
}
