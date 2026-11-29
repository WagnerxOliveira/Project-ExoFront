import 'dart:typed_data';

import '../catalog/game_object_spec.dart';
import '../math/deterministic_rng.dart';
import '../math/fix32.dart';
import '../pathfinding/flow_field.dart';

enum EntityOrder {
  idle,
  move,
  attackMove,
  attackTarget,
  harvestGather,
  harvestReturn,
}

enum MatchStatus {
  ongoing,
  team0Victory,
  team1Victory,
}

sealed class CommandIntent {
  final int scheduledTick;
  final int teamId;
  final int sequence;

  const CommandIntent({
    required this.scheduledTick,
    required this.teamId,
    required this.sequence,
  });
}

class MoveUnitsCommand extends CommandIntent {
  final List<int> entityIds;
  final Fix32 targetX;
  final Fix32 targetY;
  final bool attackMove;

  const MoveUnitsCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
    required this.targetX,
    required this.targetY,
    this.attackMove = false,
  });
}

class TargetEntityCommand extends CommandIntent {
  final List<int> entityIds;
  final int targetEntityId;

  const TargetEntityCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
    required this.targetEntityId,
  });
}

class ProduceUnitCommand extends CommandIntent {
  final int structureEntityId;
  final String unitSpecId;

  const ProduceUnitCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.structureEntityId,
    required this.unitSpecId,
  });
}

class StopUnitsCommand extends CommandIntent {
  final List<int> entityIds;

  const StopUnitsCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
  });
}

/// Data-Oriented Entity Component System (Struct-of-Arrays) running at fixed 20Hz ticks.
class SimulationWorld {
  static const int ticksPerSecond = 20;
  static const int maxEntities = 1024;
  static const int maxProjectiles = 512;
  static const int maxFlowFields = 16;

  static const int teamVanguard = 0;
  static const int teamSynapse = 1;
  static const int teamNeutral = 2;

  final GameCatalog catalog;
  final int mapWidth;
  final int mapHeight;
  final DeterministicRng rng;
  final bool enableEnemyAi;

  int currentTick = 0;
  int _nextEntityId = 1;
  int _nextFlowSlot = 0;
  MatchStatus matchStatus = MatchStatus.ongoing;

  // --- Team economy & telemetry ---
  final Int32List teamMinerals = Int32List(3);
  final Int32List teamPlasma = Int32List(3);
  final Int32List teamSupplyUsed = Int32List(3);
  final Int32List teamSupplyCap = Int32List(3);
  final Int32List teamUnitsTrained = Int32List(3);
  final Int32List teamEnemiesEliminated = Int32List(3);

  // --- Contiguous Entity Arrays (Struct-of-Arrays) ---
  final Uint8List active = Uint8List(maxEntities);
  final Int32List entityIds = Int32List(maxEntities);
  final Int32List specIndices = Int32List(maxEntities);
  final Uint8List teamIds = Uint8List(maxEntities);
  final Int32List posXRaw = Int32List(maxEntities);
  final Int32List posYRaw = Int32List(maxEntities);
  final Int32List facingXRaw = Int32List(maxEntities);
  final Int32List facingYRaw = Int32List(maxEntities);
  final Int32List hp = Int32List(maxEntities);
  final Int32List maxHp = Int32List(maxEntities);
  final Int32List shield = Int32List(maxEntities);
  final Int32List maxShield = Int32List(maxEntities);
  final Int32List cooldownTicks = Int32List(maxEntities);
  final Uint8List orders = Uint8List(maxEntities);
  final Int32List targetEntityIds = Int32List(maxEntities);
  final Int32List targetXRaw = Int32List(maxEntities);
  final Int32List targetYRaw = Int32List(maxEntities);
  final Int32List flowSlots = Int32List(maxEntities);
  final Int32List cargoAmount = Int32List(maxEntities);
  final Uint8List cargoIsPlasma = Uint8List(maxEntities);
  final Int32List resourceRemaining = Int32List(maxEntities);
  final Int32List producingSpecIndex = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);
  final Int32List productionTicksLeft = Int32List(maxEntities);

  // --- Contiguous Projectile Pool ---
  final Uint8List projActive = Uint8List(maxProjectiles);
  final Uint8List projTeam = Uint8List(maxProjectiles);
  final Int32List projSpecIndex = Int32List(maxProjectiles);
  final Int32List projStartXRaw = Int32List(maxProjectiles);
  final Int32List projStartYRaw = Int32List(maxProjectiles);
  final Int32List projXRaw = Int32List(maxProjectiles);
  final Int32List projYRaw = Int32List(maxProjectiles);
  final Int32List projTargetXRaw = Int32List(maxProjectiles);
  final Int32List projTargetYRaw = Int32List(maxProjectiles);
  final Int32List projTargetEntityId = Int32List(maxProjectiles);
  final Int32List projDamage = Int32List(maxProjectiles);
  final Int32List projTicksLeft = Int32List(maxProjectiles);
  final Int32List projTotalTicks = Int32List(maxProjectiles);

  // --- Shared Flow Field Pool ---
  late final List<FlowFieldGrid> flowFields;
  final Uint8List terrainBlocked;

  final List<CommandIntent> _commandQueue = <CommandIntent>[];

  SimulationWorld({
    required this.catalog,
    this.mapWidth = 48,
    this.mapHeight = 32,
    int seed = 44201,
    this.enableEnemyAi = true,
  })  : rng = DeterministicRng(seed),
        terrainBlocked = Uint8List(mapWidth * mapHeight) {
    flowFields = List<FlowFieldGrid>.generate(
      maxFlowFields,
      (_) => FlowFieldGrid(width: mapWidth, height: mapHeight),
      growable: false,
    );
  }

  /// Populates the default Sector Cinza skirmish scenario (Vanguarda Helion vs Coletivo Synapse).
  void setupDefaultSkirmishScenario() {
    teamMinerals[teamVanguard] = 450;
    teamPlasma[teamVanguard] = 150;
    teamMinerals[teamSynapse] = 450;
    teamPlasma[teamSynapse] = 150;

    // Central basalt monolith ridge (tactical choke points)
    spawnEntity(
      specId: 'obs_basalt_monolith',
      teamId: teamNeutral,
      x: Fix32.fromInt(24),
      y: Fix32.fromInt(11),
    );
    spawnEntity(
      specId: 'obs_basalt_monolith',
      teamId: teamNeutral,
      x: Fix32.fromInt(24),
      y: Fix32.fromInt(16),
    );
    spawnEntity(
      specId: 'obs_basalt_monolith',
      teamId: teamNeutral,
      x: Fix32.fromInt(24),
      y: Fix32.fromInt(21),
    );

    // Resource nodes — West (Vanguarda natural) & East (Synapse natural) & Center contested
    spawnEntity(
      specId: 'res_exocrystal_node',
      teamId: teamNeutral,
      x: Fix32.fromInt(4),
      y: Fix32.fromInt(5),
    );
    spawnEntity(
      specId: 'res_exocrystal_node',
      teamId: teamNeutral,
      x: Fix32.fromInt(4),
      y: Fix32.fromInt(9),
    );
    spawnEntity(
      specId: 'res_plasma_geyser',
      teamId: teamNeutral,
      x: Fix32.fromInt(6),
      y: Fix32.fromInt(13),
    );

    spawnEntity(
      specId: 'res_exocrystal_node',
      teamId: teamNeutral,
      x: Fix32.fromInt(43),
      y: Fix32.fromInt(26),
    );
    spawnEntity(
      specId: 'res_exocrystal_node',
      teamId: teamNeutral,
      x: Fix32.fromInt(43),
      y: Fix32.fromInt(22),
    );
    spawnEntity(
      specId: 'res_plasma_geyser',
      teamId: teamNeutral,
      x: Fix32.fromInt(41),
      y: Fix32.fromInt(18),
    );

    // High-yield contested central crystals
    spawnEntity(
      specId: 'res_exocrystal_node',
      teamId: teamNeutral,
      x: Fix32.fromInt(24),
      y: Fix32.fromInt(5),
    );
    spawnEntity(
      specId: 'res_exocrystal_node',
      teamId: teamNeutral,
      x: Fix32.fromInt(24),
      y: Fix32.fromInt(27),
    );

    // Team 0 — Vanguarda Helion Base (Bottom-Left / West)
    spawnEntity(
      specId: 'cmd_bastion_vanguard',
      teamId: teamVanguard,
      x: Fix32.fromInt(8),
      y: Fix32.fromInt(8),
    );
    spawnEntity(
      specId: 'str_barracks_vanguard',
      teamId: teamVanguard,
      x: Fix32.fromInt(12),
      y: Fix32.fromInt(6),
    );
    spawnEntity(
      specId: 'str_refinery_vanguard',
      teamId: teamVanguard,
      x: Fix32.fromInt(8),
      y: Fix32.fromInt(13),
    );
    spawnEntity(
      specId: 'str_turret_aegis',
      teamId: teamVanguard,
      x: Fix32.fromInt(15),
      y: Fix32.fromInt(11),
    );

    final h1 = spawnEntity(
      specId: 'unt_harvester_mule',
      teamId: teamVanguard,
      x: Fix32.fromInt(6),
      y: Fix32.fromInt(7),
    );
    final h2 = spawnEntity(
      specId: 'unt_harvester_mule',
      teamId: teamVanguard,
      x: Fix32.fromInt(6),
      y: Fix32.fromInt(9),
    );
    spawnEntity(
      specId: 'hero_commander_kael',
      teamId: teamVanguard,
      x: Fix32.fromInt(13),
      y: Fix32.fromInt(10),
    );
    spawnEntity(
      specId: 'unt_exo_trooper',
      teamId: teamVanguard,
      x: Fix32.fromInt(14),
      y: Fix32.fromInt(8),
    );
    spawnEntity(
      specId: 'unt_exo_trooper',
      teamId: teamVanguard,
      x: Fix32.fromInt(14),
      y: Fix32.fromInt(12),
    );
    spawnEntity(
      specId: 'unt_sabre_tank',
      teamId: teamVanguard,
      x: Fix32.fromInt(12),
      y: Fix32.fromInt(12),
    );

    // Team 1 — Coletivo Synapse Base (Bottom-Right / East)
    spawnEntity(
      specId: 'cmd_nexus_synapse',
      teamId: teamSynapse,
      x: Fix32.fromInt(39),
      y: Fix32.fromInt(23),
    );
    spawnEntity(
      specId: 'str_spawner_synapse',
      teamId: teamSynapse,
      x: Fix32.fromInt(35),
      y: Fix32.fromInt(25),
    );
    final d1 = spawnEntity(
      specId: 'unt_drone_worker',
      teamId: teamSynapse,
      x: Fix32.fromInt(41),
      y: Fix32.fromInt(24),
    );
    final d2 = spawnEntity(
      specId: 'unt_drone_worker',
      teamId: teamSynapse,
      x: Fix32.fromInt(41),
      y: Fix32.fromInt(22),
    );
    spawnEntity(
      specId: 'hero_matriarch_nyx',
      teamId: teamSynapse,
      x: Fix32.fromInt(34),
      y: Fix32.fromInt(21),
    );
    spawnEntity(
      specId: 'unt_blade_stalker',
      teamId: teamSynapse,
      x: Fix32.fromInt(33),
      y: Fix32.fromInt(23),
    );
    spawnEntity(
      specId: 'unt_blade_stalker',
      teamId: teamSynapse,
      x: Fix32.fromInt(33),
      y: Fix32.fromInt(19),
    );
    spawnEntity(
      specId: 'unt_pulse_weaver',
      teamId: teamSynapse,
      x: Fix32.fromInt(36),
      y: Fix32.fromInt(20),
    );

    // Auto-assign initial harvesters to nearest crystal nodes
    _assignNearestCrystal(h1, teamVanguard);
    _assignNearestCrystal(h2, teamVanguard);
    _assignNearestCrystal(d1, teamSynapse);
    _assignNearestCrystal(d2, teamSynapse);
  }

  void _assignNearestCrystal(int harvesterEntityId, int teamId) {
    final slot = findSlotByEntityId(harvesterEntityId);
    if (slot < 0) return;
    final hx = Fix32.fromRaw(posXRaw[slot]);
    final hy = Fix32.fromRaw(posYRaw[slot]);

    int bestCrystalId = -1;
    Fix32 bestDist = Fix32.fromInt(9999);
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isResource || resourceRemaining[i] <= 0) continue;
      final dist = FixVec2(hx, hy).distanceTo(
        FixVec2.fromRaw(posXRaw[i], posYRaw[i]),
      );
      if (dist < bestDist) {
        bestDist = dist;
        bestCrystalId = entityIds[i];
      }
    }

    if (bestCrystalId > 0) {
      orders[slot] = EntityOrder.harvestGather.index;
      targetEntityIds[slot] = bestCrystalId;
    }
  }

  int findSlotByEntityId(int entityId) {
    if (entityId <= 0) return -1;
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] != 0 && entityIds[i] == entityId) return i;
    }
    return -1;
  }

  int spawnEntity({
    required String specId,
    required int teamId,
    required Fix32 x,
    required Fix32 y,
  }) {
    final specIdx = catalog.indexOfId(specId);
    final spec = catalog.byIndex(specIdx);

    var slot = -1;
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) {
        slot = i;
        break;
      }
    }
    if (slot < 0) return -1;

    final clampedX =
        x.clamp(Fix32.one, Fix32.fromInt(mapWidth - 1));
    final clampedY =
        y.clamp(Fix32.one, Fix32.fromInt(mapHeight - 1));

    final id = _nextEntityId++;
    active[slot] = 1;
    entityIds[slot] = id;
    specIndices[slot] = specIdx;
    teamIds[slot] = teamId;
    posXRaw[slot] = clampedX.raw;
    posYRaw[slot] = clampedY.raw;
    facingXRaw[slot] = teamId == teamSynapse ? -Fix32.scaleFactor : Fix32.scaleFactor;
    facingYRaw[slot] = 0;
    hp[slot] = spec.maxHp;
    maxHp[slot] = spec.maxHp;
    shield[slot] = spec.maxShield;
    maxShield[slot] = spec.maxShield;
    cooldownTicks[slot] = 0;
    orders[slot] = EntityOrder.idle.index;
    targetEntityIds[slot] = -1;
    targetXRaw[slot] = clampedX.raw;
    targetYRaw[slot] = clampedY.raw;
    flowSlots[slot] = -1;
    cargoAmount[slot] = 0;
    cargoIsPlasma[slot] = 0;
    resourceRemaining[slot] = spec.resourceYield;
    producingSpecIndex[slot] = -1;
    productionTicksLeft[slot] = 0;

    if (teamId < 3) {
      teamSupplyUsed[teamId] += spec.supplyCost;
      teamSupplyCap[teamId] += spec.supplyProvided;
    }

    if (spec.isStructure || spec.isObstacle) {
      _stampStaticFootprint(clampedX.toIntRound(), clampedY.toIntRound(), true);
    }

    return id;
  }

  void _stampStaticFootprint(int cx, int cy, bool blocked) {
    final x0 = (cx - 1).clamp(0, mapWidth - 1);
    final y0 = (cy - 1).clamp(0, mapHeight - 1);
    final x1 = cx.clamp(0, mapWidth - 1);
    final y1 = cy.clamp(0, mapHeight - 1);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        terrainBlocked[y * mapWidth + x] = blocked ? 1 : 0;
      }
    }
    for (final grid in flowFields) {
      grid.setBlockedRect(x0, y0, x1, y1, blocked: blocked);
    }
  }

  void enqueueCommand(CommandIntent command) {
    _commandQueue.add(command);
  }

  int _allocateFlowField(int goalCellX, int goalCellY) {
    final slot = _nextFlowSlot % maxFlowFields;
    _nextFlowSlot++;
    flowFields[slot].compute(goalCellX, goalCellY);
    return slot;
  }

  /// Advances the deterministic simulation by exactly 1 fixed tick (50ms at 20Hz).
  void stepTick() {
    if (matchStatus != MatchStatus.ongoing) return;

    _processScheduledCommands();
    if (enableEnemyAi && currentTick % 30 == 0) {
      _runSynapseTacticalAi();
    }

    _updateStructuresAndShields();
    _updateHarvesters();
    _updateMovementAndCombat();
    _updateProjectiles();
    _evaluateMatchVictory();

    currentTick++;
  }

  void _processScheduledCommands() {
    if (_commandQueue.isEmpty) return;

    // Sort deterministically by (scheduledTick, teamId, sequence)
    _commandQueue.sort((a, b) {
      final t = a.scheduledTick.compareTo(b.scheduledTick);
      if (t != 0) return t;
      final team = a.teamId.compareTo(b.teamId);
      if (team != 0) return team;
      return a.sequence.compareTo(b.sequence);
    });

    final remaining = <CommandIntent>[];
    for (final cmd in _commandQueue) {
      if (cmd.scheduledTick > currentTick) {
        remaining.add(cmd);
        continue;
      }
      _applyCommand(cmd);
    }
    _commandQueue
      ..clear()
      ..addAll(remaining);
  }

  void _applyCommand(CommandIntent cmd) {
    switch (cmd) {
      case MoveUnitsCommand():
        final goalX = cmd.targetX.clamp(
          Fix32.one,
          Fix32.fromInt(mapWidth - 1),
        );
        final goalY = cmd.targetY.clamp(
          Fix32.one,
          Fix32.fromInt(mapHeight - 1),
        );
        final flowSlot =
            _allocateFlowField(goalX.toIntFloor(), goalY.toIntFloor());
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          final spec = catalog.byIndex(specIndices[slot]);
          if (!spec.isMobile) continue;
          orders[slot] = cmd.attackMove
              ? EntityOrder.attackMove.index
              : EntityOrder.move.index;
          targetXRaw[slot] = goalX.raw;
          targetYRaw[slot] = goalY.raw;
          targetEntityIds[slot] = -1;
          flowSlots[slot] = flowSlot;
        }

      case TargetEntityCommand():
        final targetSlot = findSlotByEntityId(cmd.targetEntityId);
        if (targetSlot < 0) return;
        final targetSpec = catalog.byIndex(specIndices[targetSlot]);
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          final spec = catalog.byIndex(specIndices[slot]);
          if (targetSpec.isResource && spec.isHarvester) {
            orders[slot] = EntityOrder.harvestGather.index;
            targetEntityIds[slot] = cmd.targetEntityId;
          } else if (teamIds[targetSlot] != cmd.teamId && spec.canAttack) {
            orders[slot] = EntityOrder.attackTarget.index;
            targetEntityIds[slot] = cmd.targetEntityId;
          }
        }

      case ProduceUnitCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        if (producingSpecIndex[structSlot] >= 0) return; // Already busy
        final structSpec = catalog.byIndex(specIndices[structSlot]);
        if (!structSpec.producesIds.contains(cmd.unitSpecId)) return;

        final unitIdx = catalog.indexOfId(cmd.unitSpecId);
        final unitSpec = catalog.byIndex(unitIdx);
        final t = cmd.teamId;
        if (teamMinerals[t] < unitSpec.mineralCost ||
            teamPlasma[t] < unitSpec.plasmaCost) {
          return;
        }
        if (teamSupplyUsed[t] + unitSpec.supplyCost > teamSupplyCap[t]) {
          return;
        }

        teamMinerals[t] -= unitSpec.mineralCost;
        teamPlasma[t] -= unitSpec.plasmaCost;
        producingSpecIndex[structSlot] = unitIdx;
        productionTicksLeft[structSlot] = unitSpec.buildTicks;

      case StopUnitsCommand():
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          orders[slot] = EntityOrder.idle.index;
          targetEntityIds[slot] = -1;
          flowSlots[slot] = -1;
        }
    }
  }

  void _runSynapseTacticalAi() {
    // Train units if resources permit
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 || teamIds[i] != teamSynapse) continue;
      if (producingSpecIndex[i] >= 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.id == 'str_spawner_synapse') {
        final pickWeaver =
            teamPlasma[teamSynapse] >= 50 && rng.nextRange(100) < 35;
        final unitId =
            pickWeaver ? 'unt_pulse_weaver' : 'unt_blade_stalker';
        _applyCommand(
          ProduceUnitCommand(
            scheduledTick: currentTick,
            teamId: teamSynapse,
            sequence: i,
            structureEntityId: entityIds[i],
            unitSpecId: unitId,
          ),
        );
      }
    }

    // Launch periodic attack waves when Synapse gathers >= 5 combat units
    if (currentTick > 0 && currentTick % 240 == 0) {
      final raiders = <int>[];
      for (var i = 0; i < maxEntities; i++) {
        if (active[i] == 0 || teamIds[i] != teamSynapse) continue;
        final spec = catalog.byIndex(specIndices[i]);
        if (spec.isMobile && !spec.isHarvester &&
            spec.category != ObjectCategory.commander) {
          raiders.add(entityIds[i]);
        }
      }
      if (raiders.length >= 4) {
        _applyCommand(
          MoveUnitsCommand(
            scheduledTick: currentTick,
            teamId: teamSynapse,
            sequence: 999,
            entityIds: raiders,
            targetX: Fix32.fromInt(11),
            targetY: Fix32.fromInt(9),
            attackMove: true,
          ),
        );
      }
    }
  }

  void _updateStructuresAndShields() {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;

      if (cooldownTicks[i] > 0) {
        cooldownTicks[i]--;
      }

      // Regenerate shields slowly every 20 ticks (1s)
      if (currentTick % 20 == 0 &&
          maxShield[i] > 0 &&
          shield[i] < maxShield[i]) {
        final next = shield[i] + 2;
        shield[i] = next > maxShield[i] ? maxShield[i] : next;
      }

      // Tick unit production
      final prodIdx = producingSpecIndex[i];
      if (prodIdx >= 0) {
        productionTicksLeft[i]--;
        if (productionTicksLeft[i] <= 0) {
          final unitSpec = catalog.byIndex(prodIdx);
          producingSpecIndex[i] = -1;
          final sx = Fix32.fromRaw(posXRaw[i]);
          final sy = Fix32.fromRaw(posYRaw[i]);
          final offset = teamIds[i] == teamVanguard
              ? Fix32.fromInt(2)
              : Fix32.fromInt(-2);
          final jitterY = Fix32.fromMilli((rng.nextRange(5) - 2) * 600);
          final spawnedId = spawnEntity(
            specId: unitSpec.id,
            teamId: teamIds[i],
            x: sx + offset,
            y: sy + jitterY,
          );
          if (spawnedId > 0) {
            teamUnitsTrained[teamIds[i]]++;
            if (unitSpec.isHarvester) {
              _assignNearestCrystal(spawnedId, teamIds[i]);
            }
          }
        }
      }
    }
  }

  void _updateHarvesters() {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isHarvester) continue;

      final order = EntityOrder.values[orders[i]];
      if (order == EntityOrder.harvestGather) {
        final resSlot = findSlotByEntityId(targetEntityIds[i]);
        if (resSlot < 0 || resourceRemaining[resSlot] <= 0) {
          _assignNearestCrystal(entityIds[i], teamIds[i]);
          continue;
        }
        final pos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final resPos = FixVec2.fromRaw(posXRaw[resSlot], posYRaw[resSlot]);
        final dist = pos.distanceTo(resPos);
        if (dist <= Fix32.fromMilli(1750)) {
          if (cooldownTicks[i] == 0) {
            final resSpec = catalog.byIndex(specIndices[resSlot]);
            final amount = spec.harvestCapacity < resourceRemaining[resSlot]
                ? spec.harvestCapacity
                : resourceRemaining[resSlot];
            resourceRemaining[resSlot] -= amount;
            cargoAmount[i] = amount;
            cargoIsPlasma[i] = resSpec.id == 'res_plasma_geyser' ? 1 : 0;
            cooldownTicks[i] = 16;
            orders[i] = EntityOrder.harvestReturn.index;
          }
        } else {
          _steerDirectlyToward(i, resPos, spec.moveSpeedMilliCellsPerSec);
        }
      } else if (order == EntityOrder.harvestReturn) {
        final baseSlot = _findNearestCommandCenterSlot(teamIds[i], i);
        if (baseSlot < 0) {
          orders[i] = EntityOrder.idle.index;
          continue;
        }
        final pos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final basePos = FixVec2.fromRaw(posXRaw[baseSlot], posYRaw[baseSlot]);
        if (pos.distanceTo(basePos) <= Fix32.fromMilli(2300)) {
          if (cargoIsPlasma[i] != 0) {
            teamPlasma[teamIds[i]] += cargoAmount[i];
          } else {
            teamMinerals[teamIds[i]] += cargoAmount[i];
          }
          cargoAmount[i] = 0;
          orders[i] = EntityOrder.harvestGather.index;
        } else {
          _steerDirectlyToward(i, basePos, spec.moveSpeedMilliCellsPerSec);
        }
      }
    }
  }

  int _findNearestCommandCenterSlot(int teamId, int fromSlot) {
    final fromPos = FixVec2.fromRaw(posXRaw[fromSlot], posYRaw[fromSlot]);
    var bestSlot = -1;
    var bestDist = Fix32.fromInt(9999);
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 || teamIds[i] != teamId) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.id != 'cmd_bastion_vanguard' &&
          spec.id != 'cmd_nexus_synapse' &&
          spec.id != 'str_refinery_vanguard') {
        continue;
      }
      final d =
          fromPos.distanceTo(FixVec2.fromRaw(posXRaw[i], posYRaw[i]));
      if (d < bestDist) {
        bestDist = d;
        bestSlot = i;
      }
    }
    return bestSlot;
  }

  void _updateMovementAndCombat() {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      final order = EntityOrder.values[orders[i]];

      // 1. Combat target resolution for armed units & defensive turrets
      if (spec.canAttack) {
        var enemySlot = -1;
        if (order == EntityOrder.attackTarget) {
          enemySlot = findSlotByEntityId(targetEntityIds[i]);
          if (enemySlot < 0) {
            orders[i] = EntityOrder.idle.index;
          }
        }
        if (enemySlot < 0 &&
            (order == EntityOrder.idle || order == EntityOrder.attackMove)) {
          enemySlot = _findNearestEnemyInSight(i, spec.sightRangeMilliCells);
        }

        if (enemySlot >= 0) {
          final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
          final enemyPos =
              FixVec2.fromRaw(posXRaw[enemySlot], posYRaw[enemySlot]);
          final dist = myPos.distanceTo(enemyPos);
          final range = Fix32.fromMilli(spec.attackRangeMilliCells);

          if (dist <= range) {
            final aim = (enemyPos - myPos).normalized();
            if (aim != FixVec2.zero) {
              facingXRaw[i] = aim.x.raw;
              facingYRaw[i] = aim.y.raw;
            }
            if (cooldownTicks[i] == 0) {
              _fireWeapon(i, enemySlot, spec);
              cooldownTicks[i] = spec.attackCooldownTicks;
            }
            continue; // Hold position while firing in range
          } else if (spec.isMobile &&
              (order == EntityOrder.attackTarget ||
                  order == EntityOrder.attackMove)) {
            _steerDirectlyToward(i, enemyPos, spec.moveSpeedMilliCellsPerSec);
            continue;
          }
        }
      }

      // 2. Flow Field movement for move / attackMove orders
      if (spec.isMobile &&
          (order == EntityOrder.move || order == EntityOrder.attackMove)) {
        final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final goalPos = FixVec2.fromRaw(targetXRaw[i], targetYRaw[i]);
        if (myPos.distanceTo(goalPos) <= Fix32.fromMilli(850)) {
          orders[i] = EntityOrder.idle.index;
          flowSlots[i] = -1;
          continue;
        }

        final fSlot = flowSlots[i];
        FixVec2 moveDir;
        if (fSlot >= 0 && fSlot < maxFlowFields) {
          moveDir = flowFields[fSlot].lookupDirection(myPos.x, myPos.y);
          if (moveDir == FixVec2.zero) {
            moveDir = (goalPos - myPos).normalized();
          }
        } else {
          moveDir = (goalPos - myPos).normalized();
        }
        _applyStepVelocityWithSeparation(
          i,
          moveDir,
          spec.moveSpeedMilliCellsPerSec,
        );
      }
    }
  }

  int _findNearestEnemyInSight(int slot, int sightMilliCells) {
    final myTeam = teamIds[slot];
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
    var bestDist = Fix32.fromMilli(sightMilliCells);
    var bestSlot = -1;

    for (var j = 0; j < maxEntities; j++) {
      if (active[j] == 0) continue;
      final otherTeam = teamIds[j];
      if (otherTeam == myTeam || otherTeam == teamNeutral) continue;
      final d = myPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j]));
      if (d <= bestDist) {
        bestDist = d;
        bestSlot = j;
      }
    }
    return bestSlot;
  }

  void _steerDirectlyToward(
      int slot, FixVec2 target, int speedMilliCellsPerSec) {
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
    final dir = (target - myPos).normalized();
    _applyStepVelocityWithSeparation(slot, dir, speedMilliCellsPerSec);
  }

  void _applyStepVelocityWithSeparation(
    int slot,
    FixVec2 desiredDir,
    int speedMilliCellsPerSec,
  ) {
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);

    // Deterministic lightweight neighbor separation (prevents unit stacking)
    var sepX = Fix32.zero;
    var sepY = Fix32.zero;
    final minSep = Fix32.fromMilli(850);
    for (var j = 0; j < maxEntities; j++) {
      if (j == slot || active[j] == 0) continue;
      final otherSpec = catalog.byIndex(specIndices[j]);
      if (!otherSpec.isMobile) continue;
      final dx = myPos.x - Fix32.fromRaw(posXRaw[j]);
      final dy = myPos.y - Fix32.fromRaw(posYRaw[j]);
      if (dx.abs() > minSep || dy.abs() > minSep) continue;
      final diff = FixVec2(dx, dy);
      final dist = diff.length();
      if (dist > Fix32.zero && dist < minSep) {
        final push = diff.normalized().scale(Fix32.fromMilli(350));
        sepX = sepX + push.x;
        sepY = sepY + push.y;
      } else if (dist == Fix32.zero && slot < j) {
        sepX = sepX + Fix32.fromMilli(200);
      }
    }

    final combined =
        FixVec2(desiredDir.x + sepX, desiredDir.y + sepY).normalized();
    if (combined == FixVec2.zero) return;

    facingXRaw[slot] = combined.x.raw;
    facingYRaw[slot] = combined.y.raw;

    final stepSpeed =
        Fix32.fromMilli(speedMilliCellsPerSec ~/ ticksPerSecond);
    final nextX = (myPos.x + combined.x * stepSpeed)
        .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1));
    final nextY = (myPos.y + combined.y * stepSpeed)
        .clamp(Fix32.one, Fix32.fromInt(mapHeight - 1));

    final cellIdx =
        nextY.toIntFloor() * mapWidth + nextX.toIntFloor();
    if (terrainBlocked[cellIdx] == 0) {
      posXRaw[slot] = nextX.raw;
      posYRaw[slot] = nextY.raw;
    }
  }

  void _fireWeapon(int attackerSlot, int targetSlot, GameObjectSpec spec) {
    final projId = spec.projectileId ?? 'prj_kinetic_lance';
    final projIdx = catalog.indexOfId(projId);

    for (var p = 0; p < maxProjectiles; p++) {
      if (projActive[p] == 0) {
        projActive[p] = 1;
        projTeam[p] = teamIds[attackerSlot];
        projSpecIndex[p] = projIdx;
        projStartXRaw[p] = posXRaw[attackerSlot];
        projStartYRaw[p] = posYRaw[attackerSlot];
        projXRaw[p] = posXRaw[attackerSlot];
        projYRaw[p] = posYRaw[attackerSlot];
        projTargetXRaw[p] = posXRaw[targetSlot];
        projTargetYRaw[p] = posYRaw[targetSlot];
        projTargetEntityId[p] = entityIds[targetSlot];
        projDamage[p] = spec.attackDamage;
        projTotalTicks[p] = 5;
        projTicksLeft[p] = 5;
        return;
      }
    }
    // Fallback instant hit if projectile pool is saturated
    _applyDamage(targetSlot, spec.attackDamage, teamIds[attackerSlot]);
  }

  void _updateProjectiles() {
    for (var p = 0; p < maxProjectiles; p++) {
      if (projActive[p] == 0) continue;

      final tSlot = findSlotByEntityId(projTargetEntityId[p]);
      if (tSlot >= 0) {
        projTargetXRaw[p] = posXRaw[tSlot];
        projTargetYRaw[p] = posYRaw[tSlot];
      }

      projTicksLeft[p]--;
      if (projTicksLeft[p] <= 0) {
        projActive[p] = 0;
        if (tSlot >= 0) {
          _applyDamage(tSlot, projDamage[p], projTeam[p]);
        }
      } else {
        final total = projTotalTicks[p];
        final elapsed = total - projTicksLeft[p];
        projXRaw[p] = projStartXRaw[p] +
            ((projTargetXRaw[p] - projStartXRaw[p]) * elapsed) ~/ total;
        projYRaw[p] = projStartYRaw[p] +
            ((projTargetYRaw[p] - projStartYRaw[p]) * elapsed) ~/ total;
      }
    }
  }

  void _applyDamage(int victimSlot, int rawDamage, int attackerTeam) {
    if (active[victimSlot] == 0) return;
    final victimSpec = catalog.byIndex(specIndices[victimSlot]);

    var remaining = rawDamage;
    if (shield[victimSlot] > 0) {
      final absorbed =
          remaining <= shield[victimSlot] ? remaining : shield[victimSlot];
      shield[victimSlot] -= absorbed;
      remaining -= absorbed;
    }

    if (remaining > 0) {
      final mitigated = remaining - victimSpec.armor;
      final finalDmg = mitigated < 1 ? 1 : mitigated;
      hp[victimSlot] -= finalDmg;
    }

    if (hp[victimSlot] <= 0) {
      active[victimSlot] = 0;
      final vTeam = teamIds[victimSlot];
      if (vTeam < 3) {
        teamSupplyUsed[vTeam] =
            (teamSupplyUsed[vTeam] - victimSpec.supplyCost).clamp(0, 999);
        teamSupplyCap[vTeam] =
            (teamSupplyCap[vTeam] - victimSpec.supplyProvided).clamp(0, 999);
      }
      if (attackerTeam < 3) {
        teamEnemiesEliminated[attackerTeam]++;
      }
      if (victimSpec.isStructure || victimSpec.isObstacle) {
        _stampStaticFootprint(
          Fix32.fromRaw(posXRaw[victimSlot]).toIntRound(),
          Fix32.fromRaw(posYRaw[victimSlot]).toIntRound(),
          false,
        );
      }
    }
  }

  void _evaluateMatchVictory() {
    var team0HasStructures = false;
    var team1HasStructures = false;
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isStructure) continue;
      if (teamIds[i] == teamVanguard) team0HasStructures = true;
      if (teamIds[i] == teamSynapse) team1HasStructures = true;
    }
    if (!team1HasStructures && team0HasStructures) {
      matchStatus = MatchStatus.team0Victory;
    } else if (!team0HasStructures && team1HasStructures) {
      matchStatus = MatchStatus.team1Victory;
    }
  }

  /// Computes a bit-exact 32-bit FNV-1a checksum of the entire deterministic simulation state.
  /// Used for Lockstep desync detection and server-side replay verification.
  int computeStateHash() {
    int hash = 0x811C9DC5;
    void mix(int value) {
      for (var shift = 0; shift < 32; shift += 8) {
        hash ^= (value >> shift) & 0xFF;
        hash = (hash * 0x01000193) & 0xFFFFFFFF;
      }
    }

    mix(currentTick);
    mix(rng.state);
    mix(matchStatus.index);
    for (var t = 0; t < 2; t++) {
      mix(teamMinerals[t]);
      mix(teamPlasma[t]);
      mix(teamSupplyUsed[t]);
      mix(teamSupplyCap[t]);
    }
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      mix(entityIds[i]);
      mix(specIndices[i]);
      mix(teamIds[i]);
      mix(posXRaw[i]);
      mix(posYRaw[i]);
      mix(hp[i]);
      mix(shield[i]);
      mix(orders[i]);
      mix(cargoAmount[i]);
      mix(resourceRemaining[i]);
    }
    return hash;
  }

  String get stateHashHex =>
      computeStateHash().toUnsigned(32).toRadixString(16).padLeft(8, '0');
}
