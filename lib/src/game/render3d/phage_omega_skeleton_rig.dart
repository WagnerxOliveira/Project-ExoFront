import 'dart:math' as math;
import 'dart:typed_data';

import 'iso_volumetric_primitives.dart';

/// Canonical immutable topological bone-tree descriptor (`parentIndex[b] < b`)
/// for a Phage-Omega (`FactionId.phageVirus`) articulated 3D entity.
class PhageRigDescriptor {
  final String rigId;
  final int boneCount;
  final Int32List parentIndex;
  final List<String> boneNames;
  final Float64List restDx;
  final Float64List restDy;
  final Float64List restDz;

  PhageRigDescriptor({
    required this.rigId,
    required List<int> parents,
    required List<String> names,
    required List<double> dx,
    required List<double> dy,
    required List<double> dz,
  })  : assert(parents.isNotEmpty),
        assert(parents.length == names.length),
        assert(parents.length == dx.length),
        assert(parents.length == dy.length),
        assert(parents.length == dz.length),
        boneCount = parents.length,
        parentIndex = Int32List.fromList(parents),
        boneNames = List<String>.unmodifiable(names),
        restDx = Float64List.fromList(dx),
        restDy = Float64List.fromList(dy),
        restDz = Float64List.fromList(dz) {
    assert(parentIndex[0] == -1, 'Root bone 0 of $rigId must have parent -1.');
    for (var b = 1; b < boneCount; b++) {
      final p = parentIndex[b];
      assert(
        p >= 0 && p < b,
        'Topological DAG/tree invariant violated in $rigId at bone $b (parent=$p).',
      );
    }
  }

  /// Verifies strict topological ordering (`parentIndex[0] == -1` and `0 <= parentIndex[b] < b`).
  bool get isTopologicallyOrdered {
    if (boneCount <= 0 || parentIndex[0] != -1) return false;
    for (var b = 1; b < boneCount; b++) {
      final p = parentIndex[b];
      if (p < 0 || p >= b) return false;
    }
    return true;
  }
}

/// Articulated Skeletal Rig (`Rig3D`) & Dynamic Programming `O(1)` / `O(B)`
/// Zero-GC Kinematic Engine for **Nyx-Phage** (`hero_virus`) and all 10 troops,
/// structures, crystal, and supreme weapon of **Enxame Consciente Phage-Omega**.
///
/// Architectural Guarantees:
/// 1. **Precomputed Periodic Harmonic & Gait LUTs (`N = 256`, `O(1)` Lookup):**
///    All periodic biomechanical curves (`[0, 2π)`) are tabulated once in fixed
///    `Float64List` arrays, including DP-propagated multi-segment tentacle waves
///    (`whipWave[seg * 256 + q]`), bipedal contrapposto gait, double-helix waves,
///    hexapod tripod gait, digitigrade predator stride, and hydraulic recoil.
/// 2. **Bottom-Up Topological Forward Kinematics (`O(B)` Without Recursion):**
///    Every skeleton satisfies `parentIndex[b] < b`. A single forward pass fills
///    the DP memoization tables (`modelX/Y/Z`, `screenX/Y`, `depthWy`), computing
///    shared ancestor hubs (`Pelvis`, `Spine`, `Thorax`, `Collar`, `SaddleNode`,
///    `TurretHub`) exactly once and reusing them across all child limb chains.
/// 3. **52-Bit Pose-Space Display-List Memoization (`O(1)` Best Case):**
///    Quantized skeletal phases integrate directly into `Iso3D.packModelKey`
///    (`_modelPictureCache`) so identical quantized poses replay in `1` native
///    `canvas.drawPicture` call.
class PhageOmegaSkeletonRig {
  PhageOmegaSkeletonRig._();

  static const int lutSize = 256;
  static const int lutMask = 255;
  static const int tentacleSegments = 4;
  static const double twoPi = 2.0 * math.pi;
  static const double invTwoPi256 = lutSize / twoPi;

  // Maximum bone count across all Phage-Omega skeletons (pre-allocated Zero-GC scratch).
  static const int maxBones = 48;

  // ---------------------------------------------------------------------------
  // 1. Precomputed Periodic Harmonic & Gait LUTs (`Float64List`, N = 256)
  // ---------------------------------------------------------------------------

  /// Bipedal contrapposto vertical foot lift (`>= 0` in swing, `0` in stance).
  static final Float64List swingLift = _buildSwingLiftLut();

  /// Bipedal anteroposterior thigh/foot excursion (`[-1, +1]`).
  static final Float64List strideForward = _buildStrideForwardLut();

  /// Bipedal anatomical knee flexion (`[0, 1]`, peaking at initial swing + loading).
  static final Float64List kneeFlex = _buildKneeFlexLut();

  /// Double-frequency vertical pelvis center-of-mass oscillation (`cos(2θ)`).
  static final Float64List pelvisBob = _buildPelvisBobLut();

  /// Contrapposto upper-torso counter-rotation against pelvis (`-sin(θ)`).
  static final Float64List torsoCounterTwist = _buildTorsoTwistLut();

  /// DP-memoized 4-segment traveling S-wave (`Float64List(4 * 256)`) for dorsal tentacles.
  static final Float64List whipWave = _buildWhipWaveDpLut();

  /// Fundamental sine & cosine tables for counter-rotating quantum double helices.
  static final Float64List helixSin = _buildHelixSinLut();
  static final Float64List helixCos = _buildHelixCosLut();

  /// Multi-harmonic membranous dorsal/pectoral bio-fin undulation (`mnt_virus`).
  static final Float64List finFlutter = _buildFinFlutterLut();

  /// Alternating hexapod tripod foot lift & horizontal reach (`bld_virus`).
  static final Float64List tripodLift = _buildTripodLiftLut();
  static final Float64List tripodReach = _buildTripodReachLut();

  /// Asymmetric rapid-inject / slow-aspirate hypodermic syringe plunger curve (`bld_virus`).
  static final Float64List plungerStroke = _buildPlungerStrokeLut();

  /// Digitigrade predator stride, hock elevation, mantis scythe slash & dorsal sac pulse (`mon_virus`).
  static final Float64List digitigradeStride = _buildDigitigradeStrideLut();
  static final Float64List digitigradeHockLift = _buildDigitigradeHockLut();
  static final Float64List scytheSlash = _buildScytheSlashLut();
  static final Float64List sacPulse = _buildSacPulseLut();

  /// Caterpillar track suspension, twin-vat rising bubble convection & barrel/ampoule recoil (`mac_virus`, `wep_virus`).
  static final Float64List trackSuspension = _buildTrackSuspensionLut();
  static final Float64List vatBubbleRise = _buildVatBubbleRiseLut();
  static final Float64List recoilKick = _buildRecoilKickLut();

  static Float64List _buildSwingLiftLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      final s = math.sin(th);
      out[q] = s > 0.0 ? math.pow(s, 1.25).toDouble() : 0.0;
    }
    return out;
  }

  static Float64List _buildStrideForwardLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = math.cos(th) - 0.16 * math.sin(2.0 * th);
    }
    return out;
  }

  static Float64List _buildKneeFlexLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      final swing = math.max(0.0, math.sin(th + 0.36));
      final load = 0.22 * math.max(0.0, -math.sin(th));
      out[q] = (swing + load).clamp(0.0, 1.0);
    }
    return out;
  }

  static Float64List _buildPelvisBobLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = math.cos(2.0 * th);
    }
    return out;
  }

  static Float64List _buildTorsoTwistLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = -math.sin(th);
    }
    return out;
  }

  /// Dynamic Programming bottom-up recurrence across `seg = 0..3`:
  /// `whipWave[0, q] = sin(θ_q)`
  /// `whipWave[seg, q] = 1.16 * whipWave[seg - 1, (q - lag) & 255] + 0.24 * sin(2θ_q - seg * 0.95)`
  static Float64List _buildWhipWaveDpLut() {
    final out = Float64List(tentacleSegments * lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = math.sin(th);
    }
    const phaseLagSlots = 44; // ~61.9° traveling wave delay per segment
    for (var seg = 1; seg < tentacleSegments; seg++) {
      final prevBase = (seg - 1) * lutSize;
      final curBase = seg * lutSize;
      for (var q = 0; q < lutSize; q++) {
        final th = (q / lutSize) * twoPi;
        final delayedParent = out[prevBase + ((q - phaseLagSlots) & lutMask)];
        out[curBase + q] =
            delayedParent * 1.14 + 0.22 * math.sin(2.0 * th - seg * 0.92);
      }
    }
    return out;
  }

  static Float64List _buildHelixSinLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      out[q] = math.sin((q / lutSize) * twoPi);
    }
    return out;
  }

  static Float64List _buildHelixCosLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      out[q] = math.cos((q / lutSize) * twoPi);
    }
    return out;
  }

  static Float64List _buildFinFlutterLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = math.sin(th) + 0.30 * math.sin(2.0 * th - 0.65);
    }
    return out;
  }

  static Float64List _buildTripodLiftLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      // First half [0..127] = swing arch; second half [128..255] = grounded stance
      if (q < 128) {
        final u = q / 128.0;
        out[q] = math.sin(u * math.pi);
      } else {
        out[q] = 0.0;
      }
    }
    return out;
  }

  static Float64List _buildTripodReachLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = -math.cos(th);
    }
    return out;
  }

  static Float64List _buildPlungerStrokeLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final u = q / lutSize;
      // Smooth periodic injection pulse peaking at u = 0.30 and returning smoothly to 0 at u = 0, 1
      final th = u * twoPi;
      out[q] = 0.50 - 0.50 * math.cos(th) + 0.18 * math.sin(2.0 * th);
    }
    return out;
  }

  static Float64List _buildDigitigradeStrideLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = math.sin(th) + 0.20 * math.sin(2.0 * th + 0.4);
    }
    return out;
  }

  static Float64List _buildDigitigradeHockLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = 0.50 + 0.50 * math.max(-0.35, math.cos(th - 0.45));
    }
    return out;
  }

  static Float64List _buildScytheSlashLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = math.sin(th) - 0.28 * math.sin(2.0 * th);
    }
    return out;
  }

  static Float64List _buildSacPulseLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = 0.86 + 0.14 * (0.65 * math.sin(th) + 0.35 * math.sin(2.0 * th));
    }
    return out;
  }

  static Float64List _buildTrackSuspensionLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      out[q] = 0.65 * math.sin(2.0 * th) + 0.35 * math.cos(3.0 * th);
    }
    return out;
  }

  static Float64List _buildVatBubbleRiseLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      // Continuous periodic [0, 1] convection wave
      out[q] = 0.50 - 0.50 * math.cos(th);
    }
    return out;
  }

  static Float64List _buildRecoilKickLut() {
    final out = Float64List(lutSize);
    for (var q = 0; q < lutSize; q++) {
      final th = (q / lutSize) * twoPi;
      // Sharp recoil impulse near θ = π/4 with smooth hydraulic return
      final impulse = math.max(0.0, math.sin(th));
      out[q] = impulse * impulse * impulse;
    }
    return out;
  }

  // ---------------------------------------------------------------------------
  // 2. Constant-Time `O(1)` Periodic Lookup & Linear Interpolation (Zero-GC)
  // ---------------------------------------------------------------------------

  /// Maps any angle `radians` (`-∞..+∞`) to `{0..255}` in `O(1)` time.
  static int phaseIndex(double radians) =>
      (radians * invTwoPi256).floor() & lutMask;

  /// Smoothly samples any `256`-entry periodic LUT in `O(1)` with exact
  /// $C^0$ periodic wraparound at `0` and `2π` and zero heap allocations.
  static double sampleLut(Float64List lut, double radians) {
    final scaled = radians * invTwoPi256;
    final fl = scaled.floorToDouble();
    final frac = scaled - fl;
    final i0 = fl.toInt() & lutMask;
    final i1 = (i0 + 1) & lutMask;
    final v0 = lut[i0];
    return v0 + (lut[i1] - v0) * frac;
  }

  /// Samples the DP-precomputed traveling S-wave for dorsal/aberration tentacle
  /// segment `seg` (`0..3`) at `radians` in `O(1)` time and zero allocations.
  static double sampleWhipWave(int seg, double radians) {
    final clampedSeg = seg < 0
        ? 0
        : (seg >= tentacleSegments ? tentacleSegments - 1 : seg);
    final base = clampedSeg << 8;
    final scaled = radians * invTwoPi256;
    final fl = scaled.floorToDouble();
    final frac = scaled - fl;
    final i0 = fl.toInt() & lutMask;
    final i1 = (i0 + 1) & lutMask;
    final v0 = whipWave[base | i0];
    return v0 + (whipWave[base | i1] - v0) * frac;
  }

  // ---------------------------------------------------------------------------
  // 3. Canonical Topological Skeleton Descriptors (`parentIndex[b] < b`)
  // ---------------------------------------------------------------------------

  /// Humanoid + 4×4-bone Dorsal Tentacles + Weapon Rig for **Nyx-Phage** (`hero_virus`).
  /// Bone indices:
  /// - `0`: Pelvis (Root)
  /// - `1`: Spine -> `2`: Thorax -> `3`: NeckCollar -> `4`: Head -> `5`: OmegaHalo
  /// - `6..8`: Left Leg (`HipL -> KneeL -> BootL`)
  /// - `9..11`: Right Leg (`HipR -> KneeR -> BootR`)
  /// - `12..14`: Left Arm (`ShoulderL -> ElbowL -> HandL`)
  /// - `15..17`: Right Arm (`ShoulderR -> ElbowR -> HandR`)
  /// - `18..21`: Dorsal Tentacle 0 (Upper-Left, 4 bones)
  /// - `22..25`: Dorsal Tentacle 1 (Lower-Left, 4 bones)
  /// - `26..29`: Dorsal Tentacle 2 (Upper-Right, 4 bones)
  /// - `30..33`: Dorsal Tentacle 3 (Lower-Right, 4 bones)
  /// - `34..36`: Supreme Scythe Chain (`ScytheButt`, `ScytheHub`, `ScytheApex`)
  static final PhageRigDescriptor nyxSovereignRig = PhageRigDescriptor(
    rigId: 'hero_virus_sovereign',
    parents: const <int>[
      -1, // 0: Pelvis
      0, // 1: Spine
      1, // 2: Thorax
      2, // 3: NeckCollar
      3, // 4: Head
      4, // 5: OmegaHalo
      0, 6, 7, // 6..8: Left Leg
      0, 9, 10, // 9..11: Right Leg
      2, 12, 13, // 12..14: Left Arm
      2, 15, 16, // 15..17: Right Arm
      2, 18, 19, 20, // 18..21: Tentacle UL
      1, 22, 23, 24, // 22..25: Tentacle LL
      2, 26, 27, 28, // 26..29: Tentacle UR
      1, 30, 31, 32, // 30..33: Tentacle LR
      17, 34, 35, // 34..36: Scythe chain rooted on HandR
    ],
    names: const <String>[
      'Pelvis',
      'Spine',
      'Thorax',
      'NeckCollar',
      'Head',
      'OmegaHalo',
      'HipL',
      'KneeL',
      'BootL',
      'HipR',
      'KneeR',
      'BootR',
      'ShoulderL',
      'ElbowL',
      'HandL',
      'ShoulderR',
      'ElbowR',
      'HandR',
      'TentUL0',
      'TentUL1',
      'TentUL2',
      'TentUL3',
      'TentLL0',
      'TentLL1',
      'TentLL2',
      'TentLL3',
      'TentUR0',
      'TentUR1',
      'TentUR2',
      'TentUR3',
      'TentLR0',
      'TentLR1',
      'TentLR2',
      'TentLR3',
      'ScytheButt',
      'ScytheHub',
      'ScytheApex',
    ],
    dx: const <double>[
      0.00, 0.02, 0.03, 0.02, 0.03, -0.18,
      0.00, 0.08, -0.04,
      0.00, 0.08, -0.04,
      0.02, 0.14, 0.24,
      0.02, 0.14, 0.24,
      -0.22, -0.22, -0.10, 0.16,
      -0.20, -0.24, -0.08, 0.18,
      -0.22, -0.22, -0.10, 0.16,
      -0.20, -0.24, -0.08, 0.18,
      -0.96, 1.54, 0.56,
    ],
    dy: const <double>[
      0.00, 0.00, 0.00, 0.00, 0.00, 0.00,
      -0.24, -0.04, 0.02,
      0.24, 0.04, -0.02,
      -0.54, -0.14, -0.04,
      0.54, 0.14, 0.04,
      -0.24, -0.44, -0.36, -0.14,
      -0.28, -0.48, -0.38, -0.10,
      0.24, 0.44, 0.36, 0.14,
      0.28, 0.48, 0.38, 0.10,
      -1.20, 1.38, -0.18,
    ],
    dz: const <double>[
      0.56, 0.22, 0.34, 0.22, 0.10, 0.26,
      -0.06, -0.26, -0.24,
      -0.06, -0.26, -0.24,
      0.22, -0.26, -0.22,
      0.22, -0.26, -0.22,
      0.16, 0.24, 0.16, -0.08,
      0.04, 0.08, -0.12, -0.18,
      0.16, 0.24, 0.16, -0.08,
      0.04, 0.08, -0.12, -0.18,
      0.48, -0.58, 0.16,
    ],
  );

  /// 13-bone Double-Helix Serpent Rig for `mnt_virus` (*Serpente Quântica Helicoide*).
  static final PhageRigDescriptor serpentHelixRig = PhageRigDescriptor(
    rigId: 'mnt_virus_serpent',
    parents: const <int>[
      -1, // 0: SaddleCoil1
      0, // 1: NeckCoil0
      1, // 2: ViperSkull
      2, // 3: LowerJawFang
      1, // 4: PectoralFinL
      1, // 5: PectoralFinR
      0, // 6: MidCoil2
      6, // 7: MidCoil3
      7, // 8: RearCoil4
      8, // 9: TailCoil5
      9, // 10: CyberStinger
    ],
    names: const <String>[
      'SaddleCoil1',
      'NeckCoil0',
      'ViperSkull',
      'LowerJawFang',
      'PectoralFinL',
      'PectoralFinR',
      'MidCoil2',
      'MidCoil3',
      'RearCoil4',
      'TailCoil5',
      'CyberStinger',
    ],
    dx: const <double>[
      0.26, 0.48, 0.42, 0.34, -0.12, -0.12, -0.38, -0.38, -0.36, -0.34, -0.32,
    ],
    dy: const <double>[
      0.00, 0.00, 0.00, 0.00, -0.96, 0.96, 0.00, 0.00, 0.00, 0.00, 0.00,
    ],
    dz: const <double>[
      0.26, 0.06, -0.08, -0.14, -0.06, -0.06, -0.03, -0.04, -0.04, -0.04, -0.06,
    ],
  );

  /// 23-bone T4 Bacteriophage Rig for `bld_virus` (*Vetor Replicante Cápside-Alfa*).
  static final PhageRigDescriptor bacteriophageRig = PhageRigDescriptor(
    rigId: 'bld_virus_bacteriophage',
    parents: const <int>[
      -1, // 0: BasalPlate
      0, // 1: ContractileSheath
      1, // 2: CervicalCollar
      2, // 3: IcosahedralCapsid
      0, // 4: SyringeBarrel
      4, // 5: SyringeNeedle
      0, 6, 7, // 6..8: Leg 0 (Coxa -> HighKnee -> Foot)
      0, 9, 10, // 9..11: Leg 1
      0, 12, 13, // 12..14: Leg 2
      0, 15, 16, // 15..17: Leg 3
      0, 18, 19, // 18..20: Leg 4
      0, 21, 22, // 21..23: Leg 5
    ],
    names: const <String>[
      'BasalPlate',
      'ContractileSheath',
      'CervicalCollar',
      'IcosahedralCapsid',
      'SyringeBarrel',
      'SyringeNeedle',
      'Leg0Coxa',
      'Leg0Knee',
      'Leg0Tip',
      'Leg1Coxa',
      'Leg1Knee',
      'Leg1Tip',
      'Leg2Coxa',
      'Leg2Knee',
      'Leg2Tip',
      'Leg3Coxa',
      'Leg3Knee',
      'Leg3Tip',
      'Leg4Coxa',
      'Leg4Knee',
      'Leg4Tip',
      'Leg5Coxa',
      'Leg5Knee',
      'Leg5Tip',
    ],
    dx: List<double>.filled(24, 0.0),
    dy: List<double>.filled(24, 0.0),
    dz: const <double>[
      0.28, 0.24, 0.22, 0.36, -0.08, -0.14,
      0.02, 0.30, -0.60,
      0.02, 0.30, -0.60,
      0.02, 0.30, -0.60,
      0.02, 0.30, -0.60,
      0.02, 0.30, -0.60,
      0.02, 0.30, -0.60,
    ],
  );

  /// 20-bone Bipedal Xenomorphic Predator Rig for `mon_virus` (*Aberração Polimórfica Phage-X*).
  static final PhageRigDescriptor aberrationPredatorRig = PhageRigDescriptor(
    rigId: 'mon_virus_aberration',
    parents: const <int>[
      -1, // 0: PelvisHub
      0, // 1: HunchedThorax
      1, // 2: XenoSkull
      0, 3, 4, // 3..5: Digitigrade Leg L (`Hip -> Hock -> Talons`)
      0, 6, 7, // 6..8: Digitigrade Leg R
      1, 9, 10, // 9..11: Mantis Scythe Arm L (`Shoulder -> Elbow -> ScytheTip`)
      1, 12, 13, // 12..14: Mantis Scythe Arm R
      1, 1, 1, // 15..17: 3 Bioluminescent Dorsal Sacs
      1, 1, // 18..19: Dorsal Tentacle Clusters L/R
    ],
    names: const <String>[
      'PelvisHub',
      'HunchedThorax',
      'XenoSkull',
      'LegLHip',
      'LegLHock',
      'LegLTalons',
      'LegRHip',
      'LegRHock',
      'LegRTalons',
      'ArmLShoulder',
      'ArmLElbow',
      'ArmLScytheTip',
      'ArmRShoulder',
      'ArmRElbow',
      'ArmRScytheTip',
      'BioSacUL',
      'BioSacUR',
      'BioSacFlank',
      'DorsalTentaclesL',
      'DorsalTentaclesR',
    ],
    dx: const <double>[
      -0.12, 0.24, 0.44,
      -0.04, -0.18, 0.28,
      -0.04, -0.18, 0.28,
      0.16, 0.34, 0.56,
      0.16, 0.34, 0.56,
      -0.16, -0.16, -0.28,
      -0.30, -0.30,
    ],
    dy: const <double>[
      0.00, 0.00, 0.00,
      -0.34, -0.08, -0.04,
      0.34, 0.08, 0.04,
      -0.46, -0.24, 0.12,
      0.46, 0.24, -0.12,
      -0.42, 0.42, 0.64,
      -0.38, 0.38,
    ],
    dz: const <double>[
      0.44, 0.28, -0.04,
      -0.04, -0.18, -0.22,
      -0.04, -0.18, -0.22,
      0.02, -0.18, -0.28,
      0.02, -0.18, -0.28,
      0.38, 0.38, 0.14,
      0.24, 0.24,
    ],
  );

  /// 10-bone Siege Tank Rig (`mac_virus`) separating Hull (`yaw`) and Turret (`turretYaw`).
  static final PhageRigDescriptor chemicalTankRig = PhageRigDescriptor(
    rigId: 'mac_virus_tank',
    parents: const <int>[
      -1, // 0: HullRoot
      0, // 1: TrackL
      0, // 2: TrackR
      0, // 3: PlasmaVatL
      0, // 4: PlasmaVatR
      0, // 5: TurretHub (`turretYaw` subtree root)
      5, // 6: CheekPodL
      6, // 7: CannonBarrelL
      5, // 8: CheekPodR
      8, // 9: CannonBarrelR
    ],
    names: const <String>[
      'HullRoot',
      'TrackL',
      'TrackR',
      'PlasmaVatL',
      'PlasmaVatR',
      'TurretHub',
      'CheekPodL',
      'CannonBarrelL',
      'CheekPodR',
      'CannonBarrelR',
    ],
    dx: const <double>[
      0.00, 0.00, 0.00, -0.58, -0.58, 0.12, 0.08, 1.18, 0.08, 1.18,
    ],
    dy: const <double>[
      0.00, -0.76, 0.76, -0.38, 0.38, 0.00, -0.34, 0.00, 0.34, 0.00,
    ],
    dz: const <double>[
      0.22, -0.10, -0.10, 0.44, 0.44, 0.46, 0.14, 0.02, 0.14, 0.02,
    ],
  );

  /// 9-bone Stealth Delta Aircraft Rig (`air_virus` — *Dispersor Aéreo Nuvem-Negra*).
  static final PhageRigDescriptor stealthDisperserRig = PhageRigDescriptor(
    rigId: 'air_virus_disperser',
    parents: const <int>[
      -1, // 0: FuselageSpine
      0, // 1: StealthNoseCanopy
      0, // 2: DeltaWingL
      2, // 3: AerosolPodL
      0, // 4: DeltaWingR
      4, // 5: AerosolPodR
      0, // 6: CantedTailFinL
      0, // 7: CantedTailFinR
      0, // 8: TwinAfterburners
    ],
    names: const <String>[
      'FuselageSpine',
      'StealthNoseCanopy',
      'DeltaWingL',
      'AerosolPodL',
      'DeltaWingR',
      'AerosolPodR',
      'CantedTailFinL',
      'CantedTailFinR',
      'TwinAfterburners',
    ],
    dx: const <double>[
      0.00, 0.96, -0.12, 0.38, -0.12, 0.38, -0.58, -0.58, -0.92,
    ],
    dy: const <double>[
      0.00, 0.00, -0.88, 0.10, 0.88, -0.10, -0.28, 0.28, 0.00,
    ],
    dz: const <double>[
      0.22, -0.02, -0.04, -0.10, -0.04, -0.10, 0.38, 0.38, 0.02,
    ],
  );

  /// 9-bone Injector Turret Rig (`wep_virus` — *Torre Injetora de Nanovírus*).
  static final PhageRigDescriptor injectorTurretRig = PhageRigDescriptor(
    rigId: 'wep_virus_turret',
    parents: const <int>[
      -1, // 0: BunkerPlinth
      0, // 1: TaperedPylon
      1, // 2: RotatingHexHead
      2, 2, 2, 2, 2, 2, // 3..8: 6 Radial Syringe Ampoules
    ],
    names: const <String>[
      'BunkerPlinth',
      'TaperedPylon',
      'RotatingHexHead',
      'Syringe0',
      'Syringe1',
      'Syringe2',
      'Syringe3',
      'Syringe4',
      'Syringe5',
    ],
    dx: const <double>[
      0.00, 0.00, 0.00, 0.82, 0.41, -0.41, -0.82, -0.41, 0.41,
    ],
    dy: const <double>[
      0.00, 0.00, 0.00, 0.00, 0.71, 0.71, 0.00, -0.71, -0.71,
    ],
    dz: const <double>[
      0.00, 0.42, 0.56, 0.06, 0.06, 0.06, 0.06, 0.06, 0.06,
    ],
  );

  /// Complete registry of topological skeletons for automated verification & docs.
  static final List<PhageRigDescriptor> allDescriptors =
      List<PhageRigDescriptor>.unmodifiable(<PhageRigDescriptor>[
    nyxSovereignRig,
    serpentHelixRig,
    bacteriophageRig,
    aberrationPredatorRig,
    chemicalTankRig,
    stealthDisperserRig,
    injectorTurretRig,
  ]);

  // ---------------------------------------------------------------------------
  // 4. Zero-GC Bottom-Up Dynamic Programming FK Tables (`O(B)` Single Pass)
  // ---------------------------------------------------------------------------

  static final Float64List localDx = Float64List(maxBones);
  static final Float64List localDy = Float64List(maxBones);
  static final Float64List localDz = Float64List(maxBones);

  /// Memoized 3D model-space coordinates (`world = parent + local`) in pixels.
  static final Float64List modelX = Float64List(maxBones);
  static final Float64List modelY = Float64List(maxBones);
  static final Float64List modelZ = Float64List(maxBones);

  /// Memoized projected 2D isometric screen coordinates `(screenX, screenY)`.
  static final Float64List screenX = Float64List(maxBones);
  static final Float64List screenY = Float64List(maxBones);

  /// Memoized camera-space Painter depth (`wy = mx * sin(yaw) + my * cos(yaw)`).
  static final Float64List depthWy = Float64List(maxBones);

  // Zero-GC scratch buffers for sorting sub-parts / limbs in `360°`
  static final Int32List sortIdx = Int32List(16);
  static final Float64List sortDepth = Float64List(16);

  /// Initializes `localDx/Dy/Dz` from `rig`'s normalized rest pose scaled by `radius`.
  static void loadRestPose(PhageRigDescriptor rig, double radius) {
    final n = rig.boneCount;
    final rDx = rig.restDx;
    final rDy = rig.restDy;
    final rDz = rig.restDz;
    for (var b = 0; b < n; b++) {
      localDx[b] = rDx[b] * radius;
      localDy[b] = rDy[b] * radius;
      localDz[b] = rDz[b] * radius;
    }
  }

  /// Solves Forward Kinematics for `rig` in strict topological order (`O(B)`),
  /// memoizing `modelX/Y/Z`, `screenX/Y`, and `depthWy` without recursion or heap allocation.
  ///
  /// When [turretSubtreeStart] is `>= 0`, bones `>= turretSubtreeStart` are rotated by
  /// `(cosTurret, sinTurret)` around their root hub while chassis bones use `(cosYaw, sinYaw)`.
  static void solveForwardKinematicsDp(
    PhageRigDescriptor rig, {
    required double cx,
    required double cy,
    required double baseAltitudeZ,
    required double cosYaw,
    required double sinYaw,
    int turretSubtreeStart = -1,
    double cosTurret = 1.0,
    double sinTurret = 0.0,
  }) {
    final n = rig.boneCount;
    final parents = rig.parentIndex;
    for (var b = 0; b < n; b++) {
      final p = parents[b];
      final double mx;
      final double my;
      final double mz;
      if (p < 0) {
        mx = localDx[b];
        my = localDy[b];
        mz = baseAltitudeZ + localDz[b];
      } else {
        mx = modelX[p] + localDx[b];
        my = modelY[p] + localDy[b];
        mz = modelZ[p] + localDz[b];
      }
      modelX[b] = mx;
      modelY[b] = my;
      modelZ[b] = mz;

      final useTurret = turretSubtreeStart >= 0 && b >= turretSubtreeStart;
      final c = useTurret ? cosTurret : cosYaw;
      final s = useTurret ? sinTurret : sinYaw;
      final wx = mx * c - my * s;
      final wy = mx * s + my * c;
      depthWy[b] = wy;
      screenX[b] = cx + wx;
      screenY[b] = cy + wy * Iso3D.tiltY - mz * Iso3D.zScale;
    }
  }

  /// Solves the complete **Nyx-Phage** (`hero_virus`) articulated pose in `O(B)` DP time
  /// across all 3 morphological states (`Solo`, `Montado`, `Supremo`).
  static void solveNyxSovereignPoseDp({
    required double cx,
    required double cy,
    required double r,
    required double baseAltitudeZ,
    required double cosYaw,
    required double sinYaw,
    required double visualTime,
    required double walkPhase,
    required bool isMoving,
    required bool mounted,
    required bool hasUlt,
  }) {
    loadRestPose(nyxSovereignRig, r);

    final moveAmp = isMoving && !mounted ? 1.0 : 0.22;
    final bob = mounted
        ? sampleLut(helixSin, visualTime) * r * 0.05
        : sampleLut(pelvisBob, walkPhase) * r * 0.045 * moveAmp;
    final twist = sampleLut(torsoCounterTwist, walkPhase) * r * 0.05 * moveAmp;

    // Root 0: Pelvis
    localDz[0] = (mounted ? 0.34 : 0.54) * r + bob;

    // 1..5: Spine, Thorax, NeckCollar, Head, OmegaHalo
    localDx[2] = 0.04 * r + twist * 0.25;
    localDz[5] = (hasUlt ? 0.28 : 0.22) * r;

    if (mounted) {
      // Mounted astride Serpente Quântica Helicoide: flexed knees gripping cervical flanks
      localDx[6] = -0.02 * r;
      localDy[6] = -0.26 * r;
      localDz[6] = -0.04 * r;
      localDx[7] = 0.22 * r;
      localDy[7] = -0.18 * r;
      localDz[7] = -0.16 * r;
      localDx[8] = -0.12 * r;
      localDy[8] = -0.02 * r;
      localDz[8] = -0.22 * r;

      localDx[9] = -0.02 * r;
      localDy[9] = 0.26 * r;
      localDz[9] = -0.04 * r;
      localDx[10] = 0.22 * r;
      localDy[10] = 0.18 * r;
      localDz[10] = -0.16 * r;
      localDx[11] = -0.12 * r;
      localDy[11] = 0.02 * r;
      localDz[11] = -0.22 * r;
    } else {
      // Bipedal contrapposto stride (`LegL` at `walkPhase`, `LegR` at `walkPhase + π`)
      final strideL = sampleLut(strideForward, walkPhase) * moveAmp;
      final liftL = sampleLut(swingLift, walkPhase) * moveAmp;
      final flexL = sampleLut(kneeFlex, walkPhase) * moveAmp;

      final phR = walkPhase + math.pi;
      final strideR = sampleLut(strideForward, phR) * moveAmp;
      final liftR = sampleLut(swingLift, phR) * moveAmp;
      final flexR = sampleLut(kneeFlex, phR) * moveAmp;

      // Left Leg (`6: HipL -> 7: KneeL -> 8: BootL`)
      localDx[7] = (0.10 + strideL * 0.18 + flexL * 0.08) * r;
      localDy[7] = -0.04 * r;
      localDz[7] = (-0.25 + liftL * 0.10) * r;
      localDx[8] = (-0.06 + strideL * 0.14 - flexL * 0.12) * r;
      localDy[8] = 0.02 * r;
      localDz[8] = (-0.23 + liftL * 0.08) * r;

      // Right Leg (`9: HipR -> 10: KneeR -> 11: BootR`)
      localDx[10] = (0.10 + strideR * 0.18 + flexR * 0.08) * r;
      localDy[10] = 0.04 * r;
      localDz[10] = (-0.25 + liftR * 0.10) * r;
      localDx[11] = (-0.06 + strideR * 0.14 - flexR * 0.12) * r;
      localDy[11] = -0.02 * r;
      localDz[11] = (-0.23 + liftR * 0.08) * r;
    }

    // 12..17: Articulated Arms (Two-handed diagonal scythe grip when `hasUlt`, contrapposto swing otherwise)
    if (hasUlt) {
      final breath = sampleLut(helixSin, visualTime) * 0.04 * r;
      // Left arm reaches forward-down-left onto the diagonal double-helix shaft
      localDx[12] = 0.04 * r;
      localDy[12] = -0.48 * r;
      localDz[12] = 0.22 * r;
      localDx[13] = 0.22 * r;
      localDy[13] = 0.02 * r;
      localDz[13] = -0.24 * r;
      localDx[14] = 0.28 * r;
      localDy[14] = 0.20 * r;
      localDz[14] = -0.18 * r + breath;

      // Right arm grips upper-rear-right section of the diagonal shaft
      localDx[15] = -0.02 * r;
      localDy[15] = 0.48 * r;
      localDz[15] = 0.22 * r;
      localDx[16] = 0.10 * r;
      localDy[16] = 0.12 * r;
      localDz[16] = -0.24 * r;
      localDx[17] = 0.16 * r;
      localDy[17] = -0.08 * r;
      localDz[17] = -0.18 * r + breath;

      // 34..36: Diagonal Molecular Scythe (`Butt` upper-rear-right -> `Hub` lower-front-left -> `Apex`)
      // Fitted strictly inside `108x108` turntable bounds (`|wx| <= 2.15r`) across 360°!
      localDx[34] = -0.78 * r;
      localDy[34] = 0.62 * r;
      localDz[34] = 0.46 * r;

      localDx[35] = 1.68 * r;
      localDy[35] = -1.28 * r;
      localDz[35] = -0.66 * r;

      localDx[36] = 0.46 * r;
      localDy[36] = -0.24 * r;
      localDz[36] = 0.34 * r;
    } else {
      final armSwing = sampleLut(strideForward, walkPhase) * 0.14 * moveAmp * r;
      final hoverPulse = sampleLut(helixSin, visualTime * 2.0) * 0.04 * r;
      localDx[13] = 0.14 * r - armSwing * 0.5;
      localDy[13] = -0.15 * r;
      localDz[13] = -0.25 * r;
      localDx[14] = 0.22 * r - armSwing * 0.6;
      localDy[14] = -0.08 * r;
      localDz[14] = -0.18 * r + hoverPulse;

      localDx[16] = 0.14 * r + armSwing * 0.5;
      localDy[16] = 0.15 * r;
      localDz[16] = -0.25 * r;
      localDx[17] = 0.22 * r + armSwing * 0.6;
      localDy[17] = 0.08 * r;
      localDz[17] = -0.18 * r - hoverPulse;
    }

    // 18..33: 4 Dorsal S-Curved Tentacles (4 segments each, driven by `whipWave` DP LUT!)
    final spanScale = hasUlt ? 1.08 : (mounted ? 0.94 : 1.0);
    for (var tIdx = 0; tIdx < 4; tIdx++) {
      final side = tIdx < 2 ? -1.0 : 1.0;
      final isUpper = (tIdx & 1) == 0;
      final b0 = 18 + tIdx * 4;
      final basePhase = visualTime * 2.0 + tIdx * 1.35;

      final w0 = sampleWhipWave(0, basePhase);
      final w1 = sampleWhipWave(1, basePhase);
      final w2 = sampleWhipWave(2, basePhase);
      final w3 = sampleWhipWave(3, basePhase);

      // Segment 0: Dorsal root emerging backward-outward
      localDx[b0] = -0.20 * r;
      localDy[b0] = side * (isUpper ? 0.22 : 0.26) * r;
      localDz[b0] = (isUpper ? 0.18 : 0.02) * r;

      // Segment 1: Sweeping outward S-arch
      localDx[b0 + 1] = (-0.18 + w0 * 0.06) * r;
      localDy[b0 + 1] = side * (0.42 * spanScale + w1 * 0.06) * r;
      localDz[b0 + 1] = (isUpper ? 0.28 : -0.04) * r + w0 * 0.05 * r;

      // Segment 2: Wide outer curve
      localDx[b0 + 2] = (0.04 + w2 * 0.08) * r;
      localDy[b0 + 2] = side * (0.38 * spanScale + w2 * 0.07) * r;
      localDz[b0 + 2] = (isUpper ? 0.14 : -0.20) * r + w1 * 0.06 * r;

      // Segment 3: Bioluminescent curled magenta tip
      localDx[b0 + 3] = (0.18 + w3 * 0.07) * r;
      localDy[b0 + 3] = -side * (0.22 - w3 * 0.06) * r;
      localDz[b0 + 3] = (isUpper ? -0.08 : -0.14) * r + w3 * 0.06 * r;
    }

    solveForwardKinematicsDp(
      nyxSovereignRig,
      cx: cx,
      cy: cy,
      baseAltitudeZ: baseAltitudeZ,
      cosYaw: cosYaw,
      sinYaw: sinYaw,
    );
  }

  /// Sorts `count` entries in `sortIdx` / `sortDepth` ascending (`back -> front`)
  /// using in-place insertion sort (`O(count)` best case, Zero-GC).
  static void sortScratchByDepthAsc(int count) {
    for (var i = 1; i < count; i++) {
      final idx = sortIdx[i];
      final d = sortDepth[i];
      var j = i - 1;
      while (j >= 0 && sortDepth[j] > d) {
        sortIdx[j + 1] = sortIdx[j];
        sortDepth[j + 1] = sortDepth[j];
        j--;
      }
      sortIdx[j + 1] = idx;
      sortDepth[j + 1] = d;
    }
  }

  // ---------------------------------------------------------------------------
  // 5. Multidimensional Pose-Space Cache Key Integration (`O(1)` `ui.Picture`)
  // ---------------------------------------------------------------------------

  /// Quantizes continuous animation time + entity slot phase into 4-bit `animQ` (`0..15`).
  static int quantizeSkeletalPhase16(
    double visualTime, {
    int slotPhase = 0,
    double rate = 5.0,
  }) =>
      ((visualTime * rate + (slotPhase & 3) * 4.25).floor()) & 15;

  /// Packs a quantized Phage-Omega skeletal pose into an exact unboxed 52-bit key
  /// compatible with `Iso3D._modelPictureCache` (`O(1)` replay on cache hit).
  static int packPoseCacheKey({
    required String specId,
    required int radiusPx,
    required int yawQ,
    int turretQ = 0,
    required int animQ,
    int flags = 0,
    int shieldQ = 0,
    int dmgQ = 0,
    int slotPhase = 0,
    int paletteCode = 0,
  }) {
    return Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(specId),
      radiusPx: radiusPx,
      yawQ: yawQ,
      turretQ: turretQ,
      animQ: animQ,
      flags: flags,
      shieldQ: shieldQ,
      dmgQ: dmgQ,
      slotPhase: slotPhase,
      paletteCode: paletteCode,
    );
  }
}
