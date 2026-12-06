import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Canonical Rig Identifiers for all 11 `chromeCyborg` entities + 3 morphologic
/// states of Sovereign **Valéria Kross** (`hero_cyborg`).
enum CyborgRigId {
  heroSolo,
  heroMounted,
  heroSupreme,
  vulcanoBuilder,
  fenrirMount,
  chimeraMonster,
  centurionMech,
  valkyrieGunship,
  ragnarokPolearm,
  vulcanTurret,
  valkyrieHelipad,
  thermoCrystal,
  valhallaBastion,
}

/// Immutable bone descriptor within a topological kinematic tree (`parentIndex < index`).
class CyborgBoneSpec {
  final int index;
  final int parentIndex;
  final String name;
  final double restLx;
  final double restLy;
  final double restLz;

  const CyborgBoneSpec({
    required this.index,
    required this.parentIndex,
    required this.name,
    required this.restLx,
    required this.restLy,
    required this.restLz,
  });
}

/// Bottom-Up Tabular Dynamic Programming Engine (`O(1)` Best-Case, `O(B)` Cache-Miss, Zero-GC)
/// for Hierarchical 3D Forward Kinematics & Damped Multi-Link Wave Propagation
/// of **Valéria Kross & Legião Cromo-Valquíria (`chromeCyborg`)**.
///
/// ### Mathematical Guarantees
/// 1. **Optimal Substructure & Overlapping Subproblems:**
///    Every bone `b` in topological order (`parent(b) < b`) resolves its global
///    model-space joint transform directly from the memoized parent state:
///    `T_global[b, p] = Compose(T_global[parent(b), p], T_local[b, p])`
///    and multi-segment chains (6-link *Quimera* scorpion tail, 4-joint *Vulcano-7*
///    dorsal crane, 6 *Valéria* dorsal wing blades, 3-link *Fenrir-V8* tail) reuse
///    retarded damped wave states `W[k, p] = γ · W[k - 1, (p - Δp) mod P] + drive(k, p)`
///    without ever re-evaluating ancestor chains.
/// 2. **Strict `O(1)` Lookup & Zero Heap Allocations:**
///    All `13 × 64 × 28` bone transforms (`139,776` doubles) are stored in a single
///    contiguous static `Float64List` indexed via pure integer arithmetic:
///    `offset = ((rigId * kPhaseSteps + (phaseQ & kPhaseMask)) * kMaxBones + boneIdx) * kBoneFloats`.
/// 3. **Bit-Exact Determinism Preservation:**
///    Lives 100% in the client presentation layer (`render3d`), never mutating
///    `SimulationWorld`, `Fix32` (`Q16.16`), or `stateHashHex`.
class CyborgKinematicDpTable {
  static const int kRigCount = 13;
  static const int kPhaseSteps = 64;
  static const int kPhaseMask = kPhaseSteps - 1;
  static const int kMaxBones = 28;

  /// Per-bone flat stride: `[gx, gy, gz, gPitch, gYaw, aux]`.
  static const int kBoneFloats = 6;
  static const int kRigStride = kMaxBones * kBoneFloats;

  static final Float64List _table = Float64List(
    kRigCount * kPhaseSteps * kRigStride,
  );

  /// Pre-allocated Zero-GC scratch buffer for `O(B)` continuous pose evaluation on cache miss.
  static final Float64List sharedScratchPose = Float64List(kRigStride);

  /// Auxiliary DP wave memoization buffer `[segment * kPhaseSteps + p]` used during table build.
  static final Float64List _waveMemo = Float64List(8 * kPhaseSteps);

  static bool _initialized = false;

  // Bone indices for `heroSolo`, `heroMounted`, `heroSupreme` (27 bones: 0..26)
  static const int bHeroPelvisRoot = 0;
  static const int bHeroTorsoSpine = 1;
  static const int bHeroChestForgeCore = 2;
  static const int bHeroNeckWingedHelm = 3;
  static const int bHeroWingMountL = 4;
  static const int bHeroWingBladeL0 = 5;
  static const int bHeroWingBladeL1 = 6;
  static const int bHeroWingBladeL2 = 7;
  static const int bHeroWingMountR = 8;
  static const int bHeroWingBladeR0 = 9;
  static const int bHeroWingBladeR1 = 10;
  static const int bHeroWingBladeR2 = 11;
  static const int bHeroHipThrusterL = 12;
  static const int bHeroHipThrusterR = 13;
  static const int bHeroShoulderL = 14;
  static const int bHeroElbowL = 15;
  static const int bHeroForearmCannonL = 16;
  static const int bHeroShoulderR = 17;
  static const int bHeroElbowR = 18;
  static const int bHeroForearmCannonR = 19;
  static const int bHeroTwoHandedPolearmGrip = 20;
  static const int bHeroHipL = 21;
  static const int bHeroKneeCapL = 22;
  static const int bHeroAnkleBootL = 23;
  static const int bHeroHipR = 24;
  static const int bHeroKneeCapR = 25;
  static const int bHeroAnkleBootR = 26;

  // Bone indices for `vulcanoBuilder` (`bld_cyborg`, 10 bones: 0..9)
  static const int bVulcanoChassis8x8 = 0;
  static const int bVulcanoAxle0 = 1;
  static const int bVulcanoAxle1 = 2;
  static const int bVulcanoAxle2 = 3;
  static const int bVulcanoAxle3 = 4;
  static const int bVulcanoCrucibleBed = 5;
  static const int bVulcanoCraneBase = 6;
  static const int bVulcanoCraneBoom = 7;
  static const int bVulcanoCraneForearm = 8;
  static const int bVulcanoDualPincer = 9;

  // Bone indices for `fenrirMount` (`mnt_cyborg`, 20 bones: 0..19)
  static const int bFenrirSpine = 0;
  static const int bFenrirV8Block = 1;
  static const int bFenrirNeck = 2;
  static const int bFenrirSkull = 3;
  static const int bFenrirMandible = 4;
  static const int bFenrirTail0 = 5;
  static const int bFenrirTail1 = 6;
  static const int bFenrirTail2 = 7;
  static const int bFenrirShoulderFL = 8;
  static const int bFenrirKneeFL = 9;
  static const int bFenrirPawFL = 10;
  static const int bFenrirShoulderFR = 11;
  static const int bFenrirKneeFR = 12;
  static const int bFenrirPawFR = 13;
  static const int bFenrirHipHL = 14;
  static const int bFenrirHockHL = 15;
  static const int bFenrirPawHL = 16;
  static const int bFenrirHipHR = 17;
  static const int bFenrirHockHR = 18;
  static const int bFenrirPawHR = 19;

  // Bone indices for `chimeraMonster` (`mon_cyborg`, 18 bones: 0..17)
  static const int bChimeraThorax = 0;
  static const int bChimeraSkull = 1;
  static const int bChimeraFlameCannon = 2;
  static const int bChimeraForeArmL = 3;
  static const int bChimeraFireClawsL = 4;
  static const int bChimeraForeArmR = 5;
  static const int bChimeraFireClawsR = 6;
  static const int bChimeraHindLegL = 7;
  static const int bChimeraHindFootL = 8;
  static const int bChimeraHindLegR = 9;
  static const int bChimeraHindFootR = 10;
  static const int bChimeraTailSeg0 = 11;
  static const int bChimeraTailSeg1 = 12;
  static const int bChimeraTailSeg2 = 13;
  static const int bChimeraTailSeg3 = 14;
  static const int bChimeraTailSeg4 = 15;
  static const int bChimeraTailSeg5 = 16;
  static const int bChimeraStinger = 17;

  // Bone indices for `centurionMech` (`mac_cyborg`, 17 bones: 0..16)
  static const int bMechPelvisGyro = 0;
  static const int bMechHipL = 1;
  static const int bMechReverseKneeL = 2;
  static const int bMechAnkleL = 3;
  static const int bMechThreeToeFootL = 4;
  static const int bMechHipR = 5;
  static const int bMechReverseKneeR = 6;
  static const int bMechAnkleR = 7;
  static const int bMechThreeToeFootR = 8;
  static const int bMechUpperTorsoTurret = 9;
  static const int bMechForwardCanopy = 10;
  static const int bMechMissilePodL = 11;
  static const int bMechMissilePodR = 12;
  static const int bMechUpperArmL = 13;
  static const int bMechGatlingArmL = 14;
  static const int bMechUpperArmR = 15;
  static const int bMechGatlingArmR = 16;

  // Bone indices for `valkyrieGunship` (`air_cyborg`, 8 bones: 0..7)
  static const int bGunshipFuselage = 0;
  static const int bGunshipChinCannon = 1;
  static const int bGunshipStubWingL = 2;
  static const int bGunshipStubWingR = 3;
  static const int bGunshipTwinTailH = 4;
  static const int bGunshipCoaxialMast = 5;
  static const int bGunshipUpperRotor = 6;
  static const int bGunshipLowerRotor = 7;

  // Bone indices for `ragnarokPolearm` (`ult_cyborg`, 5 bones: 0..4)
  static const int bUltShaftCore = 0;
  static const int bUltGyroRingFront = 1;
  static const int bUltGyroRingRear = 2;
  static const int bUltCrescentHead = 3;
  static const int bUltButtSpike = 4;

  // Bone indices for `vulcanTurret` (`wep_cyborg`, 7 bones: 0..6)
  static const int bWepPedestal = 0;
  static const int bWepTurretRing = 1;
  static const int bWepGatlingL = 2;
  static const int bWepGatlingR = 3;
  static const int bWepCentralBarrel = 4;
  static const int bWepSamPodL = 5;
  static const int bWepSamPodR = 6;

  // Bone indices for `valkyrieHelipad` (`rea_cyborg`, 5 bones: 0..4)
  static const int bReaOctagonalDeck = 0;
  static const int bReaRadarMast = 1;
  static const int bReaParabolicDish = 2;
  static const int bReaTankA = 3;
  static const int bReaTankB = 4;

  // Bone indices for `thermoCrystal` (`str_crystal_cyborg`, 8 bones: 0..7)
  static const int bCryThermalWell = 0;
  static const int bCryArachnidClaw0 = 1;
  static const int bCryArachnidClaw1 = 2;
  static const int bCryArachnidClaw2 = 3;
  static const int bCryArachnidClaw3 = 4;
  static const int bCryRubyOctahedron = 5;
  static const int bCryGyroPlasmaA = 6;
  static const int bCryGyroPlasmaB = 7;

  // Bone indices for `valhallaBastion` (`bas_cyborg`, 9 bones: 0..8)
  static const int bBasFoundation = 0;
  static const int bBasSmokestack0 = 1;
  static const int bBasSmokestack1 = 2;
  static const int bBasSmokestack2 = 3;
  static const int bBasArterialSiloNW = 4;
  static const int bBasArterialSiloNE = 5;
  static const int bBasArterialSiloSW = 6;
  static const int bBasArterialSiloSE = 7;
  static const int bBasFurnaceMaw = 8;

  static final List<List<CyborgBoneSpec>> rigSchemas = <List<CyborgBoneSpec>>[
    _heroSchema,
    _heroSchema,
    _heroSchema,
    _vulcanoSchema,
    _fenrirSchema,
    _chimeraSchema,
    _centurionSchema,
    _gunshipSchema,
    _ragnarokSchema,
    _vulcanTurretSchema,
    _helipadSchema,
    _crystalSchema,
    _bastionSchema,
  ];

  static const List<CyborgBoneSpec> _heroSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'PelvisRoot', restLx: 0.0, restLy: 0.0, restLz: 0.44),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'TorsoSpine', restLx: 0.04, restLy: 0.0, restLz: 0.34),
    CyborgBoneSpec(index: 2, parentIndex: 1, name: 'ChestForgeCore', restLx: 0.38, restLy: 0.0, restLz: 0.06),
    CyborgBoneSpec(index: 3, parentIndex: 1, name: 'NeckWingedHelm', restLx: 0.04, restLy: 0.0, restLz: 0.42),
    CyborgBoneSpec(index: 4, parentIndex: 1, name: 'WingMountL', restLx: -0.22, restLy: -0.22, restLz: 0.20),
    CyborgBoneSpec(index: 5, parentIndex: 4, name: 'WingBladeL0', restLx: -0.28, restLy: -0.96, restLz: 0.56),
    CyborgBoneSpec(index: 6, parentIndex: 5, name: 'WingBladeL1', restLx: -0.06, restLy: -0.14, restLz: -0.30),
    CyborgBoneSpec(index: 7, parentIndex: 6, name: 'WingBladeL2', restLx: 0.04, restLy: 0.24, restLz: -0.34),
    CyborgBoneSpec(index: 8, parentIndex: 1, name: 'WingMountR', restLx: -0.22, restLy: 0.22, restLz: 0.20),
    CyborgBoneSpec(index: 9, parentIndex: 8, name: 'WingBladeR0', restLx: -0.28, restLy: 0.96, restLz: 0.56),
    CyborgBoneSpec(index: 10, parentIndex: 9, name: 'WingBladeR1', restLx: -0.06, restLy: 0.14, restLz: -0.30),
    CyborgBoneSpec(index: 11, parentIndex: 10, name: 'WingBladeR2', restLx: 0.04, restLy: -0.24, restLz: -0.34),
    CyborgBoneSpec(index: 12, parentIndex: 0, name: 'HipThrusterL', restLx: -0.26, restLy: -0.34, restLz: 0.16),
    CyborgBoneSpec(index: 13, parentIndex: 0, name: 'HipThrusterR', restLx: -0.26, restLy: 0.34, restLz: 0.16),
    CyborgBoneSpec(index: 14, parentIndex: 1, name: 'ShoulderL', restLx: 0.02, restLy: -0.58, restLz: 0.22),
    CyborgBoneSpec(index: 15, parentIndex: 14, name: 'ElbowL', restLx: 0.14, restLy: -0.14, restLz: -0.28),
    CyborgBoneSpec(index: 16, parentIndex: 15, name: 'ForearmTwinCannonL', restLx: 0.54, restLy: -0.04, restLz: -0.14),
    CyborgBoneSpec(index: 17, parentIndex: 1, name: 'ShoulderR', restLx: 0.02, restLy: 0.58, restLz: 0.22),
    CyborgBoneSpec(index: 18, parentIndex: 17, name: 'ElbowR', restLx: 0.14, restLy: 0.14, restLz: -0.28),
    CyborgBoneSpec(index: 19, parentIndex: 18, name: 'ForearmTwinCannonR', restLx: 0.54, restLy: 0.04, restLz: -0.14),
    CyborgBoneSpec(index: 20, parentIndex: 1, name: 'TwoHandedPolearmGrip', restLx: 0.34, restLy: 0.06, restLz: -0.04),
    CyborgBoneSpec(index: 21, parentIndex: 0, name: 'HipL', restLx: 0.0, restLy: -0.26, restLz: 0.0),
    CyborgBoneSpec(index: 22, parentIndex: 21, name: 'KneeCapL', restLx: 0.08, restLy: -0.02, restLz: -0.22),
    CyborgBoneSpec(index: 23, parentIndex: 22, name: 'AnkleBootL', restLx: -0.04, restLy: -0.02, restLz: -0.22),
    CyborgBoneSpec(index: 24, parentIndex: 0, name: 'HipR', restLx: 0.0, restLy: 0.26, restLz: 0.0),
    CyborgBoneSpec(index: 25, parentIndex: 24, name: 'KneeCapR', restLx: 0.08, restLy: 0.02, restLz: -0.22),
    CyborgBoneSpec(index: 26, parentIndex: 25, name: 'AnkleBootR', restLx: -0.04, restLy: 0.02, restLz: -0.22),
  ];

  static const List<CyborgBoneSpec> _vulcanoSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'Chassis8x8', restLx: 0.0, restLy: 0.0, restLz: 0.24),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'BogieAxle0', restLx: -0.84, restLy: 0.0, restLz: -0.06),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'BogieAxle1', restLx: -0.28, restLy: 0.0, restLz: -0.06),
    CyborgBoneSpec(index: 3, parentIndex: 0, name: 'BogieAxle2', restLx: 0.28, restLy: 0.0, restLz: -0.06),
    CyborgBoneSpec(index: 4, parentIndex: 0, name: 'BogieAxle3', restLx: 0.84, restLy: 0.0, restLz: -0.06),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'MoltenCrucibleBed', restLx: -0.36, restLy: 0.0, restLz: 0.56),
    CyborgBoneSpec(index: 6, parentIndex: 0, name: 'CraneTurretBase', restLx: 0.16, restLy: -0.18, restLz: 0.66),
    CyborgBoneSpec(index: 7, parentIndex: 6, name: 'CraneBoom', restLx: -0.18, restLy: 0.08, restLz: 0.56),
    CyborgBoneSpec(index: 8, parentIndex: 7, name: 'CraneForearm', restLx: -0.36, restLy: 0.10, restLz: -0.18),
    CyborgBoneSpec(index: 9, parentIndex: 8, name: 'DualPincerClaw', restLx: -0.04, restLy: 0.0, restLz: -0.24),
  ];

  static const List<CyborgBoneSpec> _fenrirSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'LupineSpine', restLx: 0.0, restLy: 0.0, restLz: 0.52),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'DorsalV8Block', restLx: -0.16, restLy: 0.0, restLz: 0.36),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'Neck', restLx: 0.66, restLy: 0.0, restLz: 0.14),
    CyborgBoneSpec(index: 3, parentIndex: 2, name: 'Skull', restLx: 0.38, restLy: 0.0, restLz: 0.12),
    CyborgBoneSpec(index: 4, parentIndex: 3, name: 'ArticulatedMandible', restLx: 0.30, restLy: 0.0, restLz: -0.22),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'SegmentedTail0', restLx: -0.84, restLy: 0.0, restLz: 0.06),
    CyborgBoneSpec(index: 6, parentIndex: 5, name: 'SegmentedTail1', restLx: -0.34, restLy: 0.0, restLz: 0.12),
    CyborgBoneSpec(index: 7, parentIndex: 6, name: 'SegmentedTail2', restLx: -0.28, restLy: 0.0, restLz: 0.18),
    CyborgBoneSpec(index: 8, parentIndex: 0, name: 'ShoulderFL', restLx: 0.50, restLy: -0.44, restLz: -0.04),
    CyborgBoneSpec(index: 9, parentIndex: 8, name: 'KneeFL', restLx: 0.08, restLy: -0.08, restLz: -0.24),
    CyborgBoneSpec(index: 10, parentIndex: 9, name: 'ThreeClawPawFL', restLx: 0.06, restLy: -0.08, restLz: -0.24),
    CyborgBoneSpec(index: 11, parentIndex: 0, name: 'ShoulderFR', restLx: 0.50, restLy: 0.44, restLz: -0.04),
    CyborgBoneSpec(index: 12, parentIndex: 11, name: 'KneeFR', restLx: 0.08, restLy: 0.08, restLz: -0.24),
    CyborgBoneSpec(index: 13, parentIndex: 12, name: 'ThreeClawPawFR', restLx: 0.06, restLy: 0.08, restLz: -0.24),
    CyborgBoneSpec(index: 14, parentIndex: 0, name: 'HipHL', restLx: -0.54, restLy: -0.44, restLz: -0.02),
    CyborgBoneSpec(index: 15, parentIndex: 14, name: 'HockHL', restLx: -0.10, restLy: -0.08, restLz: -0.24),
    CyborgBoneSpec(index: 16, parentIndex: 15, name: 'ThreeClawPawHL', restLx: 0.08, restLy: -0.08, restLz: -0.26),
    CyborgBoneSpec(index: 17, parentIndex: 0, name: 'HipHR', restLx: -0.54, restLy: 0.44, restLz: -0.02),
    CyborgBoneSpec(index: 18, parentIndex: 17, name: 'HockHR', restLx: -0.10, restLy: 0.08, restLz: -0.24),
    CyborgBoneSpec(index: 19, parentIndex: 18, name: 'ThreeClawPawHR', restLx: 0.08, restLy: 0.08, restLz: -0.26),
  ];

  static const List<CyborgBoneSpec> _chimeraSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'PredatorThorax', restLx: 0.0, restLy: 0.0, restLz: 0.52),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'PredatorSkull', restLx: 0.88, restLy: 0.0, restLz: 0.06),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'ShoulderFlameCannon', restLx: 0.14, restLy: -0.12, restLz: 0.50),
    CyborgBoneSpec(index: 3, parentIndex: 0, name: 'ForeArmL', restLx: 0.44, restLy: -0.54, restLz: -0.08),
    CyborgBoneSpec(index: 4, parentIndex: 3, name: 'TripleFireClawsL', restLx: 0.62, restLy: -0.16, restLz: -0.26),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'ForeArmR', restLx: 0.44, restLy: 0.54, restLz: -0.08),
    CyborgBoneSpec(index: 6, parentIndex: 5, name: 'TripleFireClawsR', restLx: 0.62, restLy: 0.16, restLz: -0.26),
    CyborgBoneSpec(index: 7, parentIndex: 0, name: 'DigitigradeHindLegL', restLx: -0.46, restLy: -0.50, restLz: -0.04),
    CyborgBoneSpec(index: 8, parentIndex: 7, name: 'HindClawFootL', restLx: -0.08, restLy: -0.22, restLz: -0.48),
    CyborgBoneSpec(index: 9, parentIndex: 0, name: 'DigitigradeHindLegR', restLx: -0.46, restLy: 0.50, restLz: -0.04),
    CyborgBoneSpec(index: 10, parentIndex: 9, name: 'HindClawFootR', restLx: -0.08, restLy: 0.22, restLz: -0.48),
    CyborgBoneSpec(index: 11, parentIndex: 0, name: 'ScorpionTailSeg0', restLx: -0.68, restLy: 0.0, restLz: 0.06),
    CyborgBoneSpec(index: 12, parentIndex: 11, name: 'ScorpionTailSeg1', restLx: -0.28, restLy: 0.0, restLz: 0.18),
    CyborgBoneSpec(index: 13, parentIndex: 12, name: 'ScorpionTailSeg2', restLx: -0.18, restLy: 0.0, restLz: 0.28),
    CyborgBoneSpec(index: 14, parentIndex: 13, name: 'ScorpionTailSeg3', restLx: 0.04, restLy: 0.0, restLz: 0.30),
    CyborgBoneSpec(index: 15, parentIndex: 14, name: 'ScorpionTailSeg4', restLx: 0.24, restLy: 0.0, restLz: 0.22),
    CyborgBoneSpec(index: 16, parentIndex: 15, name: 'ScorpionTailSeg5', restLx: 0.32, restLy: 0.0, restLz: 0.08),
    CyborgBoneSpec(index: 17, parentIndex: 16, name: 'IncandescentStinger', restLx: 0.36, restLy: 0.0, restLz: -0.06),
  ];

  static const List<CyborgBoneSpec> _centurionSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'PelvisGyro', restLx: 0.0, restLy: 0.0, restLz: 0.52),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'HipL', restLx: 0.0, restLy: -0.46, restLz: 0.0),
    CyborgBoneSpec(index: 2, parentIndex: 1, name: 'ReverseKneeL', restLx: 0.24, restLy: -0.06, restLz: -0.18),
    CyborgBoneSpec(index: 3, parentIndex: 2, name: 'AnkleL', restLx: -0.28, restLy: -0.04, restLz: -0.18),
    CyborgBoneSpec(index: 4, parentIndex: 3, name: 'ThreeToeFootL', restLx: 0.12, restLy: 0.0, restLz: -0.16),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'HipR', restLx: 0.0, restLy: 0.46, restLz: 0.0),
    CyborgBoneSpec(index: 6, parentIndex: 5, name: 'ReverseKneeR', restLx: 0.24, restLy: 0.06, restLz: -0.18),
    CyborgBoneSpec(index: 7, parentIndex: 6, name: 'AnkleR', restLx: -0.28, restLy: 0.04, restLz: -0.18),
    CyborgBoneSpec(index: 8, parentIndex: 7, name: 'ThreeToeFootR', restLx: 0.12, restLy: 0.0, restLz: -0.16),
    CyborgBoneSpec(index: 9, parentIndex: 0, name: 'UpperTorsoTurret', restLx: 0.0, restLy: 0.0, restLz: 0.34),
    CyborgBoneSpec(index: 10, parentIndex: 9, name: 'ForwardCanopy', restLx: 0.46, restLy: 0.0, restLz: 0.04),
    CyborgBoneSpec(index: 11, parentIndex: 9, name: 'ShoulderMissilePodL', restLx: -0.06, restLy: -0.72, restLz: 0.38),
    CyborgBoneSpec(index: 12, parentIndex: 9, name: 'ShoulderMissilePodR', restLx: -0.06, restLy: 0.72, restLz: 0.38),
    CyborgBoneSpec(index: 13, parentIndex: 9, name: 'UpperArmL', restLx: 0.04, restLy: -0.78, restLz: 0.02),
    CyborgBoneSpec(index: 14, parentIndex: 13, name: 'RotaryGatlingArmL', restLx: 0.96, restLy: 0.0, restLz: -0.10),
    CyborgBoneSpec(index: 15, parentIndex: 9, name: 'UpperArmR', restLx: 0.04, restLy: 0.78, restLz: 0.02),
    CyborgBoneSpec(index: 16, parentIndex: 15, name: 'RotaryGatlingArmR', restLx: 0.96, restLy: 0.0, restLz: -0.10),
  ];

  static const List<CyborgBoneSpec> _gunshipSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'TandemFuselage', restLx: 0.0, restLy: 0.0, restLz: 0.0),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'ChinAutocannon', restLx: 1.06, restLy: 0.0, restLz: 0.06),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'StubWingL', restLx: 0.06, restLy: -0.74, restLz: 0.24),
    CyborgBoneSpec(index: 3, parentIndex: 0, name: 'StubWingR', restLx: 0.06, restLy: 0.74, restLz: 0.24),
    CyborgBoneSpec(index: 4, parentIndex: 0, name: 'TwinTailH', restLx: -1.26, restLy: 0.0, restLz: 0.34),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'CoaxialMast', restLx: 0.06, restLy: 0.0, restLz: 0.56),
    CyborgBoneSpec(index: 6, parentIndex: 5, name: 'UpperRotor4Blades', restLx: 0.0, restLy: 0.0, restLz: 0.34),
    CyborgBoneSpec(index: 7, parentIndex: 5, name: 'LowerCounterRotor4Blades', restLx: 0.0, restLy: 0.0, restLz: 0.18),
  ];

  static const List<CyborgBoneSpec> _ragnarokSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'ShaftCore', restLx: 0.0, restLy: 0.0, restLz: 0.56),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'GyroRingFront', restLx: 0.44, restLy: 0.0, restLz: 0.04),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'GyroRingRear', restLx: -0.44, restLy: 0.0, restLz: -0.04),
    CyborgBoneSpec(index: 3, parentIndex: 1, name: 'CrescentHead', restLx: 0.86, restLy: 0.0, restLz: 0.08),
    CyborgBoneSpec(index: 4, parentIndex: 2, name: 'ButtSpike', restLx: -0.72, restLy: 0.0, restLz: -0.06),
  ];

  static const List<CyborgBoneSpec> _vulcanTurretSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'PedestalBase', restLx: 0.0, restLy: 0.0, restLz: 0.0),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'TurretRing', restLx: 0.0, restLy: 0.0, restLz: 0.54),
    CyborgBoneSpec(index: 2, parentIndex: 1, name: 'GatlingClusterL', restLx: 0.34, restLy: -0.28, restLz: 0.20),
    CyborgBoneSpec(index: 3, parentIndex: 1, name: 'GatlingClusterR', restLx: 0.34, restLy: 0.28, restLz: 0.20),
    CyborgBoneSpec(index: 4, parentIndex: 1, name: 'CentralRotarySensor', restLx: 0.44, restLy: 0.0, restLz: 0.24),
    CyborgBoneSpec(index: 5, parentIndex: 1, name: 'SamPodL', restLx: -0.04, restLy: -0.58, restLz: 0.24),
    CyborgBoneSpec(index: 6, parentIndex: 1, name: 'SamPodR', restLx: -0.04, restLy: 0.58, restLz: 0.24),
  ];

  static const List<CyborgBoneSpec> _helipadSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'OctagonalDeck', restLx: 0.0, restLy: 0.0, restLz: 0.46),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'RadarMast', restLx: 0.36, restLy: -0.54, restLz: 0.14),
    CyborgBoneSpec(index: 2, parentIndex: 1, name: 'ParabolicDish', restLx: 0.0, restLy: 0.0, restLz: 0.32),
    CyborgBoneSpec(index: 3, parentIndex: 0, name: 'PressurizedTankA', restLx: 0.56, restLy: 0.42, restLz: -0.18),
    CyborgBoneSpec(index: 4, parentIndex: 0, name: 'PressurizedTankB', restLx: 0.78, restLy: 0.24, restLz: -0.18),
  ];

  static const List<CyborgBoneSpec> _crystalSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'ThermalWellCore', restLx: 0.0, restLy: 0.0, restLz: 0.34),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'ArachnidClaw0', restLx: 0.78, restLy: -0.78, restLz: -0.34),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'ArachnidClaw1', restLx: -0.78, restLy: -0.78, restLz: -0.34),
    CyborgBoneSpec(index: 3, parentIndex: 0, name: 'ArachnidClaw2', restLx: -0.78, restLy: 0.78, restLz: -0.34),
    CyborgBoneSpec(index: 4, parentIndex: 0, name: 'ArachnidClaw3', restLx: 0.78, restLy: 0.78, restLz: -0.34),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'LevitatingRubyCrystal', restLx: 0.0, restLy: 0.0, restLz: 0.74),
    CyborgBoneSpec(index: 6, parentIndex: 5, name: 'GyroPlasmaRingA', restLx: 0.0, restLy: 0.0, restLz: 0.0),
    CyborgBoneSpec(index: 7, parentIndex: 5, name: 'GyroPlasmaRingB', restLx: 0.0, restLy: 0.0, restLz: 0.0),
  ];

  static const List<CyborgBoneSpec> _bastionSchema = <CyborgBoneSpec>[
    CyborgBoneSpec(index: 0, parentIndex: -1, name: 'BastionFoundation', restLx: 0.0, restLy: 0.0, restLz: 0.28),
    CyborgBoneSpec(index: 1, parentIndex: 0, name: 'NorthSmokestack0', restLx: -0.44, restLy: -0.44, restLz: 1.18),
    CyborgBoneSpec(index: 2, parentIndex: 0, name: 'NorthSmokestack1', restLx: 0.22, restLy: -0.52, restLz: 1.24),
    CyborgBoneSpec(index: 3, parentIndex: 0, name: 'NorthSmokestack2', restLx: 0.50, restLy: -0.38, restLz: 1.16),
    CyborgBoneSpec(index: 4, parentIndex: 0, name: 'ArterialSiloNW', restLx: -0.68, restLy: -0.14, restLz: 0.56),
    CyborgBoneSpec(index: 5, parentIndex: 0, name: 'ArterialSiloNE', restLx: 0.68, restLy: -0.14, restLz: 0.56),
    CyborgBoneSpec(index: 6, parentIndex: 0, name: 'ArterialSiloSW', restLx: -0.06, restLy: 0.34, restLz: 0.52),
    CyborgBoneSpec(index: 7, parentIndex: 0, name: 'ArterialSiloSE', restLx: 0.36, restLy: 0.24, restLz: 0.52),
    CyborgBoneSpec(index: 8, parentIndex: 0, name: 'CentralFurnaceCore', restLx: -0.26, restLy: 0.20, restLz: 0.22),
  ];

  /// Ensures the entire Bottom-Up Dynamic Programming table is populated once (`O(1)` thereafter).
  static void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    _buildAllRigTablesBottomUp();
  }

  /// Quantizes a `2π`-periodic radian phase into `0..63` in `O(1)`.
  static int quantizePhase(double phaseRad) {
    final norm = phaseRad / (2.0 * math.pi);
    final frac = norm - norm.floorToDouble();
    return (frac * kPhaseSteps).floor() & kPhaseMask;
  }

  /// Strict `O(1)` flat base offset for `(rig, phaseQ, boneIndex)` inside `_table`.
  static int boneBaseOffset(CyborgRigId rig, int phaseQ, int boneIndex) {
    ensureInitialized();
    return ((rig.index * kPhaseSteps + (phaseQ & kPhaseMask)) * kMaxBones +
            boneIndex) *
        kBoneFloats;
  }

  static Float64List get rawTable {
    ensureInitialized();
    return _table;
  }

  static double boneGx(CyborgRigId rig, int phaseQ, int boneIndex) =>
      rawTable[boneBaseOffset(rig, phaseQ, boneIndex)];

  static double boneGy(CyborgRigId rig, int phaseQ, int boneIndex) =>
      rawTable[boneBaseOffset(rig, phaseQ, boneIndex) + 1];

  static double boneGz(CyborgRigId rig, int phaseQ, int boneIndex) =>
      rawTable[boneBaseOffset(rig, phaseQ, boneIndex) + 2];

  static double bonePitch(CyborgRigId rig, int phaseQ, int boneIndex) =>
      rawTable[boneBaseOffset(rig, phaseQ, boneIndex) + 3];

  static double boneYaw(CyborgRigId rig, int phaseQ, int boneIndex) =>
      rawTable[boneBaseOffset(rig, phaseQ, boneIndex) + 4];

  static double boneAux(CyborgRigId rig, int phaseQ, int boneIndex) =>
      rawTable[boneBaseOffset(rig, phaseQ, boneIndex) + 5];

  /// Projects a precomputed `O(1)` bone joint `(gx * r, gy * r, gz * r + zLift)` directly to screen `Offset`.
  static Offset projectBone3D(
    CyborgRigId rig,
    int phaseQ,
    int boneIndex, {
    required double cx,
    required double cy,
    required double r,
    required double cosYaw,
    required double sinYaw,
    double zLift = 0.0,
  }) {
    final base = boneBaseOffset(rig, phaseQ, boneIndex);
    final tab = _table;
    return Iso3D.project(
      cx,
      cy,
      tab[base] * r,
      tab[base + 1] * r,
      tab[base + 2] * r + zLift,
      cosYaw,
      sinYaw,
    );
  }

  /// `O(B)` linear Zero-GC fallback solver for arbitrary continuous `phaseRad`
  /// (writes into caller-supplied or [sharedScratchPose] `Float64List` of length `>= kRigStride`).
  static void solveContinuousPoseInto(
    CyborgRigId rig,
    double phaseRad,
    Float64List outBuffer,
  ) {
    ensureInitialized();
    final norm = phaseRad / (2.0 * math.pi);
    final frac = norm - norm.floorToDouble();
    final exact = frac * kPhaseSteps;
    final p0 = exact.floor() & kPhaseMask;
    final p1 = (p0 + 1) & kPhaseMask;
    final t = exact - exact.floorToDouble();
    final invT = 1.0 - t;

    final schema = rigSchemas[rig.index];
    final bCount = schema.length;
    final rigBase0 = (rig.index * kPhaseSteps + p0) * kRigStride;
    final rigBase1 = (rig.index * kPhaseSteps + p1) * kRigStride;

    for (var b = 0; b < bCount; b++) {
      final off = b * kBoneFloats;
      final i0 = rigBase0 + off;
      final i1 = rigBase1 + off;
      outBuffer[off] = _table[i0] * invT + _table[i1] * t;
      outBuffer[off + 1] = _table[i0 + 1] * invT + _table[i1 + 1] * t;
      outBuffer[off + 2] = _table[i0 + 2] * invT + _table[i1 + 2] * t;
      outBuffer[off + 3] = _table[i0 + 3] * invT + _table[i1 + 3] * t;
      outBuffer[off + 4] = _table[i0 + 4] * invT + _table[i1 + 4] * t;
      outBuffer[off + 5] = _table[i0 + 5] * invT + _table[i1 + 5] * t;
    }
  }

  /// Hermite smoothstep `3t² - 2t³` for organic mechanical foot plant / lift transitions.
  static double _hermite01(double x) {
    final c = x.clamp(0.0, 1.0);
    return c * c * (3.0 - 2.0 * c);
  }

  /// Populates damped traveling-wave DP table `_waveMemo[seg * kPhaseSteps + p]`
  /// using recurrence `W[k, p] = damping * W[k - 1, (p - phaseLag) & mask] + harmonic`.
  static void _precomputeDampedWaveChain({
    required int segments,
    required double rootAmp,
    required double damping,
    required int phaseLagSteps,
    required double secondaryHarmonic,
  }) {
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      _waveMemo[p] = rootAmp * math.sin(rad);
    }
    for (var k = 1; k < segments; k++) {
      final prevRow = (k - 1) * kPhaseSteps;
      final curRow = k * kPhaseSteps;
      for (var p = 0; p < kPhaseSteps; p++) {
        final retardedP = (p - phaseLagSteps) & kPhaseMask;
        final rad = (p / kPhaseSteps) * (2.0 * math.pi);
        _waveMemo[curRow + p] = damping * _waveMemo[prevRow + retardedP] +
            secondaryHarmonic * math.sin(2.0 * rad - k * 0.55);
      }
    }
  }

  /// Writes bone `b` in topological order (`parentIndex < b`) using `O(1)` lookup of `parentIndex`!
  static void _commitBoneDp({
    required int frameBase,
    required CyborgBoneSpec spec,
    double dLx = 0.0,
    double dLy = 0.0,
    double dLz = 0.0,
    double localPitch = 0.0,
    double localYaw = 0.0,
    double aux = 0.0,
  }) {
    final lx = spec.restLx + dLx;
    final ly = spec.restLy + dLy;
    final lz = spec.restLz + dLz;
    final outOff = frameBase + spec.index * kBoneFloats;

    if (spec.parentIndex < 0) {
      _table[outOff] = lx;
      _table[outOff + 1] = ly;
      _table[outOff + 2] = lz;
      _table[outOff + 3] = localPitch;
      _table[outOff + 4] = localYaw;
      _table[outOff + 5] = aux;
      return;
    }

    final pOff = frameBase + spec.parentIndex * kBoneFloats;
    final px = _table[pOff];
    final py = _table[pOff + 1];
    final pz = _table[pOff + 2];
    final pPitch = _table[pOff + 3];
    final pYaw = _table[pOff + 4];

    // Rotate local offset `(lx, ly, lz)` by parent pitch (`R_y`) then parent yaw (`R_z`)
    final cp = math.cos(pPitch);
    final sp = math.sin(pPitch);
    final rx = lx * cp + lz * sp;
    final rz = -lx * sp + lz * cp;

    final cy = math.cos(pYaw);
    final sy = math.sin(pYaw);
    final wx = rx * cy - ly * sy;
    final wy = rx * sy + ly * cy;

    _table[outOff] = px + wx;
    _table[outOff + 1] = py + wy;
    _table[outOff + 2] = pz + rz;
    _table[outOff + 3] = pPitch + localPitch;
    _table[outOff + 4] = pYaw + localYaw;
    _table[outOff + 5] = aux;
  }

  static void _buildAllRigTablesBottomUp() {
    // 1. Hero Rigs (`heroSolo`, `heroMounted`, `heroSupreme`)
    _precomputeDampedWaveChain(
      segments: 3,
      rootAmp: 0.085,
      damping: 1.12,
      phaseLagSteps: 6,
      secondaryHarmonic: 0.018,
    );
    for (final mode in const <CyborgRigId>[
      CyborgRigId.heroSolo,
      CyborgRigId.heroMounted,
      CyborgRigId.heroSupreme,
    ]) {
      final isMounted = mode == CyborgRigId.heroMounted;
      final isSup = mode == CyborgRigId.heroSupreme;
      for (var p = 0; p < kPhaseSteps; p++) {
        final rad = (p / kPhaseSteps) * (2.0 * math.pi);
        final s1 = math.sin(rad);
        final c1 = math.cos(rad);
        final s2 = math.sin(rad * 2.0);
        final frameBase = (mode.index * kPhaseSteps + p) * kRigStride;

        final pelvisZ = isMounted
            ? 0.28 + 0.035 * s2
            : (0.025 * s2.abs());
        final torsoPitch = isMounted
            ? 0.14 + 0.03 * s2
            : (isSup ? 0.08 + 0.025 * s1 : 0.10 + 0.02 * s2);
        final torsoYaw = isSup ? 0.06 * s1 : 0.04 * s1;
        final heartPulse = 0.88 + 0.12 * math.sin(rad * 2.0);
        final jetPulse = 0.84 + 0.16 * math.sin(rad * 3.0);

        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroPelvisRoot],
          dLz: pelvisZ,
          localPitch: 0.0,
          localYaw: 0.02 * s1,
          aux: heartPulse,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroTorsoSpine],
          localPitch: torsoPitch,
          localYaw: torsoYaw,
          aux: heartPulse,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroChestForgeCore],
          aux: heartPulse,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroNeckWingedHelm],
          localPitch: -torsoPitch * 0.45,
          localYaw: -torsoYaw * 0.5,
          aux: heartPulse,
        );

        final w0 = _waveMemo[p];
        final w1 = _waveMemo[kPhaseSteps + p];
        final w2 = _waveMemo[2 * kPhaseSteps + p];
        // Left 3-blade wing chain
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingMountL],
          localPitch: w0 * 0.4,
          aux: jetPulse,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingBladeL0],
          dLz: w0,
          dLy: -w0 * 0.35,
          aux: w0,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingBladeL1],
          dLz: w1,
          dLy: -w1 * 0.30,
          aux: w1,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingBladeL2],
          dLz: w2,
          aux: w2,
        );
        // Right 3-blade wing chain
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingMountR],
          localPitch: w0 * 0.4,
          aux: jetPulse,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingBladeR0],
          dLz: w0,
          dLy: w0 * 0.35,
          aux: w0,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingBladeR1],
          dLz: w1,
          dLy: w1 * 0.30,
          aux: w1,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroWingBladeR2],
          dLz: w2,
          aux: w2,
        );

        // Hip thrusters
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroHipThrusterL],
          aux: jetPulse,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroHipThrusterR],
          aux: jetPulse,
        );

        // Arms & Twin Forearm Cannons / Two-Handed Polearm Grip
        final armSwingL = isSup ? 0.04 * s1 : -0.14 * s1;
        final armSwingR = isSup ? 0.04 * s1 : 0.14 * s1;
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroShoulderL],
          localPitch: armSwingL,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroElbowL],
          dLx: isSup ? 0.12 : 0.04,
          dLy: isSup ? 0.24 : 0.0,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroForearmCannonL],
          dLx: isSup ? 0.06 : -0.04 * c1,
          aux: c1 > 0 ? 1.0 : 0.4,
        );

        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroShoulderR],
          localPitch: armSwingR,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroElbowR],
          dLx: isSup ? -0.14 : 0.04,
          dLy: isSup ? -0.12 : 0.0,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroForearmCannonR],
          dLx: isSup ? -0.22 : 0.04 * c1,
          aux: c1 <= 0 ? 1.0 : 0.4,
        );

        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroTwoHandedPolearmGrip],
          dLz: 0.03 * s1,
          localPitch: -0.24 + 0.04 * s1,
          aux: heartPulse,
        );

        // Legs (Solo/Supreme stride vs Mounted saddle flank coupling)
        final strideL = isMounted ? 0.14 : (isSup ? 0.12 * s1 : 0.28 * s1);
        final strideR = isMounted ? 0.14 : (isSup ? -0.12 * s1 : -0.28 * s1);
        final liftL = isMounted ? 0.08 : _hermite01(math.max(0.0, c1)) * 0.12;
        final liftR = isMounted ? 0.08 : _hermite01(math.max(0.0, -c1)) * 0.12;

        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroHipL],
          dLy: isMounted ? -0.10 : 0.0,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroKneeCapL],
          dLx: strideL * 0.55,
          dLy: isMounted ? -0.16 : 0.0,
          dLz: liftL * 0.65,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroAnkleBootL],
          dLx: strideL * 0.45,
          dLy: isMounted ? -0.06 : 0.0,
          dLz: isMounted ? 0.18 : liftL * 0.35,
        );

        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroHipR],
          dLy: isMounted ? 0.10 : 0.0,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroKneeCapR],
          dLx: strideR * 0.55,
          dLy: isMounted ? 0.16 : 0.0,
          dLz: liftR * 0.65,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _heroSchema[bHeroAnkleBootR],
          dLx: strideR * 0.45,
          dLy: isMounted ? 0.06 : 0.0,
          dLz: isMounted ? 0.18 : liftR * 0.35,
        );
      }
    }

    // 2. `vulcanoBuilder` (`bld_cyborg` — 8x8 suspension + 4-joint dorsal crane DP)
    _precomputeDampedWaveChain(
      segments: 4,
      rootAmp: 0.07,
      damping: 0.88,
      phaseLagSteps: 7,
      secondaryHarmonic: 0.015,
    );
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final frameBase = (CyborgRigId.vulcanoBuilder.index * kPhaseSteps + p) * kRigStride;
      final rumble = 0.018 * math.sin(rad * 4.0);
      final magmaPulse = 0.86 + 0.14 * math.sin(rad * 2.0);
      _commitBoneDp(
        frameBase: frameBase,
        spec: _vulcanoSchema[bVulcanoChassis8x8],
        dLz: rumble,
        aux: magmaPulse,
      );
      for (var ax = 0; ax < 4; ax++) {
        final susp = 0.028 * math.sin(rad * 2.0 + ax * 1.15);
        _commitBoneDp(
          frameBase: frameBase,
          spec: _vulcanoSchema[bVulcanoAxle0 + ax],
          dLz: susp,
          aux: rad * 2.0,
        );
      }
      _commitBoneDp(
        frameBase: frameBase,
        spec: _vulcanoSchema[bVulcanoCrucibleBed],
        aux: magmaPulse,
      );
      final c0 = _waveMemo[p];
      final c1 = _waveMemo[kPhaseSteps + p];
      final c2 = _waveMemo[2 * kPhaseSteps + p];
      final c3 = _waveMemo[3 * kPhaseSteps + p];
      _commitBoneDp(
        frameBase: frameBase,
        spec: _vulcanoSchema[bVulcanoCraneBase],
        localYaw: c0 * 1.4,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _vulcanoSchema[bVulcanoCraneBoom],
        dLz: c1 * 0.9,
        localPitch: c1 * 0.5,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _vulcanoSchema[bVulcanoCraneForearm],
        dLz: c2 * 0.8,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _vulcanoSchema[bVulcanoDualPincer],
        dLz: c3 * 0.6,
        aux: 0.55 + 0.45 * math.sin(rad * 2.0).abs(),
      );
    }

    // 3. `fenrirMount` (`mnt_cyborg` — V8 vibration + open jaw + 3-seg tail + quadruped trot)
    _precomputeDampedWaveChain(
      segments: 3,
      rootAmp: 0.09,
      damping: 1.18,
      phaseLagSteps: 6,
      secondaryHarmonic: 0.02,
    );
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final frameBase = (CyborgRigId.fenrirMount.index * kPhaseSteps + p) * kRigStride;
      final gallopBob = 0.035 * math.sin(rad * 2.0);
      final v8Rumble = 0.022 * math.sin(rad * 6.0);
      _commitBoneDp(
        frameBase: frameBase,
        spec: _fenrirSchema[bFenrirSpine],
        dLz: gallopBob,
        localPitch: 0.04 * math.cos(rad),
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _fenrirSchema[bFenrirV8Block],
        dLz: v8Rumble,
        aux: 0.85 + 0.15 * math.sin(rad * 4.0),
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _fenrirSchema[bFenrirNeck],
        localPitch: -0.04 * math.sin(rad),
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _fenrirSchema[bFenrirSkull],
        aux: 0.88 + 0.12 * math.sin(rad * 2.0),
      );
      // Ferocious thermal mandible opening
      final jawOpen = 0.05 + 0.05 * (0.5 + 0.5 * math.sin(rad * 2.0));
      _commitBoneDp(
        frameBase: frameBase,
        spec: _fenrirSchema[bFenrirMandible],
        dLz: -jawOpen,
        aux: jawOpen,
      );
      // 3-segment mechanical wolf tail
      for (var t = 0; t < 3; t++) {
        final w = _waveMemo[t * kPhaseSteps + p];
        _commitBoneDp(
          frameBase: frameBase,
          spec: _fenrirSchema[bFenrirTail0 + t],
          dLy: w * (0.7 + t * 0.4),
          dLz: w.abs() * 0.25,
        );
      }
      // Diagonal trot/gallop pairs: (FL, HR) in phase `rad`, (FR, HL) in phase `rad + π`
      const phases = <double>[0.0, math.pi, math.pi, 0.0];
      const hipIndices = <int>[
        bFenrirShoulderFL,
        bFenrirShoulderFR,
        bFenrirHipHL,
        bFenrirHipHR,
      ];
      for (var leg = 0; leg < 4; leg++) {
        final lr = rad + phases[leg];
        final stride = 0.24 * math.sin(lr);
        final lift = _hermite01(math.max(0.0, math.cos(lr))) * 0.14;
        final hIdx = hipIndices[leg];
        _commitBoneDp(frameBase: frameBase, spec: _fenrirSchema[hIdx]);
        _commitBoneDp(
          frameBase: frameBase,
          spec: _fenrirSchema[hIdx + 1],
          dLx: stride * 0.52,
          dLz: lift * 0.65,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _fenrirSchema[hIdx + 2],
          dLx: stride * 0.48,
          dLz: lift * 0.35 - gallopBob,
        );
      }
    }

    // 4. `chimeraMonster` (`mon_cyborg` — 6-segment dorsal scorpion tail whip DP + slash claws + flame recoil)
    _precomputeDampedWaveChain(
      segments: 7,
      rootAmp: 0.065,
      damping: 1.12,
      phaseLagSteps: 5,
      secondaryHarmonic: 0.016,
    );
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final s1 = math.sin(rad);
      final c1 = math.cos(rad);
      final frameBase = (CyborgRigId.chimeraMonster.index * kPhaseSteps + p) * kRigStride;
      final prowlBob = 0.03 * math.sin(rad * 2.0);
      final flameJet = 0.82 + 0.18 * math.sin(rad * 3.0);

      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraThorax],
        dLz: prowlBob,
        localPitch: 0.06 + 0.03 * s1,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraSkull],
        dLz: -0.02 * s1,
        aux: flameJet,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraFlameCannon],
        dLx: -0.04 * math.sin(rad * 2.0).abs(),
        aux: flameJet,
      );

      // Alternating incandescent triple fore-claws
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraForeArmL],
        dLx: 0.14 * s1,
        dLz: 0.08 * math.max(0.0, c1),
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraFireClawsL],
        dLx: 0.16 * s1,
        dLz: 0.06 * math.max(0.0, c1),
        aux: flameJet,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraForeArmR],
        dLx: -0.14 * s1,
        dLz: 0.08 * math.max(0.0, -c1),
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraFireClawsR],
        dLx: -0.16 * s1,
        dLz: 0.06 * math.max(0.0, -c1),
        aux: flameJet,
      );

      // Digitigrade hind legs
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraHindLegL],
        dLx: -0.16 * s1,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraHindFootL],
        dLx: -0.10 * s1,
        dLz: _hermite01(math.max(0.0, -c1)) * 0.10,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraHindLegR],
        dLx: 0.16 * s1,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _chimeraSchema[bChimeraHindFootR],
        dLx: 0.10 * s1,
        dLz: _hermite01(math.max(0.0, c1)) * 0.10,
      );

      // 6-segment scorpion tail + incandescent stinger arching over dorsum!
      for (var seg = 0; seg < 7; seg++) {
        final w = _waveMemo[seg * kPhaseSteps + p];
        _commitBoneDp(
          frameBase: frameBase,
          spec: _chimeraSchema[bChimeraTailSeg0 + seg],
          dLx: w * 0.32,
          dLy: w * 0.55,
          dLz: w * 0.35,
          aux: flameJet,
        );
      }
    }

    // 5. `centurionMech` (`mac_cyborg` — reverse-knee digitigrade stride + 360° torso + Gatling recoil)
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final s1 = math.sin(rad);
      final frameBase = (CyborgRigId.centurionMech.index * kPhaseSteps + p) * kRigStride;
      // Heavy mech double-frequency weight transfer
      final stompBob = -0.045 * math.cos(rad * 2.0).abs();

      _commitBoneDp(
        frameBase: frameBase,
        spec: _centurionSchema[bMechPelvisGyro],
        dLz: stompBob,
        dLy: 0.035 * s1,
      );

      // Left & Right reverse-knee digitigrade legs (`Hip -> Forward Thigh Knee -> Rearward Reverse Hock/Ankle -> 3-Toe Foot`)
      for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
        final lr = rad + (sideIdx == 0 ? 0.0 : math.pi);
        final stride = 0.28 * math.sin(lr);
        final lift = _hermite01(math.max(0.0, math.cos(lr))) * 0.16;
        final baseBone = sideIdx == 0 ? bMechHipL : bMechHipR;
        _commitBoneDp(frameBase: frameBase, spec: _centurionSchema[baseBone]);
        _commitBoneDp(
          frameBase: frameBase,
          spec: _centurionSchema[baseBone + 1],
          dLx: stride * 0.45,
          dLz: lift * 0.55,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _centurionSchema[baseBone + 2],
          dLx: stride * 0.35,
          dLz: lift * 0.45,
        );
        _commitBoneDp(
          frameBase: frameBase,
          spec: _centurionSchema[baseBone + 3],
          dLx: stride * 0.20,
          dLz: -stompBob,
        );
      }

      _commitBoneDp(
        frameBase: frameBase,
        spec: _centurionSchema[bMechUpperTorsoTurret],
        dLz: 0.015 * math.sin(rad * 2.0),
      );
      _commitBoneDp(frameBase: frameBase, spec: _centurionSchema[bMechForwardCanopy]);
      _commitBoneDp(frameBase: frameBase, spec: _centurionSchema[bMechMissilePodL]);
      _commitBoneDp(frameBase: frameBase, spec: _centurionSchema[bMechMissilePodR]);

      // Alternating Gatling recoil & rotary barrel angle `aux`
      final recoilL = -0.05 * math.max(0.0, s1);
      final recoilR = -0.05 * math.max(0.0, -s1);
      _commitBoneDp(frameBase: frameBase, spec: _centurionSchema[bMechUpperArmL]);
      _commitBoneDp(
        frameBase: frameBase,
        spec: _centurionSchema[bMechGatlingArmL],
        dLx: recoilL,
        aux: rad * 4.0,
      );
      _commitBoneDp(frameBase: frameBase, spec: _centurionSchema[bMechUpperArmR]);
      _commitBoneDp(
        frameBase: frameBase,
        spec: _centurionSchema[bMechGatlingArmR],
        dLx: recoilR,
        aux: -rad * 4.0,
      );
    }

    // 6. `valkyrieGunship` (`air_cyborg` — pitch/bank hover + counter-rotating coaxial 4-blade rotors)
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final frameBase = (CyborgRigId.valkyrieGunship.index * kPhaseSteps + p) * kRigStride;
      final hoverZ = 0.08 * math.sin(rad);
      final pitch = 0.06 + 0.025 * math.cos(rad);
      final bankSway = 0.04 * math.sin(rad);

      _commitBoneDp(
        frameBase: frameBase,
        spec: _gunshipSchema[bGunshipFuselage],
        dLz: hoverZ,
        localPitch: pitch,
        localYaw: bankSway * 0.4,
        aux: bankSway,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _gunshipSchema[bGunshipChinCannon],
        localYaw: 0.18 * math.sin(rad),
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _gunshipSchema[bGunshipStubWingL],
        dLz: bankSway * 0.5,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _gunshipSchema[bGunshipStubWingR],
        dLz: -bankSway * 0.5,
      );
      _commitBoneDp(frameBase: frameBase, spec: _gunshipSchema[bGunshipTwinTailH]);
      _commitBoneDp(frameBase: frameBase, spec: _gunshipSchema[bGunshipCoaxialMast]);
      _commitBoneDp(
        frameBase: frameBase,
        spec: _gunshipSchema[bGunshipUpperRotor],
        aux: rad * 3.0,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _gunshipSchema[bGunshipLowerRotor],
        aux: -rad * 3.0 + 0.39,
      );
    }

    // 7. `ragnarokPolearm` (`ult_cyborg`)
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final frameBase = (CyborgRigId.ragnarokPolearm.index * kPhaseSteps + p) * kRigStride;
      final hover = 0.08 * math.sin(rad);
      final glow = 0.88 + 0.12 * math.sin(rad * 2.0);
      _commitBoneDp(
        frameBase: frameBase,
        spec: _ragnarokSchema[bUltShaftCore],
        dLz: hover,
        aux: glow,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _ragnarokSchema[bUltGyroRingFront],
        aux: rad * 2.0,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _ragnarokSchema[bUltGyroRingRear],
        aux: -rad * 2.0,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _ragnarokSchema[bUltCrescentHead],
        aux: glow,
      );
      _commitBoneDp(
        frameBase: frameBase,
        spec: _ragnarokSchema[bUltButtSpike],
        aux: glow,
      );
    }

    // 8. Active Structures (`vulcanTurret`, `valkyrieHelipad`, `thermoCrystal`, `valhallaBastion`)
    for (var p = 0; p < kPhaseSteps; p++) {
      final rad = (p / kPhaseSteps) * (2.0 * math.pi);
      final pulse = 0.86 + 0.14 * math.sin(rad * 2.0);

      // `wep_cyborg`
      final wepBase = (CyborgRigId.vulcanTurret.index * kPhaseSteps + p) * kRigStride;
      _commitBoneDp(frameBase: wepBase, spec: _vulcanTurretSchema[bWepPedestal]);
      _commitBoneDp(
        frameBase: wepBase,
        spec: _vulcanTurretSchema[bWepTurretRing],
        aux: pulse,
      );
      _commitBoneDp(
        frameBase: wepBase,
        spec: _vulcanTurretSchema[bWepGatlingL],
        dLx: -0.025 * math.sin(rad * 4.0).abs(),
        aux: rad * 4.0,
      );
      _commitBoneDp(
        frameBase: wepBase,
        spec: _vulcanTurretSchema[bWepGatlingR],
        dLx: -0.025 * math.cos(rad * 4.0).abs(),
        aux: -rad * 4.0,
      );
      _commitBoneDp(
        frameBase: wepBase,
        spec: _vulcanTurretSchema[bWepCentralBarrel],
        aux: rad * 2.0,
      );
      _commitBoneDp(frameBase: wepBase, spec: _vulcanTurretSchema[bWepSamPodL], aux: pulse);
      _commitBoneDp(frameBase: wepBase, spec: _vulcanTurretSchema[bWepSamPodR], aux: pulse);

      // `rea_cyborg`
      final reaBase = (CyborgRigId.valkyrieHelipad.index * kPhaseSteps + p) * kRigStride;
      _commitBoneDp(frameBase: reaBase, spec: _helipadSchema[bReaOctagonalDeck], aux: pulse);
      _commitBoneDp(frameBase: reaBase, spec: _helipadSchema[bReaRadarMast]);
      _commitBoneDp(
        frameBase: reaBase,
        spec: _helipadSchema[bReaParabolicDish],
        localYaw: rad,
        aux: rad,
      );
      _commitBoneDp(frameBase: reaBase, spec: _helipadSchema[bReaTankA], aux: pulse);
      _commitBoneDp(frameBase: reaBase, spec: _helipadSchema[bReaTankB], aux: pulse);

      // `str_crystal_cyborg`
      final cryBase = (CyborgRigId.thermoCrystal.index * kPhaseSteps + p) * kRigStride;
      final gripPulse = 0.025 * math.sin(rad * 2.0);
      _commitBoneDp(frameBase: cryBase, spec: _crystalSchema[bCryThermalWell], aux: pulse);
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryArachnidClaw0],
        dLx: gripPulse,
        dLy: -gripPulse,
      );
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryArachnidClaw1],
        dLx: -gripPulse,
        dLy: -gripPulse,
      );
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryArachnidClaw2],
        dLx: -gripPulse,
        dLy: gripPulse,
      );
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryArachnidClaw3],
        dLx: gripPulse,
        dLy: gripPulse,
      );
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryRubyOctahedron],
        dLz: 0.08 * math.sin(rad),
        aux: rad,
      );
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryGyroPlasmaA],
        aux: 0.62 + 0.10 * math.sin(rad),
      );
      _commitBoneDp(
        frameBase: cryBase,
        spec: _crystalSchema[bCryGyroPlasmaB],
        aux: -0.62 + 0.10 * math.cos(rad),
      );

      // `bas_cyborg`
      final basBase = (CyborgRigId.valhallaBastion.index * kPhaseSteps + p) * kRigStride;
      _commitBoneDp(frameBase: basBase, spec: _bastionSchema[bBasFoundation], aux: pulse);
      for (var st = 0; st < 3; st++) {
        final plumePhase = ((p / kPhaseSteps) + st * 0.33) % 1.0;
        _commitBoneDp(
          frameBase: basBase,
          spec: _bastionSchema[bBasSmokestack0 + st],
          aux: plumePhase,
        );
      }
      for (var sl = 0; sl < 4; sl++) {
        final siloPulse = 0.80 + 0.20 * math.sin(rad * 2.0 + sl * 0.85);
        _commitBoneDp(
          frameBase: basBase,
          spec: _bastionSchema[bBasArterialSiloNW + sl],
          aux: siloPulse,
        );
      }
      _commitBoneDp(
        frameBase: basBase,
        spec: _bastionSchema[bBasFurnaceMaw],
        aux: 0.84 + 0.16 * math.sin(rad * 3.0),
      );
    }
  }
}

/// High-level Zero-GC 3D Rigging & Volumetric Joint Helpers built on [CyborgKinematicDpTable].
class CyborgSkeletalRig3D {
  static const Color crimson = Color(0xFFFF3D71);
  static const Color forgeAmber = Color(0xFFFB923C);
  static const Color solarCore = Color(0xFFFEF08A);
  static const Color warChrome = Color(0xFFCBD5E1);
  static const Color brightChrome = Color(0xFFE2E8F0);
  static const Color titaniumMid = Color(0xFF3F3F46);
  static const Color titaniumDark = Color(0xFF27272A);
  static const Color obsidian = Color(0xFF18181B);

  /// Draws an incandescent gyroscopic circular ring oriented perpendicular to a 3D shaft axis `(dirX, dirY)`.
  static void drawIncandescentGyroRing3D(
    Canvas canvas, {
    required Offset center,
    required Offset shaftDir,
    required double radius,
    double thickness = 2.4,
  }) {
    final angle = math.atan2(shaftDir.dy, shaftDir.dx) + math.pi * 0.5;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final outerRect = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 2.1,
      height: radius * 0.92,
    );
    Iso3D.strokeOval(
      canvas,
      outerRect.inflate(1.2),
      Iso3D.withAlpha(crimson, 0.52),
      thickness + 1.8,
    );
    Iso3D.strokeOval(
      canvas,
      outerRect,
      forgeAmber,
      thickness,
    );
    Iso3D.strokeOval(
      canvas,
      outerRect,
      solarCore,
      thickness * 0.45,
    );
    canvas.restore();
  }

  /// Draws the signature 1:1 **Alabarda Termo-Cinética "Ragnarok-Prime"** (`ult_cyborg` / `3 Estado Supremo`)
  /// between `buttPt` and `spearTipPt`, with 2 circular glowing orange-fire gyroscopic rings,
  /// cutout giant crescent blade (`#FB923C` -> `#FEF08A` -> `#FFFFFF`), forward spearhead,
  /// and incandescent conical rear butt-spike.
  static void drawRagnarokPrimePolearm3D(
    Canvas canvas, {
    required Offset buttPt,
    required Offset rearRingPt,
    required Offset frontRingPt,
    required Offset bladeBasePt,
    required Offset spearTipPt,
    required Offset crescentApexPt,
    required Offset crescentBellyPt,
    required Offset crescentHeelPt,
    required Offset backFlukePt,
    required bool headInFront,
    double scale = 1.0,
  }) {
    final delta = spearTipPt - buttPt;
    final dist = delta.distance;
    final dir = dist > 0.5 ? delta / dist : const Offset(1.0, 0.0);
    final perp = Offset(-dir.dy, dir.dx);

    void drawRearButtSpike() {
      final spikeTip = buttPt - dir * (4.2 * scale);
      final spikeL = buttPt + perp * (2.2 * scale);
      final spikeR = buttPt - perp * (2.2 * scale);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(spikeTip.dx, spikeTip.dy)
        ..lineTo(spikeL.dx, spikeL.dy)
        ..lineTo(spikeR.dx, spikeR.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, forgeAmber);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, solarCore, 1.1 * scale, round: true);
      Iso3D.drawLineRound(canvas, buttPt, spikeTip, Colors.white, 0.9 * scale);
    }

    void drawShaftAndTwoGyroRings() {
      drawIncandescentGyroRing3D(
        canvas,
        center: rearRingPt,
        shaftDir: dir,
        radius: 4.4 * scale,
        thickness: 2.0 * scale,
      );
      Iso3D.drawLineRound(canvas, buttPt, bladeBasePt, titaniumDark, 3.8 * scale);
      Iso3D.drawLineRound(canvas, buttPt, bladeBasePt, warChrome, 1.6 * scale);
      // Segmented orange thermal bands along polearm shaft
      for (final t in const <double>[0.26, 0.52, 0.76]) {
        final segPt = Offset(
          buttPt.dx + (bladeBasePt.dx - buttPt.dx) * t,
          buttPt.dy + (bladeBasePt.dy - buttPt.dy) * t,
        );
        Iso3D.fillCircle(canvas, segPt, 1.5 * scale, forgeAmber);
      }
      drawIncandescentGyroRing3D(
        canvas,
        center: frontRingPt,
        shaftDir: dir,
        radius: 5.2 * scale,
        thickness: 2.3 * scale,
      );
    }

    void drawCrescentBladeAndSpearhead() {
      // Back armor fluke opposite crescent
      Iso3D.scratchPath
        ..reset()
        ..moveTo(bladeBasePt.dx, bladeBasePt.dy)
        ..lineTo(backFlukePt.dx, backFlukePt.dy)
        ..lineTo(
          (bladeBasePt.dx + spearTipPt.dx) * 0.52,
          (bladeBasePt.dy + spearTipPt.dy) * 0.52,
        )
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, forgeAmber);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, solarCore, 1.0 * scale, round: true);

      // Giant curved crescent halberd blade with hollow dark-titanium cutout!
      Iso3D.scratchPath
        ..reset()
        ..moveTo(bladeBasePt.dx, bladeBasePt.dy)
        ..lineTo(crescentApexPt.dx, crescentApexPt.dy)
        ..quadraticBezierTo(
          crescentBellyPt.dx,
          crescentBellyPt.dy,
          crescentHeelPt.dx,
          crescentHeelPt.dy,
        )
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, forgeAmber);
      Iso3D.strokePath(
        canvas,
        Iso3D.scratchPath,
        solarCore,
        2.0 * scale,
        round: true,
      );

      // Inner dark-titanium frame & hollow cutout window inside crescent blade
      final cutA = Offset(
        bladeBasePt.dx * 0.48 + crescentApexPt.dx * 0.52,
        bladeBasePt.dy * 0.48 + crescentApexPt.dy * 0.52,
      );
      final cutB = Offset(
        bladeBasePt.dx * 0.35 + crescentBellyPt.dx * 0.65,
        bladeBasePt.dy * 0.35 + crescentBellyPt.dy * 0.65,
      );
      final cutC = Offset(
        bladeBasePt.dx * 0.52 + crescentHeelPt.dx * 0.48,
        bladeBasePt.dy * 0.52 + crescentHeelPt.dy * 0.48,
      );
      Iso3D.scratchPathB
        ..reset()
        ..moveTo(cutA.dx, cutA.dy)
        ..quadraticBezierTo(cutB.dx, cutB.dy, cutC.dx, cutC.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPathB, titaniumDark);
      Iso3D.strokePath(canvas, Iso3D.scratchPathB, warChrome, 0.9 * scale, round: true);

      // White-hot outer cutting edge gleam (`#FB923C -> #FEF08A -> #FFFFFF`)
      Iso3D.scratchPath
        ..reset()
        ..moveTo(crescentApexPt.dx, crescentApexPt.dy)
        ..quadraticBezierTo(
          crescentBellyPt.dx,
          crescentBellyPt.dy,
          crescentHeelPt.dx,
          crescentHeelPt.dy,
        );
      Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 1.15 * scale, round: true);

      // Forward incandescent spearhead tip
      final spL = bladeBasePt + perp * (2.5 * scale);
      final spR = bladeBasePt - perp * (2.5 * scale);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(spearTipPt.dx, spearTipPt.dy)
        ..lineTo(spL.dx, spL.dy)
        ..lineTo(spR.dx, spR.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, forgeAmber);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, solarCore, 1.3 * scale, round: true);
      Iso3D.drawLineRound(canvas, bladeBasePt, spearTipPt, Colors.white, 1.1 * scale);
      Iso3D.fillCircle(canvas, bladeBasePt, 2.0 * scale, forgeAmber);
      Iso3D.fillCircle(canvas, bladeBasePt, 1.0 * scale, solarCore);
    }

    if (headInFront) {
      drawRearButtSpike();
      drawShaftAndTwoGyroRings();
      drawCrescentBladeAndSpearhead();
    } else {
      drawCrescentBladeAndSpearhead();
      drawShaftAndTwoGyroRings();
      drawRearButtSpike();
    }
  }
}
