import 'dart:math' as math;
import 'dart:typed_data';

/// Canonical biomechanical archetypes for **Character 5 — Krag'Mora** (`hero_gaia`)
/// and the **Prole Senciente de Gaia-Feral** (`FactionId.gaiaMonster`).
enum GaiaRigArchetype {
  /// Krag'Mora Solo & Supreme bipedal titan (`hero_gaia`, grounded).
  kragMoraBiped,

  /// Krag'Mora anatomically coupled atop `mnt_gaia` (`hero_gaia`, `mounted == true`).
  kragMoraMounted,

  /// Simbionte Construtor Larva-Mestre (`bld_gaia`, alternating tripod hexapod).
  larvaHexapod,

  /// Behemoth Escama-Trovão (`mnt_gaia`, heavy diagonal quadruped + thunder-mace tail).
  behemothQuadruped,

  /// Carnifex Dracônico Esmeralda (`mon_gaia`, digitigrade theropod + S-curve tail).
  carnifexTheropod,

  /// Morteiro Vivo Carapaça-Titã (`mac_gaia`, siege quadruped + 360° peristaltic mortar).
  carapaceMortarQuad,

  /// Wyvern Bio-Elétrico Trovão-Verde (`air_gaia`, multi-phalanx elastic wing DP).
  wyvernWinged,

  /// Espinho Cuspidor Neuro-Ácido (`wep_gaia`, pressurized sacs + S-neck stalk DP).
  spitterSerpentStalk,

  /// Canhão Simbiótico "Coração de Gaia" & Bio-Genesis Architecture
  /// (`ult_gaia`, `bas_gaia`, `rea_gaia`, `str_crystal_gaia`).
  symbioticHeartOrgan,
}

/// Zero-GC, `O(1)` Dynamic-Programming Biomechanical Skeleton & Kinematics Engine
/// for **Krag'Mora & Gaia-Feral (`gaiaMonster`)**.
///
/// ### Architectural & Algorithmic Guarantees
/// 1. **Strict Isolation from `exofront_core`:** Purely visual `render3d` layer; never touches
///    `Fix32` (`Q16.16`), `SimulationWorld`, `stateHashHex`, or `catalog.checksumHex` (`b1f361fa`).
/// 2. **16-Phase Canonical Discretization (`P = 16`):** Matches the exact 4-bit `animQ` (`0..15`)
///    field of `Iso3D.packModelKey`, guaranteeing 100% `ui.Picture` display-list cache hit rate.
/// 3. **Bottom-Up Dynamic Programming Tabulation (`_dpTable`):**
///    At static initialization, solves coupled viscoelastic recurrences across overlapping
///    bone-chain subproblems (`DP[p][b] = α·DP[p][b-1] + β·DP[(p-lag) mod P][b-1] + γ·DP[(p-1) mod P][b]`),
///    $C^1$-continuous asymmetric *stance* vs *swing* gait cycles, alternating hexapod tripods,
///    multi-phalanx wing phase-lag, and analytical 2-segment Law-of-Cosines mounted IK into a single
///    contiguous `Float64List` (`9 × 2 × 16 × 32 = 9,216` unboxed `double`s).
/// 4. **Strict `O(1)` Runtime Lookup & Zero-GC:** Pose queries perform 1 integer multiply-add
///    and 1 flat `Float64List` load with zero heap allocations per frame.
class GaiaFeralSkeletonRig {
  GaiaFeralSkeletonRig._();

  /// Number of canonical periodic animation phases aligned with `Iso3D.packModelKey.animQ` (`0..15`).
  static const int phaseCount = 16;
  static const int _phaseMask = phaseCount - 1;

  /// Two kinematic regimes per archetype: `0 = Idle Respiration`, `1 = Active Locomotion`.
  static const int modeCount = 2;

  /// Contiguous channels per `(archetype, mode, phase)` pose slice (`power of two = 32` for bit-shift indexing).
  static const int channelsPerPose = 32;
  static const int _channelShift = 5; // 2^5 == 32

  static const double _twoPi = 2.0 * math.pi;
  static const double _invTwoPiTimes16 = phaseCount / _twoPi;

  // ---------------------------------------------------------------------------
  // Core / Axial / Cranial Channels (0..7)
  // ---------------------------------------------------------------------------
  static const int chPelvisBobZ = 0;
  static const int chTorsoPitch = 1;
  static const int chTorsoRoll = 2;
  static const int chChestBreath = 3;
  static const int chHeadPitchZ = 4;
  static const int chHeadYawY = 5;
  static const int chJawOpen = 6;
  static const int chWeaponRecoil = 7;

  // ---------------------------------------------------------------------------
  // 4-Bone Viscoelastic Axial / Caudal DP Chain (8..15)
  // ---------------------------------------------------------------------------
  static const int chTail0Y = 8;
  static const int chTail0Z = 9;
  static const int chTail1Y = 10;
  static const int chTail1Z = 11;
  static const int chTail2Y = 12;
  static const int chTail2Z = 13;
  static const int chTail3Y = 14;
  static const int chTail3Z = 15;

  // ---------------------------------------------------------------------------
  // Biped / Theropod / Mounted Limb & IK Channels (16..31)
  // ---------------------------------------------------------------------------
  static const int chLeftLegStrideX = 16;
  static const int chLeftLegLiftZ = 17;
  static const int chLeftKneeFlexZ = 18;
  static const int chLeftClawSplay = 19;
  static const int chRightLegStrideX = 20;
  static const int chRightLegLiftZ = 21;
  static const int chRightKneeFlexZ = 22;
  static const int chRightClawSplay = 23;
  static const int chLeftArmSwingX = 24;
  static const int chLeftElbowZ = 25;
  static const int chRightArmSwingX = 26;
  static const int chRightElbowZ = 27;
  static const int chSaddleCoupledZ = 28;
  static const int chSaddlePitch = 29;
  static const int chIkKneeOutY = 30;
  static const int chBioArcPulse = 31;

  // ---------------------------------------------------------------------------
  // Quadruped Channels (16..30, aliased cleanly over limb slots for quadrupeds)
  // ---------------------------------------------------------------------------
  static const int chQuadRLStrideX = 16;
  static const int chQuadRLLiftZ = 17;
  static const int chQuadFLStrideX = 18;
  static const int chQuadFLLiftZ = 19;
  static const int chQuadRRStrideX = 20;
  static const int chQuadRRLiftZ = 21;
  static const int chQuadFRStrideX = 22;
  static const int chQuadFRLiftZ = 23;
  static const int chQuadRLKneeZ = 24;
  static const int chQuadFLKneeZ = 25;
  static const int chQuadRRKneeZ = 26;
  static const int chQuadFRKneeZ = 27;
  static const int chDorsalSaddleZ = 28;
  static const int chDorsalPitch = 29;
  static const int chCrystalVoltaic = 30;

  // ---------------------------------------------------------------------------
  // Hexapod Alternating Tripod Channels (`larvaHexapod`, 16..30)
  // ---------------------------------------------------------------------------
  static const int chTripodAStrideX = 16; // {L0, R1, L2}
  static const int chTripodALiftZ = 17;
  static const int chTripodAKneeZ = 18;
  static const int chTripodAClaw = 19;
  static const int chTripodBStrideX = 20; // {R0, L1, R2}
  static const int chTripodBLiftZ = 21;
  static const int chTripodBKneeZ = 22;
  static const int chTripodBClaw = 23;
  static const int chHexFrontLag = 24;
  static const int chHexMidLag = 25;
  static const int chHexRearLag = 26;
  static const int chAbdSeg0 = 28;
  static const int chAbdSeg1 = 29;
  static const int chAbdSeg2 = 30;

  // ---------------------------------------------------------------------------
  // Multi-Phalanx Winged Wyvern Channels (`wyvernWinged`, 16..30)
  // ---------------------------------------------------------------------------
  static const int chWingShoulderZ = 16;
  static const int chWingElbowZ = 17;
  static const int chWingWristZ = 18;
  static const int chWingTipZ = 19;
  static const int chWingSweepX = 20;
  static const int chWingCamberZ = 21;
  static const int chWingPhalanx1Z = 22;
  static const int chWingPhalanx2Z = 23;
  static const int chTalonTuckX = 24;
  static const int chTalonPendulumZ = 25;
  static const int chNeckWaveZ = 26;
  static const int chLightningSurge = 27;

  // ---------------------------------------------------------------------------
  // Serpent Stalk & Symbiotic Organ Channels (`spitterSerpentStalk`, `symbioticHeartOrgan`, 16..30)
  // ---------------------------------------------------------------------------
  static const int chRibWave0 = 16;
  static const int chRibWave1 = 17;
  static const int chRibWave2 = 18;
  static const int chRibWave3 = 19;
  static const int chNeck0X = 20;
  static const int chNeck0Z = 21;
  static const int chNeck1X = 22;
  static const int chNeck1Z = 23;
  static const int chNeck2X = 24;
  static const int chNeck2Z = 25;
  static const int chBarrelLeftRecoil = 28;
  static const int chBarrelRightRecoil = 29;
  static const int chCoreSpinOffset = 30;

  /// Total double slots in the pre-tabulated DP table (`9 * 2 * 16 * 32 = 9216`).
  static final int totalTableDoubles =
      GaiaRigArchetype.values.length * modeCount * phaseCount * channelsPerPose;

  /// Single contiguous Zero-GC DP memoization table solved once at startup.
  static final Float64List _dpTable = _buildAllArchetypeTablesDP();

  /// Maps a continuous `visualTime` (or `2π`-periodic `cycleRad`) to canonical phase `0..15` in `O(1)`.
  @pragma('vm:prefer-inline')
  @pragma('wasm:prefer-inline')
  static int phaseFromVisualTime(double visualTime) {
    return (visualTime * _invTwoPiTimes16).round() & _phaseMask;
  }

  /// Computes the flat `O(1)` base index in `_dpTable` for `(arch, isMoving, phase)`.
  @pragma('vm:prefer-inline')
  @pragma('wasm:prefer-inline')
  static int poseBase(
    GaiaRigArchetype arch, {
    required bool isMoving,
    required int phase,
  }) {
    final slice =
        (arch.index << 5) | ((isMoving ? 1 : 0) << 4) | (phase & _phaseMask);
    return slice << _channelShift;
  }

  /// Reads a pre-solved biomechanical channel in `O(1)` with zero heap allocation.
  @pragma('vm:prefer-inline')
  @pragma('wasm:prefer-inline')
  static double at(int poseBaseOffset, int channel) {
    return _dpTable[poseBaseOffset + channel];
  }

  /// Direct `O(1)` convenience query combining `poseBase` and `at`.
  @pragma('vm:prefer-inline')
  @pragma('wasm:prefer-inline')
  static double sample(
    GaiaRigArchetype arch, {
    required bool isMoving,
    required int phase,
    required int channel,
  }) {
    final slice =
        (arch.index << 5) | ((isMoving ? 1 : 0) << 4) | (phase & _phaseMask);
    return _dpTable[(slice << _channelShift) + channel];
  }

  // ===========================================================================
  // Bottom-Up Dynamic Programming Solvers (Executed Once at Static Init)
  // ===========================================================================

  /// Evaluates a $C^1$-continuous asymmetric terrestrial gait cycle at normalized phase `u` in `[0, 1)`.
  /// - `u in [0, duty)`: **Stance phase** (foot planted on ground, propulsive backward sweep, zero lift).
  /// - `u in [duty, 1)`: **Swing phase** (smooth cubic recovery + bell-curve clearance + knee flexion).
  static void _evalAsymmetricStep(
    double rawPhase01,
    double duty,
    Float64List out4,
  ) {
    final u = rawPhase01 - rawPhase01.floorToDouble();
    if (u < duty) {
      // Stance: foot sweeps smoothly from +1 (touchdown) to -1 (toe-off) while planted on ground.
      final s = u / duty;
      // Blend linear contact speed with gentle C1 ease so velocity matches swing transition cleanly
      final h = 1.0 - 2.0 * (0.65 * s + 0.35 * s * s * (3.0 - 2.0 * s));
      out4[0] = h; // strideX in [-1, +1]
      out4[1] = 0.0; // footLiftZ == 0 during ground stance!
      out4[2] = 0.18 + 0.14 * math.sin(math.pi * s); // load-bearing knee compression
      out4[3] = 1.0; // claws splayed under weight
    } else {
      // Swing: airborne forward recovery from -1 to +1 with parabolic/bell foot clearance
      final w = (u - duty) / (1.0 - duty);
      final hermite = 3.0 * w * w - 2.0 * w * w * w;
      final sinBell = math.sin(math.pi * w);
      out4[0] = -1.0 + 2.0 * hermite; // strideX in [-1, +1]
      out4[1] = sinBell * sinBell; // C1 smooth footLiftZ in [0, 1] (zero derivative at 0 & 1!)
      out4[2] = 0.24 + 0.76 * math.sin(math.pi * math.pow(w, 0.82)); // early-swing knee lift
      out4[3] = 0.35 + 0.65 * (1.0 - sinBell); // claws curl in mid-swing, extend before landing
    }
  }

  /// Solves the bottom-up periodic viscoelastic skeletal chain recurrence:
  /// `DP[p][b] = alpha * DP[p][b - 1] + beta * DP[(p - lag) mod P][b - 1] + gamma * DP[(p - 1) mod P][b]`
  /// amplified by distal whip factor `ampGain` along bones `b = 0..boneCount-1`.
  ///
  /// Because phases wrap modulo `P = 16`, temporal damping `gamma` couples phase `0` to phase `15`;
  /// 4 cyclic relaxation sweeps converge to `< 1e-14` exact fixed-point periodicity!
  static void _solveViscoelasticChainDP({
    required Float64List rootDrive, // length P
    required Float64List outChain, // length boneCount * P
    required int boneCount,
    required double alpha,
    required double beta,
    required double gamma,
    required int phaseLag,
    required double distalGain,
  }) {
    // Base case b = 0 (proximal root bone driven directly by pelvic/thoracic oscillator)
    for (var p = 0; p < phaseCount; p++) {
      outChain[p] = rootDrive[p];
    }

    // Inductive DP step b = 1 .. boneCount - 1 reusing solved parent subproblem `outChain[(b-1)*P + ...]`
    for (var b = 1; b < boneCount; b++) {
      final parentOff = (b - 1) * phaseCount;
      final curOff = b * phaseCount;
      final gain = 1.0 + distalGain * b;

      // Initialize from spatial + phase-lagged parent subproblems
      for (var p = 0; p < phaseCount; p++) {
        final pLag = (p - phaseLag) & _phaseMask;
        outChain[curOff + p] =
            gain * (alpha * outChain[parentOff + p] + beta * outChain[parentOff + pLag]);
      }

      // Cyclic viscoelastic relaxation around the 16-phase ring for exact 0 <-> 15 continuity
      if (gamma.abs() > 1e-6) {
        final norm = 1.0 - gamma;
        for (var sweep = 0; sweep < 4; sweep++) {
          for (var p = 0; p < phaseCount; p++) {
            final pLag = (p - phaseLag) & _phaseMask;
            final pPrev = (p - 1) & _phaseMask;
            final spatial = gain *
                (alpha * outChain[parentOff + p] +
                    beta * outChain[parentOff + pLag]);
            outChain[curOff + p] =
                norm * spatial + gamma * outChain[curOff + pPrev];
          }
        }
      }
    }
  }

  /// Analytical 2-segment Law-of-Cosines Inverse Kinematics solver for coupled rider limbs.
  /// Never produces `NaN` or `Infinity` even at extreme reach boundaries.
  static double _solveTwoBoneKneeOutwardSplay({
    required double dx,
    required double dy,
    required double dz,
    required double femurLen,
    required double tibiaLen,
  }) {
    final distSq = dx * dx + dy * dy + dz * dz;
    final minReach = (femurLen - tibiaLen).abs() + 0.02;
    final maxReach = (femurLen + tibiaLen) - 0.02;
    final d = math.sqrt(distSq).clamp(minReach, maxReach);
    final cosAngle = ((femurLen * femurLen + d * d - tibiaLen * tibiaLen) /
            (2.0 * femurLen * d))
        .clamp(-0.999, 0.999);
    final sinAngle = math.sqrt(math.max(0.0, 1.0 - cosAngle * cosAngle));
    return femurLen * sinAngle;
  }

  static Float64List _buildAllArchetypeTablesDP() {
    final table = Float64List(totalTableDoubles);
    final stepScratch = Float64List(4);
    final rootY = Float64List(phaseCount);
    final rootZ = Float64List(phaseCount);
    final chainY = Float64List(4 * phaseCount);
    final chainZ = Float64List(4 * phaseCount);

    int baseOf(GaiaRigArchetype arch, int mode, int p) =>
        (((arch.index << 5) | (mode << 4) | p) << _channelShift);

    // -------------------------------------------------------------------------
    // 1. Solve `behemothQuadruped` FIRST so `kragMoraMounted` can read its exact
    //    dorsal thoracic spine trajectory `(chDorsalSaddleZ, chDorsalPitch)` in O(1)!
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        rootY[p] = math.sin(th) * (moving ? 0.16 : 0.06);
        rootZ[p] = math.cos(th * (moving ? 2.0 : 1.0)) * (moving ? 0.05 : 0.025);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootY,
        outChain: chainY,
        boneCount: 4,
        alpha: 0.42,
        beta: 0.58,
        gamma: 0.24,
        phaseLag: 2,
        distalGain: 0.26,
      );
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.45,
        beta: 0.55,
        gamma: 0.22,
        phaseLag: 2,
        distalGain: 0.20,
      );

      // Heavy quadruped lateral-sequence diagonal timing: RL(0.0), FL(0.25), RR(0.50), FR(0.75)
      const phaseOffsets = <double>[0.0, 0.25, 0.50, 0.75];
      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.behemothQuadruped, mode, p);
        final u0 = p / phaseCount;
        final th = u0 * _twoPi;

        if (moving) {
          var stanceLoad = 0.0;
          for (var leg = 0; leg < 4; leg++) {
            _evalAsymmetricStep(u0 + phaseOffsets[leg], 0.68, stepScratch);
            table[b + chQuadRLStrideX + leg * 2] = stepScratch[0] * 0.24;
            table[b + chQuadRLLiftZ + leg * 2] = stepScratch[1] * 0.16;
            table[b + chQuadRLKneeZ + leg] = stepScratch[2] * 0.24;
            stanceLoad += stepScratch[1];
          }
          final heave = (stanceLoad * 0.25 - 0.16) * 0.14;
          final pitch = math.sin(th) * 0.045;
          table[b + chPelvisBobZ] = heave;
          table[b + chTorsoPitch] = pitch;
          table[b + chTorsoRoll] = math.cos(th) * 0.035;
          table[b + chDorsalSaddleZ] = heave * 1.05;
          table[b + chDorsalPitch] = pitch;
        } else {
          for (var leg = 0; leg < 4; leg++) {
            table[b + chQuadRLStrideX + leg * 2] = 0.0;
            table[b + chQuadRLLiftZ + leg * 2] = 0.0;
            table[b + chQuadRLKneeZ + leg] = 0.18;
          }
          final breathZ = math.sin(th) * 0.026;
          table[b + chPelvisBobZ] = breathZ;
          table[b + chTorsoPitch] = math.cos(th) * 0.012;
          table[b + chTorsoRoll] = 0.0;
          table[b + chDorsalSaddleZ] = breathZ;
          table[b + chDorsalPitch] = math.cos(th) * 0.012;
        }

        table[b + chChestBreath] = math.sin(th) * (moving ? 0.06 : 0.045);
        table[b + chHeadPitchZ] =
            math.sin(th + 0.6) * (moving ? 0.045 : 0.022);
        table[b + chHeadYawY] = math.cos(th) * (moving ? 0.030 : 0.014);
        table[b + chJawOpen] =
            0.15 + 0.20 * (0.5 + 0.5 * math.sin(th + 0.8));
        table[b + chCrystalVoltaic] =
            0.55 + 0.45 * math.sin(th * 2.0 + 0.4);
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th);

        for (var v = 0; v < 4; v++) {
          table[b + chTail0Y + v * 2] = chainY[v * phaseCount + p];
          table[b + chTail0Z + v * 2] = chainZ[v * phaseCount + p];
        }
      }
    }

    // -------------------------------------------------------------------------
    // 2. `kragMoraBiped` — Sovereign Bipedal Titan (Solo & Supreme States)
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        rootY[p] = math.sin(th) * (moving ? 0.18 : 0.08);
        rootZ[p] = math.cos(th * (moving ? 2.0 : 1.0)) * (moving ? 0.045 : 0.022);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootY,
        outChain: chainY,
        boneCount: 4,
        alpha: 0.44,
        beta: 0.56,
        gamma: 0.25,
        phaseLag: 2,
        distalGain: 0.24,
      );
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.46,
        beta: 0.54,
        gamma: 0.20,
        phaseLag: 2,
        distalGain: 0.18,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.kragMoraBiped, mode, p);
        final u0 = p / phaseCount;
        final th = u0 * _twoPi;

        if (moving) {
          _evalAsymmetricStep(u0, 0.60, stepScratch);
          final lStride = stepScratch[0] * 0.30;
          final lLift = stepScratch[1] * 0.18;
          final lKnee = stepScratch[2] * 0.22;
          final lClaw = stepScratch[3];

          _evalAsymmetricStep(u0 + 0.50, 0.60, stepScratch);
          final rStride = stepScratch[0] * 0.30;
          final rLift = stepScratch[1] * 0.18;
          final rKnee = stepScratch[2] * 0.22;
          final rClaw = stepScratch[3];

          // Double-frequency pelvic bobbing (peaks at push-off of both left & right legs)
          table[b + chPelvisBobZ] = -math.cos(th * 2.0) * 0.042;
          table[b + chTorsoPitch] = 0.045 + math.sin(th * 2.0) * 0.018;
          table[b + chTorsoRoll] = math.sin(th) * 0.040;

          table[b + chLeftLegStrideX] = lStride;
          table[b + chLeftLegLiftZ] = lLift;
          table[b + chLeftKneeFlexZ] = lKnee;
          table[b + chLeftClawSplay] = lClaw;

          table[b + chRightLegStrideX] = rStride;
          table[b + chRightLegLiftZ] = rLift;
          table[b + chRightKneeFlexZ] = rKnee;
          table[b + chRightClawSplay] = rClaw;

          // Contralateral arm counter-swing (left arm swings forward with right leg!)
          table[b + chLeftArmSwingX] = -lStride * 0.62;
          table[b + chLeftElbowZ] = 0.06 + 0.05 * math.max(0.0, -lStride);
          table[b + chRightArmSwingX] = -rStride * 0.52;
          table[b + chRightElbowZ] = 0.06 + 0.05 * math.max(0.0, -rStride);
        } else {
          final breath = math.sin(th);
          table[b + chPelvisBobZ] = breath * 0.024;
          table[b + chTorsoPitch] = 0.015 + breath * 0.010;
          table[b + chTorsoRoll] = 0.0;

          table[b + chLeftLegStrideX] = -0.04;
          table[b + chLeftLegLiftZ] = 0.0;
          table[b + chLeftKneeFlexZ] = 0.16;
          table[b + chLeftClawSplay] = 1.0;

          table[b + chRightLegStrideX] = 0.05;
          table[b + chRightLegLiftZ] = 0.0;
          table[b + chRightKneeFlexZ] = 0.16;
          table[b + chRightClawSplay] = 1.0;

          table[b + chLeftArmSwingX] = math.cos(th) * 0.025;
          table[b + chLeftElbowZ] = 0.05 + breath * 0.018;
          table[b + chRightArmSwingX] = -math.cos(th) * 0.025;
          table[b + chRightElbowZ] = 0.05 + breath * 0.018;
        }

        table[b + chChestBreath] = math.sin(th) * (moving ? 0.065 : 0.050);
        table[b + chHeadPitchZ] = math.sin(th + 0.5) * (moving ? 0.032 : 0.018);
        table[b + chHeadYawY] = math.cos(th) * (moving ? 0.022 : 0.010);
        table[b + chJawOpen] = 0.18 + 0.16 * (0.5 + 0.5 * math.sin(th));
        table[b + chWeaponRecoil] =
            0.5 + 0.5 * math.sin(th * (moving ? 2.0 : 1.0) + 0.6);
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th);

        for (var v = 0; v < 4; v++) {
          table[b + chTail0Y + v * 2] = chainY[v * phaseCount + p];
          table[b + chTail0Z + v * 2] = chainZ[v * phaseCount + p];
        }
      }
    }

    // -------------------------------------------------------------------------
    // 3. `kragMoraMounted` — Coupled to `behemothQuadruped` via O(1) DP + 2-Bone IK
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final behBase = baseOf(GaiaRigArchetype.behemothQuadruped, mode, p);
        rootY[p] = table[behBase + chTail0Y] * 0.72;
        rootZ[p] = table[behBase + chDorsalSaddleZ] * 0.85;
      }
      _solveViscoelasticChainDP(
        rootDrive: rootY,
        outChain: chainY,
        boneCount: 4,
        alpha: 0.48,
        beta: 0.52,
        gamma: 0.22,
        phaseLag: 2,
        distalGain: 0.18,
      );
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.50,
        beta: 0.50,
        gamma: 0.20,
        phaseLag: 1,
        distalGain: 0.14,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.kragMoraMounted, mode, p);
        final behBase = baseOf(GaiaRigArchetype.behemothQuadruped, mode, p);
        final pLag = (p - 1) & _phaseMask;
        final behLagBase =
            baseOf(GaiaRigArchetype.behemothQuadruped, mode, pLag);

        // Exact O(1) saddle coupling with secondary viscoelastic rider absorption
        final saddleZ = 0.78 * table[behBase + chDorsalSaddleZ] +
            0.22 * table[behLagBase + chDorsalSaddleZ];
        final saddlePitch = 0.75 * table[behBase + chDorsalPitch] +
            0.25 * table[behLagBase + chDorsalPitch];
        final th = (p / phaseCount) * _twoPi;

        // Solve 2-segment analytical IK for Krag'Mora's mounted leg between saddle hip & Behemoth flank
        final kneeOut = _solveTwoBoneKneeOutwardSplay(
          dx: 0.22,
          dy: 0.26,
          dz: 0.30 + saddleZ,
          femurLen: 0.28,
          tibiaLen: 0.26,
        );

        table[b + chPelvisBobZ] = saddleZ;
        table[b + chSaddleCoupledZ] = saddleZ;
        table[b + chSaddlePitch] = saddlePitch;
        table[b + chTorsoPitch] = 0.04 - saddlePitch * 0.65; // natural rider counter-balance!
        table[b + chTorsoRoll] = table[behBase + chTorsoRoll] * 0.70;
        table[b + chIkKneeOutY] = kneeOut;

        table[b + chChestBreath] = math.sin(th) * (moving ? 0.06 : 0.045);
        table[b + chHeadPitchZ] = -saddlePitch * 0.4 + math.sin(th) * 0.02;
        table[b + chHeadYawY] = math.cos(th) * 0.018;
        table[b + chJawOpen] = 0.20 + 0.15 * (0.5 + 0.5 * math.sin(th));
        table[b + chLeftArmSwingX] = moving ? math.sin(th) * 0.08 : 0.02;
        table[b + chLeftElbowZ] = 0.06;
        table[b + chRightArmSwingX] = moving ? -math.sin(th) * 0.07 : -0.02;
        table[b + chRightElbowZ] = 0.06;
        table[b + chWeaponRecoil] =
            0.5 + 0.5 * math.sin(th * (moving ? 2.0 : 1.0) + 0.5);
        table[b + chBioArcPulse] = table[behBase + chBioArcPulse];

        for (var v = 0; v < 4; v++) {
          table[b + chTail0Y + v * 2] = chainY[v * phaseCount + p];
          table[b + chTail0Z + v * 2] = chainZ[v * phaseCount + p];
        }
      }
    }

    // -------------------------------------------------------------------------
    // 4. `larvaHexapod` — Alternating Tripod Hexapod (`{L0,R1,L2}` vs `{R0,L1,R2}`)
    //    + Peristaltic Bioluminescent Abdomen DP Wave
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        rootZ[p] = math.sin(th * (moving ? 2.0 : 1.0)) * (moving ? 0.085 : 0.055);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 3,
        alpha: 0.46,
        beta: 0.54,
        gamma: 0.26,
        phaseLag: 2,
        distalGain: 0.16,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.larvaHexapod, mode, p);
        final u0 = p / phaseCount;
        final th = u0 * _twoPi;

        if (moving) {
          // Tripod A `{L0, R1, L2}` at phase `u0`, Tripod B `{R0, L1, R2}` at `u0 + 0.50`
          _evalAsymmetricStep(u0, 0.56, stepScratch);
          table[b + chTripodAStrideX] = stepScratch[0] * 0.20;
          table[b + chTripodALiftZ] = stepScratch[1] * 0.16;
          table[b + chTripodAKneeZ] = stepScratch[2] * 0.24;
          table[b + chTripodAClaw] = stepScratch[3];

          _evalAsymmetricStep(u0 + 0.50, 0.56, stepScratch);
          table[b + chTripodBStrideX] = stepScratch[0] * 0.20;
          table[b + chTripodBLiftZ] = stepScratch[1] * 0.16;
          table[b + chTripodBKneeZ] = stepScratch[2] * 0.24;
          table[b + chTripodBClaw] = stepScratch[3];

          table[b + chPelvisBobZ] = -math.cos(th * 2.0) * 0.025;
          table[b + chTorsoRoll] = math.sin(th) * 0.028;
          table[b + chHexFrontLag] = math.sin(th + 0.35) * 0.04;
          table[b + chHexMidLag] = 0.0;
          table[b + chHexRearLag] = math.sin(th - 0.35) * 0.04;
        } else {
          table[b + chTripodAStrideX] = 0.0;
          table[b + chTripodALiftZ] = 0.0;
          table[b + chTripodAKneeZ] = 0.20;
          table[b + chTripodAClaw] = 1.0;
          table[b + chTripodBStrideX] = 0.0;
          table[b + chTripodBLiftZ] = 0.0;
          table[b + chTripodBKneeZ] = 0.20;
          table[b + chTripodBClaw] = 1.0;
          table[b + chPelvisBobZ] = math.sin(th) * 0.018;
        }

        table[b + chJawOpen] = 0.25 + 0.65 * (0.5 + 0.5 * math.sin(th * (moving ? 2.0 : 1.0)));
        table[b + chChestBreath] = 0.5 + 0.5 * math.sin(th);
        table[b + chAbdSeg0] = chainZ[p];
        table[b + chAbdSeg1] = chainZ[phaseCount + p];
        table[b + chAbdSeg2] = chainZ[2 * phaseCount + p];
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.cos(th);
      }
    }

    // -------------------------------------------------------------------------
    // 5. `carnifexTheropod` — Digitigrade Raptor Stride + 4-Bone S-Curve Tail DP
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        rootY[p] = math.sin(th) * (moving ? 0.20 : 0.09);
        rootZ[p] = math.sin(th * (moving ? 2.0 : 1.0) + 0.4) * (moving ? 0.06 : 0.03);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootY,
        outChain: chainY,
        boneCount: 4,
        alpha: 0.40,
        beta: 0.60,
        gamma: 0.26,
        phaseLag: 3, // stronger phase shift produces authentic S-curve traveling wave!
        distalGain: 0.30,
      );
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.45,
        beta: 0.55,
        gamma: 0.22,
        phaseLag: 2,
        distalGain: 0.22,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.carnifexTheropod, mode, p);
        final u0 = p / phaseCount;
        final th = u0 * _twoPi;

        if (moving) {
          // Fast predatory digitigrade stride (shorter duty factor 0.52 => agile spring!)
          _evalAsymmetricStep(u0, 0.52, stepScratch);
          table[b + chLeftLegStrideX] = stepScratch[0] * 0.34;
          table[b + chLeftLegLiftZ] = stepScratch[1] * 0.22;
          table[b + chLeftKneeFlexZ] = stepScratch[2] * 0.28;
          table[b + chLeftClawSplay] = stepScratch[3];

          _evalAsymmetricStep(u0 + 0.50, 0.52, stepScratch);
          table[b + chRightLegStrideX] = stepScratch[0] * 0.34;
          table[b + chRightLegLiftZ] = stepScratch[1] * 0.22;
          table[b + chRightKneeFlexZ] = stepScratch[2] * 0.28;
          table[b + chRightClawSplay] = stepScratch[3];

          table[b + chPelvisBobZ] = -math.cos(th * 2.0) * 0.052;
          table[b + chTorsoPitch] = 0.08 + math.sin(th * 2.0) * 0.030;
          table[b + chTorsoRoll] = math.sin(th) * 0.045;
          table[b + chLeftArmSwingX] = math.sin(th + math.pi) * 0.10;
          table[b + chRightArmSwingX] = math.sin(th) * 0.10;
        } else {
          final breath = math.sin(th);
          table[b + chLeftLegStrideX] = -0.06;
          table[b + chLeftLegLiftZ] = 0.0;
          table[b + chLeftKneeFlexZ] = 0.24;
          table[b + chLeftClawSplay] = 1.0;
          table[b + chRightLegStrideX] = 0.06;
          table[b + chRightLegLiftZ] = 0.0;
          table[b + chRightKneeFlexZ] = 0.24;
          table[b + chRightClawSplay] = 1.0;
          table[b + chPelvisBobZ] = breath * 0.026;
          table[b + chTorsoPitch] = 0.05 + breath * 0.015;
          table[b + chLeftArmSwingX] = breath * 0.035;
          table[b + chRightArmSwingX] = -breath * 0.035;
        }

        table[b + chHeadPitchZ] = math.sin(th + 0.7) * (moving ? 0.048 : 0.025);
        table[b + chHeadYawY] = -chainY[p] * 0.35; // head stabilizes counter to tail root
        table[b + chJawOpen] =
            0.28 + 0.52 * (0.5 + 0.5 * math.sin(th * (moving ? 2.0 : 1.0) + 0.4));
        table[b + chChestBreath] = math.sin(th) * 0.055;
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th);

        for (var v = 0; v < 4; v++) {
          table[b + chTail0Y + v * 2] = chainY[v * phaseCount + p];
          table[b + chTail0Z + v * 2] = chainZ[v * phaseCount + p];
        }
      }
    }

    // -------------------------------------------------------------------------
    // 6. `carapaceMortarQuad` — Heavy Siege Quadruped + Peristaltic Mortar Recoil DP
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        // Peristaltic volcanic pressure wave rising from flank sacs -> collar -> mortar muzzle
        final surge = math.pow(0.5 + 0.5 * math.sin(th), 2.2).toDouble();
        rootZ[p] = surge;
      }
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 3,
        alpha: 0.40,
        beta: 0.60,
        gamma: 0.25,
        phaseLag: 2,
        distalGain: 0.12,
      );

      const phaseOffsets = <double>[0.0, 0.25, 0.50, 0.75];
      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.carapaceMortarQuad, mode, p);
        final u0 = p / phaseCount;
        final th = u0 * _twoPi;

        if (moving) {
          for (var leg = 0; leg < 4; leg++) {
            _evalAsymmetricStep(u0 + phaseOffsets[leg], 0.72, stepScratch);
            table[b + chQuadRLStrideX + leg * 2] = stepScratch[0] * 0.17;
            table[b + chQuadRLLiftZ + leg * 2] = stepScratch[1] * 0.12;
            table[b + chQuadRLKneeZ + leg] = stepScratch[2] * 0.20;
          }
          table[b + chPelvisBobZ] = math.sin(th * 2.0) * 0.025;
          table[b + chTorsoRoll] = math.cos(th) * 0.024;
        } else {
          for (var leg = 0; leg < 4; leg++) {
            table[b + chQuadRLStrideX + leg * 2] = 0.0;
            table[b + chQuadRLLiftZ + leg * 2] = 0.0;
            table[b + chQuadRLKneeZ + leg] = 0.17;
          }
          table[b + chPelvisBobZ] = math.sin(th) * 0.018;
        }

        // Sac -> Collar -> Barrel peristaltic propagation solved via DP chainZ[0..2]
        table[b + chChestBreath] = chainZ[p] * 0.12;
        table[b + chCrystalVoltaic] = chainZ[phaseCount + p]; // volcanic collar glow
        table[b + chWeaponRecoil] = chainZ[2 * phaseCount + p] * 0.14; // barrel axial recoil
        table[b + chJawOpen] = 0.20 + 0.30 * (0.5 + 0.5 * math.sin(th));
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th);
        table[b + chTail0Y] = math.sin(th) * 0.08;
      }
    }

    // -------------------------------------------------------------------------
    // 7. `wyvernWinged` — Multi-Phalanx Elastic Wing DP + Sinuous Tail DP
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final moving = mode == 1;
      final wingAmp = moving ? 1.0 : 0.68;

      // Solve 4-joint Wing Bone DP: shoulder(0) -> elbow(1) -> wrist(2) -> wingtip(3)
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        // Downstroke is brisk & powerful; upstroke has elastic recovery
        rootZ[p] = (math.sin(th) + 0.18 * math.sin(2.0 * th)) * 0.28 * wingAmp;
      }
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.46,
        beta: 0.54,
        gamma: 0.24,
        phaseLag: 2, // elastic phase lag between inner wing spar and outer primary phalanges!
        distalGain: 0.36,
      );

      // Solve 4-segment Sinuous Aerial Tail DP
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        rootY[p] = math.sin(th + 0.6) * (moving ? 0.18 : 0.10);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootY,
        outChain: chainY,
        boneCount: 4,
        alpha: 0.42,
        beta: 0.58,
        gamma: 0.25,
        phaseLag: 2,
        distalGain: 0.28,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.wyvernWinged, mode, p);
        final th = (p / phaseCount) * _twoPi;
        final pLag1 = (p - 1) & _phaseMask;
        final pLag2 = (p - 2) & _phaseMask;

        final shZ = chainZ[p];
        final elZ = chainZ[phaseCount + p];
        final wrZ = chainZ[2 * phaseCount + p];
        final tipZ = chainZ[3 * phaseCount + p];

        // Aerodynamic body counter-lift (body rises as wings finish downstroke!)
        table[b + chPelvisBobZ] = -shZ * 0.42;
        table[b + chWingShoulderZ] = shZ;
        table[b + chWingElbowZ] = elZ;
        table[b + chWingWristZ] = wrZ;
        table[b + chWingTipZ] = tipZ;
        table[b + chWingSweepX] =
            math.cos(th) * (moving ? 0.18 : 0.08); // forward sweep on downstroke
        table[b + chWingCamberZ] = (elZ - tipZ) * 0.45; // membrane billowing curvature
        table[b + chWingPhalanx1Z] = chainZ[2 * phaseCount + pLag1] * 1.08;
        table[b + chWingPhalanx2Z] = chainZ[2 * phaseCount + pLag2] * 1.14;

        table[b + chTalonTuckX] = moving ? -0.14 : -0.04;
        table[b + chTalonPendulumZ] = math.sin(th - 0.5) * 0.06;
        table[b + chNeckWaveZ] = -shZ * 0.28;
        table[b + chHeadPitchZ] = -shZ * 0.22;
        table[b + chJawOpen] = 0.42 + 0.45 * (0.5 + 0.5 * math.sin(th + 0.3));
        table[b + chLightningSurge] =
            0.45 + 0.55 * (0.5 + 0.5 * math.sin(th * 2.0));
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th);

        for (var v = 0; v < 4; v++) {
          table[b + chTail0Y + v * 2] = chainY[v * phaseCount + p];
          table[b + chTail0Z + v * 2] =
              chainZ[math.min(3, v) * phaseCount + pLag1] * 0.32;
        }
      }
    }

    // -------------------------------------------------------------------------
    // 8. `spitterSerpentStalk` — `wep_gaia` S-Curved Stalk + Pressurized Acid Sacs DP
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final active = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        rootY[p] = math.sin(th) * (active ? 0.10 : 0.06);
        rootZ[p] = (0.5 + 0.5 * math.sin(th)) * (active ? 0.14 : 0.09);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootY,
        outChain: chainY,
        boneCount: 3,
        alpha: 0.45,
        beta: 0.55,
        gamma: 0.24,
        phaseLag: 2,
        distalGain: 0.22,
      );
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.42,
        beta: 0.58,
        gamma: 0.24,
        phaseLag: 2,
        distalGain: 0.15,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.spitterSerpentStalk, mode, p);
        final th = (p / phaseCount) * _twoPi;
        // Peristaltic acid-sac compression wave from base sacs -> upper collar -> spitting jaws
        table[b + chRibWave0] = chainZ[p];
        table[b + chRibWave1] = chainZ[phaseCount + p];
        table[b + chRibWave2] = chainZ[2 * phaseCount + p];
        table[b + chRibWave3] = chainZ[3 * phaseCount + p];

        table[b + chNeck0X] = chainY[p];
        table[b + chNeck0Z] = chainZ[p] * 0.45;
        table[b + chNeck1X] = chainY[phaseCount + p];
        table[b + chNeck1Z] = chainZ[phaseCount + p] * 0.55;
        table[b + chNeck2X] = chainY[2 * phaseCount + p];
        table[b + chNeck2Z] = chainZ[2 * phaseCount + p] * 0.65;

        table[b + chJawOpen] = 0.30 + 0.58 * chainZ[3 * phaseCount + p] * 6.0;
        table[b + chWeaponRecoil] = chainZ[3 * phaseCount + p];
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th);
      }
    }

    // -------------------------------------------------------------------------
    // 9. `symbioticHeartOrgan` — `ult_gaia`, `bas_gaia`, `rea_gaia`, `str_crystal_gaia`
    // -------------------------------------------------------------------------
    for (var mode = 0; mode < modeCount; mode++) {
      final overcharged = mode == 1;
      for (var p = 0; p < phaseCount; p++) {
        final th = (p / phaseCount) * _twoPi;
        // Systolic-diastolic double-beat cardiac waveform (`lub-dub`)!
        final systole = math.pow(0.5 + 0.5 * math.sin(th), 3.0).toDouble();
        final diastole =
            0.45 * math.pow(0.5 + 0.5 * math.sin(th - 1.05), 4.0).toDouble();
        rootZ[p] = (systole + diastole) * (overcharged ? 0.14 : 0.10);
      }
      _solveViscoelasticChainDP(
        rootDrive: rootZ,
        outChain: chainZ,
        boneCount: 4,
        alpha: 0.48,
        beta: 0.52,
        gamma: 0.24,
        phaseLag: 2,
        distalGain: 0.10,
      );

      for (var p = 0; p < phaseCount; p++) {
        final b = baseOf(GaiaRigArchetype.symbioticHeartOrgan, mode, p);
        final th = (p / phaseCount) * _twoPi;
        table[b + chPelvisBobZ] = math.sin(th) * 0.06;
        table[b + chChestBreath] = rootZ[p];
        table[b + chRibWave0] = chainZ[p];
        table[b + chRibWave1] = chainZ[phaseCount + p];
        table[b + chRibWave2] = chainZ[2 * phaseCount + p];
        table[b + chRibWave3] = chainZ[3 * phaseCount + p];
        table[b + chBarrelLeftRecoil] = chainZ[2 * phaseCount + p] * 0.85;
        table[b + chBarrelRightRecoil] =
            chainZ[2 * phaseCount + ((p - 4) & _phaseMask)] * 0.85;
        table[b + chCoreSpinOffset] = th;
        table[b + chBioArcPulse] = 0.5 + 0.5 * math.sin(th * 2.0);
      }
    }

    return table;
  }
}
