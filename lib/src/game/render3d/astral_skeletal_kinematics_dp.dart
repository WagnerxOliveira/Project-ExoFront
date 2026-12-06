import 'dart:math' as math;
import 'dart:typed_data';

/// Hierarchical 3D Skeletal Rigging & Bottom-Up Dynamic Programming Kinematics Engine
/// for **Zha'Kael & Conclave Astral de Veyr (`FactionId.astralAlien`)**.
///
/// ### Algorithmic Guarantees (`AGENTS.md` Permanent Complexity Law)
/// - **Overlapping Subproblems (`Tree-DP`):** Every articulated chain (`Root -> Spine ->
///   Shoulder/Hip -> Elbow/Knee -> Tarsus/Claws`, 7-segment *Leviatã* traveling wave,
///   4-zone *Arraia Nebulosa-X* wing-rib propagation + 4-node whip tail, 3-arm `2-Bone IK`
///   of *Acólito-9*, `120°` tri-pedal `2-Bone IK` gait of *Arconte-Veyr*, and nested
///   3-ring precession of *Estrela de Veyr*) satisfies the topological recurrence:
///   `T_world[p][b] = T_world[p][parent(b)] ⊕ T_local(b, p)` with `parent(b) < b`.
/// - **Contiguous Bottom-Up Tabulation (`Float64List` — Zero Heap / Zero GC):**
///   All 12 astral archetypes across `kPhaseCount = 64` periodic phases are tabulated
///   once into a single flat `Float64List` (`6` fields per joint: `lx, ly, lz, rx, ry, rz`),
///   giving **`O(1)` worst-case and best-case indexed lookup** and `0 bytes` allocated
///   per frame at `60–144 FPS`.
/// - **Deterministic Core Isolation:** Pure client `render3d` visual kinematics; never
///   mutates `packages/exofront_core`, `Fix32` (`Q16.16`), `stateHashHex`, or `b1f361fa`.
enum AstralRigArchetype {
  hierarchSolo,
  hierarchMounted,
  weaverAcolyte,
  celestialManta,
  voidLeviathan,
  archonTripod,
  aurigaCruiser,
  quasarScepter,
  zenithPinnacle,
  plasmaRingMatrix,
  quasarCrystalSocket,
  voidPrismPillar,
}

/// Immutable topological descriptor of a single 3D bone in an [AstralRigArchetype].
/// Every non-root bone (`index > 0`) strictly satisfies `0 <= parentIndex < index`.
class AstralBoneSpec {
  final int index;
  final int parentIndex;
  final String name;
  final double restDx;
  final double restDy;
  final double restDz;

  const AstralBoneSpec({
    required this.index,
    required this.parentIndex,
    required this.name,
    required this.restDx,
    required this.restDy,
    required this.restDz,
  });

  double get restLength =>
      math.sqrt(restDx * restDx + restDy * restDy + restDz * restDz);
}

class AstralSkeletalKinematicsDp {
  AstralSkeletalKinematicsDp._();

  /// Number of discrete periodic phases in `[0, 2π)` (power of two for `& 63` wrap).
  static const int kPhaseCount = 64;
  static const int kPhaseMask = kPhaseCount - 1;

  /// Fields per bone per phase: `[0]=lx, [1]=ly, [2]=lz, [3]=rx, [4]=ry, [5]=rz`.
  static const int kJointStride = 6;
  static const int fLx = 0;
  static const int fLy = 1;
  static const int fLz = 2;
  static const int fRx = 3;
  static const int fRy = 4;
  static const int fRz = 5;

  static const double _twoPi = 2.0 * math.pi;
  static const double _invTwoPi = 1.0 / _twoPi;

  // --- Bone Index Constants per Archetype ---

  // 1 & 2. `hierarchSolo` & `hierarchMounted` (24 bones)
  static const int heroPelvisRoot = 0;
  static const int heroSpineThorax = 1;
  static const int heroCraniumHead = 2;
  static const int heroStellarHalo = 3;
  static const int heroMantleLeft = 4;
  static const int heroMantleRight = 5;
  static const int heroPauldronLeft = 6;
  static const int heroPauldronRight = 7;
  static const int heroShoulderLeft = 8;
  static const int heroElbowLeft = 9;
  static const int heroHandLeft = 10;
  static const int heroShoulderRight = 11;
  static const int heroElbowRight = 12;
  static const int heroHandRight = 13;
  static const int heroScepterCollar = 14;
  static const int heroScepterCrown = 15;
  static const int heroHipLeft = 16;
  static const int heroKneeLeft = 17;
  static const int heroHockLeft = 18;
  static const int heroFootLeft = 19;
  static const int heroHipRight = 20;
  static const int heroKneeRight = 21;
  static const int heroHockRight = 22;
  static const int heroFootRight = 23;

  // 3. `weaverAcolyte` (`bld_alien` — 11 bones, 3 x 2-Bone IK arms)
  static const int bldCoreSphere = 0;
  static const int bldWeaveFocus = 1;
  static const int bldShoulderLeft = 2;
  static const int bldElbowLeft = 3;
  static const int bldPincerLeft = 4;
  static const int bldShoulderVentral = 5;
  static const int bldElbowVentral = 6;
  static const int bldPincerVentral = 7;
  static const int bldShoulderRight = 8;
  static const int bldElbowRight = 9;
  static const int bldPincerRight = 10;

  // 4. `celestialManta` (`mnt_alien` — 12 bones: spine + 2x3 wing wave + 4-node whip tail)
  static const int mntSpineRoot = 0;
  static const int mntCephalicHead = 1;
  static const int mntWingInnerL = 2;
  static const int mntWingMidL = 3;
  static const int mntWingTipL = 4;
  static const int mntWingInnerR = 5;
  static const int mntWingMidR = 6;
  static const int mntWingTipR = 7;
  static const int mntTailNode1 = 8;
  static const int mntTailNode2 = 9;
  static const int mntTailNode3 = 10;
  static const int mntTailTip = 11;

  // 5. `voidLeviathan` (`mon_alien` — 10 bones: 7 spine segments + 3 trifurcated tail tips)
  static const int monHeadSeg0 = 0;
  static const int monSeg1 = 1;
  static const int monSeg2 = 2;
  static const int monSeg3 = 3;
  static const int monSeg4 = 4;
  static const int monSeg5 = 5;
  static const int monSeg6TailBase = 6;
  static const int monTailCenter = 7;
  static const int monTailFlankL = 8;
  static const int monTailFlankR = 9;

  // 6. `archonTripod` (`mac_alien` — 11 bones: core + 3x3 IK legs + turret cradle)
  static const int macCorePod = 0;
  static const int macHip0 = 1;
  static const int macKnee0 = 2;
  static const int macFoot0 = 3;
  static const int macHip1 = 4;
  static const int macKnee1 = 5;
  static const int macFoot1 = 6;
  static const int macHip2 = 7;
  static const int macKnee2 = 8;
  static const int macFoot2 = 9;
  static const int macTurretDome = 10;

  // 7. `aurigaCruiser` (`air_alien` — 7 bones)
  static const int airHullRoot = 0;
  static const int airScytheProwL = 1;
  static const int airScytheProwR = 2;
  static const int airNacelleL = 3;
  static const int airNacelleR = 4;
  static const int airCommandBridge = 5;
  static const int airSternIonCore = 6;

  // 8. `quasarScepter` (`ult_alien` — 7 bones)
  static const int ultCoreSingularity = 0;
  static const int ultConicalPommel = 1;
  static const int ultMedianNodeRing = 2;
  static const int ultCrescentCradle = 3;
  static const int ultGyroOuter = 4;
  static const int ultGyroMid = 5;
  static const int ultGyroInner = 6;

  // 9. `zenithPinnacle` (`bas_alien` — 5 bones)
  static const int basTerraceRoot = 0;
  static const int basPortalVortex = 1;
  static const int basRingCollar = 2;
  static const int basRingUpperA = 3;
  static const int basRingUpperB = 4;

  // 10. `plasmaRingMatrix` (`rea_alien` — 7 bones: platform + 6 plasma cylinders)
  static const int reaPlatformRoot = 0;
  static const int reaCylinder0 = 1;
  static const int reaCylinder1 = 2;
  static const int reaCylinder2 = 3;
  static const int reaCylinder3 = 4;
  static const int reaCylinder4 = 5;
  static const int reaCylinder5 = 6;

  // 11. `quasarCrystalSocket` (`str_crystal_alien` — 5 bones: socket + main crystal + 3 shards)
  static const int crySocketRoot = 0;
  static const int cryMainOctahedron = 1;
  static const int cryShard0 = 2;
  static const int cryShard1 = 3;
  static const int cryShard2 = 4;

  // 12. `voidPrismPillar` (`wep_alien` — 5 bones: obelisk + cradle + prism + twin cones)
  static const int wepObeliskRoot = 0;
  static const int wepTurretCradle = 1;
  static const int wepVoidPrism = 2;
  static const int wepEmitterConeL = 3;
  static const int wepEmitterConeR = 4;

  /// Canonical topological DAG (`parentIndex < index`) for all 12 Astral archetypes.
  static const List<List<AstralBoneSpec>> rigSpecs = <List<AstralBoneSpec>>[
    // 0: hierarchSolo
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'PelvisRoot', restDx: 0.0, restDy: 0.0, restDz: 0.48),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'SpineThorax', restDx: 0.02, restDy: 0.0, restDz: 0.56),
      AstralBoneSpec(index: 2, parentIndex: 1, name: 'CraniumHead', restDx: 0.06, restDy: 0.0, restDz: 0.34),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'StellarHalo', restDx: -0.06, restDy: 0.0, restDz: 0.48),
      AstralBoneSpec(index: 4, parentIndex: 1, name: 'MantleLeft', restDx: -0.24, restDy: -0.34, restDz: -0.10),
      AstralBoneSpec(index: 5, parentIndex: 1, name: 'MantleRight', restDx: -0.24, restDy: 0.34, restDz: -0.10),
      AstralBoneSpec(index: 6, parentIndex: 1, name: 'PauldronLeft', restDx: -0.04, restDy: -0.86, restDz: 0.24),
      AstralBoneSpec(index: 7, parentIndex: 1, name: 'PauldronRight', restDx: -0.04, restDy: 0.86, restDz: 0.24),
      AstralBoneSpec(index: 8, parentIndex: 1, name: 'ShoulderLeft', restDx: 0.02, restDy: -0.58, restDz: 0.12),
      AstralBoneSpec(index: 9, parentIndex: 8, name: 'ElbowLeft', restDx: 0.14, restDy: -0.20, restDz: -0.26),
      AstralBoneSpec(index: 10, parentIndex: 9, name: 'HandLeft', restDx: 0.24, restDy: -0.08, restDz: -0.24),
      AstralBoneSpec(index: 11, parentIndex: 1, name: 'ShoulderRight', restDx: 0.02, restDy: 0.58, restDz: 0.12),
      AstralBoneSpec(index: 12, parentIndex: 11, name: 'ElbowRight', restDx: 0.16, restDy: 0.18, restDz: -0.24),
      AstralBoneSpec(index: 13, parentIndex: 12, name: 'HandRight', restDx: 0.24, restDy: 0.06, restDz: -0.18),
      AstralBoneSpec(index: 14, parentIndex: 13, name: 'ScepterCollar', restDx: 0.44, restDy: -0.06, restDz: 0.32),
      AstralBoneSpec(index: 15, parentIndex: 14, name: 'ScepterCrown', restDx: 0.54, restDy: -0.08, restDz: 0.42),
      AstralBoneSpec(index: 16, parentIndex: 0, name: 'HipLeft', restDx: -0.02, restDy: -0.26, restDz: -0.04),
      AstralBoneSpec(index: 17, parentIndex: 16, name: 'KneeLeft', restDx: 0.16, restDy: -0.04, restDz: -0.18),
      AstralBoneSpec(index: 18, parentIndex: 17, name: 'ReverseHockLeft', restDx: -0.20, restDy: -0.02, restDz: -0.16),
      AstralBoneSpec(index: 19, parentIndex: 18, name: 'TarsusClawsLeft', restDx: 0.12, restDy: 0.0, restDz: -0.22),
      AstralBoneSpec(index: 20, parentIndex: 0, name: 'HipRight', restDx: -0.02, restDy: 0.26, restDz: -0.04),
      AstralBoneSpec(index: 21, parentIndex: 20, name: 'KneeRight', restDx: 0.16, restDy: 0.04, restDz: -0.18),
      AstralBoneSpec(index: 22, parentIndex: 21, name: 'ReverseHockRight', restDx: -0.20, restDy: 0.02, restDz: -0.16),
      AstralBoneSpec(index: 23, parentIndex: 22, name: 'TarsusClawsRight', restDx: 0.12, restDy: 0.0, restDz: -0.22),
    ],
    // 1: hierarchMounted
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'ThroneSeatRoot', restDx: -0.06, restDy: 0.0, restDz: 0.46),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'SpineThorax', restDx: 0.04, restDy: 0.0, restDz: 0.52),
      AstralBoneSpec(index: 2, parentIndex: 1, name: 'CraniumHead', restDx: 0.06, restDy: 0.0, restDz: 0.32),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'StellarHalo', restDx: -0.06, restDy: 0.0, restDz: 0.46),
      AstralBoneSpec(index: 4, parentIndex: 1, name: 'MantleLeft', restDx: -0.20, restDy: -0.32, restDz: -0.08),
      AstralBoneSpec(index: 5, parentIndex: 1, name: 'MantleRight', restDx: -0.20, restDy: 0.32, restDz: -0.08),
      AstralBoneSpec(index: 6, parentIndex: 1, name: 'PauldronLeft', restDx: -0.04, restDy: -0.82, restDz: 0.22),
      AstralBoneSpec(index: 7, parentIndex: 1, name: 'PauldronRight', restDx: -0.04, restDy: 0.82, restDz: 0.22),
      AstralBoneSpec(index: 8, parentIndex: 1, name: 'ShoulderLeft', restDx: 0.02, restDy: -0.52, restDz: 0.10),
      AstralBoneSpec(index: 9, parentIndex: 8, name: 'ElbowLeft', restDx: 0.12, restDy: -0.06, restDz: -0.24),
      AstralBoneSpec(index: 10, parentIndex: 9, name: 'HandLeft', restDx: 0.24, restDy: 0.04, restDz: -0.10),
      AstralBoneSpec(index: 11, parentIndex: 1, name: 'ShoulderRight', restDx: 0.02, restDy: 0.52, restDz: 0.10),
      AstralBoneSpec(index: 12, parentIndex: 11, name: 'ElbowRight', restDx: 0.14, restDy: 0.06, restDz: -0.22),
      AstralBoneSpec(index: 13, parentIndex: 12, name: 'HandRight', restDx: 0.24, restDy: -0.02, restDz: -0.08),
      AstralBoneSpec(index: 14, parentIndex: 13, name: 'ScepterCollar', restDx: 0.44, restDy: -0.06, restDz: 0.32),
      AstralBoneSpec(index: 15, parentIndex: 14, name: 'ScepterCrown', restDx: 0.54, restDy: -0.08, restDz: 0.40),
      AstralBoneSpec(index: 16, parentIndex: 0, name: 'SeatedHipLeft', restDx: 0.06, restDy: -0.24, restDz: -0.02),
      AstralBoneSpec(index: 17, parentIndex: 16, name: 'SeatedKneeLeft', restDx: 0.28, restDy: -0.06, restDz: -0.04),
      AstralBoneSpec(index: 18, parentIndex: 17, name: 'SeatedHockLeft', restDx: -0.06, restDy: -0.02, restDz: -0.18),
      AstralBoneSpec(index: 19, parentIndex: 18, name: 'SeatedClawsLeft', restDx: 0.14, restDy: 0.0, restDz: -0.10),
      AstralBoneSpec(index: 20, parentIndex: 0, name: 'SeatedHipRight', restDx: 0.06, restDy: 0.24, restDz: -0.02),
      AstralBoneSpec(index: 21, parentIndex: 20, name: 'SeatedKneeRight', restDx: 0.28, restDy: 0.06, restDz: -0.04),
      AstralBoneSpec(index: 22, parentIndex: 21, name: 'SeatedHockRight', restDx: -0.06, restDy: 0.02, restDz: -0.18),
      AstralBoneSpec(index: 23, parentIndex: 22, name: 'SeatedClawsRight', restDx: 0.14, restDy: 0.0, restDz: -0.10),
    ],
    // 2: weaverAcolyte (`bld_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'CoreSphereRoot', restDx: 0.0, restDy: 0.0, restDz: 0.52),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'WeaveFocalTarget', restDx: 1.18, restDy: 0.0, restDz: -0.14),
      AstralBoneSpec(index: 2, parentIndex: 0, name: 'ShoulderLeft', restDx: 0.16, restDy: -0.58, restDz: -0.08),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'ElbowLeftIK', restDx: 0.44, restDy: -0.34, restDz: -0.12),
      AstralBoneSpec(index: 4, parentIndex: 3, name: 'CrescentPincerLeft', restDx: 0.52, restDy: 0.36, restDz: 0.06),
      AstralBoneSpec(index: 5, parentIndex: 0, name: 'ShoulderVentral', restDx: 0.26, restDy: 0.0, restDz: -0.34),
      AstralBoneSpec(index: 6, parentIndex: 5, name: 'ElbowVentralIK', restDx: 0.44, restDy: -0.12, restDz: -0.22),
      AstralBoneSpec(index: 7, parentIndex: 6, name: 'CrescentPincerVentral', restDx: 0.48, restDy: 0.12, restDz: 0.24),
      AstralBoneSpec(index: 8, parentIndex: 0, name: 'ShoulderRight', restDx: 0.10, restDy: 0.60, restDz: 0.04),
      AstralBoneSpec(index: 9, parentIndex: 8, name: 'ElbowRightIK', restDx: 0.36, restDy: 0.42, restDz: 0.22),
      AstralBoneSpec(index: 10, parentIndex: 9, name: 'CrescentPincerRight', restDx: 0.48, restDy: -0.32, restDz: 0.12),
    ],
    // 3: celestialManta (`mnt_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'CarapaceSpineRoot', restDx: 0.0, restDy: 0.0, restDz: 0.26),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'CephalicHead', restDx: 0.96, restDy: 0.0, restDz: -0.02),
      AstralBoneSpec(index: 2, parentIndex: 0, name: 'InnerWingLeft', restDx: 0.26, restDy: -0.58, restDz: 0.02),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'MidWingLeft', restDx: -0.12, restDy: -0.58, restDz: 0.06),
      AstralBoneSpec(index: 4, parentIndex: 3, name: 'WingTipLeft', restDx: -0.44, restDy: -0.56, restDz: 0.08),
      AstralBoneSpec(index: 5, parentIndex: 0, name: 'InnerWingRight', restDx: 0.26, restDy: 0.58, restDz: 0.02),
      AstralBoneSpec(index: 6, parentIndex: 5, name: 'MidWingRight', restDx: -0.12, restDy: 0.58, restDz: 0.06),
      AstralBoneSpec(index: 7, parentIndex: 6, name: 'WingTipRight', restDx: -0.44, restDy: 0.56, restDz: 0.08),
      AstralBoneSpec(index: 8, parentIndex: 0, name: 'WhipTailNode1', restDx: -0.68, restDy: 0.0, restDz: -0.02),
      AstralBoneSpec(index: 9, parentIndex: 8, name: 'WhipTailNode2', restDx: -0.46, restDy: 0.0, restDz: 0.06),
      AstralBoneSpec(index: 10, parentIndex: 9, name: 'WhipTailNode3', restDx: -0.44, restDy: 0.0, restDz: 0.12),
      AstralBoneSpec(index: 11, parentIndex: 10, name: 'WhipTailLanceTip', restDx: -0.40, restDy: 0.0, restDz: 0.16),
    ],
    // 4: voidLeviathan (`mon_alien` — 7 spine segments + trifurcated tail)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'CrystallineHeadSeg0', restDx: 1.02, restDy: 0.0, restDz: 0.44),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'CarapaceSeg1', restDx: -0.36, restDy: 0.0, restDz: 0.04),
      AstralBoneSpec(index: 2, parentIndex: 1, name: 'CarapaceSeg2', restDx: -0.36, restDy: 0.0, restDz: 0.02),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'CarapaceSeg3', restDx: -0.35, restDy: 0.0, restDz: -0.02),
      AstralBoneSpec(index: 4, parentIndex: 3, name: 'CarapaceSeg4', restDx: -0.34, restDy: 0.0, restDz: -0.04),
      AstralBoneSpec(index: 5, parentIndex: 4, name: 'CarapaceSeg5', restDx: -0.32, restDy: 0.0, restDz: -0.05),
      AstralBoneSpec(index: 6, parentIndex: 5, name: 'CarapaceSeg6TailBase', restDx: -0.30, restDy: 0.0, restDz: -0.04),
      AstralBoneSpec(index: 7, parentIndex: 6, name: 'TailFilamentCenter', restDx: -0.52, restDy: 0.0, restDz: 0.10),
      AstralBoneSpec(index: 8, parentIndex: 6, name: 'TailFilamentLeft', restDx: -0.46, restDy: -0.28, restDz: 0.18),
      AstralBoneSpec(index: 9, parentIndex: 6, name: 'TailFilamentRight', restDx: -0.46, restDy: 0.28, restDz: -0.08),
    ],
    // 5: archonTripod (`mac_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'GravityWellCore', restDx: 0.0, restDy: 0.0, restDz: 0.96),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'TripodHip0', restDx: 0.34, restDy: 0.0, restDz: -0.08),
      AstralBoneSpec(index: 2, parentIndex: 1, name: 'TripodKnee0IK', restDx: 0.44, restDy: 0.0, restDz: 0.24),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'TripodTarsus0', restDx: 0.48, restDy: 0.0, restDz: -1.12),
      AstralBoneSpec(index: 4, parentIndex: 0, name: 'TripodHip1', restDx: -0.17, restDy: 0.2944, restDz: -0.08),
      AstralBoneSpec(index: 5, parentIndex: 4, name: 'TripodKnee1IK', restDx: -0.22, restDy: 0.3811, restDz: 0.24),
      AstralBoneSpec(index: 6, parentIndex: 5, name: 'TripodTarsus1', restDx: -0.24, restDy: 0.4157, restDz: -1.12),
      AstralBoneSpec(index: 7, parentIndex: 0, name: 'TripodHip2', restDx: -0.17, restDy: -0.2944, restDz: -0.08),
      AstralBoneSpec(index: 8, parentIndex: 7, name: 'TripodKnee2IK', restDx: -0.22, restDy: -0.3811, restDz: 0.24),
      AstralBoneSpec(index: 9, parentIndex: 8, name: 'TripodTarsus2', restDx: -0.24, restDy: -0.4157, restDz: -1.12),
      AstralBoneSpec(index: 10, parentIndex: 0, name: 'CrescentDomeTurret', restDx: 0.0, restDy: 0.0, restDz: 0.28),
    ],
    // 6: aurigaCruiser (`air_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'CruiserHullRoot', restDx: 0.0, restDy: 0.0, restDz: 0.24),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'ScytheMandibleLeft', restDx: 1.48, restDy: -0.58, restDz: -0.02),
      AstralBoneSpec(index: 2, parentIndex: 0, name: 'ScytheMandibleRight', restDx: 1.48, restDy: 0.58, restDz: -0.02),
      AstralBoneSpec(index: 3, parentIndex: 0, name: 'WarpNacelleLeft', restDx: -0.22, restDy: -1.36, restDz: 0.04),
      AstralBoneSpec(index: 4, parentIndex: 0, name: 'WarpNacelleRight', restDx: -0.22, restDy: 1.36, restDz: 0.04),
      AstralBoneSpec(index: 5, parentIndex: 0, name: 'ElevatedCommandSpine', restDx: -0.10, restDy: 0.0, restDz: 0.44),
      AstralBoneSpec(index: 6, parentIndex: 0, name: 'SternIonSphere', restDx: -0.92, restDy: 0.0, restDz: 0.06),
    ],
    // 7: quasarScepter (`ult_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'QuasarSingularityCore', restDx: 0.34, restDy: 0.0, restDz: 0.62),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'ConicalPommelButt', restDx: -1.62, restDy: 0.0, restDz: -0.48),
      AstralBoneSpec(index: 2, parentIndex: 0, name: 'MedianNodalRing', restDx: -0.78, restDy: 0.0, restDz: -0.22),
      AstralBoneSpec(index: 3, parentIndex: 0, name: 'CrescentCradle', restDx: -0.42, restDy: 0.0, restDz: -0.12),
      AstralBoneSpec(index: 4, parentIndex: 0, name: 'GyroRingOuter', restDx: 0.0, restDy: 0.0, restDz: 0.0),
      AstralBoneSpec(index: 5, parentIndex: 4, name: 'GyroRingMiddle', restDx: 0.0, restDy: 0.0, restDz: 0.0),
      AstralBoneSpec(index: 6, parentIndex: 5, name: 'GyroRingInner', restDx: 0.0, restDy: 0.0, restDz: 0.0),
    ],
    // 8: zenithPinnacle (`bas_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'OctagonalTerraceRoot', restDx: 0.0, restDy: 0.0, restDz: 0.0),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'PortalVortexCore', restDx: 0.0, restDy: 0.0, restDz: 0.56),
      AstralBoneSpec(index: 2, parentIndex: 0, name: 'CollarWarpRing', restDx: 0.0, restDy: 0.0, restDz: 0.98),
      AstralBoneSpec(index: 3, parentIndex: 2, name: 'UpperGimbalRingA', restDx: 0.0, restDy: 0.0, restDz: 0.28),
      AstralBoneSpec(index: 4, parentIndex: 3, name: 'UpperGimbalRingB', restDx: 0.0, restDy: 0.0, restDz: 0.08),
    ],
    // 9: plasmaRingMatrix (`rea_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'DecagonalVaultRoot', restDx: 0.0, restDy: 0.0, restDz: 0.28),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'PlasmaColumn0', restDx: -0.32, restDy: -0.52, restDz: 0.68),
      AstralBoneSpec(index: 2, parentIndex: 0, name: 'PlasmaColumn1', restDx: 0.32, restDy: -0.52, restDz: 0.68),
      AstralBoneSpec(index: 3, parentIndex: 0, name: 'PlasmaColumn2', restDx: -0.62, restDy: 0.0, restDz: 0.66),
      AstralBoneSpec(index: 4, parentIndex: 0, name: 'PlasmaColumn3', restDx: 0.62, restDy: 0.0, restDz: 0.66),
      AstralBoneSpec(index: 5, parentIndex: 0, name: 'PlasmaColumn4', restDx: -0.32, restDy: 0.52, restDz: 0.64),
      AstralBoneSpec(index: 6, parentIndex: 0, name: 'PlasmaColumn5', restDx: 0.32, restDy: 0.52, restDz: 0.64),
    ],
    // 10: quasarCrystalSocket (`str_crystal_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'TripodClampSocket', restDx: 0.0, restDy: 0.0, restDz: 0.34),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'QuasarOctahedron', restDx: 0.0, restDy: 0.0, restDz: 0.78),
      AstralBoneSpec(index: 2, parentIndex: 1, name: 'SatelliteShard0', restDx: 0.74, restDy: 0.0, restDz: 0.14),
      AstralBoneSpec(index: 3, parentIndex: 1, name: 'SatelliteShard1', restDx: -0.37, restDy: 0.64, restDz: -0.10),
      AstralBoneSpec(index: 4, parentIndex: 1, name: 'SatelliteShard2', restDx: -0.37, restDy: -0.64, restDz: 0.08),
    ],
    // 11: voidPrismPillar (`wep_alien`)
    <AstralBoneSpec>[
      AstralBoneSpec(index: 0, parentIndex: -1, name: 'SteppedObeliskRoot', restDx: 0.0, restDy: 0.0, restDz: 0.96),
      AstralBoneSpec(index: 1, parentIndex: 0, name: 'RevolvingCradle', restDx: 0.0, restDy: 0.0, restDz: 0.16),
      AstralBoneSpec(index: 2, parentIndex: 1, name: 'FloatingVoidPrism', restDx: 0.0, restDy: 0.0, restDz: 0.18),
      AstralBoneSpec(index: 3, parentIndex: 1, name: 'OpposedConeLeft', restDx: 0.0, restDy: -0.92, restDz: 0.08),
      AstralBoneSpec(index: 4, parentIndex: 1, name: 'OpposedConeRight', restDx: 0.0, restDy: 0.92, restDz: 0.08),
    ],
  ];

  static final Int32List _archBaseOffset = Int32List(AstralRigArchetype.values.length);
  static final Int32List _archPhaseStride = Int32List(AstralRigArchetype.values.length);
  static final Int32List _archBoneCount = Int32List(AstralRigArchetype.values.length);

  /// Pre-allocated Zero-GC scratch buffer for 2-Bone IK and continuous Hermite queries.
  static final Float64List _ikScratch = Float64List(3);

  /// Single contiguous Bottom-Up Dynamic Programming table (`Float64List`).
  static final Float64List _dpTable = _buildBottomUpDpTable();

  /// Total bytes occupied by the precomputed contiguous DP table (`~430 KB`).
  static int get tableSizeBytes => _dpTable.lengthInBytes;

  /// Number of bones in [arch].
  static int boneCountOf(AstralRigArchetype arch) => _archBoneCount[arch.index];

  /// Quantizes a continuous radian phase into `{0 .. 63}` in `O(1)`.
  static int quantizePhase(double radians) {
    final norm = radians * _invTwoPi;
    final frac = norm - norm.floorToDouble();
    return (frac * kPhaseCount).floor() & kPhaseMask;
  }

  /// Best-case & worst-case **`O(1)`** direct table lookup (`0` heap allocations).
  static double jointAtPhaseQ(
    AstralRigArchetype arch,
    int phaseQ,
    int boneIndex,
    int field,
  ) {
    // Touch `_dpTable` first to guarantee `_archBaseOffset` is initialized.
    final table = _dpTable;
    final aIdx = arch.index;
    final base = _archBaseOffset[aIdx] +
        (phaseQ & kPhaseMask) * _archPhaseStride[aIdx] +
        boneIndex * kJointStride +
        field;
    return table[base];
  }

  /// Continuous `C^1` Catmull-Rom / Hermite periodic interpolation across `{0 .. 63}`
  /// in **`O(1)`** time and **`0 bytes`** heap allocation (writes 6 fields into [out6]).
  static void sampleContinuousJoint(
    AstralRigArchetype arch,
    int boneIndex,
    double radians,
    Float64List out6,
  ) {
    final table = _dpTable;
    final aIdx = arch.index;
    final archBase = _archBaseOffset[aIdx];
    final stride = _archPhaseStride[aIdx];
    final boneOff = boneIndex * kJointStride;

    final norm = radians * _invTwoPi;
    final frac = norm - norm.floorToDouble();
    final scaled = frac * kPhaseCount;
    final p1 = scaled.floor() & kPhaseMask;
    final t = scaled - scaled.floorToDouble();
    final p0 = (p1 - 1) & kPhaseMask;
    final p2 = (p1 + 1) & kPhaseMask;
    final p3 = (p1 + 2) & kPhaseMask;

    final t2 = t * t;
    final t3 = t2 * t;
    // Periodic Catmull-Rom cubic basis weights (exact C^1 wrap across 63 -> 0)
    final w0 = -0.5 * t3 + t2 - 0.5 * t;
    final w1 = 1.5 * t3 - 2.5 * t2 + 1.0;
    final w2 = -1.5 * t3 + 2.0 * t2 + 0.5 * t;
    final w3 = 0.5 * t3 - 0.5 * t2;

    final i0 = archBase + p0 * stride + boneOff;
    final i1 = archBase + p1 * stride + boneOff;
    final i2 = archBase + p2 * stride + boneOff;
    final i3 = archBase + p3 * stride + boneOff;

    for (var f = 0; f < kJointStride; f++) {
      out6[f] = w0 * table[i0 + f] +
          w1 * table[i1 + f] +
          w2 * table[i2 + f] +
          w3 * table[i3 + f];
    }
  }

  /// Analytical 3D 2-Bone Inverse Kinematics solver via Law of Cosines (`O(1)`, Zero-GC).
  /// Computes exact elbow/knee world coordinates `(mx, my, mz)` into [outMid3] and clamps
  /// unreachable targets to `[|L1 - L2| + 1e-4, L1 + L2 - 1e-4]` so bone lengths are invariant.
  static void solveTwoBoneIk3D({
    required double sx,
    required double sy,
    required double sz,
    required double tx,
    required double ty,
    required double tz,
    required double l1,
    required double l2,
    required double poleX,
    required double poleY,
    required double poleZ,
    required Float64List outMid3,
  }) {
    final dx = tx - sx;
    final dy = ty - sy;
    final dz = tz - sz;
    final rawDist = math.sqrt(dx * dx + dy * dy + dz * dz);
    final minReach = (l1 - l2).abs() + 1e-4;
    final maxReach = (l1 + l2) - 1e-4;
    final d = rawDist.clamp(minReach, maxReach);

    final double ux;
    final double uy;
    final double uz;
    if (rawDist > 1e-6) {
      final inv = 1.0 / rawDist;
      ux = dx * inv;
      uy = dy * inv;
      uz = dz * inv;
    } else {
      ux = 1.0;
      uy = 0.0;
      uz = 0.0;
    }

    // Gram-Schmidt orthogonalization of pole vector against `u`
    final dot = poleX * ux + poleY * uy + poleZ * uz;
    var vx = poleX - dot * ux;
    var vy = poleY - dot * uy;
    var vz = poleZ - dot * uz;
    final vLen = math.sqrt(vx * vx + vy * vy + vz * vz);
    if (vLen > 1e-6) {
      final invV = 1.0 / vLen;
      vx *= invV;
      vy *= invV;
      vz *= invV;
    } else {
      vx = 0.0;
      vy = 0.0;
      vz = 1.0;
    }

    final cosAlpha = ((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)).clamp(-1.0, 1.0);
    final sinAlpha = math.sqrt((1.0 - cosAlpha * cosAlpha).clamp(0.0, 1.0));

    outMid3[0] = sx + ux * (l1 * cosAlpha) + vx * (l1 * sinAlpha);
    outMid3[1] = sy + uy * (l1 * cosAlpha) + vy * (l1 * sinAlpha);
    outMid3[2] = sz + uz * (l1 * cosAlpha) + vz * (l1 * sinAlpha);
  }

  /// Composes child local bone offset `(dx, dy, dz)` & incremental rotation `(drx, dry, drz)`
  /// onto the ALREADY-MEMOIZED parent transform at `(table, parentBase)` (`Tree-DP` step).
  static void _composeFromParentDp(
    Float64List table,
    int parentBase,
    int childBase,
    double dx,
    double dy,
    double dz,
    double drx,
    double dry,
    double drz,
  ) {
    final prx = table[parentBase + fRx];
    final pry = table[parentBase + fRy];
    final prz = table[parentBase + fRz];

    // Rotate local offset `(dx, dy, dz)` by parent's accumulated `(prx=roll, pry=pitch, prz=yaw)`
    // 1. Roll around X (`prx`)
    final cx = math.cos(prx);
    final sx = math.sin(prx);
    final y1 = dy * cx - dz * sx;
    final z1 = dy * sx + dz * cx;

    // 2. Pitch around Y (`pry`)
    final cy = math.cos(pry);
    final sy = math.sin(pry);
    final x2 = dx * cy + z1 * sy;
    final z2 = -dx * sy + z1 * cy;

    // 3. Yaw around Z (`prz`)
    final cz = math.cos(prz);
    final sz = math.sin(prz);
    final wx = x2 * cz - y1 * sz;
    final wy = x2 * sz + y1 * cz;

    table[childBase + fLx] = table[parentBase + fLx] + wx;
    table[childBase + fLy] = table[parentBase + fLy] + wy;
    table[childBase + fLz] = table[parentBase + fLz] + z2;
    table[childBase + fRx] = prx + drx;
    table[childBase + fRy] = pry + dry;
    table[childBase + fRz] = prz + drz;
  }

  static Float64List _buildBottomUpDpTable() {
    var totalDoubles = 0;
    for (var a = 0; a < AstralRigArchetype.values.length; a++) {
      final bCount = rigSpecs[a].length;
      final pStride = bCount * kJointStride;
      _archBoneCount[a] = bCount;
      _archPhaseStride[a] = pStride;
      _archBaseOffset[a] = totalDoubles;
      totalDoubles += pStride * kPhaseCount;
    }

    final table = Float64List(totalDoubles);

    for (var p = 0; p < kPhaseCount; p++) {
      final phi = (p / kPhaseCount) * _twoPi;
      _tabulateHierarchPhase(table, AstralRigArchetype.hierarchSolo, p, phi, mounted: false);
      _tabulateHierarchPhase(table, AstralRigArchetype.hierarchMounted, p, phi, mounted: true);
      _tabulateWeaverPhase(table, p, phi);
      _tabulateMantaPhase(table, p, phi);
      _tabulateLeviathanPhase(table, p, phi);
      _tabulateTripodPhase(table, p, phi);
      _tabulateCruiserPhase(table, p, phi);
      _tabulateScepterPhase(table, p, phi);
      _tabulatePinnaclePhase(table, p, phi);
      _tabulatePlasmaMatrixPhase(table, p, phi);
      _tabulateCrystalSocketPhase(table, p, phi);
      _tabulateVoidPrismPillarPhase(table, p, phi);
    }

    return table;
  }

  static int _slot(AstralRigArchetype arch, int phase, int bone) =>
      _archBaseOffset[arch.index] +
      phase * _archPhaseStride[arch.index] +
      bone * kJointStride;

  static void _tabulateHierarchPhase(
    Float64List table,
    AstralRigArchetype arch,
    int p,
    double phi, {
    required bool mounted,
  }) {
    final specs = rigSpecs[arch.index];
    final hoverBob = mounted ? math.sin(phi) * 0.04 : math.sin(phi) * 0.085;
    final breathPitch = math.sin(phi) * (mounted ? 0.035 : 0.055);
    final torsoRoll = math.cos(phi) * 0.03;

    // 0: Root (Pelvis / ThroneSeat)
    final b0 = _slot(arch, p, heroPelvisRoot);
    table[b0 + fLx] = specs[0].restDx;
    table[b0 + fLy] = specs[0].restDy;
    table[b0 + fLz] = specs[0].restDz + hoverBob;
    table[b0 + fRx] = torsoRoll;
    table[b0 + fRy] = breathPitch * 0.5;
    table[b0 + fRz] = 0.0;

    // 1: SpineThorax (accumulates from PelvisRoot)
    _composeFromParentDp(
      table,
      b0,
      _slot(arch, p, heroSpineThorax),
      specs[1].restDx,
      specs[1].restDy,
      specs[1].restDz,
      0.0,
      breathPitch * 0.5,
      math.sin(phi) * 0.03,
    );

    final bSpine = _slot(arch, p, heroSpineThorax);

    // 2: CraniumHead & 3: StellarHalo
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroCraniumHead),
      specs[2].restDx,
      specs[2].restDy,
      specs[2].restDz,
      0.0,
      -breathPitch * 0.4,
      0.0,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroCraniumHead),
      _slot(arch, p, heroStellarHalo),
      specs[3].restDx,
      specs[3].restDy,
      specs[3].restDz + math.sin(phi * 2.0) * 0.025,
      math.sin(phi) * 0.08,
      0.0,
      phi,
    );

    // 4 & 5: Bipartite Ceremonial Mantle with secondary cloth-lag (`phi - 0.85`)
    final clothLag = math.sin(phi * 2.0 - 0.85) * 0.11;
    final clothLift = math.cos(phi * 2.0 - 0.85) * 0.04;
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroMantleLeft),
      specs[4].restDx - clothLag.abs() * 0.35,
      specs[4].restDy - clothLag,
      specs[4].restDz + clothLift,
      -clothLag * 0.8,
      0.0,
      0.0,
    );
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroMantleRight),
      specs[5].restDx - clothLag.abs() * 0.35,
      specs[5].restDy + clothLag,
      specs[5].restDz + clothLift,
      clothLag * 0.8,
      0.0,
      0.0,
    );

    // 6 & 7: Magnetically levitating Crescent Pauldrons (independent harmonic float)
    final magL = math.sin(phi * 2.0 - 0.5) * 0.065;
    final magR = math.sin(phi * 2.0 + 0.7) * 0.065;
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroPauldronLeft),
      specs[6].restDx,
      specs[6].restDy - magL * 0.35,
      specs[6].restDz + magL,
      magL * 1.4,
      0.0,
      0.0,
    );
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroPauldronRight),
      specs[7].restDx,
      specs[7].restDy + magR * 0.35,
      specs[7].restDz + magR,
      -magR * 1.4,
      0.0,
      0.0,
    );

    // 8 -> 9 -> 10: Left Psionic Arm Chain
    final armWaveL = mounted ? math.sin(phi) * 0.02 : math.sin(phi + math.pi) * 0.08;
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroShoulderLeft),
      specs[8].restDx,
      specs[8].restDy,
      specs[8].restDz,
      0.0,
      armWaveL,
      0.0,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroShoulderLeft),
      _slot(arch, p, heroElbowLeft),
      specs[9].restDx,
      specs[9].restDy,
      specs[9].restDz,
      0.0,
      armWaveL * 0.6,
      0.0,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroElbowLeft),
      _slot(arch, p, heroHandLeft),
      specs[10].restDx,
      specs[10].restDy,
      specs[10].restDz,
      0.0,
      0.0,
      0.0,
    );

    // 11 -> 12 -> 13 -> 14 -> 15: Right Scepter-Wielding Arm & Quasar Scepter Chain
    final armWaveR = mounted ? math.cos(phi) * 0.02 : math.sin(phi) * 0.07;
    _composeFromParentDp(
      table,
      bSpine,
      _slot(arch, p, heroShoulderRight),
      specs[11].restDx,
      specs[11].restDy,
      specs[11].restDz,
      0.0,
      armWaveR,
      0.0,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroShoulderRight),
      _slot(arch, p, heroElbowRight),
      specs[12].restDx,
      specs[12].restDy,
      specs[12].restDz,
      0.0,
      armWaveR * 0.5,
      0.0,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroElbowRight),
      _slot(arch, p, heroHandRight),
      specs[13].restDx,
      specs[13].restDy,
      specs[13].restDz,
      0.0,
      0.0,
      0.0,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroHandRight),
      _slot(arch, p, heroScepterCollar),
      specs[14].restDx,
      specs[14].restDy,
      specs[14].restDz,
      phi,
      -phi * 2.0,
      phi,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, heroScepterCollar),
      _slot(arch, p, heroScepterCrown),
      specs[15].restDx,
      specs[15].restDy,
      specs[15].restDz,
      phi * 2.0,
      -phi,
      phi * 3.0,
    );

    // 16..19 & 20..23: 4-Segment Digitigrade Legs (`Hip -> Knee -> ReverseHock -> TarsusClaws`)
    for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
      final isLeft = sideIdx == 0;
      final baseBone = isLeft ? heroHipLeft : heroHipRight;
      final gaitAng = phi * 2.0 + (isLeft ? 0.0 : math.pi);
      final hipPitch = mounted ? 0.02 * math.sin(phi) : math.sin(gaitAng) * 0.24;
      final kneePitch = mounted ? 0.0 : math.max(0.0, math.cos(gaitAng)) * 0.20;
      final hockPitch = mounted ? 0.0 : -kneePitch * 0.85;

      _composeFromParentDp(
        table,
        b0,
        _slot(arch, p, baseBone),
        specs[baseBone].restDx,
        specs[baseBone].restDy,
        specs[baseBone].restDz,
        0.0,
        hipPitch,
        0.0,
      );
      _composeFromParentDp(
        table,
        _slot(arch, p, baseBone),
        _slot(arch, p, baseBone + 1),
        specs[baseBone + 1].restDx,
        specs[baseBone + 1].restDy,
        specs[baseBone + 1].restDz,
        0.0,
        kneePitch,
        0.0,
      );
      _composeFromParentDp(
        table,
        _slot(arch, p, baseBone + 1),
        _slot(arch, p, baseBone + 2),
        specs[baseBone + 2].restDx,
        specs[baseBone + 2].restDy,
        specs[baseBone + 2].restDz,
        0.0,
        hockPitch,
        0.0,
      );
      _composeFromParentDp(
        table,
        _slot(arch, p, baseBone + 2),
        _slot(arch, p, baseBone + 3),
        specs[baseBone + 3].restDx,
        specs[baseBone + 3].restDy,
        specs[baseBone + 3].restDz,
        0.0,
        0.0,
        0.0,
      );
    }
  }

  /// `bld_alien` (*Tecelão Astral Acólito-9*): Spherical core + 3 weaving arms solved via `2-Bone IK`.
  static void _tabulateWeaverPhase(Float64List table, int p, double phi) {
    final specs = rigSpecs[AstralRigArchetype.weaverAcolyte.index];
    const arch = AstralRigArchetype.weaverAcolyte;
    final hover = math.sin(phi * 2.0) * 0.09;

    final bCore = _slot(arch, p, bldCoreSphere);
    table[bCore + fLx] = 0.0;
    table[bCore + fLy] = 0.0;
    table[bCore + fLz] = specs[0].restDz + hover;
    table[bCore + fRx] = math.sin(phi) * 0.04;
    table[bCore + fRy] = math.cos(phi) * 0.04;
    table[bCore + fRz] = 0.0;

    // 1: Quantum weaving focal point
    final bFocus = _slot(arch, p, bldWeaveFocus);
    _composeFromParentDp(
      table,
      bCore,
      bFocus,
      specs[1].restDx,
      math.sin(phi * 2.0) * 0.08,
      specs[1].restDz + math.cos(phi * 2.0) * 0.06,
      0.0,
      0.0,
      phi,
    );

    // 3 multi-articulated arms solved via exact 2-Bone Analytic IK!
    const armConfigs = <(int, double, double, double, double, double, double)>[
      // (shoulderBone, targetDx, targetDy, targetDz, poleX, poleY, poleZ)
      (bldShoulderLeft, 0.92, -0.36, 0.24, 0.2, -1.0, 0.35),
      (bldShoulderVentral, 0.96, 0.04, 0.14, 0.2, -0.2, -1.0),
      (bldShoulderRight, 0.72, 0.56, 0.62, -0.1, 1.0, 0.55),
    ];

    for (var k = 0; k < 3; k++) {
      final cfg = armConfigs[k];
      final shIdx = cfg.$1;
      final elIdx = shIdx + 1;
      final piIdx = shIdx + 2;

      final bSh = _slot(arch, p, shIdx);
      _composeFromParentDp(
        table,
        bCore,
        bSh,
        specs[shIdx].restDx,
        specs[shIdx].restDy,
        specs[shIdx].restDz,
        0.0,
        0.0,
        0.0,
      );

      final wave = phi * 2.0 + k * (_twoPi / 3.0);
      final tx = cfg.$2 + math.cos(wave) * 0.09;
      final ty = cfg.$3 + math.sin(wave) * 0.08;
      final tz = cfg.$4 + hover + math.sin(wave * 2.0) * 0.07;

      const l1 = 0.58;
      const l2 = 0.56;
      solveTwoBoneIk3D(
        sx: table[bSh + fLx],
        sy: table[bSh + fLy],
        sz: table[bSh + fLz],
        tx: tx,
        ty: ty,
        tz: tz,
        l1: l1,
        l2: l2,
        poleX: cfg.$5,
        poleY: cfg.$6,
        poleZ: cfg.$7,
        outMid3: _ikScratch,
      );

      final bEl = _slot(arch, p, elIdx);
      table[bEl + fLx] = _ikScratch[0];
      table[bEl + fLy] = _ikScratch[1];
      table[bEl + fLz] = _ikScratch[2];

      // Clamp pincer endpoint onto exact radius `l2` from elbow so bone length is exact
      final edx = tx - _ikScratch[0];
      final edy = ty - _ikScratch[1];
      final edz = tz - _ikScratch[2];
      final eLen = math.sqrt(edx * edx + edy * edy + edz * edz);
      final bPi = _slot(arch, p, piIdx);
      if (eLen > 1e-6) {
        final s = l2 / eLen;
        table[bPi + fLx] = _ikScratch[0] + edx * s;
        table[bPi + fLy] = _ikScratch[1] + edy * s;
        table[bPi + fLz] = _ikScratch[2] + edz * s;
      } else {
        table[bPi + fLx] = _ikScratch[0] + l2;
        table[bPi + fLy] = _ikScratch[1];
        table[bPi + fLz] = _ikScratch[2];
      }
      table[bPi + fRz] = math.sin(wave) * 0.35;
    }
  }

  /// `mnt_alien` (*Arraia Celeste Nebulosa-X*): Traveling sinusoidal wing-rib wave + 4-node whip tail.
  static void _tabulateMantaPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.celestialManta;
    final specs = rigSpecs[arch.index];
    final glideZ = math.sin(phi) * 0.08;
    final glidePitch = math.cos(phi) * 0.05;

    final bRoot = _slot(arch, p, mntSpineRoot);
    table[bRoot + fLx] = 0.0;
    table[bRoot + fLy] = 0.0;
    table[bRoot + fLz] = specs[0].restDz + glideZ;
    table[bRoot + fRx] = math.sin(phi) * 0.04;
    table[bRoot + fRy] = glidePitch;
    table[bRoot + fRz] = 0.0;

    _composeFromParentDp(
      table,
      bRoot,
      _slot(arch, p, mntCephalicHead),
      specs[1].restDx,
      0.0,
      specs[1].restDz,
      0.0,
      0.0,
      0.0,
    );

    // Traveling wave along Left (`2->3->4`) and Right (`5->6->7`) bio-astral wings
    for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
      final sign = sideIdx == 0 ? -1.0 : 1.0;
      final baseIdx = sideIdx == 0 ? mntWingInnerL : mntWingInnerR;
      for (var zone = 0; zone < 3; zone++) {
        final boneIdx = baseIdx + zone;
        final parentIdx = zone == 0 ? mntSpineRoot : (boneIdx - 1);
        final waveRoll = sign * math.sin(phi * 2.0 - zone * 0.68) * (0.14 + zone * 0.07);
        _composeFromParentDp(
          table,
          _slot(arch, p, parentIdx),
          _slot(arch, p, boneIdx),
          specs[boneIdx].restDx,
          specs[boneIdx].restDy,
          specs[boneIdx].restDz,
          waveRoll,
          0.0,
          0.0,
        );
      }
    }

    // 4-node articulated whip tail (`8 -> 9 -> 10 -> 11`) accumulating yaw & pitch wave
    for (var tNode = 0; tNode < 4; tNode++) {
      final boneIdx = mntTailNode1 + tNode;
      final parentIdx = tNode == 0 ? mntSpineRoot : (boneIdx - 1);
      final tailYaw = math.sin(phi * 2.0 - (tNode + 1) * 0.72) * (0.11 + tNode * 0.05);
      final tailPitch = math.cos(phi * 2.0 - (tNode + 1) * 0.65) * 0.06;
      _composeFromParentDp(
        table,
        _slot(arch, p, parentIdx),
        _slot(arch, p, boneIdx),
        specs[boneIdx].restDx,
        specs[boneIdx].restDy,
        specs[boneIdx].restDz,
        0.0,
        tailPitch,
        tailYaw,
      );
    }
  }

  /// `mon_alien` (*Leviatã do Vácuo Estelar*): 7-segment cosmic serpent-arthropod traveling wave + trifurcated tail.
  static void _tabulateLeviathanPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.voidLeviathan;
    final specs = rigSpecs[arch.index];

    final bHead = _slot(arch, p, monHeadSeg0);
    final headSway = math.sin(phi * 2.0) * 0.11;
    final headBob = math.cos(phi * 2.0) * 0.07;
    table[bHead + fLx] = specs[0].restDx;
    table[bHead + fLy] = headSway;
    table[bHead + fLz] = specs[0].restDz + headBob;
    table[bHead + fRx] = math.sin(phi * 2.0) * 0.08;
    table[bHead + fRy] = math.sin(phi * 2.0 - 0.4) * 0.06;
    table[bHead + fRz] = math.cos(phi * 2.0) * 0.14;

    // Segments 1..6 accumulate traveling serpentine wave via Tree-DP
    for (var seg = 1; seg <= 6; seg++) {
      final dYaw = math.sin(phi * 2.0 - seg * 0.78) * 0.13;
      final dPitch = math.cos(phi * 2.0 - seg * 0.72) * 0.05;
      _composeFromParentDp(
        table,
        _slot(arch, p, seg - 1),
        _slot(arch, p, seg),
        specs[seg].restDx,
        specs[seg].restDy,
        specs[seg].restDz,
        0.0,
        dPitch,
        dYaw,
      );
    }

    // Trifurcated luminous tail tips (`7, 8, 9`) branching from Segment 6
    final bTailBase = _slot(arch, p, monSeg6TailBase);
    for (var fIdx = 0; fIdx < 3; fIdx++) {
      final boneIdx = monTailCenter + fIdx;
      final whip = math.sin(phi * 2.0 - 5.2 + fIdx * 0.8) * 0.16;
      _composeFromParentDp(
        table,
        bTailBase,
        _slot(arch, p, boneIdx),
        specs[boneIdx].restDx,
        specs[boneIdx].restDy + whip * 0.35,
        specs[boneIdx].restDz,
        0.0,
        0.0,
        whip,
      );
    }
  }

  /// `mac_alien` (*Trípode Gravitacional Arconte-Veyr*): `120°` tri-pedal `2-Bone IK` gait.
  static void _tabulateTripodPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.archonTripod;
    final specs = rigSpecs[arch.index];
    final chassisBob = math.sin(phi * 3.0) * 0.035;

    final bCore = _slot(arch, p, macCorePod);
    table[bCore + fLx] = 0.0;
    table[bCore + fLy] = 0.0;
    table[bCore + fLz] = specs[0].restDz + chassisBob;
    table[bCore + fRx] = math.sin(phi) * 0.025;
    table[bCore + fRy] = math.cos(phi) * 0.025;
    table[bCore + fRz] = 0.0;

    // 3 tall slender biomechanical legs spaced by 120° (`2π / 3`) solved via 2-Bone IK
    const lFemur = 0.62;
    const lTibia = 1.08;
    for (var leg = 0; leg < 3; leg++) {
      final hipIdx = macHip0 + leg * 3;
      final kneeIdx = hipIdx + 1;
      final footIdx = hipIdx + 2;
      final baseAng = leg * (_twoPi / 3.0);
      final ca = math.cos(baseAng);
      final sa = math.sin(baseAng);

      final bHip = _slot(arch, p, hipIdx);
      _composeFromParentDp(
        table,
        bCore,
        bHip,
        ca * 0.34,
        sa * 0.34,
        -0.08,
        0.0,
        0.0,
        0.0,
      );

      final gaitPhase = phi * 2.0 + leg * (_twoPi / 3.0);
      final strideForward = math.sin(gaitPhase) * 0.20;
      final footLift = math.max(0.0, math.cos(gaitPhase)) * 0.16;

      // Stride shifts along chassis +X (`strideForward`) around radial foot rest `(1.18 * ca, 1.18 * sa)`
      final tx = ca * 1.16 + strideForward;
      final ty = sa * 1.16;
      final tz = footLift;

      solveTwoBoneIk3D(
        sx: table[bHip + fLx],
        sy: table[bHip + fLy],
        sz: table[bHip + fLz],
        tx: tx,
        ty: ty,
        tz: tz,
        l1: lFemur,
        l2: lTibia,
        poleX: ca * 0.55,
        poleY: sa * 0.55,
        poleZ: 1.0,
        outMid3: _ikScratch,
      );

      final bKnee = _slot(arch, p, kneeIdx);
      table[bKnee + fLx] = _ikScratch[0];
      table[bKnee + fLy] = _ikScratch[1];
      table[bKnee + fLz] = _ikScratch[2];

      final edx = tx - _ikScratch[0];
      final edy = ty - _ikScratch[1];
      final edz = tz - _ikScratch[2];
      final eLen = math.sqrt(edx * edx + edy * edy + edz * edz);
      final bFoot = _slot(arch, p, footIdx);
      final scale = eLen > 1e-6 ? (lTibia / eLen) : 1.0;
      table[bFoot + fLx] = _ikScratch[0] + edx * scale;
      table[bFoot + fLy] = _ikScratch[1] + edy * scale;
      table[bFoot + fLz] = _ikScratch[2] + edz * scale;
    }

    _composeFromParentDp(
      table,
      bCore,
      _slot(arch, p, macTurretDome),
      0.0,
      0.0,
      specs[macTurretDome].restDz,
      0.0,
      0.0,
      0.0,
    );
  }

  /// `air_alien` (*Cruzador de Dobra Áuriga-IX*): Smooth banking roll + scythe prows + twin warp nacelles.
  static void _tabulateCruiserPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.aurigaCruiser;
    final specs = rigSpecs[arch.index];
    final bankRoll = math.sin(phi) * 0.14;
    final pitchTrim = math.cos(phi) * 0.04;
    final hoverZ = math.sin(phi) * 0.08;

    final bHull = _slot(arch, p, airHullRoot);
    table[bHull + fLx] = 0.0;
    table[bHull + fLy] = 0.0;
    table[bHull + fLz] = specs[0].restDz + hoverZ;
    table[bHull + fRx] = bankRoll;
    table[bHull + fRy] = pitchTrim;
    table[bHull + fRz] = 0.0;

    for (var b = 1; b < specs.length; b++) {
      _composeFromParentDp(
        table,
        bHull,
        _slot(arch, p, b),
        specs[b].restDx,
        specs[b].restDy,
        specs[b].restDz,
        0.0,
        0.0,
        0.0,
      );
    }
  }

  /// `ult_alien` (*Cetro de Quasar "Estrela de Veyr"*): 3 nested gyroscopic precession rings.
  static void _tabulateScepterPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.quasarScepter;
    final specs = rigSpecs[arch.index];
    final levZ = math.sin(phi * 2.0) * 0.09;

    final bCore = _slot(arch, p, ultCoreSingularity);
    table[bCore + fLx] = specs[0].restDx;
    table[bCore + fLy] = 0.0;
    table[bCore + fLz] = specs[0].restDz + levZ;
    table[bCore + fRx] = 0.0;
    table[bCore + fRy] = math.sin(phi) * 0.05;
    table[bCore + fRz] = 0.0;

    for (var b = 1; b <= 3; b++) {
      _composeFromParentDp(
        table,
        bCore,
        _slot(arch, p, b),
        specs[b].restDx,
        specs[b].restDy,
        specs[b].restDz,
        0.0,
        0.0,
        0.0,
      );
    }

    // Nested gyroscopic rings: each inner ring accumulates precession from its outer ring!
    _composeFromParentDp(
      table,
      bCore,
      _slot(arch, p, ultGyroOuter),
      0.0,
      0.0,
      0.0,
      0.38 + math.sin(phi) * 0.22,
      math.cos(phi) * 0.18,
      phi,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, ultGyroOuter),
      _slot(arch, p, ultGyroMid),
      0.0,
      0.0,
      0.0,
      -0.82 + math.cos(phi) * 0.25,
      math.sin(phi * 2.0) * 0.20,
      phi,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, ultGyroMid),
      _slot(arch, p, ultGyroInner),
      0.0,
      0.0,
      0.0,
      0.64 + math.sin(phi * 2.0) * 0.24,
      -math.cos(phi * 2.0) * 0.22,
      -phi * 2.0,
    );
  }

  /// `bas_alien` (*Pináculo Dimensional Zênite-Veyr*): Swirling portal + 3 inclined warp rings.
  static void _tabulatePinnaclePhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.zenithPinnacle;
    final specs = rigSpecs[arch.index];
    final bRoot = _slot(arch, p, basTerraceRoot);
    table[bRoot + fLz] = 0.0;

    // Portal vortex spiral phase & pulse
    final bPortal = _slot(arch, p, basPortalVortex);
    table[bPortal + fLz] = specs[1].restDz;
    table[bPortal + fRx] = 0.88 + 0.12 * math.sin(phi * 2.0); // scale pulse
    table[bPortal + fRz] = phi; // spiral swirl angle

    // 3 nested dimensional rings along the pinnacle spire
    _composeFromParentDp(
      table,
      bRoot,
      _slot(arch, p, basRingCollar),
      0.0,
      0.0,
      specs[2].restDz + math.sin(phi) * 0.02,
      0.16 * math.sin(phi),
      0.12 * math.cos(phi),
      phi,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, basRingCollar),
      _slot(arch, p, basRingUpperA),
      0.0,
      0.0,
      specs[3].restDz,
      0.42 + 0.14 * math.cos(phi),
      -0.28,
      phi,
    );
    _composeFromParentDp(
      table,
      _slot(arch, p, basRingUpperA),
      _slot(arch, p, basRingUpperB),
      0.0,
      0.0,
      specs[4].restDz,
      -0.78 + 0.16 * math.sin(phi * 2.0),
      0.34,
      -phi * 2.0,
    );
  }

  /// `rea_alien` (*Matriz Anelar de Plasma-Veyr*): 6 harmonic plasma columns in a circular crown.
  static void _tabulatePlasmaMatrixPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.plasmaRingMatrix;
    final specs = rigSpecs[arch.index];
    final bRoot = _slot(arch, p, reaPlatformRoot);
    table[bRoot + fLz] = specs[0].restDz;

    for (var cIdx = 0; cIdx < 6; cIdx++) {
      final boneIdx = reaCylinder0 + cIdx;
      final pulse = 0.5 + 0.5 * math.sin(phi * 2.0 - cIdx * (_twoPi / 6.0));
      final bCol = _slot(arch, p, boneIdx);
      table[bCol + fLx] = specs[boneIdx].restDx;
      table[bCol + fLy] = specs[boneIdx].restDy;
      table[bCol + fLz] = specs[0].restDz + specs[boneIdx].restDz;
      table[bCol + fRx] = pulse; // normalized plasma meniscus brightness/level `[0..1]`
    }
  }

  /// `str_crystal_alien` (*Cristal Astral de Quasar*): Levitating octahedron + 3 orbiting shards.
  static void _tabulateCrystalSocketPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.quasarCrystalSocket;
    final specs = rigSpecs[arch.index];
    final bRoot = _slot(arch, p, crySocketRoot);
    table[bRoot + fLz] = specs[0].restDz;

    final bCry = _slot(arch, p, cryMainOctahedron);
    _composeFromParentDp(
      table,
      bRoot,
      bCry,
      0.0,
      0.0,
      specs[1].restDz + math.sin(phi) * 0.08,
      0.0,
      0.0,
      phi,
    );

    // 3 satellite shards orbiting the main Quasar octahedron
    for (var sIdx = 0; sIdx < 3; sIdx++) {
      final boneIdx = cryShard0 + sIdx;
      final orbitAng = phi + sIdx * (_twoPi / 3.0);
      final bShard = _slot(arch, p, boneIdx);
      table[bShard + fLx] = math.cos(orbitAng) * 0.78;
      table[bShard + fLy] = math.sin(orbitAng) * 0.78;
      table[bShard + fLz] =
          table[bCry + fLz] + math.sin(orbitAng * 2.0 + sIdx) * 0.16;
      table[bShard + fRz] = -orbitAng * 2.0;
    }
  }

  /// `wep_alien` (*Pilar de Dobra Prisma-Vazio*): Revolving cradle + levitating Void Prism + opposed cones.
  static void _tabulateVoidPrismPillarPhase(Float64List table, int p, double phi) {
    const arch = AstralRigArchetype.voidPrismPillar;
    final specs = rigSpecs[arch.index];
    final bRoot = _slot(arch, p, wepObeliskRoot);
    table[bRoot + fLz] = specs[0].restDz;

    final bCradle = _slot(arch, p, wepTurretCradle);
    _composeFromParentDp(table, bRoot, bCradle, 0.0, 0.0, specs[1].restDz, 0.0, 0.0, 0.0);

    final prismHover = math.sin(phi * 2.0) * 0.05;
    _composeFromParentDp(
      table,
      bCradle,
      _slot(arch, p, wepVoidPrism),
      0.0,
      0.0,
      specs[2].restDz + prismHover,
      0.85 + 0.15 * math.sin(phi * 2.0),
      0.0,
      phi,
    );

    final coneRecoil = math.sin(phi * 2.0) * 0.03;
    _composeFromParentDp(
      table,
      bCradle,
      _slot(arch, p, wepEmitterConeL),
      0.0,
      specs[3].restDy - coneRecoil,
      specs[3].restDz + prismHover * 0.4,
      0.0,
      0.0,
      0.0,
    );
    _composeFromParentDp(
      table,
      bCradle,
      _slot(arch, p, wepEmitterConeR),
      0.0,
      specs[4].restDy + coneRecoil,
      specs[4].restDz + prismHover * 0.4,
      0.0,
      0.0,
      0.0,
    );
  }
}
