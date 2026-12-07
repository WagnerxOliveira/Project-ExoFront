import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../config/app_config.dart';
import '../services/tactical_audio_service.dart';
import 'render3d/render3d.dart';

enum TacticalTouchMode {
  select,
  move,
  attackMove,
  buildPlace,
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

class HudTelemetry {
  final int tick;
  final int localTeam;
  final FactionId localFaction;
  final FactionId enemyFaction;
  final int mana;
  final int manaPerSec;
  final int pluggedCrystals;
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
  final int? commanderEntityId;
  final String? commanderName;
  final String? commanderAbilityName;
  final int commanderCooldownTicks;
  final bool heroMounted;
  final bool heroHasUltimateWeapon;
  final String? ultimateWeaponName;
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

  const HudTelemetry({
    this.tick = 0,
    this.localTeam = SimulationWorld.team0,
    this.localFaction = FactionId.solarHuman,
    this.enemyFaction = FactionId.phageVirus,
    this.mana = 480,
    this.manaPerSec = 6,
    this.pluggedCrystals = 0,
    this.supplyUsed = 0,
    this.supplyCap = 16,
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
    this.commanderName,
    this.commanderAbilityName,
    this.commanderCooldownTicks = 0,
    this.heroMounted = false,
    this.heroHasUltimateWeapon = false,
    this.ultimateWeaponName,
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
  final List<CombatLightningAlert> combatAlerts = <CombatLightningAlert>[];
  final GroundCraterRingBuffer groundCraters = GroundCraterRingBuffer(capacity: 96);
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
  static const double minZoomCellSize = 16.0;
  static const double defaultZoomCellSize = 40.0;
  static const double maxZoomCellSize = 68.0;

  // Lazy O(1) 32×32-cell Spatial Chunk Cache (`8 × 6 = 48` chunks of `896×896 px` on `256×168`)
  List<ui.Picture?> _groundChunks = const <ui.Picture?>[];
  List<ui.Picture?> _veinChunks = const <ui.Picture?>[];
  int _chunksX = 0;
  int _chunksY = 0;
  int _cachedBackdropMapW = -1;
  int _cachedBackdropMapH = -1;

  /// Number of lazy `32×32` ground chunks currently allocated in GPU display-list memory.
  int get allocatedGroundChunkCount {
    var count = 0;
    for (final p in _groundChunks) {
      if (p != null) count++;
    }
    return count;
  }

  int get totalTerrainChunkGridCount => _chunksX * _chunksY;

  double _accumulator = 0.0;
  double _visualTime = 0.0;
  int _commandSequence = 1;
  bool _isPaused = false;
  double playbackSpeed = 1.0;
  bool revealAllFog = false;
  bool _centeredInitialCamera = false;
  bool _lastResizeWasLandscape = false;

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
  final Paint _fogUnexploredPaint = Paint()..color = const Color(0xDC030A10);
  final Paint _fogExploredPaint = Paint()..color = const Color(0x5E051218);
  final Paint _fogFeatheredRimPaint = Paint()..color = const Color(0x36051218);
  final Paint _selectRingPaint = Paint()
    ..color = const Color(0xFF00FF9D)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.3;
  final Paint _rallyLinePaint = Paint()
    ..color = const Color(0x88FACC15)
    ..strokeWidth = 1.5;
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
  final Paint _pollenCyan = Paint()
    ..color = const Color(0x8867F3FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.7
    ..strokeCap = StrokeCap.round;
  final Paint _pollenGold = Paint()
    ..color = const Color(0x88FDE047)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.7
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
    if ((curRaw - prevRaw).abs() > Fix32.scaleFactor * 3) {
      return curRaw / Fix32.scaleFactor;
    }
    return (prevRaw + (curRaw - prevRaw) * alpha) / Fix32.scaleFactor;
  }

  double _interpolatedWorldY(int slot, double alpha) {
    final curRaw = simWorld.posYRaw[slot];
    if (_prevPosEntityId[slot] != simWorld.entityIds[slot] || alpha >= 0.999) {
      return curRaw / Fix32.scaleFactor;
    }
    final prevRaw = _prevPosYRaw[slot];
    if ((curRaw - prevRaw).abs() > Fix32.scaleFactor * 3) {
      return curRaw / Fix32.scaleFactor;
    }
    return (prevRaw + (curRaw - prevRaw) * alpha) / Fix32.scaleFactor;
  }

  bool get isReplayMode => replay != null;

  double get visualTime => _visualTime;

  @override
  void onMount() {
    super.onMount();
    if (!_isPaused && !isReplayMode) {
      audio.startBattleMusic();
      _speakLocalSovereignVoice(bypassCooldown: true);
    }
    _publishHudTelemetry();
  }

  void _speakLocalSovereignVoice({required bool bypassCooldown}) {
    if (isReplayMode) return;
    final fac = simWorld.factionOfTeam(localTeam);
    if (!fac.isPlayable) return;
    final fSpec = catalog.factionById(fac);
    final heroName = catalog.byId(fSpec.heroSpecId).name;
    audio.speakHeroBattleCry(
      fSpec,
      heroName: heroName,
      bypassCooldown: bypassCooldown,
    );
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
    _chunksX = 0;
    _chunksY = 0;
    _cachedBackdropMapW = -1;
    _cachedBackdropMapH = -1;
  }

  @override
  void onRemove() {
    audio.stopBattleMusic();
    _disposeTerrainChunks();
    super.onRemove();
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
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    final isNowLandscape = size.x >= size.y;
    final rotatedIntoLandscapeEarly =
        !_lastResizeWasLandscape && isNowLandscape && simWorld.currentTick < 60;
    _lastResizeWasLandscape = isNowLandscape;

    if (!_centeredInitialCamera || rotatedIntoLandscapeEarly) {
      _centeredInitialCamera = true;
      cellSize = (isNowLandscape && size.y < 460) ? 32.0 : defaultZoomCellSize;
      centerCameraOnTeamBase(localTeam);
    } else {
      _clampCamera();
    }
  }

  void centerCameraOnTeamBase(int teamId) {
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != teamId) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMainBase || spec.isStructure) {
        centerCameraOnWorldCell(
          Fix32.fromRaw(simWorld.posXRaw[i]).toDouble(),
          Fix32.fromRaw(simWorld.posYRaw[i]).toDouble(),
        );
        return;
      }
    }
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
    _notifyCameraChanged();
  }

  void centerCameraOnWorldCell(double wx, double wy) {
    if (!hasLayout) return;
    cameraOriginPx = Offset(
      wx * cellSize - size.x * 0.5,
      wy * cellSize - size.y * 0.5,
    );
    _clampCamera();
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
    _publishHudTelemetry();
  }

  bool tryConfirmBuildingAtScreen(Offset screenPos) {
    final specId = pendingBuildSpecId;
    if (specId == null || isReplayMode) return false;
    final cell = screenToWorldCell(screenPos);
    var cx = cell.dx.round();
    var cy = cell.dy.round();

    final targetSpec = catalog.byId(specId);
    if (targetSpec.isEnergyCrystal) {
      final snap = simWorld.findSnapCrystalSocket(cx, cy);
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

    _dispatchLocalCommand(
      BuildStructureCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        workerEntityId: builderId,
        structureSpecId: specId,
        cellX: cx,
        cellY: cy,
      ),
    );
    audio.play(
      targetSpec.isEnergyCrystal
          ? TacticalSfx.crystalPlugged
          : TacticalSfx.orderAck,
    );
    _maybeTriggerHeroBattleCry(<int>[builderId]);
    _pings.add(OrderPing(
      worldCell: Offset(cx.toDouble(), cy.toDouble()),
      color: const Color(0xFF10B981),
      maxRadiusPx: 34,
    ));
    pendingBuildSpecId = null;
    buildHoverWorldCell = null;
    _publishHudTelemetry();
    return true;
  }

  void _maybeTriggerHeroBattleCry(Iterable<int> orderedIds) {
    for (final id in orderedIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0 || simWorld.teamIds[s] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.isCommander) {
        final fSpec = catalog.factionById(simWorld.factionOfTeam(localTeam));
        audio.speakHeroBattleCry(fSpec, heroName: spec.name);
        return;
      }
    }
  }

  void handleTapSelectionOrCommand(
    Offset screenPos, {
    required TacticalTouchMode mode,
    bool additiveSelection = false,
  }) {
    if (pendingBuildSpecId != null || mode == TacticalTouchMode.buildPlace) {
      tryConfirmBuildingAtScreen(screenPos);
      return;
    }
    if (mode == TacticalTouchMode.move) {
      issueSmartContextOrderAtScreen(screenPos, forceAttackMove: false);
      return;
    }
    if (mode == TacticalTouchMode.attackMove) {
      issueSmartContextOrderAtScreen(screenPos, forceAttackMove: true);
      return;
    }

    final hitSlot = _pickEntityAtScreen(screenPos, radiusTolerancePx: 22.0);
    if (hitSlot >= 0 && simWorld.teamIds[hitSlot] == localTeam) {
      if (!additiveSelection) selectedEntityIds.clear();
      selectedEntityIds.add(simWorld.entityIds[hitSlot]);
      _publishHudTelemetry();
      return;
    }

    if (!isReplayMode && hitSlot >= 0 && selectedEntityIds.isNotEmpty) {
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

    if (!additiveSelection) {
      selectedEntityIds.clear();
      _publishHudTelemetry();
    }
  }

  void completeBoxSelection(Offset startScreen, Offset endScreen) {
    final rect = Rect.fromPoints(startScreen, endScreen);
    if (rect.width < 10 && rect.height < 10) {
      handleTapSelectionOrCommand(
        endScreen,
        mode: TacticalTouchMode.select,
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
      final groundPt = worldCellToScreen(wx, wy);
      final liftPx = _entityVisualLiftPx(i, spec);
      final visualPt = liftPx > 0.0
          ? Offset(groundPt.dx, groundPt.dy - liftPx)
          : groundPt;
      if (rect.contains(visualPt) || rect.contains(groundPt)) {
        if (spec.isMobile) {
          foundUnits.add(simWorld.entityIds[i]);
        } else {
          foundStructures.add(simWorld.entityIds[i]);
        }
      }
    }

    selectedEntityIds.clear();
    if (foundUnits.isNotEmpty) {
      selectedEntityIds.addAll(foundUnits);
    } else if (foundStructures.isNotEmpty) {
      selectedEntityIds.add(foundStructures.first);
    }
    _publishHudTelemetry();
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

  void queueUnitProduction(String unitSpecId) {
    if (isReplayMode) return;
    int? targetProducerId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.producesIds.contains(unitSpecId) &&
          simWorld.underConstruction[s] == 0) {
        targetProducerId = id;
        break;
      }
    }

    if (targetProducerId == null) {
      int bestQueueLen = 999;
      final maxSlot = simWorld.activeHighWaterSlot;
      for (var i = 0; i <= maxSlot; i++) {
        if (simWorld.active[i] == 0 ||
            simWorld.teamIds[i] != localTeam ||
            simWorld.underConstruction[i] != 0) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (!spec.producesIds.contains(unitSpecId)) continue;
        final qLen = (simWorld.producingSpecIndex[i] >= 0 ? 1 : 0) +
            simWorld.prodQueueCount[i];
        if (qLen < bestQueueLen) {
          bestQueueLen = qLen;
          targetProducerId = simWorld.entityIds[i];
        }
      }
    }

    if (targetProducerId != null) {
      _dispatchLocalCommand(
        ProduceUnitCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          structureEntityId: targetProducerId,
          unitSpecId: unitSpecId,
        ),
      );
      audio.play(TacticalSfx.orderAck);
    }
  }

  void cancelSelectedProduction() {
    if (isReplayMode || selectedEntityIds.length != 1) return;
    final id = selectedEntityIds.first;
    final slot = simWorld.findSlotByEntityId(id);
    if (slot < 0 || simWorld.teamIds[slot] != localTeam) return;
    _dispatchLocalCommand(
      CancelProductionCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        structureEntityId: id,
      ),
    );
  }

  void triggerCommanderAbility() {
    if (isReplayMode) return;
    int? heroId;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.hasActiveAbility && simWorld.abilityCooldownLeft[i] == 0) {
        heroId = simWorld.entityIds[i];
        break;
      }
    }
    if (heroId == null) return;
    _dispatchLocalCommand(
      CastAbilityCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        casterEntityId: heroId,
      ),
    );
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
        if (centerCamera) {
          centerCameraOnWorldCell(
            Fix32.fromRaw(simWorld.posXRaw[i]).toDouble(),
            Fix32.fromRaw(simWorld.posYRaw[i]).toDouble(),
          );
        }
        _publishHudTelemetry();
        return;
      }
    }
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
    _publishHudTelemetry();
  }

  void selectAllCombatUnits() {
    selectedEntityIds.clear();
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMobile && !spec.isHarvester) {
        selectedEntityIds.add(simWorld.entityIds[i]);
      }
    }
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

  int _pickEntityAtScreen(
    Offset screenPos, {
    double radiusTolerancePx = 20.0,
    bool includeDestructibleObstacles = false,
  }) {
    var bestSlot = -1;
    var bestScore = double.infinity;
    final maxSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (simWorld.active[i] == 0) continue;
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
      final groundPos = worldCellToScreen(wx, wy);
      final liftPx = _entityVisualLiftPx(i, spec);
      final visualPos = liftPx > 0.0
          ? Offset(groundPos.dx, groundPos.dy - liftPx)
          : groundPos;
      final hitRadius = math.max(
        radiusTolerancePx,
        (spec.collisionRadiusMilliCells / 1000.0) * cellSize + 8.0,
      );
      final d = math.min(
        (visualPos - screenPos).distance,
        (groundPos - screenPos).distance,
      );
      if (d > hitRadius) continue;

      // Slight priority to airborne & mobile units over sprawling background footprints
      final priorityBias = _isSlotAirborne(i, spec)
          ? 5.0
          : (spec.isMobile ? 2.5 : (spec.isObstacle ? -4.0 : 0.0));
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
    final sxScale = simWorld.mapWidth / 64.0;
    final syScale = simWorld.mapHeight / 42.0;
    final nx = wx / sxScale;
    final ny = wy / syScale;
    final canyonSpineX = 32.0 + math.sin((ny - 21.0) * 0.24) * 0.72;
    if ((nx - canyonSpineX).abs() <= 1.85) {
      if ((ny >= 11.0 && ny <= 18.0) || (ny >= 24.0 && ny <= 31.0)) {
        return true;
      }
    }
    return false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final clampedDt = dt.clamp(0.0, 0.1);
    _visualTime += clampedDt;
    windField.stepFrame(clampedDt, _visualTime);
    groundCraters.stepThermalCoolingDP(clampedDt);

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

    for (var i = combatAlerts.length - 1; i >= 0; i--) {
      combatAlerts[i].ttl -= dt;
      if (combatAlerts[i].ttl <= 0) {
        combatAlerts.removeAt(i);
      }
    }

    if (_isPaused) return;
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
      _consumeSimEventsForVfxAndAudio();
      _accumulator -= fixedStepSeconds;
      stepped = true;
    }

    if (prevStatus == MatchStatus.ongoing &&
        simWorld.matchStatus != MatchStatus.ongoing) {
      audio.stopBattleMusic();
      final won = (localTeam == SimulationWorld.team0 &&
              simWorld.matchStatus == MatchStatus.team0Victory) ||
          (localTeam == SimulationWorld.team1 &&
              simWorld.matchStatus == MatchStatus.team1Victory);
      audio.play(won ? TacticalSfx.victory : TacticalSfx.defeat);
      _publishHudTelemetry();
    }

    if (stepped) {
      selectedEntityIds
          .removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
      for (final bucket in controlGroups.values) {
        bucket.removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
      }
      if (simWorld.currentTick % 2 == 0) {
        _publishHudTelemetry();
      }
    }

    _updateVisualOrientationSmoothing(dt.clamp(0.0, 0.1));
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
      final targetYaw = math.atan2(fy, fx);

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

  void _consumeSimEventsForVfxAndAudio() {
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
          if (isVisible) audio.play(TacticalSfx.weaponShot);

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
          groundCraters.recordImpact(
            kind: _isHydroCanyonOrWater(ex, ey)
                ? GroundScarKind.waterImpactRipple
                : (radCells >= 2.2
                    ? GroundScarKind.quantumVeinCrater
                    : GroundScarKind.ballisticCrater),
            wx: ex,
            wy: ey,
            radius: (radCells * 0.72).clamp(0.65, 2.4),
            faction: attackerFac,
          );
          if (!isVisible) break;
          audio.play(TacticalSfx.explosion);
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
          windField.injectExplosionGust(
            worldX: ax,
            worldY: ay,
            radiusCells: aRad,
            impulse: 1.5,
          );
          groundCraters.recordImpact(
            kind: _isHydroCanyonOrWater(ax, ay)
                ? GroundScarKind.waterImpactRipple
                : GroundScarKind.quantumVeinCrater,
            wx: ax,
            wy: ay,
            radius: (aRad * 0.44).clamp(1.05, 2.5),
            faction: fac,
          );
          if (ev.teamId == localTeam && !isReplayMode) {
            _speakLocalSovereignVoice(bypassCooldown: false);
          }
          if (!isVisible) break;
          audio.play(TacticalSfx.abilityNova);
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
          GroundScarKind? destroyScar;
          if (ev.specId == 'obs_techno_tree') {
            destroyScar = GroundScarKind.treeStumpRuin;
          } else if (ev.specId == 'obs_habitat_dome_3021') {
            destroyScar = GroundScarKind.domeRubbleRuin;
          } else if (ev.specId == 'obs_tech_arch_3021') {
            destroyScar = GroundScarKind.archPylonRuin;
          } else if (ev.specId.startsWith('str_crystal_')) {
            destroyScar = GroundScarKind.crystalSocketDischarge;
          } else if (catalog.containsId(ev.specId) &&
              catalog.byId(ev.specId).isStructure) {
            destroyScar = GroundScarKind.structureFoundationRuin;
          } else if (_isHydroCanyonOrWater(dx, dy)) {
            destroyScar = GroundScarKind.waterImpactRipple;
          } else if (dRadius >= 1.4) {
            destroyScar = GroundScarKind.ballisticCrater;
          }
          if (destroyScar != null) {
            groundCraters.recordImpact(
              kind: destroyScar,
              wx: dx,
              wy: dy,
              radius: (dRadius * 0.72).clamp(0.85, 2.2),
              faction: vFac,
              coalesceNearby: destroyScar == GroundScarKind.ballisticCrater ||
                  destroyScar == GroundScarKind.waterImpactRipple,
            );
          }
          if (isVisible) {
            if (dRadius >= 1.6) {
              if (_volumetricVfxs.length >= 24) _volumetricVfxs.removeAt(0);
              _volumetricVfxs.add(
                VolumetricVfxInstance(
                  kind: VolumetricVfxKind.mushroomExplosion,
                  worldCell: Offset(dx, dy),
                  maxRadiusCells: dRadius * 1.15,
                  primary: const Color(0xFFFF3D71),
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

        case SimEventType.unitTrained:
          break;
      }
    }
  }

  void _publishHudTelemetry() {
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
        producible = spec.producesIds;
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
        if (spec.producesIds.isNotEmpty && producible.isEmpty) {
          producible = spec.producesIds;
        }
      }
    }

    int? heroId;
    String? heroName;
    String? abilityName;
    int heroCd = 0;
    bool mounted = false;
    bool hasUlt = false;
    String? ultName;

    final maxHudSlot = simWorld.activeHighWaterSlot;
    for (var i = 0; i <= maxHudSlot; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isCommander) {
        heroId = simWorld.entityIds[i];
        heroName = spec.name;
        abilityName = spec.abilityName;
        heroCd = simWorld.abilityCooldownLeft[i];
        mounted = simWorld.heroMounted[i] != 0;
        hasUlt = simWorld.heroUltimateEquipped[i] != 0;
        if (hasUlt && simWorld.equippedWeaponSpecIndex[i] >= 0) {
          ultName = catalog.byIndex(simWorld.equippedWeaponSpecIndex[i]).name;
        }
        break;
      }
    }

    // Memoize full FNV-1a stateHashHex at 1 Hz (or on match end / tick 0) so HUD updates stay O(1)!
    if (_lastHashTick < 0 ||
        simWorld.matchStatus != MatchStatus.ongoing ||
        (simWorld.currentTick - _lastHashTick).abs() >= 20) {
      _lastPublishedHashHex = simWorld.stateHashHex;
      _lastHashTick = simWorld.currentTick;
    }

    hudNotifier.value = HudTelemetry(
      tick: simWorld.currentTick,
      localTeam: localTeam,
      localFaction: simWorld.factionOfTeam(localTeam),
      enemyFaction: simWorld.factionOfTeam(1 - localTeam),
      mana: simWorld.teamMinerals[localTeam],
      manaPerSec: simWorld.teamManaPerSec[localTeam],
      pluggedCrystals: simWorld.teamPluggedCrystals[localTeam],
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
      commanderName: heroName,
      commanderAbilityName: abilityName,
      commanderCooldownTicks: heroCd,
      heroMounted: mounted,
      heroHasUltimateWeapon: hasUlt,
      ultimateWeaponName: ultName,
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
    );
  }

  @override
  void render(Canvas canvas) {
    Iso3D.flushDeferredPictures();
    super.render(canvas);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _outerVoidPaint);

    canvas.save();
    canvas.translate(-cameraOriginPx.dx, -cameraOriginPx.dy);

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

    // 2. Discreet Animated Veins of Technology (Blue, Green & Yellow Electric Currents)
    _renderTerraVeins(canvas, mapW, mapH, cullLeft, cullRight, cullTop, cullBottom);

    // 2.5. Persistent 3D Ground Craters, Vitrified TerraVein Scars & Environmental Ruins (`O(1)` Zero-GC)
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
      final px = _interpolatedWorldX(slot, subTickAlpha) * cellSize;
      final py = _interpolatedWorldY(slot, subTickAlpha) * cellSize;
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

    // 3.2. Painter's Algorithm Depth-Sorted Ground 3D Entities (`posYRaw`)
    for (var k = 0; k < groundCount; k++) {
      final slot = _sortedSlots[k];
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      _renderEntity(canvas, slot, spec, isAir: false);
    }

    // 3.3. Painter's Algorithm Depth-Sorted Air 3D Entities (`posYRaw`)
    for (var k = 0; k < airCount; k++) {
      final slot = _airSlots[k];
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      _renderEntity(canvas, slot, spec, isAir: true);
    }

    // 4. Render 3D Projectiles, Twin Continuous Laser Beams & Smoke Trails
    _renderProjectiles(canvas, cullLeft, cullRight, cullTop, cullBottom);

    // 5. Render Volumetric 3D Powers (EMP Spark Rings, Bio-Pandemic Clouds, Mushroom Blasts)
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
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: vfx,
        cellSize: cellSize,
        visualTime: _visualTime,
      );
    }

    // 6. Soft-Edge Feathered Fog of War Shroud via Horizontal Scanline RLE (`O(V_viewport)` Zero-GC!)
    if (!revealAllFog) {
      final minCx =
          (cameraOriginPx.dx / cellSize).floor().clamp(0, simWorld.mapWidth - 1);
      final maxCx = ((cameraOriginPx.dx + size.x) / cellSize)
          .ceil()
          .clamp(0, simWorld.mapWidth - 1);
      final minCy = (cameraOriginPx.dy / cellSize)
          .floor()
          .clamp(0, simWorld.mapHeight - 1);
      final maxCy = ((cameraOriginPx.dy + size.y) / cellSize)
          .ceil()
          .clamp(0, simWorld.mapHeight - 1);

      final featherPad = cellSize * 0.22;
      for (var cy = minCy; cy <= maxCy; cy++) {
        var cx = minCx;
        final py = cy * cellSize;
        while (cx <= maxCx) {
          final fog = simWorld.cellFogState(localTeam, cx, cy);
          if (fog == SimulationWorld.fogVisible) {
            cx++;
            continue;
          }
          final runStart = cx;
          cx++;
          while (cx <= maxCx && simWorld.cellFogState(localTeam, cx, cy) == fog) {
            cx++;
          }
          final runCells = cx - runStart;
          final rect = Rect.fromLTWH(
            runStart * cellSize,
            py,
            runCells * cellSize + 0.6,
            cellSize + 0.6,
          );
          final paint = fog == SimulationWorld.fogUnexplored
              ? _fogUnexploredPaint
              : _fogExploredPaint;
          final leftIsVis = runStart > 0 &&
              simWorld.cellFogState(localTeam, runStart - 1, cy) ==
                  SimulationWorld.fogVisible;
          final rightIsVis = cx < simWorld.mapWidth &&
              simWorld.cellFogState(localTeam, cx, cy) ==
                  SimulationWorld.fogVisible;
          if (leftIsVis || rightIsVis) {
            // Soft feathered penumbra rim on visible boundary so Fog never looks like hard 8-bit blocks!
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                rect,
                topLeft: leftIsVis ? Radius.circular(cellSize * 0.42) : Radius.zero,
                bottomLeft: leftIsVis ? Radius.circular(cellSize * 0.42) : Radius.zero,
                topRight: rightIsVis ? Radius.circular(cellSize * 0.42) : Radius.zero,
                bottomRight: rightIsVis ? Radius.circular(cellSize * 0.42) : Radius.zero,
              ),
              paint,
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                rect.inflate(featherPad * 0.5),
                Radius.circular(cellSize * 0.48),
              ),
              _fogFeatheredRimPaint,
            );
          } else {
            canvas.drawRect(rect, paint);
          }
        }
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

    canvas.restore();

    // 10. Screen-Space Selection Box
    if (dragSelectStartScreen != null && dragSelectCurrentScreen != null) {
      final box =
          Rect.fromPoints(dragSelectStartScreen!, dragSelectCurrentScreen!);
      canvas.drawRect(box, _dragBoxFill);
      canvas.drawRect(box, _dragBoxStroke);
    }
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
  }

  ui.Picture _getOrRecordGroundChunk(int chunkX, int chunkY) {
    final idx = chunkY * _chunksX + chunkX;
    final existing = _groundChunks[idx];
    if (existing != null) return existing;

    const refCell = _refBackdropCellSize;
    final x0Cell = chunkX * terrainChunkCells;
    final y0Cell = chunkY * terrainChunkCells;
    final x1Cell = math.min(simWorld.mapWidth, x0Cell + terrainChunkCells);
    final y1Cell = math.min(simWorld.mapHeight, y0Cell + terrainChunkCells);
    final chunkW = (x1Cell - x0Cell) * refCell;
    final chunkH = (y1Cell - y0Cell) * refCell;
    final refW = simWorld.mapWidth * refCell;
    final refH = simWorld.mapHeight * refCell;
    final sxScale = simWorld.mapWidth / 256.0;
    final syScale = simWorld.mapHeight / 168.0;
    final srScale = math.min(sxScale, syScale);
    final localRect = Rect.fromLTWH(0, 0, chunkW, chunkH);
    final worldLeft = x0Cell * refCell;
    final worldTop = y0Cell * refCell;
    final worldRect = Rect.fromLTWH(worldLeft, worldTop, chunkW, chunkH);
    final paddedWorld = worldRect.inflate(refCell * 12.0);

    final gRec = ui.PictureRecorder();
    final gCanvas = Canvas(gRec, localRect);
    gCanvas.clipRect(localRect);
    gCanvas.save();
    gCanvas.translate(-worldLeft, -worldTop);

    // 1. Lush sunlit valley meadow base gradient aligned seamlessly across all 48 chunks
    final baseShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        Color(0xFF143C26),
        Color(0xFF1E5231),
        Color(0xFF194832),
        Color(0xFF12362B),
      ],
    ).createShader(Rect.fromLTWH(0, 0, refW, refH));
    gCanvas.drawRect(worldRect, Paint()..shader = baseShader);

    // 1.05. Organic HD Valley Environmental Texture Overlay (`atlas_valley_env.png` cached `O(1)` inside each chunk!)
    final envAtlas = HdIsometricAtlasRenderer.instance.atlasImage('atlas_valley_env.png');
    final meadowTile = HdIsometricAtlasRenderer.instance.lookup('env_meadow_grass_stone');
    if (envAtlas != null && meadowTile != null) {
      final srcTile = Rect.fromLTWH(
        meadowTile.x.toDouble() + 2.0,
        meadowTile.y.toDouble() + 2.0,
        math.max(16.0, meadowTile.w.toDouble() - 4.0),
        math.max(16.0, meadowTile.h.toDouble() - 4.0),
      );
      final tilePaint = Paint()
        ..color = const Color(0x28FFFFFF)
        ..filterQuality = FilterQuality.low;
      const tileCells = 14.0;
      final tilePx = tileCells * refCell;
      for (var ty = worldTop; ty < worldTop + chunkH; ty += tilePx) {
        for (var tx = worldLeft; tx < worldLeft + chunkW; tx += tilePx) {
          gCanvas.drawImageRect(
            envAtlas,
            srcTile,
            Rect.fromLTWH(tx, ty, tilePx, tilePx),
            tilePaint,
          );
        }
      }
    }

    // 1A. Sunlit Organic Meadow Glades & Soil-Moss Biome Patches (`ambientes_do_mapa.jpg` palette)
    final meadowPaint1 = Paint()..color = const Color(0x4A2E6F3A);
    final meadowPaint2 = Paint()..color = const Color(0x3C4F8238);
    final meadowPaintSun = Paint()..color = const Color(0x2484CC16);
    for (final glade in const <(double, double, double)>[
      (32, 84, 24.0),
      (224, 84, 24.0),
      (128, 84, 22.0),
      (128, 36, 16.0),
      (128, 132, 16.0),
      (48, 52, 16.0),
      (48, 116, 16.0),
      (208, 52, 16.0),
      (208, 116, 16.0),
      (76, 30, 14.0),
      (76, 138, 14.0),
      (180, 30, 14.0),
      (180, 138, 14.0),
    ]) {
      final c = Offset(glade.$1 * sxScale * refCell, glade.$2 * syScale * refCell);
      final rad = glade.$3 * srScale * refCell;
      if (paddedWorld.overlaps(Rect.fromCircle(center: c, radius: rad))) {
        gCanvas.drawOval(
          Rect.fromCenter(center: c, width: rad * 2.15, height: rad * 1.72),
          meadowPaint1,
        );
        gCanvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx - rad * 0.14, c.dy - rad * 0.10), width: rad * 1.38, height: rad * 1.08),
          meadowPaint2,
        );
        gCanvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx - rad * 0.22, c.dy - rad * 0.16), width: rad * 0.78, height: rad * 0.58),
          meadowPaintSun,
        );
      }
    }

    // 1B. Bioluminescent Hydro-Canyon & Terraces (only on chunks straddling the central canyon x ≈ 128!)
    final canyonCenterX = simWorld.mapWidth * 0.5 * refCell;
    if (worldLeft - refCell * 22.0 <= canyonCenterX &&
        worldLeft + chunkW + refCell * 22.0 >= canyonCenterX) {
      Structures3DModels.recordValleyCanyonAndTerracesOnGround(
        gCanvas,
        mapW: simWorld.mapWidth,
        mapH: simWorld.mapHeight,
        refCell: refCell,
      );
    }

    // 1C. Organic Feathered Sandy-Ochre & Earth Trails connecting Bases to all 3 Bridges (`ambientes_do_mapa.jpg`)
    final roadVergeBlend = Paint()
      ..color = const Color(0x52574A2E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = refCell * 2.85 * math.max(0.65, srScale)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadShoulder = Paint()
      ..color = const Color(0x9E6B5339)
      ..style = PaintingStyle.stroke
      ..strokeWidth = refCell * 2.15 * math.max(0.65, srScale)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadCrown = Paint()
      ..color = const Color(0xB8937552)
      ..style = PaintingStyle.stroke
      ..strokeWidth = refCell * 1.38 * math.max(0.65, srScale)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadSunDust = Paint()
      ..color = const Color(0x66B7976C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = refCell * 0.72 * math.max(0.65, srScale)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadTrack = Paint()
      ..color = const Color(0x4C463422)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const roadPolylines = <List<(double, double)>>[
      <(double, double)>[(32.0, 84.0), (68.0, 84.0), (118.0, 84.0)],
      <(double, double)>[(224.0, 84.0), (188.0, 84.0), (138.0, 84.0)],
      <(double, double)>[(32.0, 84.0), (48.0, 52.0), (76.0, 30.0), (118.0, 36.0)],
      <(double, double)>[(224.0, 84.0), (208.0, 52.0), (180.0, 30.0), (138.0, 36.0)],
      <(double, double)>[(32.0, 84.0), (48.0, 116.0), (76.0, 138.0), (118.0, 132.0)],
      <(double, double)>[(224.0, 84.0), (208.0, 116.0), (180.0, 138.0), (138.0, 132.0)],
      <(double, double)>[(68.0, 84.0), (96.0, 62.0), (112.0, 36.0)],
      <(double, double)>[(68.0, 84.0), (96.0, 106.0), (112.0, 132.0)],
      <(double, double)>[(188.0, 84.0), (160.0, 62.0), (144.0, 36.0)],
      <(double, double)>[(188.0, 84.0), (160.0, 106.0), (144.0, 132.0)],
    ];
    final roadPath = Path();
    for (final poly in roadPolylines) {
      var minPx = double.infinity;
      var maxPx = double.negativeInfinity;
      var minPy = double.infinity;
      var maxPy = double.negativeInfinity;
      for (final p in poly) {
        final px = p.$1 * sxScale * refCell;
        final py = p.$2 * syScale * refCell;
        if (px < minPx) minPx = px;
        if (px > maxPx) maxPx = px;
        if (py < minPy) minPy = py;
        if (py > maxPy) maxPy = py;
      }
      if (!paddedWorld.overlaps(Rect.fromLTRB(minPx, minPy, maxPx, maxPy))) {
        continue;
      }
      // Smooth organic quadratic splines instead of rigid straight lines!
      roadPath
        ..reset()
        ..moveTo(poly.first.$1 * sxScale * refCell, poly.first.$2 * syScale * refCell);
      for (var i = 1; i < poly.length; i++) {
        final x0 = poly[i - 1].$1 * sxScale * refCell;
        final y0 = poly[i - 1].$2 * syScale * refCell;
        final x1 = poly[i].$1 * sxScale * refCell;
        final y1 = poly[i].$2 * syScale * refCell;
        final bend = ((i.isEven ? 1.0 : -1.0) * refCell * 0.65);
        roadPath.quadraticBezierTo((x0 + x1) * 0.5, (y0 + y1) * 0.5 + bend, x1, y1);
      }
      gCanvas.drawPath(roadPath, roadVergeBlend);
      gCanvas.drawPath(roadPath, roadShoulder);
      gCanvas.drawPath(roadPath, roadCrown);
      gCanvas.drawPath(roadPath, roadSunDust);
      for (final rutOff in const <double>[-3.6, 3.6]) {
        gCanvas.save();
        gCanvas.translate(rutOff, rutOff * 0.45);
        gCanvas.drawPath(roadPath, roadTrack);
        gCanvas.restore();
      }
    }

    // 1D. Sculpted Octagonal Weathered Basalt/Titanium Command Pads (`O(1)` — zero 400-brick rectangles!)
    final padDirtHalo = Paint()..color = const Color(0x666B5339);
    final padOuterRim = Paint()..color = const Color(0xDD1F2937);
    final padDeck = Paint()..color = const Color(0xDD2E3744);
    final padInnerRing = Paint()
      ..color = const Color(0x6694A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final padAccentLine = Paint()
      ..color = const Color(0x4C00E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final octPath = Path();
    for (final plaza in const <(double, double, double)>[
      (32.0, 84.0, 4.4),
      (224.0, 84.0, 4.4),
      (116.0, 84.0, 2.7),
      (140.0, 84.0, 2.7),
      (116.0, 36.0, 2.3),
      (140.0, 36.0, 2.3),
      (116.0, 132.0, 2.3),
      (140.0, 132.0, 2.3),
    ]) {
      final pc = Offset(plaza.$1 * sxScale * refCell, plaza.$2 * syScale * refCell);
      final rad = plaza.$3 * srScale * refCell;
      if (!worldRect.overlaps(Rect.fromCircle(center: pc, radius: rad * 1.45))) {
        continue;
      }
      // Soft sandy-gravel apron blending pad organically into surrounding grass
      gCanvas.drawOval(
        Rect.fromCenter(center: pc, width: rad * 2.55, height: rad * 2.05),
        padDirtHalo,
      );
      void drawOct(double rScale, Paint p) {
        octPath.reset();
        for (var k = 0; k < 8; k++) {
          final a = math.pi * 0.125 + k * (math.pi * 0.25);
          final ox = pc.dx + math.cos(a) * rad * rScale;
          final oy = pc.dy + math.sin(a) * rad * rScale * 0.80;
          if (k == 0) {
            octPath.moveTo(ox, oy);
          } else {
            octPath.lineTo(ox, oy);
          }
        }
        octPath.close();
        gCanvas.drawPath(octPath, p);
      }

      drawOct(1.06, padOuterRim);
      drawOct(0.96, padDeck);
      drawOct(0.96, padInnerRing);
      drawOct(0.68, padAccentLine);
    }

    // 1E. Organic Soil Patches, Sculpted Mossy 3D Boulders, Mineral Crystal Geodes & Wildflowers (`O(1)` per chunk)
    final soilPatchPaint = Paint()..color = const Color(0x36594732);
    final mossPatchPaint = Paint()..color = const Color(0x3814532D);
    final stoneShadow = Paint()..color = const Color(0x62060D14);
    final stoneDark = Paint()..color = const Color(0xDD2A323C);
    final stoneMid = Paint()..color = const Color(0xE046515E);
    final stoneLight = Paint()..color = const Color(0xE073808F);
    final flowerPetal = Paint()..color = const Color(0xD8F8FAFC);
    final flowerCore = Paint()..color = const Color(0xE0FACC15);
    final crystalBlue = Paint()..color = const Color(0xCC38BDF8);
    final crystalGold = Paint()..color = const Color(0xCCFACC15);
    final stonePath = Path();
    final riverMinX = (118.0 * sxScale).floor();
    final riverMaxX = (138.0 * sxScale).ceil();
    final startGy = math.max(4, (y0Cell ~/ 3) * 3 + 1);
    final endGy = math.min(simWorld.mapHeight - 5, y1Cell + 2);
    final startGx = math.max(4, (x0Cell ~/ 3) * 3 + 1);
    final endGx = math.min(simWorld.mapWidth - 5, x1Cell + 2);

    for (var gy = startGy; gy <= endGy; gy += 3) {
      for (var gx = startGx; gx <= endGx; gx += 3) {
        if (gx >= riverMinX && gx <= riverMaxX) continue;
        final h = ((gx * 92837111) ^ (gy * 689287499)) & 0xFFFF;
        final sx = (gx + ((h & 0xFF) / 255.0 - 0.5) * 1.5) * refCell;
        final sy = (gy + (((h >> 8) & 0xFF) / 255.0 - 0.5) * 1.5) * refCell;

        if (h % 4 == 0) {
          // Organic sunlit moss & earth floor variation (breaks up any flat color monotony!)
          gCanvas.drawOval(
            Rect.fromCenter(center: Offset(sx, sy), width: refCell * 2.4, height: refCell * 1.6),
            (h & 8) == 0 ? mossPatchPaint : soilPatchPaint,
          );
        }
        if (h % 5 == 0) {
          final sr = 3.2 + (h % 3) * 1.35;
          gCanvas.drawOval(
            Rect.fromCenter(
              center: Offset(sx + 1.8, sy + 1.5),
              width: sr * 2.5,
              height: sr * 1.55,
            ),
            stoneShadow,
          );
          stonePath
            ..reset()
            ..moveTo(sx - sr, sy + sr * 0.24)
            ..lineTo(sx - sr * 0.40, sy - sr * 0.90)
            ..lineTo(sx + sr * 0.68, sy - sr * 0.68)
            ..lineTo(sx + sr, sy + sr * 0.18)
            ..lineTo(sx + sr * 0.22, sy + sr * 0.72)
            ..close();
          gCanvas.drawPath(stonePath, stoneDark);
          stonePath
            ..reset()
            ..moveTo(sx - sr, sy + sr * 0.24)
            ..lineTo(sx - sr * 0.40, sy - sr * 0.90)
            ..lineTo(sx + sr * 0.25, sy - sr * 0.14)
            ..close();
          gCanvas.drawPath(stonePath, stoneLight);
          stonePath
            ..reset()
            ..moveTo(sx - sr * 0.40, sy - sr * 0.90)
            ..lineTo(sx + sr * 0.68, sy - sr * 0.68)
            ..lineTo(sx + sr * 0.25, sy - sr * 0.14)
            ..close();
          gCanvas.drawPath(stonePath, stoneMid);
          // Occasional glowing cyan/gold crystal geode sprouting beside boulders (`ambientes_do_mapa.jpg`!)
          if (h % 35 == 0) {
            final cPaint = (h & 1) == 0 ? crystalBlue : crystalGold;
            stonePath
              ..reset()
              ..moveTo(sx + sr * 0.55, sy)
              ..lineTo(sx + sr * 0.85, sy - sr * 1.15)
              ..lineTo(sx + sr * 1.15, sy + sr * 0.15)
              ..close();
            gCanvas.drawPath(stonePath, cPaint);
          }
        } else if (h % 7 == 0) {
          for (final off in const <(double, double)>[
            (-2.4, -1.1),
            (2.5, -0.7),
            (0.3, 2.0),
          ]) {
            final p = Offset(sx + off.$1, sy + off.$2);
            gCanvas.drawCircle(p, 1.4, flowerPetal);
            gCanvas.drawCircle(p, 0.62, flowerCore);
          }
        }
      }
    }

    gCanvas.restore();
    final pic = gRec.endRecording();
    _groundChunks[idx] = pic;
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
        if (_veinChunks[idx] == null) {
          _getOrRecordVeinChunk(cx, cy);
          return;
        }
      }
    }
  }

  ui.Picture _getOrRecordVeinChunk(int chunkX, int chunkY) {
    final idx = chunkY * _chunksX + chunkX;
    final existing = _veinChunks[idx];
    if (existing != null) return existing;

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

    final sxScale = simWorld.mapWidth / 256.0;
    final syScale = simWorld.mapHeight / 168.0;
    final srScale = math.min(sxScale, syScale);

    final vRec = ui.PictureRecorder();
    final vCanvas = Canvas(vRec, localRect);
    vCanvas.clipRect(localRect);
    vCanvas.save();
    vCanvas.translate(-worldLeft, -worldTop);

    final grooveRimPaint = Paint()
      ..color = const Color(0x77040C16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final groovePaint = Paint()
      ..color = const Color(0xAA06131F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final branchRimPaint = Paint()
      ..color = const Color(0x66040C16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final branchGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;

    for (var segIdx = 0;
        segIdx < Earth3021MapLayout.veinSegments.length;
        segIdx++) {
      final seg = Earth3021MapLayout.veinSegments[segIdx];
      final pts = seg.waypoints;
      if (pts.length < 2) continue;
      final Color veinColor = switch (seg.channel) {
        VeinCurrentChannel.cyanNoosphere => const Color(0x5200E5FF),
        VeinCurrentChannel.emeraldBiogenesis => const Color(0x5210B981),
        VeinCurrentChannel.solarMatter => const Color(0x52FACC15),
      };
      glowPaint.color = veinColor;
      branchGlowPaint.color = veinColor;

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

        vCanvas.drawLine(Offset(x0, y0), Offset(x1, y1), grooveRimPaint);
        vCanvas.drawLine(Offset(x0, y0), Offset(x1, y1), groovePaint);
        vCanvas.drawLine(Offset(x0, y0), Offset(x1, y1), glowPaint);

        final dx = x1 - x0;
        final dy = y1 - y0;
        final segLen = math.sqrt(dx * dx + dy * dy);
        if (segLen < refCell * 2.0 * srScale) continue;
        final nx = -dy / segLen;
        final ny = dx / segLen;
        for (var b = 1; b <= 2; b++) {
          final t = b * 0.34;
          final bx = x0 + dx * t;
          final by = y0 + dy * t;
          final sign = ((segIdx + i + b).isEven ? 1.0 : -1.0);
          final bLen = refCell * (0.55 + (b & 1) * 0.25) * math.max(0.6, srScale);
          final ex = bx + (dx / segLen) * bLen * 0.55 + nx * sign * bLen;
          final ey = by + (dy / segLen) * bLen * 0.55 + ny * sign * bLen;
          vCanvas.drawLine(Offset(bx, by), Offset(ex, ey), branchRimPaint);
          vCanvas.drawLine(Offset(bx, by), Offset(ex, ey), branchGlowPaint);
        }
      }
    }

    vCanvas.restore();
    final pic = vRec.endRecording();
    _veinChunks[idx] = pic;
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

  static final Float64List _sparkJitterTable = Float64List(8);
  static final Path _grassPathSun = Path();
  static final Path _pollenPathCyan = Path();
  static final Path _pollenPathGold = Path();
  static final Path _sparkHeadsPath = Path();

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

    // Live 60–144 FPS Animated Hydro-Canyon Water Caustics, Current Streamlines & Shoreline Foam!
    Structures3DModels.renderLivingWaterOverlay3D(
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

    // Triple Symmetric 3D Segmented Steel-Photon Bridges across the Hydro-Canyon (frustum-culled!)
    final sxScale = simWorld.mapWidth / 256.0;
    final syScale = simWorld.mapHeight / 168.0;
    for (final bCenter in Earth3021MapLayout.hydroBridgeCenters) {
      final isCentral = bCenter.$2 == Earth3021MapLayout.corNexusY;
      final bx = bCenter.$1 * sxScale * cellSize;
      final by = bCenter.$2 * syScale * cellSize;
      final bw = (isCentral ? 22.0 : 18.0) * math.max(0.55, sxScale) * cellSize;
      final bh = (isCentral ? 11.0 : 8.2) * math.max(0.55, syScale) * cellSize;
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

    // Visible Viewport Culling for Lush 3-Blade Curved Swaying Grass Tufts & Bioluminescent Flora (`O(V_viewport)`)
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
    _pollenPathCyan.reset();
    _pollenPathGold.reset();
    var hasCyanPollen = false;
    var hasGoldPollen = false;
    final driftX = windField.prevailingDirX * (_visualTime * 5.0);
    final driftY = windField.prevailingDirY * (_visualTime * 3.5);

    // Exclude the Bioluminescent Hydro-Canyon water channel & all 3 Steel-Photon Bridge decks from grass tufts!
    final grassCanyonMinX = (114.0 * sxScale).floor();
    final grassCanyonMaxX = (142.0 * sxScale).ceil();

    for (var cy = minCy; cy <= maxCy; cy += 2) {
      for (var cx = minCx; cx <= maxCx; cx += 2) {
        if (cx >= grassCanyonMinX && cx <= grassCanyonMaxX) continue;
        final hash = ((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF;
        if (hash % 4 == 0) continue;
        final gx = (cx + ((hash & 0xFF) / 255.0 - 0.5) * 1.25) * cellSize;
        final gy = (cy + (((hash >> 8) & 0xFF) / 255.0 - 0.5) * 1.25) * cellSize;
        final sway = windField.sampleSwayPxAtCell(cx, cy);

        // Curved 3-blade layered meadow tuft (deep emerald left, lush mid center, sunlit lime right)
        Iso3D.scratchPath
          ..moveTo(gx, gy)
          ..quadraticBezierTo(gx - 2.4 + sway * 0.45, gy - h * 0.55, gx - 3.6 + sway, gy - h);
        Iso3D.scratchPathB
          ..moveTo(gx + 1.4, gy + 0.5)
          ..quadraticBezierTo(gx + 1.8 + sway * 0.5, gy - hB * 0.58, gx + 1.2 + sway * 1.1, gy - hB);
        _grassPathSun
          ..moveTo(gx + 3.0, gy + 0.8)
          ..quadraticBezierTo(gx + 4.4 + sway * 0.45, gy - hSun * 0.55, gx + 5.2 + sway * 0.9, gy - hSun);
        if (hash % 11 == 0) {
          final px = gx + sway * 0.85 + ((driftX + (hash & 15)) % 14.0) - 7.0;
          final py = gy - h * 1.05 + ((driftY + (hash & 7)) % 8.0) - 4.0;
          if (hash.isEven) {
            _pollenPathCyan
              ..moveTo(px, py)
              ..lineTo(px + 0.05, py);
            hasCyanPollen = true;
          } else {
            _pollenPathGold
              ..moveTo(px, py)
              ..lineTo(px + 0.05, py);
            hasGoldPollen = true;
          }
        }
      }
    }
    canvas.drawPath(Iso3D.scratchPath, _grassPaintA);
    canvas.drawPath(Iso3D.scratchPathB, _grassPaintB);
    canvas.drawPath(_grassPathSun, _grassPaintSun);
    if (hasCyanPollen) {
      canvas.drawPath(_pollenPathCyan, _pollenCyan);
    }
    if (hasGoldPollen) {
      canvas.drawPath(_pollenPathGold, _pollenGold);
    }

    canvas.drawRect(Rect.fromLTWH(0, 0, mapW, mapH), _borderPaint);
  }

  /// Renders discreet sub-crustal Veins of Technology with animated blue, green, and yellow
  /// electric currents flowing across the floor of Earth 3021.
  void _renderTerraVeins(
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
      isVeinLayer: true,
    );

    for (var j = 0; j < 8; j++) {
      _sparkJitterTable[j] = math.sin(_visualTime * 14.0 + j * 0.9) * 1.8;
    }
    _sparkHeadsPath.reset();
    var anySparkHeads = false;

    final sxScale = simWorld.mapWidth / 256.0;
    final syScale = simWorld.mapHeight / 168.0;

    for (final channel in VeinCurrentChannel.values) {
      final (Color haloCol, Color coreCol) = switch (channel) {
        VeinCurrentChannel.cyanNoosphere => (
          const Color(0x3D00E5FF),
          const Color(0xB800E5FF),
        ),
        VeinCurrentChannel.emeraldBiogenesis => (
          const Color(0x3D10B981),
          const Color(0xB810B981),
        ),
        VeinCurrentChannel.solarMatter => (
          const Color(0x3DFACC15),
          const Color(0xB8FACC15),
        ),
      };

      Iso3D.scratchPath.reset();
      var hasSparks = false;

      for (var segIdx = 0;
          segIdx < Earth3021MapLayout.veinSegments.length;
          segIdx++) {
        final seg = Earth3021MapLayout.veinSegments[segIdx];
        if (seg.channel != channel) continue;
        final pts = seg.waypoints;
        if (pts.length < 2) continue;

        for (var i = 0; i < pts.length - 1; i++) {
          final ax = pts[i].$1 * sxScale * cellSize;
          final ay = pts[i].$2 * syScale * cellSize;
          final bx = pts[i + 1].$1 * sxScale * cellSize;
          final by = pts[i + 1].$2 * syScale * cellSize;
          if ((ax < cullLeft && bx < cullLeft) ||
              (ax > cullRight && bx > cullRight) ||
              (ay < cullTop && by < cullTop) ||
              (ay > cullBottom && by > cullBottom)) {
            continue;
          }
          final dx = bx - ax;
          final dy = by - ay;
          final lenSq = dx * dx + dy * dy;
          if (lenSq < 1.0) continue;
          final invLen = 1.0 / math.sqrt(lenSq);
          final perpX = -dy * invLen;
          final perpY = dx * invLen;

          for (var pulseIdx = 0; pulseIdx < 2; pulseIdx++) {
            final rawPhase = (_visualTime * 0.42 +
                i * 0.27 +
                pulseIdx * 0.5 +
                segIdx * 0.13);
            final t = rawPhase - rawPhase.floorToDouble();
            final hx = ax + dx * t;
            final hy = ay + dy * t;
            final tailT = (t - 0.14).clamp(0.0, 1.0);
            final tx = ax + dx * tailT;
            final ty = ay + dy * tailT;
            final jit = _sparkJitterTable[(i + pulseIdx + segIdx) & 7];
            final mx = (hx + tx) * 0.5 + perpX * jit;
            final my = (hy + ty) * 0.5 + perpY * jit;

            Iso3D.scratchPath
              ..moveTo(tx, ty)
              ..quadraticBezierTo(mx, my, hx, hy);
            _sparkHeadsPath
              ..moveTo(hx, hy)
              ..lineTo(hx + 0.05, hy);
            hasSparks = true;
            anySparkHeads = true;
          }
        }
      }

      if (hasSparks) {
        Iso3D.strokePath(canvas, Iso3D.scratchPath, haloCol, 4.2, round: true);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, coreCol, 1.6, round: true);
      }
    }

    if (anySparkHeads) {
      Iso3D.strokePath(
        canvas,
        _sparkHeadsPath,
        const Color(0xC7FFFFFF),
        4.2,
        round: true,
      );
    }
  }

  void _renderPlacementPreview(Canvas canvas) {
    final specId = pendingBuildSpecId;
    if (specId == null) return;
    final placingCrystal =
        catalog.containsId(specId) && catalog.byId(specId).isEnergyCrystal;

    // Highlight all free Crystal Sockets in strict O(1) (`13` sockets) with pulsing golden-emerald beacons!
    if (placingCrystal) {
      final pulse = 0.55 + 0.45 * math.sin(_visualTime * 6.0);
      final beaconCol =
          Iso3D.withAlpha(const Color(0xFFFACC15), 0.35 + pulse * 0.4);
      final beaconR = cellSize * (1.25 + pulse * 0.25);
      for (final sock in Earth3021MapLayout.crystalSockets) {
        final sx = sock.$1;
        final sy = sock.$2;
        if (sx >= simWorld.mapWidth - 1 || sy >= simWorld.mapHeight - 1) {
          continue;
        }
        if (simWorld.findSnapCrystalSocket(sx, sy, maxDistMilli: 500) == null) {
          continue;
        }
        Iso3D.strokeCircle(
          canvas,
          Offset(sx * cellSize, sy * cellSize),
          beaconR,
          beaconCol,
          2.6,
        );
      }
    }

    if (buildHoverWorldCell == null) return;
    var gx = buildHoverWorldCell!.dx.round();
    var gy = buildHoverWorldCell!.dy.round();
    bool valid;
    if (placingCrystal) {
      final snap = simWorld.findSnapCrystalSocket(gx, gy);
      valid = snap != null;
      if (snap != null) {
        gx = snap.$1;
        gy = snap.$2;
      }
    } else {
      valid = simWorld.canPlaceStructure(specId, localTeam, gx, gy);
    }

    final ghostColor =
        valid ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
    final gxPx = gx * cellSize;
    final gyPx = gy * cellSize;
    final ghostOval = Rect.fromCenter(
      center: Offset(gxPx, gyPx),
      width: cellSize * 2.8,
      height: cellSize * 2.8 * Iso3D.tiltY,
    );
    Iso3D.fillOval(canvas, ghostOval, Iso3D.withAlpha(ghostColor, 0.24));
    Iso3D.strokeOval(canvas, ghostOval, ghostColor, 2.2);
    if (catalog.containsId(specId)) {
      final gSpec = catalog.byId(specId);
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
        spec: gSpec,
        faction: simWorld.factionOfTeam(localTeam),
        cx: gxPx,
        cy: gyPx,
        radius: (gSpec.collisionRadiusMilliCells / 1000.0) * cellSize,
        turretYaw: math.pi * 0.25,
        primary: valid ? ghostColor : const Color(0xFFFF3D71),
        accent: Colors.white,
        visualTime: _visualTime,
      );
      canvas.restore();
    }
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
      final sx = Fix32.fromRaw(simWorld.projStartXRaw[p]).toDouble() * cellSize;
      final syBase =
          Fix32.fromRaw(simWorld.projStartYRaw[p]).toDouble() * cellSize;
      final px = wx * cellSize;
      final pyBase = wy * cellSize;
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
    final px = (spec.isMobile
            ? _interpolatedWorldX(i, subTickAlpha)
            : Fix32.fromRaw(simWorld.posXRaw[i]).toDouble()) *
        cellSize;
    final py = (spec.isMobile
            ? _interpolatedWorldY(i, subTickAlpha)
            : Fix32.fromRaw(simWorld.posYRaw[i]).toDouble()) *
        cellSize;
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
    if (isSelected) {
      // Isometric foreshortened selection ring on ground plane (`Z = 0`)
      final ringPad = isGroundMountedHero ? 8.5 : 6.5;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(px, py),
          width: (radius + ringPad) * 2.0,
          height: (radius + ringPad) * 2.0 * Iso3D.tiltY,
        ),
        _selectRingPaint,
      );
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
      final totalBuild = math.max(1, simWorld.constructionTotalTicks[i]);
      final buildPct = building
          ? 1.0 - (simWorld.constructionTicksLeft[i] / totalBuild).clamp(0.0, 1.0)
          : 1.0;
      final prodIdx = simWorld.producingSpecIndex[i];
      // Stationary defense turrets sweep a sentry radar arc when idle, and lock onto smoothed turret angle in combat!
      final isSentryTurret = !spec.isMainBase &&
          !spec.isEnergyCrystal &&
          !spec.id.startsWith('rea_');
      final effectiveTurretYaw = isSentryTurret ? _visualTurretYaw[i] : angle;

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
        isFiring: isFiring,
        recoilProgress: recoilProgress,
        windQ: windQ,
      );

      if (!building && isSelected && spec.producesIds.isNotEmpty) {
        final rx = Fix32.fromRaw(simWorld.rallyXRaw[i]).toDouble() * cellSize;
        final ry = Fix32.fromRaw(simWorld.rallyYRaw[i]).toDouble() * cellSize;
        canvas.drawLine(Offset(px, py), Offset(rx, ry), _rallyLinePaint);
        Iso3D.fillCircle(canvas, Offset(rx, ry), 4.2, const Color(0xFFFACC15));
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
        heroMounted: simWorld.heroMounted[i] != 0,
        heroHasUltimate: simWorld.heroUltimateEquipped[i] != 0,
        abilityReady: simWorld.abilityCooldownLeft[i] == 0,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: i,
        drawGroundShadow: !isAir,
        isFiring: isFiring,
        recoilProgress: recoilProgress,
      );

      // Active 3D plasma welding beam & spark shower when Builder/Hero is assembling a nearby structure!
      if (order == EntityOrder.constructStructure) {
        final bSlot = simWorld.findSlotByEntityId(simWorld.targetEntityIds[i]);
        if (bSlot >= 0 && simWorld.underConstruction[bSlot] != 0) {
          final bSpec = catalog.byIndex(simWorld.specIndices[bSlot]);
          final bx = Fix32.fromRaw(simWorld.posXRaw[bSlot]).toDouble() * cellSize;
          final by = Fix32.fromRaw(simWorld.posYRaw[bSlot]).toDouble() * cellSize;
          final reachPx =
              ((bSpec.collisionRadiusMilliCells + spec.collisionRadiusMilliCells + 1500) /
                      1000.0) *
                  cellSize;
          if ((Offset(bx, by) - Offset(px, py)).distance <= reachPx) {
            final totalB = math.max(1, simWorld.constructionTotalTicks[bSlot]);
            final pctB = 1.0 - (simWorld.constructionTicksLeft[bSlot] / totalB).clamp(0.0, 1.0);
            final weldY = by - (6.0 + pctB * radius * 1.45);
            final sparkJitter = math.sin(_visualTime * 28.0 + i) * 4.5;
            final targetPt = Offset(bx + sparkJitter, weldY);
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

    // Elevated Shield & Health bar above 3D roof/altitude
    if (spec.isCommander ||
        simWorld.hp[i] < simWorld.maxHp[i] ||
        simWorld.shield[i] < simWorld.maxShield[i] ||
        isSelected) {
      final barW = math.max(24.0, radius * 2.05);
      final barX = px - barW * 0.5;
      final heightOffset = isAir
          ? (spec.isCommander ? radius * 1.82 + 20.0 : radius + 26.0)
          : (spec.isStructure
              ? radius * 1.38 + 8.0
              : (isGroundMountedHero
                  ? radius * 2.04 + 12.0
                  : (spec.isCommander
                      ? radius * 1.70 + 10.0
                      : radius * 1.15 + 8.0)));
      final barY = py - heightOffset;

      if (simWorld.maxShield[i] > 0) {
        canvas.drawRect(Rect.fromLTWH(barX, barY - 3.6, barW, 2.6), _hpBgPaint);
        canvas.drawRect(
          Rect.fromLTWH(barX, barY - 3.6, barW * shieldRatio, 2.6),
          _shieldFillPaint,
        );
      }
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 3.4), _hpBgPaint);
      canvas.drawRect(
        Rect.fromLTWH(barX, barY, barW * hpRatio, 3.4),
        _hpFillPaint,
      );
    }
  }
}
