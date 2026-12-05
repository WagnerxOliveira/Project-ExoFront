import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../services/tactical_audio_service.dart';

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
  final String? selectedTitle;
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
  final bool isReplay;
  final double playbackSpeed;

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
    this.selectedTitle,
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
    this.isReplay = false,
    this.playbackSpeed = 1.0,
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

  final Set<int> selectedEntityIds = <int>{};
  final Map<int, Set<int>> controlGroups = <int, Set<int>>{
    1: <int>{},
    2: <int>{},
    3: <int>{},
    4: <int>{},
  };
  final List<OrderPing> _pings = <OrderPing>[];
  final List<CombatLightningAlert> combatAlerts = <CombatLightningAlert>[];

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
  double cellSize = 28.0;
  Offset cameraOriginPx = const Offset(-40, -40);

  // Drag selection box in screen coordinates
  Offset? dragSelectStartScreen;
  Offset? dragSelectCurrentScreen;

  // Keyboard pan velocity
  Offset keyboardPanDir = Offset.zero;

  // Pre-allocated reusable paints for high-FPS zero-jank rendering
  final Paint _outerVoidPaint = Paint()..color = const Color(0xFF051314);
  final Paint _gridPaint = Paint()
    ..color = const Color(0x0E67F3FF)
    ..strokeWidth = 0.8;
  final Paint _borderPaint = Paint()
    ..color = const Color(0x6610B981)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  final Paint _airShadowPaint = Paint()..color = const Color(0x55000000);
  final Paint _groundShadowPaint = Paint()..color = const Color(0x40020806);
  final Paint _fogUnexploredPaint = Paint()..color = const Color(0xD8030A10);
  final Paint _fogExploredPaint = Paint()..color = const Color(0x62051218);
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

  ExoFrontFlameGame({
    required this.catalog,
    this.mapId = 'terra_3021_nexus',
    this.localTeam = SimulationWorld.team0,
    this.playerFaction = FactionId.solarHuman,
    this.enemyFaction = FactionId.phageVirus,
    this.rngSeed = 302101,
    this.aiDifficulty = AiDifficulty.veteran,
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
    _selectInitialHeroAndSquad();
  }

  bool get isReplayMode => replay != null;

  double get visualTime => _visualTime;

  @override
  void onMount() {
    super.onMount();
    if (!_isPaused && !isReplayMode) {
      audio.startBattleMusic();
    }
    _publishHudTelemetry();
  }

  @override
  void onRemove() {
    audio.stopBattleMusic();
    super.onRemove();
  }

  void _selectInitialHeroAndSquad() {
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
      cellSize = (isNowLandscape && size.y < 460) ? 24.0 : 28.0;
      centerCameraOnTeamBase(localTeam);
    } else {
      _clampCamera();
    }
  }

  void centerCameraOnTeamBase(int teamId) {
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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

  void panCameraByScreenDelta(Offset screenDelta) {
    cameraOriginPx -= screenDelta;
    _clampCamera();
  }

  void zoomAtScreenPoint(double scaleFactor, Offset focalScreen) {
    final beforeWorld = screenToWorldCell(focalScreen);
    cellSize = (cellSize * scaleFactor).clamp(14.0, 56.0);
    cameraOriginPx =
        Offset(beforeWorld.dx * cellSize, beforeWorld.dy * cellSize) -
            focalScreen;
    _clampCamera();
  }

  void centerCameraOnWorldCell(double wx, double wy) {
    if (!hasLayout) return;
    cameraOriginPx = Offset(
      wx * cellSize - size.x * 0.5,
      wy * cellSize - size.y * 0.5,
    );
    _clampCamera();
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
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
      final screenPt = worldCellToScreen(wx, wy);
      if (rect.contains(screenPt)) {
        final spec = catalog.byIndex(simWorld.specIndices[i]);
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

    if (!forceAttackMove && screenPosForHit != null) {
      final hitSlot =
          _pickEntityAtScreen(screenPosForHit, radiusTolerancePx: 22.0);
      if (hitSlot >= 0) {
        final hitSpec = catalog.byIndex(simWorld.specIndices[hitSlot]);
        final isAssistConstruction = simWorld.teamIds[hitSlot] == localTeam &&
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
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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

  int _pickEntityAtScreen(Offset screenPos, {double radiusTolerancePx = 20.0}) {
    var bestSlot = -1;
    var bestDist = radiusTolerancePx;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isObstacle) continue;
      if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) {
        continue;
      }
      final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
      final pos = worldCellToScreen(wx, wy);
      final hitRadius =
          (spec.collisionRadiusMilliCells / 1000.0) * cellSize + 8.0;
      final d = (pos - screenPos).distance;
      if (d <= math.max(bestDist, hitRadius)) {
        bestDist = d;
        bestSlot = i;
      }
    }
    return bestSlot;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _visualTime += dt.clamp(0.0, 0.1);

    if (keyboardPanDir != Offset.zero) {
      cameraOriginPx += keyboardPanDir * (500.0 * dt);
      _clampCamera();
    }

    for (var i = _pings.length - 1; i >= 0; i--) {
      _pings[i].ttl -= dt;
      if (_pings[i].ttl <= 0) {
        _pings.removeAt(i);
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

    selectedEntityIds
        .removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
    for (final bucket in controlGroups.values) {
      bucket.removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);
    }

    if (stepped && simWorld.currentTick % 2 == 0) {
      _publishHudTelemetry();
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
          if (!isVisible) break;
          audio.play(TacticalSfx.explosion);
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: const Color(0xFFF97316),
            maxRadiusPx: ev.radius.toDouble() * cellSize,
            totalTtl: 0.48,
          ));

        case SimEventType.abilityPulse:
          if (!isVisible) break;
          audio.play(TacticalSfx.abilityNova);
          final fac = simWorld.factionOfTeam(ev.teamId);
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: AppConfig.factionPrimaryColor(fac),
            maxRadiusPx: ev.radius.toDouble() * cellSize,
            totalTtl: 0.85,
          ));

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
          if (isVisible) {
            _pings.add(OrderPing(
              worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
              color: const Color(0xFFFF3D71),
              maxRadiusPx: ev.radius.toDouble() * cellSize * 0.9,
              totalTtl: 0.44,
            ));
          }

        case SimEventType.unitTrained:
          break;
      }
    }
  }

  void _publishHudTelemetry() {
    String? title;
    int? structId;
    var producible = const <String>[];
    var buildable = const <String>[];
    var qCount = 0;

    if (selectedEntityIds.length == 1) {
      final onlyId = selectedEntityIds.first;
      final slot = simWorld.findSlotByEntityId(onlyId);
      if (slot >= 0) {
        final spec = catalog.byIndex(simWorld.specIndices[slot]);
        title = spec.name;
        structId = onlyId;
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

    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
      selectedTitle: title,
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
      stateHashHex: simWorld.stateHashHex,
      matchStatus: simWorld.matchStatus,
      isReplay: isReplayMode,
      playbackSpeed: playbackSpeed,
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _outerVoidPaint);

    canvas.save();
    canvas.translate(-cameraOriginPx.dx, -cameraOriginPx.dy);

    final mapW = simWorld.mapWidth * cellSize;
    final mapH = simWorld.mapHeight * cellSize;

    // 1. Lush Earth 3021 Living Meadow, Photon Bridges & Swaying Bioluminescent Grasses
    _renderEarth3021Ground(canvas, mapW, mapH);

    // 2. Discreet Animated Veins of Technology (Blue, Green & Yellow Electric Currents)
    _renderTerraVeins(canvas);

    // 3. Render Ground & Structure Entities first, then Aerial/Floating Units on top
    for (var layer = 0; layer < 2; layer++) {
      final renderAir = layer == 1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (simWorld.active[i] == 0) continue;
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        final isAir = spec.isFlying ||
            (spec.isCommander && simWorld.heroMounted[i] != 0 && _factionMountFlies(simWorld.teamIds[i]));
        if (isAir != renderAir) continue;
        if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) {
          continue;
        }
        _renderEntity(canvas, i, spec, isAir: isAir);
      }
    }

    // 4. Render Active Projectiles & Legendary Ultimate Beams
    _renderProjectiles(canvas);

    // 5. Render Fog of War Shroud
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

      for (var cy = minCy; cy <= maxCy; cy++) {
        for (var cx = minCx; cx <= maxCx; cx++) {
          final fog = simWorld.cellFogState(localTeam, cx, cy);
          if (fog == SimulationWorld.fogVisible) continue;
          final cellRect = Rect.fromLTWH(
            cx * cellSize,
            cy * cellSize,
            cellSize + 0.6,
            cellSize + 0.6,
          );
          canvas.drawRect(
            cellRect,
            fog == SimulationWorld.fogUnexplored
                ? _fogUnexploredPaint
                : _fogExploredPaint,
          );
        }
      }
    }

    // 6. Render Placement Ghost & Highlight Free Crystal Sockets when plugging a Crystal!
    _renderPlacementPreview(canvas);

    // 7. Render Order Rings, Ability Shockwaves & Explosions
    for (final ping in _pings) {
      final pScreen = Offset(
        ping.worldCell.dx * cellSize,
        ping.worldCell.dy * cellSize,
      );
      final progress = (1.0 - ping.ttl / ping.totalTtl).clamp(0.0, 1.0);
      final ringPaint = Paint()
        ..color =
            ping.color.withValues(alpha: (1.0 - progress).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawCircle(pScreen, 6.0 + progress * ping.maxRadiusPx, ringPaint);
    }

    // 8. Render Flashing Lightning Bolts (`⚡`) wherever units or bases are under attack!
    _renderCombatLightningBolts(canvas);

    canvas.restore();

    // 9. Screen-Space Selection Box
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

  void _renderEarth3021Ground(Canvas canvas, double mapW, double mapH) {
    final mapRect = Rect.fromLTWH(0, 0, mapW, mapH);

    // Lush Verdant Earth 3021 Base Gradient
    final baseShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        Color(0xFF0E2C23),
        Color(0xFF143E2F),
        Color(0xFF113732),
        Color(0xFF0D2A29),
      ],
    ).createShader(mapRect);
    canvas.drawRect(mapRect, Paint()..shader = baseShader);

    // Sunlit Emerald Meadow Glades
    final meadowPaint1 = Paint()..color = const Color(0x381D6344);
    final meadowPaint2 = Paint()..color = const Color(0x28228B57);
    for (final glade in const <(double, double, double)>[
      (10, 21, 9.5),
      (54, 21, 9.5),
      (32, 21, 8.2),
      (16, 10, 6.5),
      (16, 33, 6.5),
      (48, 10, 6.5),
      (48, 33, 6.5),
    ]) {
      final c = Offset(glade.$1 * cellSize, glade.$2 * cellSize);
      canvas.drawCircle(c, glade.$3 * cellSize, meadowPaint1);
      canvas.drawCircle(c, glade.$3 * cellSize * 0.62, meadowPaint2);
    }

    // Central Photon Walkway Bridge between Northern & Southern Crystal Lakes
    final bridgeRect = Rect.fromCenter(
      center: Offset(32 * cellSize, 21 * cellSize),
      width: 11.5 * cellSize,
      height: 5.2 * cellSize,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bridgeRect, Radius.circular(cellSize * 0.8)),
      Paint()..color = const Color(0x551E3A4C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bridgeRect, Radius.circular(cellSize * 0.8)),
      Paint()
        ..color = const Color(0x4400E5FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Delicate Tactical Grid
    for (var x = 0; x <= simWorld.mapWidth; x += 2) {
      final px = x * cellSize;
      canvas.drawLine(Offset(px, 0), Offset(px, mapH), _gridPaint);
    }
    for (var y = 0; y <= simWorld.mapHeight; y += 2) {
      final py = y * cellSize;
      canvas.drawLine(Offset(0, py), Offset(mapW, py), _gridPaint);
    }

    // Visible Viewport Culling for Swaying Grasses & Bioluminescent Flora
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

    final grassPaintA = Paint()
      ..color = const Color(0x8822C55E)
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round;
    final grassPaintB = Paint()
      ..color = const Color(0x7034D399)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final pollenCyan = Paint()..color = const Color(0x8867F3FF);
    final pollenGold = Paint()..color = const Color(0x88FDE047);

    for (var cy = minCy; cy <= maxCy; cy += 2) {
      for (var cx = minCx; cx <= maxCx; cx += 2) {
        final hash = ((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF;
        if (hash % 3 == 0) continue;
        final gx = (cx + ((hash & 0xFF) / 255.0 - 0.5) * 1.1) * cellSize;
        final gy = (cy + (((hash >> 8) & 0xFF) / 255.0 - 0.5) * 1.1) * cellSize;
        final sway =
            math.sin(_visualTime * 1.9 + (cx * 0.4) + (cy * 0.3)) * 2.4;
        final h = cellSize * 0.24;

        canvas.drawLine(
          Offset(gx, gy),
          Offset(gx - 2.2 + sway, gy - h),
          grassPaintA,
        );
        canvas.drawLine(
          Offset(gx + 2.5, gy + 0.8),
          Offset(gx + 4.0 + sway, gy - h * 0.85),
          grassPaintB,
        );
        if (hash % 11 == 0) {
          canvas.drawCircle(
            Offset(gx + sway * 0.6, gy - h * 1.05),
            1.35,
            (hash.isEven) ? pollenCyan : pollenGold,
          );
        }
      }
    }

    canvas.drawRect(mapRect, _borderPaint);
  }

  /// Renders discreet sub-crustal Veins of Technology with animated blue, green, and yellow
  /// electric currents flowing across the floor of Earth 3021.
  void _renderTerraVeins(Canvas canvas) {
    final groovePaint = Paint()
      ..color = const Color(0x5506131F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (var segIdx = 0; segIdx < Earth3021MapLayout.veinSegments.length; segIdx++) {
      final seg = Earth3021MapLayout.veinSegments[segIdx];
      final pts = seg.waypoints;
      if (pts.length < 2) continue;

      final Color veinColor = switch (seg.channel) {
        VeinCurrentChannel.cyanNoosphere => const Color(0xFF00E5FF),
        VeinCurrentChannel.emeraldBiogenesis => const Color(0xFF10B981),
        VeinCurrentChannel.solarMatter => const Color(0xFFFACC15),
      };

      final path = Path()
        ..moveTo(pts.first.$1 * cellSize, pts.first.$2 * cellSize);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].$1 * cellSize, pts[i].$2 * cellSize);
      }

      // Discreet recessed technological conduit + soft baseline glow
      canvas.drawPath(path, groovePaint);
      canvas.drawPath(
        path,
        Paint()
          ..color = veinColor.withValues(alpha: 0.20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Animated discreet electric pulses gliding along each segment!
      for (var i = 0; i < pts.length - 1; i++) {
        final a = Offset(pts[i].$1 * cellSize, pts[i].$2 * cellSize);
        final b = Offset(pts[i + 1].$1 * cellSize, pts[i + 1].$2 * cellSize);
        final delta = b - a;
        final len = delta.distance;
        if (len < 1.0) continue;
        final dir = delta / len;
        final perp = Offset(-dir.dy, dir.dx);

        for (var pulseIdx = 0; pulseIdx < 2; pulseIdx++) {
          final rawPhase =
              (_visualTime * 0.42 + i * 0.27 + pulseIdx * 0.5 + segIdx * 0.13);
          final t = rawPhase - rawPhase.floorToDouble();
          final head = a + delta * t;
          final tailT = (t - 0.14).clamp(0.0, 1.0);
          final tail = a + delta * tailT;
          final mid = (head + tail) * 0.5 +
              perp * (math.sin(_visualTime * 14.0 + i + pulseIdx) * 1.8);

          // Soft outer electric halo
          final sparkPath = Path()
            ..moveTo(tail.dx, tail.dy)
            ..quadraticBezierTo(mid.dx, mid.dy, head.dx, head.dy);
          canvas.drawPath(
            sparkPath,
            Paint()
              ..color = veinColor.withValues(alpha: 0.24)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.2
              ..strokeCap = StrokeCap.round,
          );
          // Crisp electric filament core
          canvas.drawPath(
            sparkPath,
            Paint()
              ..color = veinColor.withValues(alpha: 0.72)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawCircle(
            head,
            2.1,
            Paint()..color = Colors.white.withValues(alpha: 0.78),
          );
        }
      }
    }
  }

  void _renderPlacementPreview(Canvas canvas) {
    final specId = pendingBuildSpecId;
    if (specId == null) return;
    final placingCrystal =
        catalog.containsId(specId) && catalog.byId(specId).isEnergyCrystal;

    // Highlight all free Crystal Sockets with pulsing golden-emerald beacons!
    if (placingCrystal) {
      final pulse = 0.55 + 0.45 * math.sin(_visualTime * 6.0);
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (simWorld.active[i] == 0) continue;
        final s = catalog.byIndex(simWorld.specIndices[i]);
        if (!s.isResource) continue;
        final sx = Fix32.fromRaw(simWorld.posXRaw[i]).toIntRound();
        final sy = Fix32.fromRaw(simWorld.posYRaw[i]).toIntRound();
        if (simWorld.findSnapCrystalSocket(sx, sy, maxDistMilli: 500) == null) {
          continue;
        }
        canvas.drawCircle(
          Offset(sx * cellSize, sy * cellSize),
          cellSize * (1.25 + pulse * 0.25),
          Paint()
            ..color = const Color(0xFFFACC15).withValues(alpha: 0.35 + pulse * 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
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
    final ghostRect = Rect.fromCenter(
      center: Offset(gx * cellSize, gy * cellSize),
      width: cellSize * 2.6,
      height: cellSize * 2.6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ghostRect, const Radius.circular(8)),
      Paint()..color = ghostColor.withValues(alpha: 0.28),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ghostRect, const Radius.circular(8)),
      Paint()
        ..color = ghostColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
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
      canvas.drawCircle(
        Offset(px, py),
        (alert.isBase ? 15.0 : 11.0) * (flashOn ? 1.15 : 0.85),
        Paint()
          ..color = (alert.isBase
                  ? const Color(0xFFFF3D71)
                  : const Color(0xFFFACC15))
              .withValues(alpha: flashOn ? 0.36 : 0.14),
      );

      if (!flashOn && alert.ttl < 2.2) continue;

      final bolt = Path()
        ..moveTo(px + 2.5 * scale, py - 9.5 * scale)
        ..lineTo(px - 4.5 * scale, py + 0.5 * scale)
        ..lineTo(px + 0.5 * scale, py + 0.5 * scale)
        ..lineTo(px - 2.5 * scale, py + 9.5 * scale)
        ..lineTo(px + 5.0 * scale, py - 1.0 * scale)
        ..lineTo(px + 0.2 * scale, py - 1.0 * scale)
        ..close();

      canvas.drawPath(
        bolt,
        Paint()
          ..color = const Color(0xFF991B1B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      canvas.drawPath(
        bolt,
        Paint()
          ..color = alert.isBase
              ? const Color(0xFFFFE4E6)
              : const Color(0xFFFDE047),
      );
    }
  }

  void _renderProjectiles(Canvas canvas) {
    for (var p = 0; p < SimulationWorld.maxProjectiles; p++) {
      if (simWorld.projActive[p] == 0) continue;
      final wx = Fix32.fromRaw(simWorld.projXRaw[p]).toDouble();
      final wy = Fix32.fromRaw(simWorld.projYRaw[p]).toDouble();
      if (!revealAllFog &&
          simWorld.cellFogState(localTeam, wx.floor(), wy.floor()) !=
              SimulationWorld.fogVisible) {
        continue;
      }
      final px = wx * cellSize;
      final py = wy * cellSize;
      final pSpec = catalog.byIndex(simWorld.projSpecIndex[p]);
      final isUlt = pSpec.id.startsWith('prj_ult_');
      final isSplash = simWorld.projSplashMilli[p] > 0;
      final fac = simWorld.factionOfTeam(simWorld.projTeam[p]);
      final primary = AppConfig.factionPrimaryColor(fac);
      final accent = AppConfig.factionAccentColor(fac);

      if (isUlt) {
        final sx = Fix32.fromRaw(simWorld.projStartXRaw[p]).toDouble() * cellSize;
        final sy = Fix32.fromRaw(simWorld.projStartYRaw[p]).toDouble() * cellSize;
        canvas.drawLine(
          Offset(sx, sy),
          Offset(px, py),
          Paint()
            ..color = accent.withValues(alpha: 0.42)
            ..strokeWidth = 5.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(px, py), 7.2, Paint()..color = accent);
        canvas.drawCircle(Offset(px, py), 3.6, Paint()..color = Colors.white);
      } else {
        canvas.drawCircle(
          Offset(px, py),
          isSplash ? 5.4 : 3.5,
          Paint()..color = primary,
        );
        canvas.drawCircle(
          Offset(px, py),
          isSplash ? 2.6 : 1.7,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  void _renderEntity(
    Canvas canvas,
    int i,
    GameObjectSpec spec, {
    required bool isAir,
  }) {
    final px = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble() * cellSize;
    final py = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble() * cellSize;
    final radius =
        math.max(7.0, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
    final id = simWorld.entityIds[i];
    final team = simWorld.teamIds[i];
    final isSelected = selectedEntityIds.contains(id);

    if (spec.isObstacle) {
      _renderEarth3021Obstacle(canvas, spec.id, px, py, radius);
      return;
    }

    if (spec.isResource) {
      _renderCrystalSocket(canvas, px, py, radius);
      return;
    }

    if (isSelected) {
      canvas.drawCircle(Offset(px, py), radius + 5.5, _selectRingPaint);
    }

    final faction = simWorld.factionOfTeam(team);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final fillPaint = Paint()..color = primary;
    final accentPaint = Paint()..color = accent;

    final fx = Fix32.fromRaw(simWorld.facingXRaw[i]).toDouble();
    final fy = Fix32.fromRaw(simWorld.facingYRaw[i]).toDouble();
    final angle = math.atan2(fy, fx);

    if (spec.isStructure) {
      _renderFactionStructure(
        canvas,
        i,
        spec,
        faction,
        px,
        py,
        radius,
        angle,
        primary,
        accent,
        isSelected,
      );
    } else if (spec.isCommander) {
      _renderSovereignHero(
        canvas,
        i,
        spec,
        faction,
        px,
        py,
        radius,
        angle,
        primary,
        accent,
        isAir: isAir,
      );
    } else if (spec.isMount) {
      _renderUniqueMount(
        canvas,
        faction,
        px,
        py,
        radius,
        angle,
        primary,
        accent,
        isAir: isAir,
      );
    } else if (spec.isMonster) {
      _renderUniqueMonster(
        canvas,
        faction,
        px,
        py,
        radius,
        angle,
        primary,
        accent,
      );
    } else if (spec.isMachine) {
      _renderUniqueMachine(
        canvas,
        spec,
        faction,
        px,
        py,
        radius,
        angle,
        primary,
        accent,
        isAir: isAir,
      );
    } else {
      // Secondary Constructor
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(px + 2, py + 4),
          width: radius * 1.6,
          height: radius * 1.1,
        ),
        _groundShadowPaint,
      );
      canvas.drawCircle(Offset(px, py), radius * 0.92, fillPaint);
      canvas.drawCircle(Offset(px, py), radius * 0.52, accentPaint);
      canvas.drawCircle(
        Offset(px + math.cos(angle) * radius * 0.55, py + math.sin(angle) * radius * 0.55),
        2.5,
        Paint()..color = Colors.white,
      );
    }

    // Shield & Health bar above damaged, Hero, or selected entities
    if (spec.isCommander ||
        simWorld.hp[i] < simWorld.maxHp[i] ||
        simWorld.shield[i] < simWorld.maxShield[i] ||
        isSelected) {
      final barW = math.max(24.0, radius * 2.1);
      final barX = px - barW * 0.5;
      final barY = py - radius - (spec.isCommander ? 13.0 : 9.0);

      if (simWorld.maxShield[i] > 0) {
        final sRatio =
            (simWorld.shield[i] / simWorld.maxShield[i]).clamp(0.0, 1.0);
        canvas.drawRect(Rect.fromLTWH(barX, barY - 3.6, barW, 2.6), _hpBgPaint);
        canvas.drawRect(
          Rect.fromLTWH(barX, barY - 3.6, barW * sRatio, 2.6),
          _shieldFillPaint,
        );
      }
      final hpRatio = (simWorld.hp[i] / simWorld.maxHp[i]).clamp(0.0, 1.0);
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 3.4), _hpBgPaint);
      canvas.drawRect(
        Rect.fromLTWH(barX, barY, barW * hpRatio, 3.4),
        _hpFillPaint,
      );
    }
  }

  void _renderEarth3021Obstacle(
    Canvas canvas,
    String specId,
    double px,
    double py,
    double r,
  ) {
    switch (specId) {
      case 'obs_crystal_water':
        final ripple = 1.0 + 0.05 * math.sin(_visualTime * 2.4 + px * 0.05);
        final rect = Rect.fromCenter(
          center: Offset(px, py),
          width: r * 2.55 * ripple,
          height: r * 2.15 * ripple,
        );
        canvas.drawOval(rect.inflate(3), Paint()..color = const Color(0x5510B981));
        canvas.drawOval(rect, Paint()..color = const Color(0xCC0284C7));
        canvas.drawOval(rect.deflate(4), Paint()..color = const Color(0xCC0EA5E9));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(px - r * 0.25, py - r * 0.22),
            width: r * 0.9,
            height: r * 0.45,
          ),
          Paint()..color = const Color(0x88BAE6FD),
        );

      case 'obs_techno_tree':
        final sway = math.sin(_visualTime * 1.5 + px * 0.03) * 1.8;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(px + 5, py + 6),
            width: r * 2.1,
            height: r * 1.35,
          ),
          _groundShadowPaint,
        );
        canvas.drawCircle(
          Offset(px, py + 2),
          r * 0.34,
          Paint()..color = const Color(0xFF3F2E21),
        );
        canvas.drawCircle(
          Offset(px + sway * 0.5, py - 2),
          r * 1.05,
          Paint()..color = const Color(0xFF065F46),
        );
        canvas.drawCircle(
          Offset(px - r * 0.22 + sway, py - r * 0.25),
          r * 0.78,
          Paint()..color = const Color(0xFF059669),
        );
        canvas.drawCircle(
          Offset(px + r * 0.22 + sway, py - r * 0.18),
          r * 0.68,
          Paint()..color = const Color(0xFF10B981),
        );
        // Bioluminescent buds
        canvas.drawCircle(
          Offset(px - r * 0.3 + sway, py - r * 0.35),
          2.2,
          Paint()..color = const Color(0xFF67F3FF),
        );
        canvas.drawCircle(
          Offset(px + r * 0.28 + sway, py - r * 0.1),
          2.0,
          Paint()..color = const Color(0xFFA3E635),
        );

      case 'obs_habitat_dome_3021':
        // Futuristic 3021 Solar Pearl House / Villa Dome
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(px + 4, py + 6),
            width: r * 2.2,
            height: r * 1.5,
          ),
          _groundShadowPaint,
        );
        canvas.drawCircle(
          Offset(px, py),
          r * 1.08,
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawCircle(
          Offset(px, py - 1.5),
          r * 0.88,
          Paint()..color = const Color(0xFFE2E8F0),
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(px, py - 1.5), radius: r * 0.65),
          0,
          math.pi,
          false,
          Paint()
            ..color = const Color(0xFFFACC15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        canvas.drawCircle(
          Offset(px - r * 0.24, py - r * 0.32),
          r * 0.24,
          Paint()..color = const Color(0xFF38BDF8),
        );

      case 'obs_tech_arch_3021':
      default:
        // 3021 Quantum Resonance Archway
        final pulse = 0.65 + 0.35 * math.sin(_visualTime * 3.8 + py);
        final rect = Rect.fromCenter(
          center: Offset(px, py),
          width: r * 2.0,
          height: r * 1.5,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawArc(
          rect.inflate(2),
          math.pi * 0.9,
          math.pi * 1.2,
          false,
          Paint()
            ..color = const Color(0xFF00E5FF).withValues(alpha: pulse)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );
        canvas.drawCircle(
          Offset(px, py),
          r * 0.36,
          Paint()..color = const Color(0xFFFACC15).withValues(alpha: pulse),
        );
    }
  }

  void _renderCrystalSocket(Canvas canvas, double px, double py, double r) {
    final pulse = 0.6 + 0.4 * math.sin(_visualTime * 3.2 + px * 0.1);
    canvas.drawCircle(
      Offset(px, py),
      r * 1.25,
      Paint()..color = const Color(0x2800E5FF),
    );
    canvas.drawCircle(
      Offset(px, py),
      r * 0.95,
      Paint()
        ..color = const Color(0xFFFACC15).withValues(alpha: 0.55 * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final diamond = Path()
      ..moveTo(px, py - r * 0.68)
      ..lineTo(px + r * 0.68, py)
      ..lineTo(px, py + r * 0.68)
      ..lineTo(px - r * 0.68, py)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.65),
    );
    canvas.drawCircle(
      Offset(px, py),
      r * 0.25,
      Paint()..color = const Color(0xFF67F3FF),
    );
  }

  void _renderFactionStructure(
    Canvas canvas,
    int i,
    GameObjectSpec spec,
    FactionId faction,
    double px,
    double py,
    double radius,
    double angle,
    Color primary,
    Color accent,
    bool isSelected,
  ) {
    final building = simWorld.underConstruction[i] != 0;

    if (spec.isEnergyCrystal && !building) {
      // Radiant Plugged Energy Crystal pulsing with Mana!
      final pulse = 0.75 + 0.25 * math.sin(_visualTime * 4.5 + i);
      canvas.drawCircle(
        Offset(px, py),
        radius * 1.45 * pulse,
        Paint()..color = primary.withValues(alpha: 0.24),
      );
      final prism = Path()
        ..moveTo(px, py - radius * 1.35)
        ..lineTo(px + radius * 0.85, py - radius * 0.2)
        ..lineTo(px + radius * 0.55, py + radius * 0.95)
        ..lineTo(px - radius * 0.55, py + radius * 0.95)
        ..lineTo(px - radius * 0.85, py - radius * 0.2)
        ..close();
      canvas.drawPath(prism, Paint()..color = primary);
      canvas.drawPath(
        prism,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(Offset(px, py - radius * 0.15), radius * 0.35, Paint()..color = accent);
      return;
    }

    final rect = Rect.fromCenter(
      center: Offset(px, py),
      width: radius * 2.15,
      height: radius * 2.15,
    );

    if (building) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = primary.withValues(alpha: 0.25),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()
          ..color = const Color(0xFF10B981)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      final total = math.max(1, simWorld.constructionTotalTicks[i]);
      final pct =
          1.0 - (simWorld.constructionTicksLeft[i] / total).clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(px, py), radius: radius + 6),
        -math.pi / 2,
        math.pi * 2 * pct,
        false,
        Paint()
          ..color = const Color(0xFF10B981)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
      return;
    }

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px + 4, py + 6),
        width: radius * 2.3,
        height: radius * 1.8,
      ),
      _groundShadowPaint,
    );

    // Custom architectural geometry for Main Bases vs Tactical Weapons
    if (spec.isMainBase) {
      final sides = switch (faction) {
        FactionId.solarHuman => 8,
        FactionId.axiomMachine => 4,
        FactionId.chromeCyborg => 6,
        FactionId.astralAlien => 3,
        FactionId.gaiaMonster => 7,
        FactionId.phageVirus => 5,
        FactionId.neutral => 6,
      };
      final poly = Path();
      for (var k = 0; k < sides; k++) {
        final a = -math.pi / 2 + (2 * math.pi * k) / sides;
        final vx = px + math.cos(a) * radius * 1.18;
        final vy = py + math.sin(a) * radius * 1.18;
        if (k == 0) {
          poly.moveTo(vx, vy);
        } else {
          poly.lineTo(vx, vy);
        }
      }
      poly.close();
      canvas.drawPath(poly, Paint()..color = const Color(0xFF0F172A));
      canvas.drawPath(
        poly,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
      canvas.drawCircle(Offset(px, py), radius * 0.62, Paint()..color = primary);
      canvas.drawCircle(Offset(px, py), radius * 0.32, Paint()..color = accent);
    } else {
      // Tactical Field Weapon Turret
      canvas.drawCircle(Offset(px, py), radius * 0.95, Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(
        Offset(px, py),
        radius * 0.95,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      canvas.drawCircle(Offset(px, py), radius * 0.48, Paint()..color = accent);
      if (spec.canAttack) {
        final barrelEnd = Offset(
          px + math.cos(angle) * (radius * 1.25),
          py + math.sin(angle) * (radius * 1.25),
        );
        canvas.drawLine(
          Offset(px, py),
          barrelEnd,
          Paint()
            ..color = Colors.white
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (isSelected && spec.producesIds.isNotEmpty) {
      final rx = Fix32.fromRaw(simWorld.rallyXRaw[i]).toDouble() * cellSize;
      final ry = Fix32.fromRaw(simWorld.rallyYRaw[i]).toDouble() * cellSize;
      canvas.drawLine(Offset(px, py), Offset(rx, ry), _rallyLinePaint);
      canvas.drawCircle(
        Offset(rx, ry),
        4.2,
        Paint()..color = const Color(0xFFFACC15),
      );
    }

    final prodIdx = simWorld.producingSpecIndex[i];
    if (prodIdx >= 0) {
      final prodSpec = catalog.byIndex(prodIdx);
      final progress = 1.0 -
          (simWorld.productionTicksLeft[i] / math.max(1, prodSpec.buildTicks));
      canvas.drawArc(
        Rect.fromCircle(center: Offset(px, py), radius: radius + 7),
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    }
  }

  void _renderSovereignHero(
    Canvas canvas,
    int i,
    GameObjectSpec spec,
    FactionId faction,
    double px,
    double py,
    double radius,
    double angle,
    Color primary,
    Color accent, {
    required bool isAir,
  }) {
    final mounted = simWorld.heroMounted[i] != 0;
    final hasUlt = simWorld.heroUltimateEquipped[i] != 0;
    final abilityReady = simWorld.abilityCooldownLeft[i] == 0;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px + (isAir ? 6 : 3), py + (isAir ? 9 : 5)),
        width: radius * 2.0,
        height: radius * 1.2,
      ),
      isAir ? _airShadowPaint : _groundShadowPaint,
    );

    // Sovereign Crown Halo
    if (abilityReady) {
      canvas.drawCircle(
        Offset(px, py),
        radius * 1.55,
        Paint()
          ..color = accent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(angle);

    // If mounted on Unique Steed, draw glowing Mount Wings / Chassis underneath Hero!
    if (mounted) {
      final steedWings = Path()
        ..moveTo(radius * 0.6, 0)
        ..lineTo(-radius * 0.9, radius * 1.55)
        ..lineTo(-radius * 1.35, 0)
        ..lineTo(-radius * 0.9, -radius * 1.55)
        ..close();
      canvas.drawPath(steedWings, Paint()..color = accent.withValues(alpha: 0.72));
    }

    // Sovereign Royal Armor Silhouette
    final body = Path()
      ..moveTo(radius * 1.35, 0)
      ..lineTo(radius * 0.15, radius * 1.05)
      ..lineTo(-radius * 1.15, radius * 0.72)
      ..lineTo(-radius * 0.75, 0)
      ..lineTo(-radius * 1.15, -radius * 0.72)
      ..lineTo(radius * 0.15, -radius * 1.05)
      ..close();
    canvas.drawPath(body, Paint()..color = primary);
    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(Offset.zero, radius * 0.46, Paint()..color = accent);

    // Legendary Ultimate Weapon blazing in the Hero's grasp!
    if (hasUlt) {
      canvas.drawLine(
        Offset(radius * 0.2, 0),
        Offset(radius * 2.15, 0),
        Paint()
          ..color = const Color(0xFFFACC15)
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(radius * 2.15, 0),
        4.2,
        Paint()..color = Colors.white,
      );
    }

    canvas.restore();

    // Crafting progress ring when Hero is forging Mount, Monster, Machine, or Ultimate Weapon
    final prodIdx = simWorld.producingSpecIndex[i];
    if (prodIdx >= 0) {
      final prodSpec = catalog.byIndex(prodIdx);
      final progress = 1.0 -
          (simWorld.productionTicksLeft[i] / math.max(1, prodSpec.buildTicks));
      canvas.drawArc(
        Rect.fromCircle(center: Offset(px, py), radius: radius + 8),
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = prodSpec.isUltimateWeapon
              ? const Color(0xFFFACC15)
              : const Color(0xFF00FF9D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2,
      );
    }
  }

  void _renderUniqueMount(
    Canvas canvas,
    FactionId faction,
    double px,
    double py,
    double radius,
    double angle,
    Color primary,
    Color accent, {
    required bool isAir,
  }) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px + (isAir ? 6 : 2), py + (isAir ? 8 : 4)),
        width: radius * 1.8,
        height: radius * 1.0,
      ),
      isAir ? _airShadowPaint : _groundShadowPaint,
    );
    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(angle);
    final steed = Path()
      ..moveTo(radius * 1.45, 0)
      ..lineTo(-radius * 0.75, radius * 1.25)
      ..lineTo(-radius * 0.35, 0)
      ..lineTo(-radius * 0.75, -radius * 1.25)
      ..close();
    canvas.drawPath(steed, Paint()..color = accent);
    canvas.drawCircle(Offset(radius * 0.15, 0), radius * 0.38, Paint()..color = primary);
    canvas.restore();
  }

  void _renderUniqueMonster(
    Canvas canvas,
    FactionId faction,
    double px,
    double py,
    double radius,
    double angle,
    Color primary,
    Color accent,
  ) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px + 2, py + 4),
        width: radius * 1.7,
        height: radius * 1.1,
      ),
      _groundShadowPaint,
    );
    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(angle);
    final beast = Path()
      ..moveTo(radius * 1.25, radius * 0.35)
      ..lineTo(radius * 0.55, radius * 0.95)
      ..lineTo(-radius * 0.95, radius * 0.65)
      ..lineTo(-radius * 0.65, 0)
      ..lineTo(-radius * 0.95, -radius * 0.65)
      ..lineTo(radius * 0.55, -radius * 0.95)
      ..lineTo(radius * 1.25, -radius * 0.35)
      ..lineTo(radius * 0.75, 0)
      ..close();
    canvas.drawPath(beast, Paint()..color = primary);
    canvas.drawCircle(Offset(radius * 0.15, 0), radius * 0.36, Paint()..color = accent);
    canvas.restore();
  }

  void _renderUniqueMachine(
    Canvas canvas,
    GameObjectSpec spec,
    FactionId faction,
    double px,
    double py,
    double radius,
    double angle,
    Color primary,
    Color accent, {
    required bool isAir,
  }) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px + (isAir ? 7 : 3), py + (isAir ? 9 : 5)),
        width: radius * 2.1,
        height: radius * 1.4,
      ),
      isAir ? _airShadowPaint : _groundShadowPaint,
    );
    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(angle);
    final hull = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 2.15,
      height: radius * 1.65,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(hull, const Radius.circular(5)),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(hull.deflate(2), const Radius.circular(4)),
      Paint()..color = primary,
    );
    canvas.drawCircle(Offset.zero, radius * 0.52, Paint()..color = accent);
    // Twin Siege Barrels
    canvas.drawLine(
      Offset(0, -radius * 0.25),
      Offset(radius * 1.42, -radius * 0.25),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.6,
    );
    canvas.drawLine(
      Offset(0, radius * 0.25),
      Offset(radius * 1.42, radius * 0.25),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.6,
    );
    canvas.restore();
  }
}
