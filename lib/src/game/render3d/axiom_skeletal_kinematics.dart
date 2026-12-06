import 'dart:math' as math;
import 'dart:typed_data';

/// Enumeration of all 13 hierarchical 3D skeletal rigs of **AXIOM-0** (`axiomMachine` —
/// *Domínio Soberano Axiom-Zero*), ordered from Sovereign morphological states to troops
/// and autonomous structures.
enum AxiomRigArchetype {
  heroSolo,
  heroMounted,
  heroSupremo,
  droneBuilder,
  steedMount,
  arachnoChaos,
  hexaGoliath,
  mantaBomber,
  kronosArtifact,
  gaussTurret,
  omniCoreCitadel,
  twinSphereReactor,
  tesseractCrystal,
}

/// Contiguous Zero-GC pose buffer holding Forward-Kinematics Tree-DP solved 3D joints
/// `(worldX, worldY, worldZ)` in unit-radius normalized local space (`1.0 == radius`).
class AxiomPoseBuffer {
  static const int maxBones = 28;

  final Float64List worldX = Float64List(maxBones);
  final Float64List worldY = Float64List(maxBones);
  final Float64List worldZ = Float64List(maxBones);
  final Float64List localYaw = Float64List(maxBones);
  final Float64List localPitch = Float64List(maxBones);
  final Float64List localRoll = Float64List(maxBones);

  int solvedBoneCount = 0;
  AxiomRigArchetype? solvedArchetype;
}

/// **Hierarchical 3D Skeletal Rig & `O(1)` Dynamic Programming Procedural Kinematics**
/// for Character 2 — **AXIOM-0 (*O Demiurgo de Silício*)** and the *Domínio Soberano Axiom-Zero*.
///
/// ### Two-Level Dynamic Programming Architecture (Zero-GC, Lockstep-Isolated)
/// 1. **Level 1 — Periodic $C^2$ Kinematic Tabulation (`Float64List`, `phaseSteps = 64`):**
///    Precomputes once at class load all gait, suspension, recoil, dual-arm convergence,
///    `2+2` diagonal arachnid, `3+3` alternating hexapod tripod, stealth banking, and
///    3-ring gimbal precession curves using quintic $C^2$ Hermite polynomials
///    ($s(t) = 6t^5 - 15t^4 + 10t^3$, $s'(0)=s'(1)=s''(0)=s''(1)=0$) and $2\pi$-periodic
///    harmonics. Lookups execute in **`O(1)`** via bitwise mask `& 63` (or `O(1)` cubic
///    Hermite sub-bin interpolation at `60–144 FPS`).
/// 2. **Level 2 — Bottom-Up Tree Dynamic Programming (`solvePoseDP`):**
///    Every bone graph is topologically sorted (`parentBoneIndex[i] < i`, `i = 0..B-1`,
///    `B <= 28`), so each joint's 3D coordinates are computed in a single non-recursive
///    linear sweep from its already-tabulated parent (`O(B) = O(1)` bounded constant time,
///    zero stack recursion, zero heap allocation).
class AxiomSkeletalRig {
  AxiomSkeletalRig._();

  static const int maxBones = AxiomPoseBuffer.maxBones;
  static const int phaseSteps = 64;
  static const int phaseMask = phaseSteps - 1; // 63 (`O(1)` bitwise modulo)
  static const int halfPhaseOffset = phaseSteps >> 1; // 32 (`π` anti-phase)
  static const double _twoPi = 2.0 * math.pi;
  static const double _invTwoPi = 1.0 / _twoPi;

  // Shared Zero-GC scratch pose used by Canvas 3D modelers on the UI render thread
  static final AxiomPoseBuffer sharedPose = AxiomPoseBuffer();

  // ===========================================================================
  // Hero (`heroSolo`, `heroMounted`, `heroSupremo`) Canonical Bone Indices
  // ===========================================================================
  static const int bHeroRoot = 0;
  static const int bHeroPelvis = 1;
  static const int bHeroAbdomen = 2;
  static const int bHeroThorax = 3;
  static const int bHeroSingularityCore = 4;
  static const int bHeroNeck = 5;
  static const int bHeroHead = 6;
  static const int bHeroHaloOuter = 7;
  static const int bHeroHaloTesseract = 8;
  static const int bHeroFinUpperL = 9;
  static const int bHeroFinLowerL = 10;
  static const int bHeroFinUpperR = 11;
  static const int bHeroFinLowerR = 12;
  static const int bHeroShoulderL = 13;
  static const int bHeroElbowL = 14;
  static const int bHeroWristL = 15;
  static const int bHeroShoulderR = 16;
  static const int bHeroElbowR = 17;
  static const int bHeroWristR = 18;
  static const int bHeroHipL = 19;
  static const int bHeroKneeL = 20;
  static const int bHeroAnkleL = 21;
  static const int bHeroHipR = 22;
  static const int bHeroKneeR = 23;
  static const int bHeroAnkleR = 24; // Count = 25 for Solo!
  // Extra bones in Mounted (`25..26`) & Supremo Ω (`25..27`):
  static const int bHeroAuxA = 25; // Mounted: Steed Saddle / Supremo: Cannon Breech
  static const int bHeroAuxB = 26; // Mounted: Neural Yoke / Supremo: Collar Ring
  static const int bHeroAuxC = 27; // Supremo: Event-Horizon Muzzle Vortex (`count = 28`)

  // ===========================================================================
  // `bld_axiom` — Drone Arquimedes-X Bone Indices (`16` bones)
  // ===========================================================================
  static const int bDroneRoot = 0;
  static const int bDroneHull = 1;
  static const int bDroneOpticEye = 2;
  static const int bDroneAntenna = 3;
  static const int bDroneThrusterL = 4;
  static const int bDroneThrusterR = 5;
  static const int bDroneLaserL = 6;
  static const int bDroneLaserR = 7;
  static const int bDroneShoulderL = 8;
  static const int bDroneElbowL = 9;
  static const int bDroneWristL = 10;
  static const int bDronePincerTipL = 11;
  static const int bDroneShoulderR = 12;
  static const int bDroneElbowR = 13;
  static const int bDroneWristR = 14;
  static const int bDronePincerTipR = 15;

  // ===========================================================================
  // `mnt_axiom` — Corcel Mag-Lev Tesseract Bone Indices (`14` bones)
  // ===========================================================================
  static const int bSteedRoot = 0;
  static const int bSteedKeel = 1;
  static const int bSteedSaddle = 2;
  static const int bSteedNeck = 3;
  static const int bSteedProwHead = 4;
  static const int bSteedPylonL = 5;
  static const int bSteedNacelleL = 6;
  static const int bSteedNozzleL = 7;
  static const int bSteedPylonR = 8;
  static const int bSteedNacelleR = 9;
  static const int bSteedNozzleR = 10;
  static const int bSteedTailFinV = 11;
  static const int bSteedStabL = 12;
  static const int bSteedStabR = 13;

  // ===========================================================================
  // `mon_axiom` — Aracno-Chaos Polimórfico Bone Indices (`24` bones)
  // ===========================================================================
  static const int bChaosRoot = 0;
  static const int bChaosPelvis = 1;
  static const int bChaosCephalothorax = 2;
  static const int bChaosOpticVisor = 3;
  static const int bChaosPodL = 4;
  static const int bChaosBarrelL = 5;
  static const int bChaosPodR = 6;
  static const int bChaosBarrelR = 7;
  // 4 legs × 4 joints (`Coxa, Knee, Tibia, Tarsus`) = 16 bones (`8..23`):
  // Leg 0 = Front-Left (Pair A), Leg 1 = Front-Right (Pair B),
  // Leg 2 = Rear-Left (Pair B),  Leg 3 = Rear-Right (Pair A)
  static int chaosLegCoxa(int leg) => 8 + leg * 4;
  static int chaosLegKnee(int leg) => 9 + leg * 4;
  static int chaosLegTibia(int leg) => 10 + leg * 4;
  static int chaosLegTarsus(int leg) => 11 + leg * 4;

  // ===========================================================================
  // `mac_axiom` — Aniquilador Hexa-Goliath Bone Indices (`26` bones)
  // ===========================================================================
  static const int bGoliathRoot = 0;
  static const int bGoliathPelvicRing = 1;
  static const int bGoliathTurretBase = 2;
  static const int bGoliathTurretCradle = 3;
  static const int bGoliathCapacitorPod = 4;
  static const int bGoliathRailgunL = 5;
  static const int bGoliathRailgunR = 6;
  static const int bGoliathOptic = 7;
  // 6 legs × 3 joints (`Hip, Knee, Footpad`) = 18 bones (`8..25`):
  // Legs 0..2 = Left Front/Mid/Rear (`L0, L1, L2`); Legs 3..5 = Right Front/Mid/Rear (`R0, R1, R2`)
  // Tripod A = {L0 (0), R1 (4), L2 (2)} | Tripod B = {R0 (3), L1 (1), R2 (5)}
  static int goliathLegHip(int leg6) => 8 + leg6 * 3;
  static int goliathLegKnee(int leg6) => 9 + leg6 * 3;
  static int goliathLegFoot(int leg6) => 10 + leg6 * 3;

  // ===========================================================================
  // Level 1 Dynamic Programming Tables (`Float64List` of size `64`, Zero-GC)
  // ===========================================================================
  // 1. Bipedal Demiurge Gait (`hero_axiom` Solo)
  static final Float64List dpHeroFootSwingX = Float64List(phaseSteps);
  static final Float64List dpHeroFootLiftZ = Float64List(phaseSteps);
  static final Float64List dpHeroKneeBendZ = Float64List(phaseSteps);
  static final Float64List dpHeroPelvisBobZ = Float64List(phaseSteps);
  static final Float64List dpHeroThoraxCounterYaw = Float64List(phaseSteps);
  static final Float64List dpHeroArmCounterSwing = Float64List(phaseSteps);
  static final Float64List dpHeroRadiatorBreath = Float64List(phaseSteps);

  // 2. Mag-Lev Aerodynamic Coupling (`hero_axiom` Mounted & `mnt_axiom`)
  static final Float64List dpMagLevHoverZ = Float64List(phaseSteps);
  static final Float64List dpMagLevPitchTilt = Float64List(phaseSteps);
  static final Float64List dpNacelleThrustPulse = Float64List(phaseSteps);
  static final Float64List dpRiderKneeAbsorbZ = Float64List(phaseSteps);

  // 3. Supremo Ω Kronos-Null Recoil & Event-Horizon Vortex
  static final Float64List dpSupremoRecoilX = Float64List(phaseSteps);
  static final Float64List dpSupremoBraceZ = Float64List(phaseSteps);
  static final Float64List dpVortexSpinRad = Float64List(phaseSteps);

  // 4. Orbital Drone Builder (`bld_axiom`)
  static final Float64List dpDroneHoverZ = Float64List(phaseSteps);
  static final Float64List dpDroneArmReachX = Float64List(phaseSteps);
  static final Float64List dpDroneElbowLiftZ = Float64List(phaseSteps);
  static final Float64List dpDronePincerOpen = Float64List(phaseSteps);

  // 5. Diagonal `2+2` Arachnid Gait (`mon_axiom` — Aracno-Chaos)
  static final Float64List dpChaosFootStrideX = Float64List(phaseSteps);
  static final Float64List dpChaosFootLiftZ = Float64List(phaseSteps);
  static final Float64List dpChaosBodySwayY = Float64List(phaseSteps);

  // 6. Alternating Tripod `3+3` Hexapod Gait (`mac_axiom` — Hexa-Goliath)
  static final Float64List dpGoliathFootStrideX = Float64List(phaseSteps);
  static final Float64List dpGoliathFootLiftZ = Float64List(phaseSteps);
  static final Float64List dpGoliathChassisHeaveZ = Float64List(phaseSteps);

  // 7. Stealth Manta Flight (`air_axiom`)
  static final Float64List dpMantaLiftZ = Float64List(phaseSteps);
  static final Float64List dpMantaBankRoll = Float64List(phaseSteps);
  static final Float64List dpMantaAfterburner = Float64List(phaseSteps);

  // 8. Gyroscopic Precession & Quantum Arcs (`ult_axiom`, `wep_axiom`, `bas_axiom`, `rea_axiom`, `str_crystal_axiom`)
  static final Float64List dpGimbalTiltA = Float64List(phaseSteps);
  static final Float64List dpGimbalTiltB = Float64List(phaseSteps);
  static final Float64List dpGimbalTiltC = Float64List(phaseSteps);
  static final Float64List dpGaussCoilPulse = Float64List(phaseSteps);
  static final Float64List dpVoltaicArcJitter = Float64List(phaseSteps);

  // Topological parent tables (`parent[0] == -1`, `0 <= parent[i] < i` for `i >= 1`)
  static final List<Int8List> _parentTables = _buildParentTables();

  static final bool _dpInitialized = _initDpTables();

  /// Quintic $C^2$ Hermite smoothstep $6t^5 - 15t^4 + 10t^3$ (`s'(0)=s'(1)=s''(0)=s''(1)=0`).
  static double quinticC2(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    final t2 = t * t;
    final t3 = t2 * t;
    return t3 * (10.0 + t * (-15.0 + 6.0 * t));
  }

  /// Cubic $C^1$ Hermite smoothstep $3t^2 - 2t^3$.
  static double cubicHermite(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    return t * t * (3.0 - 2.0 * t);
  }

  /// Smooth $C^2$ bell curve on `t ∈ [0, 1]` rising from `0` to `1` at `t = 0.5`
  /// and returning to `0` at `t = 1` with zero 1st and 2nd derivatives at both endpoints.
  static double _bellC2(double t) {
    if (t <= 0.0 || t >= 1.0) return 0.0;
    return t < 0.5 ? quinticC2(t * 2.0) : quinticC2((1.0 - t) * 2.0);
  }

  /// Asymmetric plantar-stance + swing stride curve on `u ∈ [0, 1)` with exact $C^2$
  /// periodic continuity: during `[0, stanceRatio]` the planted foot sweeps from `+1`
  /// to `-1`, and during `(stanceRatio, 1)` swings forward from `-1` back to `+1`.
  static double _stanceSwingStrideC2(double u, double stanceRatio) {
    if (u <= stanceRatio) {
      final s = quinticC2(u / stanceRatio);
      return 1.0 - 2.0 * s;
    }
    final w = quinticC2((u - stanceRatio) / (1.0 - stanceRatio));
    return -1.0 + 2.0 * w;
  }

  /// Plantar lift profile on `u ∈ [0, 1)`: strictly `0.0` throughout `[0, stanceRatio]`
  /// (firm ground contact without foot-sliding!) and smooth $C^2$ bell lift during swing.
  static double _stanceSwingLiftC2(double u, double stanceRatio) {
    if (u <= stanceRatio) return 0.0;
    return _bellC2((u - stanceRatio) / (1.0 - stanceRatio));
  }

  static bool _initDpTables() {
    for (var k = 0; k < phaseSteps; k++) {
      final u = k / phaseSteps; // [0, 1)
      final theta = u * _twoPi;
      final s1 = math.sin(theta);
      final c1 = math.cos(theta);
      final s2 = math.sin(theta * 2.0);
      final c2 = math.cos(theta * 2.0);
      final s3 = math.sin(theta * 3.0);

      // 1. Hero Solo heavy robotic gait (55% firm plantar stance + 45% swing)
      const heroStance = 0.55;
      dpHeroFootSwingX[k] = _stanceSwingStrideC2(u, heroStance) * 0.32;
      final lift = _stanceSwingLiftC2(u, heroStance);
      dpHeroFootLiftZ[k] = lift * 0.22;
      dpHeroKneeBendZ[k] = 0.04 + lift * 0.16;
      dpHeroPelvisBobZ[k] = -0.028 * c2;
      dpHeroThoraxCounterYaw[k] = -0.11 * s1;
      dpHeroArmCounterSwing[k] = -0.26 * s1;
      dpHeroRadiatorBreath[k] = 0.045 * s1 + 0.015 * c2;

      // 2. Mag-Lev coupling (dual-harmonic hover + pitch + stirrup knee absorption)
      dpMagLevHoverZ[k] = 0.14 * s1 + 0.035 * s2;
      dpMagLevPitchTilt[k] = 0.055 * c1;
      dpNacelleThrustPulse[k] = 0.84 + 0.16 * (0.5 + 0.5 * s2);
      dpRiderKneeAbsorbZ[k] = -0.045 * s1;

      // 3. Supremo Ω Kronos-Null damped recoil & continuous vortex spin
      dpSupremoRecoilX[k] = -0.035 * (0.5 - 0.5 * c2);
      dpSupremoBraceZ[k] = -0.018 * c1;
      dpVortexSpinRad[k] = theta;

      // 4. Drone Arquimedes-X orbital precision kinematics
      dpDroneHoverZ[k] = 0.12 * s1 + 0.04 * c2;
      dpDroneArmReachX[k] = 0.05 * s1;
      dpDroneElbowLiftZ[k] = 0.06 * c1;
      dpDronePincerOpen[k] = 0.055 + 0.035 * (0.5 + 0.5 * s2);

      // 5. Aracno-Chaos `2+2` diagonal gait (`stanceRatio = 0.53125` => 34/64 bins on ground!)
      const arachnoStance = 34.0 / 64.0;
      dpChaosFootStrideX[k] = _stanceSwingStrideC2(u, arachnoStance) * 0.28;
      dpChaosFootLiftZ[k] = _stanceSwingLiftC2(u, arachnoStance) * 0.26;
      dpChaosBodySwayY[k] = 0.042 * s1;

      // 6. Hexa-Goliath `3+3` alternating tripod gait (`stanceRatio = 0.53125` => >=3 feet always planted!)
      const tripodStance = 34.0 / 64.0;
      dpGoliathFootStrideX[k] = _stanceSwingStrideC2(u, tripodStance) * 0.20;
      dpGoliathFootLiftZ[k] = _stanceSwingLiftC2(u, tripodStance) * 0.22;
      dpGoliathChassisHeaveZ[k] = 0.022 * c2;

      // 7. Manta Cálculo-Zero stealth flight
      dpMantaLiftZ[k] = 0.15 * s1;
      dpMantaBankRoll[k] = 0.065 * c1;
      dpMantaAfterburner[k] = 0.82 + 0.18 * (0.5 + 0.5 * s2);

      // 8. Gyroscopic 3-ring gimbal & voltaic arc tables
      dpGimbalTiltA[k] = -0.52 + 0.24 * s1;
      dpGimbalTiltB[k] = 0.08 + 0.26 * c1;
      dpGimbalTiltC[k] = 0.54 - 0.22 * s2;
      dpGaussCoilPulse[k] = 0.65 + 0.35 * (0.5 + 0.5 * s2);
      dpVoltaicArcJitter[k] = 0.65 * s2 + 0.35 * s3;
    }
    return true;
  }

  static List<Int8List> _buildParentTables() {
    Int8List mk(List<int> parents) {
      assert(parents.isNotEmpty && parents.length <= maxBones);
      assert(parents[0] == -1);
      for (var i = 1; i < parents.length; i++) {
        assert(parents[i] >= 0 && parents[i] < i);
      }
      return Int8List.fromList(parents);
    }

    // Hero base 25 bones (`0..24`):
    // 0:Root(-1), 1:Pelvis(0), 2:Abdomen(1), 3:Thorax(2), 4:Core(3), 5:Neck(3), 6:Head(5),
    // 7:HaloOuter(6), 8:HaloTesseract(7), 9:FinUL(3), 10:FinLL(3), 11:FinUR(3), 12:FinLR(3),
    // 13:ShL(3), 14:ElbL(13), 15:WrL(14), 16:ShR(3), 17:ElbR(16), 18:WrR(17),
    // 19:HipL(1), 20:KneeL(19), 21:AnkleL(20), 22:HipR(1), 23:KneeR(22), 24:AnkleR(23)
    const heroBase = <int>[
      -1, 0, 1, 2, 3, 3, 5, 6, 7, 3, 3, 3, 3, 3, 13, 14, 3, 16, 17, 1, 19, 20, 1, 22, 23,
    ];

    return List<Int8List>.unmodifiable(<Int8List>[
      // 0: heroSolo (25 bones)
      mk(heroBase),
      // 1: heroMounted (27 bones: +25 SteedSaddle(0), +26 NeuralYoke(25))
      mk(<int>[...heroBase, 0, 25]),
      // 2: heroSupremo (28 bones: +25 CannonBreech(18), +26 CollarRing(25), +27 MuzzleVortex(26))
      mk(<int>[...heroBase, 18, 25, 26]),
      // 3: droneBuilder (16 bones)
      mk(<int>[-1, 0, 1, 1, 1, 1, 1, 1, 1, 8, 9, 10, 1, 12, 13, 14]),
      // 4: steedMount (14 bones)
      mk(<int>[-1, 0, 1, 1, 3, 1, 5, 6, 1, 8, 9, 1, 1, 1]),
      // 5: arachnoChaos (24 bones)
      mk(<int>[
        -1, 0, 1, 2, 2, 4, 2, 6,
        1, 8, 9, 10,
        1, 12, 13, 14,
        1, 16, 17, 18,
        1, 20, 21, 22,
      ]),
      // 6: hexaGoliath (26 bones)
      mk(<int>[
        -1, 0, 1, 2, 3, 3, 3, 3,
        1, 8, 9,
        1, 11, 12,
        1, 14, 15,
        1, 17, 18,
        1, 20, 21,
        1, 23, 24,
      ]),
      // 7: mantaBomber (14 bones)
      mk(<int>[-1, 0, 1, 1, 1, 4, 1, 6, 1, 1, 1, 1, 1, 1]),
      // 8: kronosArtifact (10 bones)
      mk(<int>[-1, 0, 1, 1, 1, 1, 1, 1, 1, 1]),
      // 9: gaussTurret (10 bones)
      mk(<int>[-1, 0, 1, 2, 3, 3, 4, 5, 3, 3]),
      // 10: omniCoreCitadel (12 bones)
      mk(<int>[-1, 0, 1, 1, 1, 1, 1, 1, 7, 8, 9, 9]),
      // 11: twinSphereReactor (10 bones)
      mk(<int>[-1, 0, 1, 1, 2, 3, 2, 3, 4, 5]),
      // 12: tesseractCrystal (12 bones)
      mk(<int>[-1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10]),
    ]);
  }

  /// Ensures static DP tables are initialized and returns the bone count of [archetype].
  static int boneCountOf(AxiomRigArchetype archetype) {
    assert(_dpInitialized);
    return _parentTables[archetype.index].length;
  }

  /// Returns `parentBoneIndex[boneIdx]` (`-1` for Root `0`, strictly `< boneIdx` otherwise).
  static int parentIndexOf(AxiomRigArchetype archetype, int boneIdx) {
    assert(_dpInitialized);
    return _parentTables[archetype.index][boneIdx];
  }

  /// Maps `visualTime` + `seedSlot` into the `16` display-list cache slots (`animQ = 0..15`)
  /// used by `Iso3D.packModelKey` in `O(1)` without heap allocation.
  static int quantizedAnimSlot(double visualTime, bool isMoving, int seedSlot) {
    final slotPhase = seedSlot & 3;
    return ((visualTime * 5.0 + slotPhase * 4.25).floor()) & 15;
  }

  /// `O(1)` bitwise index (`0..63`) into any Level-1 DP table from radian phase `phaseRad`.
  static int lookupPhaseIndex(double phaseRad) {
    assert(_dpInitialized);
    final normalized = phaseRad * _invTwoPi;
    final frac = normalized - normalized.floorToDouble();
    return (frac * phaseSteps).floor() & phaseMask;
  }

  /// Continuous `60–144 FPS` `O(1)` periodic Catmull-Rom / cubic Hermite interpolation
  /// over a 64-entry Level-1 DP table with exact wrap-around (`phase = 0` ≡ `phase = 2π`).
  static double sampleContinuous(Float64List table, double phaseRad) {
    assert(_dpInitialized);
    final normalized = phaseRad * _invTwoPi;
    final frac = normalized - normalized.floorToDouble();
    final scaled = frac * phaseSteps;
    final i1 = scaled.floor() & phaseMask;
    final t = scaled - scaled.floorToDouble();
    final i0 = (i1 - 1) & phaseMask;
    final i2 = (i1 + 1) & phaseMask;
    final i3 = (i1 + 2) & phaseMask;

    final p0 = table[i0];
    final p1 = table[i1];
    final p2 = table[i2];
    final p3 = table[i3];

    // Periodic Catmull-Rom cubic Hermite evaluation in O(1)
    final m1 = 0.5 * (p2 - p0);
    final m2 = 0.5 * (p3 - p1);
    final t2 = t * t;
    final t3 = t2 * t;
    return (2.0 * t3 - 3.0 * t2 + 1.0) * p1 +
        (t3 - 2.0 * t2 + t) * m1 +
        (-2.0 * t3 + 3.0 * t2) * p2 +
        (t3 - t2) * m2;
  }

  /// Shortest-arc angular delta in `[-π, +π]` computed in `O(1)` for smooth visual yaw.
  static double shortestAngleDelta(double fromRad, double toRad) {
    var diff = (toRad - fromRad) % _twoPi;
    if (diff > math.pi) diff -= _twoPi;
    if (diff < -math.pi) diff += _twoPi;
    return diff;
  }

  /// Exponential shortest-arc angle smoothing (`O(1)`, Zero-GC) for client-only `60–144 FPS`
  /// orientation interpolation (`ExoFrontFlameGame`), strictly outside `SimulationWorld`.
  static double smoothAngleShortestArc(
    double currentRad,
    double targetRad,
    double dt, {
    double sharpness = 18.0,
  }) {
    if (dt <= 0.0) return currentRad;
    final alpha = 1.0 - math.exp(-sharpness * dt.clamp(0.0, 0.25));
    final next = currentRad + shortestAngleDelta(currentRad, targetRad) * alpha;
    return math.atan2(math.sin(next), math.cos(next));
  }

  /// **Level-2 Forward Kinematics Tree Dynamic Programming Solver (`O(B) = O(1)`):**
  /// Solves all `B <= 28` 3D bone joints in a single bottom-up topological pass over
  /// `parent[b] < b`, writing unit-normalized local coordinates `(lx, ly, lz)` into [out].
  static AxiomPoseBuffer solvePoseDP({
    required AxiomRigArchetype archetype,
    required double visualTime,
    double walkPhase = 0.0,
    bool isMoving = false,
    double relativeTurretYaw = 0.0,
    AxiomPoseBuffer? targetBuffer,
  }) {
    assert(_dpInitialized);
    final out = targetBuffer ?? sharedPose;
    final parents = _parentTables[archetype.index];
    final count = parents.length;
    out.solvedBoneCount = count;
    out.solvedArchetype = archetype;

    final moveScale = isMoving ? 1.0 : 0.0;
    final pIdx = lookupPhaseIndex(isMoving ? walkPhase : visualTime);
    final oppIdx = (pIdx + halfPhaseOffset) & phaseMask;
    final idleIdx = lookupPhaseIndex(visualTime);

    // Stage A: Populate local bone offsets `(dx, dy, dz)` relative to `parent[b]`
    switch (archetype) {
      case AxiomRigArchetype.heroSolo:
      case AxiomRigArchetype.heroMounted:
      case AxiomRigArchetype.heroSupremo:
        _fillHeroLocalOffsets(
          out,
          archetype: archetype,
          pIdx: pIdx,
          oppIdx: oppIdx,
          idleIdx: idleIdx,
          moveScale: moveScale,
        );

      case AxiomRigArchetype.droneBuilder:
        _fillDroneLocalOffsets(out, idleIdx: idleIdx, moveScale: moveScale);

      case AxiomRigArchetype.steedMount:
        _fillSteedLocalOffsets(out, idleIdx: idleIdx, moveScale: moveScale);

      case AxiomRigArchetype.arachnoChaos:
        _fillChaosLocalOffsets(
          out,
          pIdx: pIdx,
          oppIdx: oppIdx,
          idleIdx: idleIdx,
          moveScale: moveScale,
        );

      case AxiomRigArchetype.hexaGoliath:
        _fillGoliathLocalOffsets(
          out,
          pIdx: pIdx,
          oppIdx: oppIdx,
          idleIdx: idleIdx,
          moveScale: moveScale,
          relativeTurretYaw: relativeTurretYaw,
        );

      case AxiomRigArchetype.mantaBomber:
        _fillMantaLocalOffsets(out, idleIdx: idleIdx);

      case AxiomRigArchetype.kronosArtifact:
      case AxiomRigArchetype.gaussTurret:
      case AxiomRigArchetype.omniCoreCitadel:
      case AxiomRigArchetype.twinSphereReactor:
      case AxiomRigArchetype.tesseractCrystal:
        _fillStructureOrArtifactOffsets(
          out,
          archetype: archetype,
          idleIdx: idleIdx,
          relativeTurretYaw: relativeTurretYaw,
        );
    }

    // Stage B: Single-pass Bottom-Up Tree Dynamic Programming (`parent[b] < b`)!
    // Every parent `p = parents[b]` has ALREADY had `(worldX[p], worldY[p], worldZ[p])`
    // and accumulated yaw/pitch/roll resolved at index `p < b`.
    for (var b = 0; b < count; b++) {
      final p = parents[b];
      if (p < 0) continue; // Root `b == 0` is already in world-local anchor space
      final lx = out.worldX[b];
      final ly = out.worldY[b];
      final lz = out.worldZ[b];

      final pYaw = out.localYaw[p];
      final pPitch = out.localPitch[p];
      final pRoll = out.localRoll[p];

      var rx = lx;
      var ry = ly;
      var rz = lz;

      // Apply parent's accumulated local roll (around X), pitch (around Y), and yaw (around Z)
      if (pRoll != 0.0) {
        final cr = math.cos(pRoll);
        final sr = math.sin(pRoll);
        final ny = ry * cr - rz * sr;
        final nz = ry * sr + rz * cr;
        ry = ny;
        rz = nz;
      }
      if (pPitch != 0.0) {
        final cp = math.cos(pPitch);
        final sp = math.sin(pPitch);
        final nx = rx * cp + rz * sp;
        final nz = -rx * sp + rz * cp;
        rx = nx;
        rz = nz;
      }
      if (pYaw != 0.0) {
        final cy = math.cos(pYaw);
        final sy = math.sin(pYaw);
        final nx = rx * cy - ry * sy;
        final ny = rx * sy + ry * cy;
        rx = nx;
        ry = ny;
      }

      out.worldX[b] = out.worldX[p] + rx;
      out.worldY[b] = out.worldY[p] + ry;
      out.worldZ[b] = out.worldZ[p] + rz;
      out.localYaw[b] += pYaw;
      out.localPitch[b] += pPitch;
      out.localRoll[b] += pRoll;
    }

    return out;
  }

  static void _setBone(
    AxiomPoseBuffer out,
    int b,
    double dx,
    double dy,
    double dz, {
    double yaw = 0.0,
    double pitch = 0.0,
    double roll = 0.0,
  }) {
    out.worldX[b] = dx;
    out.worldY[b] = dy;
    out.worldZ[b] = dz;
    out.localYaw[b] = yaw;
    out.localPitch[b] = pitch;
    out.localRoll[b] = roll;
  }

  static void _fillHeroLocalOffsets(
    AxiomPoseBuffer out, {
    required AxiomRigArchetype archetype,
    required int pIdx,
    required int oppIdx,
    required int idleIdx,
    required double moveScale,
  }) {
    final isMounted = archetype == AxiomRigArchetype.heroMounted;
    final isSupremo = archetype == AxiomRigArchetype.heroSupremo;

    final bobZ = isMounted
        ? dpMagLevHoverZ[idleIdx]
        : (dpHeroPelvisBobZ[pIdx] * moveScale +
            (isSupremo ? dpSupremoBraceZ[idleIdx] : 0.0));
    final counterYaw =
        (isMounted || isSupremo) ? 0.0 : dpHeroThoraxCounterYaw[pIdx] * moveScale;
    final forwardLean = isMounted ? 0.12 : (isSupremo ? 0.06 : 0.0);
    final finBreath = dpHeroRadiatorBreath[idleIdx];

    _setBone(out, bHeroRoot, 0.0, 0.0, 0.0);
    _setBone(
      out,
      bHeroPelvis,
      isMounted ? -0.04 : 0.0,
      0.0,
      (isMounted ? 0.42 : 0.48) + bobZ,
    );
    _setBone(out, bHeroAbdomen, 0.02, 0.0, 0.20, pitch: forwardLean * 0.5);
    _setBone(
      out,
      bHeroThorax,
      0.03,
      0.0,
      0.30,
      yaw: counterYaw,
      pitch: forwardLean * 0.5,
    );
    _setBone(out, bHeroSingularityCore, 0.46, 0.0, 0.06);
    _setBone(out, bHeroNeck, 0.02, 0.0, 0.28, pitch: -forwardLean * 0.6);
    _setBone(out, bHeroHead, 0.05, 0.0, 0.18, yaw: -counterYaw * 0.5);
    _setBone(
      out,
      bHeroHaloOuter,
      -0.02,
      0.0,
      0.46 + 0.04 * dpMagLevHoverZ[idleIdx],
    );
    _setBone(
      out,
      bHeroHaloTesseract,
      0.0,
      0.0,
      0.04,
      yaw: dpVortexSpinRad[idleIdx] * 0.25,
    );

    // 4 Dorsal Quantum Radiator Mantle Fins (2 per side, flaring with `finBreath`)
    _setBone(out, bHeroFinUpperL, -0.34, -0.28 - finBreath, 0.16);
    _setBone(out, bHeroFinLowerL, -0.38, -0.52 - finBreath, 0.02);
    _setBone(out, bHeroFinUpperR, -0.34, 0.28 + finBreath, 0.16);
    _setBone(out, bHeroFinLowerR, -0.38, 0.52 + finBreath, 0.02);

    // Arms: State 1 (counter-swing), State 2 (reaching forward to steed neural yoke),
    // State 3 Supremo Ω (both hands braced on Kronos-Null breech & front under-rail!)
    if (isMounted) {
      _setBone(out, bHeroShoulderL, 0.04, -0.66, 0.14);
      _setBone(out, bHeroElbowL, 0.24, -0.02, -0.22);
      _setBone(out, bHeroWristL, 0.34, 0.28, -0.08);
      _setBone(out, bHeroShoulderR, 0.04, 0.66, 0.14);
      _setBone(out, bHeroElbowR, 0.24, 0.02, -0.22);
      _setBone(out, bHeroWristR, 0.34, -0.28, -0.08);
    } else if (isSupremo) {
      final recoilX = dpSupremoRecoilX[idleIdx];
      // Left arm reaches across chest to the front under-rail handguard of Kronos-Null!
      _setBone(out, bHeroShoulderL, 0.06, -0.68, 0.14);
      _setBone(out, bHeroElbowL, 0.34, 0.14, -0.24);
      _setBone(out, bHeroWristL, 0.48 + recoilX, 0.68, -0.10);
      // Right arm grips rear breech trigger assembly at waist/hip height
      _setBone(out, bHeroShoulderR, -0.02, 0.68, 0.14);
      _setBone(out, bHeroElbowR, 0.12 + recoilX, 0.06, -0.28);
      _setBone(out, bHeroWristR, 0.28 + recoilX, -0.06, -0.12);
    } else {
      final swingL = dpHeroArmCounterSwing[pIdx] * moveScale;
      final swingR = -swingL;
      _setBone(out, bHeroShoulderL, 0.02, -0.68, 0.14);
      _setBone(out, bHeroElbowL, 0.10 + swingL * 0.45, -0.08, -0.28);
      _setBone(out, bHeroWristL, 0.20 + swingL * 0.65, 0.04, -0.24);
      _setBone(out, bHeroShoulderR, 0.02, 0.68, 0.14);
      _setBone(out, bHeroElbowR, 0.10 + swingR * 0.45, 0.08, -0.28);
      _setBone(out, bHeroWristR, 0.20 + swingR * 0.65, -0.04, -0.24);
    }

    // Legs: Mounted (flexed onto lateral mag-lev stirrups) vs Grounded (plantar DP gait)
    if (isMounted) {
      final absorb = dpRiderKneeAbsorbZ[idleIdx];
      _setBone(out, bHeroHipL, 0.0, -0.32, -0.04);
      _setBone(out, bHeroKneeL, 0.28, -0.18, -0.10 + absorb);
      _setBone(out, bHeroAnkleL, -0.08, -0.06, -0.24 - absorb * 0.5);
      _setBone(out, bHeroHipR, 0.0, 0.32, -0.04);
      _setBone(out, bHeroKneeR, 0.28, 0.18, -0.10 + absorb);
      _setBone(out, bHeroAnkleR, -0.08, 0.06, -0.24 - absorb * 0.5);

      _setBone(out, bHeroAuxA, 0.0, 0.0, 0.30 + dpMagLevHoverZ[idleIdx]);
      _setBone(out, bHeroAuxB, 0.62, 0.0, 0.24);
    } else {
      final swingScale = isSupremo ? moveScale * 0.65 : moveScale;
      final lxL = dpHeroFootSwingX[pIdx] * swingScale + (isSupremo ? -0.12 : 0.0);
      final lzL = dpHeroFootLiftZ[pIdx] * swingScale;
      final lxR = dpHeroFootSwingX[oppIdx] * swingScale + (isSupremo ? 0.14 : 0.0);
      final lzR = dpHeroFootLiftZ[oppIdx] * swingScale;

      final pelvisWorldZ = (isMounted ? 0.42 : 0.48) + bobZ;
      _setBone(out, bHeroHipL, 0.0, -0.30, -0.02);
      _setBone(
        out,
        bHeroKneeL,
        0.16 + lxL * 0.52,
        -0.05,
        -0.21 + dpHeroKneeBendZ[pIdx] * swingScale,
      );
      _setBone(
        out,
        bHeroAnkleL,
        lxL - (0.16 + lxL * 0.52),
        -0.02,
        lzL - (pelvisWorldZ - 0.02 - 0.21 + dpHeroKneeBendZ[pIdx] * swingScale),
      );

      _setBone(out, bHeroHipR, 0.0, 0.30, -0.02);
      _setBone(
        out,
        bHeroKneeR,
        0.16 + lxR * 0.52,
        0.05,
        -0.21 + dpHeroKneeBendZ[oppIdx] * swingScale,
      );
      _setBone(
        out,
        bHeroAnkleR,
        lxR - (0.16 + lxR * 0.52),
        0.02,
        lzR - (pelvisWorldZ - 0.02 - 0.21 + dpHeroKneeBendZ[oppIdx] * swingScale),
      );

      if (isSupremo) {
        // Kronos-Null Heavy Cannon bone chain anchored to Right Wrist (`18 -> 25 -> 26 -> 27`)
        _setBone(out, bHeroAuxA, -0.42, -0.22, 0.04);
        _setBone(out, bHeroAuxB, 0.92, -0.14, 0.06);
        _setBone(
          out,
          bHeroAuxC,
          1.28,
          -0.12,
          0.06,
          roll: dpVortexSpinRad[idleIdx],
        );
      }
    }
  }

  static void _fillDroneLocalOffsets(
    AxiomPoseBuffer out, {
    required int idleIdx,
    required double moveScale,
  }) {
    final oppIdle = (idleIdx + halfPhaseOffset) & phaseMask;
    final hover = 0.28 + dpDroneHoverZ[idleIdx];
    final reachL = dpDroneArmReachX[idleIdx];
    final reachR = dpDroneArmReachX[oppIdle];

    _setBone(out, bDroneRoot, 0.0, 0.0, 0.0);
    _setBone(out, bDroneHull, 0.0, 0.0, hover, pitch: 0.06 * moveScale);
    _setBone(out, bDroneOpticEye, 0.72, 0.0, 0.22);
    _setBone(out, bDroneAntenna, -0.04, 0.0, 0.82);
    _setBone(out, bDroneThrusterL, -0.76, -0.44, 0.28);
    _setBone(out, bDroneThrusterR, -0.76, 0.44, 0.28);
    _setBone(out, bDroneLaserL, 0.52, -0.26, -0.06);
    _setBone(out, bDroneLaserR, 0.52, 0.26, -0.06);

    // 3-joint manipulator arm L (`Shoulder -> Elbow -> Wrist -> PincerTip`)
    _setBone(out, bDroneShoulderL, 0.26, -0.62, 0.08);
    _setBone(out, bDroneElbowL, 0.36 + reachL, -0.28, 0.06 + dpDroneElbowLiftZ[idleIdx]);
    _setBone(out, bDroneWristL, 0.44, 0.34, -0.18);
    _setBone(out, bDronePincerTipL, 0.22, 0.14, -0.04);

    // 3-joint manipulator arm R (`Shoulder -> Elbow -> Wrist -> PincerTip`)
    _setBone(out, bDroneShoulderR, 0.26, 0.62, 0.08);
    _setBone(out, bDroneElbowR, 0.36 + reachR, 0.28, 0.06 + dpDroneElbowLiftZ[oppIdle]);
    _setBone(out, bDroneWristR, 0.44, -0.34, -0.18);
    _setBone(out, bDronePincerTipR, 0.22, -0.14, -0.04);
  }

  static void _fillSteedLocalOffsets(
    AxiomPoseBuffer out, {
    required int idleIdx,
    required double moveScale,
  }) {
    final hover = dpMagLevHoverZ[idleIdx];
    final pitch = dpMagLevPitchTilt[idleIdx] * (0.4 + 0.6 * moveScale);

    _setBone(out, bSteedRoot, 0.0, 0.0, 0.0);
    _setBone(out, bSteedKeel, 0.0, 0.0, 0.18 + hover, pitch: pitch);
    _setBone(out, bSteedSaddle, -0.10, 0.0, 0.30);
    _setBone(out, bSteedNeck, 0.58, 0.0, 0.22);
    _setBone(out, bSteedProwHead, 0.52, 0.0, -0.04);
    _setBone(out, bSteedPylonL, 0.08, -0.52, 0.04);
    _setBone(out, bSteedNacelleL, 0.06, -0.36, -0.06);
    _setBone(out, bSteedNozzleL, -0.68, 0.0, 0.0);
    _setBone(out, bSteedPylonR, 0.08, 0.52, 0.04);
    _setBone(out, bSteedNacelleR, 0.06, 0.36, -0.06);
    _setBone(out, bSteedNozzleR, -0.68, 0.0, 0.0);
    _setBone(out, bSteedTailFinV, -0.96, 0.0, 0.48);
    _setBone(out, bSteedStabL, -0.92, -0.74, 0.24);
    _setBone(out, bSteedStabR, -0.92, 0.74, 0.24);
  }

  static void _fillChaosLocalOffsets(
    AxiomPoseBuffer out, {
    required int pIdx,
    required int oppIdx,
    required int idleIdx,
    required double moveScale,
  }) {
    final swayY = dpChaosBodySwayY[pIdx] * moveScale;
    final breathZ = 0.018 * dpMagLevHoverZ[idleIdx];
    final pelvisZ = 0.42 + breathZ;

    _setBone(out, bChaosRoot, 0.0, 0.0, 0.0);
    _setBone(out, bChaosPelvis, 0.0, swayY, pelvisZ);
    _setBone(out, bChaosCephalothorax, 0.06, 0.0, 0.24);
    _setBone(out, bChaosOpticVisor, 0.58, 0.0, -0.04);
    _setBone(out, bChaosPodL, -0.04, -0.58, 0.18);
    _setBone(out, bChaosBarrelL, 0.92, 0.0, -0.04);
    _setBone(out, bChaosPodR, -0.04, 0.58, 0.18);
    _setBone(out, bChaosBarrelR, 0.92, 0.0, -0.04);

    // 4 multi-articulated arachnid legs in exact `2+2` diagonal phase opposition:
    // Leg 0 (FL, Pair A = pIdx), Leg 1 (FR, Pair B = oppIdx),
    // Leg 2 (RL, Pair B = oppIdx), Leg 3 (RR, Pair A = pIdx)
    for (var leg = 0; leg < 4; leg++) {
      final isFront = leg < 2;
      final isLeft = leg.isEven;
      final side = isLeft ? -1.0 : 1.0;
      final baseX = isFront ? 0.48 : -0.48;
      final pairIdx = (leg == 0 || leg == 3) ? pIdx : oppIdx;

      final strideX = dpChaosFootStrideX[pairIdx] * moveScale;
      final liftZ = dpChaosFootLiftZ[pairIdx] * moveScale;

      final coxaX = baseX * 0.65;
      final coxaY = side * 0.46;
      const coxaZ = 0.02;

      final kneeRelX = baseX * 0.58 + strideX * 0.55;
      final kneeRelY = side * 0.54;
      final kneeRelZ = 0.34 + liftZ * 0.65;

      const tibiaRelX = 0.06;
      final tibiaRelY = side * 0.26;
      const tibiaRelZ = -0.38;

      // Clawed tarsus touches exact ground Z = 0 during the entire 53% stance phase!
      final footTargetX = baseX * 1.52 + strideX;
      final footTargetY = side * 1.32 - swayY;
      final footTargetZ = liftZ;

      final curZAtTibia = pelvisZ + coxaZ + kneeRelZ + tibiaRelZ;
      final tarsusRelX = footTargetX - (coxaX + kneeRelX + tibiaRelX);
      final tarsusRelY = footTargetY - (coxaY + kneeRelY + tibiaRelY);
      final tarsusRelZ = footTargetZ - curZAtTibia;

      _setBone(out, chaosLegCoxa(leg), coxaX, coxaY, coxaZ);
      _setBone(out, chaosLegKnee(leg), kneeRelX, kneeRelY, kneeRelZ);
      _setBone(out, chaosLegTibia(leg), tibiaRelX, tibiaRelY, tibiaRelZ);
      _setBone(out, chaosLegTarsus(leg), tarsusRelX, tarsusRelY, tarsusRelZ);
    }
  }

  static void _fillGoliathLocalOffsets(
    AxiomPoseBuffer out, {
    required int pIdx,
    required int oppIdx,
    required int idleIdx,
    required double moveScale,
    required double relativeTurretYaw,
  }) {
    final heaveZ = dpGoliathChassisHeaveZ[pIdx] * moveScale;
    final pelvicZ = 0.46 + heaveZ;

    _setBone(out, bGoliathRoot, 0.0, 0.0, 0.0);
    _setBone(out, bGoliathPelvicRing, 0.0, 0.0, pelvicZ);
    _setBone(out, bGoliathTurretBase, 0.04, 0.0, 0.24, yaw: relativeTurretYaw);
    _setBone(out, bGoliathTurretCradle, 0.02, 0.0, 0.26);
    _setBone(out, bGoliathCapacitorPod, -0.58, 0.0, 0.08);
    _setBone(out, bGoliathRailgunL, 1.58, -0.26, 0.06);
    _setBone(out, bGoliathRailgunR, 1.58, 0.26, 0.06);
    _setBone(out, bGoliathOptic, 0.12, 0.0, 0.24);

    // 6 heavy hydraulic legs in exact `3+3` alternating tripod opposition:
    // Tripod A (`pIdx`) = {L0 (0), R1 (4), L2 (2)}
    // Tripod B (`oppIdx`) = {R0 (3), L1 (1), R2 (5)}
    for (var leg6 = 0; leg6 < 6; leg6++) {
      final isLeft = leg6 < 3;
      final row = isLeft ? leg6 : (leg6 - 3); // 0=Front, 1=Mid, 2=Rear
      final side = isLeft ? -1.0 : 1.0;
      final rowX = (1 - row) * 0.68; // +0.68 (Front), 0.0 (Mid), -0.68 (Rear)
      final isTripodA = leg6 == 0 || leg6 == 4 || leg6 == 2;
      final tIdx = isTripodA ? pIdx : oppIdx;

      final strideX = dpGoliathFootStrideX[tIdx] * moveScale;
      final liftZ = dpGoliathFootLiftZ[tIdx] * moveScale;

      final hipX = rowX * 0.72;
      final hipY = side * 0.56;
      const hipZ = -0.04;

      final kneeRelX = rowX * 0.34 + strideX * 0.55;
      final kneeRelY = side * 0.44;
      final kneeRelZ = 0.26 + liftZ * 0.75;

      // Hydraulic footpad rests flat at Z = 0 throughout the 53% tripod stance phase!
      final footTargetX = rowX * 1.18 + strideX;
      final footTargetY = side * 1.16;
      final footTargetZ = liftZ;

      final curKneeZ = pelvicZ + hipZ + kneeRelZ;
      final footRelX = footTargetX - (hipX + kneeRelX);
      final footRelY = footTargetY - (hipY + kneeRelY);
      final footRelZ = footTargetZ - curKneeZ;

      _setBone(out, goliathLegHip(leg6), hipX, hipY, hipZ);
      _setBone(out, goliathLegKnee(leg6), kneeRelX, kneeRelY, kneeRelZ);
      _setBone(out, goliathLegFoot(leg6), footRelX, footRelY, footRelZ);
    }
  }

  static void _fillMantaLocalOffsets(
    AxiomPoseBuffer out, {
    required int idleIdx,
  }) {
    final lift = dpMantaLiftZ[idleIdx];
    final roll = dpMantaBankRoll[idleIdx];

    _setBone(out, bMantaRoot, 0.0, 0.0, 0.0);
    _setBone(out, 1, 0.0, 0.0, 0.22 + lift, roll: roll);
    _setBone(out, 2, 1.18, 0.0, -0.02); // Diamond prow + V-visor
    _setBone(out, 3, 0.88, 0.0, 0.04); // Visor center
    _setBone(out, 4, 0.24, -0.44, 0.16); // Dorsal intake L
    _setBone(out, 5, -1.04, 0.08, -0.04); // Ion nozzle L
    _setBone(out, 6, 0.24, 0.44, 0.16); // Dorsal intake R
    _setBone(out, 7, -1.04, -0.08, -0.04); // Ion nozzle R
    _setBone(out, 8, -0.34, -1.64, -0.08); // Wingtip L
    _setBone(out, 9, -0.34, 1.64, -0.08); // Wingtip R
    _setBone(out, 10, -0.88, -0.66, 0.02); // W-notch L
    _setBone(out, 11, -0.88, 0.66, 0.02); // W-notch R
    _setBone(out, 12, -0.52, -0.36, 0.34); // Oblique fin L
    _setBone(out, 13, -0.52, 0.36, 0.34); // Oblique fin R
  }

  static const int bMantaRoot = 0;

  static void _fillStructureOrArtifactOffsets(
    AxiomPoseBuffer out, {
    required AxiomRigArchetype archetype,
    required int idleIdx,
    required double relativeTurretYaw,
  }) {
    final hover = 0.06 * dpMagLevHoverZ[idleIdx];
    final count = _parentTables[archetype.index].length;
    _setBone(out, 0, 0.0, 0.0, 0.0);

    switch (archetype) {
      case AxiomRigArchetype.kronosArtifact:
        _setBone(out, 1, 0.0, 0.0, 0.58 + hover);
        _setBone(out, 2, 0.0, 0.0, 0.0, roll: dpGimbalTiltA[idleIdx]);
        _setBone(out, 3, 0.0, 0.0, 0.0, pitch: dpGimbalTiltB[idleIdx]);
        _setBone(out, 4, 0.0, 0.0, 0.0, yaw: dpGimbalTiltC[idleIdx]);
        _setBone(out, 5, -1.25, 0.0, 0.0);
        _setBone(out, 6, 1.25, 0.0, 0.0);
        for (var i = 7; i < count; i++) {
          _setBone(out, i, 0.0, 0.0, 0.0);
        }

      case AxiomRigArchetype.gaussTurret:
        _setBone(out, 1, 0.0, 0.0, 0.32); // Lower octagonal bunker
        _setBone(out, 2, 0.0, 0.0, 0.26); // Upper tessellated well
        _setBone(out, 3, 0.0, 0.0, 0.24, yaw: relativeTurretYaw); // 360° cradle
        _setBone(out, 4, 0.16, -0.24, 0.08); // Breech L
        _setBone(out, 5, 0.16, 0.24, 0.08); // Breech R
        _setBone(out, 6, 1.26, 0.0, 0.04); // Muzzle L
        _setBone(out, 7, 1.26, 0.0, 0.04); // Muzzle R
        _setBone(out, 8, -0.34, -0.24, 0.10); // Capacitor L
        _setBone(out, 9, -0.34, 0.24, 0.10); // Capacitor R

      case AxiomRigArchetype.omniCoreCitadel:
        _setBone(out, 1, 0.0, 0.0, 0.22); // Citadel base
        _setBone(out, 2, -0.92, -0.14, 0.22); // Left reactor sphere
        _setBone(out, 3, 0.92, -0.14, 0.22); // Right reactor sphere
        _setBone(out, 4, 0.0, 0.72, 0.18); // Front reactor sphere
        _setBone(out, 5, -0.46, 0.88, -0.12); // Left hazard ramp
        _setBone(out, 6, 0.46, 0.88, -0.12); // Right hazard ramp
        _setBone(out, 7, 0.0, -0.06, 0.56); // Upper pedestal
        _setBone(out, 8, 0.0, 0.0, 0.34 + hover, yaw: dpVortexSpinRad[idleIdx] * 0.25);
        _setBone(out, 9, 0.0, 0.0, 0.0, yaw: -dpVortexSpinRad[idleIdx] * 0.5);
        _setBone(out, 10, 0.0, 0.0, 0.18);
        _setBone(out, 11, 0.0, 0.0, -0.18);

      case AxiomRigArchetype.twinSphereReactor:
        _setBone(out, 1, 0.0, 0.0, 0.18); // Foundation
        _setBone(out, 2, -0.46, -0.22, 0.38); // Sphere North-West
        _setBone(out, 3, 0.46, 0.12, 0.34); // Sphere South-East
        _setBone(out, 4, 0.0, 0.0, 0.44, yaw: dpVortexSpinRad[idleIdx] * 0.5); // Dish L
        _setBone(out, 5, 0.0, 0.0, 0.38, yaw: -dpVortexSpinRad[idleIdx] * 0.5); // Dish R
        _setBone(out, 6, 0.32, 0.14, 0.10); // Arc emitter L
        _setBone(out, 7, -0.32, -0.14, 0.10); // Arc emitter R
        _setBone(out, 8, -0.38, 0.52, -0.34); // Runway X pad
        _setBone(out, 9, 0.0, 0.0, 0.0);

      case AxiomRigArchetype.tesseractCrystal:
        _setBone(out, 1, 0.0, 0.0, 0.22); // Central core hub
        _setBone(out, 2, -0.68, -0.68, -0.22); // Stabilizer leg NW
        _setBone(out, 3, 0.68, -0.68, -0.22); // Stabilizer leg NE
        _setBone(out, 4, -0.68, 0.68, -0.22); // Stabilizer leg SW
        _setBone(out, 5, 0.68, 0.68, -0.22); // Stabilizer leg SE
        _setBone(out, 6, -0.52, -0.18, 0.46); // Collector arm L-upper
        _setBone(out, 7, 0.52, -0.18, 0.46); // Collector arm R-upper
        _setBone(out, 8, -0.36, 0.36, 0.42); // Collector arm L-front
        _setBone(out, 9, 0.36, 0.36, 0.42); // Collector arm R-front
        _setBone(out, 10, 0.0, 0.0, 0.78 + hover, yaw: dpVortexSpinRad[idleIdx] * 0.25);
        _setBone(out, 11, 0.0, 0.0, 0.0, yaw: -dpVortexSpinRad[idleIdx] * 0.5);

      default:
        break;
    }
  }
}
