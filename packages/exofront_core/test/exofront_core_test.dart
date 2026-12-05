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

  test('Catalog v4.0.0 validates all 6 Playable Sovereign Classes and 83 entities', () {
    expect(catalog.schemaVersion, equals('4.0.0'));
    expect(catalog.playableFactions.length, equals(6));
    expect(catalog.objects.length, equals(83));
    expect(catalog.checksumHex, equals('9768c01e'));

    for (final f in catalog.playableFactions) {
      expect(f.battleCryPtBr.trim(), isNotEmpty);
      expect(catalog.byId(f.heroSpecId).isCommander, isTrue);
      expect(catalog.byId(f.baseSpecId).isMainBase, isTrue);
      expect(catalog.byId(f.reactorSpecId).isStructure, isTrue);
      expect(catalog.byId(f.reactorSpecId).manaPerSec, greaterThan(0));
      expect(catalog.byId(f.crystalSpecId).isEnergyCrystal, isTrue);
      expect(catalog.byId(f.builderSpecId).isHarvester, isTrue);
      expect(catalog.byId(f.mountSpecId).isMount, isTrue);
      expect(catalog.byId(f.monsterSpecId).isMonster, isTrue);
      expect(catalog.byId(f.machineSpecId).isMachine, isTrue);
      expect(catalog.byId(f.machineSpecId).isFlying, isFalse);
      expect(catalog.byId(f.aircraftSpecId).isAircraft, isTrue);
      expect(catalog.byId(f.aircraftSpecId).isFlying, isTrue);
      expect(catalog.byId(f.ultimateWeaponSpecId).isUltimateWeapon, isTrue);
    }

    // Verify iconic Outlive-inspired Chaos walker & Virus heavy tank
    expect(catalog.byId('mon_axiom').maxHp, equals(700));
    expect(catalog.byId('mac_virus').isFlying, isFalse);
    expect(catalog.byId('air_virus').isFlying, isTrue);
  });

  test('GameCatalog rejects malformed or dangling cross-references cleanly', () {
    expect(
      () => GameCatalog.fromJsonString(
        '{"schemaVersion":"4.0.0","factions":[],"objects":[{"id":"","name":"Bad","faction":"neutral","category":"obstacle","roleSummary":"x","maxHp":10}]}',
      ),
      throwsFormatException,
    );
    expect(
      () => GameCatalog.fromJsonString(
        '{"schemaVersion":"4.0.0","factions":[],"objects":[{"id":"bad_proj","name":"Bad","faction":"neutral","category":"structure","roleSummary":"x","maxHp":10,"projectileId":"missing_proj"}]}',
      ),
      throwsFormatException,
    );
  });

  test('Fix32 arithmetic and FlowFieldGrid pathfinding remain bit-exact', () {
    final a = Fix32.fromInt(9);
    final b = Fix32.fromInt(16);
    expect(Fix32.sqrt(a + b), equals(Fix32.fromInt(5)));

    final grid = FlowFieldGrid(width: 16, height: 16);
    grid.setBlockedRect(7, 2, 7, 12, blocked: true);
    grid.compute(12, 7);
    final dir = grid.lookupDirection(Fix32.fromInt(3), Fix32.fromInt(7));
    expect(dir, isNot(equals(FixVec2.zero)));
  });

  test('Single Earth 3021 Map (terra_3021_nexus) spawns sockets, water, trees, domes, and Fog of War', () {
    expect(TheaterMaps.all.length, equals(1));
    expect(TheaterMaps.all.first.id, equals('terra_3021_nexus'));

    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.astralAlien,
      seed: 3021,
    );
    expect(
      world.cellFogState(SimulationWorld.team0, 9, 21),
      equals(SimulationWorld.fogVisible),
    );
    expect(
      world.cellFogState(SimulationWorld.team0, 62, 40),
      equals(SimulationWorld.fogUnexplored),
    );
  });

  for (final faction in FactionId.playable) {
    test(
        'Full Sovereign Lifecycle [${faction.name}]: Crystal Plugging -> Mana Stream -> Mount -> Base & Recursive Builder -> Monsters & Machines -> Ultimate Weapon -> Active Power',
        () {
      final fSpec = catalog.factionById(faction);
      final world = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 5000 + faction.index,
        team0Faction: faction,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );
      world.setupScenario();
      // Give generous Mana to test every unlock tier and construction step rapidly
      world.teamMinerals[SimulationWorld.team0] = 5000;

      // Locate initial Hero & Base
      int heroId = -1;
      int baseId = -1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (world.active[i] == 0 || world.teamIds[i] != SimulationWorld.team0) {
          continue;
        }
        final s = catalog.byIndex(world.specIndices[i]);
        if (s.id == fSpec.heroSpecId) heroId = world.entityIds[i];
        if (s.id == fSpec.baseSpecId) baseId = world.entityIds[i];
      }
      expect(heroId, greaterThan(0));
      expect(baseId, greaterThan(0));

      // Tier 0 check: 0 crystals plugged -> Mount (1), Machine (2), Ultimate Weapon (3) locked!
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.mountSpecId),
        ),
        isFalse,
      );
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.machineSpecId),
        ),
        isFalse,
      );
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.aircraftSpecId),
        ),
        isFalse,
      );
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.ultimateWeaponSpecId),
        ),
        isFalse,
      );

      final initialManaRate = world.teamManaPerSec[SimulationWorld.team0];

      // 1. Hero plugs 1st Energy Crystal at West Socket (6, 13)
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 1,
          workerEntityId: heroId,
          structureSpecId: fSpec.crystalSpecId,
          cellX: 6,
          cellY: 13,
        ),
      );
      for (var t = 0; t < 60; t++) {
        world.stepTick();
      }
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
      expect(
        world.teamManaPerSec[SimulationWorld.team0],
        greaterThan(initialManaRate),
      );

      // Tier 1 unlocked: Hero crafts Unique Mount!
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.mountSpecId),
        ),
        isTrue,
      );
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 2,
          structureEntityId: heroId,
          unitSpecId: fSpec.mountSpecId,
        ),
      );
      // Base trains Secondary Constructor!
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 3,
          structureEntityId: baseId,
          unitSpecId: fSpec.builderSpecId,
        ),
      );
      for (var t = 0; t < 65; t++) {
        world.stepTick();
      }

      final heroSlot = world.findSlotByEntityId(heroId);
      expect(world.heroMounted[heroSlot], equals(1));

      // Verify Secondary Constructor was produced by Base and find all builders
      final builderIds = <int>[];
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == fSpec.builderSpecId) {
          builderIds.add(world.entityIds[i]);
        }
      }
      expect(builderIds.length, greaterThanOrEqualTo(2));
      final secBuilderId = builderIds.last;

      // 2. Plug 2nd & 3rd Energy Crystals using Secondary Constructor at (6, 29) & (16, 9)
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 4,
          workerEntityId: secBuilderId,
          structureSpecId: fSpec.crystalSpecId,
          cellX: 6,
          cellY: 29,
        ),
      );
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 2,
          teamId: SimulationWorld.team0,
          sequence: 5,
          workerEntityId: heroId,
          structureSpecId: fSpec.crystalSpecId,
          cellX: 16,
          cellY: 9,
        ),
      );
      for (var t = 0; t < 70; t++) {
        world.stepTick();
      }
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));

      // 3. Secondary Constructor builds another Base, a Tactical Weapon, AND fabricates a Machine!
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 6,
          workerEntityId: secBuilderId,
          structureSpecId: fSpec.tacticalWeaponSpecId,
          cellX: 14,
          cellY: 21,
        ),
      );
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 7,
          structureEntityId: secBuilderId,
          unitSpecId: fSpec.machineSpecId,
        ),
      );
      // Base produces Unique Monster & Unique Aircraft!
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 8,
          structureEntityId: baseId,
          unitSpecId: fSpec.monsterSpecId,
        ),
      );
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 10,
          structureEntityId: baseId,
          unitSpecId: fSpec.aircraftSpecId,
        ),
      );
      // Hero builds Usina-Hangar (`reactorSpecId`) on open ground at (9, 16)!
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 11,
          workerEntityId: heroId,
          structureSpecId: fSpec.reactorSpecId,
          cellX: 9,
          cellY: 16,
        ),
      );

      // 4. With 3 Crystals plugged, Hero forges their Unique Most Powerful Weapon!
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.ultimateWeaponSpecId),
        ),
        isTrue,
      );
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 9,
          structureEntityId: heroId,
          unitSpecId: fSpec.ultimateWeaponSpecId,
        ),
      );

      var sawUltEvent = false;
      for (var t = 0; t < 125; t++) {
        world.stepTick();
        if (world.recentEvents
            .any((e) => e.type == SimEventType.ultimateForged)) {
          sawUltEvent = true;
        }
      }
      expect(sawUltEvent, isTrue);
      expect(world.heroUltimateEquipped[heroSlot], equals(1));
      expect(
        world.hasCompletedStructure(
          SimulationWorld.team0,
          fSpec.tacticalWeaponSpecId,
        ),
        isTrue,
      );

      // Verify Machine & Aircraft were fabricated and Usina-Hangar completed
      var machineCount = 0;
      var aircraftCount = 0;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (world.active[i] == 0 || world.teamIds[i] != SimulationWorld.team0) {
          continue;
        }
        final id = catalog.byIndex(world.specIndices[i]).id;
        if (id == fSpec.machineSpecId) machineCount++;
        if (id == fSpec.aircraftSpecId) aircraftCount++;
      }
      expect(machineCount, greaterThanOrEqualTo(1));
      expect(aircraftCount, greaterThanOrEqualTo(1));
      expect(
        world.hasCompletedStructure(
          SimulationWorld.team0,
          fSpec.reactorSpecId,
        ),
        isTrue,
      );

      // 5. Test Active Power + Under-Attack Events (Unit & Base)
      final enemyUnitId = world.spawnEntity(
        specId: 'mon_virus',
        teamId: SimulationWorld.team1,
        x: Fix32.fromRaw(world.posXRaw[heroSlot]) + Fix32.one,
        y: Fix32.fromRaw(world.posYRaw[heroSlot]),
      );
      final enemyStructId = world.spawnEntity(
        specId: 'wep_virus',
        teamId: SimulationWorld.team1,
        x: Fix32.fromRaw(world.posXRaw[heroSlot]) + Fix32.two,
        y: Fix32.fromRaw(world.posYRaw[heroSlot]),
      );
      expect(enemyUnitId, greaterThan(0));
      expect(enemyStructId, greaterThan(0));

      world.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 12,
          casterEntityId: heroId,
        ),
      );

      var sawUnitUnderAttack = false;
      var sawBaseUnderAttack = false;
      for (var t = 0; t < 12; t++) {
        world.stepTick();
        for (final ev in world.recentEvents) {
          if (ev.type == SimEventType.unitUnderAttack) sawUnitUnderAttack = true;
          if (ev.type == SimEventType.baseUnderAttack) sawBaseUnderAttack = true;
        }
      }
      expect(sawUnitUnderAttack, isTrue);
      expect(sawBaseUnderAttack, isTrue);
      expect(world.abilityCooldownLeft[heroSlot], greaterThan(100));
    });
  }

  test('MatchReplay deterministic round-trip across custom 6-faction matchup reproduces identical stateHashHex', () {
    final worldA = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 3021777,
      team0Faction: FactionId.chromeCyborg,
      team1Faction: FactionId.gaiaMonster,
      enableEnemyAi: true,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.archon,
    );

    int heroId = -1;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (worldA.active[i] != 0 &&
          worldA.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(worldA.specIndices[i]).isCommander) {
        heroId = worldA.entityIds[i];
        break;
      }
    }

    worldA.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: 5,
        teamId: SimulationWorld.team0,
        sequence: 1,
        workerEntityId: heroId,
        structureSpecId: 'str_crystal_cyborg',
        cellX: 6,
        cellY: 13,
      ),
    );

    for (var t = 0; t < 240; t++) {
      worldA.stepTick();
    }

    final replayJson = MatchReplay(
      title: 'Duelo Cromo vs Gaia',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish_ai',
      playerFaction: FactionId.chromeCyborg.name,
      enemyFaction: FactionId.gaiaMonster.name,
      localTeam: SimulationWorld.team0,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.archon.id,
      enableEnemyAi: true,
      rngSeed: 3021777,
      catalogChecksum: catalog.checksumHex,
      finalTick: worldA.currentTick,
      finalStateHash: worldA.stateHashHex,
      recordedAtIso: '2026-12-05T10:00:00Z',
      commands: worldA.recordedCommands,
    ).toJsonString();

    final parsed = MatchReplay.fromJsonString(replayJson);
    final worldB = SimulationWorld.forMap(
      catalog: catalog,
      mapId: parsed.mapId,
      seed: parsed.rngSeed,
      team0Faction: FactionId.fromString(parsed.playerFaction),
      team1Faction: FactionId.fromString(parsed.enemyFaction),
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

  test(
      'forSovereignShowcase spawns all 6 Sovereigns in instant climax (0 warm-up ticks) with 3 Crystals, Mount, Ultimate Weapon, Aircraft & Active Power',
      () {
    for (final faction in FactionId.playable) {
      final sw = Stopwatch()..start();
      final world = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: faction,
        seed: 302190 + faction.index,
      );
      sw.stop();

      expect(world.currentTick, equals(0));
      expect(sw.elapsedMilliseconds, lessThan(15));
      expect(world.team0Faction, equals(faction));
      expect(
        world.team1Faction,
        equals(SimulationWorld.defaultRivalFor(faction)),
      );
      expect(world.team1Faction, isNot(equals(faction)));

      // Both teams immediately hold 3 plugged 3D Energy Crystals & completed tech structures
      final fSpec = catalog.factionById(faction);
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team1), equals(3));
      expect(
        world.hasCompletedStructure(SimulationWorld.team0, fSpec.baseSpecId),
        isTrue,
      );
      expect(
        world.hasCompletedStructure(SimulationWorld.team0, fSpec.reactorSpecId),
        isTrue,
      );
      expect(
        world.hasCompletedStructure(
          SimulationWorld.team0,
          fSpec.tacticalWeaponSpecId,
        ),
        isTrue,
      );

      // Verify Hero is mounted + wielding forged Ultimate Weapon + full strike group + projectiles + power pulse at Frame 0
      var heroMountedAndArmed = false;
      var tankCount = 0;
      var airCount = 0;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] == 0 || world.teamIds[i] != SimulationWorld.team0) {
          continue;
        }
        final spec = catalog.byIndex(world.specIndices[i]);
        if (spec.isCommander &&
            world.heroMounted[i] == 1 &&
            world.heroUltimateEquipped[i] == 1) {
          heroMountedAndArmed = true;
        }
        if (spec.id == fSpec.machineSpecId) tankCount++;
        if (spec.id == fSpec.aircraftSpecId) airCount++;
      }
      expect(heroMountedAndArmed, isTrue);
      expect(tankCount, greaterThanOrEqualTo(2));
      expect(airCount, greaterThanOrEqualTo(2));
      expect(world.projHighWaterSlot, greaterThanOrEqualTo(1));
      expect(
        world.recentEvents.any((e) => e.type == SimEventType.abilityPulse),
        isTrue,
      );

      // Step 80 live ticks and verify deterministic reproducibility
      final twin = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: faction,
        seed: 302190 + faction.index,
      );
      for (var t = 0; t < 80; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.stateHashHex, equals(twin.stateHashHex));
    }
  });

  test(
      'O(1) Spatial Hash Grid & High-Water Mark sustain 220+ colliding entities cleanly while preserving bit-exact stateHashHex',
      () {
    SimulationWorld buildStressWorld() {
      final w = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: FactionId.axiomMachine,
        rivalFaction: FactionId.chromeCyborg,
        seed: 7773021,
      );
      for (var n = 0; n < 85; n++) {
        final team = n.isEven ? SimulationWorld.team0 : SimulationWorld.team1;
        final fac = w.factionOfTeam(team);
        final fs = catalog.factionById(fac);
        final specId = switch (n % 3) {
          0 => fs.monsterSpecId,
          1 => fs.machineSpecId,
          _ => fs.aircraftSpecId,
        };
        w.spawnEntity(
          specId: specId,
          teamId: team,
          x: Fix32.fromDouble(20.0 + (n % 12) * 1.8),
          y: Fix32.fromDouble(12.0 + (n ~/ 12) * 2.4),
        );
      }
      return w;
    }

    final world1 = buildStressWorld();
    final world2 = buildStressWorld();
    expect(world1.activeHighWaterSlot, lessThan(260));

    final sw = Stopwatch()..start();
    const ticks = 120;
    for (var t = 0; t < ticks; t++) {
      world1.stepTick();
    }
    sw.stop();
    for (var t = 0; t < ticks; t++) {
      world2.stepTick();
    }

    final avgTickMs = sw.elapsedMicroseconds / 1000.0 / ticks;
    expect(avgTickMs, lessThan(4.0));
    expect(world1.stateHashHex, equals(world2.stateHashHex));
  });
}
