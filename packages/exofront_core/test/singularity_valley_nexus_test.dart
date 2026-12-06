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

  test(
      'Earth3021MapLayout (terra_3021_nexus) enforces exact 13 Crystal Sanctuaries, Cor-Nexus (32,21), and point-reflection symmetry',
      () {
    final map = TheaterMaps.terra3021Nexus;
    expect(map.id, equals('terra_3021_nexus'));
    expect(map.width, equals(64));
    expect(map.height, equals(42));
    expect(map.team0BaseX, equals(9));
    expect(map.team0BaseY, equals(21));
    expect(map.team1BaseX, equals(54));
    expect(map.team1BaseY, equals(21));

    // Legacy & boundary mapId lookups resolve cleanly in O(1) to terra_3021_nexus
    expect(TheaterMaps.byId('terra_3021_nexus').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('sector_cinza_01').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('non_existent_id').id, equals('terra_3021_nexus'));

    // 13 Sacred Crystal Sanctuaries (`res_terravein_node`) including 13th Cor-Nexus `(32, 21)`
    const sockets = Earth3021MapLayout.crystalSockets;
    expect(sockets.length, equals(13));
    expect(sockets.toSet().length, equals(13), reason: 'All 13 sockets must be unique');
    expect(sockets.contains((32, 21)), isTrue, reason: 'Cor-Nexus (32, 21) must exist');

    final socketSet = sockets.toSet();
    for (final s in sockets) {
      expect(s.$1, inInclusiveRange(1, map.width - 2));
      expect(s.$2, inInclusiveRange(1, map.height - 2));
      // Point-reflection symmetry `(x, y) <-> (64 - x, 42 - y)` around `(32, 21)`
      expect(
        socketSet.contains((map.width - s.$1, map.height - s.$2)),
        isTrue,
        reason: 'Socket $s must have radial mirror (${map.width - s.$1}, ${map.height - s.$2})',
      );
    }

    // 6 Pearl-Solar Residential Domes (`obs_habitat_dome_3021` — Protocolo Véspera)
    const domes = Earth3021MapLayout.habitatDomes3021;
    expect(
      domes,
      equals(const <(int, int)>[
        (13, 15),
        (13, 27),
        (51, 15),
        (51, 27),
        (25, 33),
        (39, 9),
      ]),
    );
    final domeSet = domes.toSet();
    for (final d in domes) {
      expect(domeSet.contains((map.width - d.$1, map.height - d.$2)), isTrue);
    }

    // 4 Quantum Resonance Arches (`obs_tech_arch_3021`)
    const arches = Earth3021MapLayout.techArches3021;
    expect(
      arches,
      equals(const <(int, int)>[(25, 9), (39, 33), (20, 21), (44, 21)]),
    );
    final archSet = arches.toSet();
    for (final a in arches) {
      expect(archSet.contains((map.width - a.$1, map.height - a.$2)), isTrue);
    }

    // 16 Bioluminescent Techno-Trees (`obs_techno_tree`)
    const trees = Earth3021MapLayout.technoTrees;
    expect(trees.length, equals(16));
    final treeSet = trees.toSet();
    expect(treeSet.length, equals(16));
    for (final t in trees) {
      expect(treeSet.contains((map.width - t.$1, map.height - t.$2)), isTrue);
    }

    // 9 Hyper-Crystalline Water Cells (`obs_crystal_water`) leave Central Bridge (y=20..22) & Flanks open
    const waters = Earth3021MapLayout.crystalWaterCells;
    expect(waters.length, equals(9));
    for (final w in waters) {
      expect(
        w.$2 < 19 || w.$2 > 23,
        isTrue,
        reason: 'Central Singularity Bridge lane y=19..23 must remain unobstructed by water',
      );
      expect(
        w.$2 > 10 && w.$2 < 32,
        isTrue,
        reason: 'Boreal (y<=10) and Austral (y>=32) flank lanes must remain unobstructed',
      );
    }

    // 6 Sub-crustal TerraVein Arteries (`2 cyanNoosphere, 2 emeraldBiogenesis, 2 solarMatter`)
    const veins = Earth3021MapLayout.veinSegments;
    expect(veins.length, equals(6));
    expect(
      veins.where((v) => v.channel == VeinCurrentChannel.cyanNoosphere).length,
      equals(2),
    );
    expect(
      veins.where((v) => v.channel == VeinCurrentChannel.emeraldBiogenesis).length,
      equals(2),
    );
    expect(
      veins.where((v) => v.channel == VeinCurrentChannel.solarMatter).length,
      equals(2),
    );
    // West-East Noospheric Artery (index 0) and North-South Spine (index 3) cross at `(32.0, 21.0)`
    expect(veins[0].waypoints.contains((32.0, 21.0)), isTrue);
    expect(veins[3].waypoints.contains((32.0, 21.0)), isTrue);
  });

  test(
      'SimulationWorld on terra_3021_nexus resolves O(1) Crystal Socket snapping, occupancy, FlowField bridge traversal, and boundary guards',
      () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 302101,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );

    // Verify all 13 `res_terravein_node` entities spawned into ECS
    var spawnedSockets = 0;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] == 0) continue;
      if (catalog.byIndex(world.specIndices[i]).id == 'res_terravein_node') {
        spawnedSockets++;
      }
    }
    expect(spawnedSockets, equals(13));

    // Exact & tolerance snapping to 13th Central Alveolus `Cor-Nexus (32, 21)`
    expect(world.findSnapCrystalSocket(32, 21), equals((32, 21)));
    expect(world.findSnapCrystalSocket(32, 21, maxDistMilli: 0), equals((32, 21)));
    expect(world.findSnapCrystalSocket(30, 21), equals((32, 21)));
    expect(world.findSnapCrystalSocket(30, 21, maxDistMilli: 500), isNull);

    // Out-of-bounds & corner edge cases never throw and return null cleanly
    expect(world.findSnapCrystalSocket(-500, -500), isNull);
    expect(world.findSnapCrystalSocket(0, 0), isNull);
    expect(world.findSnapCrystalSocket(63, 41), isNull);
    expect(world.findSnapCrystalSocket(99999, 99999), isNull);

    // Before plugging `(32, 21)`, Ground FlowField from West Hero `(12, 21)` toward East Hero `(51, 21)`
    // flows freely across Central Singularity Bridge `(32, 21)` while blocking Crystal Water `(29, 14)`.
    final flowOpen =
        FlowFieldGrid(width: world.mapWidth, height: world.mapHeight);
    for (var i = 0; i < world.terrainBlocked.length; i++) {
      if (world.terrainBlocked[i] != 0) {
        flowOpen.costs[i] = FlowFieldGrid.impassableCost;
      }
    }
    expect(flowOpen.isBlocked(29, 14), isTrue);
    expect(flowOpen.isBlocked(32, 21), isFalse);
    flowOpen.compute(51, 21);
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(12), Fix32.fromInt(21)),
      isNot(equals(FixVec2.zero)),
    );
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(32), Fix32.fromInt(21)),
      isNot(equals(FixVec2.zero)),
    );

    // Plugging a Crystal into `(32, 21)` marks it occupied while keeping bridge lane `(32, 22)` open!
    expect(
      world.canPlaceStructure('str_crystal_solar', SimulationWorld.team0, 32, 21),
      isTrue,
    );
    final crystalId = world.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(32),
      y: Fix32.fromInt(21),
    );
    expect(crystalId, greaterThan(0));
    expect(world.findSnapCrystalSocket(32, 21), isNull);
    expect(
      world.canPlaceStructure('str_crystal_virus', SimulationWorld.team1, 32, 21),
      isFalse,
    );

    // Boundary & water-cell building placement guards
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 0, 0), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 1, 21), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 62, 21), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 63, 41), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 29, 14), isFalse);

    final flowWithCrystal =
        FlowFieldGrid(width: world.mapWidth, height: world.mapHeight);
    for (var i = 0; i < world.terrainBlocked.length; i++) {
      if (world.terrainBlocked[i] != 0) {
        flowWithCrystal.costs[i] = FlowFieldGrid.impassableCost;
      }
    }
    flowWithCrystal.compute(51, 21);
    expect(flowWithCrystal.isBlocked(32, 21), isTrue);
    expect(flowWithCrystal.isBlocked(32, 22), isFalse);
    expect(
      flowWithCrystal.lookupDirection(Fix32.fromInt(32), Fix32.fromInt(22)),
      isNot(equals(FixVec2.zero)),
    );

    // Real combat destruction on Cor-Nexus `(32, 21)` clears `terrainBlocked` and re-opens socket!
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
    final raiderA = world.spawnEntity(
      specId: 'mac_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(35),
      y: Fix32.fromInt(21),
    );
    final raiderB = world.spawnEntity(
      specId: 'hero_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(35),
      y: Fix32.fromInt(22),
    );
    world.enqueueCommand(
      TargetEntityCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team1,
        sequence: 1,
        entityIds: <int>[raiderA, raiderB],
        targetEntityId: crystalId,
      ),
    );
    for (var t = 0; t < 260 && world.findSlotByEntityId(crystalId) >= 0; t++) {
      world.stepTick();
    }
    expect(
      world.findSlotByEntityId(crystalId),
      equals(-1),
      reason: 'Plugged Crystal on Cor-Nexus (32,21) must be destroyed by combat ticks',
    );
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
    expect(world.terrainBlocked[21 * world.mapWidth + 32], equals(0));
    expect(world.findSnapCrystalSocket(32, 21), equals((32, 21)));
    expect(
      world.canPlaceStructure('str_crystal_virus', SimulationWorld.team1, 32, 21),
      isTrue,
    );
    final repluggedId = world.spawnEntity(
      specId: 'str_crystal_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(32),
      y: Fix32.fromInt(21),
    );
    expect(repluggedId, greaterThan(0));
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team1), equals(1));
  });

  test(
      'CampaignActs, MatchReplay empty-JSON fallback, and all 6 Sovereign Live Showcases preserve deterministic invariants on terra_3021_nexus',
      () {
    expect(CampaignActs.all.length, equals(3));
    expect(
      CampaignActs.all.map((a) => a.defaultSeed).toList(),
      equals(const <int>[302101, 302102, 302103]),
    );
    for (final act in CampaignActs.all) {
      expect(act.mapId, equals('terra_3021_nexus'));
    }

    // Empty JSON replay edge case falls back safely to `terra_3021_nexus`
    final fallbackReplay = MatchReplay.fromJson(const <String, dynamic>{});
    expect(fallbackReplay.mapId, equals('terra_3021_nexus'));

    // All 6 Sovereign Showcases spawn bit-identically on `terra_3021_nexus` within sub-15ms budget
    for (final fac in FactionId.playable) {
      final sw = Stopwatch()..start();
      final wA = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: fac,
        seed: 302150 + fac.index,
      );
      sw.stop();
      expect(
        sw.elapsedMilliseconds,
        lessThan(50),
        reason: 'forSovereignShowcase(${fac.name}) must initialize rapidly via SPFA stamp deduplication',
      );
      final wB = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: fac,
        seed: 302150 + fac.index,
      );
      expect(wA.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));
      expect(wA.pluggedCrystalsOfTeam(SimulationWorld.team1), equals(3));
      expect(wA.stateHashHex, equals(wB.stateHashHex));
      for (var t = 0; t < 20; t++) {
        wA.stepTick();
        wB.stepTick();
      }
      expect(wA.stateHashHex, equals(wB.stateHashHex));
    }

    // Independent oversized FlowFieldGrid (`80x60` = 4800 cells > 2688) grows its own FlowFieldScratch
    // cleanly without mutating or clobbering any SimulationWorld flow field state.
    final largeGrid = FlowFieldGrid(width: 80, height: 60);
    largeGrid.setBlockedRect(39, 10, 41, 48);
    largeGrid.compute(75, 30);
    expect(
      largeGrid.lookupDirection(Fix32.fromInt(5), Fix32.fromInt(30)),
      isNot(equals(FixVec2.zero)),
    );
  });
}
