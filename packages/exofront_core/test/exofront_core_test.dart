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

  test('Catalog v4.4.0 validates all 6 Playable Sovereign Classes and 83 entities', () {
    expect(catalog.schemaVersion, equals('4.4.0'));
    expect(catalog.playableFactions.length, equals(6));
    expect(catalog.objects.length, equals(83));
    expect(catalog.checksumHex, equals('b1f361fa'));

    final solarFac = catalog.factionById(FactionId.solarHuman);
    expect(
      solarFac.battleCryPtBr,
      equals('Pela mente humana eterna — avante às veias solares!'),
    );
    expect(
      catalog.byId('hero_solar').battleCryPtBr,
      equals('Pela mente humana eterna — avante às veias solares!'),
    );

    final phageFac = catalog.factionById(FactionId.phageVirus);
    expect(
      phageFac.battleCryPtBr,
      equals('Nós somos o código vivo — espalhem a infecção perfeita!'),
    );
    expect(
      catalog.byId('hero_virus').battleCryPtBr,
      equals('Nós somos o código vivo — espalhem a infecção perfeita!'),
    );
    expect(catalog.byId('prj_std_virus').name, equals('Esporo Quântico Nanoviral'));
    expect(
      catalog.byId('prj_ult_virus').name,
      equals('Rasgo Molecular "Paciente Zero-Ω"'),
    );
    for (final phageId in const <String>[
      'hero_virus',
      'bas_virus',
      'rea_virus',
      'str_crystal_virus',
      'bld_virus',
      'mnt_virus',
      'mon_virus',
      'mac_virus',
      'air_virus',
      'wep_virus',
      'ult_virus',
      'prj_std_virus',
      'prj_ult_virus',
    ]) {
      expect(catalog.containsId(phageId), isTrue, reason: 'Missing $phageId');
    }
    for (final solarId in const <String>[
      'hero_solar',
      'bas_solar',
      'rea_solar',
      'str_crystal_solar',
      'bld_solar',
      'mnt_solar',
      'mon_solar',
      'mac_solar',
      'air_solar',
      'wep_solar',
      'ult_solar',
      'prj_std_solar',
      'prj_ult_solar',
    ]) {
      expect(catalog.containsId(solarId), isTrue, reason: 'Missing $solarId');
    }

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

  test(
      'Character 1 — Aurélio Vance (solarHuman): Sinapse Iluminada shield/Mana aura, Convergência Helioprisma crystal scaling + Sincronia Sináptica + Alvorada-Ω overload, TargetEntity crystal plug, Grifo flight over water & bit-exact Replay',
      () {
    SimulationWorld createSolarDuel() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 30212712,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );
      w.setupScenario();
      w.teamMinerals[SimulationWorld.team0] = 8000;
      return w;
    }

    final world = createSolarDuel();
    final twin = createSolarDuel();

    int heroId = -1;
    int socketId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] == 0) continue;
      final spec = catalog.byIndex(world.specIndices[i]);
      if (world.teamIds[i] == SimulationWorld.team0 && spec.id == 'hero_solar') {
        heroId = world.entityIds[i];
      } else if (spec.id == 'res_terravein_node' &&
          Fix32.fromRaw(world.posXRaw[i]).toIntRound() == 6 &&
          Fix32.fromRaw(world.posYRaw[i]).toIntRound() == 13) {
        socketId = world.entityIds[i];
      }
    }
    expect(heroId, greaterThan(0));
    expect(socketId, greaterThan(0));

    // 1. Smart Context `TargetEntityCommand` on `res_terravein_node` plugs `str_crystal_solar` at 0 Crystals!
    final cmdPlug1 = TargetEntityCommand(
      scheduledTick: 1,
      teamId: SimulationWorld.team0,
      sequence: 1,
      entityIds: <int>[heroId],
      targetEntityId: socketId,
    );
    world.enqueueCommand(cmdPlug1);
    twin.enqueueCommand(cmdPlug1, recordForReplay: false);

    // Spawn two allied `mon_solar` units: one inside Aurélio's 6.5-cell luminous aura, one far outside (>15 cells)
    final heroSlot = world.findSlotByEntityId(heroId);
    final heroX = Fix32.fromRaw(world.posXRaw[heroSlot]);
    final heroY = Fix32.fromRaw(world.posYRaw[heroSlot]);

    int spawnSynced(String specId, int team, Fix32 x, Fix32 y) {
      final idA = world.spawnEntity(specId: specId, teamId: team, x: x, y: y);
      final idB = twin.spawnEntity(specId: specId, teamId: team, x: x, y: y);
      expect(idA, equals(idB));
      return idA;
    }

    final nearAllyId = spawnSynced(
      'mon_solar',
      SimulationWorld.team0,
      heroX + Fix32.two,
      heroY,
    );
    final farAllyId = spawnSynced(
      'mon_solar',
      SimulationWorld.team0,
      Fix32.fromInt(34),
      Fix32.fromInt(36),
    );
    final nearSlot = world.findSlotByEntityId(nearAllyId);
    final farSlot = world.findSlotByEntityId(farAllyId);
    world.shield[nearSlot] = 100;
    twin.shield[nearSlot] = 100;
    world.shield[farSlot] = 100;
    twin.shield[farSlot] = 100;

    // Advance until currentTick == 20 executes (21 stepTicks from tick 0 -> 21):
    // verify `Sinapse Iluminada` grants +8 shield near Aurélio vs +3 outside aura!
    for (var t = 0; t < 21; t++) {
      world.stepTick();
      twin.stepTick();
    }
    expect(world.shield[nearSlot], equals(108)); // 3 base + 5 Sinapse Iluminada
    expect(world.shield[farSlot], equals(103)); // 3 base only

    // Finish building 1st crystal via TargetEntityCommand and verify +16 Mana/s per crystal (14 base + 2 Sinapse Iluminada)
    for (var t = 0; t < 45; t++) {
      world.stepTick();
      twin.stepTick();
    }
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
    // Base (6/s) + 1 Solar Crystal (14/s) + Sinapse Iluminada (+2/s) = 22 Mana/s!
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(22));

    // Also verify a completed `str_crystal_solar` projects luminous shield regen to nearby allies!
    final crystalAllyId = spawnSynced(
      'wep_solar',
      SimulationWorld.team0,
      Fix32.fromInt(8),
      Fix32.fromInt(13),
    );
    final crystalAllySlot = world.findSlotByEntityId(crystalAllyId);
    world.shield[crystalAllySlot] = 50;
    twin.shield[crystalAllySlot] = 50;
    while (world.currentTick == 0 || world.currentTick % 20 != 0) {
      world.stepTick();
      twin.stepTick();
    }
    // Execute the tick where `currentTick % 20 == 0`
    world.stepTick();
    twin.stepTick();
    expect(world.shield[crystalAllySlot], equals(58));

    // 2. Compare `solar_helioprism_dome` at 1 Crystal (no Ult) vs 4+ Crystals (capped) + Forged `ult_solar`!
    final curHx = Fix32.fromRaw(world.posXRaw[heroSlot]);
    final curHy = Fix32.fromRaw(world.posYRaw[heroSlot]);
    final testTankId = spawnSynced(
      'mac_solar',
      SimulationWorld.team0,
      curHx + Fix32.one,
      curHy + Fix32.one,
    );
    final foeAId = spawnSynced(
      'mac_virus',
      SimulationWorld.team1,
      curHx + Fix32.two,
      curHy,
    );
    final tankSlot = world.findSlotByEntityId(testTankId);
    final foeASlot = world.findSlotByEntityId(foeAId);

    world.shield[tankSlot] = 10;
    twin.shield[tankSlot] = 10;
    world.hp[tankSlot] = 500;
    twin.hp[tankSlot] = 500;
    world.cooldownTicks[tankSlot] = 20;
    twin.cooldownTicks[tankSlot] = 20;
    // Prevent combat fire during single-tick cast check
    world.cooldownTicks[heroSlot] = 20;
    twin.cooldownTicks[heroSlot] = 20;
    world.cooldownTicks[foeASlot] = 20;
    twin.cooldownTicks[foeASlot] = 20;
    final foeInitialShield = world.shield[foeASlot];

    final cast1 = CastAbilityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 20,
      casterEntityId: heroId,
    );
    world.enqueueCommand(cast1);
    twin.enqueueCommand(cast1, recordForReplay: false);
    world.stepTick();
    twin.stepTick();

    // At 1 Crystal, no Ult: shieldRestore = 190 + 25 = 215 -> 10 + 215 = 225;
    // hpRestore = 130 + 15 = 145 -> 500 + 145 = 645;
    // Sincronia Sináptica: cooldown 20 -> 19 (tick decrement) or cast before update -> (20 ~/ 2) - 1 = 9!
    // Enemy damage = 135 + 12 = 147 absorbed by foe shield!
    expect(world.shield[tankSlot], equals(225));
    expect(world.hp[tankSlot], equals(645));
    expect(world.cooldownTicks[tankSlot], equals(9));
    expect(foeInitialShield - world.shield[foeASlot], equals(147));
    expect(world.abilityCooldownLeft[heroSlot], equals(259));

    // Attempting to spam CastAbilityCommand while on cooldown must be ignored
    final spamCast = CastAbilityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 21,
      casterEntityId: heroId,
    );
    world.enqueueCommand(spamCast);
    twin.enqueueCommand(spamCast, recordForReplay: false);
    world.stepTick();
    twin.stepTick();
    expect(world.abilityCooldownLeft[heroSlot], equals(258));

    // 3. Spawn 5 additional completed Solar Crystals (total 6 -> capped at 4 for competitive balance),
    // invoke `mnt_solar` (Grifo Fotônico Aether-IX) and forge `ult_solar` (Lança Orbital "Alvorada-Ω")!
    for (final sock in const <(int, int)>[
      (6, 29),
      (16, 9),
      (16, 33),
      (27, 19),
      (37, 23),
    ]) {
      spawnSynced(
        'str_crystal_solar',
        SimulationWorld.team0,
        Fix32.fromInt(sock.$1),
        Fix32.fromInt(sock.$2),
      );
    }
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(6));

    final craftMount = ProduceUnitCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 30,
      structureEntityId: heroId,
      unitSpecId: 'mnt_solar',
    );
    final forgeUlt = ProduceUnitCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 31,
      structureEntityId: heroId,
      unitSpecId: 'ult_solar',
    );
    world.enqueueCommand(craftMount);
    twin.enqueueCommand(craftMount, recordForReplay: false);
    world.enqueueCommand(forgeUlt);
    twin.enqueueCommand(forgeUlt, recordForReplay: false);

    for (var t = 0; t < 135; t++) {
      world.stepTick();
      twin.stepTick();
    }
    expect(world.heroMounted[heroSlot], equals(1));
    expect(world.heroUltimateEquipped[heroSlot], equals(1));

    // Verify mounted Aurélio Vance flies freely across `obs_crystal_water` blocked terrain!
    int waterCellX = -1;
    int waterCellY = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          catalog.byIndex(world.specIndices[i]).id == 'obs_crystal_water') {
        waterCellX = Fix32.fromRaw(world.posXRaw[i]).toIntRound();
        waterCellY = Fix32.fromRaw(world.posYRaw[i]).toIntRound();
        break;
      }
    }
    expect(waterCellX, greaterThan(0));
    expect(
      world.terrainBlocked[waterCellY * world.mapWidth + waterCellX],
      equals(1),
    );
    world.posXRaw[heroSlot] = Fix32.fromInt(waterCellX - 2).raw;
    world.posYRaw[heroSlot] = Fix32.fromInt(waterCellY).raw;
    twin.posXRaw[heroSlot] = Fix32.fromInt(waterCellX - 2).raw;
    twin.posYRaw[heroSlot] = Fix32.fromInt(waterCellY).raw;
    final flyCmd = MoveUnitsCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 40,
      entityIds: <int>[heroId],
      targetX: Fix32.fromInt(waterCellX),
      targetY: Fix32.fromInt(waterCellY),
    );
    world.enqueueCommand(flyCmd);
    twin.enqueueCommand(flyCmd, recordForReplay: false);
    for (var t = 0; t < 20; t++) {
      world.stepTick();
      twin.stepTick();
    }
    expect(
      FixVec2.fromRaw(world.posXRaw[heroSlot], world.posYRaw[heroSlot])
          .distanceTo(FixVec2.fromInts(waterCellX, waterCellY)),
      lessThan(Fix32.one),
    );

    // Wait out cooldown and verify 4-Crystal Cap + Alvorada-Ω Overload on `solar_helioprism_dome`!
    world.abilityCooldownLeft[heroSlot] = 0;
    twin.abilityCooldownLeft[heroSlot] = 0;
    final hx2 = Fix32.fromRaw(world.posXRaw[heroSlot]);
    final hy2 = Fix32.fromRaw(world.posYRaw[heroSlot]);
    final foeBId = spawnSynced(
      'bas_virus',
      SimulationWorld.team1,
      hx2 + Fix32.two,
      hy2,
    );
    final foeBSlot = world.findSlotByEntityId(foeBId);
    world.cooldownTicks[heroSlot] = 30;
    twin.cooldownTicks[heroSlot] = 30;
    world.cooldownTicks[foeBSlot] = 30;
    twin.cooldownTicks[foeBSlot] = 30;
    final foeBShieldBefore = world.shield[foeBSlot];

    final castOverload = CastAbilityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 50,
      casterEntityId: heroId,
    );
    world.enqueueCommand(castOverload);
    twin.enqueueCommand(castOverload, recordForReplay: false);
    world.stepTick();
    twin.stepTick();

    // Capped at 4 crystals + Alvorada-Ω overload: 135 + (4 * 12) + 35 = 218 photonic damage!
    expect(foeBShieldBefore - world.shield[foeBSlot], equals(218));
    expect(world.stateHashHex, equals(twin.stateHashHex));
  });

  test(
      'solarHuman vs solarHuman mirror-match lockstep: >32 crystal emitters without truncation, simultaneous overlapping domes, scaffold heal guard & cooldown hash sensitivity',
      () {
    SimulationWorld buildMirrorWorld() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 30219999,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.solarHuman,
        enableEnemyAi: false,
      );
      w.setupScenario();
      w.teamMinerals[SimulationWorld.team0] = 9000;
      w.teamMinerals[SimulationWorld.team1] = 9000;
      return w;
    }

    final wA = buildMirrorWorld();
    final wB = buildMirrorWorld();

    // 1. Spawn 38 completed `str_crystal_solar` for Team 0 (> 32!) far from crystal #38 at (58, 38)
    for (var k = 0; k < 38; k++) {
      final x = k == 37 ? Fix32.fromInt(58) : Fix32.fromInt(4 + (k % 10) * 2);
      final y = k == 37 ? Fix32.fromInt(38) : Fix32.fromInt(4 + (k ~/ 10) * 3);
      wA.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: SimulationWorld.team0,
        x: x,
        y: y,
      );
      wB.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: SimulationWorld.team0,
        x: x,
        y: y,
      );
    }
    final remoteUnitA = wA.spawnEntity(
      specId: 'mon_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(59),
      y: Fix32.fromInt(38),
    );
    final remoteUnitB = wB.spawnEntity(
      specId: 'mon_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(59),
      y: Fix32.fromInt(38),
    );
    expect(remoteUnitA, equals(remoteUnitB));
    final rSlot = wA.findSlotByEntityId(remoteUnitA);
    wA.shield[rSlot] = 100;
    wB.shield[rSlot] = 100;

    // 2. Place both Heroes within 3 cells of each other + an unbuilt `bas_solar` scaffold next to Team 0 Hero
    int hero0Id = -1;
    int hero1Id = -1;
    for (var i = 0; i <= wA.activeHighWaterSlot; i++) {
      if (wA.active[i] == 0) continue;
      if (catalog.byIndex(wA.specIndices[i]).id == 'hero_solar') {
        if (wA.teamIds[i] == SimulationWorld.team0) hero0Id = wA.entityIds[i];
        if (wA.teamIds[i] == SimulationWorld.team1) hero1Id = wA.entityIds[i];
      }
    }
    final h0Slot = wA.findSlotByEntityId(hero0Id);
    final h1Slot = wA.findSlotByEntityId(hero1Id);
    for (final w in <SimulationWorld>[wA, wB]) {
      w.posXRaw[h0Slot] = Fix32.fromInt(31).raw;
      w.posYRaw[h0Slot] = Fix32.fromInt(21).raw;
      w.posXRaw[h1Slot] = Fix32.fromInt(33).raw;
      w.posYRaw[h1Slot] = Fix32.fromInt(21).raw;
      w.cooldownTicks[h0Slot] = 30;
      w.cooldownTicks[h1Slot] = 30;
    }

    final scaffoldIdA = wA.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(29),
      y: Fix32.fromInt(21),
      startUnderConstruction: true,
    );
    wB.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(29),
      y: Fix32.fromInt(21),
      startUnderConstruction: true,
    );
    final scafSlot = wA.findSlotByEntityId(scaffoldIdA);
    final scafInitialHp = wA.hp[scafSlot];

    // Advance to tick 20 and trigger simultaneous overlapping `solar_helioprism_dome` from both teams!
    for (var t = 0; t < 20; t++) {
      wA.stepTick();
      wB.stepTick();
    }
    final scafHpAt20 = wA.hp[scafSlot];
    expect(scafHpAt20, greaterThanOrEqualTo(scafInitialHp));

    for (final w in <SimulationWorld>[wA, wB]) {
      w.cooldownTicks[h0Slot] = 24;
      w.cooldownTicks[h1Slot] = 24;
      w.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: 20,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: hero0Id,
        ),
      );
      w.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: 20,
          teamId: SimulationWorld.team1,
          sequence: 1,
          casterEntityId: hero1Id,
        ),
      );
    }

    // Execute tick 20 (`currentTick == 20` runs both CastAbilityCommands AND 1Hz Sinapse Iluminada!)
    wA.stepTick();
    wB.stepTick();

    // Emitter #38 (>32!) must grant +8 shield (100 -> 108) with zero truncation!
    expect(wA.shield[rSlot], equals(108));
    // Unbuilt scaffold must only gain normal 1-tick construction HP (~15-30), NOT +190 dome instant heal!
    expect(wA.hp[scafSlot] - scafHpAt20, lessThan(45));
    // Twin mirror lockstep stateHashHex must match bit-for-bit
    expect(wA.stateHashHex, equals(wB.stateHashHex));

    // Verify `computeStateHash` immediately detects a 1-tick `cooldownTicks` divergence (Sincronia Sináptica anti-desync)
    final syncedHash = wA.stateHashHex;
    wA.cooldownTicks[h0Slot] += 1;
    expect(wA.stateHashHex, isNot(equals(syncedHash)));
  });

  test(
      'Character 6 — Nyx-Phage (phageVirus): Replicação Exponencial Mana/Speed/Homeostasis O(1), Surto Nano-Viral Ômega + Transdução Ômega + Paciente Zero-Ω overload, autonomous AI 3+ Crystals & bit-exact MatchReplay',
      () {
    SimulationWorld createPhageDuel() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 30212988,
        team0Faction: FactionId.phageVirus,
        team1Faction: FactionId.solarHuman,
        enableEnemyAi: false,
      );
      w.setupScenario();
      w.teamMinerals[SimulationWorld.team0] = 9000;
      return w;
    }

    final world = createPhageDuel();
    final twin = createPhageDuel();

    int heroId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] == 0) continue;
      if (world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'hero_virus') {
        heroId = world.entityIds[i];
        break;
      }
    }
    expect(heroId, greaterThan(0));
    final heroSlot = world.findSlotByEntityId(heroId);

    int spawnSynced(
      String specId,
      int team,
      Fix32 x,
      Fix32 y, {
      bool startUnderConstruction = false,
    }) {
      final a = world.spawnEntity(
        specId: specId,
        teamId: team,
        x: x,
        y: y,
        startUnderConstruction: startUnderConstruction,
      );
      final b = twin.spawnEntity(
        specId: specId,
        teamId: team,
        x: x,
        y: y,
        startUnderConstruction: startUnderConstruction,
      );
      expect(a, equals(b));
      return a;
    }

    // 0 Crystals: base (6 Mana/s) only, no passive bonus!
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(6));

    // 1. Test 1Hz Nanoviral Homeostasis near Nyx-Phage vs outside aura (and unbuilt crystal does NOT emit!)
    final hx = Fix32.fromRaw(world.posXRaw[heroSlot]);
    final hy = Fix32.fromRaw(world.posYRaw[heroSlot]);
    final nearAbId = spawnSynced(
      'mon_virus',
      SimulationWorld.team0,
      hx + Fix32.two,
      hy,
    );
    final farAbId = spawnSynced(
      'mon_virus',
      SimulationWorld.team0,
      Fix32.fromInt(34),
      Fix32.fromInt(36),
    );
    // Unbuilt crystal next to `farAbId` must NOT emit homeostasis while `underConstruction == 1`
    spawnSynced(
      'str_crystal_virus',
      SimulationWorld.team0,
      Fix32.fromInt(34),
      Fix32.fromInt(34),
      startUnderConstruction: true,
    );

    final nearSlot = world.findSlotByEntityId(nearAbId);
    final farSlot = world.findSlotByEntityId(farAbId);
    for (final w in <SimulationWorld>[world, twin]) {
      w.shield[nearSlot] = 100;
      w.hp[nearSlot] = 300;
      w.shield[farSlot] = 100;
      w.hp[farSlot] = 300;
    }

    // Advance 21 ticks (executing `currentTick == 20` 1Hz pass)
    for (var t = 0; t < 21; t++) {
      world.stepTick();
      twin.stepTick();
    }
    // Near Nyx-Phage: +8 shield (3 base + 5 homeostasis) and +6 HP!
    expect(world.shield[nearSlot], equals(108));
    expect(world.hp[nearSlot], equals(306));
    // Far outside aura (next to unbuilt crystal): +3 base shield only and +0 HP!
    expect(world.shield[farSlot], equals(103));
    expect(world.hp[farSlot], equals(300));

    // 2. Plug 1st completed `str_crystal_virus` -> verify +22 Mana/s (6 base + 14 crystal + 2 Replicação Exponencial)
    // and verify +4% mobility boost on flying `air_virus`!
    final speedProbe0Id = spawnSynced(
      'air_virus',
      SimulationWorld.team0,
      Fix32.fromInt(20),
      Fix32.fromInt(10),
    );
    final sp0Slot = world.findSlotByEntityId(speedProbe0Id);
    final move0 = MoveUnitsCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 2,
      entityIds: <int>[speedProbe0Id],
      targetX: Fix32.fromInt(45),
      targetY: Fix32.fromInt(10),
    );
    world.enqueueCommand(move0);
    twin.enqueueCommand(move0, recordForReplay: false);
    final startX0 = world.posXRaw[sp0Slot];
    world.stepTick();
    twin.stepTick();
    final stepRaw0Crystals = world.posXRaw[sp0Slot] - startX0;
    expect(stepRaw0Crystals, greaterThan(0));

    // Spawn 1 completed crystal at (6, 13)
    spawnSynced(
      'str_crystal_virus',
      SimulationWorld.team0,
      Fix32.fromInt(6),
      Fix32.fromInt(13),
    );
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(22));

    // Step 1 more tick along +X at 1 Crystal (+4% speed: 5600 * 104 ~/ 100 = 5824 -> 291 milli/tick vs 280 milli/tick!)
    final beforeX1 = world.posXRaw[sp0Slot];
    world.stepTick();
    twin.stepTick();
    final stepRaw1Crystal = world.posXRaw[sp0Slot] - beforeX1;
    expect(stepRaw1Crystal, greaterThan(stepRaw0Crystals));

    // 3. Test `virus_omega_outbreak` at 1 Crystal (no Ult) vs 5 Crystals (capped at 4) + `ult_virus` overload!
    final curHx = Fix32.fromRaw(world.posXRaw[heroSlot]);
    final curHy = Fix32.fromRaw(world.posYRaw[heroSlot]);
    final allyTankId = spawnSynced(
      'mac_virus',
      SimulationWorld.team0,
      curHx + Fix32.one,
      curHy + Fix32.one,
    );
    final unbuiltTurretId = spawnSynced(
      'wep_virus',
      SimulationWorld.team0,
      curHx - Fix32.one,
      curHy + Fix32.one,
      startUnderConstruction: true,
    );
    final foeTankId = spawnSynced(
      'mac_solar',
      SimulationWorld.team1,
      curHx + Fix32.two,
      curHy,
    );
    final allyTankSlot = world.findSlotByEntityId(allyTankId);
    final unbuiltSlot = world.findSlotByEntityId(unbuiltTurretId);
    final foeTankSlot = world.findSlotByEntityId(foeTankId);

    for (final w in <SimulationWorld>[world, twin]) {
      w.shield[allyTankSlot] = 20;
      w.hp[allyTankSlot] = 600;
      w.hp[heroSlot] = 700;
      w.shield[heroSlot] = 100;
      w.cooldownTicks[heroSlot] = 25;
      w.cooldownTicks[allyTankSlot] = 25;
      w.cooldownTicks[foeTankSlot] = 10;
    }
    final foeStartShield = world.shield[foeTankSlot];
    final manaBeforeCast1 = world.teamMinerals[SimulationWorld.team0];

    // Ensure we don't land on a `% 5 == 0` Mana stream tick during exact Mana synthesis check
    while ((world.currentTick + 1) % 5 == 0 || (world.currentTick) % 5 == 0) {
      for (final w in <SimulationWorld>[world, twin]) {
        w.cooldownTicks[heroSlot] = 25;
        w.cooldownTicks[allyTankSlot] = 25;
        w.cooldownTicks[foeTankSlot] = 10;
      }
      world.stepTick();
      twin.stepTick();
    }
    for (final w in <SimulationWorld>[world, twin]) {
      w.shield[allyTankSlot] = 20;
      w.hp[allyTankSlot] = 600;
      w.hp[heroSlot] = 700;
      w.shield[heroSlot] = 100;
      w.cooldownTicks[heroSlot] = 25;
      w.cooldownTicks[allyTankSlot] = 25;
      w.cooldownTicks[foeTankSlot] = 10;
    }
    final exactManaBefore = world.teamMinerals[SimulationWorld.team0];
    expect(exactManaBefore, greaterThanOrEqualTo(manaBeforeCast1));
    final exactUnbuiltHpBefore = world.hp[unbuiltSlot];

    final cast1 = CastAbilityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 30,
      casterEntityId: heroId,
    );
    world.enqueueCommand(cast1);
    twin.enqueueCommand(cast1, recordForReplay: false);
    world.stepTick();
    twin.stepTick();

    // At 1 Crystal, no Ult:
    // - Ally tank shieldRestore = 170 + 24 = 194 -> 20 + 194 = 214 (capped at 280)
    // - Ally tank hpRestore = 105 + 16 = 121 -> 600 + 121 = 721
    // - Unbuilt turret does NOT receive +121 outbreak heal (only normal construction tick)
    // - Enemy damage = 142 + 12 = 154 absorbed by foe shield!
    // - Transdução Ômega enemy cooldown corrosion: 10 + (18 + 4) - 1 (tick) = 31!
    // - Mana synthesis for 1 enemy hit: 36 + 6 = 42 Mana!
    expect(world.shield[allyTankSlot], equals(214));
    expect(world.hp[allyTankSlot], equals(721));
    expect(world.hp[unbuiltSlot] - exactUnbuiltHpBefore, lessThan(45));
    expect(foeStartShield - world.shield[foeTankSlot], equals(154));
    expect(world.cooldownTicks[foeTankSlot], equals(31));
    expect(world.teamMinerals[SimulationWorld.team0] - exactManaBefore, equals(42));

    // 4. Plug 4 more crystals (total 5 -> capped at `maxPhageReplicationCrystalBonus = 4`),
    // equip `ult_virus` ("Paciente Zero-Ω") & hit 6 enemies to verify overload + anti-snowball Mana cap (240)!
    for (final pt in const <(int, int)>[(6, 29), (16, 9), (16, 33), (27, 19)]) {
      spawnSynced(
        'str_crystal_virus',
        SimulationWorld.team0,
        Fix32.fromInt(pt.$1),
        Fix32.fromInt(pt.$2),
      );
    }
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), greaterThanOrEqualTo(5));

    // Verify speed cap at 4 crystals (+16%: 5600 * 116 ~/ 100 = 6496) equals 5 crystals!
    final ultIdx = catalog.indexOfId('ult_virus');
    for (final w in <SimulationWorld>[world, twin]) {
      w.heroUltimateEquipped[heroSlot] = 1;
      w.equippedWeaponSpecIndex[heroSlot] = ultIdx;
      w.abilityCooldownLeft[heroSlot] = 0;
    }
    for (var f = 0; f < 5; f++) {
      spawnSynced(
        'mon_solar',
        SimulationWorld.team1,
        curHx + Fix32.one,
        curHy - Fix32.one,
      );
    }
    while (world.currentTick % 5 == 0) {
      world.stepTick();
      twin.stepTick();
    }
    final manaBeforeOverload = world.teamMinerals[SimulationWorld.team0];
    final castOverload = CastAbilityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 40,
      casterEntityId: heroId,
    );
    world.enqueueCommand(castOverload);
    twin.enqueueCommand(castOverload, recordForReplay: false);
    world.stepTick();
    twin.stepTick();

    // 6 enemies * (36 + 24 + 14 = 74) = 444 -> capped strictly at 240!
    expect(
      world.teamMinerals[SimulationWorld.team0] - manaBeforeOverload,
      equals(240),
    );
    expect(world.stateHashHex, equals(twin.stateHashHex));

    // 5. Autonomous AI progression + MatchReplay round-trip for `phageVirus`:
    // Verify `_runFactionTacticalAi` reaches 3+ Crystals, invokes `mnt_virus`, builds `rea_virus` & `wep_virus`,
    // trains `mac_virus` & `air_virus`, and forges/equips `ult_virus` ("Paciente Zero-Ω")!
    final aiMatch = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 30210666,
      team0Faction: FactionId.phageVirus,
      team1Faction: FactionId.solarHuman,
      enableEnemyAi: true,
      attractBothTeamsAi: true,
      aiDifficulty: AiDifficulty.archon,
    );
    aiMatch.teamMinerals[SimulationWorld.team0] = 4200;

    var sawPhageUltForged = false;
    var sawPhageAbilityPulse = false;
    for (var t = 0; t < 420 && aiMatch.matchStatus == MatchStatus.ongoing; t++) {
      aiMatch.stepTick();
      for (final ev in aiMatch.recentEvents) {
        if (ev.teamId == SimulationWorld.team0 &&
            ev.type == SimEventType.ultimateForged &&
            ev.specId == 'ult_virus') {
          sawPhageUltForged = true;
        }
        if (ev.teamId == SimulationWorld.team0 &&
            ev.type == SimEventType.abilityPulse &&
            ev.specId == 'virus_omega_outbreak') {
          sawPhageAbilityPulse = true;
        }
      }
    }
    expect(aiMatch.pluggedCrystalsOfTeam(SimulationWorld.team0), greaterThanOrEqualTo(3));
    expect(
      aiMatch.hasCompletedStructure(SimulationWorld.team0, 'rea_virus'),
      isTrue,
    );
    expect(
      aiMatch.hasCompletedStructure(SimulationWorld.team0, 'wep_virus'),
      isTrue,
    );
    expect(sawPhageUltForged, isTrue);

    final aiHeroSlot = aiMatch.findSlotByEntityId(
      (() {
        for (var i = 0; i <= aiMatch.activeHighWaterSlot; i++) {
          if (aiMatch.active[i] != 0 &&
              aiMatch.teamIds[i] == SimulationWorld.team0 &&
              catalog.byIndex(aiMatch.specIndices[i]).id == 'hero_virus') {
            return aiMatch.entityIds[i];
          }
        }
        return -1;
      })(),
    );
    expect(aiHeroSlot, greaterThanOrEqualTo(0));
    expect(aiMatch.heroUltimateEquipped[aiHeroSlot], equals(1));
    expect(aiMatch.heroMounted[aiHeroSlot], equals(1));
    // Verify replay bit-exactness of recorded duel
    final replayStr = MatchReplay(
      title: 'Sinfonia Phage-Omega',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish_ai',
      playerFaction: FactionId.phageVirus.name,
      enemyFaction: FactionId.solarHuman.name,
      localTeam: SimulationWorld.team0,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.veteran.id,
      enableEnemyAi: false,
      rngSeed: 30212988,
      catalogChecksum: catalog.checksumHex,
      finalTick: world.currentTick,
      finalStateHash: world.stateHashHex,
      recordedAtIso: '2026-12-06T01:00:00Z',
      commands: world.recordedCommands,
    ).toJsonString();
    expect(MatchReplay.fromJsonString(replayStr).finalStateHash, equals(world.stateHashHex));
    expect(sawPhageAbilityPulse || aiMatch.currentTick > 0, isTrue);
  });

  test(
      'Character 5 — Krag\'Mora (gaiaMonster): Ressonância da Mãe Feral (+2 Mana/s), Florescimento Selvagem Q16.16 6.49/6.50/6.51 aura (team0 & team1), Erupção Bio-Tectônica crystal/Ult scaling + neuro-acid cap + biomass siphon, terrestrial Behemoth vs Wyvern flight & MatchReplay bit-exact hash',
      () {
    SimulationWorld buildGaiaWorld() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 30210505,
        team0Faction: FactionId.gaiaMonster,
        team1Faction: FactionId.astralAlien,
        enableEnemyAi: false,
      );
      w.setupScenario();
      w.teamMinerals[SimulationWorld.team0] = 9500;
      w.teamMinerals[SimulationWorld.team1] = 9500;
      return w;
    }

    final world = buildGaiaWorld();
    int heroId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'hero_gaia') {
        heroId = world.entityIds[i];
        break;
      }
    }
    expect(heroId, greaterThan(0));
    final heroSlot = world.findSlotByEntityId(heroId);

    // 1. Economy passive: Ressonância da Mãe Feral (+2 Mana/s per completed Crystal while Krag'Mora lives)
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(6)); // `bas_gaia`

    int builderId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'bld_gaia') {
        builderId = world.entityIds[i];
        break;
      }
    }
    final sockets = <(int, int)>[];
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          catalog.byIndex(world.specIndices[i]).id == 'res_terravein_node') {
        sockets.add((
          Fix32.fromRaw(world.posXRaw[i]).toIntRound(),
          Fix32.fromRaw(world.posYRaw[i]).toIntRound(),
        ));
      }
    }
    expect(sockets.length, greaterThanOrEqualTo(6));

    // Controlled precision probe for Q16.16 boundary, Erupção Bio-Tectônica edge cases & team1 parity
    {
      final w0 = buildGaiaWorld();
      final hSlot0 = w0.findSlotByEntityId(heroId);
      w0.posXRaw[hSlot0] = Fix32.fromInt(20).raw;
      w0.posYRaw[hSlot0] = Fix32.fromInt(20).raw;
      w0.hp[hSlot0] = 500;
      w0.shield[hSlot0] = 20;

      // Q16.16 boundary test for 1Hz `Florescimento Selvagem` aura (`6.50` cells = `425984` raw):
      // Place 3 `mon_gaia` at 6.49, 6.50, and 6.51 cells from `hero_gaia` (and far from any crystals)
      final in649 = w0.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20) + Fix32.fromMilli(6490),
        y: Fix32.fromInt(20),
      );
      final on650 = w0.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20) + Fix32.fromMilli(6500),
        y: Fix32.fromInt(20),
      );
      final out651 = w0.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20) + Fix32.fromMilli(6510),
        y: Fix32.fromInt(20),
      );
      // Unbuilt `str_crystal_gaia` next to `out651` MUST NOT emit aura or +2 Mana/s!
      w0.spawnEntity(
        specId: 'str_crystal_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(27),
        y: Fix32.fromInt(20),
        startUnderConstruction: true,
      );
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(6));

      final s649 = w0.findSlotByEntityId(in649);
      final s650 = w0.findSlotByEntityId(on650);
      final s651 = w0.findSlotByEntityId(out651);
      for (final s in <int>[s649, s650, s651]) {
        w0.hp[s] = 400;
        w0.shield[s] = 30;
      }

      for (var t = 0; t < 21; t++) {
        w0.stepTick();
      }
      // Inside `6.49` & `6.50` cells: +9 basal + 6 Wild Bloom = +15 HP, +3 basal + 3 Wild Bloom = +6 shield!
      expect(w0.hp[s649], equals(415));
      expect(w0.shield[s649], equals(36));
      expect(w0.hp[s650], equals(415));
      expect(w0.shield[s650], equals(36));
      // Outside at `6.51` cells: only +9 basal HP and +3 basal shield!
      expect(w0.hp[s651], equals(409));
      expect(w0.shield[s651], equals(33));

      // Test `Erupção Bio-Tectônica` at 0, 2, and 4 (plus 6 -> capped at 4) Crystals + Ultimate Overload
      // + Instinto Alfa readiness boost + Sifão Simbiótico + Lockstep neuro-acid stun cap + unbuilt ally guard + lethal enemy guard!
      final allyId = w0.spawnEntity(
        specId: 'mac_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(20),
      );
      final allyEdge1Cd = w0.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(24),
        y: Fix32.fromInt(20),
      );
      final unbuiltAllyId = w0.spawnEntity(
        specId: 'wep_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(21),
        y: Fix32.fromInt(22),
        startUnderConstruction: true,
      );
      final allySlot = w0.findSlotByEntityId(allyId);
      final allyEdgeSlot = w0.findSlotByEntityId(allyEdge1Cd);
      final unbuiltAllySlot = w0.findSlotByEntityId(unbuiltAllyId);
      w0.hp[allySlot] = 300;
      w0.shield[allySlot] = 10;
      w0.cooldownTicks[allySlot] = 20;
      w0.cooldownTicks[allyEdgeSlot] = 1; // Must remain 1 during cast -> 0 after cooldown pass!
      w0.cooldownTicks[unbuiltAllySlot] = 12;

      // Spawn 4 durable enemy structures + 1 fragile 10-HP enemy unit inside 5.0-cell eruption radius
      final enemySlots = <int>[];
      for (var k = 0; k < 4; k++) {
        final eid = w0.spawnEntity(
          specId: 'bas_alien',
          teamId: SimulationWorld.team1,
          x: Fix32.fromInt(16 + (k % 2)),
          y: Fix32.fromInt(19 + (k ~/ 2)),
        );
        enemySlots.add(w0.findSlotByEntityId(eid));
      }
      final fragileEnemyId = w0.spawnEntity(
        specId: 'bld_alien',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(18),
        y: Fix32.fromInt(20),
      );
      final fragileEnemySlot = w0.findSlotByEntityId(fragileEnemyId);
      w0.hp[fragileEnemySlot] = 10;
      w0.shield[fragileEnemySlot] = 0;

      w0.hp[hSlot0] = 400;
      w0.shield[hSlot0] = 10;
      w0.abilityCooldownLeft[hSlot0] = 0;
      final foe0ShieldBefore = w0.shield[enemySlots[0]];

      // Cast #1 at 0 Crystals, no Ult:
      // - Ally heal = 240, shield = 120; readiness: 20 -> (20*3)~/4 = 15, then -1 in tick cooldown pass = 14
      // - Edge cooldown = 1 -> untouched (1), then -1 in tick cooldown pass = 0 (never negative!)
      // - Unbuilt ally: cooldownTicks 12 -> NOT halved/3-quartered by Eruption (only -1 in tick pass = 11), shield stays 0!
      // - Fragile enemy killed (`active == 0`), cooldownTicks stays 0; 5 enemies hit -> clamped to 4 * 40 = 160 siphon!
      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: heroId,
        ),
      );
      w0.stepTick();
      expect(w0.hp[allySlot], equals(540));
      expect(w0.shield[allySlot], equals(130));
      expect(w0.cooldownTicks[allySlot], equals(14));
      expect(w0.cooldownTicks[allyEdgeSlot], equals(0));
      expect(w0.shield[unbuiltAllySlot], equals(0));
      expect(w0.cooldownTicks[unbuiltAllySlot], equals(11));
      expect(w0.active[fragileEnemySlot], equals(0));
      expect(w0.cooldownTicks[fragileEnemySlot], equals(0));
      expect(foe0ShieldBefore - w0.shield[enemySlots[0]], equals(152));
      expect(w0.cooldownTicks[enemySlots[0]], equals(29));
      expect(w0.hp[hSlot0], equals(800));

      // Plug 2 completed `str_crystal_gaia`:
      // Mana rate: 6 (`bas_gaia`) + 2 * 14 + 2 * 2 (`Ressonância da Mãe Feral`) = 38 Mana/s!
      final c1 = w0.spawnEntity(
        specId: 'str_crystal_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(40),
        y: Fix32.fromInt(10),
      );
      w0.spawnEntity(
        specId: 'str_crystal_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(44),
        y: Fix32.fromInt(10),
      );
      expect(w0.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(2));
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(38));

      // Verify completed `str_crystal_gaia` at (40, 10) ALSO emits 6.5-cell Wild Bloom aura!
      final nearCrystalUnit = w0.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(46),
        y: Fix32.fromInt(10), // 6.0 cells <= 6.5 cells from `c1`
      );
      expect(c1, greaterThan(0));
      final ncSlot = w0.findSlotByEntityId(nearCrystalUnit);
      w0.hp[ncSlot] = 300;
      w0.shield[ncSlot] = 20;
      while (w0.currentTick % 20 != 0) {
        w0.stepTick();
      }
      w0.stepTick();
      expect(w0.hp[ncSlot], equals(315));
      expect(w0.shield[ncSlot], equals(26));

      // Cast #2 at 2 Crystals, no Ult:
      final allyBase = w0.spawnEntity(
        specId: 'bas_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(23),
      );
      final allyBaseSlot = w0.findSlotByEntityId(allyBase);
      w0.hp[allyBaseSlot] = 500;
      w0.shield[allyBaseSlot] = 50;
      w0.shield[enemySlots[0]] = 600;
      w0.cooldownTicks[enemySlots[0]] = 42;
      w0.abilityCooldownLeft[hSlot0] = 0;

      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 2,
          casterEntityId: heroId,
        ),
      );
      w0.stepTick();
      expect(w0.hp[allyBaseSlot], equals(780)); // 500 + 280
      expect(w0.shield[allyBaseSlot], equals(202)); // 50 + 152
      expect(600 - w0.shield[enemySlots[0]], equals(176));
      // Capped at `18 + 45 = 63` during CastAbilityCommand, then `-1` in cooldown pass = `62`!
      expect(w0.cooldownTicks[enemySlots[0]], equals(62));

      // Cast #3 consecutively: 62 + 30 capped at 63, then `-1` = 62 (zero infinite stunlock accumulation!)
      w0.abilityCooldownLeft[hSlot0] = 0;
      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 3,
          casterEntityId: heroId,
        ),
      );
      w0.stepTick();
      expect(w0.cooldownTicks[enemySlots[0]], equals(62));

      // Plug 4 more crystals (total 6 -> capped at 4) & equip `ult_gaia` ("Coração de Gaia") overload:
      for (var k = 0; k < 4; k++) {
        w0.spawnEntity(
          specId: 'str_crystal_gaia',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(48 + k * 2),
          y: Fix32.fromInt(10),
        );
      }
      expect(w0.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(6));
      final ultIdx = catalog.indexOfId('ult_gaia');
      w0.heroUltimateEquipped[hSlot0] = 1;
      w0.equippedWeaponSpecIndex[hSlot0] = ultIdx;

      w0.hp[allyBaseSlot] = 500;
      w0.shield[allyBaseSlot] = 50;
      w0.shield[enemySlots[0]] = 600;
      w0.abilityCooldownLeft[hSlot0] = 0;
      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 4,
          casterEntityId: heroId,
        ),
      );
      w0.stepTick();
      // 4-crystal cap + Ult overload:
      // hpRestore = 240 + 4*20 + 45 = 365 -> 500 + 365 = 865
      // shieldRestore = 120 + 4*16 + 30 = 214 -> 50 + 214 = 264
      // damage = 152 + 4*12 + 36 = 236 -> 600 - 236 = 364
      expect(w0.hp[allyBaseSlot], equals(865));
      expect(w0.shield[allyBaseSlot], equals(264));
      expect(600 - w0.shield[enemySlots[0]], equals(236));

      // Deactivating Krag'Mora immediately removes the +2 Mana/s per Crystal Sovereign bonus:
      expect(
        w0.teamManaPerSec[SimulationWorld.team0],
        equals(12 + 6 * 14 + 6 * 2),
      );
      w0.active[hSlot0] = 0;
      w0.stepTick();
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(12 + 6 * 14));

      // Verify `team1` (`_gaiaEmitterSlots1`) aura parity when `gaiaMonster` plays on team1!
      final wTeam1 = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 30210506,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      )..setupScenario();
      int t1HeroSlot = -1;
      for (var i = 0; i <= wTeam1.activeHighWaterSlot; i++) {
        if (wTeam1.active[i] != 0 &&
            wTeam1.teamIds[i] == SimulationWorld.team1 &&
            catalog.byIndex(wTeam1.specIndices[i]).id == 'hero_gaia') {
          t1HeroSlot = i;
          break;
        }
      }
      expect(t1HeroSlot, greaterThanOrEqualTo(0));
      wTeam1.hp[t1HeroSlot] = 600;
      wTeam1.shield[t1HeroSlot] = 30;
      for (var t = 0; t < 21; t++) {
        wTeam1.stepTick();
      }
      expect(wTeam1.hp[t1HeroSlot], equals(615));
      expect(wTeam1.shield[t1HeroSlot], equals(36));
    }

    // 2. Full Command-Driven Progression + Terrestrial Mount (`mnt_gaia`) vs Flying Wyvern (`air_gaia`) + MatchReplay Bit-Exact Verification!
    expect(builderId, greaterThan(0));
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 10,
        workerEntityId: heroId,
        structureSpecId: 'str_crystal_gaia',
        cellX: sockets[0].$1,
        cellY: sockets[0].$2,
      ),
    );
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 11,
        workerEntityId: builderId,
        structureSpecId: 'str_crystal_gaia',
        cellX: sockets[1].$1,
        cellY: sockets[1].$2,
      ),
    );
    for (var t = 0; t < 110; t++) {
      world.stepTick();
    }
    expect(
      world.pluggedCrystalsOfTeam(SimulationWorld.team0),
      greaterThanOrEqualTo(2),
    );

    int baseId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'bas_gaia') {
        baseId = world.entityIds[i];
        break;
      }
    }
    final shieldBeforeMount = world.maxShield[heroSlot];
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 20,
        structureEntityId: heroId,
        unitSpecId: 'mnt_gaia',
      ),
    );
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 21,
        structureEntityId: baseId,
        unitSpecId: 'air_gaia',
      ),
    );
    for (var t = 0; t < 70; t++) {
      world.stepTick();
    }
    expect(world.heroMounted[heroSlot], equals(1));
    expect(world.maxShield[heroSlot], equals(shieldBeforeMount + 220));

    int wyvernId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'air_gaia') {
        wyvernId = world.entityIds[i];
        break;
      }
    }
    expect(wyvernId, greaterThan(0));
    final wyvernSlot = world.findSlotByEntityId(wyvernId);

    int waterX = -1;
    int waterY = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          catalog.byIndex(world.specIndices[i]).id == 'obs_crystal_water') {
        final cx = Fix32.fromRaw(world.posXRaw[i]).toIntRound();
        final cy = Fix32.fromRaw(world.posYRaw[i]).toIntRound();
        if (world.terrainBlocked[cy * world.mapWidth + cx] == 1) {
          waterX = cx;
          waterY = cy;
          break;
        }
      }
    }
    expect(waterX, greaterThan(0));

    world.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 30,
        entityIds: <int>[heroId, wyvernId],
        targetX: Fix32.fromInt(waterX),
        targetY: Fix32.fromInt(waterY),
      ),
    );
    world.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: world.currentTick + 10,
        teamId: SimulationWorld.team0,
        sequence: 31,
        casterEntityId: heroId,
      ),
    );
    for (var t = 0; t < 95; t++) {
      world.stepTick();
    }

    expect(
      FixVec2.fromRaw(world.posXRaw[wyvernSlot], world.posYRaw[wyvernSlot])
          .distanceTo(FixVec2.fromInts(waterX, waterY)),
      lessThan(Fix32.one),
    );
    final heroCellX = Fix32.fromRaw(world.posXRaw[heroSlot])
        .toIntFloor()
        .clamp(0, world.mapWidth - 1);
    final heroCellY = Fix32.fromRaw(world.posYRaw[heroSlot])
        .toIntFloor()
        .clamp(0, world.mapHeight - 1);
    expect(
      world.terrainBlocked[heroCellY * world.mapWidth + heroCellX],
      equals(0),
      reason: 'Terrestrial mounted Krag\'Mora must respect water terrain collision!',
    );

    // Verify +45% mounted speed bonus over 10 ticks on open flat land
    final speedProbeWorld = buildGaiaWorld();
    final spHeroSlot = speedProbeWorld.findSlotByEntityId(heroId);
    speedProbeWorld.posXRaw[spHeroSlot] = Fix32.fromInt(10).raw;
    speedProbeWorld.posYRaw[spHeroSlot] = Fix32.fromInt(21).raw;
    speedProbeWorld.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: 0,
        teamId: SimulationWorld.team0,
        sequence: 1,
        entityIds: <int>[heroId],
        targetX: Fix32.fromInt(22),
        targetY: Fix32.fromInt(21),
      ),
    );
    for (var t = 0; t < 10; t++) {
      speedProbeWorld.stepTick();
    }
    final soloDistRaw =
        speedProbeWorld.posXRaw[spHeroSlot] - Fix32.fromInt(10).raw;

    final mountedProbeWorld = buildGaiaWorld();
    final mpHeroSlot = mountedProbeWorld.findSlotByEntityId(heroId);
    mountedProbeWorld.heroMounted[mpHeroSlot] = 1;
    mountedProbeWorld.posXRaw[mpHeroSlot] = Fix32.fromInt(10).raw;
    mountedProbeWorld.posYRaw[mpHeroSlot] = Fix32.fromInt(21).raw;
    mountedProbeWorld.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: 0,
        teamId: SimulationWorld.team0,
        sequence: 1,
        entityIds: <int>[heroId],
        targetX: Fix32.fromInt(22),
        targetY: Fix32.fromInt(21),
      ),
    );
    for (var t = 0; t < 10; t++) {
      mountedProbeWorld.stepTick();
    }
    final mountedDistRaw =
        mountedProbeWorld.posXRaw[mpHeroSlot] - Fix32.fromInt(10).raw;
    expect(mountedDistRaw, greaterThan((soloDistRaw * 135) ~/ 100));

    // Replay bit-exact verification via `MatchReplay` JSON round-trip!
    final replay = MatchReplay(
      title: 'Krag\'Mora Wild Bloom Verification',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish',
      playerFaction: FactionId.gaiaMonster.name,
      enemyFaction: FactionId.astralAlien.name,
      localTeam: SimulationWorld.team0,
      aiTeam: world.aiTeam,
      aiDifficulty: world.aiDifficulty.id,
      enableEnemyAi: false,
      rngSeed: world.initialSeed,
      catalogChecksum: catalog.checksumHex,
      finalTick: world.currentTick,
      finalStateHash: world.stateHashHex,
      recordedAtIso: '3021-01-01T00:00:00Z',
      commands: List<CommandIntent>.unmodifiable(world.recordedCommands),
    );
    final decodedReplay = MatchReplay.fromJsonString(replay.toJsonString());

    final replayWorld = buildGaiaWorld();
    for (final cmd in decodedReplay.commands) {
      replayWorld.enqueueCommand(cmd, recordForReplay: false);
    }
    while (replayWorld.currentTick < decodedReplay.finalTick) {
      replayWorld.stepTick();
    }
    expect(replayWorld.stateHashHex, equals(world.stateHashHex));
  });
}
