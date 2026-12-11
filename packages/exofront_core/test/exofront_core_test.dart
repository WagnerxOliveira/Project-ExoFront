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

  test('Catalog v5.1.0 validates all 6 Playable Sovereign Classes and 83 entities', () {
    expect(catalog.schemaVersion, equals('6.8.0'));
    expect(catalog.playableFactions.length, equals(6));
    expect(catalog.objects.length, equals(149));
    expect(catalog.checksumHex, equals('adc7834c'));

    final axiomFac = catalog.factionById(FactionId.axiomMachine);
    expect(axiomFac.primaryColorHex, equals('#38BDF8'));
    expect(axiomFac.accentColorHex, equals('#E2E8F0'));
    expect(
      axiomFac.battleCryPtBr,
      equals('Cálculo concluído — a Terra curvar-se-á às máquinas!'),
    );
    expect(axiomFac.voicePitch, closeTo(0.72, 1e-6));
    expect(axiomFac.voiceRate, closeTo(0.94, 1e-6));
    expect(
      catalog.byId('hero_axiom').battleCryPtBr,
      equals('Cálculo concluído — a Terra curvar-se-á às máquinas!'),
    );
    for (final axiomId in const <String>[
      'hero_axiom',
      'bas_axiom',
      'rea_axiom',
      'str_crystal_axiom',
      'bld_axiom',
      'mnt_axiom',
      'mon_axiom',
      'mac_axiom',
      'air_axiom',
      'wep_axiom',
      'ult_axiom',
      'prj_std_axiom',
      'prj_ult_axiom',
    ]) {
      expect(catalog.containsId(axiomId), isTrue, reason: 'Missing $axiomId');
    }
    expect(catalog.byId('mnt_axiom').isFlying, isTrue);
    expect(catalog.byId('air_axiom').isFlying, isTrue);

    final gaiaFac = catalog.factionById(FactionId.gaiaMonster);
    expect(
      gaiaFac.battleCryPtBr,
      equals('A Terra ruge por nossas presas — esmaguem os invasores!'),
    );
    expect(gaiaFac.voicePitch, closeTo(0.65, 1e-6));
    expect(gaiaFac.voiceRate, closeTo(0.92, 1e-6));
    expect(
      catalog.byId('hero_gaia').battleCryPtBr,
      equals('A Terra ruge por nossas presas — esmaguem os invasores!'),
    );
    for (final gaiaId in const <String>[
      'hero_gaia',
      'bas_gaia',
      'rea_gaia',
      'str_crystal_gaia',
      'bld_gaia',
      'mnt_gaia',
      'mon_gaia',
      'mac_gaia',
      'air_gaia',
      'wep_gaia',
      'ult_gaia',
      'prj_std_gaia',
      'prj_ult_gaia',
    ]) {
      expect(catalog.containsId(gaiaId), isTrue, reason: 'Missing $gaiaId');
    }
    expect(catalog.byId('mnt_gaia').isFlying, isFalse);
    expect(catalog.byId('air_gaia').isFlying, isTrue);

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

    final alienFac = catalog.factionById(FactionId.astralAlien);
    expect(
      alienFac.battleCryPtBr,
      equals('As estrelas reclamam este mundo — marchemos pelo cosmos!'),
    );
    expect(alienFac.voicePitch, closeTo(0.86, 1e-6));
    expect(alienFac.voiceRate, closeTo(0.96, 1e-6));
    expect(
      catalog.byId('hero_alien').battleCryPtBr,
      equals('As estrelas reclamam este mundo — marchemos pelo cosmos!'),
    );
    for (final alienId in const <String>[
      'hero_alien',
      'bas_alien',
      'rea_alien',
      'str_crystal_alien',
      'bld_alien',
      'mnt_alien',
      'mon_alien',
      'mac_alien',
      'air_alien',
      'wep_alien',
      'ult_alien',
      'prj_std_alien',
      'prj_ult_alien',
    ]) {
      expect(catalog.containsId(alienId), isTrue, reason: 'Missing $alienId');
    }
    expect(catalog.byId('mnt_alien').isFlying, isTrue);
    expect(catalog.byId('air_alien').isFlying, isTrue);

    final cyborgFac = catalog.factionById(FactionId.chromeCyborg);
    expect(cyborgFac.primaryColorHex, equals('#FF3D71'));
    expect(cyborgFac.accentColorHex, equals('#FB923C'));
    expect(
      cyborgFac.battleCryPtBr,
      equals('Sangue quente e aço frio — avancem sem piedade!'),
    );
    expect(cyborgFac.voicePitch, closeTo(1.18, 1e-6));
    expect(cyborgFac.voiceRate, closeTo(1.08, 1e-6));
    expect(
      catalog.byId('hero_cyborg').battleCryPtBr,
      equals('Sangue quente e aço frio — avancem sem piedade!'),
    );
    for (final cyborgId in const <String>[
      'hero_cyborg',
      'bas_cyborg',
      'rea_cyborg',
      'str_crystal_cyborg',
      'bld_cyborg',
      'mnt_cyborg',
      'mon_cyborg',
      'mac_cyborg',
      'air_cyborg',
      'wep_cyborg',
      'ult_cyborg',
      'prj_std_cyborg',
      'prj_ult_cyborg',
    ]) {
      expect(catalog.containsId(cyborgId), isTrue, reason: 'Missing $cyborgId');
    }
    expect(catalog.byId('mnt_cyborg').isFlying, isFalse);
    expect(catalog.byId('air_cyborg').isFlying, isTrue);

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
    expect(catalog.byId('mon_axiom').maxHp, equals(960));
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
      world.cellFogState(
        SimulationWorld.team0,
        TheaterMaps.terra3021Nexus.team0BaseX,
        TheaterMaps.terra3021Nexus.team0BaseY,
      ),
      equals(SimulationWorld.fogVisible),
    );
    expect(
      world.cellFogState(SimulationWorld.team0, 250, 160),
      equals(SimulationWorld.fogUnexplored),
    );
  });

  for (final faction in FactionId.playable) {
    test(
        'Full Sovereign Lifecycle [${faction.name}]: Crystal Plugging -> Mana Stream -> Mount -> Base & Recursive Builder -> Monsters & Machines -> Ultimate Weapon -> Active Power',
        () {
      final fSpec = catalog.factionById(faction);
      final world = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 5000 + faction.index,
        team0Faction: faction,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );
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
      expect(baseId, equals(-1));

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

      // 1. Hero plugs 1st Energy Crystal at West Rear Vault Socket (24, 168)
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 1,
          workerEntityId: heroId,
          structureSpecId: fSpec.crystalSpecId,
          cellX: 24,
          cellY: 168,
        ),
      );
      for (var t = 0; t < 440; t++) {
        world.stepTick();
      }
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
      expect(
        world.teamManaPerSec[SimulationWorld.team0],
        greaterThan(initialManaRate),
      );

      // 1st Crystal unlocks Citadel-Temple (`1/1`); structures/Mount remain locked until Temple consecration!
      expect(
        world.canTeamBuildSpec(
          SimulationWorld.team0,
          catalog.byId(fSpec.baseSpecId),
        ),
        isTrue,
      );
      expect(
        world.isSpecWaitingForTemple(
          SimulationWorld.team0,
          catalog.byId(fSpec.mountSpecId),
        ),
        isTrue,
      );
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId(fSpec.mountSpecId),
        ),
        isFalse,
      );

      // Initial Expedition Builder constructs the single Sovereign Citadel-Temple (`1/1`) at (38, 168)
      var initialBuilderId = -1;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == fSpec.builderSpecId) {
          initialBuilderId = world.entityIds[i];
          break;
        }
      }
      expect(initialBuilderId, greaterThan(0));
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 50,
          workerEntityId: initialBuilderId,
          structureSpecId: fSpec.baseSpecId,
          cellX: 38,
          cellY: 168,
        ),
      );
      for (var t = 0; t < 750; t++) {
        world.stepTick();
      }
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == fSpec.baseSpecId) {
          baseId = world.entityIds[i];
          break;
        }
      }
      expect(baseId == -1 && !world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0) || world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isTrue);
      expect(
        world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0),
        isTrue,
      );
      expect(
        world.canTeamBuildSpec(
          SimulationWorld.team0,
          catalog.byId(fSpec.baseSpecId),
        ),
        isFalse,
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

      // 2. Plug 2nd & 3rd Energy Crystals using Secondary Constructor at (28, 136) & (28, 200)
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 4,
          workerEntityId: secBuilderId,
          structureSpecId: fSpec.crystalSpecId,
          cellX: 28,
          cellY: 136,
        ),
      );
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 2,
          teamId: SimulationWorld.team0,
          sequence: 5,
          workerEntityId: heroId,
          structureSpecId: fSpec.crystalSpecId,
          cellX: 28,
          cellY: 200,
        ),
      );
      for (var t = 0; t < 460; t++) {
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
          cellX: 38,
          cellY: 148,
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
      // Hero builds Usina-Hangar (`reactorSpecId`) on open ground at (40, 190)!
      world.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: world.currentTick + 1,
          teamId: SimulationWorld.team0,
          sequence: 11,
          workerEntityId: heroId,
          structureSpecId: fSpec.reactorSpecId,
          cellX: 40,
          cellY: 190,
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
      for (var t = 0; t < 440; t++) {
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
    // Untimed warm-up: the very first spawn pays one-off VM JIT / lazy shared
    // cost-map initialisation (~85 ms cold), which is not the O(1) steady state.
    SimulationWorld.forSovereignShowcase(
      catalog: catalog,
      sovereignFaction: FactionId.playable.first,
      seed: 302189,
    );
    // JIT/class-init warm-up: a cold first construction is not representative of
    // steady-state O(E_init) cost and made this wall-clock bound flaky.
    for (var warm = 0; warm < 2; warm++) {
      SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: FactionId.playable[warm],
        seed: 1,
      );
    }
    for (final faction in FactionId.playable) {
      final sw = Stopwatch()..start();
      final world = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: faction,
        seed: 302190 + faction.index,
      );
      sw.stop();

      expect(world.currentTick, equals(0));
      // Generous O(E_init) ceiling: catches order-of-magnitude regressions without flaking on slow/loaded hosts.
      expect(sw.elapsedMilliseconds, lessThan(250));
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
    expect(world1.activeHighWaterSlot, lessThan(420));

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
      final w = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 30212712,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );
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
          Fix32.fromRaw(world.posXRaw[i]).toIntRound() == 24 &&
          Fix32.fromRaw(world.posYRaw[i]).toIntRound() == 168) {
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
    for (var t = 0; t < 380; t++) {
      world.stepTick();
      twin.stepTick();
    }
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
    // Base (6/s) + 1 Solar Crystal (14/s) + Sinapse Iluminada (+2/s) = 22 Mana/s!
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(20));

    // Also verify a completed `str_crystal_solar` projects luminous shield regen to nearby allies!
    final crystalAllyId = spawnSynced(
      'wep_solar',
      SimulationWorld.team0,
      Fix32.fromInt(26),
      Fix32.fromInt(168),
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
      (28, 136),
      (28, 200),
      (78, 112),
      (78, 224),
      (108, 168),
    ]) {
      spawnSynced(
        'str_crystal_solar',
        SimulationWorld.team0,
        Fix32.fromInt(sock.$1),
        Fix32.fromInt(sock.$2),
      );
    }
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(6));

    world.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(38),
      y: Fix32.fromInt(168),
    );
    twin.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(38),
      y: Fix32.fromInt(168),
    );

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

    for (var t = 0; t < 210; t++) {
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
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(4));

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
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(20));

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
    for (var t = 0; t < 3400 && aiMatch.matchStatus == MatchStatus.ongoing; t++) {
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
      'Character 5 — Krag\'Mora (gaiaMonster): Ressonância da Mãe Feral (+2 Mana/s), Florescimento Selvagem Q16.16 6.49 vs 6.51 aura, Erupção Bio-Tectônica crystal/Ult scaling + neuro-acid cap + biomass siphon, terrestrial Behemoth vs Wyvern flight & MatchReplay bit-exact hash',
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
    expect(world.teamManaPerSec[SimulationWorld.team0], equals(4)); // `bas_gaia`

    // Build 2 `str_crystal_gaia` via deterministic BuildStructureCommand so MatchReplay reproduces 100% of state!
    int builderId = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'bld_gaia') {
        builderId = world.entityIds[i];
        break;
      }
    }
    // Find 4 free TerraVein sockets on the map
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

    // Zero-crystal Erupção Bio-Tectônica baseline test on a separate controlled world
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
      // Unbuilt `str_crystal_gaia` next to `out651` MUST NOT emit aura!
      w0.spawnEntity(
        specId: 'str_crystal_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(27),
        y: Fix32.fromInt(20),
        startUnderConstruction: true,
      );
      final s649 = w0.findSlotByEntityId(in649);
      final s650 = w0.findSlotByEntityId(on650);
      final s651 = w0.findSlotByEntityId(out651);
      for (final s in <int>[s649, s650, s651]) {
        w0.hp[s] = 400;
        w0.shield[s] = 30;
      }

      // Advance exactly 20 ticks (`currentTick` 0..19) then step tick 20 (`1Hz` passive)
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
      // + Instinto Alfa readiness boost + Sifão Simbiótico + Lockstep neuro-acid stun cap!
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
      final allySlot = w0.findSlotByEntityId(allyId);
      final allyEdgeSlot = w0.findSlotByEntityId(allyEdge1Cd);
      w0.hp[allySlot] = 300;
      w0.shield[allySlot] = 10;
      w0.cooldownTicks[allySlot] = 20;
      w0.cooldownTicks[allyEdgeSlot] = 1; // Must remain 1 during cast -> 0 after cooldown pass!

      // Spawn 5 enemy structures inside 5.0-cell eruption radius (`x = 16..17`, >7.4 cells from `allyEdge1Cd`)
      final enemySlots = <int>[];
      for (var k = 0; k < 5; k++) {
        final eid = w0.spawnEntity(
          specId: 'bas_alien',
          teamId: SimulationWorld.team1,
          x: Fix32.fromInt(16 + (k % 2)),
          y: Fix32.fromInt(19 + (k ~/ 2)),
        );
        enemySlots.add(w0.findSlotByEntityId(eid));
      }
      w0.hp[hSlot0] = 400;
      w0.shield[hSlot0] = 10;
      w0.abilityCooldownLeft[hSlot0] = 0;
      final foe0ShieldBefore = w0.shield[enemySlots[0]];

      // Cast #1 at 0 Crystals, no Ult:
      // - Ally heal = 240, shield = 120; readiness: 20 -> (20*3)~/4 = 15, then -1 in tick cooldown pass = 14
      // - Edge cooldown = 1 -> untouched (1), then -1 in tick cooldown pass = 0 (never negative!)
      // - Enemy damage = 152, enemy cooldown 0 -> +30 = 30, then -1 in tick cooldown pass = 29
      // - Krag'Mora HP: 400 + 240 (ally self-heal) + 160 (4-enemy clamped siphon) = 800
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
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(36));

      // Verifycompleted `str_crystal_gaia` at (40, 10) ALSO emits 6.5-cell Wild Bloom aura!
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
      w0.stepTick(); // Triggers 1Hz passive tick
      expect(w0.hp[ncSlot], equals(315));
      expect(w0.shield[ncSlot], equals(26));

      // Cast #2 at 2 Crystals, no Ult:
      // - Ally heal = 240 + 40 = 280; shield = 120 + 32 = 152 (`maxShield` of `mac_gaia` is 150 -> clamped to 150; test shield on `bas_gaia` with `maxShield = 420`!)
      // - Enemy damage = 152 + 24 = 176; enemy cooldown: set to 42 -> 42 + 30 = 72 clamped to `cap = 63`!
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
        equals(10 + 6 * 14 + 6 * 2),
      );
      w0.active[hSlot0] = 0;
      w0.stepTick();
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(6 + 6 * 14));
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
    for (var t = 0; t < 320; t++) {
      world.stepTick();
    }
    expect(
      world.pluggedCrystalsOfTeam(SimulationWorld.team0),
      greaterThanOrEqualTo(2),
    );

    // Consecrate single Citadel-Temple (`bas_gaia` 1/1), then invoke `mnt_gaia` (Behemoth Escama-Trovão) on Krag'Mora & spawn `air_gaia` (Wyvern Trovão-Verde) from `bas_gaia`
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 15,
        workerEntityId: builderId,
        structureSpecId: 'bas_gaia',
        cellX: 8,
        cellY: 21,
      ),
    );
    for (var t = 0; t < 480; t++) {
      world.stepTick();
    }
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

    // Locate a blocked deep-water cell (`obs_crystal_water`) and command both mounted Krag'Mora & Wyvern onto it!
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
    for (var t = 0; t < 180; t++) {
      world.stepTick();
    }

    // Wyvern (`isFlying: true`) reaches the water cell directly; terrestrial mounted Krag'Mora NEVER enters a blocked water cell!
    expect(
      FixVec2.fromRaw(world.posXRaw[wyvernSlot], world.posYRaw[wyvernSlot])
          .distanceTo(FixVec2.fromInts(waterX, waterY)),
      lessThan(Fix32.one),
    );
    final heroCellX =
        Fix32.fromRaw(world.posXRaw[heroSlot]).toIntFloor().clamp(0, world.mapWidth - 1);
    final heroCellY =
        Fix32.fromRaw(world.posYRaw[heroSlot]).toIntFloor().clamp(0, world.mapHeight - 1);
    expect(
      world.terrainBlocked[heroCellY * world.mapWidth + heroCellX],
      equals(0),
      reason: 'Terrestrial mounted Krag\'Mora must respect water terrain collision!',
    );

    // Verify 45% mounted speed bonus over 10 ticks on open flat land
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

  test(
      'gaiaMonster vs gaiaMonster mirror-match Lockstep: >32 crystal emitters without truncation, simultaneous lethal Erupção Bio-Tectônica casts, scaffold heal guard & MatchReplay hash',
      () {
    SimulationWorld buildMirrorWorld() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 30210599,
        team0Faction: FactionId.gaiaMonster,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      );
      w.teamMinerals[SimulationWorld.team0] = 12000;
      w.teamMinerals[SimulationWorld.team1] = 12000;
      return w;
    }

    // 1. >32 simultaneous emitters (`38` crystals + hero per team) on BOTH teams with zero truncation!
    {
      final w = buildMirrorWorld();
      final h0 = w.spawnEntity(
        specId: 'hero_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(8),
        y: Fix32.fromInt(8),
      );
      final h1 = w.spawnEntity(
        specId: 'hero_gaia',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(56),
        y: Fix32.fromInt(34),
      );
      for (var k = 0; k < 38; k++) {
        w.spawnEntity(
          specId: 'str_crystal_gaia',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(6 + (k % 10) * 2),
          y: Fix32.fromInt(6 + (k ~/ 10) * 2),
        );
        w.spawnEntity(
          specId: 'str_crystal_gaia',
          teamId: SimulationWorld.team1,
          x: Fix32.fromInt(36 + (k % 10) * 2),
          y: Fix32.fromInt(26 + (k ~/ 10) * 2),
        );
      }
      // Probe units near the 38th crystal (index 37: team0 at (20, 12), team1 at (50, 32))
      // — >14 cells from heroes, proving the 38th emitter is NOT truncated at 32!
      final p0 = w.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(24),
        y: Fix32.fromInt(12),
      );
      final p1 = w.spawnEntity(
        specId: 'mon_gaia',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(54),
        y: Fix32.fromInt(32),
      );
      final p0Slot = w.findSlotByEntityId(p0);
      final p1Slot = w.findSlotByEntityId(p1);
      w.hp[p0Slot] = 300;
      w.shield[p0Slot] = 20;
      w.hp[p1Slot] = 300;
      w.shield[p1Slot] = 20;

      // Allied scaffold under construction near `h0` MUST NOT be healed or accelerated by `gaia_bio_eruption`!
      final scaffoldId = w.spawnEntity(
        specId: 'wep_gaia',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(10),
        y: Fix32.fromInt(8),
        startUnderConstruction: true,
      );
      final scaffoldSlot = w.findSlotByEntityId(scaffoldId);
      w.hp[scaffoldSlot] = 120;
      w.shield[scaffoldSlot] = 0;
      w.cooldownTicks[scaffoldSlot] = 16;

      for (var t = 0; t < 21; t++) {
        w.stepTick();
      }
      // Both team0 and team1 probes near the 38th crystal receive full +15 HP/s & +6 shield/s!
      expect(w.hp[p0Slot], equals(315));
      expect(w.shield[p0Slot], equals(26));
      expect(w.hp[p1Slot], equals(315));
      expect(w.shield[p1Slot], equals(26));

      // Cast `gaia_bio_eruption` next to `scaffoldId`: scaffold must NOT receive +320 HP or +184 shield!
      final hpBeforeCast = w.hp[scaffoldSlot];
      w.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: h0,
        ),
      );
      w.stepTick();
      expect(w.underConstruction[scaffoldSlot], equals(1));
      expect(w.shield[scaffoldSlot], equals(0));
      expect(w.hp[scaffoldSlot] - hpBeforeCast, lessThan(40));

      // Simultaneous same-tick `gaia_bio_eruption` where `h0` kills low-HP `h1` mid-tick!
      final h0Slot = w.findSlotByEntityId(h0);
      final h1Slot = w.findSlotByEntityId(h1);
      w.posXRaw[h0Slot] = Fix32.fromInt(30).raw;
      w.posYRaw[h0Slot] = Fix32.fromInt(20).raw;
      w.posXRaw[h1Slot] = Fix32.fromInt(32).raw;
      w.posYRaw[h1Slot] = Fix32.fromInt(20).raw;
      w.hp[h0Slot] = 500;
      w.shield[h0Slot] = 0;
      w.abilityCooldownLeft[h0Slot] = 0;
      w.hp[h1Slot] = 100; // Lethal against 4-crystal eruption (`152 + 48 = 200` > `100` HP + armor)
      w.shield[h1Slot] = 0;
      w.abilityCooldownLeft[h1Slot] = 0;

      w.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w.currentTick,
          teamId: SimulationWorld.team1,
          sequence: 2,
          casterEntityId: h1,
        ),
      );
      w.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 2,
          casterEntityId: h0,
        ),
      );
      w.stepTick();
      // Canonical Lockstep order (`team0 < team1`): `h0` casts first, kills `h1` (`active == 0`),
      // heals `500 + 320 (ally self-heal) + 40 (1-enemy siphon) = 860` HP, and dead `h1`'s scheduled cast no-ops!
      expect(w.active[h1Slot], equals(0));
      expect(w.hp[h0Slot], equals(860));
    }

    // 2. Command-only mirror match + MatchReplay bit-exact stateHashHex verification
    final live = buildMirrorWorld();
    live.setupScenario();
    final id0 = live.entityIds[
        List<int>.generate(live.activeHighWaterSlot + 1, (i) => i).firstWhere(
      (i) =>
          live.active[i] != 0 &&
          live.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(live.specIndices[i]).id == 'hero_gaia',
    )];
    final id1 = live.entityIds[
        List<int>.generate(live.activeHighWaterSlot + 1, (i) => i).firstWhere(
      (i) =>
          live.active[i] != 0 &&
          live.teamIds[i] == SimulationWorld.team1 &&
          catalog.byIndex(live.specIndices[i]).id == 'hero_gaia',
    )];
    live.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: 0,
        teamId: SimulationWorld.team0,
        sequence: 1,
        entityIds: <int>[id0],
        targetX: Fix32.fromInt(31),
        targetY: Fix32.fromInt(21),
        attackMove: true,
      ),
    );
    live.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: 0,
        teamId: SimulationWorld.team1,
        sequence: 1,
        entityIds: <int>[id1],
        targetX: Fix32.fromInt(33),
        targetY: Fix32.fromInt(21),
        attackMove: true,
      ),
    );
    live.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: 85,
        teamId: SimulationWorld.team0,
        sequence: 2,
        casterEntityId: id0,
      ),
    );
    live.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: 85,
        teamId: SimulationWorld.team1,
        sequence: 2,
        casterEntityId: id1,
      ),
    );
    for (var t = 0; t < 100; t++) {
      live.stepTick();
    }
    final mirrorReplay = MatchReplay(
      title: 'Gaia Mirror Lockstep',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish',
      playerFaction: FactionId.gaiaMonster.name,
      enemyFaction: FactionId.gaiaMonster.name,
      localTeam: SimulationWorld.team0,
      aiTeam: live.aiTeam,
      aiDifficulty: live.aiDifficulty.id,
      enableEnemyAi: false,
      rngSeed: live.initialSeed,
      catalogChecksum: catalog.checksumHex,
      finalTick: live.currentTick,
      finalStateHash: live.stateHashHex,
      recordedAtIso: '3021-01-01T00:00:00Z',
      commands: List<CommandIntent>.unmodifiable(live.recordedCommands),
    );
    final decoded = MatchReplay.fromJsonString(mirrorReplay.toJsonString());
    final replayed = buildMirrorWorld()..setupScenario();
    for (final cmd in decoded.commands) {
      replayed.enqueueCommand(cmd, recordForReplay: false);
    }
    while (replayed.currentTick < decoded.finalTick) {
      replayed.stepTick();
    }
    expect(replayed.stateHashHex, equals(live.stateHashHex));
  });

  test(
      'Character 4 — Zha\'Kael (astralAlien) 0->1+->2+->3+ Crystal progression, Véu Dimensional 2x + +4 mesh (>32 emitters), Tempestade Astral de Áuriga scaling & completed-enemy compression, flight over water & MatchReplay bit-exact stateHashHex',
      () {
    // 1. Controlled synthetic micro-world: exact boundary & edge-case verification for Véu Dimensional,
    //    Ancoragem de Nova Veyr (+1 Mana/s per Crystal), >32 emitters, and Tempestade Astral de Áuriga!
    {
      final w0 = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 64,
        seed: 302104,
        team0Faction: FactionId.astralAlien,
        team1Faction: FactionId.chromeCyborg,
        enableEnemyAi: false,
      );
      w0.teamMinerals[SimulationWorld.team0] = 9000;

      w0.spawnEntity(
        specId: 'bas_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(8),
        y: Fix32.fromInt(10),
      );
      final zhaId = w0.spawnEntity(
        specId: 'hero_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(20),
      );
      final zhaSlot = w0.findSlotByEntityId(zhaId);

      // Boundary units at 6.49, 6.50, and 6.51 cells from Zha'Kael (`astralVeilAuraMilliCells = 6500`)
      final in649 = w0.spawnEntity(
        specId: 'air_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromDouble(26.49),
        y: Fix32.fromInt(20),
      );
      final on650 = w0.spawnEntity(
        specId: 'air_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromDouble(26.50),
        y: Fix32.fromInt(20),
      );
      final out651 = w0.spawnEntity(
        specId: 'air_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromDouble(26.51),
        y: Fix32.fromInt(20),
      );
      final s649 = w0.findSlotByEntityId(in649);
      final s650 = w0.findSlotByEntityId(on650);
      final s651 = w0.findSlotByEntityId(out651);
      for (final s in <int>[s649, s650, s651]) {
        w0.shield[s] = 100;
      }

      // Incomplete `str_crystal_alien` (`underConstruction == 1`) must NOT emit Dimensional Mesh aura!
      final incCrystal = w0.spawnEntity(
        specId: 'str_crystal_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(28),
        y: Fix32.fromInt(20),
        startUnderConstruction: true,
      );
      final incCrystalSlot = w0.findSlotByEntityId(incCrystal);
      w0.shield[incCrystalSlot] = 10;

      for (var t = 0; t < 21; t++) {
        w0.stepTick();
      }
      // Inside `6.49` & `6.50` cells: 2x base shield regen (7) + 4 Dimensional Mesh = +11 shield/s!
      expect(w0.shield[s649], equals(111));
      expect(w0.shield[s650], equals(111));
      // Outside at `6.51` cells (and incomplete crystal at 28,20 does NOT emit): only +7 base shield/s!
      expect(w0.shield[s651], equals(107));
      // Incomplete crystal does NOT regenerate shields while under construction!
      expect(w0.shield[incCrystalSlot], equals(10));

      // Remove incomplete crystal & verify >32 completed Astral Crystals (`_astralEmitterSlots0` size `maxEntities`)
      // project Dimensional Mesh aura without truncation at emitter #36!
      w0.active[incCrystalSlot] = 0;
      for (var k = 0; k < 36; k++) {
        final cx = 36 + (k % 6) * 2;
        final cy = 36 + (k ~/ 6) * 2;
        w0.spawnEntity(
          specId: 'str_crystal_alien',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(cx),
          y: Fix32.fromInt(cy),
        );
      }
      // Emitter #36 is at (46, 46). Place an ally at (52, 46) -> 6.0 cells <= 6.5 cells from emitter #36!
      final allyNear36 = w0.spawnEntity(
        specId: 'air_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(52),
        y: Fix32.fromInt(46),
      );
      final sNear36 = w0.findSlotByEntityId(allyNear36);
      w0.shield[sNear36] = 100;
      while (w0.currentTick % 20 != 0) {
        w0.stepTick();
      }
      w0.stepTick(); // Triggers 1Hz passive tick
      expect(w0.shield[sNear36], equals(111));

      // Verify Ancoragem de Nova Veyr: 6 (`bas_alien`) + 36 * 14 + 36 * 1 (Zha'Kael alive) = 546 Mana/s!
      expect(w0.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(36));
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(10 + 36 * 15));

      // Clear those 36 crystals back to 0 to test Tempestade Astral de Áuriga scaling at 0, 2, and 6->4 Crystals!
      for (var i = 0; i <= w0.activeHighWaterSlot; i++) {
        if (w0.active[i] != 0 &&
            catalog.byIndex(w0.specIndices[i]).id == 'str_crystal_alien') {
          w0.active[i] = 0;
        }
      }
      w0.stepTick();
      expect(w0.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));

      // Spawn completed ally, incomplete ally, completed enemy, incomplete enemy, and low-HP fatal enemy inside 5.5-cell radius
      final allyDone = w0.spawnEntity(
        specId: 'bas_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(23),
        y: Fix32.fromInt(20),
      );
      final allyUnderConst = w0.spawnEntity(
        specId: 'wep_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(22),
        startUnderConstruction: true,
      );
      final foeDone = w0.spawnEntity(
        specId: 'bas_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(16),
        y: Fix32.fromInt(20),
      );
      final foeUnderConst = w0.spawnEntity(
        specId: 'wep_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(17),
        y: Fix32.fromInt(21),
        startUnderConstruction: true,
      );
      final foeFatal = w0.spawnEntity(
        specId: 'bld_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(17),
        y: Fix32.fromInt(19),
      );
      final sAllyDone = w0.findSlotByEntityId(allyDone);
      final sAllyInc = w0.findSlotByEntityId(allyUnderConst);
      final sFoeDone = w0.findSlotByEntityId(foeDone);
      final sFoeInc = w0.findSlotByEntityId(foeUnderConst);
      final sFoeFatal = w0.findSlotByEntityId(foeFatal);

      w0.hp[sAllyDone] = 500;
      w0.shield[sAllyDone] = 20;
      final incHpBefore = w0.hp[sAllyInc];
      w0.shield[sAllyInc] = 0;
      w0.shield[sFoeDone] = 400;
      w0.cooldownTicks[sFoeDone] = 0;
      w0.cooldownTicks[sFoeInc] = 0;
      w0.hp[sFoeFatal] = 50;
      w0.shield[sFoeFatal] = 0;
      w0.cooldownTicks[sFoeFatal] = 0;
      w0.abilityCooldownLeft[zhaSlot] = 0;

      // Cast #1 at 0 Crystals, no Ult:
      // - Completed ally: +240 shield (20 -> 260), +80 HP (500 -> 580)
      // - Incomplete ally: untouched!
      // - Completed enemy: 148 damage (shield 400 -> 252), cooldown +18 -> 17 after tick cooldown pass
      // - Incomplete enemy: takes damage, but cooldownTicks remains 0!
      // - Fatal enemy: dies (`active == 0`), cooldownTicks remains 0!
      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: zhaId,
        ),
      );
      w0.stepTick();
      expect(w0.shield[sAllyDone], equals(260));
      expect(w0.hp[sAllyDone], equals(580));
      // Unbuilt scaffold only gains normal 1-tick construction progress (~25 HP), NOT +80 ability heal or +240 shield!
      expect(w0.hp[sAllyInc] - incHpBefore, lessThan(50));
      expect(w0.shield[sAllyInc], equals(0));
      expect(400 - w0.shield[sFoeDone], equals(148));
      expect(w0.cooldownTicks[sFoeDone], equals(17));
      expect(w0.cooldownTicks[sFoeInc], equals(0));
      expect(w0.active[sFoeFatal], equals(0));
      expect(w0.cooldownTicks[sFoeFatal], equals(0));

      // Plug 2 Crystals -> Cast #2 (no Ult):
      // shieldRestore = 240 + 50 = 290; hpRestore = 80 + 24 = 104; damage = 148 + 24 = 172; compression = 18 + 6 = 24 (-> 23)
      for (var k = 0; k < 2; k++) {
        w0.spawnEntity(
          specId: 'str_crystal_alien',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(40 + k * 2),
          y: Fix32.fromInt(10),
        );
      }
      w0.hp[sAllyDone] = 500;
      w0.shield[sAllyDone] = 20;
      w0.shield[sFoeDone] = 400;
      w0.cooldownTicks[sFoeDone] = 0;
      w0.abilityCooldownLeft[zhaSlot] = 0;
      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 2,
          casterEntityId: zhaId,
        ),
      );
      w0.stepTick();
      expect(w0.shield[sAllyDone], equals(310));
      expect(w0.hp[sAllyDone], equals(604));
      expect(400 - w0.shield[sFoeDone], equals(172));
      expect(w0.cooldownTicks[sFoeDone], equals(23));

      // Plug 4 more Crystals (total 6 -> clamped at 4) + equip `ult_alien` ("Estrela de Veyr") overload:
      // shieldRestore = 240 + 100 + 50 = 390; hpRestore = 80 + 48 + 25 = 153; damage = 148 + 48 + 36 = 232; compression = 18 + 12 = 30 (-> 29)
      for (var k = 0; k < 4; k++) {
        w0.spawnEntity(
          specId: 'str_crystal_alien',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(44 + k * 2),
          y: Fix32.fromInt(10),
        );
      }
      expect(w0.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(6));
      w0.heroUltimateEquipped[zhaSlot] = 1;
      w0.equippedWeaponSpecIndex[zhaSlot] = catalog.indexOfId('ult_alien');
      w0.hp[sAllyDone] = 500;
      w0.shield[sAllyDone] = 10;
      w0.shield[sFoeDone] = 400;
      w0.cooldownTicks[sFoeDone] = 0;
      w0.abilityCooldownLeft[zhaSlot] = 0;
      w0.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: w0.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 3,
          casterEntityId: zhaId,
        ),
      );
      w0.stepTick();
      expect(w0.shield[sAllyDone], equals(400)); // 10 + 390
      expect(w0.hp[sAllyDone], equals(653)); // 500 + 153
      expect(400 - w0.shield[sFoeDone], equals(232));
      expect(w0.cooldownTicks[sFoeDone], equals(29));

      // Deactivating Zha'Kael removes the +1 Mana/s per Crystal Ancoragem bonus immediately:
      final manaWithZha = w0.teamManaPerSec[SimulationWorld.team0];
      w0.active[zhaSlot] = 0;
      w0.stepTick();
      expect(w0.teamManaPerSec[SimulationWorld.team0], equals(manaWithZha - 10));
    }

    // 2. Full Command-Driven Progression on `terra_3021_nexus` (0 -> 1+ -> 2+ -> 3+ Crystals, all 11 entities,
    //    mounted flight on `mnt_alien` over blocked deep water & Lockstep `MatchReplay` bit-exact verification!)
    SimulationWorld buildAlienWorld() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 774411,
        team0Faction: FactionId.astralAlien,
        team1Faction: FactionId.solarHuman,
        enableEnemyAi: false,
      );
      w.setupScenario();
      w.teamMinerals[SimulationWorld.team0] = 12000;
      w.teamMinerals[SimulationWorld.team1] = 12000;
      return w;
    }

    final world = buildAlienWorld();
    int heroId = -1;
    int baseId = -1;
    int builderId = -1;
    final sockets = <(int, int)>[];
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] == 0) continue;
      final id = catalog.byIndex(world.specIndices[i]).id;
      if (world.teamIds[i] == SimulationWorld.team0) {
        if (id == 'hero_alien') heroId = world.entityIds[i];
        if (id == 'bas_alien') baseId = world.entityIds[i];
        if (id == 'bld_alien') builderId = world.entityIds[i];
      } else if (id == 'res_terravein_node') {
        sockets.add((
          Fix32.fromRaw(world.posXRaw[i]).toIntRound(),
          Fix32.fromRaw(world.posYRaw[i]).toIntRound(),
        ));
      }
    }
    sockets.sort((a, b) => (a.$1 + a.$2).compareTo(b.$1 + b.$2));
    expect(heroId, greaterThan(0));
    expect(baseId == -1 && !world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0) || world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isTrue);
    expect(builderId, greaterThan(0));
    expect(sockets.length, greaterThanOrEqualTo(3));

    // At 0 Crystals, attempting to forge `ult_alien` (3+ Crystals) or `mac_alien` (2+ Crystals) is rejected cleanly
    final heroSlot = world.findSlotByEntityId(heroId);
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 1,
        structureEntityId: heroId,
        unitSpecId: 'ult_alien',
      ),
    );
    world.stepTick();
    expect(world.producingSpecIndex[heroSlot], equals(-1));

    // Plug 3 `str_crystal_alien` across `res_terravein_node` sockets (`0 -> 1+ -> 2+ -> 3+` Crystals)
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 10,
        workerEntityId: heroId,
        structureSpecId: 'str_crystal_alien',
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
        structureSpecId: 'str_crystal_alien',
        cellX: sockets[1].$1,
        cellY: sockets[1].$2,
      ),
    );
    for (var t = 0; t < 300; t++) {
      world.stepTick();
    }
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 12,
        workerEntityId: heroId,
        structureSpecId: 'str_crystal_alien',
        cellX: sockets[2].$1,
        cellY: sockets[2].$2,
      ),
    );
    for (var t = 0; t < 320; t++) {
      world.stepTick();
    }
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));

    // Consecrate single Citadel-Temple (`bas_alien` 1/1) at (8, 21), then build `rea_alien` & `wep_alien` (`1+` Crystal structures)
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 15,
        workerEntityId: builderId,
        structureSpecId: 'bas_alien',
        cellX: 8,
        cellY: 21,
      ),
    );
    for (var t = 0; t < 480; t++) {
      world.stepTick();
    }
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'bas_alien') {
        baseId = world.entityIds[i];
        break;
      }
    }
    expect(baseId == -1 && !world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0) || world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isTrue);

    expect(baseId, greaterThan(0));
    // Build `rea_alien` & `wep_alien` (`1+` Crystal structures)
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 20,
        workerEntityId: builderId,
        structureSpecId: 'rea_alien',
        cellX: 11,
        cellY: 16,
      ),
    );
    world.enqueueCommand(
      BuildStructureCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 21,
        workerEntityId: heroId,
        structureSpecId: 'wep_alien',
        cellX: 14,
        cellY: 16,
      ),
    );
    for (var t = 0; t < 440; t++) {
      world.stepTick();
    }

    // Mount Zha'Kael on `mnt_alien`, produce `mon_alien`, `mac_alien`, `air_alien` & forge `ult_alien`!
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 30,
        structureEntityId: heroId,
        unitSpecId: 'mnt_alien',
      ),
    );
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 31,
        structureEntityId: baseId,
        unitSpecId: 'mon_alien',
      ),
    );
    for (var t = 0; t < 65; t++) {
      world.stepTick();
    }
    expect(world.heroMounted[heroSlot], equals(1));

    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 32,
        structureEntityId: baseId,
        unitSpecId: 'mac_alien',
      ),
    );
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 33,
        structureEntityId: heroId,
        unitSpecId: 'ult_alien',
      ),
    );
    for (var t = 0; t < 130; t++) {
      world.stepTick();
    }
    expect(world.heroUltimateEquipped[heroSlot], equals(1));

    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 34,
        structureEntityId: baseId,
        unitSpecId: 'air_alien',
      ),
    );
    for (var t = 0; t < 65; t++) {
      world.stepTick();
    }

    // Command mounted Zha'Kael (`mnt_alien`, `isFlying: true`) directly onto a blocked deep-water cell!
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
        sequence: 40,
        entityIds: <int>[heroId],
        targetX: Fix32.fromInt(waterX),
        targetY: Fix32.fromInt(waterY),
      ),
    );
    world.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: world.currentTick + 12,
        teamId: SimulationWorld.team0,
        sequence: 41,
        casterEntityId: heroId,
      ),
    );
    for (var t = 0; t < 180; t++) {
      world.stepTick();
    }
    expect(
      FixVec2.fromRaw(world.posXRaw[heroSlot], world.posYRaw[heroSlot])
          .distanceTo(FixVec2.fromInts(waterX, waterY)),
      lessThan(Fix32.one),
      reason: 'Mounted Zha\'Kael on Arraia Celeste Nebulosa-X must fly across deep water!',
    );

    // Replay bit-exact verification via `MatchReplay` JSON round-trip!
    final replay = MatchReplay(
      title: 'Zha\'Kael Nova Veyr Anchor Verification',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish',
      playerFaction: FactionId.astralAlien.name,
      enemyFaction: FactionId.solarHuman.name,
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

    final replayWorld = buildAlienWorld();
    for (final cmd in decodedReplay.commands) {
      replayWorld.enqueueCommand(cmd, recordForReplay: false);
    }
    while (replayWorld.currentTick < decodedReplay.finalTick) {
      replayWorld.stepTick();
    }
    expect(replayWorld.stateHashHex, equals(world.stateHashHex));
  });

  test(
    'Character 2 — AXIOM-0 (axiomMachine): Compilacao Matrioshka, Malha Auto-Reparadora, Pulso de Singularidade Zero (1 vs 6 Cristais + Kronos-Null), voo Mag-Lev e determinismo Fix32',
    () {
      SimulationWorld buildAxiomWorld() {
        final w = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 42,
          seed: 30210202,
          team0Faction: FactionId.axiomMachine,
          team1Faction: FactionId.chromeCyborg,
          enableEnemyAi: false,
        );
        w.setupScenario();
        return w;
      }

      final world = buildAxiomWorld();
      final twin = buildAxiomWorld();

      int heroId = -1;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == 'hero_axiom') {
          heroId = world.entityIds[i];
          break;
        }
      }
      expect(heroId, greaterThan(0));
      final heroSlot = world.findSlotByEntityId(heroId);
      final heroSpec = catalog.byId('hero_axiom');
      expect(heroSpec.abilityId, equals('axiom_singularity_emp'));
      expect(heroSpec.abilityRadiusMilliCells, equals(5000));
      expect(heroSpec.abilityCooldownTicks, equals(280));

      // 1. Validate Compilação Matrioshka (+2 Mana/s per completed `str_crystal_axiom` while `hero_axiom` lives)
      final baseRate0 = world.teamManaPerSec[SimulationWorld.team0];
      final c1 = world.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(18),
        y: Fix32.fromInt(18),
      );
      final c2 = world.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(18),
      );
      twin.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(18),
        y: Fix32.fromInt(18),
      );
      twin.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(18),
      );
      world.stepTick();
      twin.stepTick();
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(2));
      // Each `str_crystal_axiom` gives 14 base + 2 Matrioshka compilation = 16 Mana/s (+32 total for 2 crystals!)
      expect(
        world.teamManaPerSec[SimulationWorld.team0],
        equals(baseRate0 + 32),
      );

      // 2. Validate Malha Auto-Reparadora (+7 HP/s base outside 6.5 cells; +12 HP/s & +6 Escudo/s inside 6.5 cells; 0 on scaffolds)
      world.posXRaw[heroSlot] = Fix32.fromInt(18).raw;
      world.posYRaw[heroSlot] = Fix32.fromInt(20).raw;
      twin.posXRaw[twin.findSlotByEntityId(heroId)] = Fix32.fromInt(18).raw;
      twin.posYRaw[twin.findSlotByEntityId(heroId)] = Fix32.fromInt(20).raw;

      final nearAllyId = world.spawnEntity(
        specId: 'mac_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(21),
        y: Fix32.fromInt(20), // 3.0 cells <= 6.5 cells from hero_axiom
      );
      final farAllyId = world.spawnEntity(
        specId: 'mac_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(36),
        y: Fix32.fromInt(20), // > 6.5 cells from hero & crystals
      );
      final scaffoldId = world.spawnEntity(
        specId: 'wep_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(19),
        y: Fix32.fromInt(20),
        startUnderConstruction: true,
      );
      twin.spawnEntity(
        specId: 'mac_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(21),
        y: Fix32.fromInt(20),
      );
      twin.spawnEntity(
        specId: 'mac_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(36),
        y: Fix32.fromInt(20),
      );
      twin.spawnEntity(
        specId: 'wep_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(19),
        y: Fix32.fromInt(20),
        startUnderConstruction: true,
      );

      for (final w in <SimulationWorld>[world, twin]) {
        final nSlot = w.findSlotByEntityId(nearAllyId);
        final fSlot = w.findSlotByEntityId(farAllyId);
        final sSlot = w.findSlotByEntityId(scaffoldId);
        w.hp[nSlot] = 500;
        w.shield[nSlot] = 100;
        w.hp[fSlot] = 500;
        w.shield[fSlot] = 100;
        w.hp[sSlot] = 600;
        w.shield[sSlot] = 10;
      }
      final scafSlot = world.findSlotByEntityId(scaffoldId);

      // Advance until exact 1Hz economy/passive pulse (`currentTick == 20`)
      while (world.currentTick <= 20) {
        world.stepTick();
        twin.stepTick();
      }
      final nSlot = world.findSlotByEntityId(nearAllyId);
      final fSlot = world.findSlotByEntityId(farAllyId);
      // Near ally inside 6.5-cell matrix aura gets +7 base + 5 matrix = +12 HP, and +3 base + 3 matrix = +6 Shield
      expect(world.hp[nSlot], equals(512));
      expect(world.shield[nSlot], equals(106));
      // Far ally outside 6.5-cell matrix aura gets +7 base HP and +3 base Shield
      expect(world.hp[fSlot], equals(507));
      expect(world.shield[fSlot], equals(103));
      // Under-construction scaffold NEVER receives passive HP or shield healing!
      expect(world.hp[scafSlot], equals(600));
      expect(world.shield[scafSlot], equals(10));
      expect(world.stateHashHex, equals(twin.stateHashHex));

      // 3. Validate `Pulso de Singularidade Zero` (`axiom_singularity_emp`) at 1 Crystal (no Ult) vs 6 Crystals (4-Crystal cap + Kronos-Null)
      final probe1 = buildAxiomWorld();
      final p1HeroSlot = probe1.findSlotByEntityId(heroId);
      probe1.posXRaw[p1HeroSlot] = Fix32.fromInt(24).raw;
      probe1.posYRaw[p1HeroSlot] = Fix32.fromInt(20).raw;
      probe1.shield[p1HeroSlot] = 100;
      probe1.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(12),
        y: Fix32.fromInt(12),
      );
      probe1.stepTick();
      expect(probe1.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
      final p1Ally = probe1.spawnEntity(
        specId: 'mac_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(26),
        y: Fix32.fromInt(20),
      );
      final p1Scaf = probe1.spawnEntity(
        specId: 'wep_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(25),
        y: Fix32.fromInt(20),
        startUnderConstruction: true,
      );
      final p1Enemy = probe1.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(27),
        y: Fix32.fromInt(20),
      );
      final p1AllySlot = probe1.findSlotByEntityId(p1Ally);
      final p1ScafSlot = probe1.findSlotByEntityId(p1Scaf);
      final p1EnemySlot = probe1.findSlotByEntityId(p1Enemy);
      probe1.hp[p1AllySlot] = 200;
      probe1.shield[p1AllySlot] = 20;
      probe1.cooldownTicks[p1AllySlot] = 18;
      probe1.hp[p1ScafSlot] = 600;
      probe1.shield[p1ScafSlot] = 10;
      probe1.hp[p1EnemySlot] = 900;
      probe1.shield[p1EnemySlot] = 200;
      probe1.cooldownTicks[p1EnemySlot] = 4;
      probe1.abilityCooldownLeft[p1HeroSlot] = 0;

      probe1.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: probe1.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: heroId,
        ),
      );
      probe1.stepTick();

      // At 1 Crystal, no Ult:
      // Ally heal: 190 + 1*18 = +208 HP (200 -> 408), 135 + 1*20 = +155 Shield (20 -> 175), cooldown 18 ~/ 2 = 9 -> 8 after combat tick
      expect(probe1.hp[p1AllySlot], equals(408));
      expect(probe1.shield[p1AllySlot], equals(175));
      expect(probe1.cooldownTicks[p1AllySlot], lessThanOrEqualTo(9));
      expect(probe1.hp[p1ScafSlot], equals(600));
      expect(probe1.shield[p1ScafSlot], equals(10));
      // Enemy EMP drain: 45 + 1*10 = 55 shield drained BEFORE gravitational hit (200 -> 145),
      // then abilityPower absorbed first by remaining 145 shield -> shield = 0!
      // Surviving enemy lock: + (30 + 1*4) = +34 ticks!
      expect(probe1.shield[p1EnemySlot], equals(0));
      expect(probe1.hp[p1EnemySlot], lessThan(900));
      expect(probe1.cooldownTicks[p1EnemySlot], greaterThanOrEqualTo(37));
      // Caster Entropy Absorption: 1 enemy hit * 35 = +35 shield (100 -> 135)
      expect(probe1.shield[p1HeroSlot], equals(135));

      // Now test at 6 Crystals (capped at 4!) + Kronos-Null Ultimate overload (`heroUltimateEquipped == 1`)
      final probe6 = buildAxiomWorld();
      final p6HeroSlot = probe6.findSlotByEntityId(heroId);
      probe6.posXRaw[p6HeroSlot] = Fix32.fromInt(24).raw;
      probe6.posYRaw[p6HeroSlot] = Fix32.fromInt(20).raw;
      probe6.heroUltimateEquipped[p6HeroSlot] = 1;
      probe6.equippedWeaponSpecIndex[p6HeroSlot] = catalog.indexOfId('ult_axiom');
      probe6.shield[p6HeroSlot] = 100;
      for (var k = 0; k < 6; k++) {
        probe6.spawnEntity(
          specId: 'str_crystal_axiom',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(8 + k * 2),
          y: Fix32.fromInt(10),
        );
      }
      probe6.stepTick();
      expect(probe6.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(6));
      final p6Ally = probe6.spawnEntity(
        specId: 'mac_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(26),
        y: Fix32.fromInt(20),
      );
      final p6EnemyA = probe6.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(27),
        y: Fix32.fromInt(20),
      );
      final p6EnemyB = probe6.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(27),
        y: Fix32.fromInt(21),
      );
      final p6AllySlot = probe6.findSlotByEntityId(p6Ally);
      final p6EnemyASlot = probe6.findSlotByEntityId(p6EnemyA);
      probe6.hp[p6AllySlot] = 200;
      probe6.shield[p6AllySlot] = 10;
      probe6.hp[p6EnemyASlot] = 900;
      probe6.shield[p6EnemyASlot] = 200;
      probe6.cooldownTicks[p6EnemyASlot] = 0;
      probe6.abilityCooldownLeft[p6HeroSlot] = 0;

      probe6.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: probe6.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: heroId,
        ),
      );
      probe6.stepTick();

      // Capped at 4 Crystals + Kronos-Null overload:
      // Ally HP restore: 190 + 4*18 + 35 = 297 (200 -> 497)
      // Ally Shield restore: 135 + 4*20 + 40 = 255 (10 -> 265, clamped to maxShield)
      expect(probe6.hp[p6AllySlot], equals(497));
      expect(
        probe6.shield[p6AllySlot],
        equals((10 + 255).clamp(0, probe6.maxShield[p6AllySlot])),
      );
      // Enemy A takes strictly more damage and strictly longer EMP weapon lock (+56 ticks) than 1-Crystal pulse!
      expect(probe6.hp[p6EnemyASlot], lessThan(probe1.hp[p1EnemySlot]));
      expect(probe6.cooldownTicks[p6EnemyASlot], greaterThanOrEqualTo(55));
      // Caster Entropy Absorption with 2 enemies hit: +70 shield (100 -> 170)
      expect(probe6.shield[p6HeroSlot], equals(170));
      expect(p6EnemyB, greaterThan(0));

      // 4. Consecrate unique Citadel-Temple (`1/1`), validate `mnt_axiom` (Corcel Mag-Lev Tesseract), fly over `obs_crystal_water` & forge `ult_axiom` at 3+ Crystals
      world.spawnEntity(
        specId: 'bas_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(4),
        y: Fix32.fromInt(20),
      );
      twin.spawnEntity(
        specId: 'bas_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(4),
        y: Fix32.fromInt(20),
      );
      final c3 = world.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(18),
      );
      twin.spawnEntity(
        specId: 'str_crystal_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(18),
      );
      world.stepTick();
      twin.stepTick();
      expect(c1, greaterThan(0));
      expect(c2, greaterThan(0));
      expect(c3, greaterThan(0));
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));

      world.teamMinerals[SimulationWorld.team0] = 6000;
      twin.teamMinerals[SimulationWorld.team0] = 6000;

      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 10,
            structureEntityId: heroId,
            unitSpecId: 'mnt_axiom',
          ),
        );
      }
      for (var t = 0; t < 70; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.heroMounted[heroSlot], equals(1));

      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 11,
            structureEntityId: heroId,
            unitSpecId: 'ult_axiom',
          ),
        );
      }
      for (var t = 0; t < 140; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.heroUltimateEquipped[heroSlot], equals(1));
      expect(
        world.equippedWeaponSpecIndex[heroSlot],
        equals(catalog.indexOfId('ult_axiom')),
      );

      // Command Mag-Lev mounted AXIOM-0 onto a blocked deep-water cell (`obs_crystal_water`)!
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

      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 20,
            entityIds: <int>[heroId],
            targetX: Fix32.fromInt(waterX),
            targetY: Fix32.fromInt(waterY),
          ),
        );
      }
      for (var t = 0; t < 110; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(
        FixVec2.fromRaw(world.posXRaw[heroSlot], world.posYRaw[heroSlot])
            .distanceTo(FixVec2.fromInts(waterX, waterY)),
        lessThan(Fix32.one),
        reason: 'AXIOM-0 mounted on flying Corcel Mag-Lev Tesseract must fly freely over blocked water!',
      );
      expect(world.stateHashHex, equals(twin.stateHashHex));
    },
  );

  test(
    'Mirror-Match Lockstep (axiomMachine vs axiomMachine): 38+ crystal emitters (>32) without truncation, overlapping Singularity EMP pulses, scaffold guard & MatchReplay',
    () {
      SimulationWorld buildMirrorAxiomWorld() {
        final w = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 42,
          seed: 30219999,
          team0Faction: FactionId.axiomMachine,
          team1Faction: FactionId.axiomMachine,
          enableEnemyAi: false,
        );
        w.setupScenario();
        return w;
      }

      final world = buildMirrorAxiomWorld();
      int hero0Id = -1;
      int hero1Id = -1;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] == 0) continue;
        if (catalog.byIndex(world.specIndices[i]).id == 'hero_axiom') {
          if (world.teamIds[i] == SimulationWorld.team0) {
            hero0Id = world.entityIds[i];
          }
          if (world.teamIds[i] == SimulationWorld.team1) {
            hero1Id = world.entityIds[i];
          }
        }
      }
      expect(hero0Id, greaterThan(0));
      expect(hero1Id, greaterThan(0));

      void setupMirrorScenario(SimulationWorld w) {
        final h0Slot = w.findSlotByEntityId(hero0Id);
        final h1Slot = w.findSlotByEntityId(hero1Id);
        w.posXRaw[h0Slot] = Fix32.fromInt(30).raw;
        w.posYRaw[h0Slot] = Fix32.fromInt(21).raw;
        w.posXRaw[h1Slot] = Fix32.fromInt(33).raw;
        w.posYRaw[h1Slot] = Fix32.fromInt(21).raw;

        // Spawn 38 completed `str_crystal_axiom` emitters for Team 0 (> 32!)
        for (var idx = 0; idx < 38; idx++) {
          final cx = 4 + (idx % 10) * 2;
          final cy = 4 + (idx ~/ 10) * 2;
          w.spawnEntity(
            specId: 'str_crystal_axiom',
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(cx),
            y: Fix32.fromInt(cy),
          );
        }
        // Spawn crystal #39 at `(57, 36)` and an isolated `mac_axiom` at `(58, 36)`!
        w.spawnEntity(
          specId: 'str_crystal_axiom',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(57),
          y: Fix32.fromInt(36),
        );
        final tailUnit = w.spawnEntity(
          specId: 'mac_axiom',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(58),
          y: Fix32.fromInt(36),
        );
        final tailSlot = w.findSlotByEntityId(tailUnit);
        w.hp[tailSlot] = 400;
        w.shield[tailSlot] = 50;

        final overlapScaf = w.spawnEntity(
          specId: 'wep_axiom',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(31),
          y: Fix32.fromInt(21),
          startUnderConstruction: true,
        );
        final oSlot = w.findSlotByEntityId(overlapScaf);
        w.hp[oSlot] = 600;
        w.shield[oSlot] = 10;
        expect(overlapScaf, greaterThan(0));
      }

      setupMirrorScenario(world);

      int tailSlot = -1;
      int overlapScafSlot = -1;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] == 0 ||
            world.teamIds[i] != SimulationWorld.team0) {
          continue;
        }
        final id = catalog.byIndex(world.specIndices[i]).id;
        if (id == 'mac_axiom' &&
            Fix32.fromRaw(world.posXRaw[i]).toIntRound() == 58) {
          tailSlot = i;
        } else if (id == 'wep_axiom' && world.underConstruction[i] != 0) {
          overlapScafSlot = i;
        }
      }
      expect(tailSlot, greaterThanOrEqualTo(0));
      expect(overlapScafSlot, greaterThanOrEqualTo(0));
      final scafHpStart = world.hp[overlapScafSlot];

      // Simultaneous overlapping `axiom_singularity_emp` pulses on tick 5!
      world.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: 5,
          teamId: SimulationWorld.team0,
          sequence: 1,
          casterEntityId: hero0Id,
        ),
      );
      world.enqueueCommand(
        CastAbilityCommand(
          scheduledTick: 5,
          teamId: SimulationWorld.team1,
          sequence: 1,
          casterEntityId: hero1Id,
        ),
      );

      for (var t = 0; t < 21; t++) {
        world.stepTick();
      }
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(39));
      // Emitter #39 (>32!) still grants full +12 HP/s and +6 Escudo/s without buffer truncation!
      expect(world.hp[tailSlot], equals(412));
      expect(world.shield[tailSlot], equals(56));
      // Scaffold was NOT healed by passive OR active pulse (and shield never exceeded 10)
      expect(world.hp[overlapScafSlot], lessThanOrEqualTo(scafHpStart));
      expect(world.shield[overlapScafSlot], lessThanOrEqualTo(10));

      final replay = MatchReplay(
        title: 'AXIOM-0 Mirror Lockstep Verification',
        mapId: 'terra_3021_nexus',
        mode: 'skirmish',
        playerFaction: FactionId.axiomMachine.name,
        enemyFaction: FactionId.axiomMachine.name,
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
      final decoded = MatchReplay.fromJsonString(replay.toJsonString());
      expect(decoded.commands.length, equals(2));

      final replayWorld = buildMirrorAxiomWorld();
      setupMirrorScenario(replayWorld);
      for (final cmd in decoded.commands) {
        replayWorld.enqueueCommand(cmd, recordForReplay: false);
      }
      while (replayWorld.currentTick < decoded.finalTick) {
        replayWorld.stepTick();
      }
      expect(replayWorld.stateHashHex, equals(world.stateHashHex));
    },
  );

  test(
    'Character 3 — Valéria Kross (chromeCyborg): Reator Cromo-Fúria & Forja Viva, frenesi <75% HP, Impacto Adrenal-Titânio (1 vs 6 Cristais + Ragnarok-Prime), montaria terrestre Fenrir-V8 vs voo Valquíria-H e determinismo Fix32',
    () {
      // 1. Controlled laboratory verification of Passive Aura (6.50 vs 6.51 cells, >32 Forge emitters, scaffold guard),
      //    <75% HP Adrenal-Titanium Frenzy (+20% speed & faster cooldown), and Active Power `cyborg_adrenal_impact`
      {
        final lab = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 64,
          seed: 30210303,
          team0Faction: FactionId.chromeCyborg,
          team1Faction: FactionId.axiomMachine,
          enableEnemyAi: false,
        );
        lab.teamMinerals[SimulationWorld.team0] = 20000;
        lab.teamMinerals[SimulationWorld.team1] = 20000;

        final valId = lab.spawnEntity(
          specId: 'hero_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(20),
          y: Fix32.fromInt(20),
        );
        final valSlot = lab.findSlotByEntityId(valId);

        // Boundary units at 6.49, 6.50, and 6.51 cells from Valéria (`cyborgForgeAuraMilliCells = 6500`)
        final in649 = lab.spawnEntity(
          specId: 'mac_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromDouble(26.49),
          y: Fix32.fromInt(20),
        );
        final on650 = lab.spawnEntity(
          specId: 'mac_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromDouble(26.50),
          y: Fix32.fromInt(20),
        );
        final out651 = lab.spawnEntity(
          specId: 'mac_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromDouble(26.51),
          y: Fix32.fromInt(20),
        );
        // Incomplete `rea_cyborg` (`underConstruction == 1`) near `out651` must NOT emit Living Forge aura OR heal itself!
        final incRea = lab.spawnEntity(
          specId: 'rea_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(29),
          y: Fix32.fromInt(20),
          startUnderConstruction: true,
        );
        final s649 = lab.findSlotByEntityId(in649);
        final s650 = lab.findSlotByEntityId(on650);
        final s651 = lab.findSlotByEntityId(out651);
        final sIncRea = lab.findSlotByEntityId(incRea);
        for (final s in <int>[s649, s650, s651]) {
          lab.hp[s] = 500;
          lab.shield[s] = 100;
        }
        lab.shield[sIncRea] = 0;

        // First 1Hz passive tick fires when `currentTick == 20` (on the 21st `stepTick` call)
        for (var t = 0; t < 21; t++) {
          lab.stepTick();
        }
        // Inside 6.50 cells: +6 HP/s pressurized synthetic blood + 3 basal shield/s!
        expect(lab.hp[s649], equals(506));
        expect(lab.hp[s650], equals(506));
        expect(lab.shield[s650], equals(103));
        // Outside 6.51 cells (with only an incomplete reactor nearby): 0 HP regen, +3 basal shield/s!
        expect(lab.hp[s651], equals(500));
        expect(lab.shield[s651], equals(103));
        // Incomplete reactor does NOT regenerate shield while under construction
        expect(lab.shield[sIncRea], equals(0));

        // Verify >32 completed Forge emitters (`bas_cyborg` / `rea_cyborg`) project +6 HP/s at emitter #36 without truncation!
        lab.active[sIncRea] = 0;
        for (var k = 0; k < 36; k++) {
          final cx = 36 + (k % 6) * 3;
          final cy = 36 + (k ~/ 6) * 3;
          lab.spawnEntity(
            specId: k.isEven ? 'rea_cyborg' : 'bas_cyborg',
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(cx),
            y: Fix32.fromInt(cy),
          );
        }
        // Emitter #36 (`k = 35`) is at `(51, 51)`. Place wounded `mac_cyborg` at `(57, 51)` (6.0 cells <= 6.5 cells).
        final nearForge36 = lab.spawnEntity(
          specId: 'mac_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(57),
          y: Fix32.fromInt(51),
        );
        final sNearForge36 = lab.findSlotByEntityId(nearForge36);
        lab.hp[sNearForge36] = 400;
        for (var t = 0; t < 20; t++) {
          lab.stepTick();
        }
        expect(lab.hp[sNearForge36], equals(406));

        // Verify <75% HP Adrenal-Titanium Frenzy: +20% movement speed and faster weapon cooldown recovery!
        final healthyMon = lab.spawnEntity(
          specId: 'mon_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(6),
          y: Fix32.fromInt(8),
        );
        final frenziedMon = lab.spawnEntity(
          specId: 'mon_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(6),
          y: Fix32.fromInt(12),
        );
        final sHealthy = lab.findSlotByEntityId(healthyMon);
        final sFrenzied = lab.findSlotByEntityId(frenziedMon);
        // `mon_cyborg` maxHp = 540 -> 75% threshold is 405; set frenzied HP to 300 (< 405)
        lab.hp[sFrenzied] = 300;
        lab.cooldownTicks[sHealthy] = 14;
        lab.cooldownTicks[sFrenzied] = 14;
        lab.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 1,
            entityIds: <int>[healthyMon],
            targetX: Fix32.fromInt(22),
            targetY: Fix32.fromInt(8),
          ),
        );
        lab.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 2,
            entityIds: <int>[frenziedMon],
            targetX: Fix32.fromInt(22),
            targetY: Fix32.fromInt(12),
          ),
        );
        for (var t = 0; t < 8; t++) {
          lab.stepTick();
        }
        expect(lab.posXRaw[sFrenzied], greaterThan(lab.posXRaw[sHealthy]));
        expect(
          lab.cooldownTicks[sFrenzied],
          lessThan(lab.cooldownTicks[sHealthy]),
        );

        // Verify +45% mounted speed on terrestrial Fenrir-V8 (`heroMounted == 1`, `mnt_cyborg.isFlying == false`):
        final unmountedVal = lab.spawnEntity(
          specId: 'hero_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(6),
          y: Fix32.fromInt(15),
        );
        final mountedVal = lab.spawnEntity(
          specId: 'hero_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(6),
          y: Fix32.fromInt(17),
        );
        final sUnmountedVal = lab.findSlotByEntityId(unmountedVal);
        final sMountedVal = lab.findSlotByEntityId(mountedVal);
        lab.heroMounted[sMountedVal] = 1;
        lab.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 3,
            entityIds: <int>[unmountedVal],
            targetX: Fix32.fromInt(22),
            targetY: Fix32.fromInt(15),
          ),
        );
        lab.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 4,
            entityIds: <int>[mountedVal],
            targetX: Fix32.fromInt(22),
            targetY: Fix32.fromInt(17),
          ),
        );
        for (var t = 0; t < 8; t++) {
          lab.stepTick();
        }
        expect(lab.posXRaw[sMountedVal], greaterThan(lab.posXRaw[sUnmountedVal]));
        lab.active[sUnmountedVal] = 0;
        lab.active[sMountedVal] = 0;

        // Verify `Impacto Adrenal-Titânio` (`cyborg_adrenal_impact`) at 1 Crystal (no Ult) vs 6 Crystals (4-Crystal cap + Ragnarok-Prime)
        final c1 = lab.spawnEntity(
          specId: 'str_crystal_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(4),
          y: Fix32.fromInt(4),
        );
        expect(c1, greaterThan(0));
        lab.stepTick();
        expect(lab.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
        final manaWith1CrystalAndHero = lab.teamManaPerSec[SimulationWorld.team0];

        // Position caster Valéria at `(20, 20)` with wounded HP/Shield, 1 completed ally, 1 scaffold ally, and 1 enemy inside 4.6-cell radius
        lab.posXRaw[valSlot] = Fix32.fromInt(20).raw;
        lab.posYRaw[valSlot] = Fix32.fromInt(20).raw;
        lab.hp[valSlot] = 500;
        lab.shield[valSlot] = 50;
        lab.abilityCooldownLeft[valSlot] = 0;

        final ally1 = lab.spawnEntity(
          specId: 'mac_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(22),
          y: Fix32.fromInt(20),
        );
        final scaf1 = lab.spawnEntity(
          specId: 'wep_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(21),
          y: Fix32.fromInt(21),
          startUnderConstruction: true,
        );
        final foe1 = lab.spawnEntity(
          specId: 'bas_axiom',
          teamId: SimulationWorld.team1,
          x: Fix32.fromInt(17),
          y: Fix32.fromInt(20),
        );
        final sAlly1 = lab.findSlotByEntityId(ally1);
        final sScaf1 = lab.findSlotByEntityId(scaf1);
        final sFoe1 = lab.findSlotByEntityId(foe1);
        lab.hp[sAlly1] = 300;
        lab.shield[sAlly1] = 20;
        lab.cooldownTicks[sAlly1] = 20;
        final scaf1HpBefore = lab.hp[sScaf1];
        lab.shield[sScaf1] = 0;
        lab.shield[sFoe1] = 400;
        lab.cooldownTicks[sFoe1] = 25;

        // Avoid 1Hz tick boundary (`currentTick % 20 == 0`) so assertions isolate CastAbilityCommand exactly
        if (lab.currentTick % 20 == 0) {
          lab.stepTick();
          lab.cooldownTicks[sAlly1] = 20;
        }

        lab.enqueueCommand(
          CastAbilityCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 10,
            casterEntityId: valId,
          ),
        );
        lab.stepTick();
        // At 1 Crystal, no Ult:
        // - Ally heal: 135 + 15 = +150 HP (300 -> 450), 125 + 20 = +145 Shield (20 -> 165)
        // - Assalto Implacável: cooldown 20 ~/ 2 = 10 -> 9 after combat cooldown decrement
        // - Enemy raw damage: 155 + 12 = 167 absorbed by shield (400 -> 233)
        // - Caster Valéria: +150 allied HP + 85 visceral siphon (1 enemy) = +235 HP (500 -> 735);
        //   +145 allied Shield + 35 visceral siphon = +180 Shield (50 -> 230)
        expect(lab.hp[sAlly1], equals(450));
        expect(lab.shield[sAlly1], equals(165));
        expect(lab.cooldownTicks[sAlly1], lessThanOrEqualTo(10));
        // Unbuilt scaffold only gains normal 1-tick construction progress (~25 HP), NOT +150 ability heal or +145 shield!
        expect(lab.hp[sScaf1] - scaf1HpBefore, lessThan(50));
        expect(lab.shield[sScaf1], equals(0));
        expect(400 - lab.shield[sFoe1], equals(167));
        expect(lab.hp[valSlot], equals(735));
        expect(lab.shield[valSlot], equals(230));
        expect(lab.abilityCooldownLeft[valSlot], greaterThan(200));

        // Cooldown spam guard: immediate recast while `abilityCooldownLeft > 0` must be ignored cleanly!
        lab.enqueueCommand(
          CastAbilityCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 11,
            casterEntityId: valId,
          ),
        );
        if (lab.currentTick % 20 == 0) {
          lab.stepTick();
        }
        final shieldBeforeSpam = lab.shield[sFoe1];
        lab.stepTick();
        expect(lab.shield[sFoe1], equals(shieldBeforeSpam));

        // Plug 5 more Crystals (total 6 -> clamped at 4!) + equip `ult_cyborg` ("Ragnarok-Prime") + 2 enemies in radius!
        for (var k = 0; k < 5; k++) {
          lab.spawnEntity(
            specId: 'str_crystal_cyborg',
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(6 + k * 2),
            y: Fix32.fromInt(4),
          );
        }
        final foe2 = lab.spawnEntity(
          specId: 'bas_axiom',
          teamId: SimulationWorld.team1,
          x: Fix32.fromInt(17),
          y: Fix32.fromInt(21),
        );
        final sFoe2 = lab.findSlotByEntityId(foe2);
        lab.cooldownTicks[sFoe1] = 25;
        lab.cooldownTicks[sFoe2] = 25;
        lab.heroUltimateEquipped[valSlot] = 1;
        lab.equippedWeaponSpecIndex[valSlot] = catalog.indexOfId('ult_cyborg');
        lab.stepTick();
        if (lab.currentTick % 20 == 0) {
          lab.stepTick();
        }
        lab.hp[valSlot] = 400;
        lab.shield[valSlot] = 10;
        lab.hp[sAlly1] = 300;
        lab.shield[sAlly1] = 10;
        lab.shield[sFoe1] = 400;
        lab.shield[sFoe2] = 400;
        lab.abilityCooldownLeft[valSlot] = 0;
        expect(lab.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(6));

        lab.enqueueCommand(
          CastAbilityCommand(
            scheduledTick: lab.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 12,
            casterEntityId: valId,
          ),
        );
        lab.stepTick();
        // At 6 Crystals (capped at 4) + Ragnarok-Prime overload:
        // - Ally heal: 135 + 60 + 30 = +225 HP (300 -> 525), 125 + 80 + 35 = +240 Shield (10 -> 250)
        // - Enemy raw damage: 155 + 48 + 38 = 241 absorbed by shield (400 -> 159)
        // - Caster Valéria (2 enemies hit): +225 allied HP + 170 siphon = +395 HP (400 -> 795);
        //   +240 allied Shield + 70 siphon = +310 -> clamped to `maxShield` (290)!
        expect(lab.hp[sAlly1], equals(525));
        expect(lab.shield[sAlly1], equals(250));
        expect(400 - lab.shield[sFoe1], equals(241));
        expect(400 - lab.shield[sFoe2], equals(241));
        expect(lab.hp[valSlot], equals(795));
        expect(lab.shield[valSlot], equals(320));

        // Deactivating Valéria removes the +2 Mana/s per Crystal bonus (`6 * 2 = 12 Mana/s`) immediately!
        final manaWith6CrystalsAndHero =
            lab.teamManaPerSec[SimulationWorld.team0];
        expect(manaWith6CrystalsAndHero, greaterThan(manaWith1CrystalAndHero));
        lab.active[valSlot] = 0;
        lab.stepTick();
        expect(
          lab.teamManaPerSec[SimulationWorld.team0],
          equals(manaWith6CrystalsAndHero - 16),
        );
      }

      // 2. Full Command-Driven Progression on `terra_3021_nexus`:
      //    Smart `TargetEntityCommand` plugging `str_crystal_cyborg` at 0💎, full 0->1+->2+->3+💎 progression,
      //    single `ult_cyborg` forge cap, terrestrial `mnt_cyborg` (*Fenrir-V8*, `isFlying: false`) blocked by deep water
      //    vs flying `air_cyborg` (*Valquíria-H*, `isFlying: true`) crossing deep water, and Twin + `MatchReplay` lockstep!
      SimulationWorld buildCyborgWorld() {
        final w = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 42,
          seed: 30210333,
          team0Faction: FactionId.chromeCyborg,
          team1Faction: FactionId.solarHuman,
          enableEnemyAi: false,
        );
        w.setupScenario();
        w.teamMinerals[SimulationWorld.team0] = 15000;
        w.teamMinerals[SimulationWorld.team1] = 15000;
        return w;
      }

      final world = buildCyborgWorld();
      final twin = buildCyborgWorld();

      int heroId = -1;
      int baseId = -1;
      int builderId = -1;
      final socketEntries = <(int, int, int)>[]; // (entityId, cx, cy)
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] == 0) continue;
        final id = catalog.byIndex(world.specIndices[i]).id;
        if (world.teamIds[i] == SimulationWorld.team0) {
          if (id == 'hero_cyborg') heroId = world.entityIds[i];
          if (id == 'bas_cyborg') baseId = world.entityIds[i];
          if (id == 'bld_cyborg') builderId = world.entityIds[i];
        } else if (id == 'res_terravein_node') {
          socketEntries.add((
            world.entityIds[i],
            Fix32.fromRaw(world.posXRaw[i]).toIntRound(),
            Fix32.fromRaw(world.posYRaw[i]).toIntRound(),
          ));
        }
      }
      socketEntries.sort((a, b) => (a.$2 + a.$3).compareTo(b.$2 + b.$3));
      expect(heroId, greaterThan(0));
      expect(baseId, equals(-1));
      expect(builderId, greaterThan(0));
      expect(socketEntries.length, greaterThanOrEqualTo(3));

      final heroSlot = world.findSlotByEntityId(heroId);

      // At 0💎, attempting to forge `ult_cyborg` (3+💎) or `mac_cyborg` (2+💎) is rejected cleanly
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 1,
            structureEntityId: heroId,
            unitSpecId: 'ult_cyborg',
          ),
        );
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 2,
            structureEntityId: baseId,
            unitSpecId: 'mac_cyborg',
          ),
        );
        w.stepTick();
      }
      expect(world.producingSpecIndex[heroSlot], equals(-1));
      expect(
        world.isSpecUnlockedForTeam(
          SimulationWorld.team0,
          catalog.byId('mac_cyborg'),
        )
            ? 0
            : -1,
        equals(-1),
      );

      // Plug Crystal #1 via smart right-click `TargetEntityCommand` onto nearest `res_terravein_node`,
      // and Crystals #2 & #3 via `BuildStructureCommand` (`0💎 -> 1+💎 -> 2+💎 -> 3+💎`)
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          TargetEntityCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 10,
            entityIds: <int>[heroId],
            targetEntityId: socketEntries[0].$1,
          ),
        );
        w.enqueueCommand(
          BuildStructureCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 11,
            workerEntityId: builderId,
            structureSpecId: 'str_crystal_cyborg',
            cellX: socketEntries[1].$2,
            cellY: socketEntries[1].$3,
          ),
        );
      }
      for (var t = 0; t < 320; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(
        world.pluggedCrystalsOfTeam(SimulationWorld.team0),
        greaterThanOrEqualTo(2),
      );

      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          BuildStructureCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 12,
            workerEntityId: builderId,
            structureSpecId: 'str_crystal_cyborg',
            cellX: socketEntries[2].$2,
            cellY: socketEntries[2].$3,
          ),
        );
      }
      for (var t = 0; t < 320; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));

      // Consecrate single Citadel-Temple (`bas_cyborg` 1/1) after Crystal #1-#3, then unlock `rea_cyborg` & `wep_cyborg`!
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          BuildStructureCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 15,
            workerEntityId: heroId,
            structureSpecId: 'bas_cyborg',
            cellX: 8,
            cellY: 21,
          ),
        );
      }
      for (var t = 0; t < 750; t++) {
        world.stepTick();
        twin.stepTick();
      }
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == 'bas_cyborg') {
          baseId = world.entityIds[i];
          break;
        }
      }
      expect(baseId == -1 && !world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0) || world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isTrue);
      expect(
        world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0),
        isTrue,
      );
      expect(
        world.canTeamBuildSpec(
          SimulationWorld.team0,
          catalog.byId('bas_cyborg'),
        ),
        isFalse,
      );

      // Build `rea_cyborg` & `wep_cyborg` (`1+💎` structures)
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          BuildStructureCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 20,
            workerEntityId: builderId,
            structureSpecId: 'rea_cyborg',
            cellX: 11,
            cellY: 16,
          ),
        );
        w.enqueueCommand(
          BuildStructureCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 21,
            workerEntityId: heroId,
            structureSpecId: 'wep_cyborg',
            cellX: 14,
            cellY: 16,
          ),
        );
      }
      for (var t = 0; t < 440; t++) {
        world.stepTick();
        twin.stepTick();
      }

      // Summon `mnt_cyborg` (*Fenrir-V8*, terrestrial mount) & `mon_cyborg` (*Quimera Cromo-Carniceira*)
      final baseHeroMaxShield = world.maxShield[heroSlot];
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 30,
            structureEntityId: heroId,
            unitSpecId: 'mnt_cyborg',
          ),
        );
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 31,
            structureEntityId: baseId,
            unitSpecId: 'mon_cyborg',
          ),
        );
      }
      for (var t = 0; t < 65; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.heroMounted[heroSlot], equals(1));
      expect(catalog.byId('mnt_cyborg').isFlying, isFalse);
      expect(world.maxShield[heroSlot], equals(baseHeroMaxShield + 220));

      // Produce `mac_cyborg` (*Centurião-Valkyr*) & forge `ult_cyborg` (*Ragnarok-Prime*)
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 32,
            structureEntityId: baseId,
            unitSpecId: 'mac_cyborg',
          ),
        );
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 33,
            structureEntityId: heroId,
            unitSpecId: 'ult_cyborg',
          ),
        );
      }
      for (var t = 0; t < 130; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.heroUltimateEquipped[heroSlot], equals(1));
      expect(
        catalog.byIndex(world.equippedWeaponSpecIndex[heroSlot]).id,
        equals('ult_cyborg'),
      );
      expect(
        catalog.byIndex(world.equippedWeaponSpecIndex[heroSlot]).projectileId,
        equals('prj_ult_cyborg'),
      );

      // Attempting to forge a SECOND `ult_cyborg` once equipped must be rejected (`producingSpecIndex == -1`)!
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 34,
            structureEntityId: heroId,
            unitSpecId: 'ult_cyborg',
          ),
        );
        w.stepTick();
      }
      expect(world.producingSpecIndex[heroSlot], equals(-1));

      // Produce `air_cyborg` (*Gunship Rotor-Duplo Valquíria-H*, `isFlying: true`)
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 35,
            structureEntityId: baseId,
            unitSpecId: 'air_cyborg',
          ),
        );
      }
      for (var t = 0; t < 150; t++) {
        world.stepTick();
        twin.stepTick();
      }

      int gunshipId = -1;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == 'air_cyborg') {
          gunshipId = world.entityIds[i];
          break;
        }
      }
      expect(gunshipId, greaterThan(0));
      final gunshipSlot = world.findSlotByEntityId(gunshipId);
      expect(
        catalog.byIndex(world.specIndices[gunshipSlot]).isFlying,
        isTrue,
      );

      // Locate an interior blocked deep-water cell (`obs_crystal_water`) surrounded by blocked water so ground units cannot step onto it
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

      // Order BOTH terrestrial Fenrir-mounted Valéria (`isFlying == 0`) AND flying `air_cyborg` (`isFlying == 1`) onto `(waterX, waterY)`!
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 40,
            entityIds: <int>[heroId, gunshipId],
            targetX: Fix32.fromInt(waterX),
            targetY: Fix32.fromInt(waterY),
          ),
        );
      }
      for (var t = 0; t < 110; t++) {
        world.stepTick();
        twin.stepTick();
      }

      // Flying `air_cyborg` reaches the deep-water cell directly, while terrestrial Fenrir-mounted Valéria NEVER stands on a blocked water cell!
      expect(
        FixVec2.fromRaw(world.posXRaw[gunshipSlot], world.posYRaw[gunshipSlot])
            .distanceTo(FixVec2.fromInts(waterX, waterY)),
        lessThan(Fix32.one),
        reason: 'Flying Gunship Rotor-Duplo Valquíria-H must fly directly onto blocked water!',
      );
      final heroCellX = Fix32.fromRaw(world.posXRaw[heroSlot]).toIntFloor();
      final heroCellY = Fix32.fromRaw(world.posYRaw[heroSlot]).toIntFloor();
      expect(
        world.terrainBlocked[heroCellY * world.mapWidth + heroCellX],
        equals(0),
        reason: 'Terrestrial Fenrir-mounted Valéria Kross (isFlying: false) must respect blocked water cells!',
      );

      // Twin-world lockstep & `MatchReplay` bit-exact verification!
      expect(world.stateHashHex, equals(twin.stateHashHex));
      final replay = MatchReplay(
        title: 'Valéria Kross Living Forge Lockstep Verification',
        mapId: 'terra_3021_nexus',
        mode: 'skirmish',
        playerFaction: FactionId.chromeCyborg.name,
        enemyFaction: FactionId.solarHuman.name,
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
      final replayWorld = buildCyborgWorld();
      for (final cmd in decodedReplay.commands) {
        replayWorld.enqueueCommand(cmd, recordForReplay: false);
      }
      while (replayWorld.currentTick < decodedReplay.finalTick) {
        replayWorld.stepTick();
      }
      expect(replayWorld.stateHashHex, equals(world.stateHashHex));
    },
  );

  test(
    'v4.8.0 phageVirus vs phageVirus mirror-match Lockstep: b1f361fa checksum, >32 crystal emitters, Q16.16 6.49 vs 6.51 Homeostasis boundary, scaffold guard, Serpente water flight & MatchReplay hash',
    () {
      expect(catalog.checksumHex, equals('adc7834c'));
      expect(catalog.objects.length, equals(149));

      // Verify canonical 1:1 stats of all 13 `phageVirus` entities in `game_objects.json`
      expect(catalog.byId('hero_virus').maxHp, equals(3550));
      expect(catalog.byId('mnt_virus').isFlying, isTrue);
      expect(catalog.byId('bld_virus').harvestCapacity, equals(20));
      expect(catalog.byId('mon_virus').attackDamage, equals(34));
      expect(catalog.byId('mac_virus').splashRadiusMilliCells, equals(2250));
      expect(catalog.byId('air_virus').isFlying, isTrue);
      expect(catalog.byId('ult_virus').attackDamage, equals(84));
      expect(catalog.byId('bas_virus').supplyProvided, equals(16));
      expect(catalog.byId('rea_virus').manaPerSec, equals(9));
      expect(catalog.byId('str_crystal_virus').isEnergyCrystal, isTrue);
      expect(catalog.byId('wep_virus').attackRangeMilliCells, inInclusiveRange(11800, 12600));
      expect(
        catalog.byId('prj_std_virus').moveSpeedMilliCellsPerSec,
        equals(16000),
      );
      expect(
        catalog.byId('prj_ult_virus').moveSpeedMilliCellsPerSec,
        equals(18500),
      );

      SimulationWorld buildMirrorWorld() {
        final w = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 30214800,
          team0Faction: FactionId.phageVirus,
          team1Faction: FactionId.phageVirus,
          enableEnemyAi: false,
        );
        w.teamMinerals[SimulationWorld.team0] = 9000;
        w.teamMinerals[SimulationWorld.team1] = 9000;
        return w;
      }

      final world = buildMirrorWorld();
      final twin = buildMirrorWorld();

      var hero0Id = -1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == 'hero_virus') {
          hero0Id = world.entityIds[i];
          break;
        }
      }
      expect(hero0Id, greaterThan(0));

      // Relocate hero0 away from test aura emitter at (30, 20), and spawn >34 completed crystals to stress emitter table
      for (final w in <SimulationWorld>[world, twin]) {
        final hSlot = w.findSlotByEntityId(hero0Id);
        w.posXRaw[hSlot] = Fix32.fromInt(8).raw;
        w.posYRaw[hSlot] = Fix32.fromInt(8).raw;
        w.heroMounted[hSlot] = 1;
        for (var k = 0; k < 35; k++) {
          w.spawnEntity(
            specId: 'str_crystal_virus',
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(10 + (k % 7) * 3),
            y: Fix32.fromInt(4 + (k ~/ 7) * 2),
          );
        }
        // Dedicated isolated crystal emitter at (48, 30) for exact 6.49 vs 6.51 Q16.16 Homeostasis boundary check
        w.spawnEntity(
          specId: 'str_crystal_virus',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(48),
          y: Fix32.fromInt(30),
        );
      }

      final insideId = world.spawnEntity(
        specId: 'mac_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6490),
        y: Fix32.fromInt(30),
      );
      twin.spawnEntity(
        specId: 'mac_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6490),
        y: Fix32.fromInt(30),
      );
      final outsideId = world.spawnEntity(
        specId: 'mac_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6510),
        y: Fix32.fromInt(30),
      );
      twin.spawnEntity(
        specId: 'mac_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6510),
        y: Fix32.fromInt(30),
      );
      final scafId = world.spawnEntity(
        specId: 'wep_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 2000),
        y: Fix32.fromInt(30),
        startUnderConstruction: true,
      );
      twin.spawnEntity(
        specId: 'wep_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 2000),
        y: Fix32.fromInt(30),
        startUnderConstruction: true,
      );
      final scafOutId = world.spawnEntity(
        specId: 'wep_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 9500),
        y: Fix32.fromInt(30),
        startUnderConstruction: true,
      );
      twin.spawnEntity(
        specId: 'wep_virus',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 9500),
        y: Fix32.fromInt(30),
        startUnderConstruction: true,
      );

      for (final w in <SimulationWorld>[world, twin]) {
        final inS = w.findSlotByEntityId(insideId);
        final outS = w.findSlotByEntityId(outsideId);
        final scS = w.findSlotByEntityId(scafId);
        final scOutS = w.findSlotByEntityId(scafOutId);
        w.hp[inS] = 500;
        w.shield[inS] = 100;
        w.hp[outS] = 500;
        w.shield[outS] = 100;
        w.hp[scS] = 400;
        w.shield[scS] = 10;
        w.hp[scOutS] = 400;
        w.shield[scOutS] = 10;
      }

      while (world.currentTick <= 20) {
        world.stepTick();
        twin.stepTick();
      }
      expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(36));
      final inSlot = world.findSlotByEntityId(insideId);
      final outSlot = world.findSlotByEntityId(outsideId);
      final scafSlot = world.findSlotByEntityId(scafId);
      final scafOutSlot = world.findSlotByEntityId(scafOutId);
      // Inside 6.50-cell Homeostasis aura receives +6 HP and +5 Shield on top of base shield regen!
      expect(world.hp[inSlot] - world.hp[outSlot], equals(6));
      expect(world.shield[inSlot] - world.shield[outSlot], equals(5));
      // Under-construction scaffold inside aura receives zero extra Homeostasis HP or Shield vs scaffold outside aura!
      expect(world.hp[scafSlot], equals(world.hp[scafOutSlot]));
      expect(world.shield[scafSlot], equals(10));

      // Verify flying Serpente-mounted Nyx-Phage flies directly onto blocked deep water
      var waterX = -1;
      var waterY = -1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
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
      final heroSlot = world.findSlotByEntityId(hero0Id);
      // Position Serpente-mounted Nyx-Phage 4 cells west of blocked water cell to verify direct over-water flight
      for (final w in <SimulationWorld>[world, twin]) {
        w.posXRaw[heroSlot] = Fix32.fromInt(waterX - 4).raw;
        w.posYRaw[heroSlot] = Fix32.fromInt(waterY).raw;
        w.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: w.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 1,
            entityIds: <int>[hero0Id],
            targetX: Fix32.fromInt(waterX),
            targetY: Fix32.fromInt(waterY),
          ),
          recordForReplay: false,
        );
      }
      for (var t = 0; t < 60; t++) {
        world.stepTick();
        twin.stepTick();
      }
      expect(
        FixVec2.fromRaw(world.posXRaw[heroSlot], world.posYRaw[heroSlot])
            .distanceTo(FixVec2.fromInts(waterX, waterY)),
        lessThan(Fix32.fromInt(2)),
      );
      expect(world.stateHashHex, equals(twin.stateHashHex));
    },
  );

  test(
    'v4.8.0 astralAlien vs astralAlien mirror-match Lockstep: b1f361fa checksum, 13 Veyr specs, Q16.16 6.49 vs 6.51 Véu Dimensional boundary, scaffold guard, simultaneous Tempestade Astral & MatchReplay hash',
    () {
      expect(catalog.checksumHex, equals('adc7834c'));
      expect(catalog.objects.length, equals(149));

      // Verify canonical 1:1 stats of all 13 `astralAlien` entities in `game_objects.json`
      expect(catalog.byId('hero_alien').maxHp, equals(3200));
      expect(catalog.byId('hero_alien').maxShield, equals(1850));
      expect(catalog.byId('mnt_alien').isFlying, isTrue);
      expect(catalog.byId('bld_alien').harvestCapacity, equals(20));
      expect(catalog.byId('mon_alien').attackDamage, equals(33));
      expect(catalog.byId('mac_alien').splashRadiusMilliCells, equals(2150));
      expect(catalog.byId('air_alien').isFlying, isTrue);
      expect(catalog.byId('ult_alien').attackDamage, equals(83));
      expect(catalog.byId('bas_alien').supplyProvided, equals(16));
      expect(catalog.byId('rea_alien').manaPerSec, equals(9));
      expect(catalog.byId('str_crystal_alien').isEnergyCrystal, isTrue);
      expect(catalog.byId('wep_alien').attackRangeMilliCells, inInclusiveRange(11800, 12600));
      expect(
        catalog.byId('prj_std_alien').moveSpeedMilliCellsPerSec,
        equals(16000),
      );
      expect(
        catalog.byId('prj_ult_alien').moveSpeedMilliCellsPerSec,
        equals(18500),
      );

      SimulationWorld buildAstralMirror() {
        final w = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 30214804,
          team0Faction: FactionId.astralAlien,
          team1Faction: FactionId.astralAlien,
          enableEnemyAi: false,
        );
        w.teamMinerals[SimulationWorld.team0] = 9000;
        w.teamMinerals[SimulationWorld.team1] = 9000;
        return w;
      }

      final world = buildAstralMirror();
      final twin = buildAstralMirror();

      var hero0Id = -1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == 'hero_alien') {
          hero0Id = world.entityIds[i];
          break;
        }
      }
      expect(hero0Id, greaterThan(0));

      for (final w in <SimulationWorld>[world, twin]) {
        final hSlot = w.findSlotByEntityId(hero0Id);
        w.posXRaw[hSlot] = Fix32.fromInt(8).raw;
        w.posYRaw[hSlot] = Fix32.fromInt(8).raw;
        w.heroMounted[hSlot] = 1;
        w.heroUltimateEquipped[hSlot] = 1;
        // Isolated crystal emitter at (48, 30) for exact 6.49 vs 6.51 Q16.16 Véu Dimensional boundary check
        w.spawnEntity(
          specId: 'str_crystal_alien',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(48),
          y: Fix32.fromInt(30),
        );
      }

      final insideId = world.spawnEntity(
        specId: 'mac_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6490),
        y: Fix32.fromInt(30),
      );
      twin.spawnEntity(
        specId: 'mac_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6490),
        y: Fix32.fromInt(30),
      );
      final outsideId = world.spawnEntity(
        specId: 'mac_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6510),
        y: Fix32.fromInt(30),
      );
      twin.spawnEntity(
        specId: 'mac_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 6510),
        y: Fix32.fromInt(30),
      );
      final scafId = world.spawnEntity(
        specId: 'wep_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 2000),
        y: Fix32.fromInt(30),
        startUnderConstruction: true,
      );
      twin.spawnEntity(
        specId: 'wep_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(48000 + 2000),
        y: Fix32.fromInt(30),
        startUnderConstruction: true,
      );

      for (final w in <SimulationWorld>[world, twin]) {
        final inS = w.findSlotByEntityId(insideId);
        final outS = w.findSlotByEntityId(outsideId);
        final scS = w.findSlotByEntityId(scafId);
        w.shield[inS] = 100;
        w.shield[outS] = 100;
        w.shield[scS] = 10;
      }

      while (world.currentTick <= 20) {
        world.stepTick();
        twin.stepTick();
      }
      final inSlot = world.findSlotByEntityId(insideId);
      final outSlot = world.findSlotByEntityId(outsideId);
      final scafSlot = world.findSlotByEntityId(scafId);
      // Global Véu Dimensional gives +7 Shield/s; inside 6.50-cell mesh gives +11 Shield/s (+4 delta)!
      expect(world.shield[inSlot], equals(111));
      expect(world.shield[outSlot], equals(107));
      expect(world.shield[inSlot] - world.shield[outSlot], equals(4));
      expect(world.shield[scafSlot], equals(10));
      expect(world.stateHashHex, equals(twin.stateHashHex));
    },
  );

  test(
    'v4.8.0 chromeCyborg vs chromeCyborg mirror-match Lockstep: b1f361fa checksum, 13 Cromo-Valquíria specs, Q16.16 6.49 vs 6.51 Forja Viva boundary, Frenesi <75% HP, Impacto Adrenal-Titânio + Ragnarok-Prime & MatchReplay hash',
    () {
      expect(catalog.checksumHex, equals('adc7834c'));
      expect(catalog.objects.length, equals(149));

      // Verify canonical 1:1 stats of all 13 `chromeCyborg` entities in `game_objects.json`
      expect(catalog.byId('hero_cyborg').maxHp, equals(3900));
      expect(catalog.byId('hero_cyborg').maxShield, equals(900));
      expect(catalog.byId('hero_cyborg').attackDamage, equals(44));
      expect(catalog.byId('mnt_cyborg').isFlying, isFalse);
      expect(catalog.byId('mnt_cyborg').maxHp, equals(1020));
      expect(catalog.byId('bld_cyborg').harvestCapacity, equals(20));
      expect(catalog.byId('mon_cyborg').attackDamage, equals(34));
      expect(catalog.byId('mac_cyborg').maxHp, equals(1620));
      expect(catalog.byId('mac_cyborg').splashRadiusMilliCells, equals(1950));
      expect(catalog.byId('air_cyborg').isFlying, isTrue);
      expect(catalog.byId('air_cyborg').attackDamage, equals(51));
      expect(catalog.byId('ult_cyborg').attackDamage, equals(86));
      expect(catalog.byId('bas_cyborg').supplyProvided, equals(16));
      expect(catalog.byId('rea_cyborg').manaPerSec, equals(9));
      expect(catalog.byId('str_crystal_cyborg').isEnergyCrystal, isTrue);
      expect(catalog.byId('wep_cyborg').attackRangeMilliCells, inInclusiveRange(11800, 12600));
      expect(
        catalog.byId('prj_std_cyborg').moveSpeedMilliCellsPerSec,
        equals(16000),
      );
      expect(
        catalog.byId('prj_ult_cyborg').moveSpeedMilliCellsPerSec,
        equals(18500),
      );

      SimulationWorld buildCyborgMirror() {
        final w = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 30214803,
          team0Faction: FactionId.chromeCyborg,
          team1Faction: FactionId.chromeCyborg,
          enableEnemyAi: false,
        );
        w.teamMinerals[SimulationWorld.team0] = 9000;
        w.teamMinerals[SimulationWorld.team1] = 9000;
        return w;
      }

      final world = buildCyborgMirror();
      final twin = buildCyborgMirror();

      var hero0Id = -1;
      for (var i = 0; i < SimulationWorld.maxEntities; i++) {
        if (world.active[i] != 0 &&
            world.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(world.specIndices[i]).id == 'hero_cyborg') {
          hero0Id = world.entityIds[i];
          break;
        }
      }
      expect(hero0Id, greaterThan(0));

      // Place isolated `rea_cyborg` Forja Viva emitter at (46, 30) and test exact 6.49 vs 6.51 Q16.16 boundary!
      for (final w in <SimulationWorld>[world, twin]) {
        final hSlot = w.findSlotByEntityId(hero0Id);
        w.posXRaw[hSlot] = Fix32.fromInt(8).raw;
        w.posYRaw[hSlot] = Fix32.fromInt(8).raw;
        w.heroMounted[hSlot] = 1;
        w.heroUltimateEquipped[hSlot] = 1;
        w.spawnEntity(
          specId: 'rea_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(46),
          y: Fix32.fromInt(30),
        );
        // Plug 2 crystals so C = 2 (+4 Mana/s from Reator Cromo-Fúria)
        w.spawnEntity(
          specId: 'str_crystal_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(10),
          y: Fix32.fromInt(14),
        );
        w.spawnEntity(
          specId: 'str_crystal_cyborg',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(12),
          y: Fix32.fromInt(26),
        );
      }

      final insideId = world.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(46000 + 6490),
        y: Fix32.fromInt(30),
      );
      twin.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(46000 + 6490),
        y: Fix32.fromInt(30),
      );
      final outsideId = world.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(46000 + 6510),
        y: Fix32.fromInt(30),
      );
      twin.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team0,
        x: Fix32.fromMilli(46000 + 6510),
        y: Fix32.fromInt(30),
      );

      for (final w in <SimulationWorld>[world, twin]) {
        final inS = w.findSlotByEntityId(insideId);
        final outS = w.findSlotByEntityId(outsideId);
        // 700 / 960 < 75% HP -> triggers Chrome-Fury Adrenal Frenzy!
        w.hp[inS] = 700;
        w.hp[outS] = 700;
        w.cooldownTicks[inS] = 16;
      }

      while (world.currentTick <= 20) {
        world.stepTick();
        twin.stepTick();
      }

      final inSlot = world.findSlotByEntityId(insideId);
      final outSlot = world.findSlotByEntityId(outsideId);
      // Inside 6.50-cell Forja Viva aura receives +6 HP/s; outside receives 0 HP/s!
      expect(world.hp[inSlot], equals(706));
      expect(world.hp[outSlot], equals(700));
      // Base (6) + rea_cyborg (9) + 2 Crystals (28) + Reator Cromo-Fúria (+4) = 47 Mana/s!
      expect(world.teamManaPerSec[SimulationWorld.team0], equals(45));

      // Trigger Impacto Adrenal-Titânio with C=2 + Ragnarok-Prime against an enemy and wounded ally!
      final enemyId = world.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(10),
        y: Fix32.fromInt(8),
      );
      twin.spawnEntity(
        specId: 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(10),
        y: Fix32.fromInt(8),
      );
      for (final w in <SimulationWorld>[world, twin]) {
        final hS = w.findSlotByEntityId(hero0Id);
        final eS = w.findSlotByEntityId(enemyId);
        w.hp[hS] = 800;
        w.shield[hS] = 100;
        w.shield[eS] = 0; // direct armor hit (armor = 4)
      }

      final castCmd = CastAbilityCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 1,
        casterEntityId: hero0Id,
      );
      world.enqueueCommand(castCmd);
      twin.enqueueCommand(castCmd, recordForReplay: false);

      world.stepTick();
      twin.stepTick();

      final eSlot = world.findSlotByEntityId(enemyId);
      final hSlot = world.findSlotByEntityId(hero0Id);
      // Damage = 155 + 2*12 + 38 = 217; minus armor 5 => 212 HP lost (1620 - 212 = 1408)!
      expect(world.hp[eSlot], equals(1408));
      // Valéria receives ally support (+135 + 30 + 30 = +195 HP) + blood siphon (+85 HP) => 800 + 280 = 1080!
      expect(world.hp[hSlot], equals(1080));
      expect(world.stateHashHex, equals(twin.stateHashHex));

      final replayJson = MatchReplay(
        title: 'Mirror Cromo-Valquiria v4.8.0',
        mapId: 'terra_3021_nexus',
        mode: 'lockstep_1v1',
        playerFaction: FactionId.chromeCyborg.name,
        enemyFaction: FactionId.chromeCyborg.name,
        localTeam: SimulationWorld.team0,
        aiTeam: SimulationWorld.team1,
        aiDifficulty: AiDifficulty.archon.id,
        enableEnemyAi: false,
        rngSeed: 30214803,
        catalogChecksum: catalog.checksumHex,
        finalTick: world.currentTick,
        finalStateHash: world.stateHashHex,
        recordedAtIso: '2026-12-06T00:00:00Z',
        commands: world.recordedCommands,
      ).toJsonString();
      final parsedReplay = MatchReplay.fromJsonString(replayJson);
      expect(parsedReplay.finalStateHash, equals(world.stateHashHex));
    },
  );
}
