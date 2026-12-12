import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonText = File('../../assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonText);
  });

  test('v5.7.0 Catalog defines 6 unique Sovereign Defensive Walls (wal_*) buildable by all Builders & Sovereigns', () {
    expect(catalog.schemaVersion, '7.1.0');
    expect(catalog.objects.length, 149);
    expect(catalog.checksumHex, '748feb0c');

    for (final f in catalog.playableFactions) {
      expect(f.wallSpecId, startsWith('wal_'));
      final wall = catalog.byId(f.wallSpecId);
      expect(wall.isStructure, isTrue);
      expect(wall.isDefensiveWall, isTrue);
      expect(wall.requiredCrystals, 0);
      expect(wall.maxHp, greaterThanOrEqualTo(460));
      expect(wall.manaCost, inInclusiveRange(30, 50));
      expect(f.allBuildableStructureIds, contains(wall.id));
      expect(catalog.byId(f.builderSpecId).buildsIds, contains(wall.id));
      expect(catalog.byId(f.heroSpecId).buildsIds, contains(wall.id));
    }
  });

  test('AiDifficulty exposes creative labels prefixed with explicit difficulty tier and ultra-gentle Fácil mode', () {
    expect(AiDifficulty.pacifistSandbox.tierTag, 'FÁCIL');
    expect(AiDifficulty.pacifistSandbox.label, startsWith('Fácil — '));
    expect(AiDifficulty.pacifistSandbox.isPacifist, isTrue);
    expect(AiDifficulty.pacifistSandbox.maxDesiredCrystals, lessThanOrEqualTo(1));

    expect(AiDifficulty.recruit.tierTag, 'NORMAL');
    expect(AiDifficulty.recruit.label, startsWith('Normal — '));
    expect(AiDifficulty.veteran.tierTag, 'DIFÍCIL');
    expect(AiDifficulty.veteran.label, startsWith('Difícil — '));
    expect(AiDifficulty.archon.tierTag, 'EXTREMO');
    expect(AiDifficulty.archon.label, startsWith('Extremo — '));
  });

  test('Unstarted Crystal/Structure blueprints are 100% invisible & invulnerable to enemies until Builder/Sovereign arrives', () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 57001,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.chromeCyborg,
      enableEnemyAi: false,
    );

    // Place an unstarted Crystal blueprint far from Team 0's builder at an open socket
    final crystalId = world.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(90),
      y: Fix32.fromInt(168),
      startUnderConstruction: true,
    );
    final cSlot = world.findSlotByEntityId(crystalId);
    expect(cSlot, greaterThanOrEqualTo(0));
    expect(world.isUnstartedBlueprint(cSlot), isTrue);
    expect(world.constructionStarted[cSlot], 0);
    // Invisible to Team 1 even when Team 1 unit stands right on top of it!
    final enemyId = world.spawnEntity(
      specId: 'mac_cyborg',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(91),
      y: Fix32.fromInt(168),
    );
    final eSlot = world.findSlotByEntityId(enemyId);
    world.stepTick();
    expect(world.isSlotVisibleToTeam(cSlot, SimulationWorld.team1), isFalse);
    expect(world.isSlotVisibleToTeam(cSlot, SimulationWorld.team0), isTrue);

    final initialHp = world.hp[cSlot];
    // Explicitly order enemy to attack the unstarted blueprint AND step 80 ticks
    world.enqueueCommand(
      TargetEntityCommand(
        scheduledTick: world.currentTick + 1,
        teamId: SimulationWorld.team1,
        sequence: 1,
        entityIds: <int>[enemyId],
        targetEntityId: crystalId,
      ),
    );
    for (var t = 0; t < 80; t++) {
      world.stepTick();
    }
    expect(world.active[cSlot], 1);
    expect(world.hp[cSlot], initialHp);
    expect(world.constructionStarted[cSlot], 0);
    expect(world.targetEntityIds[eSlot], isNot(crystalId));
  });

  test('Abandoned started construction decays HP smoothly until complete dissolution, and resumes if Builder/Sovereign returns', () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 57002,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.axiomMachine,
      enableEnemyAi: false,
    );

    final wallId = world.spawnEntity(
      specId: 'wal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(80),
      y: Fix32.fromInt(140),
      startUnderConstruction: true,
    );
    final wSlot = world.findSlotByEntityId(wallId);
    final bldId = world.spawnEntity(
      specId: 'bld_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(81),
      y: Fix32.fromInt(140),
    );

    // Let Builder start construction for 15 ticks (materializes foundation)
    for (var t = 0; t < 15; t++) {
      world.stepTick();
    }
    expect(world.constructionStarted[wSlot], 1);
    expect(world.underConstruction[wSlot], 1);
    final peakHp = world.hp[wSlot];
    expect(peakHp, greaterThan((world.maxHp[wSlot] * 15) ~/ 100));

    // Order Builder far away -> wall is abandoned!
    world.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: world.currentTick + 1,
        teamId: SimulationWorld.team0,
        sequence: 2,
        entityIds: <int>[bldId],
        targetX: Fix32.fromInt(100),
        targetY: Fix32.fromInt(140),
      ),
    );

    // Step 120 ticks -> HP must clearly decay downward
    for (var t = 0; t < 120; t++) {
      world.stepTick();
    }
    expect(world.active[wSlot], 1);
    expect(world.hp[wSlot], lessThan(peakHp));

    // Continue abandoning until it completely dissolves (active == 0)
    for (var t = 0; t < 300; t++) {
      world.stepTick();
      if (world.active[wSlot] == 0) break;
    }
    expect(world.active[wSlot], 0);
  });

  test('Cooperative Multi-Builder & Sovereign construction accelerates completion deterministically with bit-exact stateHashHex', () {
    int runBuildTicks(int builderCount) {
      final w = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 57003,
        team0Faction: FactionId.axiomMachine,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      );
      final structId = w.spawnEntity(
        specId: 'rea_axiom',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(110),
        y: Fix32.fromInt(168),
        startUnderConstruction: true,
      );
      final sSlot = w.findSlotByEntityId(structId);
      final offsets = <(int, int)>[(111, 168), (109, 168), (110, 169)];
      for (var k = 0; k < builderCount; k++) {
        w.spawnEntity(
          specId: k == 2 ? 'hero_axiom' : 'bld_axiom',
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(offsets[k].$1),
          y: Fix32.fromInt(offsets[k].$2),
        );
      }
      var ticks = 0;
      while (w.underConstruction[sSlot] != 0 && ticks < 400) {
        w.stepTick();
        ticks++;
      }
      expect(w.underConstruction[sSlot], 0);
      return ticks;
    }

    final t1 = runBuildTicks(1);
    final t2 = runBuildTicks(2);
    final t3 = runBuildTicks(3);
    expect(t2, lessThan(t1));
    expect(t3, lessThan(t2));

    // Twin lockstep determinism check
    final a = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 57009,
      team0Faction: FactionId.gaiaMonster,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: true,
      aiDifficulty: AiDifficulty.pacifistSandbox,
    );
    final b = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 57009,
      team0Faction: FactionId.gaiaMonster,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: true,
      aiDifficulty: AiDifficulty.pacifistSandbox,
    );
    for (var i = 0; i < 120; i++) {
      a.stepTick();
      b.stepTick();
    }
    expect(a.stateHashHex, equals(b.stateHashHex));
  });
}
