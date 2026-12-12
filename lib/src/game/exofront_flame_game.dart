import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../config/app_config.dart';
import '../services/tactical_audio_service.dart';
import '../services/tactical_cursor_service.dart';
import 'render3d/render3d.dart';

enum TacticalTouchMode {
  select,
  move,
  attackMove,
  buildPlace,
  icbmTarget,
}

enum _V600SkyVfxKind {
  orbitalLaser,
  solarObeliscoHelionova,
  radialBombBarrage,
  nuclearCataclysm,
  dragonCrimsonLaser,
  dragonQuasarMeteor,
}

class _V600SkyVfx {
  final _V600SkyVfxKind kind;
  final Offset fromCell;
  final Offset toCell;
  final double radiusCells;
  final Color primary;
  final Color accent;
  final double totalTtl;
  double ttl;

  _V600SkyVfx({
    required this.kind,
    required this.fromCell,
    required this.toCell,
    required this.radiusCells,
    required this.primary,
    required this.accent,
    required this.totalTtl,
  }) : ttl = totalTtl;
}

/// Active player selection focus driving `O(1)` Sovereign ↔ Troop alternating voice responses.
enum SelectionVoiceFocus {
  none,
  sovereign,
  troop,
}

class OrderPing {
  final Offset worldCell;
  final Color color;
  final double maxRadiusPx;
  final double totalTtl;
  double ttl;

  OrderPing({
    required this.worldCell,
    required this.color,
    this.maxRadiusPx = 24.0,
    this.totalTtl = 0.65,
  }) : ttl = totalTtl;
}

/// Active combat hotspot rendered as a flashing Lightning Bolt (`⚡`) on both map & minimap.
class CombatLightningAlert {
  Offset worldCell;
  final bool isBase;
  final int victimTeam;
  double ttl;

  CombatLightningAlert({
    required this.worldCell,
    required this.isBase,
    required this.victimTeam,
    this.ttl = 2.8,
  });
}

/// Compact `O(1)` snapshot of an ability shown inside the battlefield Hover Tactical Inspector.
class HoveredUnitAbilityInfo {
  final String keyBadge;
  final String abilityId;
  final String name;
  final String summary;
  final double cooldownTotalSec;
  final double cooldownLeftSec;

  const HoveredUnitAbilityInfo({
    required this.keyBadge,
    required this.abilityId,
    required this.name,
    required this.summary,
    required this.cooldownTotalSec,
    required this.cooldownLeftSec,
  });

  bool get isReady => cooldownLeftSec <= 0.05;
}

/// Zero-GC-friendly immutable snapshot emitted on `ExoFrontFlameGame.hoveredUnitNotifier`
/// whenever the player hovers over any visible Troop or Main Sovereign on the battlefield.
class HoveredUnitTelemetry {
  final int entityId;
  final String specId;
  final FactionId faction;
  final bool isAlly;
  final bool isCommander;
  final String name;
  final String roleSummary;
  final int hp;
  final int maxHp;
  final int shield;
  final int maxShield;
  final int attackDamage;
  final int dps;
  final int armor;
  final double rangeCells;
  final Offset screenAnchor;
  final List<HoveredUnitAbilityInfo> abilities;

  const HoveredUnitTelemetry({
    required this.entityId,
    required this.specId,
    required this.faction,
    required this.isAlly,
    required this.isCommander,
    required this.name,
    required this.roleSummary,
    required this.hp,
    required this.maxHp,
    required this.shield,
    required this.maxShield,
    required this.attackDamage,
    required this.dps,
    required this.armor,
    required this.rangeCells,
    required this.screenAnchor,
    required this.abilities,
  });
}

/// Compact `O(1)` snapshot of a single unit/structure card in the Right-Wing 6-slot Squad Grid.
class HudSquadCardItem {
  final int entityId;
  final String specId;
  final double hpRatio;
  final double shieldRatio;
  final bool isFocused;
  final bool isSelected;
  final bool heroMounted;
  final bool heroHasUltimate;
  final bool fireBuffActive;
  final bool speedBuffActive;

  const HudSquadCardItem({
    required this.entityId,
    required this.specId,
    required this.hpRatio,
    required this.shieldRatio,
    this.isFocused = false,
    this.isSelected = true,
    this.heroMounted = false,
    this.heroHasUltimate = false,
    this.fireBuffActive = false,
    this.speedBuffActive = false,
  });
}

class HudTelemetry {
  final int tick;
  final int localTeam;
  final FactionId localFaction;
  final FactionId enemyFaction;
  final int mana;
  final int manaPerSec;
  final int pluggedCrystals;
  final bool hasCompletedTemple;
  final int supplyUsed;
  final int supplyCap;
  final int selectedCount;
  final int? selectedStructureEntityId;
  final String? selectedPrimarySpecId;
  final String? selectedTitle;
  final int selectedHp;
  final int selectedMaxHp;
  final int selectedShield;
  final int selectedMaxShield;
  final List<String> producibleUnitIds;
  final List<String> buildableStructureIds;
  final int selectedProdQueueCount;

  // --- Permanent Left-Wing Sovereign Telemetry (`O(1)`) ---
  final int? commanderEntityId;
  final String? commanderSpecId;
  final String? commanderName;
  final int commanderHp;
  final int commanderMaxHp;
  final int commanderHpRegenPerSec;
  final int commanderShield;
  final int commanderMaxShield;
  final int commanderShieldRegenPerSec;
  final int commanderAttackDamage;
  final int commanderDps;
  final int commanderArmor;
  final double commanderRangeCells;
  final String? commanderAbilityName;
  final int commanderCooldownTicks;
  final int commanderMaxCooldownTicks;
  final String commanderPassiveName;
  final String commanderPassiveSummary;
  final double commanderDamageFlash;
  final bool heroMounted;
  final bool heroHasUltimateWeapon;
  final String? ultimateWeaponName;

  // --- Live Right-Wing Focused Troop / Structure & 6-Card Squad Telemetry (`O(1)`) ---
  final int? rightPanelEntityId;
  final String? rightPanelSpecId;
  final String? rightPanelName;
  final int rightPanelCount;
  final int rightPanelSubgroupCount;
  final bool rightPanelIsEscortPreview;
  final int rightPanelHp;
  final int rightPanelMaxHp;
  final int rightPanelShield;
  final int rightPanelMaxShield;
  final int rightPanelAttackDamage;
  final int rightPanelDps;
  final double rightPanelSplashCells;
  final int rightPanelArmor;
  final double rightPanelRangeCells;
  final bool rightPanelUnderConstruction;
  final int rightPanelConstructionPct;
  final int rightPanelManaPerSec;
  final int rightPanelSupplyProvided;
  final int rightPanelProdQueueCount;
  final String? rightPanelProducingSpecId;
  final double rightPanelProdProgress;
  final Map<String, int> rightPanelProdQueueBySpecId;
  final int rightAbilityCd0;
  final int rightAbilityMaxCd0;
  final int rightAbilityCd1;
  final int rightAbilityMaxCd1;
  final int rightAbilityCd2;
  final int rightAbilityMaxCd2;
  final bool rightFireBuffActive;
  final bool rightSpeedBuffActive;
  final List<HudSquadCardItem> squadCards;
  final int squadOverflowCount;

  final Map<int, int> controlGroupCounts;
  final String? pendingBuildSpecId;
  final String stateHashHex;
  final MatchStatus matchStatus;
  final int winningCauseCode;
  final bool isReplay;
  final double playbackSpeed;
  final double visualTime;
  final AiDifficulty aiDifficulty;
  final AiStrategicPhase aiStrategicPhase;
  final int peaceGraceTicksRemaining;
  final bool aiProvoked;
  final int baseManaPerSec;
  final int upkeepPercent;
  final int queuedTroopCount;
  final int cooperativeForgeBuilders;
  final bool isCameraLocked;
  final String? cameraLockLabel;
  final int? inspectedEnemyEntityId;
  final String? inspectedEnemySpecId;
  final String? inspectedEnemyName;
  final FactionId? inspectedEnemyFaction;
  final int inspectedEnemyHp;
  final int inspectedEnemyMaxHp;
  final int inspectedEnemyShield;
  final int inspectedEnemyMaxShield;
  final int inspectedEnemyAttackDamage;
  final double inspectedEnemyRangeCells;

  const HudTelemetry({
    this.tick = 0,
    this.localTeam = SimulationWorld.team0,
    this.localFaction = FactionId.solarHuman,
    this.enemyFaction = FactionId.phageVirus,
    this.mana = 520,
    this.manaPerSec = 4,
    this.pluggedCrystals = 0,
    this.hasCompletedTemple = false,
    this.supplyUsed = 0,
    this.supplyCap = 8,
    this.selectedCount = 0,
    this.selectedStructureEntityId,
    this.selectedPrimarySpecId,
    this.selectedTitle,
    this.selectedHp = 0,
    this.selectedMaxHp = 1,
    this.selectedShield = 0,
    this.selectedMaxShield = 0,
    this.producibleUnitIds = const <String>[],
    this.buildableStructureIds = const <String>[],
    this.selectedProdQueueCount = 0,
    this.commanderEntityId,
    this.commanderSpecId,
    this.commanderName,
    this.commanderHp = 0,
    this.commanderMaxHp = 1,
    this.commanderHpRegenPerSec = 0,
    this.commanderShield = 0,
    this.commanderMaxShield = 0,
    this.commanderShieldRegenPerSec = 0,
    this.commanderAttackDamage = 0,
    this.commanderDps = 0,
    this.commanderArmor = 0,
    this.commanderRangeCells = 0.0,
    this.commanderAbilityName,
    this.commanderCooldownTicks = 0,
    this.commanderMaxCooldownTicks = 260,
    this.commanderPassiveName = '',
    this.commanderPassiveSummary = '',
    this.commanderDamageFlash = 0.0,
    this.heroMounted = false,
    this.heroHasUltimateWeapon = false,
    this.ultimateWeaponName,
    this.rightPanelEntityId,
    this.rightPanelSpecId,
    this.rightPanelName,
    this.rightPanelCount = 0,
    this.rightPanelSubgroupCount = 0,
    this.rightPanelIsEscortPreview = false,
    this.rightPanelHp = 0,
    this.rightPanelMaxHp = 1,
    this.rightPanelShield = 0,
    this.rightPanelMaxShield = 0,
    this.rightPanelAttackDamage = 0,
    this.rightPanelDps = 0,
    this.rightPanelSplashCells = 0.0,
    this.rightPanelArmor = 0,
    this.rightPanelRangeCells = 0.0,
    this.rightPanelUnderConstruction = false,
    this.rightPanelConstructionPct = 100,
    this.rightPanelManaPerSec = 0,
    this.rightPanelSupplyProvided = 0,
    this.rightPanelProdQueueCount = 0,
    this.rightPanelProducingSpecId,
    this.rightPanelProdProgress = 0.0,
    this.rightPanelProdQueueBySpecId = const <String, int>{},
    this.rightAbilityCd0 = 0,
    this.rightAbilityMaxCd0 = 0,
    this.rightAbilityCd1 = 0,
    this.rightAbilityMaxCd1 = 0,
    this.rightAbilityCd2 = 0,
    this.rightAbilityMaxCd2 = 0,
    this.rightFireBuffActive = false,
    this.rightSpeedBuffActive = false,
    this.squadCards = const <HudSquadCardItem>[],
    this.squadOverflowCount = 0,
    this.controlGroupCounts = const <int, int>{1: 0, 2: 0, 3: 0, 4: 0},
    this.pendingBuildSpecId,
    this.stateHashHex = '00000000',
    this.matchStatus = MatchStatus.ongoing,
    this.winningCauseCode = 0,
    this.isReplay = false,
    this.playbackSpeed = 1.0,
    this.visualTime = 0.0,
    this.aiDifficulty = AiDifficulty.recruit,
    this.aiStrategicPhase = AiStrategicPhase.foundationPact,
    this.peaceGraceTicksRemaining = 3600,
    this.aiProvoked = false,
    this.baseManaPerSec = 6,
    this.upkeepPercent = 100,
    this.queuedTroopCount = 0,
    this.cooperativeForgeBuilders = 0,
    this.isCameraLocked = false,
    this.cameraLockLabel,
    this.inspectedEnemyEntityId,
    this.inspectedEnemySpecId,
    this.inspectedEnemyName,
    this.inspectedEnemyFaction,
    this.inspectedEnemyHp = 0,
    this.inspectedEnemyMaxHp = 1,
    this.inspectedEnemyShield = 0,
    this.inspectedEnemyMaxShield = 0,
    this.inspectedEnemyAttackDamage = 0,
    this.inspectedEnemyRangeCells = 0.0,
  });

  // Compatibility aliases
  int get minerals => mana;
  int get plasma => pluggedCrystals;

  bool get didLocalTeamWin =>
      (localTeam == SimulationWorld.team0 &&
          matchStatus == MatchStatus.team0Victory) ||
      (localTeam == SimulationWorld.team1 &&
          matchStatus == MatchStatus.team1Victory);
}

/// High-performance 60–144 FPS Flame Renderer for TERRAVEIN: SOVEREIGNS OF 3021.
/// Renders Earth 3021's lush emerald terrain, swaying grasses, bioluminescent trees,
/// crystal water lagoons, 3021 solar habitat domes, discreet animated blue/green/yellow
/// Veins of Technology, all 6 Sovereign Classes & troops, and flashing combat lightning alerts.
class ExoFrontFlameGame extends FlameGame {
  static const double fixedStepSeconds = 1.0 / SimulationWorld.ticksPerSecond;

  final GameCatalog catalog;
  final String mapId;
  final int localTeam;
  final FactionId playerFaction;
  final FactionId enemyFaction;
  final int rngSeed;
  final AiDifficulty aiDifficulty;
  final bool enableEnemyAi;
  final MatchReplay? replay;
  final int commandDelayTicks;
  final void Function(CommandIntent command)? onLocalCommandDispatched;
  final TacticalAudioService audio;

  late final SimulationWorld simWorld;

  final ValueNotifier<HudTelemetry> hudNotifier =
      ValueNotifier<HudTelemetry>(const HudTelemetry());

  /// Dedicated zero-allocation `O(1)` notifier incremented immediately on every camera pan,
  /// zoom, edge-scroll, or minimap jump so `TacticalMinimap` redraws on the exact same vsync frame!
  final ValueNotifier<int> cameraNotifier = ValueNotifier<int>(0);

  /// Dedicated `60–144 FPS` Zero-GC phase clock driving `LiveSovereignPortraitWidget`,
  /// `LiveTroopHoloPortraitWidget`, and the 6-card Squad Mini-Portraits exclusively via
  /// `CustomPainter(repaint: portraitPhaseNotifier)` with zero widget `setState` rebuilds!
  final ValueNotifier<double> portraitPhaseNotifier = ValueNotifier<double>(0.0);

  /// Zero-GC `O(1)` tactile key-press halo notifier (`180 ms` decay ticked in `update`, zero `Timer` allocations).
  final ValueNotifier<String?> activeHotkeyFlashNotifier =
      ValueNotifier<String?>(null);
  double _hotkeyFlashRemainingSec = 0.0;

  /// Dedicated `O(1)` hover inspector notifier for Troops & Main Sovereigns (zero `BattleScreen` `setState`!).
  final ValueNotifier<HoveredUnitTelemetry?> hoveredUnitNotifier =
      ValueNotifier<HoveredUnitTelemetry?>(null);

  /// Active allied unstarted/unfinished construction slot currently hovered while a Builder or Sovereign is selected
  /// (drives the animated Hammer / Mallet indicator directly above the structure at `60–144 FPS`).
  int? hoveredAssistConstructionSlot;
  Offset? _lastHoverScreenPos;

  /// Currently LMB-inspected visible enemy defense structure (read-only range ring & chip; NEVER grants control).
  int? inspectedEnemyEntityId;

  /// Zero-GC 256-slot floating combat damage readout pool rendered in one `drawRawAtlas` batch.
  final FloatingDamageNumberRingBuffer floatingDamage =
      FloatingDamageNumberRingBuffer();
  final Int32List _prevHpCheckId = Int32List(SimulationWorld.maxEntities);
  final Int32List _prevHpCheckVal = Int32List(SimulationWorld.maxEntities);
  final Int32List _prevShieldCheckVal = Int32List(SimulationWorld.maxEntities);
  final Int32List _explicitCitadelDmgTick =
      Int32List(SimulationWorld.maxEntities)..fillRange(0, SimulationWorld.maxEntities, -1);
  final Int32List _explicitCitadelDmgAmount =
      Int32List(SimulationWorld.maxEntities);
  final Int32List _hpLagEntityId = Int32List(SimulationWorld.maxEntities);
  final Float32List _hpLagRatio = Float32List(SimulationWorld.maxEntities);

  SelectionVoiceFocus _activeVoiceFocus = SelectionVoiceFocus.none;
  int _focusedSubgroupIndex = 0;
  String? _focusedSubgroupSpecId;
  final int _focusedEscortIndex = 0;
  final Set<int> _prevHudSelectedIds = <int>{};
  int _squadPageOffset = 0;
  int _lastSquadTotalCount = 0;
  int _lastCastCommanderTick = -1;
  final List<int> _lastCastTroopSlotTick = <int>[-1, -1, -1];
  double _commanderLastDamageTime = -99.0;
  int _lastCommanderVitality = -1;

  /// Cached `1 Hz` stateHash string so HUD telemetry never recomputes full-world FNV-1a at 10Hz.
  String _lastPublishedHashHex = '00000000';
  int _lastHashTick = -1;

  final Set<int> selectedEntityIds = <int>{};
  final Map<int, Set<int>> controlGroups = <int, Set<int>>{
    1: <int>{},
    2: <int>{},
    3: <int>{},
    4: <int>{},
  };
  final List<OrderPing> _pings = <OrderPing>[];
  final List<VolumetricVfxInstance> _volumetricVfxs = <VolumetricVfxInstance>[];
  final List<_V600SkyVfx> _v600SkyVfxs = <_V600SkyVfx>[];
  final List<CombatLightningAlert> combatAlerts = <CombatLightningAlert>[];

  final MapWideSeismicTremorController helionovaTremor =
      MapWideSeismicTremorController();

  // v6.0.0+38: Client-only 1.60s Full-Map Perlin-Trauma Seismic Camera Shake (Zero simulation mutation!)
  double _seismicShakeTimeLeft = 0.0;
  double _seismicShakeMaxSec = 1.60;
  double _seismicShakeAmpPx = 18.0;
  double _nuclearFlashAlpha = 0.0;
  int? pendingIcbmReactorEntityId;

  /// Read-only remaining full-map seismic camera shake duration (seconds).
  double get seismicShakeTimeLeft => _seismicShakeTimeLeft;

  /// Enters manual `[Q]` target-lock mode for a player's `ULTIMATE-Ω` reactor.
  bool enterIcbmTargetMode(int reactorEntityId) {
    if (isReplayMode || simWorld.matchStatus != MatchStatus.ongoing) return false;
    final slot = simWorld.findSlotByEntityId(reactorEntityId);
    if (slot < 0 ||
        simWorld.teamIds[slot] != localTeam ||
        simWorld.underConstruction[slot] != 0) {
      return false;
    }
    final spec = catalog.byIndex(simWorld.specIndices[slot]);
    if (!spec.isUltimateReactor) return false;
    if (simWorld.abilityCooldownLeft[slot] > 0) return false;
    pendingBuildSpecId = null;
    pendingIcbmReactorEntityId = reactorEntityId;
    _publishHudTelemetry();
    return true;
  }

  void cancelIcbmTargetMode() {
    if (pendingIcbmReactorEntityId == null) return;
    pendingIcbmReactorEntityId = null;
    _publishHudTelemetry();
  }

  /// Dispatches manual [LaunchUltimateMissileCommand] onto the clicked enemy or map coordinate!
  bool tryConfirmIcbmTargetAtScreen(Offset screenPos) {
    final rid = pendingIcbmReactorEntityId;
    if (rid == null || isReplayMode) return false;
    final rSlot = simWorld.findSlotByEntityId(rid);
    if (rSlot < 0 || simWorld.teamIds[rSlot] != localTeam) {
      cancelIcbmTargetMode();
      return false;
    }
    final worldCell = screenToWorldCell(screenPos);
    final pickedSlot = _pickEntityAtScreen(screenPos);
    int targetEid = 0;
    double tx = worldCell.dx.clamp(1.0, simWorld.mapWidth - 2.0);
    double ty = worldCell.dy.clamp(1.0, simWorld.mapHeight - 2.0);
    if (pickedSlot >= 0 &&
        simWorld.teamIds[pickedSlot] != localTeam &&
        simWorld.teamIds[pickedSlot] != SimulationWorld.teamNeutral) {
      targetEid = simWorld.entityIds[pickedSlot];
      tx = simWorld.posXRaw[pickedSlot] / Fix32.scaleFactor;
      ty = simWorld.posYRaw[pickedSlot] / Fix32.scaleFactor;
    }
    _dispatchLocalCommand(
      LaunchUltimateMissileCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        reactorEntityId: rid,
        targetEntityId: targetEid,
        targetX: Fix32.fromDouble(tx),
        targetY: Fix32.fromDouble(ty),
      ),
    );
    _pings.add(OrderPing(
      worldCell: Offset(tx, ty),
      color: const Color(0xFFFF1744),
      maxRadiusPx: cellSize * 4.5,
      totalTtl: 1.85,
    ));
    pendingIcbmReactorEntityId = null;
    _publishHudTelemetry();
    return true;
  }
  final GroundCraterRingBuffer groundCraters = GroundCraterRingBuffer(capacity: 192);
  final GroundTreadTrailRingBuffer treadTrails = GroundTreadTrailRingBuffer(capacity: 2048);
  final SandDustPuffRingBuffer sandDustPuffs = SandDustPuffRingBuffer(capacity: 256);
  final PersistentBattlefieldAftermathLayer battlefieldAftermath =
      PersistentBattlefieldAftermathLayer(capacity: 2048);
  final DeathDisassemblyBurstPool deathBurstPool = DeathDisassemblyBurstPool();
  final Int32List _wheelEntityId = Int32List(SimulationWorld.maxEntities);
  final Float32List _wheelPhaseRad = Float32List(SimulationWorld.maxEntities);
  final Float32List _lastTrackX = Float32List(SimulationWorld.maxEntities);
  final Float32List _lastTrackY = Float32List(SimulationWorld.maxEntities);

  /// Read-only `O(1)` wheel angular phase accessor (radians) for testing & telemetry.
  double wheelPhaseForSlot(int slot) =>
      (slot >= 0 && slot < _wheelPhaseRad.length) ? _wheelPhaseRad[slot] : 0.0;

  // v5.9.0+37 Zero-GC 60-144 FPS Sovereign Hero locomotion, stride & turn-bank buffers (client-only!)
  final Int32List _heroAnimEntityId = Int32List(SimulationWorld.maxEntities);
  final Float32List _heroStridePhaseRad = Float32List(SimulationWorld.maxEntities);
  final Float32List _heroLocomotionBlend = Float32List(SimulationWorld.maxEntities);
  final Float32List _heroLastWorldX = Float32List(SimulationWorld.maxEntities);
  final Float32List _heroLastWorldY = Float32List(SimulationWorld.maxEntities);
  final Float32List _heroTurnBank = Float32List(SimulationWorld.maxEntities);

  /// Read-only `O(1)` Sovereign distance-integrated stride phase (radians) for testing & telemetry.
  double heroStridePhaseForSlot(int slot) =>
      (slot >= 0 && slot < _heroStridePhaseRad.length) ? _heroStridePhaseRad[slot] : 0.0;

  /// Read-only `O(1)` Sovereign locomotion blend (`0.0` Idle .. `1.0` Full Stride).
  double heroLocomotionBlendForSlot(int slot) =>
      (slot >= 0 && slot < _heroLocomotionBlend.length) ? _heroLocomotionBlend[slot] : 0.0;
  final WindFieldDP windField = WindFieldDP();
  static const int _yBuckets = 256;
  static const List<int> _ciuraGaps = <int>[132, 57, 23, 10, 4, 1];
  final Int32List _sortedSlots = Int32List(SimulationWorld.maxEntities);
  final Int32List _airSlots = Int32List(SimulationWorld.maxEntities);
  final Int32List _groundBucketHead = Int32List(_yBuckets);
  final Int32List _groundBucketTail = Int32List(_yBuckets);
  final Int32List _groundBucketCount = Int32List(_yBuckets);
  final Int32List _airBucketHead = Int32List(_yBuckets);
  final Int32List _airBucketTail = Int32List(_yBuckets);
  final Int32List _airBucketCount = Int32List(_yBuckets);
  final Int32List _bucketNext = Int32List(SimulationWorld.maxEntities);

  // Client-only 60-144 FPS shortest-arc orientation & sub-tick position smoothing buffers (Zero-GC, 100% outside SimulationWorld!)
  final Int32List _visualYawEntityId = Int32List(SimulationWorld.maxEntities);
  final Float64List _visualYaw = Float64List(SimulationWorld.maxEntities);
  final Float64List _visualTurretYaw = Float64List(SimulationWorld.maxEntities);
  final Int32List _prevPosEntityId = Int32List(SimulationWorld.maxEntities);
  final Int32List _prevPosXRaw = Int32List(SimulationWorld.maxEntities);
  final Int32List _prevPosYRaw = Int32List(SimulationWorld.maxEntities);

  static const double _refBackdropCellSize = 28.0;
  static const int terrainChunkCells = 32;
  static const int maxResidentTerrainChunks = 28;
  static const double minZoomCellSize = 12.0;
  static const double defaultZoomCellSize = 36.0;
  static const double maxZoomCellSize = 68.0;

  // Bounded O(1) Doubly-Linked LRU Spatial Chunk Cache (`16 × 11 = 176` virtual slots on `512×336`,
  // strictly capped at `<= 28` live `ui.Picture` GPU display lists for O(1) bounded RAM/VRAM!)
  List<ui.Picture?> _groundChunks = const <ui.Picture?>[];
  List<ui.Picture?> _veinChunks = const <ui.Picture?>[];
  Int32List _groundLruPrev = Int32List(0);
  Int32List _groundLruNext = Int32List(0);
  int _groundLruHead = -1;
  int _groundLruTail = -1;
  int _groundResidentCount = 0;
  int _groundEvictionCount = 0;

  Int32List _veinLruPrev = Int32List(0);
  Int32List _veinLruNext = Int32List(0);
  int _veinLruHead = -1;
  int _veinLruTail = -1;
  int _veinResidentCount = 0;

  int _chunksX = 0;
  int _chunksY = 0;
  int _cachedBackdropMapW = -1;
  int _cachedBackdropMapH = -1;

  /// Number of lazy `32×32` ground chunks currently resident in GPU display-list memory (`<= 28`).
  int get allocatedGroundChunkCount => _groundResidentCount;

  /// Number of distant ground chunks cleanly evicted (`dispose()`) by the `O(1)` LRU policy.
  int get evictedTerrainChunkCount => _groundEvictionCount;

  int get totalTerrainChunkGridCount => _chunksX * _chunksY;

  double _accumulator = 0.0;
  double _visualTime = 0.0;
  int _commandSequence = 1;
  bool _isPaused = false;
  double playbackSpeed = 1.0;
  bool revealAllFog = false;
  bool _centeredInitialCamera = false;
  bool _lastResizeWasLandscape = false;
  Vector2 _lastViewportSize = Vector2.zero();

  bool get isPaused => _isPaused;
  set isPaused(bool value) {
    if (_isPaused == value) return;
    _isPaused = value;
    if (_isPaused) {
      audio.stopBattleMusic();
    } else if (isMounted && simWorld.matchStatus == MatchStatus.ongoing) {
      audio.startBattleMusic();
    }
  }

  // Base / Crystal placement preview state
  String? pendingBuildSpecId;
  Offset? buildHoverWorldCell;
  int? wallDragStartCellX;
  int? wallDragStartCellY;
  int? wallDragEndCellX;
  int? wallDragEndCellY;

  bool get isPlacingDefensiveWall =>
      pendingBuildSpecId != null &&
      catalog.containsId(pendingBuildSpecId!) &&
      catalog.byId(pendingBuildSpecId!).isDefensiveWall;

  /// Computes a contiguous 1-cell Bresenham line between `(x0, y0)` and `(x1, y1)`
  /// for click-and-drag fortress wall placement (capped at `32` contiguous tiles per stroke).
  static List<(int, int)> computeWallLineCells(int x0, int y0, int x1, int y1) {
    final out = <(int, int)>[];
    var cx = x0;
    var cy = y0;
    final dx = (x1 - x0).abs();
    final sx = x0 < x1 ? 1 : -1;
    final dy = -(y1 - y0).abs();
    final sy = y0 < y1 ? 1 : -1;
    var err = dx + dy;
    while (out.length < 32) {
      out.add((cx, cy));
      if (cx == x1 && cy == y1) break;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        cx += sx;
      }
      if (e2 <= dx) {
        err += dx;
        cy += sy;
      }
    }
    return out;
  }

  // Camera state (world cell coordinates -> pixels)
  double cellSize = defaultZoomCellSize;
  Offset cameraOriginPx = const Offset(-40, -40);

  // Drag selection box in screen coordinates
  Offset? dragSelectStartScreen;
  Offset? dragSelectCurrentScreen;

  // Keyboard & Mouse Screen-Edge pan velocities
  Offset keyboardPanDir = Offset.zero;
  Offset mouseEdgePanVelocityPx = Offset.zero;

  // Pre-allocated reusable paints for high-FPS zero-jank rendering
  final Paint _outerVoidPaint = Paint()..color = const Color(0xFF051314);
  final Paint _borderPaint = Paint()
    ..color = const Color(0x6610B981)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  final Paint _fogUnexploredPaint = Paint()
    ..color = const Color(0xFF020509)
    ..isAntiAlias = false;
  final Paint _fogUnexploredFeatherPaint = Paint()
    ..color = const Color(0xFF020509)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.5);
  final Paint _fogExploredBlurPaint = Paint()
    ..color = const Color(0x62040D14)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9.5);
  final Path _fogShroudPath = Path();
  final Path _fogDarkPath = Path();
  final Path _fogDarkCorePath = Path();

  // Smart [H] Toggle Camera Lock state (client-only O(1), zero SimulationWorld mutation)
  static const double maxCohesiveSquadLockSpreadCells = 12.5;
  static const double maxCohesiveSquadAutoReleaseCells = 15.5;
  int? cameraLockedEntityId;
  bool cameraLockedToSquadCentroid = false;
  bool get isCameraLocked =>
      cameraLockedEntityId != null || cameraLockedToSquadCentroid;

  int _voiceCadenceCounter = 0;

  // O(1) Zero-GC cached overhead Nameplate TextPainters: `specIndex * 6 + style`
  late final List<TextPainter?> _overheadNamePainters =
      List<TextPainter?>.filled(catalog.objects.length * 6, null);
  final Paint _nameplateBgPaint = Paint()..color = const Color(0xB8020617);
  final Paint _nameplateBorderPaint = Paint()
    ..color = const Color(0x5538BDF8)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9;
  final Paint _enemyHpFillPaint = Paint()..color = const Color(0xFFEF4444);
  final Paint _hpLagFillPaint = Paint()..color = const Color(0xFFFDE047);
  final Paint _stealthFadePaint = Paint()..color = const Color(0x7AFFFFFF);
  final Paint _stealthEyeStroke = Paint()
    ..color = const Color(0xFF34D399)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.25;
  final Paint _stealthEyeDot = Paint()..color = const Color(0xFF6EE7B7);
  final TacticalRangeDecalRenderer rangeDecalRenderer =
      TacticalRangeDecalRenderer();
  final Paint _selectRingPaint = Paint()
    ..color = const Color(0x6E34D399)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.25;
  final Paint _selectRingInnerPaint = Paint()
    ..color = const Color(0x1C34D399)
    ..style = PaintingStyle.fill;

  // v6.6.0+44: Zero-GC RMB Empty-Start Hold & Continuous Sweep Selection state
  bool _rmbSweepActive = false;
  bool _rmbSweepReplaceStructureOnFirstHit = false;
  bool _rmbSweepCapturedAny = false;
  Offset? _rmbSweepLastScreen;
  final Uint8List _rmbSweepVisitedSlot = Uint8List(SimulationWorld.maxEntities);
  static const int _rmbSweepTrailCap = 12;
  final Float32List _rmbSweepTrailX = Float32List(_rmbSweepTrailCap);
  final Float32List _rmbSweepTrailY = Float32List(_rmbSweepTrailCap);
  int _rmbSweepTrailCount = 0;
  int _rmbSweepTrailHead = 0;
  final Paint _rmbSweepTrailPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 1.25
    ..isAntiAlias = true;
  // v6.9.0+47: Zero-GC RMB Light-Blue Marquee Box Selection state
  Offset? rmbMarqueeStartScreen;
  Offset? rmbMarqueeCurrentScreen;
  bool _rmbMarqueeActive = false;
  bool _rmbMarqueeAdditive = false;
  bool _rmbMarqueeCapturedAny = false;
  int _rmbMarqueeInitialCount = 0;
  final Int32List _rmbMarqueeInitialIds = Int32List(SimulationWorld.maxEntities);
  int _rmbMarqueeInitialMobileCount = 0;
  final Int32List _rmbMarqueeInitialMobileIds =
      Int32List(SimulationWorld.maxEntities);
  final Uint8List _rmbMarqueeMatchedSlot =
      Uint8List(SimulationWorld.maxEntities);
  int _rmbMarqueeLastSelHash = 0;
  int _rmbMarqueeLastSelCount = -1;
  final Paint _rmbBoxFill = Paint()..color = const Color(0x2238BDF8);
  final Paint _rmbBoxOuterGlow = Paint()
    ..color = const Color(0x4838BDF8)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  final Paint _rmbBoxStroke = Paint()
    ..color = const Color(0xF27DD3FC)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.75;
  final Paint _rmbBoxCorner = Paint()
    ..color = const Color(0xFFE0F2FE)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0
    ..strokeCap = StrokeCap.square;
  final Paint _hpBgPaint = Paint()..color = const Color(0xCC020617);
  final Paint _hpFillPaint = Paint()..color = const Color(0xFF22C55E);
  final Paint _shieldFillPaint = Paint()..color = const Color(0xFF38BDF8);
  final Paint _dragBoxFill = Paint()..color = const Color(0x2400E5FF);
  final Paint _dragBoxStroke = Paint()
    ..color = const Color(0xCC00E5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final Paint _grassPaintA = Paint()
    ..color = const Color(0xAA15803D)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.65
    ..strokeCap = StrokeCap.round;
  final Paint _grassPaintB = Paint()
    ..color = const Color(0x9E22C55E)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.35
    ..strokeCap = StrokeCap.round;
  final Paint _grassPaintSun = Paint()
    ..color = const Color(0x8884CC16)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15
    ..strokeCap = StrokeCap.round;
  final Paint _ghostLayerPaint = Paint()..color = const Color(0x9EFFFFFF);

  ExoFrontFlameGame({
    required this.catalog,
    this.mapId = 'terra_3021_nexus',
    this.localTeam = SimulationWorld.team0,
    this.playerFaction = FactionId.solarHuman,
    this.enemyFaction = FactionId.phageVirus,
    this.rngSeed = 302101,
    this.aiDifficulty = AiDifficulty.recruit,
    this.enableEnemyAi = true,
    this.replay,
    this.commandDelayTicks = 1,
    this.onLocalCommandDispatched,
    TacticalAudioService? audioService,
  }) : audio = audioService ?? TacticalAudioService() {
    if (replay != null) {
      final pFac = FactionId.fromString(replay!.playerFaction);
      final eFac = FactionId.fromString(replay!.enemyFaction);
      final t0Fac = replay!.localTeam == SimulationWorld.team1 ? eFac : pFac;
      final t1Fac = replay!.localTeam == SimulationWorld.team1 ? pFac : eFac;
      simWorld = SimulationWorld.forMap(
        catalog: catalog,
        mapId: replay!.mapId,
        seed: replay!.rngSeed,
        team0Faction: t0Fac,
        team1Faction: t1Fac,
        enableEnemyAi: replay!.enableEnemyAi,
        aiTeam: replay!.aiTeam,
        aiDifficulty: AiDifficulty.fromId(replay!.aiDifficulty),
      );
      for (final cmd in replay!.commands) {
        simWorld.enqueueCommand(cmd, recordForReplay: false);
      }
      revealAllFog = true;
    } else {
      final t0Fac =
          localTeam == SimulationWorld.team0 ? playerFaction : enemyFaction;
      final t1Fac =
          localTeam == SimulationWorld.team0 ? enemyFaction : playerFaction;
      simWorld = SimulationWorld.forMap(
        catalog: catalog,
        mapId: mapId,
        seed: rngSeed,
        team0Faction: t0Fac,
        team1Faction: t1Fac,
        enableEnemyAi: enableEnemyAi,
        aiTeam: 1 - localTeam,
        aiDifficulty: aiDifficulty,
      );
    }
    CyborgKinematicDpTable.ensureInitialized();
    _snapshotPrevPositions();
    _selectInitialHeroAndSquad();
  }

  void _snapshotPrevPositions() {
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) {
        _prevPosEntityId[i] = 0;
        continue;
      }
      _prevPosEntityId[i] = simWorld.entityIds[i];
      _prevPosXRaw[i] = simWorld.posXRaw[i];
      _prevPosYRaw[i] = simWorld.posYRaw[i];
    }
  }

  double _interpolatedWorldX(int slot, double alpha) {
    final curRaw = simWorld.posXRaw[slot];
    if (_prevPosEntityId[slot] != simWorld.entityIds[slot] || alpha >= 0.999) {
      return curRaw / Fix32.scaleFactor;
    }
    final prevRaw = _prevPosXRaw[slot];
    final diff = curRaw - prevRaw;
    // Sub-tick jitter deadband (< 96 raw Q16.16 = ~0.0015 cell): keeps contacting units rock-steady!
    if (diff.abs() < 96 || diff.abs() > Fix32.scaleFactor * 3) {
      return curRaw / Fix32.scaleFactor;
    }
    return (prevRaw + diff * alpha) / Fix32.scaleFactor;
  }

  double _interpolatedWorldY(int slot, double alpha) {
    final curRaw = simWorld.posYRaw[slot];
    if (_prevPosEntityId[slot] != simWorld.entityIds[slot] || alpha >= 0.999) {
      return curRaw / Fix32.scaleFactor;
    }
    final prevRaw = _prevPosYRaw[slot];
    final diff = curRaw - prevRaw;
    if (diff.abs() < 96 || diff.abs() > Fix32.scaleFactor * 3) {
      return curRaw / Fix32.scaleFactor;
    }
    return (prevRaw + diff * alpha) / Fix32.scaleFactor;
  }

  bool get isReplayMode => replay != null;

  double get visualTime => _visualTime;

  /// Pulses an `O(1)` Zero-GC `180 ms` tactile halo on the HUD tile matching [keyBadge]
  /// (`'A'`, `'S'`, `'B'`, `'1'`..`'6'`, `'Q'`, `'W'`, `'E'`, `'R'`, `'H'`, `'TAB'`).
  void pulseHotkeyFlash(String keyBadge, {double durationSec = 0.18}) {
    _hotkeyFlashRemainingSec = durationSec;
    activeHotkeyFlashNotifier.value = keyBadge;
  }

  @override
  void onMount() {
    super.onMount();
    audio.resetMatchAudioLock();
    audio.ensureStudioSfxLoaded();
    V620SolarOrdnanceAndVfxRenderer.instance.ensureLoaded();
    V640BlenderWorldRenderer.instance.ensureLoaded();
    V650SolarCitadelRenderer.instance.clearDynamicState();
    V650SolarCitadelRenderer.instance.ensureLoaded();
    V670HeroSolarRenderer.instance.clearDynamicState();
    V670HeroSolarRenderer.instance.ensureLoaded();
    V690AurelioSpecialQRenderer.instance.clearDynamicState();
    V690AurelioSpecialQRenderer.instance.ensureLoaded();
    V710HelionovaHBombRenderer.instance.clearDynamicState();
    V710HelionovaHBombRenderer.instance.ensureLoaded();
    helionovaTremor.clear();
    if (!_isPaused && !isReplayMode && simWorld.matchStatus == MatchStatus.ongoing) {
      audio.startBattleMusic();
      _speakLocalSovereignVoice(
        bypassCooldown: true,
        forceInitialCanonical: true,
      );
    }
    _publishHudTelemetry();
  }

  void _speakLocalSovereignVoice({
    required bool bypassCooldown,
    bool forceInitialCanonical = false,
  }) {
    if (isReplayMode) return;
    final fac = simWorld.factionOfTeam(localTeam);
    if (!fac.isPlayable) return;
    final fSpec = catalog.factionById(fac);
    final heroName = catalog.byId(fSpec.heroSpecId).name;
    audio.speakHeroBattleCry(
      fSpec,
      heroName: heroName,
      bypassCooldown: bypassCooldown,
      forceInitialCanonical: forceInitialCanonical,
    );
  }

  SelectionVoiceFocus _classifyCurrentSelectionFocus() {
    if (selectedEntityIds.isEmpty) return SelectionVoiceFocus.none;
    var hasCommander = false;
    var hasTroopOrStructure = false;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.isCommander) {
        hasCommander = true;
      } else {
        hasTroopOrStructure = true;
      }
    }
    if (hasTroopOrStructure) return SelectionVoiceFocus.troop;
    if (hasCommander) return SelectionVoiceFocus.sovereign;
    return SelectionVoiceFocus.none;
  }

  void _notifyPlayerSelectionChangedForVoice() {
    final nextFocus = _classifyCurrentSelectionFocus();
    if (nextFocus == SelectionVoiceFocus.none) return;
    final prevFocus = _activeVoiceFocus;
    _activeVoiceFocus = nextFocus;
    if (isReplayMode || _isPaused) return;
    // Occasional natural voice cadence (never spams on every click; obeys 24s cooldown + 1-in-4 gate!)
    if (prevFocus != SelectionVoiceFocus.none &&
        prevFocus != nextFocus &&
        nextFocus == SelectionVoiceFocus.sovereign) {
      if ((_voiceCadenceCounter++ % 4) == 2) {
        _speakLocalSovereignVoice(
          bypassCooldown: false,
          forceInitialCanonical: false,
        );
      }
    }
  }

  void _maybeTriggerOccasionalSovereignBuildOrForgeVoice({
    required bool isCommanderAction,
  }) {
    if (!isCommanderAction || isReplayMode || _isPaused) return;
    if ((_voiceCadenceCounter++ % 3) == 1) {
      _speakLocalSovereignVoice(
        bypassCooldown: false,
        forceInitialCanonical: false,
      );
    }
  }

  void _disposeTerrainChunks() {
    for (final p in _groundChunks) {
      p?.dispose();
    }
    for (final p in _veinChunks) {
      p?.dispose();
    }
    _groundChunks = const <ui.Picture?>[];
    _veinChunks = const <ui.Picture?>[];
    _groundLruPrev = Int32List(0);
    _groundLruNext = Int32List(0);
    _groundLruHead = -1;
    _groundLruTail = -1;
    _groundResidentCount = 0;
    _veinLruPrev = Int32List(0);
    _veinLruNext = Int32List(0);
    _veinLruHead = -1;
    _veinLruTail = -1;
    _veinResidentCount = 0;
    _chunksX = 0;
    _chunksY = 0;
    _cachedBackdropMapW = -1;
    _cachedBackdropMapH = -1;
  }

  @override
  void onRemove() {
    audio.stopAllActiveSfxAndLoops();
    V710HelionovaHBombRenderer.instance.clearDynamicState();
    helionovaTremor.clear();
    floatingDamage.dispose();
    rangeDecalRenderer.dispose();
    _disposeTerrainChunks();
    super.onRemove();
  }

  /// Returns `true` strictly when `>= 2` allied entities are selected and **EVERY** member
  /// is a Builder (`isHarvester` / `buildsIds.isNotEmpty`) or the Main Sovereign (`isCommander`).
  bool get isCooperativeEngineeringSelection {
    if (selectedEntityIds.length < 2) return false;
    var hasBuilder = false;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.active[s] == 0 || simWorld.teamIds[s] != localTeam) {
        return false;
      }
      final sp = catalog.byIndex(simWorld.specIndices[s]);
      if (sp.isHarvester || (sp.isMobile && sp.buildsIds.isNotEmpty && !sp.isCommander)) {
        hasBuilder = true;
      } else if (!sp.isCommander) {
        return false;
      }
    }
    return hasBuilder;
  }

  /// Returns `true` when [isCooperativeEngineeringSelection] also contains the Main Sovereign.
  bool get hasCooperativeHeroInSelection {
    if (!isCooperativeEngineeringSelection) return false;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s >= 0 && catalog.byIndex(simWorld.specIndices[s]).isCommander) {
        return true;
      }
    }
    return false;
  }

  /// Returns the entity IDs of all allied builders currently selected alongside the primary entity.
  List<int> selectedCooperativeBuilderIds({int? excludeEntityId}) {
    final ids = <int>[];
    for (final id in selectedEntityIds) {
      if (id == excludeEntityId) continue;
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.active[s] == 0 || simWorld.teamIds[s] != localTeam) {
        continue;
      }
      final sp = catalog.byIndex(simWorld.specIndices[s]);
      if (sp.isHarvester || sp.isCommander || (sp.isMobile && sp.buildsIds.isNotEmpty)) {
        ids.add(id);
      }
    }
    return ids;
  }

  /// Strict `O(1)` eligibility guard for the momentary `Hold-[B]` build/production matrix (`v6.2.0+40`):
  /// ONLY opens while holding `[B]` when the player has explicitly selected with LMB:
  /// - Single Sovereign Hero (`hero_*`), OR
  /// - Single Builder (`bld_*`), OR
  /// - Single allied completed Producer / Bimodal Artillery structure (or `ULTIMATE-Ω` Reactor in any stage), OR
  /// - Pure cooperative engineering group (`N × bld_*` OR `N × bld_* + hero_*`, no stray combat troops).
  bool canOpenHoldBuildMenuForSelection() {
    if (selectedEntityIds.isEmpty) return false;
    if (selectedEntityIds.length == 1) {
      final s = simWorld.findSlotByEntityId(selectedEntityIds.first);
      if (s < 0 || simWorld.active[s] == 0 || simWorld.teamIds[s] != localTeam) {
        return false;
      }
      final sp = catalog.byIndex(simWorld.specIndices[s]);
      if (sp.isUltimateReactor) return true;
      if (simWorld.underConstruction[s] != 0) return false;
      return sp.isCommander ||
          sp.isHarvester ||
          sp.isBimodalArtillery ||
          sp.buildsIds.isNotEmpty ||
          sp.producesIds.isNotEmpty;
    }
    return isCooperativeEngineeringSelection;
  }

  /// Smart click-through check: during pending structure placement (when NOT snapping an Energy Crystal
  /// onto an unoccupied neutral sanctuary socket), clicking directly over an existing allied unit,
  /// builder, Sovereign, or structure cancels placement and selects that entity immediately instead
  /// of trapping the player in a failed red-ping placement loop.
  bool shouldClickThroughPlacementToSelect(Offset screenPos) {
    final specId = pendingBuildSpecId;
    if (specId == null || !catalog.containsId(specId)) return false;
    final targetSpec = catalog.byId(specId);
    if (targetSpec.isEnergyCrystal) {
      final cell = screenToWorldCell(screenPos);
      if (simWorld.findSnapCrystalSocket(
            cell.dx.round(),
            cell.dy.round(),
            forTeam: localTeam,
          ) !=
          null) {
        return false;
      }
    }
    final hitSlot = _pickEntityAtScreen(screenPos, radiusTolerancePx: 22.0);
    return hitSlot >= 0 &&
        simWorld.active[hitSlot] != 0 &&
        simWorld.teamIds[hitSlot] == localTeam;
  }

  void _selectInitialHeroAndSquad() {
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isCommander) {
        selectedEntityIds.add(simWorld.entityIds[i]);
      }
    }
    _activeVoiceFocus = _classifyCurrentSelectionFocus();
  }

  void _dispatchLocalCommand(CommandIntent cmd) {
    if (isReplayMode) return;
    simWorld.enqueueCommand(cmd, recordForReplay: true);
    onLocalCommandDispatched?.call(cmd);
  }

  void receiveRemoteLockstepCommand(CommandIntent cmd) {
    simWorld.enqueueCommand(cmd, recordForReplay: true);
  }

  Offset screenToWorldCell(Offset screenPos) {
    return (screenPos + cameraOriginPx) / cellSize;
  }

  Offset worldCellToScreen(double wx, double wy) {
    return Offset(wx * cellSize, wy * cellSize) - cameraOriginPx;
  }

  Rect get viewportWorldCells {
    if (!hasLayout) {
      return const Rect.fromLTWH(0, 0, 20, 14);
    }
    final topLeft = screenToWorldCell(Offset.zero);
    final bottomRight = screenToWorldCell(Offset(size.x, size.y));
    return Rect.fromPoints(topLeft, bottomRight);
  }

  @override
  void onGameResize(Vector2 size) {
    final prevViewport = _lastViewportSize.clone();
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    _lastViewportSize = size.clone();
    // Clear stale edge-scroll velocity on Fullscreen toggle / viewport resize so margins recalibrate cleanly!
    mouseEdgePanVelocityPx = Offset.zero;

    final isNowLandscape = size.x >= size.y;
    final rotatedIntoLandscapeEarly =
        !_lastResizeWasLandscape && isNowLandscape && simWorld.currentTick < 60;
    _lastResizeWasLandscape = isNowLandscape;

    if (!_centeredInitialCamera || rotatedIntoLandscapeEarly) {
      _centeredInitialCamera = true;
      cellSize = (isNowLandscape && size.y < 460) ? 30.0 : defaultZoomCellSize;
      centerCameraOnTeamBase(localTeam);
    } else if (prevViewport.x > 1.0 && prevViewport.y > 1.0) {
      // Preserve exact world-cell center when toggling Fullscreen or resizing browser window!
      final oldCenterCellX =
          (cameraOriginPx.dx + prevViewport.x * 0.5) / cellSize;
      final oldCenterCellY =
          (cameraOriginPx.dy + prevViewport.y * 0.5) / cellSize;
      cameraOriginPx = Offset(
        oldCenterCellX * cellSize - size.x * 0.5,
        oldCenterCellY * cellSize - size.y * 0.5,
      );
      _clampCamera();
      _notifyCameraChanged();
    } else {
      _clampCamera();
    }
  }

  /// Centers camera on the team's Sovereign Citadel-Temple (`1/1`), falling back cleanly
  /// at Tick 0 to the Sovereign Hero expedition (`hero_*`), any structure, or first unit.
  void centerCameraOnTeamBase(int teamId) {
    final maxSlot = simWorld.activeHighWaterSlot;
    var baseSlot = -1;
    var heroSlot = -1;
    var structSlot = -1;
    var anySlot = -1;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != teamId) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMainBase) {
        baseSlot = i;
        break;
      }
      if (heroSlot < 0 && spec.isCommander) {
        heroSlot = i;
      } else if (structSlot < 0 && spec.isStructure) {
        structSlot = i;
      } else if (anySlot < 0 && !spec.isObstacle && !spec.isResource) {
        anySlot = i;
      }
    }
    final targetSlot = baseSlot >= 0
        ? baseSlot
        : (heroSlot >= 0 ? heroSlot : (structSlot >= 0 ? structSlot : anySlot));
    if (targetSlot < 0) return;
    centerCameraOnWorldCell(
      Fix32.fromRaw(simWorld.posXRaw[targetSlot]).toDouble(),
      Fix32.fromRaw(simWorld.posYRaw[targetSlot]).toDouble(),
    );
  }

  void _syncSpatialAudioListener() {
    if (!hasLayout || size.x <= 0 || size.y <= 0) return;
    audio.updateListener(
      worldX: (cameraOriginPx.dx + size.x * 0.5) / cellSize,
      worldY: (cameraOriginPx.dy + size.y * 0.5) / cellSize,
      cellSize: cellSize,
    );
  }

  void _notifyCameraChanged() {
    try {
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          cameraNotifier.value = (cameraNotifier.value + 1) & 0x3FFFFFFF;
        });
        return;
      }
    } on Object {
      // Headless unit test without SchedulerBinding initialized
    }
    cameraNotifier.value = (cameraNotifier.value + 1) & 0x3FFFFFFF;
  }

  void panCameraByScreenDelta(Offset screenDelta) {
    if (screenDelta == Offset.zero) return;
    cameraOriginPx -= screenDelta;
    _clampCamera();
    _syncSpatialAudioListener();
    _notifyCameraChanged();
  }

  void zoomAtScreenPoint(double scaleFactor, Offset focalScreen) {
    final beforeWorld = screenToWorldCell(focalScreen);
    cellSize =
        (cellSize * scaleFactor).clamp(minZoomCellSize, maxZoomCellSize);
    cameraOriginPx =
        Offset(beforeWorld.dx * cellSize, beforeWorld.dy * cellSize) -
            focalScreen;
    _clampCamera();
    _syncSpatialAudioListener();
    _notifyCameraChanged();
  }

  /// Notifies the spatial DSP audio engine when a player clicks anywhere in the
  /// battlefield viewport so distant nuclear explosions sound lower, deeper, and more muffled.
  void notifyMapViewportClicked(Offset localScreenPos) {
    if (!hasLayout || cellSize <= 0.0) return;
    final worldCell = screenToWorldCell(localScreenPos);
    audio.setTransientHelionovaListenPoint(worldCell.dx, worldCell.dy);
  }

  void centerCameraOnWorldCell(double wx, double wy) {
    if (!hasLayout) return;
    cameraOriginPx = Offset(
      wx * cellSize - size.x * 0.5,
      wy * cellSize - size.y * 0.5,
    );
    _clampCamera();
    if (audio.helionovaDsp.hasActiveVoices) {
      audio.setTransientHelionovaListenPoint(wx, wy);
    }
    _syncSpatialAudioListener();
    _notifyCameraChanged();
  }

  void _clampCamera() {
    if (!hasLayout) return;
    final maxWorldPxX = simWorld.mapWidth * cellSize;
    final maxWorldPxY = simWorld.mapHeight * cellSize;
    cameraOriginPx = Offset(
      cameraOriginPx.dx.clamp(
        -140.0,
        math.max(0.0, maxWorldPxX - size.x + 140.0),
      ),
      cameraOriginPx.dy.clamp(
        -140.0,
        math.max(0.0, maxWorldPxY - size.y + 180.0),
      ),
    );
  }

  void startBuildingPlacement(String structureSpecId) {
    if (isReplayMode) return;
    pendingBuildSpecId = structureSpecId;
    _publishHudTelemetry();
  }

  void cancelBuildingPlacement() {
    if (pendingBuildSpecId == null) return;
    pendingBuildSpecId = null;
    buildHoverWorldCell = null;
    wallDragStartCellX = null;
    wallDragStartCellY = null;
    wallDragEndCellX = null;
    wallDragEndCellY = null;
    _publishHudTelemetry();
  }

  /// Places a contiguous 1-cell line of defensive walls along `(x0, y0) -> (x1, y1)`.
  int tryConfirmWallLine({
    required int x0,
    required int y0,
    required int x1,
    required int y1,
    bool keepPlacementMode = false,
  }) {
    final specId = pendingBuildSpecId;
    wallDragStartCellX = null;
    wallDragStartCellY = null;
    wallDragEndCellX = null;
    wallDragEndCellY = null;
    if (specId == null || isReplayMode || !catalog.containsId(specId)) return 0;
    final spec = catalog.byId(specId);
    if (!spec.isDefensiveWall) return 0;

    int? builderId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s >= 0 && catalog.byIndex(simWorld.specIndices[s]).buildsIds.contains(specId)) {
        builderId = id;
        break;
      }
    }
    if (builderId == null) {
      var bestDist = 999999.0;
      final maxSlot = simWorld.activeHighWaterSlot;
      for (var i = 0; i <= maxSlot; i++) {
        if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
        if (!catalog.byIndex(simWorld.specIndices[i]).buildsIds.contains(specId)) continue;
        final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
        final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
        final d = (wx - x0) * (wx - x0) + (wy - y0) * (wy - y0);
        if (d < bestDist) {
          bestDist = d;
          builderId = simWorld.entityIds[i];
        }
      }
    }
    if (builderId == null) return 0;

    final helpers = selectedCooperativeBuilderIds(excludeEntityId: builderId);
    final cells = computeWallLineCells(x0, y0, x1, y1);
    var budget = simWorld.teamMinerals[localTeam];
    var placed = 0;
    for (final (cx, cy) in cells) {
      if (budget < spec.manaCost) break;
      if (!simWorld.canPlaceStructure(specId, localTeam, cx, cy)) continue;
      _dispatchLocalCommand(
        BuildStructureCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          workerEntityId: builderId,
          structureSpecId: specId,
          cellX: cx,
          cellY: cy,
          helperEntityIds: helpers,
        ),
      );
      budget -= spec.manaCost;
      placed++;
    }
    if (placed > 0) {
      audio.play(TacticalSfx.orderAck);
      final bSlot = simWorld.findSlotByEntityId(builderId);
      final isCmdr =
          bSlot >= 0 && catalog.byIndex(simWorld.specIndices[bSlot]).isCommander;
      _maybeTriggerOccasionalSovereignBuildOrForgeVoice(
        isCommanderAction: isCmdr || hasCooperativeHeroInSelection,
      );
      _pings.add(OrderPing(
        worldCell: Offset(x1.toDouble(), y1.toDouble()),
        color: const Color(0xFF10B981),
        maxRadiusPx: 30,
      ));
    }
    if (!keepPlacementMode) {
      pendingBuildSpecId = null;
      buildHoverWorldCell = null;
    }
    _publishHudTelemetry();
    return placed;
  }

  bool tryConfirmBuildingAtScreen(
    Offset screenPos, {
    bool keepPlacementMode = false,
  }) {
    final specId = pendingBuildSpecId;
    if (specId == null || isReplayMode) return false;
    final cell = screenToWorldCell(screenPos);
    var cx = cell.dx.round();
    var cy = cell.dy.round();

    final targetSpec = catalog.byId(specId);
    if (targetSpec.isEnergyCrystal) {
      final snap = simWorld.findSnapCrystalSocket(cx, cy, forTeam: localTeam);
      if (snap == null) {
        _pings.add(OrderPing(
          worldCell: Offset(cx.toDouble(), cy.toDouble()),
          color: const Color(0xFFFF3D71),
        ));
        return false;
      }
      cx = snap.$1;
      cy = snap.$2;
    } else if (!simWorld.canPlaceStructure(specId, localTeam, cx, cy)) {
      _pings.add(OrderPing(
        worldCell: Offset(cx.toDouble(), cy.toDouble()),
        color: const Color(0xFFFF3D71),
      ));
      return false;
    }

    int? builderId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.buildsIds.contains(specId)) {
        builderId = id;
        break;
      }
    }
    if (builderId == null) {
      var bestDist = 999999.0;
      final maxSlot = simWorld.activeHighWaterSlot;
      for (var i = 0; i <= maxSlot; i++) {
        if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (!spec.buildsIds.contains(specId)) continue;
        final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
        final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
        final d =
            (Offset(wx, wy) - Offset(cx.toDouble(), cy.toDouble())).distance;
        if (d < bestDist) {
          bestDist = d;
          builderId = simWorld.entityIds[i];
        }
      }
    }

    if (builderId == null) return false;

    final coopHelpers = selectedCooperativeBuilderIds(excludeEntityId: builderId);
    _dispatchLocalCommand(
      BuildStructureCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        workerEntityId: builderId,
        structureSpecId: specId,
        cellX: cx,
        cellY: cy,
        helperEntityIds: coopHelpers,
      ),
    );
    audio.play(
      targetSpec.isEnergyCrystal
          ? TacticalSfx.crystalPlugged
          : TacticalSfx.orderAck,
    );
    final bSlot = simWorld.findSlotByEntityId(builderId);
    final isCmdr =
        bSlot >= 0 && catalog.byIndex(simWorld.specIndices[bSlot]).isCommander;
    _maybeTriggerOccasionalSovereignBuildOrForgeVoice(
      isCommanderAction: isCmdr || hasCooperativeHeroInSelection,
    );
    _pings.add(OrderPing(
      worldCell: Offset(cx.toDouble(), cy.toDouble()),
      color: const Color(0xFF10B981),
      maxRadiusPx: 34,
    ));
    if (!keepPlacementMode) {
      pendingBuildSpecId = null;
      buildHoverWorldCell = null;
    }
    _publishHudTelemetry();
    return true;
  }

  void _maybeTriggerHeroBattleCry(Iterable<int> orderedIds) {
    for (final id in orderedIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.isCommander) {
        if ((_voiceCadenceCounter++ % 3) == 0) {
          final fSpec = catalog.factionById(simWorld.factionOfTeam(localTeam));
          audio.speakHeroBattleCry(fSpec, heroName: spec.name);
        }
        return;
      }
    }
  }

  /// Returns `true` in `O(1)` when [screenPos] is on empty terrain — NOT over any Main Sovereign,
  /// Troop, Special Dragon/Relic, or Construction (used for `360°` LMB Empty-Map Grab-and-Pan
  /// and RMB Empty-Start Sweep Selection).
  bool isEmptyMapAreaForGrabPan(Offset screenPos) {
    final hitSlot = _pickEntityAtScreen(
      screenPos,
      radiusTolerancePx: 28.0,
      includeDestructibleObstacles: false,
    );
    return hitSlot < 0;
  }

  /// True while an RMB Empty-Start sweep OR RMB light-blue marquee box is active.
  bool get isRmbSweepSelecting => _rmbSweepActive || _rmbMarqueeActive;

  /// True while an RMB Light-Blue Marquee Box selection gesture is active.
  bool get isRmbMarqueeSelecting => _rmbMarqueeActive;

  /// True in `O(k_selected)` when the alive allied Main Sovereign (`isCommander`)
  /// is currently inside [selectedEntityIds] (solo or alongside troops).
  bool get isLocalCommanderSelected {
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.active[s] == 0 || simWorld.teamIds[s] != localTeam) {
        continue;
      }
      if (catalog.byIndex(simWorld.specIndices[s]).isCommander) {
        return true;
      }
    }
    return false;
  }

  /// True in `O(k_selected)` when `selectedEntityIds` contains at least one active allied
  /// Troop, Builder, Special Dragon, or Main Sovereign (`isMobile == true`).
  bool get hasSelectedAlliedMobileOrHero {
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.active[s] == 0 || simWorld.teamIds[s] != localTeam) {
        continue;
      }
      if (catalog.byIndex(simWorld.specIndices[s]).isMobile) {
        return true;
      }
    }
    return false;
  }

  void _pushRmbSweepTrailPoint(Offset screenPos) {
    if (_rmbSweepTrailCount > 0) {
      final lastIdx =
          (_rmbSweepTrailHead - 1 + _rmbSweepTrailCap) % _rmbSweepTrailCap;
      final dx = screenPos.dx - _rmbSweepTrailX[lastIdx];
      final dy = screenPos.dy - _rmbSweepTrailY[lastIdx];
      if (dx * dx + dy * dy < 9.0) return;
    }
    _rmbSweepTrailX[_rmbSweepTrailHead] = screenPos.dx;
    _rmbSweepTrailY[_rmbSweepTrailHead] = screenPos.dy;
    _rmbSweepTrailHead = (_rmbSweepTrailHead + 1) % _rmbSweepTrailCap;
    if (_rmbSweepTrailCount < _rmbSweepTrailCap) {
      _rmbSweepTrailCount++;
    }
  }

  /// Begins a Zero-GC RMB Empty-Start Sweep Selection session (`v6.6.0+44`).
  void beginRmbSweepSelection(
    Offset startScreen, {
    bool replaceStructureOnFirstHit = false,
  }) {
    final hadInspected = inspectedEnemyEntityId != null;
    _rmbSweepActive = true;
    _rmbSweepReplaceStructureOnFirstHit = replaceStructureOnFirstHit;
    _rmbSweepCapturedAny = false;
    _rmbSweepLastScreen = startScreen;
    _rmbSweepVisitedSlot.fillRange(0, SimulationWorld.maxEntities, 0);
    _rmbSweepTrailCount = 0;
    _rmbSweepTrailHead = 0;
    _pushRmbSweepTrailPoint(startScreen);
    inspectedEnemyEntityId = null;
    updateHoverAtScreen(null);
    if (hadInspected) {
      _publishHudTelemetry();
    }
  }

  /// Sweeps the continuous segment `prevScreen -> curScreen` across the viewport in Zero-GC
  /// capsule/AABB math, selecting all allied troops AND the Main Sovereign Hero touched along the path.
  int extendRmbSweepSelection(
    Offset curScreen, {
    Offset? prevScreenOverride,
  }) {
    if (!_rmbSweepActive) return 0;
    final prevScreen = prevScreenOverride ?? _rmbSweepLastScreen ?? curScreen;
    _rmbSweepLastScreen = curScreen;
    _pushRmbSweepTrailPoint(curScreen);

    final ax = prevScreen.dx;
    final ay = prevScreen.dy;
    final bx = curScreen.dx;
    final by = curScreen.dy;
    final subTickAlpha =
        _isPaused ? 1.0 : (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);
    var added = 0;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      if (_rmbSweepVisitedSlot[i] != 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (!spec.isMobile) continue;

      final wx = _interpolatedWorldX(i, subTickAlpha);
      final wy = _interpolatedWorldY(i, subTickAlpha);
      final terrainLift =
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final groundBase = worldCellToScreen(wx, wy);
      final groundPxX = groundBase.dx;
      final groundPxY = groundBase.dy - terrainLift;
      final liftPx = _entityVisualLiftPx(i, spec);
      final radPx =
          math.max(12.0, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      final bodyCenterY = groundPxY -
          (liftPx > 0.0 ? liftPx : math.max(12.0, radPx * 0.78));
      final hitRad = math.max(22.0, radPx + 18.0);
      final hitRadSq = hitRad * hitRad;

      final touchesCapsule =
          _distPointToSegmentSq(groundPxX, groundPxY, ax, ay, bx, by) <=
                  hitRadSq ||
              _distPointToSegmentSq(groundPxX, bodyCenterY, ax, ay, bx, by) <=
                  hitRadSq;
      final halfW = radPx * 0.95 + 10.0;
      final halfH = radPx + 10.0;
      final touchesBox = touchesCapsule ||
          _segmentIntersectsRect(
            ax,
            ay,
            bx,
            by,
            groundPxX - halfW,
            bodyCenterY - halfH,
            groundPxX + halfW,
            bodyCenterY + halfH,
          );
      if (!touchesBox) continue;

      _rmbSweepVisitedSlot[i] = 1;
      final eid = simWorld.entityIds[i];
      if (_rmbSweepReplaceStructureOnFirstHit) {
        selectedEntityIds.clear();
        _rmbSweepReplaceStructureOnFirstHit = false;
      }
      if (selectedEntityIds.add(eid)) {
        added++;
      }
    }

    if (added > 0) {
      _rmbSweepCapturedAny = true;
      inspectedEnemyEntityId = null;
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = null;
      _squadPageOffset = 0;
      _publishHudTelemetry();
    }
    return added;
  }

  /// Completes or cancels the active RMB Empty-Start Sweep Selection gesture.
  void endRmbSweepSelection({bool cancelled = false}) {
    final captured = _rmbSweepCapturedAny && !cancelled;
    _rmbSweepActive = false;
    _rmbSweepReplaceStructureOnFirstHit = false;
    _rmbSweepCapturedAny = false;
    _rmbSweepLastScreen = null;
    _rmbSweepTrailCount = 0;
    _rmbSweepTrailHead = 0;
    _rmbSweepVisitedSlot.fillRange(0, SimulationWorld.maxEntities, 0);
    if (captured && selectedEntityIds.isNotEmpty) {
      _notifyPlayerSelectionChangedForVoice();
    }
  }

  /// Begins a Zero-GC Light-Blue RMB Marquee Box selection (`v6.9.0+47`) that works
  /// from any starting point (empty ground OR over units/Sovereign) and selects
  /// allied Troops + Main Sovereign together cleanly.
  void beginRmbMarqueeSelection(
    Offset startScreen, {
    bool additive = false,
  }) {
    _rmbMarqueeActive = true;
    _rmbMarqueeAdditive = additive;
    _rmbMarqueeCapturedAny = false;
    rmbMarqueeStartScreen = startScreen;
    rmbMarqueeCurrentScreen = startScreen;
    _rmbMarqueeMatchedSlot.fillRange(0, SimulationWorld.maxEntities, 0);

    var initCount = 0;
    var initMobileCount = 0;
    var initHash = 0;
    for (final id in selectedEntityIds) {
      if (initCount < SimulationWorld.maxEntities) {
        _rmbMarqueeInitialIds[initCount++] = id;
        initHash ^= id;
      }
      final s = simWorld.findSlotByEntityId(id);
      if (s >= 0 &&
          simWorld.active[s] != 0 &&
          simWorld.teamIds[s] == localTeam &&
          catalog.byIndex(simWorld.specIndices[s]).isMobile &&
          initMobileCount < SimulationWorld.maxEntities) {
        _rmbMarqueeInitialMobileIds[initMobileCount++] = id;
      }
    }
    _rmbMarqueeInitialCount = initCount;
    _rmbMarqueeInitialMobileCount = initMobileCount;
    _rmbMarqueeLastSelCount = initCount;
    _rmbMarqueeLastSelHash = initHash;

    final hadInspected = inspectedEnemyEntityId != null;
    inspectedEnemyEntityId = null;
    updateHoverAtScreen(null);
    if (hadInspected) {
      _publishHudTelemetry();
    }
  }

  /// Updates the live RMB Light-Blue Marquee Box and selects all allied mobile units
  /// (Troops, Builders, Special Dragons, Mounts & Main Sovereign Hero) intersecting it.
  int updateRmbMarqueeSelection(Offset currentScreen) {
    if (!_rmbMarqueeActive || rmbMarqueeStartScreen == null) return 0;
    rmbMarqueeCurrentScreen = currentScreen;
    final box = Rect.fromPoints(rmbMarqueeStartScreen!, currentScreen).inflate(4.0);
    final subTickAlpha =
        _isPaused ? 1.0 : (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);
    final maxSlot = simWorld.activeHighWaterSlot;
    var matchCount = 0;

    for (var i = 0; i <= maxSlot; i++) {
      _rmbMarqueeMatchedSlot[i] = 0;
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (!spec.isMobile) continue;

      final wx = _interpolatedWorldX(i, subTickAlpha);
      final wy = _interpolatedWorldY(i, subTickAlpha);
      final terrainLift =
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final groundBase = worldCellToScreen(wx, wy);
      final groundPxX = groundBase.dx;
      final groundPxY = groundBase.dy - terrainLift;
      final liftPx = _entityVisualLiftPx(i, spec);
      final radPx =
          math.max(12.0, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      final bodyCenterY = groundPxY -
          (liftPx > 0.0 ? liftPx : math.max(12.0, radPx * 0.78));
      final halfW = radPx * 0.95 + 10.0;
      final halfH = radPx + 10.0;

      if (box.overlaps(
        Rect.fromLTRB(
          groundPxX - halfW,
          bodyCenterY - halfH,
          groundPxX + halfW,
          groundPxY + radPx * 0.35,
        ),
      )) {
        _rmbMarqueeMatchedSlot[i] = 1;
        matchCount++;
      }
    }

    selectedEntityIds.clear();
    if (matchCount > 0) {
      if (_rmbMarqueeAdditive) {
        for (var k = 0; k < _rmbMarqueeInitialMobileCount; k++) {
          selectedEntityIds.add(_rmbMarqueeInitialMobileIds[k]);
        }
      }
      for (var i = 0; i <= maxSlot; i++) {
        if (_rmbMarqueeMatchedSlot[i] != 0) {
          selectedEntityIds.add(simWorld.entityIds[i]);
        }
      }
      _rmbMarqueeCapturedAny = true;
    } else {
      for (var k = 0; k < _rmbMarqueeInitialCount; k++) {
        selectedEntityIds.add(_rmbMarqueeInitialIds[k]);
      }
    }

    var selHash = 0;
    for (final id in selectedEntityIds) {
      selHash ^= id;
    }
    if (selectedEntityIds.length != _rmbMarqueeLastSelCount ||
        selHash != _rmbMarqueeLastSelHash) {
      _rmbMarqueeLastSelCount = selectedEntityIds.length;
      _rmbMarqueeLastSelHash = selHash;
      inspectedEnemyEntityId = null;
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = null;
      _squadPageOffset = 0;
      _publishHudTelemetry();
    }
    return matchCount;
  }

  /// Completes or cancels the active RMB Light-Blue Marquee Box selection.
  void endRmbMarqueeSelection({bool cancelled = false}) {
    if (!_rmbMarqueeActive &&
        rmbMarqueeStartScreen == null &&
        rmbMarqueeCurrentScreen == null) {
      return;
    }
    final captured = _rmbMarqueeCapturedAny && !cancelled;
    if (cancelled) {
      selectedEntityIds.clear();
      for (var k = 0; k < _rmbMarqueeInitialCount; k++) {
        selectedEntityIds.add(_rmbMarqueeInitialIds[k]);
      }
      _publishHudTelemetry();
    }
    _rmbMarqueeActive = false;
    _rmbMarqueeAdditive = false;
    _rmbMarqueeCapturedAny = false;
    rmbMarqueeStartScreen = null;
    rmbMarqueeCurrentScreen = null;
    _rmbMarqueeMatchedSlot.fillRange(0, SimulationWorld.maxEntities, 0);
    if (captured && selectedEntityIds.isNotEmpty) {
      _notifyPlayerSelectionChangedForVoice();
    }
  }

  static double _distPointToSegmentSq(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final abx = bx - ax;
    final aby = by - ay;
    final apx = px - ax;
    final apy = py - ay;
    final lenSq = abx * abx + aby * aby;
    if (lenSq <= 1e-6) {
      return apx * apx + apy * apy;
    }
    final t = ((apx * abx + apy * aby) / lenSq).clamp(0.0, 1.0);
    final cx = ax + abx * t - px;
    final cy = ay + aby * t - py;
    return cx * cx + cy * cy;
  }

  static bool _segmentIntersectsRect(
    double ax,
    double ay,
    double bx,
    double by,
    double left,
    double top,
    double right,
    double bottom,
  ) {
    final dx = bx - ax;
    final dy = by - ay;
    var t0 = 0.0;
    var t1 = 1.0;
    for (var edge = 0; edge < 4; edge++) {
      late final double p;
      late final double q;
      switch (edge) {
        case 0:
          p = -dx;
          q = ax - left;
        case 1:
          p = dx;
          q = right - ax;
        case 2:
          p = -dy;
          q = ay - top;
        default:
          p = dy;
          q = bottom - ay;
      }
      if (p.abs() <= 1e-9) {
        if (q < 0.0) return false;
      } else {
        final r = q / p;
        if (p < 0.0) {
          if (r > t1) return false;
          if (r > t0) t0 = r;
        } else {
          if (r < t0) return false;
          if (r < t1) t1 = r;
        }
      }
    }
    return t0 <= t1;
  }

  void handleTapSelectionOrCommand(
    Offset screenPos, {
    required TacticalTouchMode mode,
    bool additiveSelection = false,
    bool keepPlacementMode = false,
  }) {
    if (pendingBuildSpecId != null) {
      if (!keepPlacementMode && shouldClickThroughPlacementToSelect(screenPos)) {
        cancelBuildingPlacement();
      } else {
        tryConfirmBuildingAtScreen(
          screenPos,
          keepPlacementMode: keepPlacementMode,
        );
        return;
      }
    }
    // Note: if `mode == TacticalTouchMode.buildPlace` while `pendingBuildSpecId == null`,
    // gracefully fall through to regular selection so stale placement state can NEVER lock clicks!
    if (mode == TacticalTouchMode.move) {
      issueSmartContextOrderAtScreen(screenPos, forceAttackMove: false);
      return;
    }
    if (mode == TacticalTouchMode.attackMove) {
      issueSmartContextOrderAtScreen(screenPos, forceAttackMove: true);
      return;
    }

    final hitSlot = _pickEntityAtScreen(screenPos, radiusTolerancePx: 26.0);
    if (hitSlot >= 0 && simWorld.teamIds[hitSlot] == localTeam) {
      inspectedEnemyEntityId = null;
      final hitId = simWorld.entityIds[hitSlot];
      final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);
      // If clicking an unfinished allied structure while holding ONLY builders/Sovereign & NOT Shift,
      // allow regular selection (right-click sends builders to assist, or Shift+Click toggles selection!).
      if (additiveSelection) {
        if (selectedEntityIds.contains(hitId) && selectedEntityIds.length > 1) {
          selectedEntityIds.remove(hitId);
        } else {
          selectedEntityIds.add(hitId);
        }
      } else {
        selectedEntityIds
          ..clear()
          ..add(hitId);
        _focusedSubgroupIndex = 0;
        _focusedSubgroupSpecId = hitSpec.isCommander ? null : hitSpec.id;
        _squadPageOffset = 0;
      }
      _notifyPlayerSelectionChangedForVoice();
      _publishHudTelemetry();
      return;
    }

    if (hitSlot >= 0 && simWorld.teamIds[hitSlot] != localTeam) {
      final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);
      if (hitSpec.isStructure) {
        selectedEntityIds.clear();
        _focusedSubgroupIndex = 0;
        _focusedSubgroupSpecId = null;
        _squadPageOffset = 0;
        inspectedEnemyEntityId = simWorld.entityIds[hitSlot];
        _publishHudTelemetry();
        return;
      }
    }

    if (!isReplayMode && hitSlot >= 0 && selectedEntityIds.isNotEmpty) {
      inspectedEnemyEntityId = null;
      final ordered = selectedEntityIds.toList(growable: false);
      _dispatchLocalCommand(
        TargetEntityCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          entityIds: ordered,
          targetEntityId: simWorld.entityIds[hitSlot],
        ),
      );
      final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);
      audio.play(
        hitSpec.isResource ? TacticalSfx.crystalPlugged : TacticalSfx.orderAck,
      );
      _maybeTriggerHeroBattleCry(ordered);
      final wx = Fix32.fromRaw(simWorld.posXRaw[hitSlot]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[hitSlot]).toDouble();
      _pings.add(OrderPing(
        worldCell: Offset(wx, wy),
        color: hitSpec.isResource
            ? const Color(0xFFFACC15)
            : const Color(0xFFFF3D71),
      ));
      return;
    }

    final unlockedCamera = isCameraLocked;
    if (unlockedCamera) {
      releaseCameraLock(publishHud: false);
    }
    if (!additiveSelection) {
      selectedEntityIds.clear();
      inspectedEnemyEntityId = null;
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = null;
      _squadPageOffset = 0;
      _publishHudTelemetry();
    } else if (unlockedCamera) {
      _publishHudTelemetry();
    }
  }

  /// Selects all allied entities of the same [specId] currently inside the viewport (`Double-Click` RTS standard).
  bool selectAllVisibleOfSpec(String specId) {
    final found = <int>[];
    final viewW = hasLayout && size.x > 0 ? size.x : 1920.0;
    final viewH = hasLayout && size.y > 0 ? size.y : 1080.0;
    final viewRect = Rect.fromLTWH(-40, -40, viewW + 80, viewH + 80);
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.id != specId) continue;
      final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
      if (viewRect.contains(worldCellToScreen(wx, wy))) {
        found.add(simWorld.entityIds[i]);
      }
    }
    if (found.isEmpty) return false;
    inspectedEnemyEntityId = null;
    selectedEntityIds
      ..clear()
      ..addAll(found);
    _focusedSubgroupIndex = 0;
    _focusedSubgroupSpecId = specId;
    _squadPageOffset = 0;
    _notifyPlayerSelectionChangedForVoice();
    _publishHudTelemetry();
    return true;
  }

  /// Selects all visible allied units matching the unit under [screenPos] (for double-click selection).
  bool tryDoubleClickSelectSameTypeAtScreen(Offset screenPos) {
    final hitSlot = _pickEntityAtScreen(screenPos, radiusTolerancePx: 26.0);
    if (hitSlot < 0 || simWorld.teamIds[hitSlot] != localTeam) return false;
    final spec = catalog.byIndex(simWorld.specIndices[hitSlot]);
    if (!spec.isMobile) return false;
    return selectAllVisibleOfSpec(spec.id);
  }

  void completeBoxSelection(
    Offset startScreen,
    Offset endScreen, {
    bool additive = false,
  }) {
    final rect = Rect.fromPoints(startScreen, endScreen);
    if (rect.width < 6 && rect.height < 6) {
      handleTapSelectionOrCommand(
        endScreen,
        mode: TacticalTouchMode.select,
        additiveSelection: additive,
      );
      return;
    }

    final foundUnits = <int>[];
    final foundStructures = <int>[];
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
      final terrainLift =
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final groundBase = worldCellToScreen(wx, wy);
      final groundPt = Offset(groundBase.dx, groundBase.dy - terrainLift);
      final liftPx = _entityVisualLiftPx(i, spec);
      final radPx =
          math.max(12.0, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      final bodyCenterY = groundPt.dy -
          (liftPx > 0.0
              ? liftPx
              : (spec.isStructure ? radPx * 0.42 : radPx * 0.72));
      final visualBounds = Rect.fromCenter(
        center: Offset(groundPt.dx, bodyCenterY),
        width: radPx * 1.9,
        height: radPx * 2.0,
      );
      if (rect.overlaps(visualBounds) || rect.contains(groundPt)) {
        if (spec.isMobile) {
          foundUnits.add(simWorld.entityIds[i]);
        } else {
          foundStructures.add(simWorld.entityIds[i]);
        }
      }
    }

    if (!additive) {
      selectedEntityIds.clear();
    }
    if (foundUnits.isNotEmpty) {
      selectedEntityIds.addAll(foundUnits);
    } else if (foundStructures.isNotEmpty && !additive) {
      selectedEntityIds.add(foundStructures.first);
    }
    _focusedSubgroupIndex = 0;
    _focusedSubgroupSpecId = null;
    _squadPageOffset = 0;
    _notifyPlayerSelectionChangedForVoice();
    _publishHudTelemetry();
  }

  /// Continuous Real-Time Follow Movement while holding Right Mouse Button (`RMB Drag-Follow`):
  /// smoothly steers selected mobile units toward the live cursor without voice-line spam!
  void issueContinuousFollowMoveAtScreen(Offset screenPos) {
    if (isReplayMode || pendingBuildSpecId != null) return;
    final mobileIds = <int>[];
    for (final id in selectedEntityIds) {
      final slot = simWorld.findSlotByEntityId(id);
      if (slot < 0 || simWorld.teamIds[slot] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      if (spec.isMobile) mobileIds.add(id);
    }
    if (mobileIds.isEmpty) return;
    final cell = screenToWorldCell(screenPos);
    _dispatchLocalCommand(
      MoveUnitsCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        entityIds: mobileIds,
        targetX: Fix32.fromDouble(cell.dx),
        targetY: Fix32.fromDouble(cell.dy),
        attackMove: false,
      ),
    );
    _pings.add(OrderPing(
      worldCell: cell,
      color: const Color(0xBB00E5FF),
      maxRadiusPx: 14.0,
      totalTtl: 0.34,
    ));
  }

  void issueSmartContextOrderAtScreen(
    Offset screenPos, {
    required bool forceAttackMove,
  }) {
    if (isReplayMode) return;
    final cell = screenToWorldCell(screenPos);
    issueOrderAtWorldCell(
      cell,
      screenPosForHit: screenPos,
      forceAttackMove: forceAttackMove,
    );
  }

  void issueOrderAtWorldCell(
    Offset cell, {
    Offset? screenPosForHit,
    required bool forceAttackMove,
  }) {
    if (isReplayMode) return;

    if (selectedEntityIds.length == 1) {
      final onlyId = selectedEntityIds.first;
      final sSlot = simWorld.findSlotByEntityId(onlyId);
      if (sSlot >= 0 &&
          simWorld.teamIds[sSlot] == localTeam &&
          catalog.byIndex(simWorld.specIndices[sSlot]).isStructure) {
        _dispatchLocalCommand(
          SetRallyPointCommand(
            scheduledTick: simWorld.currentTick + commandDelayTicks,
            teamId: localTeam,
            sequence: _commandSequence++,
            structureEntityId: onlyId,
            rallyX: Fix32.fromDouble(cell.dx),
            rallyY: Fix32.fromDouble(cell.dy),
          ),
        );
        audio.play(TacticalSfx.orderAck);
        _pings.add(OrderPing(
          worldCell: cell,
          color: const Color(0xFFFACC15),
        ));
        return;
      }
    }

    final mobileIds = <int>[];
    for (final id in selectedEntityIds) {
      final slot = simWorld.findSlotByEntityId(id);
      if (slot < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      if (spec.isMobile) mobileIds.add(id);
    }
    if (mobileIds.isEmpty) return;

    if (screenPosForHit != null) {
      final hitSlot = _pickEntityAtScreen(
        screenPosForHit,
        radiusTolerancePx: forceAttackMove ? 18.0 : 22.0,
        includeDestructibleObstacles: forceAttackMove,
      );
      if (hitSlot >= 0) {
        final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);
        if (forceAttackMove) {
          if (hitSpec.isDestructibleObstacle) {
            _dispatchLocalCommand(
              TargetEntityCommand(
                scheduledTick: simWorld.currentTick + commandDelayTicks,
                teamId: localTeam,
                sequence: _commandSequence++,
                entityIds: mobileIds,
                targetEntityId: simWorld.entityIds[hitSlot],
              ),
            );
            audio.play(TacticalSfx.orderAck);
            _maybeTriggerHeroBattleCry(mobileIds);
            final wx = Fix32.fromRaw(simWorld.posXRaw[hitSlot]).toDouble();
            final wy = Fix32.fromRaw(simWorld.posYRaw[hitSlot]).toDouble();
            _pings.add(OrderPing(
              worldCell: Offset(wx, wy),
              color: const Color(0xFFFF3D71),
            ));
            return;
          }
        } else {
          final isAssistConstruction =
              simWorld.teamIds[hitSlot] == localTeam &&
                  hitSpec.isStructure &&
                  simWorld.underConstruction[hitSlot] != 0;
          if (simWorld.teamIds[hitSlot] != localTeam || isAssistConstruction) {
            _dispatchLocalCommand(
              TargetEntityCommand(
                scheduledTick: simWorld.currentTick + commandDelayTicks,
                teamId: localTeam,
                sequence: _commandSequence++,
                entityIds: mobileIds,
                targetEntityId: simWorld.entityIds[hitSlot],
              ),
            );
            audio.play(
              hitSpec.isResource
                  ? TacticalSfx.crystalPlugged
                  : TacticalSfx.orderAck,
            );
            _maybeTriggerHeroBattleCry(mobileIds);
            final wx = Fix32.fromRaw(simWorld.posXRaw[hitSlot]).toDouble();
            final wy = Fix32.fromRaw(simWorld.posYRaw[hitSlot]).toDouble();
            _pings.add(OrderPing(
              worldCell: Offset(wx, wy),
              color: const Color(0xFFFACC15),
            ));
            return;
          }
        }
      }
    }

    _dispatchLocalCommand(
      MoveUnitsCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        entityIds: mobileIds,
        targetX: Fix32.fromDouble(cell.dx),
        targetY: Fix32.fromDouble(cell.dy),
        attackMove: forceAttackMove,
      ),
    );
    audio.play(TacticalSfx.orderAck);
    // Speak the Sovereign Hero's unique Portuguese battle cry when moving on the map!
    _maybeTriggerHeroBattleCry(mobileIds);
    _pings.add(OrderPing(
      worldCell: cell,
      color: forceAttackMove
          ? const Color(0xFFFF3D71)
          : const Color(0xFF00E5FF),
    ));
  }

  void issueStopSelected() {
    if (selectedEntityIds.isEmpty || isReplayMode) return;
    _dispatchLocalCommand(
      StopUnitsCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        entityIds: selectedEntityIds.toList(growable: false),
      ),
    );
  }

  /// Authoritative player-side trainable roster for [spec] (`v6.3.0+41`):
  /// - Main Sovereigns (`isCommander`) forge ONLY Special Troops (`2 Dragões Apex + 1 Relíquia Ω`).
  /// - Builders (`isHarvester`) construct buildings/walls only (`const []`).
  /// - Producer Structures (`bas_*`, `bar_*`, `fac_*`, `hng_*`, `rea_*`) train their catalog `producesIds`.
  List<String> effectiveProducibleUnitIdsForSpec(GameObjectSpec spec) {
    if (spec.isCommander) {
      final fac = simWorld.factionOfTeam(localTeam);
      if (fac.isPlayable) {
        return catalog.factionById(fac).sovereignSpecialTroopIds;
      }
      return spec.producesIds
          .where((id) => catalog.tryById(id)?.isSovereignSpecialTroop ?? false)
          .toList(growable: false);
    }
    if (spec.isHarvester) return const <String>[];
    return spec.producesIds;
  }

  void queueUnitProductionOnStructure(
    int structureEntityId,
    String unitSpecId, {
    int count = 1,
  }) {
    if (isReplayMode || simWorld.matchStatus != MatchStatus.ongoing) return;
    final pSlot = simWorld.findSlotByEntityId(structureEntityId);
    if (pSlot < 0 || simWorld.teamIds[pSlot] != localTeam) return;
    final pSpec = catalog.byIndex(simWorld.specIndices[pSlot]);
    if (!effectiveProducibleUnitIdsForSpec(pSpec).contains(unitSpecId)) return;
    final batch = count.clamp(1, 20);
    for (var n = 0; n < batch; n++) {
      _dispatchLocalCommand(
        ProduceUnitCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          structureEntityId: structureEntityId,
          unitSpecId: unitSpecId,
        ),
      );
    }
    _rallyCooperativeBuildersToProducerIfSelected(structureEntityId);
    audio.play(TacticalSfx.orderAck);
    _maybeTriggerOccasionalSovereignBuildOrForgeVoice(isCommanderAction: pSpec.isCommander);
  }

  void _rallyCooperativeBuildersToProducerIfSelected(int producerEntityId) {
    if (!isCooperativeEngineeringSelection) return;
    final pSlot = simWorld.findSlotByEntityId(producerEntityId);
    if (pSlot < 0 || !catalog.byIndex(simWorld.specIndices[pSlot]).isCommander) {
      return;
    }
    final helperBuilders = <int>[];
    for (final id in selectedEntityIds) {
      if (id == producerEntityId) continue;
      final s = simWorld.findSlotByEntityId(id);
      if (s >= 0 && catalog.byIndex(simWorld.specIndices[s]).isHarvester) {
        helperBuilders.add(id);
      }
    }
    if (helperBuilders.isEmpty) return;
    _dispatchLocalCommand(
      MoveUnitsCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        entityIds: helperBuilders,
        targetX: Fix32.fromRaw(simWorld.posXRaw[pSlot]),
        targetY: Fix32.fromRaw(simWorld.posYRaw[pSlot]),
      ),
    );
  }

  void queueUnitProduction(String unitSpecId, {int count = 1}) {
    if (isReplayMode || simWorld.matchStatus != MatchStatus.ongoing) return;
    int? targetProducerId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (effectiveProducibleUnitIdsForSpec(spec).contains(unitSpecId) &&
          simWorld.underConstruction[s] == 0) {
        targetProducerId = id;
        break;
      }
    }

    if (targetProducerId == null) {
      int bestQueueLen = 9999;
      final maxSlot = simWorld.activeHighWaterSlot;
      for (var i = 0; i <= maxSlot; i++) {
        if (simWorld.active[i] == 0 ||
            simWorld.teamIds[i] != localTeam ||
            simWorld.underConstruction[i] != 0) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (!effectiveProducibleUnitIdsForSpec(spec).contains(unitSpecId)) {
          continue;
        }
        final qLen = (simWorld.producingSpecIndex[i] >= 0 ? 1 : 0) +
            simWorld.prodQueueCount[i];
        if (qLen < bestQueueLen) {
          bestQueueLen = qLen;
          targetProducerId = simWorld.entityIds[i];
        }
      }
    }

    if (targetProducerId != null) {
      queueUnitProductionOnStructure(
        targetProducerId,
        unitSpecId,
        count: count,
      );
    }
  }

  void cancelSelectedProduction({int count = 1}) {
    if (isReplayMode || selectedEntityIds.isEmpty) return;
    final id = selectedEntityIds.first;
    final slot = simWorld.findSlotByEntityId(id);
    if (slot < 0 || simWorld.teamIds[slot] != localTeam) return;
    final batch = count.clamp(1, 20);
    for (var n = 0; n < batch; n++) {
      _dispatchLocalCommand(
        CancelProductionCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          structureEntityId: id,
        ),
      );
    }
  }

  void triggerCommanderAbility({bool requireCommanderSelected = false}) {
    if (isReplayMode || simWorld.matchStatus != MatchStatus.ongoing) return;
    if (_lastCastCommanderTick == simWorld.currentTick) return;
    int? heroId;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isCommander &&
          spec.hasActiveAbility &&
          simWorld.abilityCooldownLeft[i] == 0) {
        heroId = simWorld.entityIds[i];
        break;
      }
    }
    if (heroId == null) return;
    if (requireCommanderSelected && !selectedEntityIds.contains(heroId)) return;
    _lastCastCommanderTick = simWorld.currentTick;
    _dispatchLocalCommand(
      CastAbilityCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        casterEntityId: heroId,
      ),
    );
  }

  void releaseCameraLock({bool publishHud = true}) {
    if (!isCameraLocked) return;
    cameraLockedEntityId = null;
    cameraLockedToSquadCentroid = false;
    if (publishHud) {
      _publishHudTelemetry();
    }
  }

  String? _resolveCameraLockLabel() {
    if (cameraLockedEntityId != null) {
      final s = simWorld.findSlotByEntityId(cameraLockedEntityId!);
      if (s >= 0) {
        return catalog.byIndex(simWorld.specIndices[s]).shortDisplayName;
      }
    }
    if (cameraLockedToSquadCentroid) {
      return 'Esquadrão Coeso';
    }
    return null;
  }

  /// Smart Toggle Camera Lock (`[H]` key — `v6.3.0+41`):
  /// - If currently locked -> **instantly releases** (`solta`) the camera!
  /// - If `1` individual mobile unit (Troop, Special Dragon, Builder, or Sovereign) is selected ->
  ///   **instantly locks** camera onto that exact unit!
  /// - If `0` mobile units are selected (empty or static building) -> selects & **instantly locks**
  ///   camera onto the **Main Sovereign Character**!
  /// - If `2+` mobile troops are selected:
  ///   - **Cohesive local platoon** (`spread <= 12.5` cells): locks smoothly onto squad centroid
  ///     (with automatic split-release if troops diverge `> 15.5` cells!).
  ///   - **Dispersed / distant troops** (`spread > 12.5` cells): **does NOT lock** (camera stays
  ///     100% free/solta so distant units never trap the camera in empty space), performing a helpful
  ///     one-shot jump to the focused subgroup representative!
  void toggleSmartCameraLock() {
    if (isCameraLocked) {
      releaseCameraLock(publishHud: true);
      audio.play(TacticalSfx.orderAck);
      return;
    }

    final mobileSlots = <int>[];
    final mobileIds = <int>[];
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.isMobile) {
        mobileSlots.add(s);
        mobileIds.add(id);
      }
    }

    if (mobileIds.length == 1) {
      cameraLockedEntityId = mobileIds.first;
      cameraLockedToSquadCentroid = false;
      _syncLockedCameraFollow();
      audio.play(TacticalSfx.orderAck);
      _publishHudTelemetry();
      return;
    }

    if (mobileIds.isEmpty) {
      selectSovereignHero(centerCamera: true);
      for (final id in selectedEntityIds) {
        final s = simWorld.findSlotByEntityId(id);
        if (s >= 0 && catalog.byIndex(simWorld.specIndices[s]).isCommander) {
          cameraLockedEntityId = id;
          cameraLockedToSquadCentroid = false;
          _syncLockedCameraFollow();
          audio.play(TacticalSfx.orderAck);
          _publishHudTelemetry();
          return;
        }
      }
      return;
    }

    // Multiple mobile troops (`2+`): check formation spread around centroid!
    var sumX = 0.0;
    var sumY = 0.0;
    for (final s in mobileSlots) {
      sumX += Fix32.fromRaw(simWorld.posXRaw[s]).toDouble();
      sumY += Fix32.fromRaw(simWorld.posYRaw[s]).toDouble();
    }
    final cx = sumX / mobileSlots.length;
    final cy = sumY / mobileSlots.length;
    var maxSpreadSq = 0.0;
    for (final s in mobileSlots) {
      final dx = Fix32.fromRaw(simWorld.posXRaw[s]).toDouble() - cx;
      final dy = Fix32.fromRaw(simWorld.posYRaw[s]).toDouble() - cy;
      final d2 = dx * dx + dy * dy;
      if (d2 > maxSpreadSq) maxSpreadSq = d2;
    }

    if (maxSpreadSq <=
        maxCohesiveSquadLockSpreadCells * maxCohesiveSquadLockSpreadCells) {
      cameraLockedEntityId = null;
      cameraLockedToSquadCentroid = true;
      _syncLockedCameraFollow();
      audio.play(TacticalSfx.orderAck);
      _publishHudTelemetry();
    } else {
      // Dispersed troops across the map -> keep camera 100% FREE (`solta`)!
      cameraLockedEntityId = null;
      cameraLockedToSquadCentroid = false;
      // Helpful one-shot unlocked frame onto the focused subgroup representative
      int repSlot = mobileSlots.first;
      if (_focusedSubgroupSpecId != null) {
        for (final s in mobileSlots) {
          if (catalog.byIndex(simWorld.specIndices[s]).id ==
              _focusedSubgroupSpecId) {
            repSlot = s;
            break;
          }
        }
      }
      centerCameraOnWorldCell(
        Fix32.fromRaw(simWorld.posXRaw[repSlot]).toDouble(),
        Fix32.fromRaw(simWorld.posYRaw[repSlot]).toDouble(),
      );
      audio.play(TacticalSfx.orderAck);
      _publishHudTelemetry();
    }
  }

  /// Sub-tick (`60–144 FPS`) zero-judder camera tracking when `[H]` Camera Lock is active (`O(1)`).
  void _syncLockedCameraFollow() {
    if (!isCameraLocked || !hasLayout) return;
    final alpha =
        _isPaused ? 1.0 : (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);

    if (cameraLockedEntityId != null) {
      final slot = simWorld.findSlotByEntityId(cameraLockedEntityId!);
      if (slot < 0 || simWorld.active[slot] == 0) {
        releaseCameraLock(publishHud: true);
        return;
      }
      final wx = _interpolatedWorldX(slot, alpha);
      final wy = _interpolatedWorldY(slot, alpha);
      centerCameraOnWorldCell(wx, wy);
      return;
    }

    if (cameraLockedToSquadCentroid) {
      var count = 0;
      var sumX = 0.0;
      var sumY = 0.0;
      for (final id in selectedEntityIds) {
        final s = simWorld.findSlotByEntityId(id);
        if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
        if (!catalog.byIndex(simWorld.specIndices[s]).isMobile) continue;
        sumX += _interpolatedWorldX(s, alpha);
        sumY += _interpolatedWorldY(s, alpha);
        count++;
      }
      if (count == 0) {
        releaseCameraLock(publishHud: true);
        return;
      }
      final cx = sumX / count;
      final cy = sumY / count;
      if (count >= 2) {
        var maxSpreadSq = 0.0;
        for (final id in selectedEntityIds) {
          final s = simWorld.findSlotByEntityId(id);
          if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
          if (!catalog.byIndex(simWorld.specIndices[s]).isMobile) continue;
          final dx = _interpolatedWorldX(s, alpha) - cx;
          final dy = _interpolatedWorldY(s, alpha) - cy;
          final d2 = dx * dx + dy * dy;
          if (d2 > maxSpreadSq) maxSpreadSq = d2;
        }
        if (maxSpreadSq >
            maxCohesiveSquadAutoReleaseCells *
                maxCohesiveSquadAutoReleaseCells) {
          releaseCameraLock(publishHud: true);
          return;
        }
      }
      centerCameraOnWorldCell(cx, cy);
    }
  }

  void selectSovereignHero({bool centerCamera = true}) {
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isCommander) {
        selectedEntityIds
          ..clear()
          ..add(simWorld.entityIds[i]);
        _focusedSubgroupIndex = 0;
        _focusedSubgroupSpecId = null;
        _squadPageOffset = 0;
        if (centerCamera) {
          centerCameraOnWorldCell(
            Fix32.fromRaw(simWorld.posXRaw[i]).toDouble(),
            Fix32.fromRaw(simWorld.posYRaw[i]).toDouble(),
          );
        }
        _notifyPlayerSelectionChangedForVoice();
        _publishHudTelemetry();
        return;
      }
    }
  }

  /// Cycles the focused troop/structure subgroup in the Right Wing (`Tab` key or `[TAB]` click).
  /// - When `2+` non-commander subgroups are selected: cycles cleanly across those subgroups.
  /// - When `1` troop/structure subgroup is selected: toggles **Troop → Sovereign** (triggering voice alternation!).
  /// - When `0` troop subgroups are selected (only Sovereign or empty): toggles **Sovereign → Allied Troops**
  ///   (selecting active field troops and triggering voice alternation!).
  void cycleSelectedSubgroup() {
    final subgroups = _orderedTroopSubgroupSpecIds();
    if (subgroups.length >= 2) {
      final curIdx = _focusedSubgroupSpecId != null
          ? subgroups.indexOf(_focusedSubgroupSpecId!)
          : -1;
      final baseIdx = curIdx >= 0
          ? curIdx
          : (_focusedSubgroupIndex % subgroups.length);
      final nextIdx = (baseIdx + 1) % subgroups.length;
      _focusedSubgroupIndex = nextIdx;
      _focusedSubgroupSpecId = subgroups[nextIdx];
      _publishHudTelemetry();
      return;
    }
    if (subgroups.length == 1) {
      // Single troop subgroup selected -> toggle rapidly back to Sovereign!
      selectSovereignHero(centerCamera: false);
      return;
    }
    // Only Sovereign (or empty) is selected -> toggle rapidly to Allied Field Troops!
    final combatTroopIds = <int>[];
    final workerTroopIds = <int>[];
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isCommander || spec.isObstacle || spec.isResource) continue;
      if (spec.isMobile) {
        if (spec.isHarvester) {
          workerTroopIds.add(simWorld.entityIds[i]);
        } else {
          combatTroopIds.add(simWorld.entityIds[i]);
        }
      }
    }
    final targetTroops =
        combatTroopIds.isNotEmpty ? combatTroopIds : workerTroopIds;
    if (targetTroops.isNotEmpty) {
      selectedEntityIds
        ..clear()
        ..addAll(targetTroops);
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = null;
      _squadPageOffset = 0;
      _notifyPlayerSelectionChangedForVoice();
      _publishHudTelemetry();
    }
  }

  void cycleSquadPage() {
    if (_lastSquadTotalCount <= 6) {
      _squadPageOffset = 0;
    } else {
      final next = _squadPageOffset + 6;
      _squadPageOffset = next >= _lastSquadTotalCount ? 0 : next;
    }
    _publishHudTelemetry();
  }

  /// Focuses or selects a unit from the 6-card Squad Grid (`Shift+Click` removes it from selection).
  void focusOrSelectSquadUnit(
    int entityId, {
    required bool removeFromSelection,
    bool centerCamera = false,
  }) {
    final slot = simWorld.findSlotByEntityId(entityId);
    if (slot < 0 || simWorld.teamIds[slot] != localTeam) return;
    if (removeFromSelection && selectedEntityIds.contains(entityId)) {
      selectedEntityIds.remove(entityId);
      _notifyPlayerSelectionChangedForVoice();
      _publishHudTelemetry();
      return;
    }
    final spec = catalog.byIndex(simWorld.specIndices[slot]);
    if (spec.isCommander) {
      selectSovereignHero(centerCamera: centerCamera);
      return;
    }
    if (selectedEntityIds.contains(entityId) && selectedEntityIds.length > 1) {
      final subgroups = _orderedTroopSubgroupSpecIds();
      final idx = subgroups.indexOf(spec.id);
      if (idx >= 0) {
        _focusedSubgroupIndex = idx;
        _focusedSubgroupSpecId = spec.id;
      }
    } else {
      selectedEntityIds
        ..clear()
        ..add(entityId);
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = spec.id;
      _squadPageOffset = 0;
    }
    if (centerCamera) {
      centerCameraOnWorldCell(
        Fix32.fromRaw(simWorld.posXRaw[slot]).toDouble(),
        Fix32.fromRaw(simWorld.posYRaw[slot]).toDouble(),
      );
    }
    _notifyPlayerSelectionChangedForVoice();
    _publishHudTelemetry();
  }

  /// Triggers Troop/Structure Tactical Keyboard Ability `[E]` (`0`), `[R]` (`1`), or `[T]` (`2`)
  /// across all ready selected allied entities of the focused subgroup (falling back to any ready
  /// compatible selected entities if the focused subgroup is on cooldown).
  bool triggerSelectedTroopAbility(int abilitySlot) {
    if (isReplayMode ||
        simWorld.matchStatus != MatchStatus.ongoing ||
        abilitySlot < 0 ||
        abilitySlot > 2) {
      return false;
    }
    if (_lastCastTroopSlotTick[abilitySlot] == simWorld.currentTick) {
      return false;
    }
    final focusedSpecId = hudNotifier.value.rightPanelSpecId;
    final focusedReadyIds = <int>[];
    final allReadyIds = <int>[];

    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      if (simWorld.underConstruction[s] != 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (TroopTacticalAbilitySpec.resolveForSpec(spec, abilitySlot) == null) {
        continue;
      }
      if (simWorld.troopAbilityCooldownAt(s, abilitySlot) > 0) continue;
      allReadyIds.add(id);
      if (focusedSpecId != null && spec.id == focusedSpecId) {
        focusedReadyIds.add(id);
      }
    }

    // Also allow triggering directly on the Escort Preview troop if player has ONLY the Sovereign
    // selected and clicks the Right Wing's `[E]`/`[R]`/`[T]` button or presses E/R/T!
    if (allReadyIds.isEmpty) {
      final escortId = hudNotifier.value.rightPanelEntityId;
      if (escortId != null && hudNotifier.value.rightPanelIsEscortPreview) {
        final s = simWorld.findSlotByEntityId(escortId);
        if (s >= 0 &&
            simWorld.teamIds[s] == localTeam &&
            simWorld.underConstruction[s] == 0) {
          final spec = catalog.byIndex(simWorld.specIndices[s]);
          if (TroopTacticalAbilitySpec.resolveForSpec(spec, abilitySlot) !=
                  null &&
              simWorld.troopAbilityCooldownAt(s, abilitySlot) == 0) {
            allReadyIds.add(escortId);
          }
        }
      }
    }

    final castIds = focusedReadyIds.isNotEmpty ? focusedReadyIds : allReadyIds;
    if (castIds.isEmpty) return false;

    _lastCastTroopSlotTick[abilitySlot] = simWorld.currentTick;
    _dispatchLocalCommand(
      CastTroopAbilityCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        entityIds: castIds,
        abilitySlot: abilitySlot,
      ),
    );
    return true;
  }

  /// Ordered non-commander troop/structure specs currently selected (strictly excludes `commander`,
  /// which is permanently bound to the Left Wing).
  List<String> _orderedTroopSubgroupSpecIds() {
    if (selectedEntityIds.isEmpty) return const <String>[];
    final nonCommanderSpecs = <String>[];
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (!spec.isCommander && !nonCommanderSpecs.contains(spec.id)) {
        nonCommanderSpecs.add(spec.id);
      }
    }
    return nonCommanderSpecs;
  }

  void assignControlGroup(int group) {
    final bucket = controlGroups[group];
    if (bucket == null || selectedEntityIds.isEmpty) return;
    bucket
      ..clear()
      ..addAll(selectedEntityIds);
    audio.play(TacticalSfx.orderAck);
    _publishHudTelemetry();
  }

  void selectControlGroup(int group, {bool centerCamera = false}) {
    final bucket = controlGroups[group];
    if (bucket == null) return;
    bucket.removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
    if (bucket.isEmpty) return;

    final alreadySame = selectedEntityIds.length == bucket.length &&
        selectedEntityIds.containsAll(bucket);
    selectedEntityIds
      ..clear()
      ..addAll(bucket);

    if (centerCamera || alreadySame) {
      var sx = 0.0;
      var sy = 0.0;
      var count = 0;
      for (final id in bucket) {
        final s = simWorld.findSlotByEntityId(id);
        if (s < 0) continue;
        sx += Fix32.fromRaw(simWorld.posXRaw[s]).toDouble();
        sy += Fix32.fromRaw(simWorld.posYRaw[s]).toDouble();
        count++;
      }
      if (count > 0) {
        centerCameraOnWorldCell(sx / count, sy / count);
      }
    }
    _notifyPlayerSelectionChangedForVoice();
    _publishHudTelemetry();
  }

  void selectAllCombatUnits() {
    selectedEntityIds.clear();
    final combatTroopIds = <int>[];
    final fallbackIds = <int>[];
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMobile && !spec.isCommander && !spec.isHarvester) {
        combatTroopIds.add(simWorld.entityIds[i]);
      } else if (spec.isMobile && !spec.isCommander) {
        fallbackIds.add(simWorld.entityIds[i]);
      }
    }
    if (combatTroopIds.isNotEmpty) {
      selectedEntityIds.addAll(combatTroopIds);
    } else if (fallbackIds.isNotEmpty) {
      selectedEntityIds.addAll(fallbackIds);
    }
    _notifyPlayerSelectionChangedForVoice();
    _publishHudTelemetry();
  }

  void selectIdleOrAnyWorker() {
    int? chosen;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (!spec.isBuilder) continue;
      chosen ??= simWorld.entityIds[i];
      if (simWorld.orders[i] == EntityOrder.idle.index) {
        chosen = simWorld.entityIds[i];
        break;
      }
    }
    if (chosen != null) {
      inspectedEnemyEntityId = null;
      selectedEntityIds
        ..clear()
        ..add(chosen);
      final s = simWorld.findSlotByEntityId(chosen);
      if (s >= 0) {
        centerCameraOnWorldCell(
          Fix32.fromRaw(simWorld.posXRaw[s]).toDouble(),
          Fix32.fromRaw(simWorld.posYRaw[s]).toDouble(),
        );
      }
      _notifyPlayerSelectionChangedForVoice();
      _publishHudTelemetry();
    }
  }

  MatchReplay exportReplay({
    required String title,
    required String mode,
  }) {
    final localFac = simWorld.factionOfTeam(localTeam);
    final foeFac = simWorld.factionOfTeam(1 - localTeam);
    return MatchReplay(
      title: title,
      mapId: mapId,
      mode: mode,
      playerFaction: localFac.name,
      enemyFaction: foeFac.name,
      localTeam: localTeam,
      aiTeam: simWorld.aiTeam,
      aiDifficulty: aiDifficulty.id,
      enableEnemyAi: enableEnemyAi,
      rngSeed: rngSeed,
      catalogChecksum: catalog.checksumHex,
      finalTick: simWorld.currentTick,
      finalStateHash: simWorld.stateHashHex,
      recordedAtIso: DateTime.now().toUtc().toIso8601String(),
      commands: List<CommandIntent>.unmodifiable(simWorld.recordedCommands),
    );
  }

  bool _isSlotAirborne(int slot, GameObjectSpec spec) {
    if (spec.isFlying) return true;
    return spec.isCommander &&
        simWorld.heroMounted[slot] != 0 &&
        _factionMountFlies(simWorld.teamIds[slot]);
  }

  /// Vertical screen-space lift (`px`) of an entity's 3D hull above its `Z = 0` ground anchor.
  double _entityVisualLiftPx(int slot, GameObjectSpec spec) {
    if (spec.isAircraft) {
      return Iso3D.airUnitBaseAltitude * Iso3D.zScale;
    }
    if (spec.isMount && spec.isFlying) {
      return Iso3D.flyingMountBaseAltitude * Iso3D.zScale;
    }
    if (spec.isCommander && simWorld.heroMounted[slot] != 0) {
      return _factionMountFlies(simWorld.teamIds[slot])
          ? Iso3D.flyingHeroBaseAltitude * Iso3D.zScale
          : 6.5 * Iso3D.zScale;
    }
    return 0.0;
  }

  /// Resolves the contextual hardware RTS cursor in `O(1)` according to strict priority:
  /// Edge-Pan / Middle-Drag > Pending Build (Valid/Invalid) > Attack-Move > Enemy Hover > Ally/Sanctuary > Default.
  /// True if the player currently has at least one allied Builder (`bld_*`) or Main Sovereign (`hero_*`) selected.
  bool get hasSelectedBuilderOrSovereign {
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.isBuilder) return true;
    }
    return false;
  }

  /// Updates the `O(1)` Hover Inspector (`hoveredUnitNotifier`) AND animated Hammer hover state
  /// (`hoveredAssistConstructionSlot`) with zero `BattleScreen` `setState` rebuilds.
  void updateHoverAtScreen(Offset? screenPos) {
    _lastHoverScreenPos = screenPos;
    if (screenPos == null ||
        dragSelectStartScreen != null ||
        pendingBuildSpecId != null) {
      hoveredAssistConstructionSlot = null;
      if (hoveredUnitNotifier.value != null) {
        hoveredUnitNotifier.value = null;
      }
      return;
    }

    final hitSlot = _pickEntityAtScreen(
      screenPos,
      radiusTolerancePx: 22.0,
      includeDestructibleObstacles: false,
    );
    if (hitSlot < 0) {
      hoveredAssistConstructionSlot = null;
      if (hoveredUnitNotifier.value != null) {
        hoveredUnitNotifier.value = null;
      }
      return;
    }

    final hitTeam = simWorld.teamIds[hitSlot];
    final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);

    // Check if hovering an allied unstarted/unfinished construction while a Builder or Sovereign is selected!
    if (hitTeam == localTeam &&
        hitSpec.isStructure &&
        simWorld.underConstruction[hitSlot] != 0 &&
        hasSelectedBuilderOrSovereign) {
      hoveredAssistConstructionSlot = hitSlot;
    } else {
      hoveredAssistConstructionSlot = null;
    }

    // Hover Tactical Inspector Card for ANY Troop or Main Sovereign (ally or visible rival)
    if (!hitSpec.isMobile || hitSpec.isResource || hitSpec.isObstacle) {
      if (hoveredUnitNotifier.value != null) {
        hoveredUnitNotifier.value = null;
      }
      return;
    }

    _publishHoveredUnitAtSlot(hitSlot, screenPos);
  }

  void _publishHoveredUnitAtSlot(int slot, Offset screenAnchor) {
    if (slot < 0 || simWorld.active[slot] == 0) {
      if (hoveredUnitNotifier.value != null) {
        hoveredUnitNotifier.value = null;
      }
      return;
    }
    final spec = catalog.byIndex(simWorld.specIndices[slot]);
    final isAlly = simWorld.teamIds[slot] == localTeam;
    final dmg = spec.attackDamage;
    final cdTicks = math.max(1, spec.attackCooldownTicks);
    final dps = dmg > 0 ? ((dmg * SimulationWorld.ticksPerSecond) / cdTicks).round() : 0;

    final abilities = <HoveredUnitAbilityInfo>[];
    if (spec.isCommander && spec.hasActiveAbility) {
      abilities.add(
        HoveredUnitAbilityInfo(
          keyBadge: 'Q',
          abilityId: spec.abilityId ?? 'cmd_power',
          name: spec.abilityName ?? 'Poder Soberano',
          summary: spec.abilitySummary ?? spec.roleSummary,
          cooldownTotalSec: spec.abilityCooldownTicks / SimulationWorld.ticksPerSecond,
          cooldownLeftSec: simWorld.abilityCooldownLeft[slot] / SimulationWorld.ticksPerSecond,
        ),
      );
    } else {
      const keys = <String>['W', 'E', 'R'];
      for (var k = 0; k < 3; k++) {
        final ab = TroopTacticalAbilitySpec.resolveForSpec(spec, k);
        if (ab == null) continue;
        abilities.add(
          HoveredUnitAbilityInfo(
            keyBadge: keys[k],
            abilityId: '${ab.vfxTag}_${ab.shortNamePtBr}',
            name: ab.fullTitlePtBr,
            summary: ab.summaryPtBr,
            cooldownTotalSec: ab.cooldownTicks / SimulationWorld.ticksPerSecond,
            cooldownLeftSec: simWorld.troopAbilityCooldownAt(slot, k) /
                SimulationWorld.ticksPerSecond,
          ),
        );
      }
    }

    hoveredUnitNotifier.value = HoveredUnitTelemetry(
      entityId: simWorld.entityIds[slot],
      specId: spec.id,
      faction: spec.faction,
      isAlly: isAlly,
      isCommander: spec.isCommander,
      name: spec.name,
      roleSummary: spec.roleSummary,
      hp: simWorld.hp[slot],
      maxHp: simWorld.maxHp[slot],
      shield: simWorld.shield[slot],
      maxShield: simWorld.maxShield[slot],
      attackDamage: dmg,
      dps: dps,
      armor: spec.armor,
      rangeCells: spec.attackRangeMilliCells / 1000.0,
      screenAnchor: screenAnchor,
      abilities: abilities,
    );
  }

  TacticalCursorKind resolveContextualCursorAt(
    Offset screenPos, {
    required bool isMiddleDragging,
    required TacticalTouchMode touchMode,
  }) {
    if (mouseEdgePanVelocityPx != Offset.zero) {
      if (mouseEdgePanVelocityPx.dx.abs() >= mouseEdgePanVelocityPx.dy.abs()) {
        return mouseEdgePanVelocityPx.dx < 0
            ? TacticalCursorKind.panW
            : TacticalCursorKind.panE;
      }
      return mouseEdgePanVelocityPx.dy < 0
          ? TacticalCursorKind.panN
          : TacticalCursorKind.panS;
    }
    if (isMiddleDragging) {
      return TacticalCursorKind.move;
    }
    final buildId = pendingBuildSpecId;
    if (buildId != null) {
      final wc = screenToWorldCell(screenPos);
      final cx = wc.dx.round();
      final cy = wc.dy.round();
      final spec = catalog.byId(buildId);
      if (spec.isEnergyCrystal) {
        final snapped = simWorld.findSnapCrystalSocket(cx, cy, forTeam: localTeam);
        return (snapped != null &&
                simWorld.canPlaceStructure(buildId, localTeam, snapped.$1, snapped.$2))
            ? TacticalCursorKind.build
            : TacticalCursorKind.invalid;
      }
      return simWorld.canPlaceStructure(buildId, localTeam, cx, cy)
          ? TacticalCursorKind.build
          : TacticalCursorKind.invalid;
    }
    if (pendingIcbmReactorEntityId != null ||
        touchMode == TacticalTouchMode.icbmTarget ||
        touchMode == TacticalTouchMode.attackMove) {
      return TacticalCursorKind.attack;
    }
    if (touchMode == TacticalTouchMode.move) {
      return TacticalCursorKind.move;
    }

    final hitSlot = _pickEntityAtScreen(
      screenPos,
      radiusTolerancePx: 20.0,
      includeDestructibleObstacles: true,
    );
    if (hitSlot >= 0) {
      final hitTeam = simWorld.teamIds[hitSlot];
      final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);
      if (hitTeam == localTeam &&
          hitSpec.isStructure &&
          simWorld.underConstruction[hitSlot] != 0 &&
          hasSelectedBuilderOrSovereign) {
        return TacticalCursorKind.build;
      }
      if (hitTeam != localTeam && selectedEntityIds.isNotEmpty) {
        if (hitSpec.id == 'res_terravein_node') {
          return TacticalCursorKind.build;
        }
        if (hitTeam != SimulationWorld.teamNeutral ||
            hitSpec.isDestructibleObstacle) {
          return TacticalCursorKind.attack;
        }
      }
      if (hitTeam == localTeam || hitSpec.isResource) {
        return TacticalCursorKind.pointer;
      }
    }
    return TacticalCursorKind.standard;
  }

  int _pickEntityAtScreen(
    Offset screenPos, {
    double radiusTolerancePx = 22.0,
    bool includeDestructibleObstacles = false,
  }) {
    var bestSlot = -1;
    var bestScore = double.infinity;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) continue;
      if (simWorld.isUnstartedBlueprint(i) && simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isObstacle &&
          (!includeDestructibleObstacles || !spec.isDestructibleObstacle)) {
        continue;
      }
      if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) {
        continue;
      }
      final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
      final terrainLift =
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final groundBase = worldCellToScreen(wx, wy);
      final groundPos = Offset(groundBase.dx, groundBase.dy - terrainLift);
      final liftPx = _entityVisualLiftPx(i, spec);
      final radPx = (spec.collisionRadiusMilliCells / 1000.0) * cellSize;
      // 2.5D visual torso/body center so clicking directly on a ground troop's head/body NEVER misses!
      final bodyLiftPx = liftPx > 0.0
          ? liftPx
          : (spec.isStructure
              ? radPx * 0.42
              : math.max(12.0, radPx * 0.85));
      final visualPos = Offset(groundPos.dx, groundPos.dy - bodyLiftPx);
      final hitRadius = math.max(
        radiusTolerancePx,
        radPx + (spec.isMobile ? 12.0 : 8.0),
      );
      final d = math.min(
        (visualPos - screenPos).distance,
        (groundPos - screenPos).distance,
      );
      if (d > hitRadius) continue;

      // Strong priority to allied mobile troops & airborne units over sprawling background Citadels!
      final isAllyMobile = spec.isMobile && simWorld.teamIds[i] == localTeam;
      final priorityBias = _isSlotAirborne(i, spec)
          ? 22.0
          : (isAllyMobile
              ? 18.0
              : (spec.isMobile ? 10.0 : (spec.isObstacle ? -4.0 : 0.0)));
      final score = d - priorityBias;
      if (score <= bestScore) {
        bestScore = score;
        bestSlot = i;
      }
    }
    return bestSlot;
  }

  bool _isHydroCanyonOrWater(double wx, double wy) {
    if (simWorld.hasWaterObstacleAtCell(wx.round(), wy.round())) return true;
    final sxScale =
        simWorld.mapWidth / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale =
        simWorld.mapHeight / Earth3021MapLayout.continentalHeight.toDouble();
    final x512 = wx / math.max(0.01, sxScale);
    final y336 = wy / math.max(0.01, syScale);

    // Check 4 symmetric highland lateral crystal lakes
    for (final lake in WaterShaderRenderer.lateralLakes512) {
      final dx = (x512 - lake.$1) / lake.$3;
      final dy = (y336 - lake.$2) / lake.$4;
      if (dx * dx + dy * dy <= 1.0) return true;
    }

    // Check Great Hydro-Canyon (excluding the 5 symmetric bridge decks at y = 44, 104, 168, 232, 292)
    final meander = math.sin((y336 - 168.0) * 0.048) * 2.8 +
        math.cos((y336 - 84.0) * 0.095) * 1.15;
    if ((x512 - (256.0 + meander)).abs() <= 9.5 && y336 >= 6.0 && y336 <= 330.0) {
      for (final b in Earth3021MapLayout.hydroBridgeCenters) {
        final halfDeckY = b.$2 == Earth3021MapLayout.corNexusY ? 6.5 : 4.8;
        if ((y336 - b.$2).abs() <= halfDeckY) return false;
      }
      return true;
    }
    return false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final clampedDt = dt.clamp(0.0, 0.1);
    _visualTime += clampedDt;
    portraitPhaseNotifier.value = _visualTime;
    if (_hotkeyFlashRemainingSec > 0.0) {
      _hotkeyFlashRemainingSec -= clampedDt;
      if (_hotkeyFlashRemainingSec <= 0.0) {
        _hotkeyFlashRemainingSec = 0.0;
        activeHotkeyFlashNotifier.value = null;
      }
    }
    windField.stepFrame(clampedDt, _visualTime);
    groundCraters.stepThermalCoolingDP(clampedDt);
    treadTrails.stepAge(clampedDt);
    sandDustPuffs.step(clampedDt, windBiasX: 0.25 + 0.18 * math.sin(_visualTime * 0.7));
    battlefieldAftermath.stepMaturation(clampedDt);
    deathBurstPool.step(clampedDt);
    rangeDecalRenderer.update(clampedDt);
    // Keep live hover inspector HP/cooldowns refreshed smoothly at simulation tick cadence!
    if (_lastHoverScreenPos != null && hoveredUnitNotifier.value != null) {
      final hoveredId = hoveredUnitNotifier.value!.entityId;
      final hSlot = simWorld.findSlotByEntityId(hoveredId);
      if (hSlot >= 0) {
        _publishHoveredUnitAtSlot(hSlot, _lastHoverScreenPos!);
      } else {
        hoveredUnitNotifier.value = null;
      }
    }

    if (!isCameraLocked) {
      var cameraMoved = false;
      if (keyboardPanDir != Offset.zero) {
        cameraOriginPx += keyboardPanDir * (780.0 * clampedDt);
        cameraMoved = true;
      }
      if (mouseEdgePanVelocityPx != Offset.zero) {
        cameraOriginPx += mouseEdgePanVelocityPx * clampedDt;
        cameraMoved = true;
      }
      if (cameraMoved) {
        _clampCamera();
        _notifyCameraChanged();
      }
    }

    // Amortized `1-chunk-per-frame` background pre-warming around viewport so camera jumps stay stutter-free!
    if (hasLayout && size.x > 0 && size.y > 0) {
      _prewarmOneAdjacentChunk();
    }

    for (var i = _pings.length - 1; i >= 0; i--) {
      _pings[i].ttl -= dt;
      if (_pings[i].ttl <= 0) {
        _pings.removeAt(i);
      }
    }

    for (var i = _volumetricVfxs.length - 1; i >= 0; i--) {
      _volumetricVfxs[i].ttl -= dt;
      if (_volumetricVfxs[i].ttl <= 0) {
        _volumetricVfxs.removeAt(i);
      }
    }
    for (var i = _v600SkyVfxs.length - 1; i >= 0; i--) {
      _v600SkyVfxs[i].ttl -= dt;
      if (_v600SkyVfxs[i].ttl <= 0) {
        _v600SkyVfxs.removeAt(i);
      }
    }
    if (_seismicShakeTimeLeft > 0.0) {
      _seismicShakeTimeLeft = math.max(0.0, _seismicShakeTimeLeft - clampedDt);
    }
    if (_nuclearFlashAlpha > 0.0) {
      _nuclearFlashAlpha = math.max(0.0, _nuclearFlashAlpha - clampedDt * 1.65);
    }

    for (var i = combatAlerts.length - 1; i >= 0; i--) {
      combatAlerts[i].ttl -= dt;
      if (combatAlerts[i].ttl <= 0) {
        combatAlerts.removeAt(i);
      }
    }

    floatingDamage.update(clampedDt);
    V650SolarCitadelRenderer.instance.update(clampedDt);
    V670HeroSolarRenderer.instance.update(clampedDt);
    V690AurelioSpecialQRenderer.instance.update(clampedDt);
    V710HelionovaHBombRenderer.instance.update(clampedDt);
    final camWx = hasLayout && cellSize > 0.0
        ? (cameraOriginPx.dx + size.x * 0.5) / cellSize
        : 128.0;
    final camWy = hasLayout && cellSize > 0.0
        ? (cameraOriginPx.dy + size.y * 0.5) / cellSize
        : 84.0;
    helionovaTremor.step(clampedDt, camWx, camWy);
    _decayHpLagBars(clampedDt);
    _syncSpatialAudioListener();
    audio.stepHelionovaSpatialVoices(clampedDt);

    if (_isPaused) return;
    if (simWorld.matchStatus != MatchStatus.ongoing) {
      _accumulator = 0.0;
      simWorld.recentEvents.clear();
      return;
    }
    if (isReplayMode &&
        replay != null &&
        simWorld.currentTick >= replay!.finalTick &&
        replay!.finalTick > 0) {
      return;
    }

    final scaledDt = (dt * playbackSpeed).clamp(0.0, 0.35);
    _accumulator += scaledDt;
    var stepped = false;
    final prevStatus = simWorld.matchStatus;

    while (_accumulator >= fixedStepSeconds) {
      _snapshotPrevPositions();
      simWorld.stepTick();
      _detectFloatingDamageDeltas();
      _stepWheelsAndGroundTrails();
      _consumeSimEventsForVfxAndAudio();
      _accumulator -= fixedStepSeconds;
      stepped = true;
      if (simWorld.matchStatus != MatchStatus.ongoing) {
        _accumulator = 0.0;
        simWorld.recentEvents.clear();
        break;
      }
    }

    if (prevStatus == MatchStatus.ongoing &&
        simWorld.matchStatus != MatchStatus.ongoing) {
      cancelBuildingPlacement();
      cancelIcbmTargetMode();
      final won = (localTeam == SimulationWorld.team0 &&
              simWorld.matchStatus == MatchStatus.team0Victory) ||
          (localTeam == SimulationWorld.team1 &&
              simWorld.matchStatus == MatchStatus.team1Victory);
      audio.onMatchConcluded(won: won);
      _publishHudTelemetry();
    }

    if (stepped) {
      selectedEntityIds
          .removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
      for (final bucket in controlGroups.values) {
        bucket.removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
      }
      _publishHudTelemetry();
    }

    _updateVisualOrientationSmoothing(dt.clamp(0.0, 0.1));
    _syncLockedCameraFollow();
  }

  void _updateVisualOrientationSmoothing(double dt) {
    if (dt <= 0.0) return;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) {
        _visualYawEntityId[i] = 0;
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isObstacle || spec.isResource) continue;

      final id = simWorld.entityIds[i];
      final fx = Fix32.fromRaw(simWorld.facingXRaw[i]).toDouble();
      final fy = Fix32.fromRaw(simWorld.facingYRaw[i]).toDouble();
      double targetYaw = math.atan2(fy, fx);

      // v5.9.0+37: When a Sovereign Hero is actively constructing a nearby structure,
      // orient them smoothly toward the blueprint so both animated arms face the weld site!
      if (spec.isCommander &&
          EntityOrder.values[simWorld.orders[i]] == EntityOrder.constructStructure) {
        final bSlot = simWorld.findSlotByEntityId(simWorld.targetEntityIds[i]);
        if (bSlot >= 0 && simWorld.underConstruction[bSlot] != 0) {
          final bSpec = catalog.byIndex(simWorld.specIndices[bSlot]);
          final wx = simWorld.posXRaw[i] / Fix32.scaleFactor;
          final wy = simWorld.posYRaw[i] / Fix32.scaleFactor;
          final bx = simWorld.posXRaw[bSlot] / Fix32.scaleFactor;
          final by = simWorld.posYRaw[bSlot] / Fix32.scaleFactor;
          final reachCells =
              (bSpec.collisionRadiusMilliCells + spec.collisionRadiusMilliCells + 1500) /
                  1000.0;
          final dx = bx - wx;
          final dy = by - wy;
          if (dx * dx + dy * dy <= reachCells * reachCells && (dx * dx + dy * dy) > 0.0001) {
            targetYaw = math.atan2(dy, dx);
          }
        }
      }

      double targetTurretYaw = targetYaw;
      if (spec.isStructure) {
        final isSentryTurret = !spec.isMainBase &&
            !spec.isEnergyCrystal &&
            !spec.id.startsWith('rea_');
        if (isSentryTurret && simWorld.cooldownTicks[i] == 0) {
          targetTurretYaw =
              targetYaw + math.sin(_visualTime * 1.45 + i * 0.9) * 0.78;
        }
      } else if (spec.isMachine && simWorld.cooldownTicks[i] == 0) {
        targetTurretYaw =
            targetYaw + math.sin(_visualTime * 1.65 + i * 1.1) * 0.30;
      }

      final prevYaw = _visualYaw[i];
      if (_visualYawEntityId[i] != id) {
        _visualYawEntityId[i] = id;
        _visualYaw[i] = targetYaw;
        _visualTurretYaw[i] = targetTurretYaw;
      } else {
        _visualYaw[i] = AxiomSkeletalRig.smoothAngleShortestArc(
          _visualYaw[i],
          targetYaw,
          dt,
          sharpness: 18.0,
        );
        _visualTurretYaw[i] = AxiomSkeletalRig.smoothAngleShortestArc(
          _visualTurretYaw[i],
          targetTurretYaw,
          dt,
          sharpness: 22.0,
        );
      }

      // v5.9.0+37: Distance-integrated 60–144 FPS Sovereign Hero stride phase, Walk↔Idle damping & turn bank!
      if (spec.isCommander) {
        final alpha = (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);
        final curX = simWorld.posXRaw[i] / Fix32.scaleFactor;
        final curY = simWorld.posYRaw[i] / Fix32.scaleFactor;
        final interpX = _prevPosEntityId[i] == id
            ? ((_prevPosXRaw[i] / Fix32.scaleFactor) +
                (curX - (_prevPosXRaw[i] / Fix32.scaleFactor)) * alpha)
            : curX;
        final interpY = _prevPosEntityId[i] == id
            ? ((_prevPosYRaw[i] / Fix32.scaleFactor) +
                (curY - (_prevPosYRaw[i] / Fix32.scaleFactor)) * alpha)
            : curY;

        if (_heroAnimEntityId[i] != id) {
          _heroAnimEntityId[i] = id;
          _heroLastWorldX[i] = interpX;
          _heroLastWorldY[i] = interpY;
          _heroStridePhaseRad[i] = 0.0;
          _heroLocomotionBlend[i] = 0.0;
          _heroTurnBank[i] = 0.0;
        } else {
          final ddx = interpX - _heroLastWorldX[i];
          final ddy = interpY - _heroLastWorldY[i];
          final ds = math.sqrt(ddx * ddx + ddy * ddy);
          _heroLastWorldX[i] = interpX;
          _heroLastWorldY[i] = interpY;

          // Lock 1 full 6-frame contrapposto stride cycle to every 2.20 world cells traveled (Zero ice-skating!)
          const double strideLengthCells = 2.20;
          if (ds > 0.0005 && ds < 4.0) {
            _heroStridePhaseRad[i] =
                (_heroStridePhaseRad[i] + (ds / strideLengthCells) * (2.0 * math.pi)) %
                    (math.pi * 200.0);
          }

          final speedCellsPerSec = dt > 0.0001 ? (ds / dt) : 0.0;
          final targetBlend = (speedCellsPerSec / 1.35).clamp(0.0, 1.0);
          final damp = 1.0 - math.exp(-12.5 * dt);
          _heroLocomotionBlend[i] =
              _heroLocomotionBlend[i] + (targetBlend - _heroLocomotionBlend[i]) * damp;

          // Smooth angular velocity turn-bank
          double dyaw = _visualYaw[i] - prevYaw;
          while (dyaw > math.pi) {
            dyaw -= 2.0 * math.pi;
          }
          while (dyaw < -math.pi) {
            dyaw += 2.0 * math.pi;
          }
          final targetBank = ((dyaw / math.max(dt, 0.008)) * 0.032).clamp(-0.14, 0.14);
          _heroTurnBank[i] = _heroTurnBank[i] + (targetBank - _heroTurnBank[i]) * damp;
        }
      }
    }
  }

  void _decayHpLagBars(double dt) {
    final maxSlot = simWorld.activeHighWaterSlot;
    final step = dt * 0.62;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) {
        _hpLagEntityId[i] = 0;
        _hpLagRatio[i] = 0.0;
        continue;
      }
      final eid = simWorld.entityIds[i];
      final mHp = math.max(1, simWorld.maxHp[i]);
      final curRatio = (simWorld.hp[i] / mHp).clamp(0.0, 1.0);
      if (_hpLagEntityId[i] != eid) {
        _hpLagEntityId[i] = eid;
        _hpLagRatio[i] = curRatio;
      } else if (_hpLagRatio[i] < curRatio) {
        _hpLagRatio[i] = curRatio;
      } else if (_hpLagRatio[i] > curRatio) {
        final next = _hpLagRatio[i] - step;
        _hpLagRatio[i] = next < curRatio ? curRatio : next;
      }
    }
  }

  void _detectFloatingDamageDeltas() {
    // v6.5.0: Pre-mark exact damage emitted by `bas_solar` voltaic arc events on this tick so
    // explicit cyan `-120` / gold `-135 CRIT` / `-145 CRIT` popups never duplicate or get miscolored.
    final curTick = simWorld.currentTick;
    final evs = simWorld.recentEvents;
    for (var e = 0; e < evs.length; e++) {
      final ev = evs[e];
      if (ev.type != SimEventType.citadelVoltaicArc || ev.amount <= 0) continue;
      final tSlot = simWorld.findSlotByEntityId(ev.targetEntityId);
      if (tSlot < 0 || tSlot >= SimulationWorld.maxEntities) continue;
      if (_explicitCitadelDmgTick[tSlot] != curTick) {
        _explicitCitadelDmgTick[tSlot] = curTick;
        _explicitCitadelDmgAmount[tSlot] = ev.amount;
      } else {
        _explicitCitadelDmgAmount[tSlot] += ev.amount;
      }
    }

    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) {
        _prevHpCheckId[i] = 0;
        continue;
      }
      final eid = simWorld.entityIds[i];
      final curHp = simWorld.hp[i];
      final curSh = simWorld.shield[i];
      if (_prevHpCheckId[i] != eid) {
        _prevHpCheckId[i] = eid;
        _prevHpCheckVal[i] = curHp;
        _prevShieldCheckVal[i] = curSh;
        continue;
      }
      var shDrop = math.max(0, _prevShieldCheckVal[i] - curSh);
      var hpDrop = math.max(0, _prevHpCheckVal[i] - curHp);
      _prevHpCheckVal[i] = curHp;
      _prevShieldCheckVal[i] = curSh;

      if (_explicitCitadelDmgTick[i] == curTick &&
          _explicitCitadelDmgAmount[i] > 0) {
        var suppress = _explicitCitadelDmgAmount[i];
        _explicitCitadelDmgAmount[i] = 0;
        final cutSh = math.min(shDrop, suppress);
        shDrop -= cutSh;
        suppress -= cutSh;
        final cutHp = math.min(hpDrop, suppress);
        hpDrop -= cutHp;
      }

      if (shDrop == 0 && hpDrop == 0) continue;
      if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isResource || spec.id == 'obs_crystal_water') continue;
      if (simWorld.underConstruction[i] != 0 &&
          simWorld.activeBuildersOnSlot[i] == 0 &&
          simWorld.abandonedConstructionTicks[i] > 20 &&
          hpDrop <= 40) {
        continue;
      }

      final wx = simWorld.posXRaw[i] / Fix32.scaleFactor;
      final wy = simWorld.posYRaw[i] / Fix32.scaleFactor;
      if (shDrop > 0) {
        floatingDamage.spawnDamage(
          wx: wx - (hpDrop > 0 ? 0.16 : 0.0),
          wy: wy,
          damage: shDrop,
          color: const Color(0xFF38BDF8),
          critical: false,
        );
      }
      if (hpDrop > 0) {
        final isCrit = hpDrop >= 80;
        final col = isCrit
            ? const Color(0xFFFACC15)
            : ((spec.isCommander || spec.isStructure)
                ? const Color(0xFFF87171)
                : const Color(0xFFF8FAFC));
        floatingDamage.spawnDamage(
          wx: wx + (shDrop > 0 ? 0.16 : 0.0),
          wy: wy,
          damage: hpDrop,
          color: col,
          critical: isCrit,
        );
      }
    }
  }

  void _registerCombatLightning(
    Offset pos, {
    required bool isBase,
    required int victimTeam,
  }) {
    for (final existing in combatAlerts) {
      if (existing.isBase == isBase &&
          existing.victimTeam == victimTeam &&
          (existing.worldCell - pos).distance <= 3.2) {
        existing.worldCell = pos;
        existing.ttl = 2.8;
        return;
      }
    }
    if (combatAlerts.length >= 16) {
      combatAlerts.removeAt(0);
    }
    combatAlerts.add(
      CombatLightningAlert(
        worldCell: pos,
        isBase: isBase,
        victimTeam: victimTeam,
      ),
    );
  }

  /// Updates real wheel/caterpillar angular rotation (`theta += ds / r`) and stamps `30.0s`
  /// ground tread trails for all moving wheeled/tracked tanks & troops across all 6 Sovereigns (`O(E)` Zero-GC).
  void _stepWheelsAndGroundTrails() {
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (!spec.leavesGroundWheelTrail) continue;
      final eid = simWorld.entityIds[i];
      final wx = simWorld.posXRaw[i] / Fix32.scaleFactor;
      final wy = simWorld.posYRaw[i] / Fix32.scaleFactor;
      if (_wheelEntityId[i] != eid) {
        _wheelEntityId[i] = eid;
        _wheelPhaseRad[i] = 0.0;
        _lastTrackX[i] = wx;
        _lastTrackY[i] = wy;
        continue;
      }
      final prevX = _prevPosXRaw[i] / Fix32.scaleFactor;
      final prevY = _prevPosYRaw[i] / Fix32.scaleFactor;
      final dx = wx - prevX;
      final dy = wy - prevY;
      final stepDist = math.sqrt(dx * dx + dy * dy);
      if (stepDist > 0.004) {
        final wheelRadiusCells = spec.hasTankTreads ? 0.16 : 0.13;
        _wheelPhaseRad[i] =
            (_wheelPhaseRad[i] + stepDist / wheelRadiusCells) % (math.pi * 200.0);

        final tdx = wx - _lastTrackX[i];
        final tdy = wy - _lastTrackY[i];
        if (tdx * tdx + tdy * tdy >= 0.0484) {
          // >= 0.22 cells traveled -> stamp paired left/right tire or caterpillar track marks!
          final yaw = math.atan2(dy, dx);
          final surface = BiomeTerrainRenderer.instance.surfaceBiomeAtWorld(
            wx,
            wy,
            mapWidth: simWorld.mapWidth,
            mapHeight: simWorld.mapHeight,
          );
          treadTrails.recordTrackMark(
            wx: wx,
            wy: wy,
            yawRad: yaw,
            halfGauge: (spec.collisionRadiusMilliCells / 1000.0) * 0.44,
            tankTread: spec.hasTankTreads,
            surface: surface,
          );
          // Discreet realistic sand-dust puff behind moving tanks & wheeled troops on sand roads!
          if (surface == CraterBiomeSurface.dirt) {
            sandDustPuffs.emitWheelDust(
              wx: wx,
              wy: wy,
              yawRad: yaw,
              halfGaugeCells: (spec.collisionRadiusMilliCells / 1000.0) * 0.44,
              isTank: spec.hasTankTreads,
              seed: simWorld.currentTick + i * 17,
            );
          }
          _lastTrackX[i] = wx;
          _lastTrackY[i] = wy;
        }
      }
    }
  }

  void _consumeSimEventsForVfxAndAudio() {
    var solarCitadelVolleyCount = 0;
    var solarCitadelVolleyCrit = false;
    var solarCitadelOriginX = 0.0;
    var solarCitadelOriginY = 0.0;
    var solarCitadelBestDistSq = 1e12;
    for (final ev in simWorld.recentEvents) {
      final cx = ev.x.toIntFloor();
      final cy = ev.y.toIntFloor();
      final isVisible = revealAllFog ||
          ev.teamId == localTeam ||
          simWorld.cellFogState(localTeam, cx, cy) ==
              SimulationWorld.fogVisible;

      switch (ev.type) {
        case SimEventType.unitUnderAttack:
          if (isVisible) {
            _registerCombatLightning(
              Offset(ev.x.toDouble(), ev.y.toDouble()),
              isBase: false,
              victimTeam: ev.teamId,
            );
          }
          if (ev.teamId == localTeam) {
            if (ev.specId.startsWith('hero_')) {
              _commanderLastDamageTime = _visualTime;
            }
            audio.play(TacticalSfx.unitUnderAttack);
          }

        case SimEventType.baseUnderAttack:
          if (isVisible) {
            _registerCombatLightning(
              Offset(ev.x.toDouble(), ev.y.toDouble()),
              isBase: true,
              victimTeam: ev.teamId,
            );
          }
          if (ev.teamId == localTeam) {
            audio.play(TacticalSfx.baseUnderAttack);
          }

        case SimEventType.weaponShot:
          if (isVisible) {
            final wx = ev.x.toDouble();
            final wy = ev.y.toDouble();
            audio.registerCombatHotspot(worldX: wx, worldY: wy, intensity: 0.45);
            if (catalog.containsId(ev.specId)) {
              final wSpec = catalog.byId(ev.specId);
              audio.playTroopWeaponShot(wSpec, worldX: wx, worldY: wy);
              // v6.0.0: Distinct Crimson Red Laser & Black-Purple Quasar Meteor Dragon attack VFX!
              if (wSpec.isApexDragon) {
                final origin = Offset(wx, wy);
                // Find closest live enemy near origin for visual ray/meteor direction
                var dst = origin + const Offset(2.2, 0.5);
                var bestD = 1e9;
                for (var s = 0; s <= simWorld.activeHighWaterSlot; s++) {
                  if (simWorld.active[s] == 0) continue;
                  final st = simWorld.teamIds[s];
                  if (st == ev.teamId || st == SimulationWorld.teamNeutral) continue;
                  final ex = simWorld.posXRaw[s] / Fix32.scaleFactor;
                  final ey = simWorld.posYRaw[s] / Fix32.scaleFactor;
                  final dd = (ex - origin.dx) * (ex - origin.dx) +
                      (ey - origin.dy) * (ey - origin.dy);
                  if (dd < bestD && dd <= 90.0) {
                    bestD = dd;
                    dst = Offset(ex, ey);
                  }
                }
                if (_v600SkyVfxs.length >= 28) _v600SkyVfxs.removeAt(0);
                _v600SkyVfxs.add(
                  _V600SkyVfx(
                    kind: wSpec.isQuasarMeteorDragon
                        ? _V600SkyVfxKind.dragonQuasarMeteor
                        : _V600SkyVfxKind.dragonCrimsonLaser,
                    fromCell: origin,
                    toCell: dst,
                    radiusCells: wSpec.isQuasarMeteorDragon ? 2.1 : 1.0,
                    primary: wSpec.isQuasarMeteorDragon
                        ? const Color(0xFF090414)
                        : const Color(0xFFFF1744),
                    accent: wSpec.isQuasarMeteorDragon
                        ? const Color(0xFFA855F7)
                        : const Color(0xFFFF5252),
                    totalTtl: wSpec.isQuasarMeteorDragon ? 0.58 : 0.34,
                  ),
                );
              }
            } else {
              audio.play(
                TacticalSfx.weaponShot,
                worldX: wx,
                worldY: wy,
                profile: SpatialSoundProfile.skirmishWeapon,
              );
            }
          }

        case SimEventType.explosion:
          final ex = ev.x.toDouble();
          final ey = ev.y.toDouble();
          final radCells = ev.radius.toDouble();
          windField.injectExplosionGust(
            worldX: ex,
            worldY: ey,
            radiusCells: radCells,
            impulse: radCells >= 2.0 ? 1.25 : 0.75,
          );
          final attackerFac = simWorld.factionOfTeam(ev.teamId);
          final expSurface = BiomeTerrainRenderer.instance.surfaceBiomeAtWorld(
            ex,
            ey,
            mapWidth: simWorld.mapWidth,
            mapHeight: simWorld.mapHeight,
          );
          groundCraters.recordImpact(
            kind: (_isHydroCanyonOrWater(ex, ey) ||
                    expSurface == CraterBiomeSurface.water)
                ? GroundScarKind.waterImpactRipple
                : (radCells >= 2.2
                    ? GroundScarKind.quantumVeinCrater
                    : GroundScarKind.ballisticCrater),
            wx: ex,
            wy: ey,
            radius: (radCells * 0.72).clamp(0.65, 2.4),
            faction: attackerFac,
            surfaceBiome: expSurface,
          );
          if (!isVisible) break;
          audio.registerCombatHotspot(
            worldX: ex,
            worldY: ey,
            intensity: radCells >= 2.0 ? 1.10 : 0.72,
          );
          audio.play(
            TacticalSfx.explosion,
            worldX: ex,
            worldY: ey,
            profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
          );
          if (radCells >= 1.8) {
            if (_volumetricVfxs.length >= 24) _volumetricVfxs.removeAt(0);
            _volumetricVfxs.add(
              VolumetricVfxInstance(
                kind: VolumetricVfxKind.mushroomExplosion,
                worldCell: Offset(ex, ey),
                maxRadiusCells: radCells,
                primary: const Color(0xFFF97316),
                accent: const Color(0xFFFEF08A),
                totalTtl: 0.92,
              ),
            );
          } else {
            _pings.add(OrderPing(
              worldCell: Offset(ex, ey),
              color: const Color(0xFFF97316),
              maxRadiusPx: radCells * cellSize,
              totalTtl: 0.48,
            ));
          }

        case SimEventType.abilityPulse:
          final ax = ev.x.toDouble();
          final ay = ev.y.toDouble();
          final aRad = ev.radius.toDouble();
          final fac = simWorld.factionOfTeam(ev.teamId);
          final isAurelioSpecialQ =
              fac == FactionId.solarHuman && ev.specId == 'solar_helioprism_dome';
          final qVariant = ev.emitterIndex >= 0 ? (ev.emitterIndex & 3) : 0;
          if (isAurelioSpecialQ) {
            V690AurelioSpecialQRenderer.instance.recordScar(
              variant: qVariant,
              wx: ax,
              wy: ay,
              radiusCells: aRad,
              tickCreated: ev.tick,
            );
          }
          windField.injectExplosionGust(
            worldX: ax,
            worldY: ay,
            radiusCells: aRad,
            impulse: 1.5,
          );
          if (ev.teamId == localTeam && !isReplayMode) {
            _speakLocalSovereignVoice(bypassCooldown: false);
          }
          if (!isVisible) break;
          audio.registerCombatHotspot(worldX: ax, worldY: ay, intensity: 0.95);
          if (isAurelioSpecialQ) {
            audio.playAurelioSpecialQLightning(
              qVariant,
              worldX: ax,
              worldY: ay,
            );
            V690AurelioSpecialQRenderer.instance.spawnStrike(
              variant: qVariant,
              wx: ax,
              wy: ay,
              radiusCells: aRad,
            );
          } else {
            audio.play(
              TacticalSfx.abilityNova,
              worldX: ax,
              worldY: ay,
              profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
            );
          }
          final pCol = AppConfig.factionPrimaryColor(fac);
          final aCol = AppConfig.factionAccentColor(fac);
          if (_volumetricVfxs.length >= 24) _volumetricVfxs.removeAt(0);
          _volumetricVfxs.add(
            Vfx3DModels.fromAbilityPulse(
              abilityId: ev.specId,
              faction: fac,
              worldCell: Offset(ax, ay),
              radiusCells: aRad,
              primary: pCol,
              accent: aCol,
            ),
          );

        case SimEventType.troopTacticalAbility:
          if (!isVisible) break;
          final tx = ev.x.toDouble();
          final ty = ev.y.toDouble();
          audio.registerCombatHotspot(worldX: tx, worldY: ty, intensity: 0.68);
          audio.playTroopPowerSfx(
            ev.specId,
            worldX: tx,
            worldY: ty,
          );
          if (_volumetricVfxs.length >= 24) _volumetricVfxs.removeAt(0);
          _volumetricVfxs.add(
            Vfx3DModels.fromTroopAbilityTag(
              vfxTag: ev.specId,
              worldCell: Offset(tx, ty),
              radiusCells: ev.radius.toDouble(),
            ),
          );

        case SimEventType.structureCompleted:
          if (ev.teamId == localTeam) {
            final isCrystal = catalog.containsId(ev.specId) &&
                catalog.byId(ev.specId).isEnergyCrystal;
            audio.play(
              isCrystal
                  ? TacticalSfx.crystalPlugged
                  : TacticalSfx.structureComplete,
            );
          }
          if (isVisible) {
            _pings.add(OrderPing(
              worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
              color: const Color(0xFF10B981),
              maxRadiusPx: 40.0,
              totalTtl: 0.72,
            ));
          }

        case SimEventType.ultimateForged:
          if (ev.teamId == localTeam) {
            audio.play(TacticalSfx.ultimateForged);
            _speakLocalSovereignVoice(bypassCooldown: true);
          }
          if (isVisible) {
            _pings.add(OrderPing(
              worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
              color: const Color(0xFFFACC15),
              maxRadiusPx: 64.0,
              totalTtl: 1.15,
            ));
          }

        case SimEventType.entityDestroyed:
          final dx = ev.x.toDouble();
          final dy = ev.y.toDouble();
          final dRadius = ev.radius.toDouble();
          final vFac = simWorld.factionOfTeam(ev.teamId);
          windField.injectExplosionGust(
            worldX: dx,
            worldY: dy,
            radiusCells: dRadius * 1.2,
            impulse: dRadius >= 1.6 ? 1.35 : 0.65,
          );
          final destSurface = BiomeTerrainRenderer.instance.surfaceBiomeAtWorld(
            dx,
            dy,
            mapWidth: simWorld.mapWidth,
            mapHeight: simWorld.mapHeight,
          );
          final isWaterDest =
              _isHydroCanyonOrWater(dx, dy) || destSurface == CraterBiomeSurface.water;
          final destroyedSpec =
              catalog.containsId(ev.specId) ? catalog.byId(ev.specId) : null;

          if (ev.specId == V650SolarCitadelRenderer.specId) {
            V650SolarCitadelRenderer.instance.recordDestroyedCitadelRuin(
              wx: dx,
              wy: dy,
              radiusCells: 1.75,
            );
          }

          GroundScarKind? destroyScar;
          if (ev.specId == 'obs_techno_tree') {
            destroyScar = GroundScarKind.treeStumpRuin;
          } else if (ev.specId == 'obs_habitat_dome_3021') {
            destroyScar = GroundScarKind.domeRubbleRuin;
          } else if (ev.specId == 'obs_tech_arch_3021') {
            destroyScar = GroundScarKind.archPylonRuin;
          } else if (ev.specId.startsWith('str_crystal_')) {
            destroyScar = GroundScarKind.crystalSocketDischarge;
          } else if (destroyedSpec != null && destroyedSpec.isStructure) {
            destroyScar = GroundScarKind.structureFoundationRuin;
          } else if (isWaterDest) {
            destroyScar = GroundScarKind.waterImpactRipple;
          } else if (dRadius >= 1.15 ||
              (destroyedSpec != null && destroyedSpec.isMechanicalExplosiveUnit)) {
            destroyScar = GroundScarKind.ballisticCrater;
          }
          if (destroyScar != null) {
            groundCraters.recordImpact(
              kind: destroyScar,
              wx: dx,
              wy: dy,
              radius: (dRadius * 0.72).clamp(0.75, 2.2),
              faction: vFac,
              surfaceBiome: destSurface,
              coalesceNearby: destroyScar == GroundScarKind.ballisticCrater ||
                  destroyScar == GroundScarKind.waterImpactRipple,
            );
          }

          // Permanent Faction Blood & Broken Machine Parts Aftermath (matures ~7s -> permanent forever,
          // including inside craters!) + Mechanical Tank/Aircraft/Machine Disassembly Explosion & Audio SFX!
          if (!isWaterDest &&
              destroyedSpec != null &&
              destroyedSpec.isMobile &&
              !destroyedSpec.isUltimateWeapon) {
            final aftermathKind =
                PersistentBattlefieldAftermathLayer.resolveKindForSpec(destroyedSpec);
            final insideCrater = groundCraters.isInsideAnyCrater(dx, dy);
            battlefieldAftermath.recordAftermath(
              kind: aftermathKind,
              wx: dx,
              wy: dy,
              radius: (destroyedSpec.collisionRadiusMilliCells / 1000.0 * 1.15)
                  .clamp(0.45, 1.45),
              inCrater: insideCrater,
            );
            // Cyborg heavy vehicles leave BOTH bright-blue synthetic blood AND broken chrome debris
            if (destroyedSpec.faction == FactionId.chromeCyborg &&
                destroyedSpec.isMechanicalExplosiveUnit) {
              battlefieldAftermath.recordAftermath(
                kind: AftermathKind.machineBrokenParts,
                wx: dx + 0.14,
                wy: dy + 0.08,
                radius: 0.62,
                inCrater: insideCrater,
              );
            }
            final (freshCol, driedCol) =
                PersistentBattlefieldAftermathLayer.paletteForKind(aftermathKind);
            final mechBoom = destroyedSpec.isMechanicalExplosiveUnit;
            deathBurstPool.spawnDeathBurst(
              wx: dx,
              wy: dy,
              mechanicalExplosion: mechBoom,
              primaryColor: mechBoom ? const Color(0xFFCBD5E1) : freshCol,
              secondaryColor: mechBoom ? const Color(0xFFFB923C) : driedCol,
              seed: simWorld.currentTick ^ (dx.round() * 31),
            );
            if (isVisible && mechBoom) {
              audio.registerCombatHotspot(worldX: dx, worldY: dy, intensity: 1.05);
              audio.play(
                TacticalSfx.mechanicalExplosion,
                worldX: dx,
                worldY: dy,
                profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
              );
            } else if (isVisible) {
              audio.registerCombatHotspot(worldX: dx, worldY: dy, intensity: 0.55);
            }
          }

          if (isVisible) {
            if (dRadius >= 1.4 ||
                (destroyedSpec != null && destroyedSpec.isMechanicalExplosiveUnit)) {
              if (_volumetricVfxs.length >= 24) _volumetricVfxs.removeAt(0);
              _volumetricVfxs.add(
                VolumetricVfxInstance(
                  kind: VolumetricVfxKind.mushroomExplosion,
                  worldCell: Offset(dx, dy),
                  maxRadiusCells: math.max(1.25, dRadius * 1.15),
                  primary: const Color(0xFFF97316),
                  accent: const Color(0xFFFEF08A),
                  totalTtl: 1.05,
                ),
              );
            } else {
              _pings.add(OrderPing(
                worldCell: Offset(dx, dy),
                color: const Color(0xFFFF3D71),
                maxRadiusPx: dRadius * cellSize * 0.9,
                totalTtl: 0.44,
              ));
            }
          }

        case SimEventType.orbitalLaserStrike:
          final fx = ev.fromX.toDouble();
          final fy = ev.fromY.toDouble();
          final tx = ev.x.toDouble();
          final ty = ev.y.toDouble();
          final oRad = ev.radius.toDouble();
          final oFac = simWorld.factionOfTeam(ev.teamId);
          final oSurf = BiomeTerrainRenderer.instance.surfaceBiomeAtWorld(
            tx,
            ty,
            mapWidth: simWorld.mapWidth,
            mapHeight: simWorld.mapHeight,
          );
          final isSolarObelisco = ev.specId == 'wep_solar_siege_colossus';
          groundCraters.recordImpact(
            kind: GroundScarKind.quantumVeinCrater,
            wx: tx,
            wy: ty,
            radius: isSolarObelisco ? 2.45 : 1.85,
            faction: oFac,
            surfaceBiome: oSurf,
          );
          windField.injectExplosionGust(
            worldX: tx,
            worldY: ty,
            radiusCells: isSolarObelisco ? oRad * 1.65 : oRad,
            impulse: isSolarObelisco ? 2.35 : 1.5,
          );
          if (isSolarObelisco) {
            _seismicShakeTimeLeft = math.max(_seismicShakeTimeLeft, 0.72);
            _seismicShakeMaxSec = math.max(_seismicShakeMaxSec, 0.72);
            _seismicShakeAmpPx = math.max(_seismicShakeAmpPx, 10.5);
            _nuclearFlashAlpha = math.max(_nuclearFlashAlpha, 0.22);
          }
          if (_v600SkyVfxs.length >= 28) _v600SkyVfxs.removeAt(0);
          _v600SkyVfxs.add(
            _V600SkyVfx(
              kind: isSolarObelisco
                  ? _V600SkyVfxKind.solarObeliscoHelionova
                  : _V600SkyVfxKind.orbitalLaser,
              fromCell: Offset(fx, fy),
              toCell: Offset(tx, ty),
              radiusCells: isSolarObelisco ? math.max(oRad, 3.1) : oRad,
              primary: AppConfig.factionPrimaryColor(oFac),
              accent: const Color(0xFFFEF08A),
              totalTtl: isSolarObelisco ? 4.40 : 0.95,
            ),
          );
          if (isVisible) {
            audio.registerCombatHotspot(
              worldX: tx,
              worldY: ty,
              intensity: isSolarObelisco ? 1.35 : 0.95,
            );
            if (isSolarObelisco) {
              audio.playSolarObeliscoImpact(worldX: tx, worldY: ty);
            } else {
              audio.play(
                TacticalSfx.explosion,
                worldX: tx,
                worldY: ty,
                profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
              );
            }
          }

        case SimEventType.radialBombBarrage:
          final bx = ev.x.toDouble();
          final by = ev.y.toDouble();
          final bRad = ev.radius.toDouble();
          final bFac = simWorld.factionOfTeam(ev.teamId);
          if (_v600SkyVfxs.length >= 28) _v600SkyVfxs.removeAt(0);
          _v600SkyVfxs.add(
            _V600SkyVfx(
              kind: _V600SkyVfxKind.radialBombBarrage,
              fromCell: Offset(bx, by),
              toCell: Offset(bx, by),
              radiusCells: bRad,
              primary: AppConfig.factionPrimaryColor(bFac),
              accent: const Color(0xFFFACC15),
              totalTtl: 0.78,
            ),
          );
          if (isVisible) {
            audio.registerCombatHotspot(worldX: bx, worldY: by, intensity: 1.0);
            audio.play(
              TacticalSfx.mechanicalExplosion,
              worldX: bx,
              worldY: by,
              profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
            );
          }

        case SimEventType.nuclearLockStart:
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: const Color(0xFFFF1744),
            maxRadiusPx: ev.radius.toDouble() * cellSize * 0.75,
            totalTtl: 1.80,
          ));
          if (isVisible) {
            audio.play(
              TacticalSfx.tacticalAbility,
              worldX: ev.x.toDouble(),
              worldY: ev.y.toDouble(),
              profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
            );
          }

        case SimEventType.nuclearMissileLaunch:
          final lx = ev.fromX.toDouble();
          final ly = ev.fromY.toDouble();
          final launchVisible = revealAllFog ||
              ev.teamId == localTeam ||
              simWorld.cellFogState(
                    localTeam,
                    ev.fromX.toIntFloor(),
                    ev.fromY.toIntFloor(),
                  ) ==
                  SimulationWorld.fogVisible;
          if (launchVisible) {
            audio.play(
              TacticalSfx.ultimateForged,
              worldX: lx,
              worldY: ly,
              profile: SpatialSoundProfile.continentalCataclysm,
            );
          }
          windField.injectExplosionGust(
            worldX: lx,
            worldY: ly,
            radiusCells: 4.0,
            impulse: 1.8,
          );

        case SimEventType.nuclearCataclysmImpact:
          final nx = ev.x.toDouble();
          final ny = ev.y.toDouble();
          final craterRad = ev.radius.toDouble().clamp(4.0, 6.2);
          final nFac = simWorld.factionOfTeam(ev.teamId);
          windField.injectExplosionGust(
            worldX: nx,
            worldY: ny,
            radiusCells: 9.0,
            impulse: 3.2,
          );
          _registerCombatLightning(
            Offset(nx, ny),
            isBase: true,
            victimTeam: 1 - ev.teamId,
          );
          audio.registerCombatHotspot(worldX: nx, worldY: ny, intensity: 1.5);
          if (ev.specId == 'ult_solar_vance_helionova') {
            V710HelionovaHBombRenderer.instance.spawnDetonation(wx: nx, wy: ny);
            helionovaTremor.trigger(nx, ny);
            audio.playHelionovaNuclearDetonation(
              worldX: nx,
              worldY: ny,
            );
          } else {
            final nSurf = BiomeTerrainRenderer.instance.surfaceBiomeAtWorld(
              nx,
              ny,
              mapWidth: simWorld.mapWidth,
              mapHeight: simWorld.mapHeight,
            );
            // Carve GIANT persistent vitrified fractured nuclear crater (5.5 cells!)
            groundCraters.recordImpact(
              kind: GroundScarKind.quantumVeinCrater,
              wx: nx,
              wy: ny,
              radius: craterRad,
              faction: nFac,
              surfaceBiome: nSurf,
            );
            // Trigger FULL-MAP SEISMIC CAMERA SHAKE (1.60s Perlin Trauma Shake!) + white-gold atmospheric flash!
            _seismicShakeTimeLeft = 1.60;
            _seismicShakeMaxSec = 1.60;
            _seismicShakeAmpPx = 22.0;
            _nuclearFlashAlpha = 0.42;
            if (_v600SkyVfxs.length >= 28) _v600SkyVfxs.removeAt(0);
            _v600SkyVfxs.add(
              _V600SkyVfx(
                kind: _V600SkyVfxKind.nuclearCataclysm,
                fromCell: Offset(nx, ny),
                toCell: Offset(nx, ny),
                radiusCells: 6.5,
                primary: AppConfig.factionPrimaryColor(nFac),
                accent: const Color(0xFFFEF08A),
                totalTtl: 8.80,
              ),
            );
            audio.play(
              TacticalSfx.mechanicalExplosion,
              worldX: nx,
              worldY: ny,
              profile: SpatialSoundProfile.continentalCataclysm,
            );
            audio.play(
              TacticalSfx.explosion,
              worldX: nx,
              worldY: ny,
              profile: SpatialSoundProfile.continentalCataclysm,
            );
          }

        case SimEventType.citadelVoltaicArc:
          final srcCx = ev.fromX.toIntFloor();
          final srcCy = ev.fromY.toIntFloor();
          final arcVisible = isVisible ||
              simWorld.cellFogState(localTeam, srcCx, srcCy) ==
                  SimulationWorld.fogVisible;
          if (arcVisible) {
            final fromWx = ev.fromX.toDouble();
            final fromWy = ev.fromY.toDouble();
            final toWx = ev.x.toDouble();
            final toWy = ev.y.toDouble();
            var srcSlot = -1;
            var srcEid = 0;
            var bestD2 = 1e9;
            for (var s = 0; s <= simWorld.activeHighWaterSlot; s++) {
              if (simWorld.active[s] == 0 || simWorld.teamIds[s] != ev.teamId) {
                continue;
              }
              if (catalog.byIndex(simWorld.specIndices[s]).id !=
                  V650SolarCitadelRenderer.specId) {
                continue;
              }
              final sx = simWorld.posXRaw[s] / Fix32.scaleFactor - fromWx;
              final sy = simWorld.posYRaw[s] / Fix32.scaleFactor - fromWy;
              final d2 = sx * sx + sy * sy;
              if (d2 < bestD2) {
                bestD2 = d2;
                srcSlot = s;
                srcEid = simWorld.entityIds[s];
              }
            }
            V650SolarCitadelRenderer.instance.registerVoltaicArc(
              sourceSlot: srcSlot,
              sourceEntityId: srcEid,
              targetEntityId: ev.targetEntityId,
              emitterIndex: ev.emitterIndex,
              fromWx: fromWx,
              fromWy: fromWy,
              toWx: toWx,
              toWy: toWy,
              isCrit: ev.isCritical,
              seed: (ev.tick * 1315423911) ^
                  (ev.emitterIndex * 2654435761) ^
                  (ev.targetEntityId * 97531),
            );
            if (ev.amount > 0) {
              floatingDamage.spawnDamage(
                wx: toWx,
                wy: toWy,
                damage: ev.amount,
                color: ev.isCritical
                    ? const Color(0xFFFACC15)
                    : const Color(0xFF7CF3FF),
                critical: ev.isCritical,
                showCritTag: ev.isCritical,
                allowCoalesce: false,
              );
            }
            audio.registerCombatHotspot(
              worldX: fromWx,
              worldY: fromWy,
              intensity: 0.78,
            );
            final ldx = fromWx - audio.listenerX;
            final ldy = fromWy - audio.listenerY;
            final lDistSq = ldx * ldx + ldy * ldy;
            if (lDistSq < solarCitadelBestDistSq) {
              solarCitadelBestDistSq = lDistSq;
              solarCitadelOriginX = fromWx;
              solarCitadelOriginY = fromWy;
            }
            solarCitadelVolleyCount++;
            if (ev.isCritical) solarCitadelVolleyCrit = true;
          }

        case SimEventType.unitTrained:
          break;
      }
    }
    if (solarCitadelVolleyCount > 0) {
      audio.playSolarCitadelVoltaicVolley(
        arcCount: solarCitadelVolleyCount,
        hasCrit: solarCitadelVolleyCrit,
        worldX: solarCitadelOriginX,
        worldY: solarCitadelOriginY,
      );
    }
  }

  static (int hpRegen, int shieldRegen) _sovereignAuraRegenPerSec(
    FactionId faction,
  ) {
    return switch (faction) {
      FactionId.solarHuman => (
          0,
          3 + SimulationWorld.solarSynapseExtraShieldRegen,
        ),
      FactionId.axiomMachine => (
          SimulationWorld.axiomBaseHpRegen +
              SimulationWorld.axiomMatrixExtraHpRegen,
          3 + SimulationWorld.axiomMatrixExtraShieldRegen,
        ),
      FactionId.chromeCyborg => (
          SimulationWorld.cyborgPressurizedBloodRegen,
          3,
        ),
      FactionId.astralAlien => (
          0,
          7 + SimulationWorld.astralVeilExtraShieldRegen,
        ),
      FactionId.gaiaMonster => (
          9 + SimulationWorld.gaiaBioExtraHpRegen,
          3 + SimulationWorld.gaiaBioExtraShieldRegen,
        ),
      FactionId.phageVirus => (
          SimulationWorld.phageHomeostasisHpRegen,
          3 + SimulationWorld.phageHomeostasisExtraShieldRegen,
        ),
      FactionId.neutral => (0, 0),
    };
  }

  void _publishHudTelemetry() {
    final localFac = simWorld.factionOfTeam(localTeam);
    final enemyFac = simWorld.factionOfTeam(1 - localTeam);
    String? title;
    String? primarySpecId;
    int? structId;
    int selHp = 0;
    int selMaxHp = 1;
    int selShield = 0;
    int selMaxShield = 0;
    var producible = const <String>[];
    var buildable = const <String>[];
    var qCount = 0;

    if (selectedEntityIds.length == 1) {
      final onlyId = selectedEntityIds.first;
      final slot = simWorld.findSlotByEntityId(onlyId);
      if (slot >= 0) {
        final spec = catalog.byIndex(simWorld.specIndices[slot]);
        title = spec.name;
        primarySpecId = spec.id;
        structId = onlyId;
        selHp = simWorld.hp[slot];
        selMaxHp = math.max(1, simWorld.maxHp[slot]);
        selShield = simWorld.shield[slot];
        selMaxShield = simWorld.maxShield[slot];
        producible = effectiveProducibleUnitIdsForSpec(spec);
        buildable = spec.buildsIds;
        qCount = (simWorld.producingSpecIndex[slot] >= 0 ? 1 : 0) +
            simWorld.prodQueueCount[slot];
      }
    } else if (selectedEntityIds.length > 1) {
      title = 'Esquadrão Soberano (${selectedEntityIds.length} unidades)';
      for (final id in selectedEntityIds) {
        final s = simWorld.findSlotByEntityId(id);
        if (s < 0) continue;
        final spec = catalog.byIndex(simWorld.specIndices[s]);
        if (primarySpecId == null) {
          primarySpecId = spec.id;
          selHp = simWorld.hp[s];
          selMaxHp = math.max(1, simWorld.maxHp[s]);
          selShield = simWorld.shield[s];
          selMaxShield = simWorld.maxShield[s];
        }
        if (spec.buildsIds.isNotEmpty && buildable.isEmpty) {
          buildable = spec.buildsIds;
        }
        final effProd = effectiveProducibleUnitIdsForSpec(spec);
        if (effProd.isNotEmpty && producible.isEmpty) {
          producible = effProd;
        }
      }
    }

    // 1. Permanent Left-Wing Sovereign Telemetry (`O(1)` scan up to high-water mark)
    int? heroId;
    int heroSlot = -1;
    String? heroSpecId;
    String? heroName;
    String? abilityName;
    int heroHp = 0;
    int heroMaxHp = 1;
    int heroShield = 0;
    int heroMaxShield = 0;
    int heroAtk = 0;
    int heroDps = 0;
    int heroArmor = 0;
    double heroRange = 0.0;
    int heroCd = 0;
    int heroMaxCd = 260;
    String passiveName = '';
    String passiveSummary = '';
    bool mounted = false;
    bool hasUlt = false;
    String? ultName;

    final maxHudSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxHudSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isCommander) {
        heroSlot = i;
        heroId = simWorld.entityIds[i];
        heroSpecId = spec.id;
        heroName = spec.name;
        abilityName = spec.abilityName;
        heroHp = simWorld.hp[i];
        heroMaxHp = math.max(1, simWorld.maxHp[i]);
        heroShield = simWorld.shield[i];
        heroMaxShield = simWorld.maxShield[i];
        heroCd = simWorld.abilityCooldownLeft[i];
        heroMaxCd = math.max(1, spec.abilityCooldownTicks);
        passiveName = spec.passiveName ?? '';
        passiveSummary = spec.passiveSummary ?? '';
        mounted = simWorld.heroMounted[i] != 0;
        hasUlt = simWorld.heroUltimateEquipped[i] != 0;

        GameObjectSpec weaponSpec = spec;
        if (hasUlt && simWorld.equippedWeaponSpecIndex[i] >= 0) {
          weaponSpec = catalog.byIndex(simWorld.equippedWeaponSpecIndex[i]);
          ultName = weaponSpec.name;
        }
        heroAtk = weaponSpec.attackDamage;
        heroArmor = spec.armor + (hasUlt ? weaponSpec.armor : 0);
        heroRange = weaponSpec.attackRangeMilliCells / 1000.0;
        var effCdTicks = math.max(1, weaponSpec.attackCooldownTicks).toDouble();
        if (localFac == FactionId.chromeCyborg &&
            heroHp * 4 < heroMaxHp * 3) {
          effCdTicks /= 1.5;
        }
        heroDps =
            ((heroAtk * SimulationWorld.ticksPerSecond) / effCdTicks).round();

        final curVitality = heroHp + heroShield;
        if (_lastCommanderVitality >= 0 &&
            curVitality < _lastCommanderVitality) {
          _commanderLastDamageTime = _visualTime;
        }
        _lastCommanderVitality = curVitality;
        break;
      }
    }

    final (heroHpRegen, heroShieldRegen) =
        heroId != null ? _sovereignAuraRegenPerSec(localFac) : (0, 0);
    final damageAge = _visualTime - _commanderLastDamageTime;
    final commanderFlash =
        (damageAge >= 0.0 && damageAge <= 0.85) ? (1.0 - damageAge / 0.85) : 0.0;

    // Detect brand-new selection vs unit death / Shift-deselection within existing selection
    var addedNewSelectionEntity = false;
    for (final id in selectedEntityIds) {
      if (!_prevHudSelectedIds.contains(id)) {
        addedNewSelectionEntity = true;
        break;
      }
    }
    _prevHudSelectedIds
      ..clear()
      ..addAll(selectedEntityIds);
    if (addedNewSelectionEntity) {
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = null;
      _squadPageOffset = 0;
    }

    // 2. Live Right-Wing Focused Troop / Structure & 6-Card Squad Telemetry
    final nonHeroSubgroups = _orderedTroopSubgroupSpecIds();

    int? rightEntityId;
    int rightSlot = -1;
    String? rightSpecId;
    int rightCount = 0;
    int rightSubgroupCount = nonHeroSubgroups.length;
    bool rightIsEscort = false;
    int? aggMinCd0;
    int? aggMinCd1;
    int? aggMinCd2;
    bool aggAnyFireBuff = false;
    bool aggAnySpeedBuff = false;

    if (nonHeroSubgroups.isNotEmpty) {
      final String targetSpecId;
      if (_focusedSubgroupSpecId != null &&
          nonHeroSubgroups.contains(_focusedSubgroupSpecId)) {
        targetSpecId = _focusedSubgroupSpecId!;
        _focusedSubgroupIndex = nonHeroSubgroups.indexOf(targetSpecId);
      } else {
        targetSpecId = nonHeroSubgroups.first;
        _focusedSubgroupIndex = 0;
        _focusedSubgroupSpecId = targetSpecId;
      }
      rightSpecId = targetSpecId;
      for (final id in selectedEntityIds) {
        final s = simWorld.findSlotByEntityId(id);
        if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
        final spec = catalog.byIndex(simWorld.specIndices[s]);
        if (spec.id == targetSpecId) {
          rightCount++;
          if (simWorld.underConstruction[s] == 0) {
            final c0 = simWorld.troopAbilityCd0[s];
            final c1 = simWorld.troopAbilityCd1[s];
            final c2 = simWorld.troopAbilityCd2[s];
            aggMinCd0 = aggMinCd0 == null ? c0 : math.min(aggMinCd0, c0);
            aggMinCd1 = aggMinCd1 == null ? c1 : math.min(aggMinCd1, c1);
            aggMinCd2 = aggMinCd2 == null ? c2 : math.min(aggMinCd2, c2);
            if (simWorld.troopFireBuffTicks[s] > 0) aggAnyFireBuff = true;
            if (simWorld.troopSpeedBuffTicks[s] > 0) aggAnySpeedBuff = true;
          }
          // Prefer a completed slot whose `[E]` ability is ready as representative
          if (rightSlot < 0 ||
              (simWorld.underConstruction[rightSlot] != 0 &&
                  simWorld.underConstruction[s] == 0) ||
              (simWorld.troopAbilityCd0[rightSlot] > 0 &&
                  simWorld.troopAbilityCd0[s] == 0)) {
            rightSlot = s;
            rightEntityId = id;
          }
        }
      }
    } else {
      // Only Sovereign (or nothing) is selected -> display nearest allied Escort Troop
      // (or faction Tank blueprint if no field troops exist)!
      rightIsEscort = true;
      _focusedSubgroupIndex = 0;
      _focusedSubgroupSpecId = null;
      final fieldTroopSlots = <int>[];
      final fieldSpecIds = <String>[];
      for (var i = 0; i <= maxHudSlot; i++) {
        if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (spec.isCommander || spec.isObstacle || spec.isResource) continue;
        if (spec.isMobile) {
          fieldTroopSlots.add(i);
          if (!fieldSpecIds.contains(spec.id)) fieldSpecIds.add(spec.id);
        }
      }
      if (fieldSpecIds.isNotEmpty) {
        rightSubgroupCount = fieldSpecIds.length;
        // Sort combat troops ahead of harvesters on default index 0
        fieldSpecIds.sort((a, b) {
          final sa = catalog.byId(a);
          final sb = catalog.byId(b);
          final pa = sa.isHarvester ? 1 : 0;
          final pb = sb.isHarvester ? 1 : 0;
          return pa.compareTo(pb);
        });
        final chosenSpecId =
            fieldSpecIds[_focusedEscortIndex % fieldSpecIds.length];
        rightSpecId = chosenSpecId;
        final hx = heroSlot >= 0 ? simWorld.posXRaw[heroSlot] : 0;
        final hy = heroSlot >= 0 ? simWorld.posYRaw[heroSlot] : 0;
        var bestDist = 0x7FFFFFFF;
        for (final s in fieldTroopSlots) {
          if (catalog.byIndex(simWorld.specIndices[s]).id != chosenSpecId) {
            continue;
          }
          rightCount++;
          final d = heroSlot >= 0
              ? FixVec2.distanceRaw(
                  hx,
                  hy,
                  simWorld.posXRaw[s],
                  simWorld.posYRaw[s],
                )
              : s;
          if (d < bestDist) {
            bestDist = d;
            rightSlot = s;
            rightEntityId = simWorld.entityIds[s];
          }
        }
      } else if (localFac.isPlayable) {
        final fSpec = catalog.factionById(localFac);
        rightSpecId = fSpec.machineSpecId;
        rightCount = 0;
      }
    }

    String? rightName;
    int rightHp = 0;
    int rightMaxHp = 1;
    int rightShield = 0;
    int rightMaxShield = 0;
    int rightAtk = 0;
    int rightDps = 0;
    double rightSplash = 0.0;
    int rightArmor = 0;
    double rightRange = 0.0;
    bool rightUnderConstr = false;
    int rightConstrPct = 100;
    int rightManaRate = 0;
    int rightSupplyProv = 0;
    int rightQueueCount = 0;
    String? rightProducingSpecId;
    double rightProdProgress = 0.0;
    final rightProdQueueBySpecId = <String, int>{};
    int rightCd0 = 0;
    int rightMaxCd0 = 0;
    int rightCd1 = 0;
    int rightMaxCd1 = 0;
    int rightCd2 = 0;
    int rightMaxCd2 = 0;
    bool rightFireBuff = false;
    bool rightSpeedBuff = false;

    if (rightSpecId != null && catalog.containsId(rightSpecId)) {
      final rSpec = catalog.byId(rightSpecId);
      rightName = rSpec.name;
      final ab0 = TroopTacticalAbilitySpec.resolveForSpec(rSpec, 0);
      final ab1 = TroopTacticalAbilitySpec.resolveForSpec(rSpec, 1);
      final ab2 = TroopTacticalAbilitySpec.resolveForSpec(rSpec, 2);
      rightMaxCd0 = ab0?.cooldownTicks ?? 0;
      rightMaxCd1 = ab1?.cooldownTicks ?? 0;
      rightMaxCd2 = ab2?.cooldownTicks ?? 0;
      rightArmor = rSpec.armor;
      rightAtk = rSpec.attackDamage;
      rightSplash = rSpec.splashRadiusMilliCells / 1000.0;
      rightRange = rSpec.attackRangeMilliCells / 1000.0;
      rightManaRate = rSpec.manaPerSec;
      rightSupplyProv = rSpec.supplyProvided;

      if (rightSlot >= 0) {
        rightHp = simWorld.hp[rightSlot];
        rightMaxHp = math.max(1, simWorld.maxHp[rightSlot]);
        rightShield = simWorld.shield[rightSlot];
        rightMaxShield = simWorld.maxShield[rightSlot];
        rightUnderConstr = simWorld.underConstruction[rightSlot] != 0;
        if (rightUnderConstr) {
          final tot = math.max(1, simWorld.constructionTotalTicks[rightSlot]);
          final done =
              (tot - simWorld.constructionTicksLeft[rightSlot]).clamp(0, tot);
          rightConstrPct = ((done * 100) ~/ tot).clamp(0, 99);
        }
        rightQueueCount =
            (simWorld.producingSpecIndex[rightSlot] >= 0 ? 1 : 0) +
                simWorld.prodQueueCount[rightSlot];
        if (rSpec.producesIds.isNotEmpty) {
          final activeProdIdx = simWorld.producingSpecIndex[rightSlot];
          if (activeProdIdx >= 0) {
            rightProducingSpecId = catalog.byIndex(activeProdIdx).id;
            rightProdProgress = simWorld.productionProgressRatio(rightSlot);
          }
          for (final prodId in rSpec.producesIds) {
            final cnt = simWorld.countQueuedSpecForStructure(
              rightSlot,
              catalog.indexOfId(prodId),
            );
            if (cnt > 0) {
              rightProdQueueBySpecId[prodId] = cnt;
            }
          }
        }
        rightCd0 = aggMinCd0 ?? simWorld.troopAbilityCd0[rightSlot];
        rightCd1 = aggMinCd1 ?? simWorld.troopAbilityCd1[rightSlot];
        rightCd2 = aggMinCd2 ?? simWorld.troopAbilityCd2[rightSlot];
        rightFireBuff =
            aggAnyFireBuff || simWorld.troopFireBuffTicks[rightSlot] > 0;
        rightSpeedBuff =
            aggAnySpeedBuff || simWorld.troopSpeedBuffTicks[rightSlot] > 0;
        var effCd =
            simWorld.effectiveAttackCooldownTicksAt(rightSlot).toDouble();
        if (effCd > 0 && rightAtk > 0) {
          if (localFac == FactionId.chromeCyborg &&
              rightHp * 4 < rightMaxHp * 3) {
            effCd /= 1.5;
          }
          rightDps =
              ((rightAtk * SimulationWorld.ticksPerSecond) / effCd).round();
        }
      } else {
        rightHp = rSpec.maxHp;
        rightMaxHp = math.max(1, rSpec.maxHp);
        rightShield = rSpec.maxShield;
        rightMaxShield = rSpec.maxShield;
        if (rSpec.attackCooldownTicks > 0 && rightAtk > 0) {
          rightDps = ((rightAtk * SimulationWorld.ticksPerSecond) /
                  rSpec.attackCooldownTicks)
              .round();
        }
      }
    }

    // 3. Build 6-Slot Squad Mini-Portrait Cards (strictly non-commander troops/structures; Sovereign lives in Left Wing!)
    final allSquadSlots = <int>[];
    var cardsAreSelected = true;
    if (selectedEntityIds.length > 1 ||
        (selectedEntityIds.length == 1 && !rightIsEscort)) {
      for (final id in selectedEntityIds) {
        final s = simWorld.findSlotByEntityId(id);
        if (s >= 0 && simWorld.teamIds[s] == localTeam) {
          final sp = catalog.byIndex(simWorld.specIndices[s]);
          if (!sp.isCommander) {
            allSquadSlots.add(s);
          }
        }
      }
    } else {
      cardsAreSelected = false;
      for (var i = 0; i <= maxHudSlot; i++) {
        if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (spec.isMobile && !spec.isCommander) {
          allSquadSlots.add(i);
        }
      }
    }

    _lastSquadTotalCount = allSquadSlots.length;
    int squadOverflow = 0;
    final squadCards = <HudSquadCardItem>[];
    if (allSquadSlots.isNotEmpty) {
      if (_squadPageOffset >= allSquadSlots.length) {
        _squadPageOffset = ((allSquadSlots.length - 1) ~/ 6) * 6;
      }
      squadOverflow = math.max(0, allSquadSlots.length - 6);
      final end = math.min(allSquadSlots.length, _squadPageOffset + 6);
      for (var idx = _squadPageOffset; idx < end; idx++) {
        final s = allSquadSlots[idx];
        final sp = catalog.byIndex(simWorld.specIndices[s]);
        final eid = simWorld.entityIds[s];
        final mHp = math.max(1, simWorld.maxHp[s]);
        final mSh = simWorld.maxShield[s];
        squadCards.add(
          HudSquadCardItem(
            entityId: eid,
            specId: sp.id,
            hpRatio: (simWorld.hp[s] / mHp).clamp(0.0, 1.0),
            shieldRatio:
                mSh > 0 ? (simWorld.shield[s] / mSh).clamp(0.0, 1.0) : 0.0,
            isFocused: eid == rightEntityId || sp.id == rightSpecId,
            isSelected: cardsAreSelected || selectedEntityIds.contains(eid),
            heroMounted: sp.isCommander && simWorld.heroMounted[s] != 0,
            heroHasUltimate:
                sp.isCommander && simWorld.heroUltimateEquipped[s] != 0,
            fireBuffActive: simWorld.troopFireBuffTicks[s] > 0,
            speedBuffActive: simWorld.troopSpeedBuffTicks[s] > 0,
          ),
        );
      }
    }

    // Memoize full FNV-1a stateHashHex at 1 Hz (or on match end / tick 0) so HUD updates stay O(1)!
    if (_lastHashTick < 0 ||
        simWorld.matchStatus != MatchStatus.ongoing ||
        (simWorld.currentTick - _lastHashTick).abs() >= 20) {
      _lastPublishedHashHex = simWorld.stateHashHex;
      _lastHashTick = simWorld.currentTick;
    }

    int? inspEnemyId = inspectedEnemyEntityId;
    String? inspSpecId;
    String? inspName;
    FactionId? inspFac;
    int inspHp = 0;
    int inspMaxHp = 1;
    int inspShield = 0;
    int inspMaxShield = 0;
    int inspAtk = 0;
    double inspRange = 0.0;
    if (inspEnemyId != null) {
      final iSlot = simWorld.findSlotByEntityId(inspEnemyId);
      if (iSlot < 0 ||
          simWorld.active[iSlot] == 0 ||
          simWorld.teamIds[iSlot] == localTeam ||
          (!revealAllFog && !simWorld.isSlotVisibleToTeam(iSlot, localTeam))) {
        inspectedEnemyEntityId = null;
        inspEnemyId = null;
      } else {
        final iSpec = catalog.byIndex(simWorld.specIndices[iSlot]);
        inspSpecId = iSpec.id;
        inspName = iSpec.name;
        inspFac = simWorld.factionOfTeam(simWorld.teamIds[iSlot]);
        inspHp = simWorld.hp[iSlot];
        inspMaxHp = math.max(1, simWorld.maxHp[iSlot]);
        inspShield = simWorld.shield[iSlot];
        inspMaxShield = simWorld.maxShield[iSlot];
        inspAtk = iSpec.attackDamage;
        inspRange = effectiveStructureRangeMilliCells(iSlot, iSpec) / 1000.0;
      }
    }
    rangeDecalRenderer.syncSelectionSignature(_computeStructureSelectionSignature());

    hudNotifier.value = HudTelemetry(
      tick: simWorld.currentTick,
      localTeam: localTeam,
      localFaction: localFac,
      enemyFaction: enemyFac,
      mana: simWorld.teamMinerals[localTeam],
      manaPerSec: simWorld.teamManaPerSec[localTeam],
      pluggedCrystals: simWorld.teamPluggedCrystals[localTeam],
      hasCompletedTemple: simWorld.hasTeamConsecratedCitadelTemple(localTeam),
      supplyUsed: simWorld.teamSupplyUsed[localTeam],
      supplyCap: simWorld.teamSupplyCap[localTeam],
      selectedCount: selectedEntityIds.length,
      selectedStructureEntityId: structId,
      selectedPrimarySpecId: primarySpecId,
      selectedTitle: title,
      selectedHp: selHp,
      selectedMaxHp: selMaxHp,
      selectedShield: selShield,
      selectedMaxShield: selMaxShield,
      producibleUnitIds: producible,
      buildableStructureIds: buildable,
      selectedProdQueueCount: qCount,
      commanderEntityId: heroId,
      commanderSpecId: heroSpecId,
      commanderName: heroName,
      commanderHp: heroHp,
      commanderMaxHp: heroMaxHp,
      commanderHpRegenPerSec: heroHpRegen,
      commanderShield: heroShield,
      commanderMaxShield: heroMaxShield,
      commanderShieldRegenPerSec: heroShieldRegen,
      commanderAttackDamage: heroAtk,
      commanderDps: heroDps,
      commanderArmor: heroArmor,
      commanderRangeCells: heroRange,
      commanderAbilityName: abilityName,
      commanderCooldownTicks: heroCd,
      commanderMaxCooldownTicks: heroMaxCd,
      commanderPassiveName: passiveName,
      commanderPassiveSummary: passiveSummary,
      commanderDamageFlash: commanderFlash,
      heroMounted: mounted,
      heroHasUltimateWeapon: hasUlt,
      ultimateWeaponName: ultName,
      rightPanelEntityId: rightEntityId,
      rightPanelSpecId: rightSpecId,
      rightPanelName: rightName,
      rightPanelCount: rightCount,
      rightPanelSubgroupCount: rightSubgroupCount,
      rightPanelIsEscortPreview: rightIsEscort,
      rightPanelHp: rightHp,
      rightPanelMaxHp: rightMaxHp,
      rightPanelShield: rightShield,
      rightPanelMaxShield: rightMaxShield,
      rightPanelAttackDamage: rightAtk,
      rightPanelDps: rightDps,
      rightPanelSplashCells: rightSplash,
      rightPanelArmor: rightArmor,
      rightPanelRangeCells: rightRange,
      rightPanelUnderConstruction: rightUnderConstr,
      rightPanelConstructionPct: rightConstrPct,
      rightPanelManaPerSec: rightManaRate,
      rightPanelSupplyProvided: rightSupplyProv,
      rightPanelProdQueueCount: rightQueueCount,
      rightPanelProducingSpecId: rightProducingSpecId,
      rightPanelProdProgress: rightProdProgress,
      rightPanelProdQueueBySpecId: rightProdQueueBySpecId,
      rightAbilityCd0: rightCd0,
      rightAbilityMaxCd0: rightMaxCd0,
      rightAbilityCd1: rightCd1,
      rightAbilityMaxCd1: rightMaxCd1,
      rightAbilityCd2: rightCd2,
      rightAbilityMaxCd2: rightMaxCd2,
      rightFireBuffActive: rightFireBuff,
      rightSpeedBuffActive: rightSpeedBuff,
      squadCards: squadCards,
      squadOverflowCount: squadOverflow,
      controlGroupCounts: <int, int>{
        1: controlGroups[1]!.length,
        2: controlGroups[2]!.length,
        3: controlGroups[3]!.length,
        4: controlGroups[4]!.length,
      },
      pendingBuildSpecId: pendingBuildSpecId,
      stateHashHex: _lastPublishedHashHex,
      matchStatus: simWorld.matchStatus,
      winningCauseCode: simWorld.winningCauseCode,
      isReplay: isReplayMode,
      playbackSpeed: playbackSpeed,
      visualTime: _visualTime,
      aiDifficulty: simWorld.aiDifficulty,
      aiStrategicPhase: simWorld.strategicPhaseOfTeam(simWorld.aiTeam),
      peaceGraceTicksRemaining:
          simWorld.peaceGraceTicksRemainingForTeam(simWorld.aiTeam),
      aiProvoked: simWorld.isTeamProvoked(simWorld.aiTeam),
      baseManaPerSec: simWorld.teamBaseManaPerSec[localTeam],
      upkeepPercent: simWorld.teamUpkeepPercent[localTeam],
      queuedTroopCount: simWorld.teamQueuedTroopCount[localTeam],
      cooperativeForgeBuilders: heroSlot >= 0
          ? simWorld.countCooperativeForgeBuilders(heroSlot)
          : 0,
      isCameraLocked: isCameraLocked,
      cameraLockLabel: _resolveCameraLockLabel(),
      inspectedEnemyEntityId: inspEnemyId,
      inspectedEnemySpecId: inspSpecId,
      inspectedEnemyName: inspName,
      inspectedEnemyFaction: inspFac,
      inspectedEnemyHp: inspHp,
      inspectedEnemyMaxHp: inspMaxHp,
      inspectedEnemyShield: inspShield,
      inspectedEnemyMaxShield: inspMaxShield,
      inspectedEnemyAttackDamage: inspAtk,
      inspectedEnemyRangeCells: inspRange,
    );
  }

  @override
  void render(Canvas canvas) {
    Iso3D.flushDeferredPictures();
    super.render(canvas);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _outerVoidPaint);

    canvas.save();
    double shakeX = 0.0;
    double shakeY = 0.0;
    if (_seismicShakeTimeLeft > 0.0) {
      final norm = (_seismicShakeTimeLeft / _seismicShakeMaxSec).clamp(0.0, 1.0);
      final trauma = norm * norm;
      final t = _visualTime * 28.0;
      shakeX = (math.sin(t * 2.1) + 0.55 * math.cos(t * 4.7)) * _seismicShakeAmpPx * trauma;
      shakeY = (math.cos(t * 2.6) + 0.50 * math.sin(t * 5.3)) * _seismicShakeAmpPx * 0.82 * trauma;
    }
    if (cellSize > 0.0 && size.x > 0.0) {
      final camCenterWx = (cameraOriginPx.dx + size.x * 0.5) / cellSize;
      final camCenterWy = (cameraOriginPx.dy + size.y * 0.5) / cellSize;
      final viewSpan = math.max(size.x, size.y) / cellSize;
      final qShake = V690AurelioSpecialQRenderer.instance.strikePool
          .currentShakeAmpPx(camCenterWx, camCenterWy, viewSpan);
      if (qShake > 0.0) {
        final tq = _visualTime * 34.0;
        shakeX += (math.sin(tq * 2.3) + 0.45 * math.cos(tq * 5.1)) * qShake;
        shakeY +=
            (math.cos(tq * 2.9) + 0.40 * math.sin(tq * 4.9)) * qShake * 0.80;
      }
    }
    shakeX += helionovaTremor.offsetX;
    shakeY += helionovaTremor.offsetY;
    final tremorRot = helionovaTremor.rotationRad;
    if (tremorRot.abs() > 1e-5 && size.x > 0.0 && size.y > 0.0) {
      canvas.translate(size.x * 0.5, size.y * 0.5);
      canvas.rotate(tremorRot);
      canvas.translate(-size.x * 0.5, -size.y * 0.5);
    }
    canvas.translate(-cameraOriginPx.dx + shakeX, -cameraOriginPx.dy + shakeY);

    final mapW = simWorld.mapWidth * cellSize;
    final mapH = simWorld.mapHeight * cellSize;

    // World-pixel frustum culling bounds (`60–144 FPS` late-game optimization)
    final canCull = hasLayout && size.x > 0 && size.y > 0;
    final cullMargin = cellSize * 4.5;
    final cullLeft = canCull ? cameraOriginPx.dx - cullMargin : -1e9;
    final cullRight = canCull ? cameraOriginPx.dx + size.x + cullMargin : 1e9;
    final cullTop = canCull ? cameraOriginPx.dy - cullMargin : -1e9;
    final cullBottom =
        canCull ? cameraOriginPx.dy + size.y + cullMargin + 44.0 : 1e9;

    if (windField.swayTable[0] == 0.0 && windField.swayTable[1] == 0.0) {
      windField.stepFrame(0.0, _visualTime);
    }

    // 1. Lush Earth 3021 Living Meadow (`32×32` Lazy Spatial Chunks), Bioluminescent Canyon, 3 Bridges & Swaying Flora
    _renderEarth3021Ground(
      canvas,
      mapW,
      mapH,
      cullLeft,
      cullRight,
      cullTop,
      cullBottom,
    );

    // 2. Blender 3D Geological Fissures (`O(1)` CSR + single-batch drawRawAtlas, ZERO painted vein lines)
    _renderTerraVeins(canvas, mapW, mapH, cullLeft, cullRight, cullTop, cullBottom);

    // 2.25. Two Buildable 3D Tactical Mountains (West Bastion & East Monolith)
    V640BlenderWorldRenderer.instance.renderVisibleMountains(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRect: Rect.fromLTRB(cullLeft, cullTop, cullRight, cullBottom),
    );

    // 2.5. Persistent 2.5D PBR Ground Craters (`grass`, `dirt`, `stone`) & Environmental Ruins (`O(1)` Zero-GC)
    Vfx3DModels.renderGroundCraterBuffer3D(
      canvas,
      buffer: groundCraters,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      visualTime: _visualTime,
      windField: windField,
      fogWorld: simWorld,
      viewerTeam: localTeam,
      revealAllFog: revealAllFog,
    );

    // 2.52. v6.9.0: Permanent In-Ground Scars & Live Sub-Crustal Lightning Pulses (`hero_solar` [Q])
    final groundSubTickAlpha =
        (_accumulator * SimulationWorld.ticksPerSecond).clamp(0.0, 1.0);
    final groundVisRect = Rect.fromLTRB(cullLeft, cullTop, cullRight, cullBottom);
    V690AurelioSpecialQRenderer.instance.syncSolarCraters(simWorld);
    V690AurelioSpecialQRenderer.instance.renderPermanentGroundScars(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRect: groundVisRect,
      subTickAlpha: groundSubTickAlpha,
      visualTime: _visualTime,
      localTeam: localTeam,
      revealAllFog: revealAllFog,
    );

    // 2.55. Permanent Sovereign [Q] Ability Craters (Blender 3D Sculpted Scars + Residual 1 Hz Hazard Rim)
    if (simWorld.abilityCraterCount > 0) {
      for (var c = 0; c < SimulationWorld.maxAbilityCraters; c++) {
        if (simWorld.abilityCraterActive[c] == 0) continue;
        final wx = Fix32.fromRaw(simWorld.abilityCraterXRaw[c]).toDouble();
        final wy = Fix32.fromRaw(simWorld.abilityCraterYRaw[c]).toDouble();
        if (!revealAllFog &&
            simWorld.cellFogState(localTeam, wx.floor(), wy.floor()) ==
                SimulationWorld.fogUnexplored) {
          continue;
        }
        final radPx = (simWorld.abilityCraterRadiusMilli[c] / 1000.0) * cellSize;
        final px = wx * cellSize;
        final elevLift =
            simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
        final py = wy * cellSize - elevLift;
        if (px + radPx < cullLeft ||
            px - radPx > cullRight ||
            py + radPx < cullTop ||
            py - radPx > cullBottom) {
          continue;
        }
        final facIdx = simWorld.abilityCraterFaction[c].clamp(0, FactionId.values.length - 1);
        final fac = FactionId.values[facIdx];
        final isSolarCrater = fac == FactionId.solarHuman;
        final qVariant = simWorld.abilityCraterVariant[c] & 3;
        final solarElapsedSec = isSolarCrater
            ? math.max(
                0.0,
                ((simWorld.currentTick - simWorld.abilityCraterTickCreated[c]) +
                        groundSubTickAlpha) /
                    SimulationWorld.ticksPerSecond,
              )
            : 0.0;
        final rendered = isSolarCrater
            ? V690AurelioSpecialQRenderer.instance.renderProgressiveCrater(
                canvas,
                variant: qVariant,
                cx: px,
                cy: py,
                radiusPx: radPx,
                elapsedSec: solarElapsedSec,
                visualTime: _visualTime,
              )
            : V640BlenderWorldRenderer.instance.renderAbilityCrater(
                canvas,
                factionIndex: facIdx,
                cx: px,
                cy: py,
                radiusPx: radPx,
                visualTime: _visualTime,
                rimColor: AppConfig.factionPrimaryColor(fac),
              );
        if (!rendered) {
          final fallbackScale = isSolarCrater
              ? (0.35 +
                  0.65 *
                      V690AurelioSpecialQEnvelopes.craterProgress(
                        qVariant,
                        solarElapsedSec,
                      ))
              : 1.0;
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: Offset(px, py),
              width: radPx * 1.85 * fallbackScale,
              height: radPx * 1.85 * Iso3D.tiltY * fallbackScale,
            ),
            const Color(0x881C1917),
          );
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset(px, py),
              width: radPx * 1.85 * fallbackScale,
              height: radPx * 1.85 * Iso3D.tiltY * fallbackScale,
            ),
            Iso3D.withAlpha(AppConfig.factionPrimaryColor(fac), 0.55),
            1.8,
          );
        }
      }
    }

    // 2.56. v7.0.0: Permanent Deep -3.2m Nuclear Craters & Eternal 12-Frame Fissure Fires (ult_solar_vance_helionova)
    if (simWorld.nuclearCraterCount > 0) {
      for (var c = 0; c < SimulationWorld.maxNuclearCraters; c++) {
        if (simWorld.nuclearCraterActive[c] == 0) continue;
        final wx = Fix32.fromRaw(simWorld.nuclearCraterXRaw[c]).toDouble();
        final wy = Fix32.fromRaw(simWorld.nuclearCraterYRaw[c]).toDouble();
        if (!revealAllFog &&
            simWorld.cellFogState(localTeam, wx.floor(), wy.floor()) ==
                SimulationWorld.fogUnexplored) {
          continue;
        }
        final radCells = simWorld.nuclearCraterRadiusMilli[c] / 1000.0;
        final radPx = radCells * cellSize;
        final px = wx * cellSize;
        // v7.1.0: anchor on the BASE terrain elevation (the crater relief itself is drawn by the sprite).
        final elevLift =
            simWorld.terrainBaseElevationAtWorld(wx, wy) * cellSize * 1.45;
        final py = wy * cellSize - elevLift;
        if (px + radPx < cullLeft ||
            px - radPx > cullRight ||
            py + radPx < cullTop ||
            py - radPx > cullBottom) {
          continue;
        }
        final craterElapsedSec = math.max(
          0.0,
          ((simWorld.currentTick - simWorld.nuclearCraterTickCreated[c]) +
                  groundSubTickAlpha) /
              SimulationWorld.ticksPerSecond,
        );
        V710HelionovaHBombRenderer.instance.renderCraterBack(
          canvas,
          px: px,
          py: py,
          cellSize: cellSize,
          elapsedSec: craterElapsedSec,
        );
      }
      V710HelionovaHBombRenderer.instance.flushFissureFireAtlas(canvas);
    }

    // 2.6. Permanent Faction Blood (Fresh -> Dried) & Broken Machine Wreckage (Rendered Over Terrain & Inside Craters!)
    battlefieldAftermath.renderVisible(
      canvas,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      fogWorld: simWorld,
      viewerTeam: localTeam,
      revealAllFog: revealAllFog,
    );

    // 2.6b. v6.5.0: Destroyed Cidadela Noosférica Lumina (`bas_solar`) 8-arm octagonal foundation ruins
    V650SolarCitadelRenderer.instance.renderRuins(
      canvas,
      cellSize: cellSize,
      world: simWorld,
      visibleWorldRect: Rect.fromLTRB(cullLeft, cullTop, cullRight, cullBottom),
    );

    // 2.7. 30-Second Fading Wheel & Tank Caterpillar Tread Trails (`O(1)` Ring Buffer)
    treadTrails.renderVisible(
      canvas,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      fogWorld: simWorld,
      viewerTeam: localTeam,
      revealAllFog: revealAllFog,
    );

    // 2.8. Discreet Sand/Dirt Dust Plumes Behind Moving Wheeled/Tracked Units (`O(1)` Zero-GC)
    sandDustPuffs.renderVisible(
      canvas,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
    );

    // 2.85. v6.6.0: Ground Decal Layer — Terrain-Hugging Ultra-Discreet Continuous Range &
    // Foundation Hairline Decals rendered strictly BELOW 3D structures, Heroes, troops & brushes!
    final visibleRect = Rect.fromLTRB(cullLeft, cullTop, cullRight, cullBottom);
    renderGroundStructureDecals(canvas, visibleWorldRect: visibleRect);

    // 3. `O(V)` 256-Bucket Painter's Algorithm Depth Partition (`0..activeHighWaterSlot` = `O(E)`)
    _groundBucketHead.fillRange(0, _yBuckets, -1);
    _groundBucketCount.fillRange(0, _yBuckets, 0);
    _airBucketHead.fillRange(0, _yBuckets, -1);
    _airBucketCount.fillRange(0, _yBuckets, 0);
    final bucketYMin = canCull ? cullTop : 0.0;
    final bucketYMax = canCull ? cullBottom : math.max(1.0, mapH);
    final invYSpan = 1.0 / math.max(1.0, bucketYMax - bucketYMin);
    var maxGroundBucket = 0;
    var maxAirBucket = 0;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) continue;
      if (simWorld.isUnstartedBlueprint(i) && simWorld.teamIds[i] != localTeam) {
        continue;
      }
      if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) {
        continue;
      }
      final px = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble() * cellSize;
      final py = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble() * cellSize;
      if (px < cullLeft || px > cullRight || py < cullTop || py > cullBottom) {
        continue;
      }
      final b = (((py - bucketYMin) * invYSpan) * (_yBuckets - 1))
          .toInt()
          .clamp(0, _yBuckets - 1);
      _bucketNext[i] = -1;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (_isSlotAirborne(i, spec)) {
        if (_airBucketHead[b] < 0) {
          _airBucketHead[b] = i;
          _airBucketTail[b] = i;
        } else {
          _bucketNext[_airBucketTail[b]] = i;
          _airBucketTail[b] = i;
        }
        final c = ++_airBucketCount[b];
        if (c > maxAirBucket) maxAirBucket = c;
      } else {
        if (_groundBucketHead[b] < 0) {
          _groundBucketHead[b] = i;
          _groundBucketTail[b] = i;
        } else {
          _bucketNext[_groundBucketTail[b]] = i;
          _groundBucketTail[b] = i;
        }
        final c = ++_groundBucketCount[b];
        if (c > maxGroundBucket) maxGroundBucket = c;
      }
    }

    var groundCount = 0;
    var airCount = 0;
    for (var b = 0; b < _yBuckets; b++) {
      for (var s = _groundBucketHead[b]; s >= 0; s = _bucketNext[s]) {
        _sortedSlots[groundCount++] = s;
      }
      for (var s = _airBucketHead[b]; s >= 0; s = _bucketNext[s]) {
        _airSlots[airCount++] = s;
      }
    }

    // Exact sub-bucket Y refinement: `O(V)` 1-pass linear when buckets are sparse (`<= 24`),
    // automatically engaging Zero-GC Ciura gaps (`O(V log V)`) on extreme single-band bridge chokes!
    _refinePainterDepthOrder(_sortedSlots, groundCount, maxGroundBucket);
    _refinePainterDepthOrder(_airSlots, airCount, maxAirBucket);

    final subTickAlpha =
        _isPaused ? 1.0 : (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);

    // 3.1. Dedicated `Z = 0` Ground Shadow Pass for Airborne Entities (prevents air
    // shadows from painting over tall 3D ground building roofs & walls!)
    for (var k = 0; k < airCount; k++) {
      final slot = _airSlots[k];
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      final wx = _interpolatedWorldX(slot, subTickAlpha);
      final wy = _interpolatedWorldY(slot, subTickAlpha);
      final terrainLift =
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final px = wx * cellSize;
      final py = wy * cellSize - terrainLift;
      final radius =
          math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      Units3DModels.renderAirborneGroundShadow3D(
        canvas,
        spec: spec,
        faction: simWorld.factionOfTeam(simWorld.teamIds[slot]),
        cx: px,
        cy: py,
        radius: radius,
        visualTime: _visualTime,
        heroMounted: simWorld.heroMounted[slot] != 0,
        seedSlot: slot,
      );
    }

    // 3.15. Pass A of Flowering Tall Stealth Brushes (`3+3` Zones) Below Ground Entities
    V640BlenderWorldRenderer.instance.renderStealthBrushBase(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRect: visibleRect,
    );

    // 3.2. Painter's Algorithm Depth-Sorted Ground 3D Entities (`posYRaw`)
    for (var k = 0; k < groundCount; k++) {
      final slot = _sortedSlots[k];
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      _renderEntity(canvas, slot, spec, isAir: false);
    }

    // 3.25. Pass B of Flowering Tall Stealth Brushes (Wind-Swaying Canopy Above Grounded Units)
    V640BlenderWorldRenderer.instance.renderStealthBrushCanopy(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRect: visibleRect,
      visualTime: _visualTime,
    );

    // 3.3. Painter's Algorithm Depth-Sorted Air 3D Entities (`posYRaw`)
    for (var k = 0; k < airCount; k++) {
      final slot = _airSlots[k];
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      _renderEntity(canvas, slot, spec, isAir: true);
    }

    // 4. Render 3D Projectiles, Twin Continuous Laser Beams & Smoke Trails
    _renderProjectiles(canvas, cullLeft, cullRight, cullTop, cullBottom);

    // 5. Render Volumetric 3D Powers (EMP Spark Rings, Bio-Pandemic Clouds, Mushroom Blasts)
    deathBurstPool.renderVisible(
      canvas,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
    );
    for (final vfx in _volumetricVfxs) {
      final vx = vfx.worldCell.dx * cellSize;
      final vy = vfx.worldCell.dy * cellSize;
      final vr = vfx.maxRadiusCells * cellSize + 40.0;
      if (vx + vr < cullLeft ||
          vx - vr > cullRight ||
          vy + vr < cullTop ||
          vy - vr > cullBottom) {
        continue;
      }
      final elevLift =
          simWorld.terrainElevationAtWorld(vfx.worldCell.dx, vfx.worldCell.dy) *
              cellSize *
              1.45;
      if (elevLift > 0.5) {
        canvas.save();
        canvas.translate(0.0, -elevLift);
        Vfx3DModels.renderVolumetricVfx3D(
          canvas,
          vfx: vfx,
          cellSize: cellSize,
          visualTime: _visualTime,
        );
        canvas.restore();
      } else {
        Vfx3DModels.renderVolumetricVfx3D(
          canvas,
          vfx: vfx,
          cellSize: cellSize,
          visualTime: _visualTime,
        );
      }
    }

    // 5b. v6.0.0: Render Optical Target-Lock Lasers, In-Flight Homing ICBMs, Vertical Orbital Lasers,
    // 6-Bomb Radial Barrages, Dragon Red Lasers / Black-Purple Quasar Meteors & Nuclear Mushroom Clouds!
    _renderV600SuperWeaponAndDragonVfxs(canvas);

    // 5b2. v6.5.0: Zero-GC Branched Fractal Voltaic Arcs & Ionized Impact Sparks for `bas_solar`
    V650SolarCitadelRenderer.instance.renderVoltaicArcsAndImpacts(
      canvas,
      cellSize: cellSize,
      world: simWorld,
      visibleWorldRect: visibleRect,
    );

    // 5b3. v6.9.0: Zero-GC Blender 3D Volumetric Lightning Strikes & Starburst Impacts (`hero_solar` [Q])
    V690AurelioSpecialQRenderer.instance.renderActiveLightningStrikes(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRect: visibleRect,
      visualTime: _visualTime,
      localTeam: localTeam,
      revealAllFog: revealAllFog,
    );

    // 5b4. v7.1.0: Nuclear crater FRONT crest + ambient occlusion (Split-Rim depth sorting: drawn after units).
    for (var c = 0; c < simWorld.nuclearCraterCount; c++) {
      final cwx = Fix32.fromRaw(simWorld.nuclearCraterXRaw[c]).toDouble();
      final cwy = Fix32.fromRaw(simWorld.nuclearCraterYRaw[c]).toDouble();
      if (!revealAllFog &&
          simWorld.cellFogState(localTeam, cwx.floor(), cwy.floor()) ==
              SimulationWorld.fogUnexplored) {
        continue;
      }
      final cRadPx = simWorld.nuclearCraterRadiusMilli[c] / 1000.0 * cellSize;
      final cpx = cwx * cellSize;
      final cpy = cwy * cellSize -
          simWorld.terrainBaseElevationAtWorld(cwx, cwy) * cellSize * 1.45;
      if (cpx + cRadPx < cullLeft ||
          cpx - cRadPx > cullRight ||
          cpy + cRadPx < cullTop ||
          cpy - cRadPx > cullBottom) {
        continue;
      }
      V710HelionovaHBombRenderer.instance.renderCraterFront(
        canvas,
        px: cpx,
        py: cpy,
        cellSize: cellSize,
        elapsedSec: math.max(
          0.0,
          ((simWorld.currentTick - simWorld.nuclearCraterTickCreated[c]) +
                  groundSubTickAlpha) /
              SimulationWorld.ticksPerSecond,
        ),
      );
    }

    // 5c. v6.4.0: Zero-GC Pre-Baked Orbitron Floating Damage Numbers (below Fog of War)
    floatingDamage.render(
      canvas,
      cellSize: cellSize,
      world: simWorld,
      visibleWorldRect: visibleRect,
    );

    // 5.5. v6.6.0: Minimalist Frameless `[ ALCANCE: X.X ]` Labels Above Ground Units (below Fog of War)
    renderGroundStructureRangeLabels(canvas, visibleWorldRect: visibleRect);

    // 6. Seamless Zero-Line Single-Path Blurred Fog of War + 100% Pitch-Dark Unexplored Shroud (`O(V_viewport)` Zero-GC!)
    if (!revealAllFog) {
      final minCx =
          ((cameraOriginPx.dx / cellSize).floor() - 1).clamp(0, simWorld.mapWidth - 1);
      final maxCx = (((cameraOriginPx.dx + size.x) / cellSize).ceil() + 1)
          .clamp(0, simWorld.mapWidth - 1);
      final minCy = ((cameraOriginPx.dy / cellSize).floor() - 1)
          .clamp(0, simWorld.mapHeight - 1);
      final maxCy = (((cameraOriginPx.dy + size.y) / cellSize).ceil() + 1)
          .clamp(0, simWorld.mapHeight - 1);

      _fogShroudPath.reset();
      _fogDarkPath.reset();
      _fogDarkCorePath.reset();
      var hasShroud = false;
      var hasDark = false;
      var hasDarkCore = false;
      const edgeBleed = 26.0;
      final coreInset = cellSize * 0.58;

      for (var cy = minCy; cy <= maxCy; cy++) {
        final top = cy == minCy ? (cy * cellSize - edgeBleed) : (cy * cellSize);
        final bottom =
            cy == maxCy ? ((cy + 1) * cellSize + edgeBleed) : ((cy + 1) * cellSize);

        // Pass A: Exact non-overlapping spans for all non-visible cells (`fogExplored` + `fogUnexplored`)
        var cx = minCx;
        while (cx <= maxCx) {
          if (simWorld.cellFogState(localTeam, cx, cy) ==
              SimulationWorld.fogVisible) {
            cx++;
            continue;
          }
          final runStart = cx;
          cx++;
          while (cx <= maxCx &&
              simWorld.cellFogState(localTeam, cx, cy) !=
                  SimulationWorld.fogVisible) {
            cx++;
          }
          final left =
              runStart == minCx ? (runStart * cellSize - edgeBleed) : (runStart * cellSize);
          final right =
              cx > maxCx ? (cx * cellSize + edgeBleed) : (cx * cellSize);
          _fogShroudPath.addRect(Rect.fromLTRB(left, top, right, bottom));
          hasShroud = true;
        }

        // Pass B: Smooth curved feathered `fogUnexplored` contour + 100% pitch-dark interior core (`#020509`!)
        cx = minCx;
        while (cx <= maxCx) {
          if (simWorld.cellFogState(localTeam, cx, cy) !=
              SimulationWorld.fogUnexplored) {
            cx++;
            continue;
          }
          final runStart = cx;
          cx++;
          while (cx <= maxCx &&
              simWorld.cellFogState(localTeam, cx, cy) ==
                  SimulationWorld.fogUnexplored) {
            cx++;
          }
          final left =
              runStart == minCx ? (runStart * cellSize - edgeBleed) : (runStart * cellSize);
          final right =
              cx > maxCx ? (cx * cellSize + edgeBleed) : (cx * cellSize);
          _fogDarkPath.addRect(Rect.fromLTRB(left, top, right, bottom));
          hasDark = true;

          final leftTouchDiscovered = runStart > 0 &&
              simWorld.cellFogState(localTeam, runStart - 1, cy) !=
                  SimulationWorld.fogUnexplored;
          final rightTouchDiscovered = cx < simWorld.mapWidth &&
              simWorld.cellFogState(localTeam, cx, cy) !=
                  SimulationWorld.fogUnexplored;
          final coreL = leftTouchDiscovered ? (left + coreInset) : left;
          final coreR = rightTouchDiscovered ? (right - coreInset) : right;
          final topTouchDiscovered = cy > 0 &&
              (simWorld.cellFogState(localTeam, runStart, cy - 1) !=
                      SimulationWorld.fogUnexplored ||
                  simWorld.cellFogState(localTeam, cx - 1, cy - 1) !=
                      SimulationWorld.fogUnexplored);
          final botTouchDiscovered = cy < simWorld.mapHeight - 1 &&
              (simWorld.cellFogState(localTeam, runStart, cy + 1) !=
                      SimulationWorld.fogUnexplored ||
                  simWorld.cellFogState(localTeam, cx - 1, cy + 1) !=
                      SimulationWorld.fogUnexplored);
          final coreT = topTouchDiscovered ? (top + coreInset) : top;
          final coreB = botTouchDiscovered ? (bottom - coreInset) : bottom;
          if (coreR > coreL && coreB > coreT) {
            _fogDarkCorePath.addRect(Rect.fromLTRB(coreL, coreT, coreR, coreB));
            hasDarkCore = true;
          }
        }
      }

      if (hasShroud) {
        canvas.drawPath(_fogShroudPath, _fogExploredBlurPaint);
      }
      if (hasDark) {
        canvas.drawPath(_fogDarkPath, _fogUnexploredFeatherPaint);
      }
      if (hasDarkCore) {
        canvas.drawPath(_fogDarkCorePath, _fogUnexploredPaint);
      }
    }

    // 7. Render Placement Ghost & Highlight Free Crystal Sockets when plugging a Crystal!
    _renderPlacementPreview(canvas);

    // 8. Render Order Rings, Ability Shockwaves & Explosions
    for (final ping in _pings) {
      if (ping.totalTtl <= 1e-6) continue;
      final pScreen = Offset(
        ping.worldCell.dx * cellSize,
        ping.worldCell.dy * cellSize,
      );
      final progress = (1.0 - ping.ttl / ping.totalTtl).clamp(0.0, 1.0);
      Iso3D.strokeCircle(
        canvas,
        pScreen,
        6.0 + progress * ping.maxRadiusPx,
        Iso3D.withAlpha(ping.color, (1.0 - progress).clamp(0.0, 1.0)),
        2.5,
      );
    }

    // 9. Render Flashing Lightning Bolts (`⚡`) wherever units or bases are under attack!
    _renderCombatLightningBolts(canvas);

    // 9.5. Render Animated Construction Hammer (`🔨`) directly above hovered pending/unfinished structures!
    _renderAnimatedConstructionHammer3D(canvas);

    // 9.6. v7.1.0: HIGH-ALTITUDE VFX LAYER — hydrogen-bomb glare, shock rings and 26 x 32.5 cell Blender mushroom
    // drawn above terrain, crater, buildings, troops and fog (visibleRect is in world PIXELS).
    V710HelionovaHBombRenderer.instance.renderHighAltitudeVfx(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRectPx: visibleRect,
      localTeam: localTeam,
      revealAllFog: revealAllFog,
    );

    canvas.restore();

    // 9.8. v7.1.0: Screen-space distance-attenuated radial solar flash (no rectangles, no horizontal band).
    if (size.x > 0 && size.y > 0 && cellSize > 0.0) {
      V710HelionovaHBombRenderer.instance.renderScreenFlash(
        canvas,
        viewportSize: Size(size.x, size.y),
        camCenterWx: (cameraOriginPx.dx + size.x * 0.5) / cellSize,
        camCenterWy: (cameraOriginPx.dy + size.y * 0.5) / cellSize,
      );
    }

    // 10. Screen-Space Selection Box (LMB & Light-Blue RMB Marquee)
    if (dragSelectStartScreen != null && dragSelectCurrentScreen != null) {
      final box =
          Rect.fromPoints(dragSelectStartScreen!, dragSelectCurrentScreen!);
      canvas.drawRect(box, _dragBoxFill);
      canvas.drawRect(box, _dragBoxStroke);
    }

    if (rmbMarqueeStartScreen != null && rmbMarqueeCurrentScreen != null) {
      final rmbBox =
          Rect.fromPoints(rmbMarqueeStartScreen!, rmbMarqueeCurrentScreen!);
      canvas.drawRect(rmbBox, _rmbBoxFill);
      canvas.drawRect(rmbBox, _rmbBoxOuterGlow);
      canvas.drawRect(rmbBox, _rmbBoxStroke);
      final len = math.min(
        8.0,
        math.min(rmbBox.width, rmbBox.height) * 0.25,
      );
      if (len >= 1.5) {
        // Top-left
        canvas.drawLine(
          rmbBox.topLeft,
          Offset(rmbBox.left + len, rmbBox.top),
          _rmbBoxCorner,
        );
        canvas.drawLine(
          rmbBox.topLeft,
          Offset(rmbBox.left, rmbBox.top + len),
          _rmbBoxCorner,
        );
        // Top-right
        canvas.drawLine(
          rmbBox.topRight,
          Offset(rmbBox.right - len, rmbBox.top),
          _rmbBoxCorner,
        );
        canvas.drawLine(
          rmbBox.topRight,
          Offset(rmbBox.right, rmbBox.top + len),
          _rmbBoxCorner,
        );
        // Bottom-left
        canvas.drawLine(
          rmbBox.bottomLeft,
          Offset(rmbBox.left + len, rmbBox.bottom),
          _rmbBoxCorner,
        );
        canvas.drawLine(
          rmbBox.bottomLeft,
          Offset(rmbBox.left, rmbBox.bottom - len),
          _rmbBoxCorner,
        );
        // Bottom-right
        canvas.drawLine(
          rmbBox.bottomRight,
          Offset(rmbBox.right - len, rmbBox.bottom),
          _rmbBoxCorner,
        );
        canvas.drawLine(
          rmbBox.bottomRight,
          Offset(rmbBox.right, rmbBox.bottom - len),
          _rmbBoxCorner,
        );
      }
    }

    // 10.5. v6.6.0: Discreet Fading RMB Empty-Start Sweep Selection Trail
    _renderRmbSweepRibbon(canvas);
  }

  bool _factionMountFlies(int teamId) {
    final f = simWorld.factionOfTeam(teamId);
    if (!f.isPlayable) return false;
    final mId = catalog.factionById(f).mountSpecId;
    return catalog.containsId(mId) && catalog.byId(mId).isFlying;
  }

  /// Strict total Painter's Algorithm comparator `(posYRaw, groundResourceLayer, slot)`:
  /// guarantees `res_terravein_node` (`isResource`) always renders underneath `str_crystal_*`
  /// at identical `(sx, sy)` even when entity slots are recycled out of spawn order.
  bool _comesAfterInPainterOrder(int slotA, int slotB) {
    final yA = simWorld.posYRaw[slotA];
    final yB = simWorld.posYRaw[slotB];
    if (yA != yB) return yA > yB;
    final layerA = catalog.byIndex(simWorld.specIndices[slotA]).isResource ? 0 : 1;
    final layerB = catalog.byIndex(simWorld.specIndices[slotB]).isResource ? 0 : 1;
    if (layerA != layerB) return layerA > layerB;
    return slotA > slotB;
  }

  void _refinePainterDepthOrder(Int32List slots, int count, int maxBucketLen) {
    if (count <= 1) return;
    final startGapIdx = maxBucketLen > 24 ? 0 : _ciuraGaps.length - 1;
    for (var gIdx = startGapIdx; gIdx < _ciuraGaps.length; gIdx++) {
      final gap = _ciuraGaps[gIdx];
      if (gap >= count) continue;
      for (var a = gap; a < count; a++) {
        final keySlot = slots[a];
        var b = a - gap;
        while (b >= 0 && _comesAfterInPainterOrder(slots[b], keySlot)) {
          slots[b + gap] = slots[b];
          b -= gap;
        }
        slots[b + gap] = keySlot;
      }
    }
  }

  void _ensureTerrainChunkGrid() {
    if (_cachedBackdropMapW == simWorld.mapWidth &&
        _cachedBackdropMapH == simWorld.mapHeight &&
        _groundChunks.isNotEmpty) {
      return;
    }
    _disposeTerrainChunks();
    _cachedBackdropMapW = simWorld.mapWidth;
    _cachedBackdropMapH = simWorld.mapHeight;
    _chunksX = (simWorld.mapWidth + terrainChunkCells - 1) ~/ terrainChunkCells;
    _chunksY = (simWorld.mapHeight + terrainChunkCells - 1) ~/ terrainChunkCells;
    final total = _chunksX * _chunksY;
    _groundChunks = List<ui.Picture?>.filled(total, null, growable: false);
    _veinChunks = List<ui.Picture?>.filled(total, null, growable: false);
    _groundLruPrev = Int32List(total)..fillRange(0, total, -1);
    _groundLruNext = Int32List(total)..fillRange(0, total, -1);
    _groundLruHead = -1;
    _groundLruTail = -1;
    _groundResidentCount = 0;
    _veinLruPrev = Int32List(total)..fillRange(0, total, -1);
    _veinLruNext = Int32List(total)..fillRange(0, total, -1);
    _veinLruHead = -1;
    _veinLruTail = -1;
    _veinResidentCount = 0;
  }

  /// `O(1)` Zero-GC doubly-linked LRU promotion for ground chunks.
  void _touchGroundChunkLru(int idx) {
    if (_groundLruHead == idx) return;
    final prev = _groundLruPrev[idx];
    final next = _groundLruNext[idx];
    if (prev >= 0) _groundLruNext[prev] = next;
    if (next >= 0) _groundLruPrev[next] = prev;
    if (_groundLruTail == idx) _groundLruTail = prev;

    _groundLruPrev[idx] = -1;
    _groundLruNext[idx] = _groundLruHead;
    if (_groundLruHead >= 0) _groundLruPrev[_groundLruHead] = idx;
    _groundLruHead = idx;
    if (_groundLruTail < 0) _groundLruTail = idx;
  }

  /// `O(1)` Zero-GC insertion + tail eviction preserving `<= maxResidentTerrainChunks` (28).
  void _insertGroundChunkLru(int idx, ui.Picture pic) {
    if (_groundResidentCount >= maxResidentTerrainChunks && _groundLruTail >= 0) {
      final evict = _groundLruTail;
      final prev = _groundLruPrev[evict];
      if (prev >= 0) {
        _groundLruNext[prev] = -1;
      } else {
        _groundLruHead = -1;
      }
      _groundLruTail = prev;
      _groundLruPrev[evict] = -1;
      _groundLruNext[evict] = -1;
      _groundChunks[evict]?.dispose();
      _groundChunks[evict] = null;
      _groundResidentCount--;
      _groundEvictionCount++;
    }
    _groundChunks[idx] = pic;
    _groundResidentCount++;
    _groundLruPrev[idx] = -1;
    _groundLruNext[idx] = _groundLruHead;
    if (_groundLruHead >= 0) _groundLruPrev[_groundLruHead] = idx;
    _groundLruHead = idx;
    if (_groundLruTail < 0) _groundLruTail = idx;
  }

  void _touchVeinChunkLru(int idx) {
    if (_veinLruHead == idx) return;
    final prev = _veinLruPrev[idx];
    final next = _veinLruNext[idx];
    if (prev >= 0) _veinLruNext[prev] = next;
    if (next >= 0) _veinLruPrev[next] = prev;
    if (_veinLruTail == idx) _veinLruTail = prev;

    _veinLruPrev[idx] = -1;
    _veinLruNext[idx] = _veinLruHead;
    if (_veinLruHead >= 0) _veinLruPrev[_veinLruHead] = idx;
    _veinLruHead = idx;
    if (_veinLruTail < 0) _veinLruTail = idx;
  }

  void _insertVeinChunkLru(int idx, ui.Picture pic) {
    if (_veinResidentCount >= maxResidentTerrainChunks && _veinLruTail >= 0) {
      final evict = _veinLruTail;
      final prev = _veinLruPrev[evict];
      if (prev >= 0) {
        _veinLruNext[prev] = -1;
      } else {
        _veinLruHead = -1;
      }
      _veinLruTail = prev;
      _veinLruPrev[evict] = -1;
      _veinLruNext[evict] = -1;
      _veinChunks[evict]?.dispose();
      _veinChunks[evict] = null;
      _veinResidentCount--;
    }
    _veinChunks[idx] = pic;
    _veinResidentCount++;
    _veinLruPrev[idx] = -1;
    _veinLruNext[idx] = _veinLruHead;
    if (_veinLruHead >= 0) _veinLruPrev[_veinLruHead] = idx;
    _veinLruHead = idx;
    if (_veinLruTail < 0) _veinLruTail = idx;
  }

  ui.Picture _getOrRecordGroundChunk(int chunkX, int chunkY) {
    final idx = chunkY * _chunksX + chunkX;
    final existing = _groundChunks[idx];
    if (existing != null) {
      _touchGroundChunkLru(idx);
      return existing;
    }

    const refCell = _refBackdropCellSize;
    final x0Cell = chunkX * terrainChunkCells;
    final y0Cell = chunkY * terrainChunkCells;
    final x1Cell = math.min(simWorld.mapWidth, x0Cell + terrainChunkCells);
    final y1Cell = math.min(simWorld.mapHeight, y0Cell + terrainChunkCells);
    final chunkW = (x1Cell - x0Cell) * refCell;
    final chunkH = (y1Cell - y0Cell) * refCell;
    final localRect = Rect.fromLTWH(0, 0, chunkW, chunkH);
    final worldLeft = x0Cell * refCell;
    final worldTop = y0Cell * refCell;

    final gRec = ui.PictureRecorder();
    final gCanvas = Canvas(gRec, localRect);
    gCanvas.clipRect(localRect);
    gCanvas.save();
    gCanvas.translate(-worldLeft, -worldTop);

    BiomeTerrainRenderer.instance.bakeTerrainChunkPbr(
      gCanvas,
      mapW: simWorld.mapWidth,
      mapH: simWorld.mapHeight,
      x0Cell: x0Cell,
      y0Cell: y0Cell,
      x1Cell: x1Cell,
      y1Cell: y1Cell,
      refCell: refCell,
    );

    gCanvas.restore();
    final pic = gRec.endRecording();
    _insertGroundChunkLru(idx, pic);
    return pic;
  }

  /// Amortized `O(1)` background pre-warmer: records at most 1 uncached adjacent chunk
  /// per idle frame around the active viewport so rapid minimap jumps stay 100% stutter-free!
  void _prewarmOneAdjacentChunk() {
    _ensureTerrainChunkGrid();
    if (_chunksX <= 0 || _chunksY <= 0) return;
    final chunkPx = terrainChunkCells * cellSize;
    final minCx = ((cameraOriginPx.dx - chunkPx) / chunkPx).floor().clamp(0, _chunksX - 1);
    final maxCx = ((cameraOriginPx.dx + size.x + chunkPx) / chunkPx).floor().clamp(0, _chunksX - 1);
    final minCy = ((cameraOriginPx.dy - chunkPx) / chunkPx).floor().clamp(0, _chunksY - 1);
    final maxCy = ((cameraOriginPx.dy + size.y + chunkPx) / chunkPx).floor().clamp(0, _chunksY - 1);
    for (var cy = minCy; cy <= maxCy; cy++) {
      for (var cx = minCx; cx <= maxCx; cx++) {
        final idx = cy * _chunksX + cx;
        if (_groundChunks[idx] == null) {
          _getOrRecordGroundChunk(cx, cy);
          return;
        }
      }
    }
  }

  ui.Picture _getOrRecordVeinChunk(int chunkX, int chunkY) {
    final idx = chunkY * _chunksX + chunkX;
    final existing = _veinChunks[idx];
    if (existing != null) {
      _touchVeinChunkLru(idx);
      return existing;
    }

    const refCell = _refBackdropCellSize;
    final x0Cell = chunkX * terrainChunkCells;
    final y0Cell = chunkY * terrainChunkCells;
    final x1Cell = math.min(simWorld.mapWidth, x0Cell + terrainChunkCells);
    final y1Cell = math.min(simWorld.mapHeight, y0Cell + terrainChunkCells);
    final chunkW = (x1Cell - x0Cell) * refCell;
    final chunkH = (y1Cell - y0Cell) * refCell;
    final worldLeft = x0Cell * refCell;
    final worldTop = y0Cell * refCell;
    final localRect = Rect.fromLTWH(0, 0, chunkW, chunkH);
    final paddedWorld = Rect.fromLTWH(worldLeft, worldTop, chunkW, chunkH)
        .inflate(refCell * 3.0);

    final sxScale = simWorld.mapWidth / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = simWorld.mapHeight / Earth3021MapLayout.continentalHeight.toDouble();

    final vRec = ui.PictureRecorder();
    final vCanvas = Canvas(vRec, localRect);
    vCanvas.clipRect(localRect);
    vCanvas.save();
    vCanvas.translate(-worldLeft, -worldTop);

    // Organic translucent sub-crustal bioluminescence (ZERO dark grey/black trench lines cutting the terrain!)
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (var segIdx = 0;
        segIdx < Earth3021MapLayout.veinSegments.length;
        segIdx++) {
      final seg = Earth3021MapLayout.veinSegments[segIdx];
      final pts = seg.waypoints;
      if (pts.length < 2) continue;
      final (Color haloColor, Color veinColor) = switch (seg.channel) {
        VeinCurrentChannel.cyanNoosphere => (
          const Color(0x1800E5FF),
          const Color(0x2E00E5FF),
        ),
        VeinCurrentChannel.emeraldBiogenesis => (
          const Color(0x1810B981),
          const Color(0x2E10B981),
        ),
        VeinCurrentChannel.solarMatter => (
          const Color(0x18FACC15),
          const Color(0x2EFACC15),
        ),
      };
      haloPaint.color = haloColor;
      glowPaint.color = veinColor;

      for (var i = 0; i < pts.length - 1; i++) {
        final x0 = pts[i].$1 * sxScale * refCell;
        final y0 = pts[i].$2 * syScale * refCell;
        final x1 = pts[i + 1].$1 * sxScale * refCell;
        final y1 = pts[i + 1].$2 * syScale * refCell;
        final segRect = Rect.fromLTRB(
          math.min(x0, x1),
          math.min(y0, y1),
          math.max(x0, x1),
          math.max(y0, y1),
        );
        if (!paddedWorld.overlaps(segRect)) continue;

        vCanvas.drawLine(Offset(x0, y0), Offset(x1, y1), haloPaint);
        vCanvas.drawLine(Offset(x0, y0), Offset(x1, y1), glowPaint);
      }
    }

    vCanvas.restore();
    final pic = vRec.endRecording();
    _insertVeinChunkLru(idx, pic);
    return pic;
  }

  void _drawVisibleChunks(
    Canvas canvas, {
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    required bool isVeinLayer,
  }) {
    _ensureTerrainChunkGrid();
    final chunkPx = terrainChunkCells * cellSize;
    final minChunkX = (cullLeft / chunkPx).floor().clamp(0, _chunksX - 1);
    final maxChunkX = (cullRight / chunkPx).floor().clamp(0, _chunksX - 1);
    final minChunkY = (cullTop / chunkPx).floor().clamp(0, _chunksY - 1);
    final maxChunkY = (cullBottom / chunkPx).floor().clamp(0, _chunksY - 1);
    final scale = cellSize / _refBackdropCellSize;

    for (var cy = minChunkY; cy <= maxChunkY; cy++) {
      for (var cx = minChunkX; cx <= maxChunkX; cx++) {
        final pic = isVeinLayer
            ? _getOrRecordVeinChunk(cx, cy)
            : _getOrRecordGroundChunk(cx, cy);
        canvas.save();
        canvas.translate(cx * chunkPx, cy * chunkPx);
        if ((scale - 1.0).abs() > 1e-4) {
          canvas.scale(scale, scale);
        }
        canvas.drawPicture(pic);
        canvas.restore();
      }
    }
  }

  static final Path _grassPathSun = Path();

  void _renderEarth3021Ground(
    Canvas canvas,
    double mapW,
    double mapH,
    double cullLeft,
    double cullRight,
    double cullTop,
    double cullBottom,
  ) {
    _drawVisibleChunks(
      canvas,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      isVeinLayer: false,
    );

    // Module 5: Real-Time GPU Fragment Shader Hyper-Realistic Water (`shaders/living_water_3021.frag`)
    WaterShaderRenderer.instance.renderWaterBodies(
      canvas,
      mapW: simWorld.mapWidth,
      mapH: simWorld.mapHeight,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      visualTime: _visualTime,
      windDirX: windField.prevailingDirX,
    );

    // 5 Symmetric 3D Segmented Steel-Photon Bridges across the Hydro-Canyon (frustum-culled!)
    final sxScale =
        simWorld.mapWidth / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale =
        simWorld.mapHeight / Earth3021MapLayout.continentalHeight.toDouble();
    for (final bCenter in Earth3021MapLayout.hydroBridgeCenters) {
      final isCentral = bCenter.$2 == Earth3021MapLayout.corNexusY;
      final bx = bCenter.$1 * sxScale * cellSize;
      final by = bCenter.$2 * syScale * cellSize;
      final bw = (isCentral ? 24.0 : 19.5) * math.max(0.55, sxScale) * cellSize;
      final bh = (isCentral ? 12.0 : 8.6) * math.max(0.55, syScale) * cellSize;
      if (bx + bw * 0.7 < cullLeft ||
          bx - bw * 0.7 > cullRight ||
          by + bh * 0.8 < cullTop ||
          by - bh * 0.8 > cullBottom) {
        continue;
      }
      Structures3DModels.renderBridge3D(
        canvas,
        cx: bx,
        cy: by,
        widthPx: bw,
        heightPx: bh,
        visualTime: _visualTime,
      );
    }

    // Module 7: Batched Zero-GC `Canvas.drawAtlas` Multi-Layer HD Organic Grass Tufts + Wind Sway!
    if (BiomeTerrainRenderer.instance.grassAtlasImage != null) {
      BiomeTerrainRenderer.instance.renderLivingGrassOverlay(
        canvas,
        mapW: simWorld.mapWidth,
        mapH: simWorld.mapHeight,
        cellSize: cellSize,
        cameraOriginPx: cameraOriginPx,
        viewportPx: Size(size.x, size.y),
        visualTime: _visualTime,
        windField: windField,
      );
    } else {
      // Headless fallback procedural grass blades when biome atlas is not loaded
      final minCx =
          (cameraOriginPx.dx / cellSize).floor().clamp(1, simWorld.mapWidth - 2);
      final maxCx = ((cameraOriginPx.dx + size.x) / cellSize)
          .ceil()
          .clamp(1, simWorld.mapWidth - 2);
      final minCy =
          (cameraOriginPx.dy / cellSize).floor().clamp(1, simWorld.mapHeight - 2);
      final maxCy = ((cameraOriginPx.dy + size.y) / cellSize)
          .ceil()
          .clamp(1, simWorld.mapHeight - 2);
      final h = cellSize * 0.28;
      final hB = h * 0.88;
      final hSun = h * 0.72;
      Iso3D.scratchPath.reset();
      Iso3D.scratchPathB.reset();
      _grassPathSun.reset();
      final grassCanyonMinX = (238.0 * sxScale).floor();
      final grassCanyonMaxX = (274.0 * sxScale).ceil();
      for (var cy = minCy; cy <= maxCy; cy += 3) {
        for (var cx = minCx; cx <= maxCx; cx += 3) {
          if (cx >= grassCanyonMinX && cx <= grassCanyonMaxX) continue;
          final hash = ((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF;
          if (hash % 4 == 0) continue;
          final gx = (cx + ((hash & 0xFF) / 255.0 - 0.5) * 1.25) * cellSize;
          final gy = (cy + (((hash >> 8) & 0xFF) / 255.0 - 0.5) * 1.25) * cellSize;
          final sway = windField.sampleSwayPxAtCell(cx, cy);
          Iso3D.scratchPath
            ..moveTo(gx, gy)
            ..quadraticBezierTo(gx - 2.4 + sway * 0.45, gy - h * 0.55, gx - 3.6 + sway, gy - h);
          Iso3D.scratchPathB
            ..moveTo(gx + 1.4, gy + 0.5)
            ..quadraticBezierTo(gx + 1.8 + sway * 0.5, gy - hB * 0.58, gx + 1.2 + sway * 1.1, gy - hB);
          _grassPathSun
            ..moveTo(gx + 3.0, gy + 0.8)
            ..quadraticBezierTo(gx + 4.4 + sway * 0.45, gy - hSun * 0.55, gx + 5.2 + sway * 0.9, gy - hSun);
        }
      }
      canvas.drawPath(Iso3D.scratchPath, _grassPaintA);
      canvas.drawPath(Iso3D.scratchPathB, _grassPaintB);
      canvas.drawPath(_grassPathSun, _grassPaintSun);
    }

    // Subtle real-time drifting atmospheric cloud shadows (`O(1)`!)
    BiomeTerrainRenderer.instance.renderCloudShadowsOverlay(
      canvas,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      cellSize: cellSize,
      visualTime: _visualTime,
    );

    canvas.drawRect(Rect.fromLTWH(0, 0, mapW, mapH), _borderPaint);
  }

  /// Renders organic Blender 3D rocky geological fissures (`terrainBlocked == 0`) replacing painted vein lines.
  void _renderTerraVeins(
    Canvas canvas,
    double mapW,
    double mapH,
    double cullLeft,
    double cullRight,
    double cullTop,
    double cullBottom,
  ) {
    V640BlenderWorldRenderer.instance.renderVisibleFissures(
      canvas,
      world: simWorld,
      cellSize: cellSize,
      visibleWorldRect: Rect.fromLTRB(cullLeft, cullTop, cullRight, cullBottom),
    );
  }

  /// Effective structure tactical range in milli-cells (`O(1)`), tracking bimodal shifts (`15.5 <-> 3.2`).
  int effectiveStructureRangeMilliCells(int slot, GameObjectSpec spec) {
    if (slot >= 0 &&
        slot < SimulationWorld.maxEntities &&
        spec.isBimodalArtillery &&
        simWorld.weaponLockMode[slot] == 2 &&
        spec.closeDefenseRangeMilliCells > 0) {
      return spec.closeDefenseRangeMilliCells;
    }
    return spec.attackRangeMilliCells;
  }

  int _computeStructureSelectionSignature() {
    var sig = 0;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.active[s] == 0) continue;
      if (catalog.byIndex(simWorld.specIndices[s]).isStructure) {
        sig ^= ((id * 0x9E3779B1) & 0x7FFFFFFF);
      }
    }
    if (inspectedEnemyEntityId != null) {
      sig ^= (((inspectedEnemyEntityId! * 0x45D9F3B) ^ 0x10203040) & 0x7FFFFFFF);
    }
    if (pendingBuildSpecId != null) {
      sig ^= ((pendingBuildSpecId.hashCode ^ 0x2468ACE0) & 0x7FFFFFFF);
    }
    return sig;
  }

  ({GameObjectSpec spec, int gx, int gy, bool valid})?
      _resolveNonWallPlacementHoverState() {
    final specId = pendingBuildSpecId;
    final hover = buildHoverWorldCell;
    if (specId == null || hover == null || !catalog.containsId(specId)) {
      return null;
    }
    final spec = catalog.byId(specId);
    if (spec.isDefensiveWall) return null;
    var gx = hover.dx.round();
    var gy = hover.dy.round();
    final bool valid;
    if (spec.isEnergyCrystal) {
      final snap = simWorld.findSnapCrystalSocket(gx, gy, forTeam: localTeam);
      if (snap != null) {
        gx = snap.$1;
        gy = snap.$2;
        valid = simWorld.canPlaceStructure(specId, localTeam, gx, gy);
      } else {
        valid = false;
      }
    } else {
      valid = simWorld.canPlaceStructure(specId, localTeam, gx, gy);
    }
    return (spec: spec, gx: gx, gy: gy, valid: valid);
  }

  /// Renders terrain-hugging ultra-discreet continuous range decals, foundation contours,
  /// and rally-point hairlines strictly inside the Ground Decal layer (`Step 2.85`, below
  /// 3D buildings, Heroes, troops, tall stealth brushes, and Fog of War).
  void renderGroundStructureDecals(
    Canvas canvas, {
    required Rect visibleWorldRect,
  }) {
    rangeDecalRenderer.syncSelectionSignature(_computeStructureSelectionSignature());
    final fadeScale =
        0.35 + 0.65 * rangeDecalRenderer.currentSelectionFadeAlpha;
    final localFac = simWorld.factionOfTeam(localTeam);

    // 1. Allied selected structures (100% of catalog structures across all 6 Sovereigns)
    for (final id in selectedEntityIds) {
      final slot = simWorld.findSlotByEntityId(id);
      if (slot < 0 ||
          simWorld.active[slot] == 0 ||
          simWorld.teamIds[slot] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      if (!spec.isStructure) continue;
      final wx = Fix32.fromRaw(simWorld.posXRaw[slot]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[slot]).toDouble();
      final cx = wx * cellSize;
      final cy = wy * cellSize -
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final footRadPx =
          math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      rangeDecalRenderer.renderFoundationContour(
        canvas,
        ownerFaction: localFac,
        cx: cx,
        cy: cy,
        footprintRadiusPx: footRadPx,
        cellSize: cellSize,
        isEnemyOrInvalid: false,
        strokeAlpha: 0.18 * fadeScale,
      );
      if (simWorld.underConstruction[slot] == 0 &&
          spec.producesIds.isNotEmpty) {
        final rxCells = Fix32.fromRaw(simWorld.rallyXRaw[slot]).toDouble();
        final ryCells = Fix32.fromRaw(simWorld.rallyYRaw[slot]).toDouble();
        final rx = rxCells * cellSize;
        final ry = ryCells * cellSize -
            simWorld.terrainElevationAtWorld(rxCells, ryCells) * cellSize * 1.45;
        rangeDecalRenderer.renderRallyHairline(
          canvas,
          ownerFaction: localFac,
          startPxX: cx,
          startPxY: cy,
          endPxX: rx,
          endPxY: ry,
          cellSize: cellSize,
        );
      }

      final rangeMilli = effectiveStructureRangeMilliCells(slot, spec);
      if (rangeMilli > 0) {
        final targetCells = rangeMilli / 1000.0;
        final radiusCells = spec.isBimodalArtillery
            ? rangeDecalRenderer.resolveSmoothedRangeCells(
                slot: slot,
                entityId: id,
                targetRangeCells: targetCells,
              )
            : targetCells;
        final rPx = radiusCells * cellSize + 8.0;
        if (cx + rPx >= visibleWorldRect.left &&
            cx - rPx <= visibleWorldRect.right &&
            cy + rPx >= visibleWorldRect.top &&
            cy - rPx <= visibleWorldRect.bottom) {
          rangeDecalRenderer.renderRangeDecal(
            canvas,
            world: simWorld,
            viewerTeam: localTeam,
            revealAllFog: revealAllFog,
            ownerFaction: localFac,
            centerWorldX: wx,
            centerWorldY: wy,
            radiusCells: radiusCells,
            cellSize: cellSize,
            visualTime: _visualTime,
            isEnemyOrInvalid: false,
            opacityScale: fadeScale,
          );
        }
      }
    }

    // 2. Visible LMB-inspected enemy structure (read-only Coral-Crimson `#E66771`)
    final inspId = inspectedEnemyEntityId;
    if (inspId != null) {
      final slot = simWorld.findSlotByEntityId(inspId);
      if (slot >= 0 &&
          simWorld.active[slot] != 0 &&
          simWorld.teamIds[slot] != localTeam &&
          (revealAllFog || simWorld.isSlotVisibleToTeam(slot, localTeam))) {
        final spec = catalog.byIndex(simWorld.specIndices[slot]);
        if (spec.isStructure) {
          final wx = Fix32.fromRaw(simWorld.posXRaw[slot]).toDouble();
          final wy = Fix32.fromRaw(simWorld.posYRaw[slot]).toDouble();
          final cx = wx * cellSize;
          final cy = wy * cellSize -
              simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
          final footRadPx =
              math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
          rangeDecalRenderer.renderFoundationContour(
            canvas,
            ownerFaction: simWorld.factionOfTeam(simWorld.teamIds[slot]),
            cx: cx,
            cy: cy,
            footprintRadiusPx: footRadPx,
            cellSize: cellSize,
            isEnemyOrInvalid: true,
            strokeAlpha: 0.18 * fadeScale,
          );
          final rangeMilli = effectiveStructureRangeMilliCells(slot, spec);
          if (rangeMilli > 0) {
            final targetCells = rangeMilli / 1000.0;
            final radiusCells = spec.isBimodalArtillery
                ? rangeDecalRenderer.resolveSmoothedRangeCells(
                    slot: slot,
                    entityId: inspId,
                    targetRangeCells: targetCells,
                  )
                : targetCells;
            final rPx = radiusCells * cellSize + 8.0;
            if (cx + rPx >= visibleWorldRect.left &&
                cx - rPx <= visibleWorldRect.right &&
                cy + rPx >= visibleWorldRect.top &&
                cy - rPx <= visibleWorldRect.bottom) {
              rangeDecalRenderer.renderRangeDecal(
                canvas,
                world: simWorld,
                viewerTeam: localTeam,
                revealAllFog: revealAllFog,
                ownerFaction: simWorld.factionOfTeam(simWorld.teamIds[slot]),
                centerWorldX: wx,
                centerWorldY: wy,
                radiusCells: radiusCells,
                cellSize: cellSize,
                visualTime: _visualTime,
                isEnemyOrInvalid: true,
                opacityScale: fadeScale,
              );
            }
          }
        }
      }
    }

    // 3. Ultra-discreet passive combat perimeter pulse for unselected firing `bas_solar`
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var s = 0; s <= maxSlot; s++) {
      if (simWorld.active[s] == 0) continue;
      final eid = simWorld.entityIds[s];
      if (eid == inspId || selectedEntityIds.contains(eid)) continue;
      final combatAlpha =
          V650SolarCitadelRenderer.instance.combatRingAlphaForSlot(s, eid);
      if (combatAlpha <= 0.01) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.id != V650SolarCitadelRenderer.specId ||
          spec.attackRangeMilliCells <= 0) {
        continue;
      }
      final isEnemy = simWorld.teamIds[s] != localTeam;
      if (isEnemy &&
          !revealAllFog &&
          !simWorld.isSlotVisibleToTeam(s, localTeam)) {
        continue;
      }
      final wx = Fix32.fromRaw(simWorld.posXRaw[s]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[s]).toDouble();
      final radiusCells = spec.attackRangeMilliCells / 1000.0;
      rangeDecalRenderer.renderRangeDecal(
        canvas,
        world: simWorld,
        viewerTeam: localTeam,
        revealAllFog: revealAllFog,
        ownerFaction: simWorld.factionOfTeam(simWorld.teamIds[s]),
        centerWorldX: wx,
        centerWorldY: wy,
        radiusCells: radiusCells,
        cellSize: cellSize,
        visualTime: _visualTime,
        isEnemyOrInvalid: isEnemy,
        coreAlphaOverride: 0.08 * combatAlpha,
      );
    }

    // 4. Real-time terrain-hugging preview decal for non-wall structure placement
    final preview = _resolveNonWallPlacementHoverState();
    if (preview != null) {
      final wx = preview.gx.toDouble();
      final wy = preview.gy.toDouble();
      final cx = wx * cellSize;
      final cy = wy * cellSize -
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final footRadPx = math.max(
        cellSize * 1.18,
        (preview.spec.collisionRadiusMilliCells / 1000.0) * cellSize,
      );
      rangeDecalRenderer.renderFoundationContour(
        canvas,
        ownerFaction: localFac,
        cx: cx,
        cy: cy,
        footprintRadiusPx: footRadPx,
        cellSize: cellSize,
        isEnemyOrInvalid: !preview.valid,
        strokeAlpha: preview.valid ? 0.24 : 0.30,
        fillAlpha: 0.06,
      );
      if (preview.spec.attackRangeMilliCells > 0) {
        rangeDecalRenderer.renderRangeDecal(
          canvas,
          world: simWorld,
          viewerTeam: localTeam,
          revealAllFog: revealAllFog,
          ownerFaction: localFac,
          centerWorldX: wx,
          centerWorldY: wy,
          radiusCells: preview.spec.attackRangeMilliCells / 1000.0,
          cellSize: cellSize,
          visualTime: _visualTime,
          isEnemyOrInvalid: !preview.valid,
          coreAlphaOverride: preview.valid ? 0.13 : 0.16,
        );
      }
    }
  }

  /// Renders frameless `[ ALCANCE: X.X ]` labels strictly above units/buildings and below Fog of War.
  void renderGroundStructureRangeLabels(
    Canvas canvas, {
    required Rect visibleWorldRect,
  }) {
    final fadeScale =
        0.35 + 0.65 * rangeDecalRenderer.currentSelectionFadeAlpha;
    final localFac = simWorld.factionOfTeam(localTeam);

    for (final id in selectedEntityIds) {
      final slot = simWorld.findSlotByEntityId(id);
      if (slot < 0 ||
          simWorld.active[slot] == 0 ||
          simWorld.teamIds[slot] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      if (!spec.isStructure) continue;
      final rangeMilli = effectiveStructureRangeMilliCells(slot, spec);
      if (rangeMilli <= 0) continue;
      final targetCells = rangeMilli / 1000.0;
      final radiusCells = spec.isBimodalArtillery
          ? rangeDecalRenderer.resolveSmoothedRangeCells(
              slot: slot,
              entityId: id,
              targetRangeCells: targetCells,
            )
          : targetCells;
      rangeDecalRenderer.renderRangeLabel(
        canvas,
        world: simWorld,
        viewerTeam: localTeam,
        revealAllFog: revealAllFog,
        ownerFaction: localFac,
        centerWorldX: Fix32.fromRaw(simWorld.posXRaw[slot]).toDouble(),
        centerWorldY: Fix32.fromRaw(simWorld.posYRaw[slot]).toDouble(),
        radiusCells: radiusCells,
        cellSize: cellSize,
        visibleWorldRect: visibleWorldRect,
        isEnemyOrInvalid: false,
        opacityScale: fadeScale,
      );
    }

    final inspId = inspectedEnemyEntityId;
    if (inspId != null) {
      final slot = simWorld.findSlotByEntityId(inspId);
      if (slot >= 0 &&
          simWorld.active[slot] != 0 &&
          simWorld.teamIds[slot] != localTeam &&
          (revealAllFog || simWorld.isSlotVisibleToTeam(slot, localTeam))) {
        final spec = catalog.byIndex(simWorld.specIndices[slot]);
        if (spec.isStructure) {
          final rangeMilli = effectiveStructureRangeMilliCells(slot, spec);
          if (rangeMilli > 0) {
            final targetCells = rangeMilli / 1000.0;
            final radiusCells = spec.isBimodalArtillery
                ? rangeDecalRenderer.resolveSmoothedRangeCells(
                    slot: slot,
                    entityId: inspId,
                    targetRangeCells: targetCells,
                  )
                : targetCells;
            rangeDecalRenderer.renderRangeLabel(
              canvas,
              world: simWorld,
              viewerTeam: localTeam,
              revealAllFog: revealAllFog,
              ownerFaction: simWorld.factionOfTeam(simWorld.teamIds[slot]),
              centerWorldX: Fix32.fromRaw(simWorld.posXRaw[slot]).toDouble(),
              centerWorldY: Fix32.fromRaw(simWorld.posYRaw[slot]).toDouble(),
              radiusCells: radiusCells,
              cellSize: cellSize,
              visibleWorldRect: visibleWorldRect,
              isEnemyOrInvalid: true,
              opacityScale: fadeScale,
            );
          }
        }
      }
    }

    final preview = _resolveNonWallPlacementHoverState();
    if (preview != null && preview.spec.attackRangeMilliCells > 0) {
      rangeDecalRenderer.renderRangeLabel(
        canvas,
        world: simWorld,
        viewerTeam: localTeam,
        revealAllFog: revealAllFog,
        ownerFaction: localFac,
        centerWorldX: preview.gx.toDouble(),
        centerWorldY: preview.gy.toDouble(),
        radiusCells: preview.spec.attackRangeMilliCells / 1000.0,
        cellSize: cellSize,
        visibleWorldRect: visibleWorldRect,
        isEnemyOrInvalid: !preview.valid,
        opacityScale: 1.0,
      );
    }
  }

  void _renderRmbSweepRibbon(Canvas canvas) {
    if (!_rmbSweepActive || _rmbSweepTrailCount < 2) return;
    final coreCol =
        TacticalRangeDecalRenderer.allyCoreColor(simWorld.factionOfTeam(localTeam));
    final count = _rmbSweepTrailCount;
    final oldestIdx =
        (_rmbSweepTrailHead - count + _rmbSweepTrailCap) % _rmbSweepTrailCap;
    for (var k = 0; k < count - 1; k++) {
      final i0 = (oldestIdx + k) % _rmbSweepTrailCap;
      final i1 = (oldestIdx + k + 1) % _rmbSweepTrailCap;
      final t = (k + 1) / (count - 1);
      _rmbSweepTrailPaint.color = Iso3D.withAlpha(coreCol, 0.22 * t);
      canvas.drawLine(
        Offset(_rmbSweepTrailX[i0], _rmbSweepTrailY[i0]),
        Offset(_rmbSweepTrailX[i1], _rmbSweepTrailY[i1]),
        _rmbSweepTrailPaint,
      );
    }
  }

  void _renderPlacementPreview(Canvas canvas) {
    final specId = pendingBuildSpecId;
    if (specId == null) return;
    final placingCrystal =
        catalog.containsId(specId) && catalog.byId(specId).isEnergyCrystal;

    // Highlight explored/visible free Crystal Sockets with 3D holographic isometric docking reticles
    // (NEVER render bright circles inside pitch-dark fogUnexplored!)
    if (placingCrystal) {
      final viewW = hasLayout && size.x > 0 ? size.x : 1920.0;
      final viewH = hasLayout && size.y > 0 ? size.y : 1080.0;
      final visScreenRect = Rect.fromLTWH(16.0, 16.0, viewW - 32.0, viewH - 32.0);
      final pulse = 0.5 + 0.5 * math.sin(_visualTime * 5.2);
      var visibleFreeCount = 0;
      double nearestOffX = 0.0;
      double nearestOffY = 0.0;
      double nearestDistSq = double.infinity;

      for (final sock in Earth3021MapLayout.crystalSockets) {
        final sx = sock.$1;
        final sy = sock.$2;
        if (sx >= simWorld.mapWidth - 1 || sy >= simWorld.mapHeight - 1) {
          continue;
        }
        if (simWorld.findSnapCrystalSocket(sx, sy, maxDistMilli: 500) == null) {
          continue;
        }
        if (!revealAllFog &&
            simWorld.cellFogState(localTeam, sx, sy) ==
                SimulationWorld.fogUnexplored) {
          continue;
        }

        final wx = sx.toDouble();
        final wy = sy.toDouble();
        final elevLift =
            simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
        final px = wx * cellSize;
        final py = wy * cellSize - elevLift;
        final scPt = Offset(
          px - cameraOriginPx.dx,
          py - cameraOriginPx.dy,
        );

        if (visScreenRect.contains(scPt)) {
          visibleFreeCount++;
          final outerW = cellSize * (2.65 + pulse * 0.25);
          final outerRect = Rect.fromCenter(
            center: Offset(px, py),
            width: outerW,
            height: outerW * Iso3D.tiltY,
          );
          Iso3D.fillOval(
            canvas,
            outerRect,
            Iso3D.withAlpha(const Color(0xFF10B981), 0.14 + pulse * 0.12),
          );
          Iso3D.strokeOval(
            canvas,
            outerRect,
            Iso3D.withAlpha(const Color(0xFFFACC15), 0.55 + pulse * 0.30),
            1.7,
          );
          // Rotating 4 segmented holographic docking arcs
          final arcBase = _visualTime * 1.45;
          for (var a = 0; a < 4; a++) {
            Iso3D.strokeArc(
              canvas,
              outerRect.deflate(outerW * 0.12),
              arcBase + a * (math.pi * 0.5),
              math.pi * 0.26,
              const Color(0xDD00E5FF),
              2.2,
            );
          }
          // 4 crisp corner snap brackets around socket center
          final bRad = cellSize * 0.85;
          final bLen = cellSize * 0.28;
          for (final dir in const <(double, double)>[
            (-1.0, -1.0),
            (1.0, -1.0),
            (-1.0, 1.0),
            (1.0, 1.0),
          ]) {
            final bx = px + dir.$1 * bRad;
            final by = py + dir.$2 * bRad * Iso3D.tiltY;
            Iso3D.drawLineRound(
              canvas,
              Offset(bx, by),
              Offset(bx - dir.$1 * bLen, by),
              const Color(0xFFFDE047),
              2.0,
            );
            Iso3D.drawLineRound(
              canvas,
              Offset(bx, by),
              Offset(bx, by - dir.$2 * bLen * Iso3D.tiltY),
              const Color(0xFFFDE047),
              2.0,
            );
          }
        } else {
          final dx = scPt.dx - viewW * 0.5;
          final dy = scPt.dy - viewH * 0.5;
          final dSq = dx * dx + dy * dy;
          if (dSq < nearestDistSq) {
            nearestDistSq = dSq;
            nearestOffX = px;
            nearestOffY = py;
          }
        }
      }

      // If no explored free socket sits inside viewport, draw sleek edge direction chevron
      if (visibleFreeCount == 0 && nearestDistSq < double.infinity) {
        final centerWorldX = cameraOriginPx.dx + viewW * 0.5;
        final centerWorldY = cameraOriginPx.dy + viewH * 0.5;
        final ang = math.atan2(
          nearestOffY - centerWorldY,
          nearestOffX - centerWorldX,
        );
        final marginX = viewW * 0.5 - 46.0;
        final marginY = viewH * 0.5 - 64.0;
        final cosA = math.cos(ang);
        final sinA = math.sin(ang);
        final tX = cosA.abs() > 1e-4 ? (marginX / cosA.abs()) : 1e6;
        final tY = sinA.abs() > 1e-4 ? (marginY / sinA.abs()) : 1e6;
        final tMin = math.min(tX, tY);
        final edgePx = Offset(
          centerWorldX + cosA * tMin,
          centerWorldY + sinA * tMin,
        );
        canvas.save();
        canvas.translate(edgePx.dx, edgePx.dy);
        canvas.rotate(ang);
        Iso3D.fillCircle(
          canvas,
          Offset.zero,
          13.5,
          const Color(0xCC061220),
        );
        Iso3D.strokeCircle(
          canvas,
          Offset.zero,
          13.5,
          const Color(0xFFFACC15),
          1.8,
        );
        Iso3D.scratchPath
          ..reset()
          ..moveTo(7.5, 0.0)
          ..lineTo(-4.5, -5.8)
          ..lineTo(-2.0, 0.0)
          ..lineTo(-4.5, 5.8)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF00E5FF));
        canvas.restore();
      }
    }

    if (buildHoverWorldCell == null && wallDragStartCellX == null) return;
    final gSpec = catalog.containsId(specId) ? catalog.byId(specId) : null;
    if (gSpec != null && gSpec.isDefensiveWall) {
      final hasDrag = wallDragStartCellX != null &&
          wallDragStartCellY != null &&
          wallDragEndCellX != null &&
          wallDragEndCellY != null;
      final lineCells = hasDrag
          ? computeWallLineCells(
              wallDragStartCellX!,
              wallDragStartCellY!,
              wallDragEndCellX!,
              wallDragEndCellY!,
            )
          : <(int, int)>[
              (buildHoverWorldCell!.dx.round(), buildHoverWorldCell!.dy.round()),
            ];
      final fac = simWorld.factionOfTeam(localTeam);
      final wallRadius = (gSpec.collisionRadiusMilliCells / 1000.0) * cellSize;
      var remMana = simWorld.teamMinerals[localTeam];
      for (var k = 0; k < lineCells.length; k++) {
        final (wx, wy) = lineCells[k];
        final canAffordSeg = remMana >= gSpec.manaCost;
        final segValid =
            canAffordSeg && simWorld.canPlaceStructure(specId, localTeam, wx, wy);
        if (segValid) remMana -= gSpec.manaCost;
        final segCol =
            segValid ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
        final elevLift =
            simWorld.terrainElevationAtWorld(wx.toDouble(), wy.toDouble()) *
                cellSize *
                1.45;
        final px = wx * cellSize;
        final py = wy * cellSize - elevLift;
        final tileRect = Rect.fromCenter(
          center: Offset(px, py),
          width: cellSize * 0.98,
          height: cellSize * 0.98,
        );
        Iso3D.scratchPath
          ..reset()
          ..addRect(tileRect);
        Iso3D.fillPath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(segCol, 0.24));
        Iso3D.strokePath(canvas, Iso3D.scratchPath, segCol, 1.8);
        var mask = simWorld.wallConnectMaskAtCellO1(localTeam, wx, wy);
        for (var j = 0; j < lineCells.length; j++) {
          if (j == k) continue;
          final dx = lineCells[j].$1 - wx;
          final dy = lineCells[j].$2 - wy;
          if (dx == 1 && dy == 0) mask |= 1;
          if (dx == -1 && dy == 0) mask |= 2;
          if (dx == 0 && dy == 1) mask |= 4;
          if (dx == 0 && dy == -1) mask |= 8;
          if (dx == 1 && dy == 1) mask |= 16;
          if (dx == -1 && dy == 1) mask |= 32;
          if (dx == 1 && dy == -1) mask |= 64;
          if (dx == -1 && dy == -1) mask |= 128;
        }
        SovereignWalls3DRenderer.renderWall3D(
          canvas,
          faction: fac,
          cx: px,
          cy: py,
          radius: wallRadius,
          primary: segCol,
          accent: Colors.white,
          visualTime: _visualTime,
          hpRatio: 1.0,
          connectMask: mask,
        );
      }
      return;
    }

    final preview = _resolveNonWallPlacementHoverState();
    if (preview == null) return;
    final gx = preview.gx;
    final gy = preview.gy;
    final valid = preview.valid;
    final ghostColor =
        valid ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
    final elevLift =
        simWorld.terrainElevationAtWorld(gx.toDouble(), gy.toDouble()) *
            cellSize *
            1.45;
    final gxPx = gx * cellSize;
    final gyPx = gy * cellSize - elevLift;
    canvas.saveLayer(
      Rect.fromCenter(
        center: Offset(gxPx, gyPx - cellSize),
        width: cellSize * 6.5,
        height: cellSize * 6.5,
      ),
      _ghostLayerPaint,
    );
    Structures3DModels.renderFactionStructure3D(
      canvas,
      spec: preview.spec,
      faction: simWorld.factionOfTeam(localTeam),
      cx: gxPx,
      cy: gyPx,
      radius: (preview.spec.collisionRadiusMilliCells / 1000.0) * cellSize,
      turretYaw: math.pi * 0.25,
      primary: valid ? ghostColor : const Color(0xFFFF3D71),
      accent: Colors.white,
      visualTime: _visualTime,
    );
    canvas.restore();
  }

  /// Renders a crisp flashing Lightning Bolt (`⚡`) above every active combat alert on the map.
  void _renderCombatLightningBolts(Canvas canvas) {
    if (combatAlerts.isEmpty) return;
    final flashOn = ((_visualTime * 11.0).floor()).isEven;

    for (final alert in combatAlerts) {
      final px = alert.worldCell.dx * cellSize;
      final py = alert.worldCell.dy * cellSize - (alert.isBase ? 26.0 : 18.0);
      final scale = alert.isBase ? 1.28 : 0.95;

      // Pulsing danger halo
      Iso3D.fillCircle(
        canvas,
        Offset(px, py),
        (alert.isBase ? 15.0 : 11.0) * (flashOn ? 1.15 : 0.85),
        Iso3D.withAlpha(
          alert.isBase ? const Color(0xFFFF3D71) : const Color(0xFFFACC15),
          flashOn ? 0.36 : 0.14,
        ),
      );

      if (!flashOn && alert.ttl < 2.2) continue;

      Iso3D.scratchPath
        ..reset()
        ..moveTo(px + 2.5 * scale, py - 9.5 * scale)
        ..lineTo(px - 4.5 * scale, py + 0.5 * scale)
        ..lineTo(px + 0.5 * scale, py + 0.5 * scale)
        ..lineTo(px - 2.5 * scale, py + 9.5 * scale)
        ..lineTo(px + 5.0 * scale, py - 1.0 * scale)
        ..lineTo(px + 0.2 * scale, py - 1.0 * scale)
        ..close();

      Iso3D.strokePath(
        canvas,
        Iso3D.scratchPath,
        const Color(0xFF991B1B),
        2.6,
      );
      Iso3D.fillPath(
        canvas,
        Iso3D.scratchPath,
        alert.isBase ? const Color(0xFFFFE4E6) : const Color(0xFFFDE047),
      );
    }
  }

  void _renderProjectiles(
    Canvas canvas,
    double cullLeft,
    double cullRight,
    double cullTop,
    double cullBottom,
  ) {
    final maxProj = simWorld.projHighWaterSlot;
    for (var p = 0; p <= maxProj; p++) {
      if (simWorld.projActive[p] == 0) continue;
      final wx = Fix32.fromRaw(simWorld.projXRaw[p]).toDouble();
      final wy = Fix32.fromRaw(simWorld.projYRaw[p]).toDouble();
      if (!revealAllFog &&
          simWorld.cellFogState(localTeam, wx.floor(), wy.floor()) !=
              SimulationWorld.fogVisible) {
        continue;
      }
      final sxCells = Fix32.fromRaw(simWorld.projStartXRaw[p]).toDouble();
      final syCells = Fix32.fromRaw(simWorld.projStartYRaw[p]).toDouble();
      final startTerrainLift =
          simWorld.terrainElevationAtWorld(sxCells, syCells) * cellSize * 1.45;
      final curTerrainLift =
          simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final sx = sxCells * cellSize;
      final syBase = syCells * cellSize - startTerrainLift;
      final px = wx * cellSize;
      final pyBase = wy * cellSize - curTerrainLift;
      if (math.max(sx, px) < cullLeft ||
          math.min(sx, px) > cullRight ||
          math.max(syBase, pyBase) < cullTop ||
          math.min(syBase, pyBase) > cullBottom) {
        continue;
      }

      // Elevate projectile origin & impact endpoints to true 3D air altitude!
      final startLift = simWorld.projFromAir[p] != 0
          ? Iso3D.airUnitBaseAltitude * Iso3D.zScale
          : 0.0;
      var targetLift = 0.0;
      final tSlot = simWorld.findSlotByEntityId(simWorld.projTargetEntityId[p]);
      if (tSlot >= 0) {
        final tSpec = catalog.byIndex(simWorld.specIndices[tSlot]);
        targetLift = _entityVisualLiftPx(tSlot, tSpec);
      }
      final total = math.max(1, simWorld.projTotalTicks[p]);
      final progress =
          ((total - simWorld.projTicksLeft[p]) / total).clamp(0.0, 1.0);
      final curLift = startLift + (targetLift - startLift) * progress;

      final pSpec = catalog.byIndex(simWorld.projSpecIndex[p]);
      final attackerSpecIdx = simWorld.projAttackerSpecIndex[p];
      final attackerSpecId = attackerSpecIdx >= 0
          ? catalog.byIndex(attackerSpecIdx).id
          : null;
      final isUlt = pSpec.id.startsWith('prj_ult_');
      final isSplash = simWorld.projSplashMilli[p] > 0;
      final fac = simWorld.factionOfTeam(simWorld.projTeam[p]);
      final catIdx = simWorld.projCategory[p];
      final attackerCat = (catIdx >= 0 && catIdx < ObjectCategory.values.length)
          ? ObjectCategory.values[catIdx]
          : ObjectCategory.monster;

      Vfx3DModels.renderProjectile3D(
        canvas,
        faction: fac,
        isUltimate: isUlt,
        isSplash: isSplash,
        startPx: Offset(sx, syBase - startLift),
        currentPx: Offset(px, pyBase - curLift),
        primary: AppConfig.factionPrimaryColor(fac),
        accent: AppConfig.factionAccentColor(fac),
        attackerCategory: attackerCat,
        flightProgress: progress,
        attackerSpecId: attackerSpecId,
      );
    }
  }

  void _renderEntity(
    Canvas canvas,
    int i,
    GameObjectSpec spec, {
    required bool isAir,
  }) {
    final subTickAlpha =
        _isPaused ? 1.0 : (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);
    final interpWx = spec.isMobile
        ? _interpolatedWorldX(i, subTickAlpha)
        : Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
    final interpWy = spec.isMobile
        ? _interpolatedWorldY(i, subTickAlpha)
        : Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
    final terrainLift =
        simWorld.terrainElevationAtWorld(interpWx, interpWy) * cellSize * 1.45;
    final px = interpWx * cellSize;
    final py = interpWy * cellSize - terrainLift;
    final radius =
        math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
    final id = simWorld.entityIds[i];
    final team = simWorld.teamIds[i];
    final isSelected = selectedEntityIds.contains(id);

    final worldX = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
    final worldY = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
    final windQ = windField.quantizedGustStateAtWorld(worldX, worldY);
    final hpRatio =
        (simWorld.hp[i] / math.max(1, simWorld.maxHp[i])).clamp(0.0, 1.0);

    if (spec.isObstacle || spec.isResource) {
      final pluggedFac = spec.id == 'res_terravein_node'
          ? simWorld.pluggedCrystalFactionAtSocket(
              worldX.round(),
              worldY.round(),
            )
          : null;
      Structures3DModels.renderNeutralObject3D(
        canvas,
        specId: spec.id,
        cx: px,
        cy: py,
        radius: radius,
        visualTime: _visualTime,
        hpRatio: hpRatio,
        windQ: windQ,
        pluggedFaction: pluggedFac,
        seedKey: (worldX.round() * 73856093) ^ (worldY.round() * 19349663),
      );
      if (spec.isDestructibleObstacle && simWorld.hp[i] < simWorld.maxHp[i]) {
        final barW = math.max(22.0, radius * 1.85);
        final barX = px - barW * 0.5;
        final barY = py - (radius * 1.38 + 8.0);
        canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 3.2), _hpBgPaint);
        canvas.drawRect(
          Rect.fromLTWH(barX, barY, barW * hpRatio, 3.2),
          _hpFillPaint,
        );
      }
      return;
    }

    final isGroundMountedHero =
        !isAir && spec.isCommander && simWorld.heroMounted[i] != 0;
    if (isSelected && !spec.isStructure) {
      // Discreet, thin, translucent isometric selection ring hugging the ground plane (`Z = 0`)
      final ringPad = isGroundMountedHero ? 5.2 : 3.8;
      final ringRect = Rect.fromCenter(
        center: Offset(px, py),
        width: (radius + ringPad) * 2.0,
        height: (radius + ringPad) * 2.0 * Iso3D.tiltY,
      );
      _selectRingPaint.strokeWidth = spec.isCommander ? 1.35 : 1.15;
      canvas.drawOval(ringRect, _selectRingInnerPaint);
      canvas.drawOval(ringRect, _selectRingPaint);
    }

    final faction = simWorld.factionOfTeam(team);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);

    final fx = Fix32.fromRaw(simWorld.facingXRaw[i]).toDouble();
    final fy = Fix32.fromRaw(simWorld.facingYRaw[i]).toDouble();
    final rawAngle = math.atan2(fy, fx);
    if (_visualYawEntityId[i] != id) {
      _visualYawEntityId[i] = id;
      _visualYaw[i] = rawAngle;
      if (spec.isStructure &&
          !spec.isMainBase &&
          !spec.isEnergyCrystal &&
          !spec.id.startsWith('rea_') &&
          simWorld.cooldownTicks[i] == 0) {
        _visualTurretYaw[i] =
            rawAngle + math.sin(_visualTime * 1.45 + i * 0.9) * 0.78;
      } else if (spec.isMachine && simWorld.cooldownTicks[i] == 0) {
        _visualTurretYaw[i] =
            rawAngle + math.sin(_visualTime * 1.65 + i * 1.1) * 0.30;
      } else {
        _visualTurretYaw[i] = rawAngle;
      }
    }
    final angle = _visualYaw[i];
    final shieldRatio = simWorld.maxShield[i] > 0
        ? (simWorld.shield[i] / simWorld.maxShield[i]).clamp(0.0, 1.0)
        : 0.0;

    final cdLeft = simWorld.cooldownTicks[i];
    final cdTotal = spec.attackCooldownTicks;
    final ticksSinceShot = (cdLeft > 0 && cdTotal > 0)
        ? ((cdTotal - cdLeft) + subTickAlpha)
        : 99.0;
    final recoilProgress =
        ticksSinceShot < 6.0 ? (ticksSinceShot / 6.0).clamp(0.02, 0.99) : 0.0;
    final isFiring = ticksSinceShot < 2.5;

    if (spec.isStructure) {
      final building = simWorld.underConstruction[i] != 0;
      final isUnstarted = building && simWorld.constructionStarted[i] == 0;
      final totalBuild = math.max(1, simWorld.constructionTotalTicks[i]);
      final buildPct = building
          ? (isUnstarted
              ? 0.0
              : (1.0 - (simWorld.constructionTicksLeft[i] / totalBuild).clamp(0.0, 1.0)))
          : 1.0;
      final prodIdx = simWorld.producingSpecIndex[i];
      // Stationary defense turrets sweep a sentry radar arc when idle, and lock onto smoothed turret angle in combat!
      final isSentryTurret = !spec.isMainBase &&
          !spec.isEnergyCrystal &&
          !spec.isDefensiveWall &&
          !spec.id.startsWith('rea_');
      final effectiveTurretYaw = isSentryTurret ? _visualTurretYaw[i] : angle;
      final wallMask = spec.isDefensiveWall ? _computeWallConnectMaskO1(i) : 0;

      int weaponStateCol = 0;
      if (!building && spec.isBimodalArtillery) {
        final mode = simWorld.weaponLockMode[i];
        if (mode == 1) {
          weaponStateCol = simWorld.weaponLockTicksLeft[i] <= 4 ? 2 : 1;
        } else if (mode == 2 ||
            (spec.closeDefenseCooldownTicks > 0 &&
                simWorld.weaponCloseCooldownTicks[i] >
                    spec.closeDefenseCooldownTicks - 14)) {
          weaponStateCol = 3;
        } else if (spec.attackCooldownTicks > 0 &&
            simWorld.cooldownTicks[i] > spec.attackCooldownTicks - 16) {
          weaponStateCol = 2;
        }
      } else if (!building && spec.isUltimateReactor) {
        if (simWorld.weaponLockMode[i] == 3) {
          weaponStateCol = 1; // Optical laser lock active!
        } else if (spec.abilityCooldownTicks > 0 &&
            simWorld.abilityCooldownLeft[i] > spec.abilityCooldownTicks - 20) {
          weaponStateCol = 2; // Vertical ICBM launch plume!
        } else if (simWorld.abilityCooldownLeft[i] > 0) {
          weaponStateCol = 3; // Empty cooling silo during 45s reload!
        }
      }

      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: faction,
        cx: px,
        cy: py,
        radius: radius,
        turretYaw: effectiveTurretYaw,
        primary: primary,
        accent: accent,
        visualTime: _visualTime,
        underConstruction: building,
        constructionProgress: buildPct,
        isProducing: !building && prodIdx >= 0,
        hpRatio: hpRatio,
        seedSlot: i,
        entityId: simWorld.entityIds[i],
        isFiring: isFiring,
        recoilProgress: recoilProgress,
        windQ: windQ,
        wallConnectMask: wallMask,
        weaponStateCol: weaponStateCol,
      );

      // Visual indicator for pending unstarted blueprints, cooperative builders (`×2..×4`), or abandoned decay!
      if (building && simWorld.teamIds[i] == localTeam) {
        final builders = simWorld.activeBuildersOnSlot[i];
        final decaying = !isUnstarted && simWorld.abandonedConstructionTicks[i] > 20;
        final ringCol = decaying
            ? const Color(0xFFFF5252)
            : (isUnstarted
                ? const Color(0xAA00E5FF)
                : (builders >= 2 ? const Color(0xFFFACC15) : const Color(0xBB34D399)));
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(px, py),
            width: radius * 2.35,
            height: radius * 2.35 * Iso3D.tiltY,
          ),
          ringCol,
          decaying || builders >= 2 ? 2.0 : 1.35,
        );
      }

      if (!building && prodIdx >= 0) {
        final prodSpec = catalog.byIndex(prodIdx);
        final progress = 1.0 -
            (simWorld.productionTicksLeft[i] / math.max(1, prodSpec.buildTicks));
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: Offset(px, py),
            width: (radius + 8) * 2.0,
            height: (radius + 8) * 2.0 * Iso3D.tiltY,
          ),
          -math.pi / 2,
          math.pi * 2 * progress.clamp(0.0, 1.0),
          const Color(0xFFFACC15),
          2.8,
        );
      }
    } else {
      final order = EntityOrder.values[simWorld.orders[i]];
      final movedDelta = _prevPosEntityId[i] == id
          ? ((_prevPosXRaw[i] - simWorld.posXRaw[i]).abs() +
              (_prevPosYRaw[i] - simWorld.posYRaw[i]).abs())
          : 0;
      final isMoving = movedDelta >= 32 ||
          (simWorld.currentTick == 0 &&
              (order == EntityOrder.move || order == EntityOrder.attackMove));
      final tankTurretYaw = spec.isMachine ? _visualTurretYaw[i] : angle;

      // Pre-evaluate active construction OR Special Troop Forging (`Dragão Apex` / `Relíquia`) so
      // Sovereign Heroes raise & articulate BOTH 3D arms in real time!
      bool isActivelyConstructing = false;
      bool isForgingSpecialTroop = false;
      GameObjectSpec? forgingSpecialSpec;
      double forgeProgress = 0.0;
      double forgeCrucibleX = 0.0;
      double forgeCrucibleY = 0.0;
      double buildBx = 0.0;
      double buildBy = 0.0;
      double buildPct = 0.0;
      if (order == EntityOrder.constructStructure) {
        final bSlot = simWorld.findSlotByEntityId(simWorld.targetEntityIds[i]);
        if (bSlot >= 0 && simWorld.underConstruction[bSlot] != 0) {
          final bSpec = catalog.byIndex(simWorld.specIndices[bSlot]);
          final bxCells = Fix32.fromRaw(simWorld.posXRaw[bSlot]).toDouble();
          final byCells = Fix32.fromRaw(simWorld.posYRaw[bSlot]).toDouble();
          final bx = bxCells * cellSize;
          final by = byCells * cellSize -
              simWorld.terrainElevationAtWorld(bxCells, byCells) * cellSize * 1.45;
          final reachPx =
              ((bSpec.collisionRadiusMilliCells + spec.collisionRadiusMilliCells + 1750) /
                      1000.0) *
                  cellSize;
          if ((Offset(bx, by) - Offset(px, py)).distance <= reachPx) {
            isActivelyConstructing = true;
            buildBx = bx;
            buildBy = by;
            final totalB = math.max(1, simWorld.constructionTotalTicks[bSlot]);
            buildPct =
                1.0 - (simWorld.constructionTicksLeft[bSlot] / totalB).clamp(0.0, 1.0);
          }
        }
      }

      // When Sovereign Hero is forging a Special Troop (Apex Dragon or Supreme Relic), materialize the
      // 4-Stage Dragon Osteogenesis ("desde os ossos do dragão até o final") right in front of the Sovereign!
      if (!isActivelyConstructing &&
          spec.isCommander &&
          simWorld.producingSpecIndex[i] >= 0) {
        final prodIdx = simWorld.producingSpecIndex[i];
        final prodSpec = catalog.byIndex(prodIdx);
        forgingSpecialSpec = prodSpec;
        isForgingSpecialTroop = true;
        isActivelyConstructing = true;
        forgeProgress = (1.0 -
                (simWorld.productionTicksLeft[i] /
                    math.max(1, prodSpec.buildTicks)))
            .clamp(0.0, 1.0);
        final forgeDistPx = radius * 2.55;
        forgeCrucibleX = px + math.cos(angle) * forgeDistPx;
        forgeCrucibleY = py + math.sin(angle) * forgeDistPx * Iso3D.tiltY;
        buildBx = forgeCrucibleX;
        buildBy = forgeCrucibleY;
        buildPct = forgeProgress;
      }

      // Detect active [Q] Sovereign Power Cast window (~1.0s / 20 ticks) for BOTH player and AI Sovereigns!
      double heroCastProgress = 0.0;
      if (spec.isCommander && spec.abilityCooldownTicks > 0) {
        final cdLeft = simWorld.abilityCooldownLeft[i];
        if (cdLeft > 0) {
          final subTickAlpha = (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);
          final ticksSinceCast = (spec.abilityCooldownTicks - cdLeft) + subTickAlpha;
          final castWindowTicks =
              spec.id == V670HeroSolarRenderer.specId ? 30.0 : 20.0;
          if (ticksSinceCast >= 0.0 && ticksSinceCast <= castWindowTicks) {
            heroCastProgress = (ticksSinceCast / castWindowTicks).clamp(0.001, 1.0);
          }
        }
      }

      final isMounted = simWorld.heroMounted[i] != 0;
      final constructPhase = _visualTime * 5.8 + i * 0.73;
      final coopForgeCount =
          isForgingSpecialTroop ? simWorld.countCooperativeForgeBuilders(i) : 0;

      // 360° Painter's Algorithm Y-depth order between Sovereign and Northern (`forgeY < py`) Crucible!
      if (isForgingSpecialTroop &&
          forgingSpecialSpec != null &&
          forgeCrucibleY < py) {
        SovereignSpecialForge3DRenderer.renderFormingSpecialTroop3D(
          canvas,
          prodSpec: forgingSpecialSpec,
          faction: faction,
          cx: forgeCrucibleX,
          cy: forgeCrucibleY,
          radius: math.max(
            radius * 1.15,
            (forgingSpecialSpec.collisionRadiusMilliCells / 1000.0) * cellSize,
          ),
          yaw: angle,
          progress: forgeProgress,
          primary: primary,
          accent: accent,
          visualTime: _visualTime,
          cooperativeBuilders: coopForgeCount,
        );
      }

      final inStealthBrush =
          !isAir && team == localTeam && simWorld.isSlotInStealthBrush(i);
      if (inStealthBrush) {
        canvas.saveLayer(
          Rect.fromCenter(
            center: Offset(px, py - radius * 0.6),
            width: radius * 5.2,
            height: radius * 5.8,
          ),
          _stealthFadePaint,
        );
      }
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: faction,
        cx: px,
        cy: py,
        radius: radius,
        yaw: angle,
        turretYaw: tankTurretYaw,
        primary: primary,
        accent: accent,
        visualTime: _visualTime,
        isMoving: isMoving,
        heroMounted: isMounted,
        heroHasUltimate: simWorld.heroUltimateEquipped[i] != 0,
        abilityReady: simWorld.abilityCooldownLeft[i] == 0,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: i,
        drawGroundShadow: !isAir,
        isFiring: isFiring,
        recoilProgress: recoilProgress,
        wheelPhase: _wheelPhaseRad[i],
        stridePhase: spec.isCommander ? _heroStridePhaseRad[i] : 0.0,
        locomotionBlend: spec.isCommander ? _heroLocomotionBlend[i] : 0.0,
        turnBank: spec.isCommander ? _heroTurnBank[i] : 0.0,
        isConstructing: isActivelyConstructing,
        constructPhase: constructPhase,
        castProgress: heroCastProgress,
      );
      if (inStealthBrush) {
        canvas.restore();
      }

      // 360° Painter's Algorithm Y-depth order: Southern (`forgeY >= py`) Crucible renders in front of Sovereign!
      if (isForgingSpecialTroop &&
          forgingSpecialSpec != null &&
          forgeCrucibleY >= py) {
        SovereignSpecialForge3DRenderer.renderFormingSpecialTroop3D(
          canvas,
          prodSpec: forgingSpecialSpec,
          faction: faction,
          cx: forgeCrucibleX,
          cy: forgeCrucibleY,
          radius: math.max(
            radius * 1.15,
            (forgingSpecialSpec.collisionRadiusMilliCells / 1000.0) * cellSize,
          ),
          yaw: angle,
          progress: forgeProgress,
          primary: primary,
          accent: accent,
          visualTime: _visualTime,
          cooperativeBuilders: coopForgeCount,
        );
      }

      // Active 3D plasma welding beams & spark shower when Sovereign Hero (dual animated 3D hands!) or Builder constructs!
      if (isActivelyConstructing) {
        final weldX = isForgingSpecialTroop
            ? SovereignSpecialForge3DRenderer.lastWeldTargetX
            : buildBx;
        final weldY = isForgingSpecialTroop
            ? SovereignSpecialForge3DRenderer.lastWeldTargetY
            : (buildBy - (6.0 + buildPct * radius * 1.45));
        final sparkJitter = math.sin(_visualTime * 28.0 + i) * 4.5;
        if (spec.isCommander &&
            !isMounted &&
            SovereignHeroBlenderRenderer.lastHandScreenCoordsValid) {
          final leftHand = Offset(
            SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
            SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
          );
          final rightHand = Offset(
            SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
            SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
          );
          final targetL = Offset(weldX - 4.2 + sparkJitter * 0.7, weldY - 2.0);
          final targetR = Offset(weldX + 4.2 - sparkJitter * 0.7, weldY + 2.0);
          // Dual plasma beams streaming directly from animated 3D Hand.L & Hand.R sockets!
          Iso3D.drawLineRound(canvas, leftHand, targetL, Iso3D.withAlpha(primary, 0.42), 4.6);
          Iso3D.drawLineRound(canvas, leftHand, targetL, Iso3D.withAlpha(accent, 0.92), 2.0);
          Iso3D.drawLineButt(canvas, leftHand, targetL, Colors.white, 0.9);
          Iso3D.drawLineRound(canvas, rightHand, targetR, Iso3D.withAlpha(primary, 0.42), 4.6);
          Iso3D.drawLineRound(canvas, rightHand, targetR, Iso3D.withAlpha(accent, 0.92), 2.0);
          Iso3D.drawLineButt(canvas, rightHand, targetR, Colors.white, 0.9);
          Iso3D.fillCircle(canvas, targetL, 4.6, Iso3D.withAlpha(accent, 0.55));
          Iso3D.fillCircle(canvas, targetL, 2.2, Colors.white);
          Iso3D.fillCircle(canvas, targetR, 4.6, Iso3D.withAlpha(accent, 0.55));
          Iso3D.fillCircle(canvas, targetR, 2.2, Colors.white);
        } else {
          final targetPt = Offset(weldX + sparkJitter, weldY);
          Iso3D.drawLineRound(
            canvas,
            Offset(px, py - 10),
            targetPt,
            Iso3D.withAlpha(primary, 0.45),
            5.0,
          );
          Iso3D.drawLineRound(
            canvas,
            Offset(px, py - 10),
            targetPt,
            Iso3D.withAlpha(accent, 0.92),
            2.2,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(px, py - 10),
            targetPt,
            Colors.white,
            1.0,
          );
          Iso3D.fillCircle(canvas, targetPt, 5.2, Iso3D.withAlpha(accent, 0.55));
          Iso3D.fillCircle(canvas, targetPt, 2.6, Colors.white);
        }
      }

      if (spec.isCommander) {
        final prodIdx = simWorld.producingSpecIndex[i];
        if (prodIdx >= 0) {
          final prodSpec = catalog.byIndex(prodIdx);
          final progress = 1.0 -
              (simWorld.productionTicksLeft[i] /
                  math.max(1, prodSpec.buildTicks));
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(
              center: Offset(px, py),
              width: (radius + 9) * 2.0,
              height: (radius + 9) * 2.0 * Iso3D.tiltY,
            ),
            -math.pi / 2,
            math.pi * 2 * progress.clamp(0.0, 1.0),
            prodSpec.isUltimateWeapon
                ? const Color(0xFFFACC15)
                : const Color(0xFF00FF9D),
            3.0,
          );
        }
      }
    }

    // Overhead Nameplate + Shield & Health bars positioned cleanly ABOVE 3D crown/wings/turret/roof!
    final isHovered = hoveredUnitNotifier.value?.entityId == id;
    final showOverheadBars = spec.isCommander ||
        spec.isMobile ||
        isSelected ||
        isHovered ||
        simWorld.hp[i] < simWorld.maxHp[i] ||
        simWorld.shield[i] < simWorld.maxShield[i];
    if (showOverheadBars) {
      final isTitanHero =
          spec.isCommander && faction == FactionId.gaiaMonster;
      final double heightOffset;
      if (spec.isApexDragon) {
        heightOffset = radius * 2.95 + 26.0;
      } else if (isAir) {
        heightOffset = spec.isCommander
            ? (Iso3D.flyingHeroBaseAltitude * Iso3D.zScale +
                radius * 2.75 +
                18.0)
            : (Iso3D.airUnitBaseAltitude * Iso3D.zScale + radius * 1.95 + 16.0);
      } else if (spec.isStructure) {
        final isTallBlenderStruct = spec.isBimodalArtillery ||
            spec.isUltimateReactor ||
            spec.id.startsWith('bar_') ||
            spec.id.startsWith('fac_') ||
            spec.id.startsWith('hng_');
        heightOffset = isTallBlenderStruct
            ? (radius * 2.35 + 14.0)
            : (radius * 1.85 + 12.0);
      } else if (isGroundMountedHero) {
        heightOffset = radius * 3.35 + 16.0;
      } else if (spec.isCommander) {
        heightOffset = radius * (isTitanHero ? 4.18 : 3.95) + 14.0;
      } else {
        heightOffset = radius * 2.35 + 14.0;
      }

      final barW = spec.isCommander
          ? math.max(38.0, radius * 2.45)
          : math.max(24.0, radius * 2.05);
      final barX = px - barW * 0.5;
      final barY = py - heightOffset;
      final hasShield = simWorld.maxShield[i] > 0;
      final shieldTopY = hasShield ? (barY - 3.8) : barY;
      final isAlly = team == localTeam;

      final inBrushPlate = simWorld.isSlotInStealthBrush(i);
      // Overhead Nameplate (`O(1)` Zero-GC cached Orbitron/Rajdhani TextPainter) above Sovereign, Towers & Troops
      if (spec.isCommander ||
          spec.isMobile ||
          spec.isStructure ||
          isSelected ||
          isHovered) {
        final tp = _getOrBuildOverheadNamePainter(
          simWorld.specIndices[i],
          spec,
          isCommander: spec.isCommander,
          isAlly: isAlly,
        );
        final extraEyeW = inBrushPlate ? 13.0 : 0.0;
        final textX = px - (tp.width + extraEyeW) * 0.5;
        final textY = shieldTopY - tp.height - 3.0;
        if (spec.isCommander || isSelected || isHovered || spec.isStructure) {
          final pill = Rect.fromLTWH(
            textX - 5.0,
            textY - 1.5,
            tp.width + extraEyeW + 10.0,
            tp.height + 3.0,
          );
          final rr = RRect.fromRectAndRadius(pill, const Radius.circular(3.5));
          canvas.drawRRect(rr, _nameplateBgPaint);
          _nameplateBorderPaint.color = isAlly
              ? (spec.isCommander
                  ? const Color(0x88FACC15)
                  : const Color(0x6638BDF8))
              : const Color(0x77FF3D71);
          canvas.drawRRect(rr, _nameplateBorderPaint);
        }
        tp.paint(canvas, Offset(textX, textY));
        if (inBrushPlate) {
          final ex = textX + tp.width + 6.5;
          final ey = textY + tp.height * 0.52;
          canvas.drawOval(
            Rect.fromCenter(center: Offset(ex, ey), width: 8.5, height: 4.8),
            _stealthEyeStroke,
          );
          canvas.drawCircle(Offset(ex, ey), 1.5, _stealthEyeDot);
        }
      }

      if (hasShield) {
        canvas.drawRect(
          Rect.fromLTWH(barX, barY - 4.0, barW, 2.8),
          _hpBgPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(barX, barY - 4.0, barW * shieldRatio, 2.8),
          _shieldFillPaint,
        );
      }
      final hpH = spec.isCommander ? 4.0 : 3.4;
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, hpH), _hpBgPaint);
      final lagRatio = (_hpLagEntityId[i] == id ? _hpLagRatio[i] : hpRatio)
          .clamp(hpRatio, 1.0);
      if (lagRatio > hpRatio + 0.01) {
        canvas.drawRect(
          Rect.fromLTWH(
            barX + barW * hpRatio,
            barY,
            barW * (lagRatio - hpRatio),
            hpH,
          ),
          _hpLagFillPaint,
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(barX, barY, barW * hpRatio, hpH),
        isAlly ? _hpFillPaint : _enemyHpFillPaint,
      );
    }
  }

  TextPainter _getOrBuildOverheadNamePainter(
    int specIndex,
    GameObjectSpec spec, {
    required bool isCommander,
    required bool isAlly,
  }) {
    final styleSlot = isCommander
        ? (isAlly ? 0 : 1)
        : (spec.isStructure ? (isAlly ? 2 : 3) : (isAlly ? 4 : 5));
    final cacheIdx = specIndex * 6 + styleSlot;
    final cached = _overheadNamePainters[cacheIdx];
    if (cached != null) return cached;

    final label = isCommander ? spec.name : spec.shortDisplayName;
    final color = isCommander
        ? (isAlly ? const Color(0xFFFEF08A) : const Color(0xFFFF8A80))
        : (spec.isStructure
            ? (isAlly ? const Color(0xFFBAE6FD) : const Color(0xFFFCA5A5))
            : (isAlly ? const Color(0xF0E2E8F0) : const Color(0xF0FECACA)));
    final baseStyle = (isCommander || spec.isStructure)
        ? AppConfig.displayStyle(
            fontSize: isCommander ? 9.5 : 7.8,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: isCommander ? 0.55 : 0.35,
          )
        : AppConfig.uiStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: 0.25,
          );
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: baseStyle.copyWith(
          shadows: const <Shadow>[
            Shadow(color: Color(0xEE000000), offset: Offset(0, 1), blurRadius: 2.2),
            Shadow(color: Color(0xCC000000), offset: Offset(0, 0), blurRadius: 3.0),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    _overheadNamePainters[cacheIdx] = tp;
    return tp;
  }

  /// Computes an 8-bit neighbor bitmask (`E=1, W=2, S=4, N=8, SE=16, SW=32, NE=64, NW=128`)
  /// in strict `O(1)` (`3×3` spatial grid query) so adjacent friendly walls fuse seamlessly!
  int _computeWallConnectMaskO1(int slot) {
    final myTeam = simWorld.teamIds[slot];
    final cx = Fix32.fromRaw(simWorld.posXRaw[slot]).toIntRound();
    final cy = Fix32.fromRaw(simWorld.posYRaw[slot]).toIntRound();
    return simWorld.wallConnectMaskAtCellO1(myTeam, cx, cy, ignoreSlot: slot);
  }

  /// Renders a crisp, animated golden holographic Hammer / Mallet (`martelo/marreta`) swinging
  /// directly above any hovered allied pending or unfinished construction when a Builder or
  /// Main Sovereign is selected (`60–144 FPS`, Zero-GC).
  void _renderAnimatedConstructionHammer3D(Canvas canvas) {
    final slot = hoveredAssistConstructionSlot;
    if (slot == null ||
        slot < 0 ||
        slot >= SimulationWorld.maxEntities ||
        simWorld.active[slot] == 0 ||
        simWorld.teamIds[slot] != localTeam ||
        simWorld.underConstruction[slot] == 0 ||
        !hasSelectedBuilderOrSovereign) {
      hoveredAssistConstructionSlot = null;
      return;
    }
    final spec = catalog.byIndex(simWorld.specIndices[slot]);
    final wx = Fix32.fromRaw(simWorld.posXRaw[slot]).toDouble();
    final wy = Fix32.fromRaw(simWorld.posYRaw[slot]).toDouble();
    final px = wx * cellSize;
    final py = wy * cellSize -
        simWorld.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
    final radius = math.max(
      14.0,
      (spec.collisionRadiusMilliCells / 1000.0) * cellSize,
    );
    final anchorY = py - radius * 1.48 - 14.0;

    // Rhythmic strike swing cycle (`2.8 strikes/sec`): raises cleanly then snaps downward with golden spark!
    final cycle = (_visualTime * 2.8) % 1.0;
    final strikeSwing = cycle < 0.65
        ? (-0.75 + (cycle / 0.65) * 0.25) // raise back
        : (-0.50 + ((cycle - 0.65) / 0.35) * 1.15); // crisp downward hammer strike!
    final isImpact = cycle >= 0.90 || cycle < 0.08;
    final bobY = math.sin(_visualTime * 5.6) * 2.5;

    // Glowing holographic badge disc behind the swinging hammer
    Iso3D.fillCircle(
      canvas,
      Offset(px, anchorY + bobY),
      15.5,
      const Color(0xCC061220),
    );
    Iso3D.strokeCircle(
      canvas,
      Offset(px, anchorY + bobY),
      15.5,
      isImpact ? const Color(0xFFFACC15) : const Color(0xCC00E5FF),
      1.8,
    );

    canvas.save();
    canvas.translate(px + 3.0, anchorY + bobY + 5.0);
    canvas.rotate(strikeSwing);
    // Wooden/titanium grip handle
    Iso3D.drawLineRound(
      canvas,
      const Offset(0.0, 2.0),
      const Offset(0.0, -14.0),
      const Color(0xFFF59E0B),
      3.4,
    );
    // Heavy beveled hammer/mallet head
    Iso3D.scratchPath
      ..reset()
      ..moveTo(-8.5, -17.5)
      ..lineTo(7.5, -17.5)
      ..lineTo(9.0, -14.0)
      ..lineTo(7.5, -10.5)
      ..lineTo(-8.5, -10.5)
      ..lineTo(-10.0, -14.0)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFFE2E8F0));
    Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0xFFFACC15), 1.35);
    canvas.restore();

    // Impact sparks & cyan shockwave ring at the bottom of the strike!
    if (isImpact) {
      final sparkOrigin = Offset(px - 6.0, anchorY + bobY + 4.0);
      Iso3D.strokeCircle(
        canvas,
        sparkOrigin,
        9.5,
        const Color(0xAAFACC15),
        1.5,
      );
      for (var k = 0; k < 4; k++) {
        final a = -math.pi * 0.85 + k * 0.42;
        Iso3D.drawLineRound(
          canvas,
          sparkOrigin,
          Offset(sparkOrigin.dx + math.cos(a) * 9.0, sparkOrigin.dy + math.sin(a) * 9.0),
          const Color(0xFFFEF08A),
          1.4,
        );
      }
    }
  }

  /// v7.1.0: draws the H-bomb aim reticle (blast radius from the catalog) at world cell (wx, wy).
  void _renderNuclearAimReticle(
    Canvas canvas,
    double wx,
    double wy,
    GameObjectSpec spec,
  ) {
    final blast = spec.splashRadiusMilliCells > 0
        ? spec.splashRadiusMilliCells / 1000.0
        : 6.5;
    final isHBomb = spec.id == 'ult_solar_vance_helionova';
    V710HelionovaHBombRenderer.instance.renderAimReticle(
      canvas,
      world: simWorld,
      wx: wx,
      wy: wy,
      cellSize: cellSize,
      visualTime: _visualTime,
      outerCells: blast,
      innerCells: isHBomb ? 8.5 : blast * 0.4,
      craterCells: isHBomb ? 6.5 : blast * 0.8,
    );
  }
  /// Renders all `v6.0.0+38` Super-Weapon & Apex Dragon combat VFX in `O(1)` Zero-GC:
  /// - Live `1.8s` optical laser target-lock beams from `ULTIMATE-Ω` reactors
  /// - Live in-flight Active Homing ICBMs climbing vertically and chasing moving troops
  /// - Vertical Orbital Laser sky-strikes & 6-bomb 360° perimeter mortar barrages
  /// - Multi-stage Helionova-Ω nuclear mushroom clouds & shockwaves
  /// - Apex Dragon Crimson Red Lasers & Black-Purple Quasar Fire Meteors!
  void _renderV600SuperWeaponAndDragonVfxs(Canvas canvas) {
    // 0. v7.1.0: terrain-hugging nuclear aim reticle while choosing a target for the ULTIMATE-Ω missile.
    final aimReactor = pendingIcbmReactorEntityId;
    final aimHover = buildHoverWorldCell;
    if (aimReactor != null && aimHover != null) {
      final aimSlot = simWorld.findSlotByEntityId(aimReactor);
      if (aimSlot >= 0) {
        _renderNuclearAimReticle(
          canvas,
          aimHover.dx,
          aimHover.dy,
          catalog.byIndex(simWorld.specIndices[aimSlot]),
        );
      }
    }
    // 1. Live Optical Target-Lock Laser Beams (`weaponLockMode == 3` or `1`)
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) continue;
      final mode = simWorld.weaponLockMode[i];
      if (mode != 3 && mode != 1) continue;
      if (simWorld.weaponLockTicksLeft[i] <= 0) continue;
      final sx = (simWorld.posXRaw[i] / Fix32.scaleFactor) * cellSize;
      final sy = (simWorld.posYRaw[i] / Fix32.scaleFactor) * cellSize;
      final tx = (simWorld.weaponLockXRaw[i] / Fix32.scaleFactor) * cellSize;
      final ty = (simWorld.weaponLockYRaw[i] / Fix32.scaleFactor) * cellSize;
      final fac = simWorld.factionOfTeam(simWorld.teamIds[i]);
      final accent = AppConfig.factionAccentColor(fac);

      if (mode == 3) {
        // 1.8s Optical Target-Lock Laser + rotating nuclear crosshairs over moving target!
        final srcPt = Offset(sx, sy - cellSize * 1.05);
        final dstPt = Offset(tx, ty);
        Iso3D.drawLineRound(canvas, srcPt, dstPt, Iso3D.withAlpha(accent, 0.35), 4.2);
        Iso3D.drawLineButt(canvas, srcPt, dstPt, const Color(0xCCFF1744), 1.4);
        _renderNuclearAimReticle(
          canvas,
          simWorld.weaponLockXRaw[i] / Fix32.scaleFactor,
          simWorld.weaponLockYRaw[i] / Fix32.scaleFactor,
          catalog.byIndex(simWorld.specIndices[i]),
        );
      } else {
        // 1.5s Orbital Sky-Laser charge reticle on distant target
        final dstPt = Offset(tx, ty);
        final pulse = 0.5 + 0.5 * math.sin(_visualTime * 16.0);
        final rr = cellSize * (1.55 - 0.35 * pulse);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: dstPt, width: rr * 2.0, height: rr * 2.0 * Iso3D.tiltY),
          Iso3D.withAlpha(accent, 0.72),
          1.9,
        );
      }
    }

    // 2. Live In-Flight Active Homing Guided Missiles (Blender 3.6.23 3D PBR Helioprism missile!)
    //    Interpolated cleanly with `subTickAlpha` for fluid 60–144 FPS cannon exit -> apex turnover -> dive!
    final subTickAlpha = (_accumulator / fixedStepSeconds).clamp(0.0, 1.0);
    for (var m = 0; m < SimulationWorld.maxHomingIcbms; m++) {
      if (simWorld.icbmActive[m] == 0) continue;
      final total = math.max(1, simWorld.icbmTotalTicks[m]);
      final t = ((simWorld.icbmFlightTick[m] + subTickAlpha) / total)
          .clamp(0.0, 1.0);
      final sx = (simWorld.icbmStartXRaw[m] / Fix32.scaleFactor) * cellSize;
      final sy = (simWorld.icbmStartYRaw[m] / Fix32.scaleFactor) * cellSize;
      final tx = (simWorld.icbmTargetXRaw[m] / Fix32.scaleFactor) * cellSize;
      final ty = (simWorld.icbmTargetYRaw[m] / Fix32.scaleFactor) * cellSize;
      final fac = simWorld.factionOfTeam(simWorld.icbmTeam[m]);
      final isNuclear =
          simWorld.icbmKind[m] == SimulationWorld.homingKindUltimateReactor;
      V620SolarOrdnanceAndVfxRenderer.instance.renderGuidedMissile3D(
        canvas,
        startX: sx,
        startY: sy,
        targetX: tx,
        targetY: ty,
        progress: t,
        cellSize: cellSize,
        visualTime: _visualTime,
        primary: AppConfig.factionPrimaryColor(fac),
        accent: AppConfig.factionAccentColor(fac),
        isNuclearUltimate: isNuclear,
      );
      if (isNuclear && fac == FactionId.solarHuman && t < 0.985) {
        // v7.1.0: monumental terrain-hugging reticle (26-cell blast / 8.5-cell vaporization) on the impact point.
        V710HelionovaHBombRenderer.instance.renderAimReticle(
          canvas,
          world: simWorld,
          wx: simWorld.icbmTargetXRaw[m] / Fix32.scaleFactor,
          wy: simWorld.icbmTargetYRaw[m] / Fix32.scaleFactor,
          cellSize: cellSize,
          visualTime: _visualTime,
        );
      }
    }

    // 3. Timed Sky/Weapon/Dragon VFX Instances
    for (final vfx in _v600SkyVfxs) {
      final p = (1.0 - (vfx.ttl / math.max(0.01, vfx.totalTtl))).clamp(0.0, 1.0);
      final fade = (1.0 - p).clamp(0.0, 1.0);
      final fx = vfx.fromCell.dx * cellSize;
      final fy = vfx.fromCell.dy * cellSize;
      final tx = vfx.toCell.dx * cellSize;
      final ty = vfx.toCell.dy * cellSize;

      switch (vfx.kind) {
        case _V600SkyVfxKind.orbitalLaser:
          // Ascending vertical laser beam from artillery + descending orbital beam onto target!
          final skyH = math.max(460.0, cellSize * 14.0);
          final wBeam = (14.0 * fade + 3.0);
          final upStart = Offset(fx, fy - cellSize * 1.15);
          final upEnd = Offset(fx, fy - skyH);
          Iso3D.drawLineRound(canvas, upStart, upEnd, Iso3D.withAlpha(vfx.accent, 0.45 * fade), wBeam * 1.8);
          Iso3D.drawLineRound(canvas, upStart, upEnd, Iso3D.withAlpha(vfx.primary, 0.85 * fade), wBeam);
          Iso3D.drawLineButt(canvas, upStart, upEnd, Iso3D.withAlpha(Colors.white, fade), wBeam * 0.42);

          final downTop = Offset(tx, ty - skyH);
          final downHit = Offset(tx, ty);
          Iso3D.drawLineRound(canvas, downTop, downHit, Iso3D.withAlpha(vfx.accent, 0.50 * fade), wBeam * 2.1);
          Iso3D.drawLineRound(canvas, downTop, downHit, Iso3D.withAlpha(vfx.primary, 0.92 * fade), wBeam * 1.1);
          Iso3D.drawLineButt(canvas, downTop, downHit, Iso3D.withAlpha(Colors.white, fade), wBeam * 0.48);
          final blastR = vfx.radiusCells * cellSize * (0.45 + 0.75 * p);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(center: downHit, width: blastR * 2.0, height: blastR * 2.0 * Iso3D.tiltY),
            Iso3D.withAlpha(vfx.accent, fade * 0.9),
            3.2,
          );
          Iso3D.fillCircle(canvas, downHit, blastR * 0.35 * fade, Iso3D.withAlpha(Colors.white, fade * 0.85));

        case _V600SkyVfxKind.radialBombBarrage:
          // 6 glowing solar-plasma bombs arcing outward 360° around base and detonating!
          final radPx = vfx.radiusCells * cellSize;
          for (var k = 0; k < 6; k++) {
            final ang = k * (math.pi / 3.0) + 0.3;
            final bx = fx + math.cos(ang) * radPx * p;
            final by = fy + math.sin(ang) * radPx * Iso3D.tiltY * p;
            final arcZ = math.sin(p * math.pi) * cellSize * 1.85;
            final pt = Offset(bx, by - arcZ);
            Iso3D.fillCircle(canvas, pt, 8.5 * (0.5 + 0.5 * fade), Iso3D.withAlpha(vfx.accent, 0.55 * fade));
            Iso3D.fillCircle(canvas, pt, 4.5, Iso3D.withAlpha(vfx.primary, 0.95 * fade));
            Iso3D.fillCircle(canvas, pt, 2.2, Iso3D.withAlpha(Colors.white, fade));
            if (p > 0.65) {
              final ep = ((p - 0.65) / 0.35).clamp(0.0, 1.0);
              final er = cellSize * (0.65 + ep * 1.05);
              Iso3D.strokeOval(
                canvas,
                Rect.fromCenter(center: Offset(bx, by), width: er * 2.0, height: er * 2.0 * Iso3D.tiltY),
                Iso3D.withAlpha(const Color(0xFFFF9800), (1.0 - ep) * 0.9),
                2.5,
              );
            }
          }

        case _V600SkyVfxKind.solarObeliscoHelionova:
          // Tactical 4.40s 4-stage Blender volumetric Helionova detonation synced 1:1 with mastered impact SFX!
          V620SolarOrdnanceAndVfxRenderer.instance.renderHelionovaExplosion4Stage(
            canvas,
            impactX: tx,
            impactY: ty,
            progress: p,
            radiusCells: vfx.radiusCells,
            cellSize: cellSize,
            primary: vfx.primary,
            accent: vfx.accent,
            windShearRad: 0.066,
            isNuclearUltimate: false,
          );

        case _V600SkyVfxKind.nuclearCataclysm:
          // Colossal 8.80s 4-stage Blender volumetric Helionova-Ω detonation faithful 1:1 to reference sheet!
          V620SolarOrdnanceAndVfxRenderer.instance.renderHelionovaExplosion4Stage(
            canvas,
            impactX: tx,
            impactY: ty,
            progress: p,
            radiusCells: vfx.radiusCells,
            cellSize: cellSize,
            primary: vfx.primary,
            accent: vfx.accent,
            windShearRad: 0.066,
            isNuclearUltimate: true,
          );

        case _V600SkyVfxKind.dragonCrimsonLaser:
          // Draco-Eclipse Umbra MK-IV: Blazing CRIMSON RED LASER beam from dragon jaw!
          final jawPt = Offset(fx, fy - 22.0);
          final hitPt = Offset(tx, ty - 6.0);
          Iso3D.drawLineRound(canvas, jawPt, hitPt, Iso3D.withAlpha(const Color(0xFFFF1744), 0.45 * fade), 9.5);
          Iso3D.drawLineRound(canvas, jawPt, hitPt, Iso3D.withAlpha(const Color(0xFFFF2A58), 0.96 * fade), 4.2);
          Iso3D.drawLineButt(canvas, jawPt, hitPt, Iso3D.withAlpha(const Color(0xFFFFCDD2), fade), 1.6);
          Iso3D.fillCircle(canvas, hitPt, 10.5 * fade, Iso3D.withAlpha(const Color(0xFFFF1744), 0.72 * fade));
          Iso3D.fillCircle(canvas, hitPt, 4.2 * fade, Iso3D.withAlpha(Colors.white, fade));

        case _V600SkyVfxKind.dragonQuasarMeteor:
          // Draco-Solaris Aureon MK-III: BLACK & PURPLE FIRE QUASAR METEOR!
          final startPt = Offset(fx, fy - 24.0);
          final endPt = Offset(tx, ty - 4.0);
          final cur = Offset.lerp(startPt, endPt, math.min(1.0, p * 1.35))!;
          final arcY = math.sin(math.min(1.0, p * 1.35) * math.pi) * cellSize * 1.25;
          final meteorPt = Offset(cur.dx, cur.dy - arcY);
          // Trailing purple-black cosmic fire tail
          Iso3D.drawLineRound(canvas, startPt, meteorPt, Iso3D.withAlpha(const Color(0xFF9333EA), 0.42 * fade), 11.0);
          Iso3D.drawLineRound(canvas, startPt, meteorPt, Iso3D.withAlpha(const Color(0xFF090414), 0.85 * fade), 5.5);
          // Outer neon-purple flame corona + abyssal black-fire core!
          Iso3D.fillCircle(canvas, meteorPt, 12.0 * (0.6 + 0.4 * fade), Iso3D.withAlpha(const Color(0xFFD946EF), 0.65 * fade));
          Iso3D.fillCircle(canvas, meteorPt, 8.2, Iso3D.withAlpha(const Color(0xFF7E22CE), 0.95 * fade));
          Iso3D.fillCircle(canvas, meteorPt, 5.2, const Color(0xFF090414));
          if (p > 0.62) {
            final ep = ((p - 0.62) / 0.38).clamp(0.0, 1.0);
            final er = vfx.radiusCells * cellSize * (0.35 + ep * 0.75);
            Iso3D.fillOval(
              canvas,
              Rect.fromCenter(center: endPt, width: er * 1.6, height: er * 1.6 * Iso3D.tiltY),
              Iso3D.withAlpha(const Color(0xFF090414), (1.0 - ep) * 0.55),
            );
            Iso3D.strokeOval(
              canvas,
              Rect.fromCenter(center: endPt, width: er * 2.0, height: er * 2.0 * Iso3D.tiltY),
              Iso3D.withAlpha(const Color(0xFFC084FC), (1.0 - ep) * 0.95),
              3.4,
            );
          }
      }
    }

    // 4. Subtle brief atmospheric flash on nuclear detonation
    if (_nuclearFlashAlpha > 0.01) {
      canvas.drawRect(
        Rect.fromLTWH(cameraOriginPx.dx - 40, cameraOriginPx.dy - 40, size.x + 80, size.y + 80),
        Paint()..color = Color.fromRGBO(255, 248, 210, _nuclearFlashAlpha.clamp(0.0, 0.42)),
      );
    }
  }
}
