import 'dart:typed_data';

import '../catalog/game_object_spec.dart';
import '../math/deterministic_rng.dart';
import '../math/fix32.dart';
import '../pathfinding/flow_field.dart';
import '../scenarios/map_scenarios.dart';

enum EntityOrder {
  idle,
  move,
  attackMove,
  attackTarget,
  harvestGather,
  harvestReturn,
  constructStructure,
}

enum MatchStatus {
  ongoing,
  team0Victory,
  team1Victory,
}

enum SimEventType {
  weaponShot,
  explosion,
  abilityPulse,
  structureCompleted,
  unitTrained,
  entityDestroyed,
}

/// Lightweight read-only visual/audio event emitted during [SimulationWorld.stepTick].
/// Never mutates simulation state; consumed optionally by client renderers and audio.
class SimVfxEvent {
  final SimEventType type;
  final int tick;
  final int teamId;
  final Fix32 x;
  final Fix32 y;
  final Fix32 radius;
  final String specId;

  const SimVfxEvent({
    required this.type,
    required this.tick,
    required this.teamId,
    required this.x,
    required this.y,
    required this.radius,
    this.specId = '',
  });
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

  Map<String, dynamic> toJson();

  static CommandIntent fromJson(Map<String, dynamic> json) {
    final type = json['t'] as String;
    final tick = (json['tick'] as num).toInt();
    final team = (json['team'] as num).toInt();
    final seq = (json['seq'] as num).toInt();

    switch (type) {
      case 'move':
        return MoveUnitsCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>))
              .map((e) => (e as num).toInt())
              .toList(growable: false),
          targetX: Fix32.fromRaw((json['tx'] as num).toInt()),
          targetY: Fix32.fromRaw((json['ty'] as num).toInt()),
          attackMove: (json['am'] as bool?) ?? false,
        );
      case 'target':
        return TargetEntityCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>))
              .map((e) => (e as num).toInt())
              .toList(growable: false),
          targetEntityId: (json['tid'] as num).toInt(),
        );
      case 'produce':
        return ProduceUnitCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          structureEntityId: (json['sid'] as num).toInt(),
          unitSpecId: json['uid'] as String,
        );
      case 'cancel_prod':
        return CancelProductionCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          structureEntityId: (json['sid'] as num).toInt(),
        );
      case 'rally':
        return SetRallyPointCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          structureEntityId: (json['sid'] as num).toInt(),
          rallyX: Fix32.fromRaw((json['rx'] as num).toInt()),
          rallyY: Fix32.fromRaw((json['ry'] as num).toInt()),
        );
      case 'build':
        return BuildStructureCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          workerEntityId: (json['wid'] as num).toInt(),
          structureSpecId: json['spec'] as String,
          cellX: (json['cx'] as num).toInt(),
          cellY: (json['cy'] as num).toInt(),
        );
      case 'ability':
        return CastAbilityCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          casterEntityId: (json['cid'] as num).toInt(),
        );
      case 'stop':
        return StopUnitsCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>))
              .map((e) => (e as num).toInt())
              .toList(growable: false),
        );
      default:
        throw FormatException('Unknown CommandIntent type: $type');
    }
  }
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

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'move',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
        'tx': targetX.raw,
        'ty': targetY.raw,
        'am': attackMove,
      };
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

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'target',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
        'tid': targetEntityId,
      };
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

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'produce',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'sid': structureEntityId,
        'uid': unitSpecId,
      };
}

class CancelProductionCommand extends CommandIntent {
  final int structureEntityId;

  const CancelProductionCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.structureEntityId,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'cancel_prod',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'sid': structureEntityId,
      };
}

class SetRallyPointCommand extends CommandIntent {
  final int structureEntityId;
  final Fix32 rallyX;
  final Fix32 rallyY;

  const SetRallyPointCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.structureEntityId,
    required this.rallyX,
    required this.rallyY,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'rally',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'sid': structureEntityId,
        'rx': rallyX.raw,
        'ry': rallyY.raw,
      };
}

class BuildStructureCommand extends CommandIntent {
  final int workerEntityId;
  final String structureSpecId;
  final int cellX;
  final int cellY;

  const BuildStructureCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.workerEntityId,
    required this.structureSpecId,
    required this.cellX,
    required this.cellY,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'build',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'wid': workerEntityId,
        'spec': structureSpecId,
        'cx': cellX,
        'cy': cellY,
      };
}

class CastAbilityCommand extends CommandIntent {
  final int casterEntityId;

  const CastAbilityCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.casterEntityId,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'ability',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'cid': casterEntityId,
      };
}

class StopUnitsCommand extends CommandIntent {
  final List<int> entityIds;

  const StopUnitsCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'stop',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
      };
}

/// Data-Oriented Entity Component System (Struct-of-Arrays) running at fixed 20Hz ticks.
class SimulationWorld {
  static const int ticksPerSecond = 20;
  static const int maxEntities = 1024;
  static const int maxProjectiles = 512;
  static const int maxFlowFields = 24;
  static const int maxProdQueue = 5;

  static const int teamVanguard = 0;
  static const int teamSynapse = 1;
  static const int teamNeutral = 2;

  static const int fogUnexplored = 0;
  static const int fogExplored = 1;
  static const int fogVisible = 2;

  final GameCatalog catalog;
  final int mapWidth;
  final int mapHeight;
  final int initialSeed;
  final DeterministicRng rng;
  final bool enableEnemyAi;
  final int aiTeam;
  final AiDifficulty aiDifficulty;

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
  final Int32List teamStructuresBuilt = Int32List(3);
  final Int32List teamEnemiesEliminated = Int32List(3);
  final Uint8List _teamHadStructures = Uint8List(3);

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
  final Int32List abilityCooldownLeft = Int32List(maxEntities);
  final Uint8List orders = Uint8List(maxEntities);
  final Int32List targetEntityIds = Int32List(maxEntities);
  final Int32List targetXRaw = Int32List(maxEntities);
  final Int32List targetYRaw = Int32List(maxEntities);
  final Int32List flowSlots = Int32List(maxEntities);
  final Int32List cargoAmount = Int32List(maxEntities);
  final Uint8List cargoIsPlasma = Uint8List(maxEntities);
  final Int32List resourceRemaining = Int32List(maxEntities);

  // --- Construction & Multi-Slot Production Queue ---
  final Uint8List underConstruction = Uint8List(maxEntities);
  final Int32List constructionTicksLeft = Int32List(maxEntities);
  final Int32List constructionTotalTicks = Int32List(maxEntities);
  final Int32List producingSpecIndex = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);
  final Int32List productionTicksLeft = Int32List(maxEntities);
  final Int32List prodQueueCount = Int32List(maxEntities);
  final Int32List prodQueueSpecs = Int32List(maxEntities * maxProdQueue)
    ..fillRange(0, maxEntities * maxProdQueue, -1);
  final Int32List rallyXRaw = Int32List(maxEntities);
  final Int32List rallyYRaw = Int32List(maxEntities);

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
  final Int32List projSplashMilli = Int32List(maxProjectiles);
  final Int32List projTicksLeft = Int32List(maxProjectiles);
  final Int32List projTotalTicks = Int32List(maxProjectiles);

  // --- Shared Flow Field Pool & Fog of War Grids ---
  late final List<FlowFieldGrid> flowFields;
  final Uint8List terrainBlocked;
  final Uint8List fogTeam0;
  final Uint8List fogTeam1;

  final List<CommandIntent> _commandQueue = <CommandIntent>[];
  final List<CommandIntent> recordedCommands = <CommandIntent>[];
  final List<SimVfxEvent> recentEvents = <SimVfxEvent>[];

  SimulationWorld({
    required this.catalog,
    this.mapWidth = 48,
    this.mapHeight = 32,
    int seed = 44201,
    this.enableEnemyAi = true,
    this.aiTeam = teamSynapse,
    this.aiDifficulty = AiDifficulty.veteran,
  })  : initialSeed = seed,
        rng = DeterministicRng(seed),
        terrainBlocked = Uint8List(mapWidth * mapHeight),
        fogTeam0 = Uint8List(mapWidth * mapHeight),
        fogTeam1 = Uint8List(mapWidth * mapHeight) {
    flowFields = List<FlowFieldGrid>.generate(
      maxFlowFields,
      (_) => FlowFieldGrid(width: mapWidth, height: mapHeight),
      growable: false,
    );
  }

  factory SimulationWorld.forMap({
    required GameCatalog catalog,
    required String mapId,
    int seed = 44201,
    bool enableEnemyAi = true,
    int aiTeam = teamSynapse,
    AiDifficulty aiDifficulty = AiDifficulty.veteran,
  }) {
    final map = TheaterMaps.byId(mapId);
    final world = SimulationWorld(
      catalog: catalog,
      mapWidth: map.width,
      mapHeight: map.height,
      seed: seed,
      enableEnemyAi: enableEnemyAi,
      aiTeam: aiTeam,
      aiDifficulty: aiDifficulty,
    );
    world.setupScenario(mapId: map.id);
    return world;
  }

  /// Backward-compatible default scenario setup (`sector_cinza_01`).
  void setupDefaultSkirmishScenario() {
    setupScenario(mapId: 'sector_cinza_01');
  }

  /// Populates one of the official Kepler-442c tactical theaters deterministically.
  void setupScenario({String mapId = 'sector_cinza_01'}) {
    teamMinerals[teamVanguard] = 450;
    teamPlasma[teamVanguard] = 150;
    teamMinerals[teamSynapse] = 450;
    teamPlasma[teamSynapse] = 150;

    if (enableEnemyAi && (aiTeam == teamVanguard || aiTeam == teamSynapse)) {
      teamMinerals[aiTeam] += aiDifficulty.startingBonusMinerals;
      teamPlasma[aiTeam] += aiDifficulty.startingBonusPlasma;
    }

    if (mapId == 'fissura_nove_02') {
      _populateFissuraNove();
    } else if (mapId == 'cratera_helion_03') {
      _populateCrateraHelion();
    } else {
      _populateSectorCinza();
    }

    _recomputeFogOfWar();
  }

  void _populateSectorCinza() {
    // Central basalt monolith ridge (tactical choke points)
    for (final cy in const [11, 16, 21]) {
      spawnEntity(
        specId: 'obs_basalt_monolith',
        teamId: teamNeutral,
        x: Fix32.fromInt(24),
        y: Fix32.fromInt(cy),
      );
    }

    // West & East natural resources + Central high-yield crystals
    for (final pt in const [
      (4, 5, 'res_exocrystal_node'),
      (4, 9, 'res_exocrystal_node'),
      (6, 13, 'res_plasma_geyser'),
      (43, 26, 'res_exocrystal_node'),
      (43, 22, 'res_exocrystal_node'),
      (41, 18, 'res_plasma_geyser'),
      (24, 5, 'res_exocrystal_node'),
      (20, 4, 'res_plasma_geyser'),
      (24, 27, 'res_exocrystal_node'),
      (28, 28, 'res_plasma_geyser'),
    ]) {
      spawnEntity(
        specId: pt.$3,
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    _spawnStandardVanguardBase(8, 8, withHero: true);
    _spawnStandardSynapseBase(39, 23, withHero: true);
  }

  void _populateFissuraNove() {
    // Twin magmatic lava belts (impassable by ground, traversable by air!)
    for (final pt in const [
      (27, 8, 'obs_lava_fissure'),
      (27, 12, 'obs_lava_fissure'),
      (28, 18, 'obs_basalt_monolith'),
      (29, 24, 'obs_lava_fissure'),
      (29, 28, 'obs_lava_fissure'),
      (19, 11, 'obs_basalt_monolith'),
      (37, 25, 'obs_basalt_monolith'),
    ]) {
      spawnEntity(
        specId: pt.$3,
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    // Rich plasma & crystal pockets
    for (final pt in const [
      (4, 15, 'res_exocrystal_node'),
      (4, 20, 'res_exocrystal_node'),
      (6, 24, 'res_plasma_geyser'),
      (6, 11, 'res_plasma_geyser'),
      (51, 16, 'res_exocrystal_node'),
      (51, 21, 'res_exocrystal_node'),
      (49, 12, 'res_plasma_geyser'),
      (49, 25, 'res_plasma_geyser'),
      (28, 4, 'res_exocrystal_node'),
      (28, 32, 'res_exocrystal_node'),
    ]) {
      spawnEntity(
        specId: pt.$3,
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    _spawnStandardVanguardBase(9, 18, withHero: true);
    _spawnStandardSynapseBase(46, 18, withHero: true);
  }

  void _populateCrateraHelion() {
    teamMinerals[teamVanguard] += 150;
    teamPlasma[teamVanguard] += 75;
    teamMinerals[teamSynapse] += 150;
    teamPlasma[teamSynapse] += 75;

    for (final pt in const [
      (30, 14, 'obs_basalt_monolith'),
      (30, 20, 'obs_lava_fissure'),
      (30, 26, 'obs_basalt_monolith'),
      (20, 26, 'obs_lava_fissure'),
      (40, 14, 'obs_lava_fissure'),
    ]) {
      spawnEntity(
        specId: pt.$3,
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    for (final pt in const [
      (4, 6, 'res_exocrystal_node'),
      (4, 11, 'res_exocrystal_node'),
      (7, 15, 'res_plasma_geyser'),
      (55, 33, 'res_exocrystal_node'),
      (55, 28, 'res_exocrystal_node'),
      (52, 24, 'res_plasma_geyser'),
      // Northern & Southern expansion plateaus
      (46, 7, 'res_exocrystal_node'),
      (49, 9, 'res_plasma_geyser'),
      (14, 33, 'res_exocrystal_node'),
      (11, 31, 'res_plasma_geyser'),
      (30, 6, 'res_exocrystal_node'),
      (30, 34, 'res_exocrystal_node'),
    ]) {
      spawnEntity(
        specId: pt.$3,
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    _spawnStandardVanguardBase(9, 9, withHero: true, withTier2: true);
    _spawnStandardSynapseBase(50, 30, withHero: true, withTier2: true);
  }

  void _spawnStandardVanguardBase(
    int bx,
    int by, {
    bool withHero = true,
    bool withTier2 = false,
  }) {
    spawnEntity(
      specId: 'cmd_bastion_vanguard',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx),
      y: Fix32.fromInt(by),
    );
    spawnEntity(
      specId: 'str_barracks_vanguard',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx + 4),
      y: Fix32.fromInt((by - 2).clamp(3, mapHeight - 4)),
    );
    spawnEntity(
      specId: 'str_refinery_vanguard',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx),
      y: Fix32.fromInt((by + 5).clamp(3, mapHeight - 4)),
    );
    spawnEntity(
      specId: 'str_turret_aegis',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx + 7),
      y: Fix32.fromInt((by + 3).clamp(3, mapHeight - 4)),
    );
    if (withTier2) {
      spawnEntity(
        specId: 'str_hangar_vanguard',
        teamId: teamVanguard,
        x: Fix32.fromInt(bx + 4),
        y: Fix32.fromInt((by + 5).clamp(3, mapHeight - 4)),
      );
      spawnEntity(
        specId: 'unt_valkyrie_air',
        teamId: teamVanguard,
        x: Fix32.fromInt(bx + 6),
        y: Fix32.fromInt((by + 6).clamp(2, mapHeight - 3)),
      );
    }

    final h1 = spawnEntity(
      specId: 'unt_harvester_mule',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx - 2),
      y: Fix32.fromInt(by - 1),
    );
    final h2 = spawnEntity(
      specId: 'unt_harvester_mule',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx - 2),
      y: Fix32.fromInt(by + 1),
    );
    final h3 = spawnEntity(
      specId: 'unt_harvester_mule',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx - 2),
      y: Fix32.fromInt((by + 3).clamp(2, mapHeight - 3)),
    );
    if (withHero) {
      spawnEntity(
        specId: 'hero_commander_kael',
        teamId: teamVanguard,
        x: Fix32.fromInt(bx + 5),
        y: Fix32.fromInt(by + 2),
      );
    }
    spawnEntity(
      specId: 'unt_exo_trooper',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx + 6),
      y: Fix32.fromInt(by),
    );
    spawnEntity(
      specId: 'unt_exo_trooper',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx + 6),
      y: Fix32.fromInt((by + 4).clamp(2, mapHeight - 3)),
    );
    spawnEntity(
      specId: 'unt_sabre_tank',
      teamId: teamVanguard,
      x: Fix32.fromInt(bx + 4),
      y: Fix32.fromInt((by + 3).clamp(2, mapHeight - 3)),
    );

    _assignNearestResource(h1, teamVanguard, preferPlasma: false);
    _assignNearestResource(h2, teamVanguard, preferPlasma: false);
    _assignNearestResource(h3, teamVanguard, preferPlasma: true);
  }

  void _spawnStandardSynapseBase(
    int bx,
    int by, {
    bool withHero = true,
    bool withTier2 = false,
  }) {
    spawnEntity(
      specId: 'cmd_nexus_synapse',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx),
      y: Fix32.fromInt(by),
    );
    spawnEntity(
      specId: 'str_spawner_synapse',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx - 4),
      y: Fix32.fromInt((by + 2).clamp(3, mapHeight - 4)),
    );
    spawnEntity(
      specId: 'str_conduit_synapse',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx),
      y: Fix32.fromInt((by - 5).clamp(3, mapHeight - 4)),
    );
    spawnEntity(
      specId: 'str_spine_turret_synapse',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx - 7),
      y: Fix32.fromInt((by - 3).clamp(3, mapHeight - 4)),
    );
    if (withTier2) {
      spawnEntity(
        specId: 'str_spire_synapse',
        teamId: teamSynapse,
        x: Fix32.fromInt(bx - 4),
        y: Fix32.fromInt((by - 5).clamp(3, mapHeight - 4)),
      );
      spawnEntity(
        specId: 'unt_specter_ray_air',
        teamId: teamSynapse,
        x: Fix32.fromInt(bx - 6),
        y: Fix32.fromInt((by - 6).clamp(2, mapHeight - 3)),
      );
    }

    final d1 = spawnEntity(
      specId: 'unt_drone_worker',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx + 2),
      y: Fix32.fromInt(by + 1),
    );
    final d2 = spawnEntity(
      specId: 'unt_drone_worker',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx + 2),
      y: Fix32.fromInt(by - 1),
    );
    final d3 = spawnEntity(
      specId: 'unt_drone_worker',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx + 2),
      y: Fix32.fromInt((by - 3).clamp(2, mapHeight - 3)),
    );
    if (withHero) {
      spawnEntity(
        specId: 'hero_matriarch_nyx',
        teamId: teamSynapse,
        x: Fix32.fromInt(bx - 5),
        y: Fix32.fromInt(by - 2),
      );
    }
    spawnEntity(
      specId: 'unt_blade_stalker',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx - 6),
      y: Fix32.fromInt(by),
    );
    spawnEntity(
      specId: 'unt_blade_stalker',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx - 6),
      y: Fix32.fromInt((by - 4).clamp(2, mapHeight - 3)),
    );
    spawnEntity(
      specId: 'unt_pulse_weaver',
      teamId: teamSynapse,
      x: Fix32.fromInt(bx - 4),
      y: Fix32.fromInt((by - 2).clamp(2, mapHeight - 3)),
    );

    _assignNearestResource(d1, teamSynapse, preferPlasma: false);
    _assignNearestResource(d2, teamSynapse, preferPlasma: false);
    _assignNearestResource(d3, teamSynapse, preferPlasma: true);
  }

  void _assignNearestResource(
    int harvesterEntityId,
    int teamId, {
    bool preferPlasma = false,
  }) {
    final slot = findSlotByEntityId(harvesterEntityId);
    if (slot < 0) return;
    final hx = Fix32.fromRaw(posXRaw[slot]);
    final hy = Fix32.fromRaw(posYRaw[slot]);

    int bestResId = -1;
    Fix32 bestDist = Fix32.fromInt(9999);
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < maxEntities; i++) {
        if (active[i] == 0) continue;
        final spec = catalog.byIndex(specIndices[i]);
        if (!spec.isResource || resourceRemaining[i] <= 0) continue;
        if (pass == 0 && preferPlasma && spec.id != 'res_plasma_geyser') {
          continue;
        }
        final dist = FixVec2(hx, hy).distanceTo(
          FixVec2.fromRaw(posXRaw[i], posYRaw[i]),
        );
        if (dist < bestDist) {
          bestDist = dist;
          bestResId = entityIds[i];
        }
      }
      if (bestResId > 0) break;
    }

    if (bestResId > 0) {
      orders[slot] = EntityOrder.harvestGather.index;
      targetEntityIds[slot] = bestResId;
    }
  }

  int findSlotByEntityId(int entityId) {
    if (entityId <= 0) return -1;
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] != 0 && entityIds[i] == entityId) return i;
    }
    return -1;
  }

  /// Checks whether [teamId] currently controls at least one completed structure of [specId].
  bool hasCompletedStructure(int teamId, String? specId) {
    if (specId == null || specId.isEmpty) return true;
    final requiredIdx = catalog.indexOfId(specId);
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] != 0 &&
          teamIds[i] == teamId &&
          specIndices[i] == requiredIdx &&
          underConstruction[i] == 0) {
        return true;
      }
    }
    return false;
  }

  bool _teamHasHeroAliveOrQueued(int teamId, int heroSpecIdx) {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 || teamIds[i] != teamId) continue;
      if (specIndices[i] == heroSpecIdx) return true;
      if (producingSpecIndex[i] == heroSpecIdx) return true;
      final qLen = prodQueueCount[i];
      for (var q = 0; q < qLen; q++) {
        if (prodQueueSpecs[i * maxProdQueue + q] == heroSpecIdx) return true;
      }
    }
    return false;
  }

  /// Validates whether [teamId] can place [structureSpecId] centered at `(cellX, cellY)`.
  bool canPlaceStructure(
    String structureSpecId,
    int teamId,
    int cellX,
    int cellY,
  ) {
    final specIdx = catalog.indexOfId(structureSpecId);
    final spec = catalog.byIndex(specIdx);
    if (!spec.isStructure) return false;
    if (!hasCompletedStructure(teamId, spec.requiresTechId)) return false;

    if (cellX < 2 ||
        cellX > mapWidth - 3 ||
        cellY < 2 ||
        cellY > mapHeight - 3) {
      return false;
    }

    for (var y = cellY - 1; y <= cellY + 1; y++) {
      for (var x = cellX - 1; x <= cellX + 1; x++) {
        if (terrainBlocked[y * mapWidth + x] != 0) return false;
      }
    }

    final center = FixVec2.fromInts(cellX, cellY);
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      final otherSpec = catalog.byIndex(specIndices[i]);
      if (otherSpec.isFlying) continue;
      if (otherSpec.isResource || otherSpec.isStructure || otherSpec.isObstacle) {
        final d = center.distanceTo(FixVec2.fromRaw(posXRaw[i], posYRaw[i]));
        if (d < Fix32.fromMilli(2350)) return false;
      }
    }
    return true;
  }

  int spawnEntity({
    required String specId,
    required int teamId,
    required Fix32 x,
    required Fix32 y,
    bool startUnderConstruction = false,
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

    final clampedX = x.clamp(Fix32.one, Fix32.fromInt(mapWidth - 1));
    final clampedY = y.clamp(Fix32.one, Fix32.fromInt(mapHeight - 1));

    final id = _nextEntityId++;
    active[slot] = 1;
    entityIds[slot] = id;
    specIndices[slot] = specIdx;
    teamIds[slot] = teamId;
    posXRaw[slot] = clampedX.raw;
    posYRaw[slot] = clampedY.raw;
    facingXRaw[slot] =
        teamId == teamSynapse ? -Fix32.scaleFactor : Fix32.scaleFactor;
    facingYRaw[slot] = 0;
    maxHp[slot] = spec.maxHp;
    maxShield[slot] = spec.maxShield;
    hp[slot] = startUnderConstruction
        ? (spec.maxHp ~/ 5).clamp(1, spec.maxHp)
        : spec.maxHp;
    shield[slot] = startUnderConstruction ? 0 : spec.maxShield;
    cooldownTicks[slot] = 0;
    abilityCooldownLeft[slot] = 0;
    orders[slot] = EntityOrder.idle.index;
    targetEntityIds[slot] = -1;
    targetXRaw[slot] = clampedX.raw;
    targetYRaw[slot] = clampedY.raw;
    flowSlots[slot] = -1;
    cargoAmount[slot] = 0;
    cargoIsPlasma[slot] = 0;
    resourceRemaining[slot] = spec.resourceYield;

    underConstruction[slot] = startUnderConstruction ? 1 : 0;
    constructionTicksLeft[slot] = startUnderConstruction ? spec.buildTicks : 0;
    constructionTotalTicks[slot] = startUnderConstruction ? spec.buildTicks : 0;

    producingSpecIndex[slot] = -1;
    productionTicksLeft[slot] = 0;
    prodQueueCount[slot] = 0;
    for (var q = 0; q < maxProdQueue; q++) {
      prodQueueSpecs[slot * maxProdQueue + q] = -1;
    }

    final defaultRallyOffset =
        teamId == teamSynapse ? Fix32.fromInt(-3) : Fix32.fromInt(3);
    rallyXRaw[slot] = (clampedX + defaultRallyOffset)
        .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1))
        .raw;
    rallyYRaw[slot] = clampedY.raw;

    if (teamId < 3) {
      teamSupplyUsed[teamId] += spec.supplyCost;
      if (!startUnderConstruction) {
        teamSupplyCap[teamId] += spec.supplyProvided;
      }
      if (spec.isStructure) {
        _teamHadStructures[teamId] = 1;
      }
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

  int cellFogState(int teamId, int cx, int cy) {
    if (cx < 0 || cx >= mapWidth || cy < 0 || cy >= mapHeight) {
      return fogUnexplored;
    }
    final idx = cy * mapWidth + cx;
    if (teamId == teamVanguard) return fogTeam0[idx];
    if (teamId == teamSynapse) return fogTeam1[idx];
    return fogVisible;
  }

  bool isSlotVisibleToTeam(int slot, int viewerTeam) {
    if (slot < 0 || active[slot] == 0) return false;
    if (teamIds[slot] == viewerTeam) return true;
    final cx = Fix32.fromRaw(posXRaw[slot]).toIntFloor().clamp(0, mapWidth - 1);
    final cy =
        Fix32.fromRaw(posYRaw[slot]).toIntFloor().clamp(0, mapHeight - 1);
    final fog = cellFogState(viewerTeam, cx, cy);
    final spec = catalog.byIndex(specIndices[slot]);
    if (spec.isResource || spec.isObstacle || spec.isStructure) {
      return fog >= fogExplored;
    }
    return fog == fogVisible;
  }

  void _recomputeFogOfWar() {
    final total = mapWidth * mapHeight;
    for (var i = 0; i < total; i++) {
      if (fogTeam0[i] == fogVisible) fogTeam0[i] = fogExplored;
      if (fogTeam1[i] == fogVisible) fogTeam1[i] = fogExplored;
    }

    for (var s = 0; s < maxEntities; s++) {
      if (active[s] == 0) continue;
      final t = teamIds[s];
      if (t != teamVanguard && t != teamSynapse) continue;
      final spec = catalog.byIndex(specIndices[s]);
      final sightMilli =
          underConstruction[s] != 0 ? 3500 : spec.sightRangeMilliCells;
      final rCells = (sightMilli + 999) ~/ 1000;
      final sightSq = sightMilli * sightMilli;
      final cx = Fix32.fromRaw(posXRaw[s]).toIntFloor();
      final cy = Fix32.fromRaw(posYRaw[s]).toIntFloor();
      final grid = t == teamVanguard ? fogTeam0 : fogTeam1;

      final minY = (cy - rCells).clamp(0, mapHeight - 1);
      final maxY = (cy + rCells).clamp(0, mapHeight - 1);
      final minX = (cx - rCells).clamp(0, mapWidth - 1);
      final maxX = (cx + rCells).clamp(0, mapWidth - 1);

      for (var y = minY; y <= maxY; y++) {
        final dym = (y - cy) * 1000;
        final dySq = dym * dym;
        for (var x = minX; x <= maxX; x++) {
          final dxm = (x - cx) * 1000;
          if (dxm * dxm + dySq <= sightSq) {
            grid[y * mapWidth + x] = fogVisible;
          }
        }
      }
    }
  }

  void enqueueCommand(CommandIntent command, {bool recordForReplay = true}) {
    _commandQueue.add(command);
    if (recordForReplay) {
      recordedCommands.add(command);
    }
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
    recentEvents.clear();

    _processScheduledCommands();
    if (enableEnemyAi &&
        (aiTeam == teamVanguard || aiTeam == teamSynapse) &&
        currentTick % aiDifficulty.aiDecisionIntervalTicks == 0) {
      _runFactionTacticalAi(aiTeam);
    }

    _updateStructuresProductionAndCooldowns();
    _updateWorkersAndHarvesters();
    _updateMovementAndCombat();
    _updateProjectiles();
    if (currentTick % 2 == 0) {
      _recomputeFogOfWar();
    }
    _evaluateMatchVictory();

    currentTick++;
  }

  void _processScheduledCommands() {
    if (_commandQueue.isEmpty) return;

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
        int? sharedGroundFlowSlot;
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
          if (spec.isFlying) {
            flowSlots[slot] = -1;
          } else {
            sharedGroundFlowSlot ??=
                _allocateFlowField(goalX.toIntFloor(), goalY.toIntFloor());
            flowSlots[slot] = sharedGroundFlowSlot;
          }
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
          } else if (teamIds[targetSlot] == cmd.teamId &&
              targetSpec.isStructure &&
              underConstruction[targetSlot] != 0 &&
              spec.isHarvester) {
            orders[slot] = EntityOrder.constructStructure.index;
            targetEntityIds[slot] = cmd.targetEntityId;
          } else if (teamIds[targetSlot] != cmd.teamId && spec.canAttack) {
            orders[slot] = EntityOrder.attackTarget.index;
            targetEntityIds[slot] = cmd.targetEntityId;
          }
        }

      case ProduceUnitCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        if (underConstruction[structSlot] != 0) return;
        final structSpec = catalog.byIndex(specIndices[structSlot]);
        if (!structSpec.producesIds.contains(cmd.unitSpecId)) return;

        final unitIdx = catalog.indexOfId(cmd.unitSpecId);
        final unitSpec = catalog.byIndex(unitIdx);
        final t = cmd.teamId;

        if (!hasCompletedStructure(t, unitSpec.requiresTechId)) return;
        if (unitSpec.category == ObjectCategory.commander &&
            _teamHasHeroAliveOrQueued(t, unitIdx)) {
          return;
        }

        final isIdleProd = producingSpecIndex[structSlot] < 0;
        if (!isIdleProd && prodQueueCount[structSlot] >= maxProdQueue) {
          return;
        }
        if (teamMinerals[t] < unitSpec.mineralCost ||
            teamPlasma[t] < unitSpec.plasmaCost) {
          return;
        }
        if (teamSupplyUsed[t] + unitSpec.supplyCost > teamSupplyCap[t]) {
          return;
        }

        teamMinerals[t] -= unitSpec.mineralCost;
        teamPlasma[t] -= unitSpec.plasmaCost;

        if (isIdleProd) {
          producingSpecIndex[structSlot] = unitIdx;
          productionTicksLeft[structSlot] = unitSpec.buildTicks;
        } else {
          final qPos = prodQueueCount[structSlot];
          prodQueueSpecs[structSlot * maxProdQueue + qPos] = unitIdx;
          prodQueueCount[structSlot] = qPos + 1;
        }

      case CancelProductionCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        final t = cmd.teamId;
        final qCount = prodQueueCount[structSlot];
        if (qCount > 0) {
          final lastIdx =
              prodQueueSpecs[structSlot * maxProdQueue + (qCount - 1)];
          prodQueueSpecs[structSlot * maxProdQueue + (qCount - 1)] = -1;
          prodQueueCount[structSlot] = qCount - 1;
          if (lastIdx >= 0) {
            final spec = catalog.byIndex(lastIdx);
            teamMinerals[t] += spec.mineralCost;
            teamPlasma[t] += spec.plasmaCost;
          }
        } else if (producingSpecIndex[structSlot] >= 0) {
          final curIdx = producingSpecIndex[structSlot];
          producingSpecIndex[structSlot] = -1;
          productionTicksLeft[structSlot] = 0;
          final spec = catalog.byIndex(curIdx);
          teamMinerals[t] += spec.mineralCost;
          teamPlasma[t] += spec.plasmaCost;
        }

      case SetRallyPointCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        rallyXRaw[structSlot] = cmd.rallyX
            .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1))
            .raw;
        rallyYRaw[structSlot] = cmd.rallyY
            .clamp(Fix32.one, Fix32.fromInt(mapHeight - 1))
            .raw;

      case BuildStructureCommand():
        final t = cmd.teamId;
        final workerSlot = findSlotByEntityId(cmd.workerEntityId);
        if (workerSlot < 0 || teamIds[workerSlot] != t) return;
        final workerSpec = catalog.byIndex(specIndices[workerSlot]);
        if (!workerSpec.buildsIds.contains(cmd.structureSpecId)) return;
        if (!canPlaceStructure(cmd.structureSpecId, t, cmd.cellX, cmd.cellY)) {
          return;
        }

        final structSpec = catalog.byId(cmd.structureSpecId);
        if (teamMinerals[t] < structSpec.mineralCost ||
            teamPlasma[t] < structSpec.plasmaCost) {
          return;
        }

        teamMinerals[t] -= structSpec.mineralCost;
        teamPlasma[t] -= structSpec.plasmaCost;

        final newStructId = spawnEntity(
          specId: cmd.structureSpecId,
          teamId: t,
          x: Fix32.fromInt(cmd.cellX),
          y: Fix32.fromInt(cmd.cellY),
          startUnderConstruction: true,
        );
        if (newStructId > 0) {
          orders[workerSlot] = EntityOrder.constructStructure.index;
          targetEntityIds[workerSlot] = newStructId;
        }

      case CastAbilityCommand():
        final slot = findSlotByEntityId(cmd.casterEntityId);
        if (slot < 0 || teamIds[slot] != cmd.teamId) return;
        if (abilityCooldownLeft[slot] > 0) return;
        final spec = catalog.byIndex(specIndices[slot]);
        if (!spec.hasActiveAbility) return;

        abilityCooldownLeft[slot] = spec.abilityCooldownTicks;
        final center = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
        final radius = Fix32.fromMilli(spec.abilityRadiusMilliCells);
        final shieldBoost = spec.abilityId == 'egis_overcharge' ? 110 : 90;

        for (var j = 0; j < maxEntities; j++) {
          if (active[j] == 0) continue;
          final otherTeam = teamIds[j];
          if (otherTeam == teamNeutral) continue;
          final dist =
              center.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j]));
          if (dist > radius) continue;

          if (otherTeam == cmd.teamId) {
            if (maxShield[j] > 0) {
              final nextS = shield[j] + shieldBoost;
              shield[j] = nextS > maxShield[j] ? maxShield[j] : nextS;
            }
          } else {
            _applyDamage(j, spec.abilityPower, cmd.teamId);
          }
        }

        recentEvents.add(
          SimVfxEvent(
            type: SimEventType.abilityPulse,
            tick: currentTick,
            teamId: cmd.teamId,
            x: center.x,
            y: center.y,
            radius: radius,
            specId: spec.abilityId ?? '',
          ),
        );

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

  void _runFactionTacticalAi(int team) {
    final isSynapse = team == teamSynapse;
    final workerSpecId =
        isSynapse ? 'unt_drone_worker' : 'unt_harvester_mule';
    final hqSpecId =
        isSynapse ? 'cmd_nexus_synapse' : 'cmd_bastion_vanguard';
    final barracksSpecId =
        isSynapse ? 'str_spawner_synapse' : 'str_barracks_vanguard';
    final tier2StructId =
        isSynapse ? 'str_spire_synapse' : 'str_hangar_vanguard';
    final turretSpecId =
        isSynapse ? 'str_spine_turret_synapse' : 'str_turret_aegis';
    final supplyStructId =
        isSynapse ? 'str_conduit_synapse' : 'str_refinery_vanguard';
    final heroSpecId =
        isSynapse ? 'hero_matriarch_nyx' : 'hero_commander_kael';

    var workerCount = 0;
    int anyWorkerId = -1;
    int hqX = mapWidth ~/ 2;
    int hqY = mapHeight ~/ 2;

    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 || teamIds[i] != team) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.isHarvester) {
        workerCount++;
        if (anyWorkerId < 0) anyWorkerId = entityIds[i];
      }
      if (spec.id == hqSpecId) {
        hqX = Fix32.fromRaw(posXRaw[i]).toIntRound();
        hqY = Fix32.fromRaw(posYRaw[i]).toIntRound();
      }
      // Auto-cast Commander ability if >= 2 enemies are nearby
      if (spec.hasActiveAbility && abilityCooldownLeft[i] == 0) {
        final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final r = Fix32.fromMilli(spec.abilityRadiusMilliCells);
        var nearbyEnemies = 0;
        for (var j = 0; j < maxEntities; j++) {
          if (active[j] == 0 ||
              teamIds[j] == team ||
              teamIds[j] == teamNeutral) {
            continue;
          }
          if (myPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j])) <= r) {
            nearbyEnemies++;
          }
        }
        if (nearbyEnemies >= 2) {
          _applyCommand(
            CastAbilityCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: 800 + i,
              casterEntityId: entityIds[i],
            ),
          );
        }
      }
    }

    // 1. Macro Base Expansion (Supply, Tier 2 Spire/Hangar, Turret)
    if (anyWorkerId > 0) {
      String? desiredBuild;
      if (teamSupplyCap[team] - teamSupplyUsed[team] <= 3 &&
          teamMinerals[team] >= 150) {
        desiredBuild = supplyStructId;
      } else if (!hasCompletedStructure(team, tier2StructId) &&
          hasCompletedStructure(team, barracksSpecId) &&
          teamMinerals[team] >= 250 &&
          teamPlasma[team] >= 100 &&
          !_hasStructureIncludingUnfinished(team, tier2StructId)) {
        desiredBuild = tier2StructId;
      } else if (aiDifficulty != AiDifficulty.recruit &&
          currentTick > 360 &&
          teamMinerals[team] >= 260 &&
          teamPlasma[team] >= 60 &&
          _countStructuresOfSpec(team, turretSpecId) < 2) {
        desiredBuild = turretSpecId;
      }

      if (desiredBuild != null) {
        final spot = _findBuildSpotNear(desiredBuild, team, hqX, hqY);
        if (spot != null) {
          _applyCommand(
            BuildStructureCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: 700,
              workerEntityId: anyWorkerId,
              structureSpecId: desiredBuild,
              cellX: spot.$1,
              cellY: spot.$2,
            ),
          );
        }
      }
    }

    // 2. Unit Production across HQ, Barracks/Spawner & Hangar/Spire
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 ||
          teamIds[i] != team ||
          underConstruction[i] != 0 ||
          producingSpecIndex[i] >= 0) {
        continue;
      }
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.id == hqSpecId) {
        if (workerCount < 5) {
          _applyCommand(
            ProduceUnitCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: i,
              structureEntityId: entityIds[i],
              unitSpecId: workerSpecId,
            ),
          );
        } else if (teamMinerals[team] >= 320 && teamPlasma[team] >= 160) {
          _applyCommand(
            ProduceUnitCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: i,
              structureEntityId: entityIds[i],
              unitSpecId: heroSpecId,
            ),
          );
        }
      } else if (spec.id == barracksSpecId) {
        final pickHeavy = teamPlasma[team] >= 50 && rng.nextRange(100) < 40;
        final unitId = isSynapse
            ? (pickHeavy ? 'unt_pulse_weaver' : 'unt_blade_stalker')
            : (pickHeavy ? 'unt_sabre_tank' : 'unt_exo_trooper');
        _applyCommand(
          ProduceUnitCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: i,
            structureEntityId: entityIds[i],
            unitSpecId: unitId,
          ),
        );
      } else if (spec.id == tier2StructId) {
        final pickSiege = teamPlasma[team] >= 125 && rng.nextRange(100) < 42;
        final unitId = isSynapse
            ? (pickSiege ? 'unt_abyssal_ravager' : 'unt_specter_ray_air')
            : (pickSiege ? 'unt_colossus_artillery' : 'unt_valkyrie_air');
        _applyCommand(
          ProduceUnitCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: i,
            structureEntityId: entityIds[i],
            unitSpecId: unitId,
          ),
        );
      }
    }

    // 3. Coordinated Attack Waves toward nearest enemy structure
    if (currentTick > 0 &&
        currentTick % aiDifficulty.waveIntervalTicks <
            aiDifficulty.aiDecisionIntervalTicks) {
      final raiders = <int>[];
      for (var i = 0; i < maxEntities; i++) {
        if (active[i] == 0 || teamIds[i] != team) continue;
        final spec = catalog.byIndex(specIndices[i]);
        if (spec.isMobile && !spec.isHarvester) {
          raiders.add(entityIds[i]);
        }
      }
      if (raiders.length >= aiDifficulty.minWaveSize) {
        final targetGoal = _findEnemyStructurePosition(1 - team);
        if (targetGoal != null) {
          _applyCommand(
            MoveUnitsCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: 999,
              entityIds: raiders,
              targetX: targetGoal.x,
              targetY: targetGoal.y,
              attackMove: true,
            ),
          );
        }
      }
    }
  }

  bool _hasStructureIncludingUnfinished(int team, String specId) {
    final idx = catalog.indexOfId(specId);
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] != 0 && teamIds[i] == team && specIndices[i] == idx) {
        return true;
      }
    }
    return false;
  }

  int _countStructuresOfSpec(int team, String specId) {
    final idx = catalog.indexOfId(specId);
    var count = 0;
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] != 0 && teamIds[i] == team && specIndices[i] == idx) {
        count++;
      }
    }
    return count;
  }

  (int, int)? _findBuildSpotNear(String specId, int team, int cx, int cy) {
    const offsets = <(int, int)>[
      (-4, -4),
      (4, -4),
      (-4, 4),
      (4, 4),
      (-6, 0),
      (6, 0),
      (0, -6),
      (0, 6),
      (-7, -4),
      (7, 4),
    ];
    for (final off in offsets) {
      final tx = cx + off.$1;
      final ty = cy + off.$2;
      if (canPlaceStructure(specId, team, tx, ty)) {
        return (tx, ty);
      }
    }
    return null;
  }

  FixVec2? _findEnemyStructurePosition(int enemyTeam) {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 || teamIds[i] != enemyTeam) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.isStructure) {
        return FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
      }
    }
    return null;
  }

  void _updateStructuresProductionAndCooldowns() {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;

      if (cooldownTicks[i] > 0) cooldownTicks[i]--;
      if (abilityCooldownLeft[i] > 0) abilityCooldownLeft[i]--;

      // Handle structures currently being built
      if (underConstruction[i] != 0) {
        var progressStep = 1;
        // Nearby friendly engineer/worker accelerates assembly 2x
        final structPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        for (var w = 0; w < maxEntities; w++) {
          if (active[w] == 0 || teamIds[w] != teamIds[i]) continue;
          final wSpec = catalog.byIndex(specIndices[w]);
          if (!wSpec.isHarvester) continue;
          if (structPos.distanceTo(FixVec2.fromRaw(posXRaw[w], posYRaw[w])) <=
              Fix32.fromMilli(2800)) {
            progressStep = 2;
            break;
          }
        }

        constructionTicksLeft[i] -= progressStep;
        final total =
            constructionTotalTicks[i] > 0 ? constructionTotalTicks[i] : 1;
        final doneTicks = (total - constructionTicksLeft[i]).clamp(0, total);
        final targetHp =
            (maxHp[i] ~/ 5) + ((maxHp[i] * 4 ~/ 5) * doneTicks) ~/ total;
        if (targetHp > hp[i]) {
          hp[i] = targetHp.clamp(1, maxHp[i]);
        }

        if (constructionTicksLeft[i] <= 0) {
          underConstruction[i] = 0;
          constructionTicksLeft[i] = 0;
          hp[i] = maxHp[i];
          shield[i] = maxShield[i];
          final spec = catalog.byIndex(specIndices[i]);
          if (teamIds[i] < 3) {
            teamSupplyCap[teamIds[i]] += spec.supplyProvided;
            teamStructuresBuilt[teamIds[i]]++;
          }
          recentEvents.add(
            SimVfxEvent(
              type: SimEventType.structureCompleted,
              tick: currentTick,
              teamId: teamIds[i],
              x: structPos.x,
              y: structPos.y,
              radius: Fix32.two,
              specId: spec.id,
            ),
          );
        }
        continue;
      }

      // Regenerate shields slowly every 20 ticks (1s)
      if (currentTick % 20 == 0 &&
          maxShield[i] > 0 &&
          shield[i] < maxShield[i]) {
        final next = shield[i] + 2;
        shield[i] = next > maxShield[i] ? maxShield[i] : next;
      }

      // Tick unit production & advance multi-slot queue
      final prodIdx = producingSpecIndex[i];
      if (prodIdx >= 0) {
        productionTicksLeft[i]--;
        if (productionTicksLeft[i] <= 0) {
          final unitSpec = catalog.byIndex(prodIdx);
          final t = teamIds[i];

          // Hold completion at 0 ticks if supply is temporarily capped
          if (teamSupplyUsed[t] + unitSpec.supplyCost > teamSupplyCap[t]) {
            productionTicksLeft[i] = 1;
            continue;
          }

          producingSpecIndex[i] = -1;
          final sx = Fix32.fromRaw(posXRaw[i]);
          final sy = Fix32.fromRaw(posYRaw[i]);
          final offset =
              t == teamVanguard ? Fix32.fromInt(2) : Fix32.fromInt(-2);
          final jitterY = Fix32.fromMilli((rng.nextRange(5) - 2) * 600);
          final spawnX = sx + offset;
          final spawnY = sy + jitterY;

          final spawnedId = spawnEntity(
            specId: unitSpec.id,
            teamId: t,
            x: spawnX,
            y: spawnY,
          );
          if (spawnedId > 0) {
            teamUnitsTrained[t]++;
            recentEvents.add(
              SimVfxEvent(
                type: SimEventType.unitTrained,
                tick: currentTick,
                teamId: t,
                x: spawnX,
                y: spawnY,
                radius: Fix32.one,
                specId: unitSpec.id,
              ),
            );
            if (unitSpec.isHarvester) {
              _assignNearestResource(spawnedId, t);
            } else {
              final rx = Fix32.fromRaw(rallyXRaw[i]);
              final ry = Fix32.fromRaw(rallyYRaw[i]);
              final spawnedSlot = findSlotByEntityId(spawnedId);
              if (spawnedSlot >= 0 &&
                  FixVec2(spawnX, spawnY).distanceTo(FixVec2(rx, ry)) >
                      Fix32.fromMilli(1600)) {
                orders[spawnedSlot] = EntityOrder.attackMove.index;
                targetXRaw[spawnedSlot] = rx.raw;
                targetYRaw[spawnedSlot] = ry.raw;
                if (!unitSpec.isFlying) {
                  flowSlots[spawnedSlot] =
                      _allocateFlowField(rx.toIntFloor(), ry.toIntFloor());
                }
              }
            }
          }

          // Pop next item from multi-slot queue
          if (prodQueueCount[i] > 0) {
            final nextSpecIdx = prodQueueSpecs[i * maxProdQueue];
            for (var q = 0; q < prodQueueCount[i] - 1; q++) {
              prodQueueSpecs[i * maxProdQueue + q] =
                  prodQueueSpecs[i * maxProdQueue + q + 1];
            }
            prodQueueSpecs[i * maxProdQueue + prodQueueCount[i] - 1] = -1;
            prodQueueCount[i]--;
            if (nextSpecIdx >= 0) {
              producingSpecIndex[i] = nextSpecIdx;
              productionTicksLeft[i] = catalog.byIndex(nextSpecIdx).buildTicks;
            }
          }
        }
      }
    }
  }

  void _updateWorkersAndHarvesters() {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isHarvester) continue;

      final order = EntityOrder.values[orders[i]];
      if (order == EntityOrder.constructStructure) {
        final bSlot = findSlotByEntityId(targetEntityIds[i]);
        if (bSlot < 0 || underConstruction[bSlot] == 0) {
          _assignNearestResource(entityIds[i], teamIds[i]);
          continue;
        }
        final pos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final bPos = FixVec2.fromRaw(posXRaw[bSlot], posYRaw[bSlot]);
        if (pos.distanceTo(bPos) > Fix32.fromMilli(2400)) {
          _steerDirectlyToward(
            i,
            bPos,
            spec.moveSpeedMilliCellsPerSec,
            isFlying: false,
          );
        }
        continue;
      }

      if (order == EntityOrder.harvestGather) {
        final resSlot = findSlotByEntityId(targetEntityIds[i]);
        if (resSlot < 0 || resourceRemaining[resSlot] <= 0) {
          _assignNearestResource(entityIds[i], teamIds[i]);
          continue;
        }
        final pos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final resPos = FixVec2.fromRaw(posXRaw[resSlot], posYRaw[resSlot]);
        final dist = pos.distanceTo(resPos);
        if (dist <= Fix32.fromMilli(1850)) {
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
          _steerDirectlyToward(
            i,
            resPos,
            spec.moveSpeedMilliCellsPerSec,
            isFlying: false,
          );
        }
      } else if (order == EntityOrder.harvestReturn) {
        final baseSlot = _findNearestDropoffSlot(teamIds[i], i);
        if (baseSlot < 0) {
          orders[i] = EntityOrder.idle.index;
          continue;
        }
        final pos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final basePos = FixVec2.fromRaw(posXRaw[baseSlot], posYRaw[baseSlot]);
        if (pos.distanceTo(basePos) <= Fix32.fromMilli(2350)) {
          if (cargoIsPlasma[i] != 0) {
            teamPlasma[teamIds[i]] += cargoAmount[i];
          } else {
            teamMinerals[teamIds[i]] += cargoAmount[i];
          }
          cargoAmount[i] = 0;
          orders[i] = EntityOrder.harvestGather.index;
        } else {
          _steerDirectlyToward(
            i,
            basePos,
            spec.moveSpeedMilliCellsPerSec,
            isFlying: false,
          );
        }
      }
    }
  }

  int _findNearestDropoffSlot(int teamId, int fromSlot) {
    final fromPos = FixVec2.fromRaw(posXRaw[fromSlot], posYRaw[fromSlot]);
    var bestSlot = -1;
    var bestDist = Fix32.fromInt(9999);
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 ||
          teamIds[i] != teamId ||
          underConstruction[i] != 0) {
        continue;
      }
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isResourceDropoff) continue;
      final d = fromPos.distanceTo(FixVec2.fromRaw(posXRaw[i], posYRaw[i]));
      if (d < bestDist) {
        bestDist = d;
        bestSlot = i;
      }
    }
    return bestSlot;
  }

  void _updateMovementAndCombat() {
    for (var i = 0; i < maxEntities; i++) {
      if (active[i] == 0 || underConstruction[i] != 0) continue;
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
            continue;
          } else if (spec.isMobile &&
              (order == EntityOrder.attackTarget ||
                  order == EntityOrder.attackMove)) {
            _steerDirectlyToward(
              i,
              enemyPos,
              spec.moveSpeedMilliCellsPerSec,
              isFlying: spec.isFlying,
            );
            continue;
          }
        }
      }

      // 2. Flow Field (ground) or Direct Vector (air) movement
      if (spec.isMobile &&
          (order == EntityOrder.move || order == EntityOrder.attackMove)) {
        final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final goalPos = FixVec2.fromRaw(targetXRaw[i], targetYRaw[i]);
        if (myPos.distanceTo(goalPos) <= Fix32.fromMilli(850)) {
          orders[i] = EntityOrder.idle.index;
          flowSlots[i] = -1;
          continue;
        }

        FixVec2 moveDir;
        if (spec.isFlying) {
          moveDir = (goalPos - myPos).normalized();
        } else {
          final fSlot = flowSlots[i];
          if (fSlot >= 0 && fSlot < maxFlowFields) {
            moveDir = flowFields[fSlot].lookupDirection(myPos.x, myPos.y);
            if (moveDir == FixVec2.zero) {
              moveDir = (goalPos - myPos).normalized();
            }
          } else {
            moveDir = (goalPos - myPos).normalized();
          }
        }
        _applyStepVelocityWithSeparation(
          i,
          moveDir,
          spec.moveSpeedMilliCellsPerSec,
          isFlying: spec.isFlying,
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
    int slot,
    FixVec2 target,
    int speedMilliCellsPerSec, {
    required bool isFlying,
  }) {
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
    final dir = (target - myPos).normalized();
    _applyStepVelocityWithSeparation(
      slot,
      dir,
      speedMilliCellsPerSec,
      isFlying: isFlying,
    );
  }

  void _applyStepVelocityWithSeparation(
    int slot,
    FixVec2 desiredDir,
    int speedMilliCellsPerSec, {
    required bool isFlying,
  }) {
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);

    var sepX = Fix32.zero;
    var sepY = Fix32.zero;
    final minSep = Fix32.fromMilli(850);
    for (var j = 0; j < maxEntities; j++) {
      if (j == slot || active[j] == 0) continue;
      final otherSpec = catalog.byIndex(specIndices[j]);
      if (!otherSpec.isMobile || otherSpec.isFlying != isFlying) continue;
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

    if (isFlying) {
      posXRaw[slot] = nextX.raw;
      posYRaw[slot] = nextY.raw;
      return;
    }

    final cellIdx = nextY.toIntFloor() * mapWidth + nextX.toIntFloor();
    if (terrainBlocked[cellIdx] == 0) {
      posXRaw[slot] = nextX.raw;
      posYRaw[slot] = nextY.raw;
    } else {
      // Try axis sliding along X or Y so units smoothly hug basalt/structure corners
      final cellIdxX = myPos.y.toIntFloor() * mapWidth + nextX.toIntFloor();
      final cellIdxY = nextY.toIntFloor() * mapWidth + myPos.x.toIntFloor();
      if (terrainBlocked[cellIdxX] == 0) {
        posXRaw[slot] = nextX.raw;
      } else if (terrainBlocked[cellIdxY] == 0) {
        posYRaw[slot] = nextY.raw;
      }
    }
  }

  void _fireWeapon(int attackerSlot, int targetSlot, GameObjectSpec spec) {
    final projId = spec.projectileId ?? 'prj_kinetic_lance';
    final projIdx = catalog.indexOfId(projId);

    recentEvents.add(
      SimVfxEvent(
        type: SimEventType.weaponShot,
        tick: currentTick,
        teamId: teamIds[attackerSlot],
        x: Fix32.fromRaw(posXRaw[attackerSlot]),
        y: Fix32.fromRaw(posYRaw[attackerSlot]),
        radius: Fix32.half,
        specId: projId,
      ),
    );

    final travelTicks = spec.splashRadiusMilliCells > 0 ? 7 : 5;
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
        projSplashMilli[p] = spec.splashRadiusMilliCells;
        projTotalTicks[p] = travelTicks;
        projTicksLeft[p] = travelTicks;
        return;
      }
    }
    _resolveProjectileImpact(
      targetSlot: targetSlot,
      impactXRaw: posXRaw[targetSlot],
      impactYRaw: posYRaw[targetSlot],
      damage: spec.attackDamage,
      splashMilli: spec.splashRadiusMilliCells,
      attackerTeam: teamIds[attackerSlot],
    );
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
        _resolveProjectileImpact(
          targetSlot: tSlot,
          impactXRaw: projTargetXRaw[p],
          impactYRaw: projTargetYRaw[p],
          damage: projDamage[p],
          splashMilli: projSplashMilli[p],
          attackerTeam: projTeam[p],
        );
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

  void _resolveProjectileImpact({
    required int targetSlot,
    required int impactXRaw,
    required int impactYRaw,
    required int damage,
    required int splashMilli,
    required int attackerTeam,
  }) {
    if (targetSlot >= 0) {
      _applyDamage(targetSlot, damage, attackerTeam);
    }

    if (splashMilli > 0) {
      final center = FixVec2.fromRaw(impactXRaw, impactYRaw);
      final splashRadius = Fix32.fromMilli(splashMilli);
      final splashDmg = (damage * 60) ~/ 100;
      for (var j = 0; j < maxEntities; j++) {
        if (active[j] == 0 || j == targetSlot) continue;
        final otherTeam = teamIds[j];
        if (otherTeam == attackerTeam || otherTeam == teamNeutral) continue;
        final d = center.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j]));
        if (d <= splashRadius) {
          _applyDamage(j, splashDmg, attackerTeam);
        }
      }
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.explosion,
          tick: currentTick,
          teamId: attackerTeam,
          x: center.x,
          y: center.y,
          radius: splashRadius,
        ),
      );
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
      final vx = Fix32.fromRaw(posXRaw[victimSlot]);
      final vy = Fix32.fromRaw(posYRaw[victimSlot]);
      active[victimSlot] = 0;
      final vTeam = teamIds[victimSlot];
      if (vTeam < 3) {
        teamSupplyUsed[vTeam] =
            (teamSupplyUsed[vTeam] - victimSpec.supplyCost).clamp(0, 999);
        if (underConstruction[victimSlot] == 0) {
          teamSupplyCap[vTeam] =
              (teamSupplyCap[vTeam] - victimSpec.supplyProvided).clamp(0, 999);
        }
      }
      if (attackerTeam < 3) {
        teamEnemiesEliminated[attackerTeam]++;
      }
      if (victimSpec.isStructure || victimSpec.isObstacle) {
        _stampStaticFootprint(vx.toIntRound(), vy.toIntRound(), false);
      }
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.entityDestroyed,
          tick: currentTick,
          teamId: vTeam,
          x: vx,
          y: vy,
          radius: victimSpec.isStructure ? Fix32.two : Fix32.one,
          specId: victimSpec.id,
        ),
      );
    }
  }

  void _evaluateMatchVictory() {
    if (_teamHadStructures[teamVanguard] == 0 ||
        _teamHadStructures[teamSynapse] == 0) {
      return;
    }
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
      mix(underConstruction[i]);
      mix(constructionTicksLeft[i]);
      mix(abilityCooldownLeft[i]);
      mix(prodQueueCount[i]);
      mix(cargoAmount[i]);
      mix(resourceRemaining[i]);
    }
    return hash;
  }

  String get stateHashHex =>
      computeStateHash().toUnsigned(32).toRadixString(16).padLeft(8, '0');
}
