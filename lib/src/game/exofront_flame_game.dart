import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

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

class HudTelemetry {
  final int tick;
  final int localTeam;
  final int minerals;
  final int plasma;
  final int supplyUsed;
  final int supplyCap;
  final int selectedCount;
  final int? selectedStructureEntityId;
  final String? selectedTitle;
  final List<String> producibleUnitIds;
  final List<String> buildableStructureIds;
  final int selectedProdQueueCount;
  final int? commanderEntityId;
  final String? commanderAbilityName;
  final int commanderCooldownTicks;
  final Map<int, int> controlGroupCounts;
  final String? pendingBuildSpecId;
  final String stateHashHex;
  final MatchStatus matchStatus;
  final bool isReplay;
  final double playbackSpeed;

  const HudTelemetry({
    this.tick = 0,
    this.localTeam = SimulationWorld.teamVanguard,
    this.minerals = 450,
    this.plasma = 150,
    this.supplyUsed = 0,
    this.supplyCap = 15,
    this.selectedCount = 0,
    this.selectedStructureEntityId,
    this.selectedTitle,
    this.producibleUnitIds = const <String>[],
    this.buildableStructureIds = const <String>[],
    this.selectedProdQueueCount = 0,
    this.commanderEntityId,
    this.commanderAbilityName,
    this.commanderCooldownTicks = 0,
    this.controlGroupCounts = const <int, int>{1: 0, 2: 0, 3: 0, 4: 0},
    this.pendingBuildSpecId,
    this.stateHashHex = '00000000',
    this.matchStatus = MatchStatus.ongoing,
    this.isReplay = false,
    this.playbackSpeed = 1.0,
  });

  bool get didLocalTeamWin =>
      (localTeam == SimulationWorld.teamVanguard &&
          matchStatus == MatchStatus.team0Victory) ||
      (localTeam == SimulationWorld.teamSynapse &&
          matchStatus == MatchStatus.team1Victory);
}

/// High-performance Flame RTS renderer decoupled from pure-Dart [SimulationWorld].
/// Runs simulation at fixed 20Hz (`Fix32`) while rendering smoothly at 60–144 FPS.
class ExoFrontFlameGame extends FlameGame {
  static const double fixedStepSeconds = 1.0 / SimulationWorld.ticksPerSecond;

  final GameCatalog catalog;
  final String mapId;
  final int localTeam;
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

  double _accumulator = 0.0;
  int _commandSequence = 1;
  bool isPaused = false;
  double playbackSpeed = 1.0;
  bool revealAllFog = false;
  bool _centeredInitialCamera = false;
  bool _lastResizeWasLandscape = false;

  // Base building placement preview state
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

  // Pre-allocated reusable paints (zero GC allocation inside render loop)
  final Paint _bgPaint = Paint()..color = const Color(0xFF060B14);
  final Paint _gridPaint = Paint()
    ..color = const Color(0x1400E5FF)
    ..strokeWidth = 1.0;
  final Paint _borderPaint = Paint()
    ..color = const Color(0x5500E5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  final Paint _vanguardFill = Paint()..color = const Color(0xFF0EA5E9);
  final Paint _vanguardAccent = Paint()..color = const Color(0xFF67F3FF);
  final Paint _synapseFill = Paint()..color = const Color(0xFFF43F5E);
  final Paint _synapseAccent = Paint()..color = const Color(0xFFC084FC);
  final Paint _crystalPaint = Paint()..color = const Color(0xFF38BDF8);
  final Paint _plasmaPaint = Paint()..color = const Color(0xFF10B981);
  final Paint _rockPaint = Paint()..color = const Color(0xFF334155);
  final Paint _lavaOuterPaint = Paint()..color = const Color(0xFF9A3412);
  final Paint _lavaCorePaint = Paint()..color = const Color(0xFFF97316);
  final Paint _airShadowPaint = Paint()..color = const Color(0x66000000);
  final Paint _fogUnexploredPaint = Paint()..color = const Color(0xDC020611);
  final Paint _fogExploredPaint = Paint()..color = const Color(0x74040A18);
  final Paint _selectRingPaint = Paint()
    ..color = const Color(0xFF00FF9D)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  final Paint _rallyLinePaint = Paint()
    ..color = const Color(0x88FFB800)
    ..strokeWidth = 1.4;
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
    this.mapId = 'sector_cinza_01',
    this.localTeam = SimulationWorld.teamVanguard,
    this.rngSeed = 44201,
    this.aiDifficulty = AiDifficulty.veteran,
    this.enableEnemyAi = true,
    this.replay,
    this.commandDelayTicks = 1,
    this.onLocalCommandDispatched,
    TacticalAudioService? audioService,
  }) : audio = audioService ?? TacticalAudioService() {
    if (replay != null) {
      simWorld = SimulationWorld.forMap(
        catalog: catalog,
        mapId: replay!.mapId,
        seed: replay!.rngSeed,
        enableEnemyAi: replay!.enableEnemyAi,
        aiTeam: replay!.aiTeam,
        aiDifficulty: AiDifficulty.fromId(replay!.aiDifficulty),
      );
      for (final cmd in replay!.commands) {
        simWorld.enqueueCommand(cmd, recordForReplay: false);
      }
      revealAllFog = true;
    } else {
      simWorld = SimulationWorld.forMap(
        catalog: catalog,
        mapId: mapId,
        seed: rngSeed,
        enableEnemyAi: enableEnemyAi,
        aiTeam: 1 - localTeam,
        aiDifficulty: aiDifficulty,
      );
    }
    _selectInitialSquad();
  }

  bool get isReplayMode => replay != null;

  void _selectInitialSquad() {
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMobile && !spec.isHarvester) {
        selectedEntityIds.add(simWorld.entityIds[i]);
      }
    }
  }

  void _dispatchLocalCommand(CommandIntent cmd) {
    if (isReplayMode) return;
    simWorld.enqueueCommand(cmd, recordForReplay: true);
    onLocalCommandDispatched?.call(cmd);
  }

  /// Injects a peer command received over a private Supabase Realtime Lockstep channel.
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
      if (spec.isStructure) {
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
    final cx = cell.dx.round();
    final cy = cell.dy.round();

    if (!simWorld.canPlaceStructure(specId, localTeam, cx, cy)) {
      _pings.add(OrderPing(
        worldCell: Offset(cx.toDouble(), cy.toDouble()),
        color: const Color(0xFFFF3D71),
      ));
      return false;
    }

    int? workerId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.isHarvester && spec.buildsIds.contains(specId)) {
        workerId = id;
        break;
      }
    }
    if (workerId == null) {
      var bestDist = 999999.0;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (!spec.isHarvester || !spec.buildsIds.contains(specId)) continue;
        final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
        final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
        final d = (Offset(wx, wy) - Offset(cx.toDouble(), cy.toDouble())).distance;
        if (d < bestDist) {
          bestDist = d;
          workerId = simWorld.entityIds[i];
        }
      }
    }

    if (workerId == null) return false;

    _dispatchLocalCommand(
      BuildStructureCommand(
        scheduledTick: simWorld.currentTick + commandDelayTicks,
        teamId: localTeam,
        sequence: _commandSequence++,
        workerEntityId: workerId,
        structureSpecId: specId,
        cellX: cx,
        cellY: cy,
      ),
    );
    audio.play(TacticalSfx.orderAck);
    _pings.add(OrderPing(
      worldCell: Offset(cx.toDouble(), cy.toDouble()),
      color: const Color(0xFF10B981),
      maxRadiusPx: 32,
    ));
    pendingBuildSpecId = null;
    buildHoverWorldCell = null;
    _publishHudTelemetry();
    return true;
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
      _dispatchLocalCommand(
        TargetEntityCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          entityIds: selectedEntityIds.toList(growable: false),
          targetEntityId: simWorld.entityIds[hitSlot],
        ),
      );
      audio.play(TacticalSfx.orderAck);
      final wx = Fix32.fromRaw(simWorld.posXRaw[hitSlot]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[hitSlot]).toDouble();
      _pings.add(OrderPing(
        worldCell: Offset(wx, wy),
        color: const Color(0xFFFF3D71),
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
    issueOrderAtWorldCell(cell, screenPosForHit: screenPos, forceAttackMove: forceAttackMove);
  }

  void issueOrderAtWorldCell(
    Offset cell, {
    Offset? screenPosForHit,
    required bool forceAttackMove,
  }) {
    if (isReplayMode) return;

    // If only a friendly production structure is selected, right-click sets Rally Point!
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
          color: const Color(0xFFFFB800),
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
          audio.play(TacticalSfx.orderAck);
          final wx = Fix32.fromRaw(simWorld.posXRaw[hitSlot]).toDouble();
          final wy = Fix32.fromRaw(simWorld.posYRaw[hitSlot]).toDouble();
          _pings.add(OrderPing(
            worldCell: Offset(wx, wy),
            color: const Color(0xFFFFB800),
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
    int? targetStructureId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.producesIds.contains(unitSpecId) &&
          simWorld.underConstruction[s] == 0) {
        targetStructureId = id;
        break;
      }
    }

    if (targetStructureId == null) {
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
          targetStructureId = simWorld.entityIds[i];
        }
      }
    }

    if (targetStructureId != null) {
      _dispatchLocalCommand(
        ProduceUnitCommand(
          scheduledTick: simWorld.currentTick + commandDelayTicks,
          teamId: localTeam,
          sequence: _commandSequence++,
          structureEntityId: targetStructureId,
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
    if (!catalog.byIndex(simWorld.specIndices[slot]).isStructure) return;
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
      if (!spec.isHarvester) continue;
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
    return MatchReplay(
      title: title,
      mapId: mapId,
      mode: mode,
      playerFaction:
          localTeam == SimulationWorld.teamSynapse ? 'synapse' : 'vanguard',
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
      if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) {
        continue;
      }
      final wx = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble();
      final wy = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble();
      final pos = worldCellToScreen(wx, wy);
      final spec = catalog.byIndex(simWorld.specIndices[i]);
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

    if (keyboardPanDir != Offset.zero) {
      cameraOriginPx += keyboardPanDir * (480.0 * dt);
      _clampCamera();
    }

    for (var i = _pings.length - 1; i >= 0; i--) {
      _pings[i].ttl -= dt;
      if (_pings[i].ttl <= 0) {
        _pings.removeAt(i);
      }
    }

    if (isPaused) return;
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
      final won = (localTeam == SimulationWorld.teamVanguard &&
              simWorld.matchStatus == MatchStatus.team0Victory) ||
          (localTeam == SimulationWorld.teamSynapse &&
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

  void _consumeSimEventsForVfxAndAudio() {
    for (final ev in simWorld.recentEvents) {
      final cx = ev.x.toIntFloor();
      final cy = ev.y.toIntFloor();
      final isVisible = revealAllFog ||
          simWorld.cellFogState(localTeam, cx, cy) ==
              SimulationWorld.fogVisible;
      if (!isVisible) continue;

      switch (ev.type) {
        case SimEventType.weaponShot:
          audio.play(TacticalSfx.weaponShot);
        case SimEventType.explosion:
          audio.play(TacticalSfx.explosion);
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: const Color(0xFFF97316),
            maxRadiusPx: ev.radius.toDouble() * cellSize,
            totalTtl: 0.45,
          ));
        case SimEventType.abilityPulse:
          audio.play(TacticalSfx.abilityNova);
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: ev.teamId == SimulationWorld.teamVanguard
                ? const Color(0xFF00E5FF)
                : const Color(0xFFC084FC),
            maxRadiusPx: ev.radius.toDouble() * cellSize,
            totalTtl: 0.80,
          ));
        case SimEventType.structureCompleted:
          if (ev.teamId == localTeam) {
            audio.play(TacticalSfx.structureComplete);
          }
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: const Color(0xFF10B981),
            maxRadiusPx: 38.0,
            totalTtl: 0.70,
          ));
        case SimEventType.entityDestroyed:
          _pings.add(OrderPing(
            worldCell: Offset(ev.x.toDouble(), ev.y.toDouble()),
            color: const Color(0xFFFF3D71),
            maxRadiusPx: ev.radius.toDouble() * cellSize * 0.9,
            totalTtl: 0.42,
          ));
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
        if (spec.isStructure) {
          structId = onlyId;
          producible = spec.producesIds;
          qCount = (simWorld.producingSpecIndex[slot] >= 0 ? 1 : 0) +
              simWorld.prodQueueCount[slot];
        } else if (spec.isHarvester) {
          buildable = spec.buildsIds;
        }
      }
    } else if (selectedEntityIds.length > 1) {
      title = 'Esquadrao Tatico (${selectedEntityIds.length} unidades)';
      for (final id in selectedEntityIds) {
        final s = simWorld.findSlotByEntityId(id);
        if (s < 0) continue;
        final spec = catalog.byIndex(simWorld.specIndices[s]);
        if (spec.isHarvester && spec.buildsIds.isNotEmpty) {
          buildable = spec.buildsIds;
          break;
        }
      }
    }

    int? heroId;
    String? abilityName;
    int heroCd = 0;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0 || simWorld.teamIds[i] != localTeam) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.hasActiveAbility) {
        heroId = simWorld.entityIds[i];
        abilityName = spec.abilityName;
        heroCd = simWorld.abilityCooldownLeft[i];
        break;
      }
    }

    hudNotifier.value = HudTelemetry(
      tick: simWorld.currentTick,
      localTeam: localTeam,
      minerals: simWorld.teamMinerals[localTeam],
      plasma: simWorld.teamPlasma[localTeam],
      supplyUsed: simWorld.teamSupplyUsed[localTeam],
      supplyCap: simWorld.teamSupplyCap[localTeam],
      selectedCount: selectedEntityIds.length,
      selectedStructureEntityId: structId,
      selectedTitle: title,
      producibleUnitIds: producible,
      buildableStructureIds: buildable,
      selectedProdQueueCount: qCount,
      commanderEntityId: heroId,
      commanderAbilityName: abilityName,
      commanderCooldownTicks: heroCd,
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
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _bgPaint);

    canvas.save();
    canvas.translate(-cameraOriginPx.dx, -cameraOriginPx.dy);

    final mapW = simWorld.mapWidth * cellSize;
    final mapH = simWorld.mapHeight * cellSize;

    // 1. Tactical sector grid
    for (var x = 0; x <= simWorld.mapWidth; x += 2) {
      final px = x * cellSize;
      canvas.drawLine(Offset(px, 0), Offset(px, mapH), _gridPaint);
    }
    for (var y = 0; y <= simWorld.mapHeight; y += 2) {
      final py = y * cellSize;
      canvas.drawLine(Offset(0, py), Offset(mapW, py), _gridPaint);
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, mapW, mapH), _borderPaint);

    // 2. Render ground & structure entities first, then air units on top
    for (var layer = 0; layer < 2; layer++) {
      final renderAir = layer == 1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (simWorld.active[i] == 0) continue;
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (spec.isFlying != renderAir) continue;
        if (!revealAllFog && !simWorld.isSlotVisibleToTeam(i, localTeam)) {
          continue;
        }
        _renderEntity(canvas, i, spec);
      }
    }

    // 3. Render active ballistic, ion & siege splash projectiles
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
      final isSplash = simWorld.projSplashMilli[p] > 0;
      final pPaint = simWorld.projTeam[p] == SimulationWorld.teamVanguard
          ? _vanguardAccent
          : _synapseAccent;
      canvas.drawCircle(Offset(px, py), isSplash ? 5.2 : 3.4, pPaint);
    }

    // 4. Render Fog of War Shroud (Unexplored Void + Explored Tactical Dim)
    if (!revealAllFog) {
      final minCx = (cameraOriginPx.dx / cellSize).floor().clamp(0, simWorld.mapWidth - 1);
      final maxCx = ((cameraOriginPx.dx + size.x) / cellSize).ceil().clamp(0, simWorld.mapWidth - 1);
      final minCy = (cameraOriginPx.dy / cellSize).floor().clamp(0, simWorld.mapHeight - 1);
      final maxCy = ((cameraOriginPx.dy + size.y) / cellSize).ceil().clamp(0, simWorld.mapHeight - 1);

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

    // 5. Render Placement Ghost when player is placing a new structure
    if (pendingBuildSpecId != null && buildHoverWorldCell != null) {
      final gx = buildHoverWorldCell!.dx.round();
      final gy = buildHoverWorldCell!.dy.round();
      final valid =
          simWorld.canPlaceStructure(pendingBuildSpecId!, localTeam, gx, gy);
      final ghostColor =
          valid ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
      final ghostRect = Rect.fromCenter(
        center: Offset(gx * cellSize, gy * cellSize),
        width: cellSize * 2.8,
        height: cellSize * 2.8,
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
          ..strokeWidth = 2.0,
      );
    }

    // 6. Render order rings, explosions & ability shockwaves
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
        ..strokeWidth = 2.4;
      canvas.drawCircle(pScreen, 6.0 + progress * ping.maxRadiusPx, ringPaint);
    }

    canvas.restore();

    // 7. Render screen-space drag box selection
    if (dragSelectStartScreen != null && dragSelectCurrentScreen != null) {
      final box =
          Rect.fromPoints(dragSelectStartScreen!, dragSelectCurrentScreen!);
      canvas.drawRect(box, _dragBoxFill);
      canvas.drawRect(box, _dragBoxStroke);
    }
  }

  void _renderEntity(Canvas canvas, int i, GameObjectSpec spec) {
    final px = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble() * cellSize;
    final py = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble() * cellSize;
    final radius =
        math.max(6.0, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
    final id = simWorld.entityIds[i];
    final team = simWorld.teamIds[i];
    final isSelected = selectedEntityIds.contains(id);

    if (isSelected) {
      canvas.drawCircle(Offset(px, py), radius + 5.0, _selectRingPaint);
    }

    if (spec.isObstacle) {
      final rect = Rect.fromCenter(
        center: Offset(px, py),
        width: radius * 2.0,
        height: radius * 2.0,
      );
      if (spec.id == 'obs_lava_fissure') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(9)),
          _lavaOuterPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(6)),
          _lavaCorePaint,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          _rockPaint,
        );
      }
      return;
    }

    if (spec.isResource) {
      final paint =
          spec.id == 'res_plasma_geyser' ? _plasmaPaint : _crystalPaint;
      final path = Path()
        ..moveTo(px, py - radius)
        ..lineTo(px + radius * 0.85, py)
        ..lineTo(px, py + radius)
        ..lineTo(px - radius * 0.85, py)
        ..close();
      canvas.drawPath(path, paint);
      return;
    }

    final fill =
        team == SimulationWorld.teamVanguard ? _vanguardFill : _synapseFill;
    final accent =
        team == SimulationWorld.teamVanguard ? _vanguardAccent : _synapseAccent;
    final fx = Fix32.fromRaw(simWorld.facingXRaw[i]).toDouble();
    final fy = Fix32.fromRaw(simWorld.facingYRaw[i]).toDouble();
    final angle = math.atan2(fy, fx);

    if (spec.isStructure) {
      final building = simWorld.underConstruction[i] != 0;
      final rect = Rect.fromCenter(
        center: Offset(px, py),
        width: radius * 2.1,
        height: radius * 2.1,
      );
      if (building) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(7)),
          Paint()
            ..color = accent.color.withValues(alpha: 0.25)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(7)),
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
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(7)),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4)),
          accent,
        );
        if (spec.canAttack) {
          final barrelEnd = Offset(
            px + math.cos(angle) * (radius * 1.15),
            py + math.sin(angle) * (radius * 1.15),
          );
          canvas.drawLine(
            Offset(px, py),
            barrelEnd,
            Paint()
              ..color = const Color(0xFFF8FAFC)
              ..strokeWidth = 3.0,
          );
        }
      }

      // Rally line when structure is selected
      if (isSelected && spec.producesIds.isNotEmpty) {
        final rx = Fix32.fromRaw(simWorld.rallyXRaw[i]).toDouble() * cellSize;
        final ry = Fix32.fromRaw(simWorld.rallyYRaw[i]).toDouble() * cellSize;
        canvas.drawLine(Offset(px, py), Offset(rx, ry), _rallyLinePaint);
        canvas.drawCircle(
          Offset(rx, ry),
          4.0,
          Paint()..color = const Color(0xFFFFB800),
        );
      }

      // Production progress ring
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
            ..color = const Color(0xFFFFB800)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );
      }
    } else if (spec.isFlying) {
      // Swept-wing VTOL / Bio-Manta silhouette with ground altitude shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(px + 7, py + 9),
          width: radius * 1.7,
          height: radius * 1.0,
        ),
        _airShadowPaint,
      );
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(angle);
      final jetPath = Path()
        ..moveTo(radius * 1.35, 0)
        ..lineTo(-radius * 0.95, radius * 1.15)
        ..lineTo(-radius * 0.45, 0)
        ..lineTo(-radius * 0.95, -radius * 1.15)
        ..close();
      canvas.drawPath(jetPath, accent);
      canvas.drawCircle(Offset(-radius * 0.55, 0), radius * 0.32, fill);
      canvas.restore();
    } else if (spec.category == ObjectCategory.commander) {
      final abilityReady = simWorld.abilityCooldownLeft[i] == 0;
      if (abilityReady) {
        canvas.drawCircle(
          Offset(px, py),
          radius * 1.45,
          Paint()
            ..color = const Color(0x66FFB800)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
      final path = Path()
        ..moveTo(px, py - radius * 1.25)
        ..lineTo(px + radius * 1.15, py)
        ..lineTo(px, py + radius * 1.25)
        ..lineTo(px - radius * 1.15, py)
        ..close();
      canvas.drawPath(path, accent);
      canvas.drawCircle(
        Offset(px, py),
        radius * 0.48,
        Paint()..color = const Color(0xFFFFB800),
      );
    } else if (spec.category == ObjectCategory.armoredVehicle) {
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(angle);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: radius * 2.1,
        height: radius * 1.55,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        fill,
      );
      canvas.drawCircle(Offset.zero, radius * 0.5, accent);
      canvas.drawLine(
        Offset.zero,
        Offset(radius * 1.35, 0),
        Paint()
          ..color = accent.color
          ..strokeWidth = spec.splashRadiusMilliCells > 0 ? 3.6 : 2.4,
      );
      canvas.restore();
    } else {
      canvas.drawCircle(Offset(px, py), radius, fill);
      if (spec.isHarvester && simWorld.cargoAmount[i] > 0) {
        canvas.drawCircle(
          Offset(px, py),
          radius * 0.5,
          simWorld.cargoIsPlasma[i] != 0 ? _plasmaPaint : _crystalPaint,
        );
      }
    }

    // Shield & Health bar above damaged or selected entities
    if (simWorld.hp[i] < simWorld.maxHp[i] ||
        simWorld.shield[i] < simWorld.maxShield[i] ||
        isSelected) {
      final barW = math.max(22.0, radius * 2.0);
      final barX = px - barW * 0.5;
      final barY = py - radius - 9.0;

      if (simWorld.maxShield[i] > 0) {
        final sRatio =
            (simWorld.shield[i] / simWorld.maxShield[i]).clamp(0.0, 1.0);
        canvas.drawRect(Rect.fromLTWH(barX, barY - 3.5, barW, 2.5), _hpBgPaint);
        canvas.drawRect(
          Rect.fromLTWH(barX, barY - 3.5, barW * sRatio, 2.5),
          _shieldFillPaint,
        );
      }
      final hpRatio = (simWorld.hp[i] / simWorld.maxHp[i]).clamp(0.0, 1.0);
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 3.2), _hpBgPaint);
      canvas.drawRect(
        Rect.fromLTWH(barX, barY, barW * hpRatio, 3.2),
        _hpFillPaint,
      );
    }
  }
}
