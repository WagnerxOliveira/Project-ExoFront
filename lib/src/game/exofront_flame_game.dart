import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

enum TacticalTouchMode {
  select,
  move,
  attackMove,
}

class OrderPing {
  final Offset worldCell;
  final Color color;
  double ttl;

  OrderPing({
    required this.worldCell,
    required this.color,
    this.ttl = 0.65,
  });
}

class HudTelemetry {
  final int tick;
  final int minerals;
  final int plasma;
  final int supplyUsed;
  final int supplyCap;
  final int selectedCount;
  final int? selectedStructureEntityId;
  final String? selectedTitle;
  final List<String> producibleUnitIds;
  final String stateHashHex;
  final MatchStatus matchStatus;

  const HudTelemetry({
    this.tick = 0,
    this.minerals = 450,
    this.plasma = 150,
    this.supplyUsed = 0,
    this.supplyCap = 15,
    this.selectedCount = 0,
    this.selectedStructureEntityId,
    this.selectedTitle,
    this.producibleUnitIds = const <String>[],
    this.stateHashHex = '00000000',
    this.matchStatus = MatchStatus.ongoing,
  });
}

/// High-performance Flame RTS renderer decoupled from pure-Dart [SimulationWorld].
/// Runs simulation at fixed 20Hz (`Fix32`) while rendering smoothly at 60–144 FPS.
class ExoFrontFlameGame extends FlameGame {
  static const double fixedStepSeconds = 1.0 / SimulationWorld.ticksPerSecond;

  final GameCatalog catalog;
  final SimulationWorld simWorld;
  final int rngSeed;

  final ValueNotifier<HudTelemetry> hudNotifier =
      ValueNotifier<HudTelemetry>(const HudTelemetry());

  final Set<int> selectedEntityIds = <int>{};
  final List<OrderPing> _pings = <OrderPing>[];

  double _accumulator = 0.0;
  int _commandSequence = 1;
  bool isPaused = false;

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
    ..color = const Color(0x1600E5FF)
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
  final Paint _selectRingPaint = Paint()
    ..color = const Color(0xFF00FF9D)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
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
    this.rngSeed = 44201,
  }) : simWorld = SimulationWorld(
          catalog: catalog,
          seed: rngSeed,
          enableEnemyAi: true,
        ) {
    simWorld.setupDefaultSkirmishScenario();
    _selectInitialSquad();
  }

  void _selectInitialSquad() {
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0 ||
          simWorld.teamIds[i] != SimulationWorld.teamVanguard) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMobile && !spec.isHarvester) {
        selectedEntityIds.add(simWorld.entityIds[i]);
      }
    }
  }

  Offset screenToWorldCell(Offset screenPos) {
    return (screenPos + cameraOriginPx) / cellSize;
  }

  Offset worldCellToScreen(double wx, double wy) {
    return Offset(wx * cellSize, wy * cellSize) - cameraOriginPx;
  }

  void panCameraByScreenDelta(Offset screenDelta) {
    cameraOriginPx -= screenDelta;
    _clampCamera();
  }

  void zoomAtScreenPoint(double scaleFactor, Offset focalScreen) {
    final beforeWorld = screenToWorldCell(focalScreen);
    cellSize = (cellSize * scaleFactor).clamp(15.0, 56.0);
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
      cameraOriginPx.dx.clamp(-140.0, math.max(0.0, maxWorldPxX - size.x + 140.0)),
      cameraOriginPx.dy.clamp(-140.0, math.max(0.0, maxWorldPxY - size.y + 180.0)),
    );
  }

  void handleTapSelectionOrCommand(
    Offset screenPos, {
    required TacticalTouchMode mode,
    bool additiveSelection = false,
  }) {
    if (mode == TacticalTouchMode.move) {
      issueSmartContextOrderAtScreen(screenPos, forceAttackMove: false);
      return;
    }
    if (mode == TacticalTouchMode.attackMove) {
      issueSmartContextOrderAtScreen(screenPos, forceAttackMove: true);
      return;
    }

    final hitSlot = _pickEntityAtScreen(screenPos, radiusTolerancePx: 22.0);
    if (hitSlot >= 0 &&
        simWorld.teamIds[hitSlot] == SimulationWorld.teamVanguard) {
      if (!additiveSelection) selectedEntityIds.clear();
      selectedEntityIds.add(simWorld.entityIds[hitSlot]);
      _publishHudTelemetry();
      return;
    }

    // If units are already selected and user taps an enemy or resource node directly
    if (hitSlot >= 0 && selectedEntityIds.isNotEmpty) {
      simWorld.enqueueCommand(
        TargetEntityCommand(
          scheduledTick: simWorld.currentTick + 1,
          teamId: SimulationWorld.teamVanguard,
          sequence: _commandSequence++,
          entityIds: selectedEntityIds.toList(growable: false),
          targetEntityId: simWorld.entityIds[hitSlot],
        ),
      );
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
      if (simWorld.active[i] == 0 ||
          simWorld.teamIds[i] != SimulationWorld.teamVanguard) {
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
    final mobileIds = <int>[];
    for (final id in selectedEntityIds) {
      final slot = simWorld.findSlotByEntityId(id);
      if (slot < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[slot]);
      if (spec.isMobile) mobileIds.add(id);
    }
    if (mobileIds.isEmpty) return;

    if (!forceAttackMove) {
      final hitSlot = _pickEntityAtScreen(screenPos, radiusTolerancePx: 22.0);
      if (hitSlot >= 0 &&
          simWorld.teamIds[hitSlot] != SimulationWorld.teamVanguard) {
        simWorld.enqueueCommand(
          TargetEntityCommand(
            scheduledTick: simWorld.currentTick + 1,
            teamId: SimulationWorld.teamVanguard,
            sequence: _commandSequence++,
            entityIds: mobileIds,
            targetEntityId: simWorld.entityIds[hitSlot],
          ),
        );
        final wx = Fix32.fromRaw(simWorld.posXRaw[hitSlot]).toDouble();
        final wy = Fix32.fromRaw(simWorld.posYRaw[hitSlot]).toDouble();
        _pings.add(OrderPing(
          worldCell: Offset(wx, wy),
          color: const Color(0xFFFFB800),
        ));
        return;
      }
    }

    final cell = screenToWorldCell(screenPos);
    simWorld.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: simWorld.currentTick + 1,
        teamId: SimulationWorld.teamVanguard,
        sequence: _commandSequence++,
        entityIds: mobileIds,
        targetX: Fix32.fromDouble(cell.dx),
        targetY: Fix32.fromDouble(cell.dy),
        attackMove: forceAttackMove,
      ),
    );
    _pings.add(OrderPing(
      worldCell: cell,
      color: forceAttackMove
          ? const Color(0xFFFF3D71)
          : const Color(0xFF00E5FF),
    ));
  }

  void issueStopSelected() {
    if (selectedEntityIds.isEmpty) return;
    simWorld.enqueueCommand(
      StopUnitsCommand(
        scheduledTick: simWorld.currentTick + 1,
        teamId: SimulationWorld.teamVanguard,
        sequence: _commandSequence++,
        entityIds: selectedEntityIds.toList(growable: false),
      ),
    );
  }

  void queueUnitProduction(String unitSpecId) {
    // Prefer currently selected structure if it can train unitSpecId; otherwise find an idle friendly structure
    int? targetStructureId;
    for (final id in selectedEntityIds) {
      final s = simWorld.findSlotByEntityId(id);
      if (s < 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[s]);
      if (spec.producesIds.contains(unitSpecId)) {
        targetStructureId = id;
        break;
      }
    }

    if (targetStructureId == null) {
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (simWorld.active[i] == 0 ||
            simWorld.teamIds[i] != SimulationWorld.teamVanguard) {
          continue;
        }
        final spec = catalog.byIndex(simWorld.specIndices[i]);
        if (spec.producesIds.contains(unitSpecId) &&
            simWorld.producingSpecIndex[i] < 0) {
          targetStructureId = simWorld.entityIds[i];
          break;
        }
      }
    }

    if (targetStructureId != null) {
      simWorld.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: simWorld.currentTick + 1,
          teamId: SimulationWorld.teamVanguard,
          sequence: _commandSequence++,
          structureEntityId: targetStructureId,
          unitSpecId: unitSpecId,
        ),
      );
    }
  }

  void selectAllCombatUnits() {
    selectedEntityIds.clear();
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0 ||
          simWorld.teamIds[i] != SimulationWorld.teamVanguard) {
        continue;
      }
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      if (spec.isMobile && !spec.isHarvester) {
        selectedEntityIds.add(simWorld.entityIds[i]);
      }
    }
    _publishHudTelemetry();
  }

  int _pickEntityAtScreen(Offset screenPos, {double radiusTolerancePx = 20.0}) {
    var bestSlot = -1;
    var bestDist = radiusTolerancePx;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0) continue;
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
      cameraOriginPx += keyboardPanDir * (460.0 * dt);
      _clampCamera();
    }

    for (var i = _pings.length - 1; i >= 0; i--) {
      _pings[i].ttl -= dt;
      if (_pings[i].ttl <= 0) {
        _pings.removeAt(i);
      }
    }

    if (isPaused) return;

    _accumulator += dt.clamp(0.0, 0.25);
    var stepped = false;
    while (_accumulator >= fixedStepSeconds) {
      simWorld.stepTick();
      _accumulator -= fixedStepSeconds;
      stepped = true;
    }

    // Prune dead entities from selection
    selectedEntityIds
        .removeWhere((id) => simWorld.findSlotByEntityId(id) < 0);

    if (stepped && simWorld.currentTick % 3 == 0) {
      _publishHudTelemetry();
    }
  }

  void _publishHudTelemetry() {
    String? title;
    int? structId;
    var producible = const <String>[];

    if (selectedEntityIds.length == 1) {
      final onlyId = selectedEntityIds.first;
      final slot = simWorld.findSlotByEntityId(onlyId);
      if (slot >= 0) {
        final spec = catalog.byIndex(simWorld.specIndices[slot]);
        title = spec.name;
        if (spec.isStructure) {
          structId = onlyId;
          producible = spec.producesIds;
        }
      }
    } else if (selectedEntityIds.length > 1) {
      title = 'Esquadrao Tatico (${selectedEntityIds.length} unidades)';
    }

    hudNotifier.value = HudTelemetry(
      tick: simWorld.currentTick,
      minerals: simWorld.teamMinerals[SimulationWorld.teamVanguard],
      plasma: simWorld.teamPlasma[SimulationWorld.teamVanguard],
      supplyUsed: simWorld.teamSupplyUsed[SimulationWorld.teamVanguard],
      supplyCap: simWorld.teamSupplyCap[SimulationWorld.teamVanguard],
      selectedCount: selectedEntityIds.length,
      selectedStructureEntityId: structId,
      selectedTitle: title,
      producibleUnitIds: producible,
      stateHashHex: simWorld.stateHashHex,
      matchStatus: simWorld.matchStatus,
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

    // 2. Render all active entities directly from contiguous ECS arrays
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (simWorld.active[i] == 0) continue;
      final spec = catalog.byIndex(simWorld.specIndices[i]);
      final px = Fix32.fromRaw(simWorld.posXRaw[i]).toDouble() * cellSize;
      final py = Fix32.fromRaw(simWorld.posYRaw[i]).toDouble() * cellSize;
      final radius =
          math.max(6.0, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      final id = simWorld.entityIds[i];
      final team = simWorld.teamIds[i];

      if (selectedEntityIds.contains(id)) {
        canvas.drawCircle(Offset(px, py), radius + 5.0, _selectRingPaint);
      }

      if (spec.isObstacle) {
        final rect = Rect.fromCenter(
          center: Offset(px, py),
          width: radius * 2.0,
          height: radius * 2.0,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          _rockPaint,
        );
        continue;
      }

      if (spec.isResource) {
        final paint = spec.id == 'res_plasma_geyser'
            ? _plasmaPaint
            : _crystalPaint;
        final path = Path()
          ..moveTo(px, py - radius)
          ..lineTo(px + radius * 0.85, py)
          ..lineTo(px, py + radius)
          ..lineTo(px - radius * 0.85, py)
          ..close();
        canvas.drawPath(path, paint);
        continue;
      }

      final fill = team == SimulationWorld.teamVanguard
          ? _vanguardFill
          : _synapseFill;
      final accent = team == SimulationWorld.teamVanguard
          ? _vanguardAccent
          : _synapseAccent;

      if (spec.isStructure) {
        final rect = Rect.fromCenter(
          center: Offset(px, py),
          width: radius * 2.1,
          height: radius * 2.1,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(7)),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4)),
          accent,
        );

        // Production progress ring
        final prodIdx = simWorld.producingSpecIndex[i];
        if (prodIdx >= 0) {
          final prodSpec = catalog.byIndex(prodIdx);
          final progress = 1.0 -
              (simWorld.productionTicksLeft[i] /
                  math.max(1, prodSpec.buildTicks));
          final arcPaint = Paint()
            ..color = const Color(0xFFFFB800)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0;
          canvas.drawArc(
            Rect.fromCircle(center: Offset(px, py), radius: radius + 7),
            -math.pi / 2,
            math.pi * 2 * progress.clamp(0.0, 1.0),
            false,
            arcPaint,
          );
        }
      } else if (spec.category == ObjectCategory.commander) {
        final path = Path()
          ..moveTo(px, py - radius * 1.25)
          ..lineTo(px + radius * 1.15, py)
          ..lineTo(px, py + radius * 1.25)
          ..lineTo(px - radius * 1.15, py)
          ..close();
        canvas.drawPath(path, accent);
        canvas.drawCircle(Offset(px, py), radius * 0.45, Paint()..color = const Color(0xFFFFB800));
      } else if (spec.category == ObjectCategory.armoredVehicle) {
        final rect = Rect.fromCenter(
          center: Offset(px, py),
          width: radius * 2.0,
          height: radius * 1.55,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(4)),
          fill,
        );
        canvas.drawCircle(Offset(px, py), radius * 0.48, accent);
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
          selectedEntityIds.contains(id)) {
        final barW = math.max(22.0, radius * 2.0);
        final barX = px - barW * 0.5;
        var barY = py - radius - 9.0;

        if (simWorld.maxShield[i] > 0) {
          final sRatio =
              (simWorld.shield[i] / simWorld.maxShield[i]).clamp(0.0, 1.0);
          canvas.drawRect(Rect.fromLTWH(barX, barY - 3.5, barW, 2.5), _hpBgPaint);
          canvas.drawRect(
              Rect.fromLTWH(barX, barY - 3.5, barW * sRatio, 2.5), _shieldFillPaint);
        }
        final hpRatio = (simWorld.hp[i] / simWorld.maxHp[i]).clamp(0.0, 1.0);
        canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 3.2), _hpBgPaint);
        canvas.drawRect(
            Rect.fromLTWH(barX, barY, barW * hpRatio, 3.2), _hpFillPaint);
      }
    }

    // 3. Render active ballistic & ion projectiles
    for (var p = 0; p < SimulationWorld.maxProjectiles; p++) {
      if (simWorld.projActive[p] == 0) continue;
      final px = Fix32.fromRaw(simWorld.projXRaw[p]).toDouble() * cellSize;
      final py = Fix32.fromRaw(simWorld.projYRaw[p]).toDouble() * cellSize;
      final pPaint = simWorld.projTeam[p] == SimulationWorld.teamVanguard
          ? _vanguardAccent
          : _synapseAccent;
      canvas.drawCircle(Offset(px, py), 3.4, pPaint);
    }

    // 4. Render order confirmation rings
    for (final ping in _pings) {
      final pScreen = Offset(
        ping.worldCell.dx * cellSize,
        ping.worldCell.dy * cellSize,
      );
      final progress = (1.0 - ping.ttl / 0.65).clamp(0.0, 1.0);
      final ringPaint = Paint()
        ..color = ping.color.withValues(alpha: (1.0 - progress).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(pScreen, 6.0 + progress * 18.0, ringPaint);
    }

    canvas.restore();

    // 5. Render screen-space drag box selection
    if (dragSelectStartScreen != null && dragSelectCurrentScreen != null) {
      final box =
          Rect.fromPoints(dragSelectStartScreen!, dragSelectCurrentScreen!);
      canvas.drawRect(box, _dragBoxFill);
      canvas.drawRect(box, _dragBoxStroke);
    }
  }
}
