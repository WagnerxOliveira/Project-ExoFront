import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonText =
        File('../../assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonText);
  });

  test('Catalog v2.0.0 validates 30 objects and deterministic checksum', () {
    expect(catalog.schemaVersion, equals('2.0.0'));
    expect(catalog.objects.length, equals(30));
    expect(catalog.checksumHex, equals('ade2609a'));
  });

  test('Fix32 arithmetic and integer square root are bit-exact', () {
    final a = Fix32.fromInt(9);
    final b = Fix32.fromInt(16);
    final sum = a + b;
    expect(sum, equals(Fix32.fromInt(25)));
    expect(Fix32.sqrt(sum), equals(Fix32.fromInt(5)));

    final vec = FixVec2.fromInts(3, 4);
    expect(vec.length().toIntRound(), equals(5));
  });

  test('FlowFieldGrid routes cleanly around blocked obstacles without corner cutting', () {
    final grid = FlowFieldGrid(width: 12, height: 12);
    grid.setBlockedRect(5, 2, 5, 9, blocked: true);
    grid.compute(9, 5);

    final startDir = grid.lookupDirection(Fix32.fromInt(2), Fix32.fromInt(5));
    expect(startDir, isNot(equals(FixVec2.zero)));
    expect(
      grid.integration[grid.index(2, 5)],
      lessThan(FlowFieldGrid.unreachableIntegration),
    );
  });

  test('Fog of War reveals base cells and keeps far corner unexplored initially', () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'sector_cinza_01',
      seed: 1001,
    );
    expect(
      world.cellFogState(SimulationWorld.teamVanguard, 8, 8),
      equals(SimulationWorld.fogVisible),
    );
    expect(
      world.cellFogState(SimulationWorld.teamVanguard, 46, 30),
      equals(SimulationWorld.fogUnexplored),
    );
  });

  test('Worker builds Hangar Atlas, unlocking Tier 2 Valkyrie Air unit that flies over lava', () {
    final world = SimulationWorld(
      catalog: catalog,
      mapWidth: 40,
      mapHeight: 30,
      seed: 2026,
      enableEnemyAi: false,
    );
    world.teamMinerals[SimulationWorld.teamVanguard] = 1200;
    world.teamPlasma[SimulationWorld.teamVanguard] = 600;

    world.spawnEntity(
      specId: 'cmd_bastion_vanguard',
      teamId: SimulationWorld.teamVanguard,
      x: Fix32.fromInt(6),
      y: Fix32.fromInt(10),
    );
    world.spawnEntity(
      specId: 'str_barracks_vanguard',
      teamId: SimulationWorld.teamVanguard,
      x: Fix32.fromInt(10),
      y: Fix32.fromInt(10),
    );
    final workerId = world.spawnEntity(
      specId: 'unt_harvester_mule',
      teamId: SimulationWorld.teamVanguard,
      x: Fix32.fromInt(13),
      y: Fix32.fromInt(14),
    );

    // Block vertical wall of lava at x=20
    for (var y = 6; y <= 22; y += 2) {
      world.spawnEntity(
        specId: 'obs_lava_fissure',
        teamId: SimulationWorld.teamNeutral,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(y),
      );
    }

    expect(
      world.canPlaceStructure(
        'str_hangar_vanguard',
        SimulationWorld.teamVanguard,
        14,
        14,
      ),
      isTrue,
    );

    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: 1,
        teamId: SimulationWorld.teamVanguard,
        sequence: 1,
        workerEntityId: workerId,
        structureSpecId: 'str_hangar_vanguard',
        cellX: 14,
        cellY: 14,
      ),
    );

    for (var t = 0; t < 90; t++) {
      world.stepTick();
    }
    expect(
      world.hasCompletedStructure(
        SimulationWorld.teamVanguard,
        'str_hangar_vanguard',
      ),
      isTrue,
    );

    // Find completed hangar ID and queue a Valkyrie air fighter
    int hangarId = -1;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (world.active[i] != 0 &&
          catalog.byIndex(world.specIndices[i]).id == 'str_hangar_vanguard') {
        hangarId = world.entityIds[i];
        break;
      }
    }
    expect(hangarId, greaterThan(0));

    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick + 1,
        teamId: SimulationWorld.teamVanguard,
        sequence: 2,
        structureEntityId: hangarId,
        unitSpecId: 'unt_valkyrie_air',
      ),
    );

    for (var t = 0; t < 95; t++) {
      world.stepTick();
    }

    int valkyrieId = -1;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (world.active[i] != 0 &&
          catalog.byIndex(world.specIndices[i]).id == 'unt_valkyrie_air') {
        valkyrieId = world.entityIds[i];
        break;
      }
    }
    expect(valkyrieId, greaterThan(0));

    // Order Valkyrie directly across the lava fissure line (x=20 -> x=28)
    world.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: world.currentTick + 1,
        teamId: SimulationWorld.teamVanguard,
        sequence: 3,
        entityIds: <int>[valkyrieId],
        targetX: Fix32.fromInt(28),
        targetY: Fix32.fromInt(14),
      ),
    );

    for (var t = 0; t < 75; t++) {
      world.stepTick();
    }
    final vSlot = world.findSlotByEntityId(valkyrieId);
    expect(Fix32.fromRaw(world.posXRaw[vSlot]).toDouble(), greaterThan(25.0));
  });

  test('Commander active ability damages enemies, boosts shields, and sets cooldown', () {
    final world = SimulationWorld(
      catalog: catalog,
      seed: 99,
      enableEnemyAi: false,
    );
    final kaelId = world.spawnEntity(
      specId: 'hero_commander_kael',
      teamId: SimulationWorld.teamVanguard,
      x: Fix32.fromInt(15),
      y: Fix32.fromInt(15),
    );
    final allyId = world.spawnEntity(
      specId: 'unt_exo_trooper',
      teamId: SimulationWorld.teamVanguard,
      x: Fix32.fromInt(16),
      y: Fix32.fromInt(15),
    );
    final enemyId = world.spawnEntity(
      specId: 'unt_pulse_weaver',
      teamId: SimulationWorld.teamSynapse,
      x: Fix32.fromInt(17),
      y: Fix32.fromInt(15),
    );

    final allySlot = world.findSlotByEntityId(allyId);
    final enemySlot = world.findSlotByEntityId(enemyId);
    world.shield[allySlot] = 5;
    final enemyInitialTotal = world.hp[enemySlot] + world.shield[enemySlot];

    world.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: 1,
        teamId: SimulationWorld.teamVanguard,
        sequence: 1,
        casterEntityId: kaelId,
      ),
    );
    world.stepTick();
    world.stepTick();

    expect(world.shield[allySlot], equals(world.maxShield[allySlot]));
    expect(
      world.hp[enemySlot] + world.shield[enemySlot],
      lessThan(enemyInitialTotal),
    );
    final kaelSlot = world.findSlotByEntityId(kaelId);
    expect(world.abilityCooldownLeft[kaelSlot], greaterThan(250));
  });

  test('MatchReplay round-trip reproduces identical stateHashHex after 300 ticks', () {
    final worldA = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'fissura_nove_02',
      seed: 777123,
      enableEnemyAi: true,
      aiTeam: SimulationWorld.teamSynapse,
      aiDifficulty: AiDifficulty.archon,
    );

    // Find a barracks and combat unit to issue player commands
    int barracksId = -1;
    final squad = <int>[];
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (worldA.active[i] == 0 ||
          worldA.teamIds[i] != SimulationWorld.teamVanguard) {
        continue;
      }
      final spec = catalog.byIndex(worldA.specIndices[i]);
      if (spec.id == 'str_barracks_vanguard') barracksId = worldA.entityIds[i];
      if (spec.isMobile && !spec.isHarvester) squad.add(worldA.entityIds[i]);
    }

    worldA.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: 6,
        teamId: SimulationWorld.teamVanguard,
        sequence: 1,
        entityIds: squad,
        targetX: Fix32.fromInt(22),
        targetY: Fix32.fromInt(18),
        attackMove: true,
      ),
    );
    worldA.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: 12,
        teamId: SimulationWorld.teamVanguard,
        sequence: 2,
        structureEntityId: barracksId,
        unitSpecId: 'unt_exo_trooper',
      ),
    );
    worldA.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: 13,
        teamId: SimulationWorld.teamVanguard,
        sequence: 3,
        structureEntityId: barracksId,
        unitSpecId: 'unt_sabre_tank',
      ),
    );

    for (var t = 0; t < 300; t++) {
      worldA.stepTick();
    }

    final replayJson = MatchReplay(
      title: 'Teste Deterministico Fissura Nove',
      mapId: 'fissura_nove_02',
      mode: 'skirmish_ai',
      playerFaction: 'vanguard',
      aiTeam: SimulationWorld.teamSynapse,
      aiDifficulty: AiDifficulty.archon.id,
      enableEnemyAi: true,
      rngSeed: 777123,
      catalogChecksum: catalog.checksumHex,
      finalTick: worldA.currentTick,
      finalStateHash: worldA.stateHashHex,
      recordedAtIso: '2026-11-29T15:00:00Z',
      commands: worldA.recordedCommands,
    ).toJsonString();

    final parsed = MatchReplay.fromJsonString(replayJson);
    final worldB = SimulationWorld.forMap(
      catalog: catalog,
      mapId: parsed.mapId,
      seed: parsed.rngSeed,
      enableEnemyAi: parsed.enableEnemyAi,
      aiTeam: parsed.aiTeam,
      aiDifficulty: AiDifficulty.fromId(parsed.aiDifficulty),
    );
    for (final cmd in parsed.commands) {
      worldB.enqueueCommand(cmd, recordForReplay: false);
    }
    for (var t = 0; t < parsed.finalTick; t++) {
      worldB.stepTick();
    }

    expect(worldB.stateHashHex, equals(worldA.stateHashHex));
  });
}
