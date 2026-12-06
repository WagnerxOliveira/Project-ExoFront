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
      'Earth3021MapLayout (terra_3021_nexus) enforces 256x168 (43,008 cells = 16x), 25 Crystal Sanctuaries, Cor-Nexus (128,84), 3 Bridges & exact point-reflection symmetry',
      () {
    final map = TheaterMaps.terra3021Nexus;
    expect(map.id, equals('terra_3021_nexus'));
    expect(map.width, equals(256));
    expect(map.height, equals(168));
    expect(map.width * map.height, equals(43008));
    expect(map.team0BaseX, equals(32));
    expect(map.team0BaseY, equals(84));
    expect(map.team1BaseX, equals(224));
    expect(map.team1BaseY, equals(84));
    expect(map.team1BaseX - map.team0BaseX, equals(192));

    // Legacy & boundary mapId lookups resolve cleanly in O(1) to terra_3021_nexus
    expect(TheaterMaps.byId('terra_3021_nexus').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('sector_cinza_01').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('non_existent_id').id, equals('terra_3021_nexus'));

    // 25 Sacred Crystal Sanctuaries (`res_terravein_node`) including central Cor-Nexus `(128, 84)`
    const sockets = Earth3021MapLayout.crystalSockets;
    expect(sockets.length, equals(25));
    expect(sockets.toSet().length, equals(25), reason: 'All 25 sockets must be unique');
    expect(sockets.contains((128, 84)), isTrue, reason: 'Cor-Nexus (128, 84) must exist');

    final socketSet = sockets.toSet();
    for (final s in sockets) {
      expect(s.$1, inInclusiveRange(2, map.width - 3));
      expect(s.$2, inInclusiveRange(2, map.height - 3));
      // Point-reflection symmetry `(x, y) <-> (256 - x, 168 - y)` around `(128, 84)`
      expect(
        socketSet.contains((map.width - s.$1, map.height - s.$2)),
        isTrue,
        reason: 'Socket $s must have radial mirror (${map.width - s.$1}, ${map.height - s.$2})',
      );
    }

    // 12 Pearl-Solar Residential Domes (`obs_habitat_dome_3021` — Protocolo Véspera)
    const domes = Earth3021MapLayout.habitatDomes3021;
    expect(domes.length, equals(12));
    final domeSet = domes.toSet();
    expect(domeSet.length, equals(12));
    for (final d in domes) {
      expect(domeSet.contains((map.width - d.$1, map.height - d.$2)), isTrue);
    }

    // 6 Quantum Resonance Arches (`obs_tech_arch_3021`)
    const arches = Earth3021MapLayout.techArches3021;
    expect(arches.length, equals(6));
    final archSet = arches.toSet();
    expect(archSet.length, equals(6));
    for (final a in arches) {
      expect(archSet.contains((map.width - a.$1, map.height - a.$2)), isTrue);
    }

    // 28 Bioluminescent Techno-Trees (`obs_techno_tree`)
    const trees = Earth3021MapLayout.technoTrees;
    expect(trees.length, equals(28));
    final treeSet = trees.toSet();
    expect(treeSet.length, equals(28));
    for (final t in trees) {
      expect(treeSet.contains((map.width - t.$1, map.height - t.$2)), isTrue);
    }

    // 18 Hyper-Crystalline Water Cells (`obs_crystal_water`) are symmetric and leave ALL 3 bridges open!
    const waters = Earth3021MapLayout.crystalWaterCells;
    expect(waters.length, equals(18));
    final waterSet = waters.toSet();
    expect(waterSet.length, equals(18));
    for (final w in waters) {
      expect(
        waterSet.contains((map.width - w.$1, map.height - w.$2)),
        isTrue,
        reason: 'Water cell $w must be point-reflection symmetric',
      );
      expect(
        w.$2 < 76 || w.$2 > 92,
        isTrue,
        reason: 'Central Cor-Nexus Bridge lane y=76..92 must remain unobstructed',
      );
      expect(
        w.$2 < 30 || w.$2 > 42,
        isTrue,
        reason: 'Passarela Boreal (128, 36) lane y=30..42 must remain unobstructed',
      );
      expect(
        w.$2 < 126 || w.$2 > 138,
        isTrue,
        reason: 'Passarela Austral (128, 132) lane y=126..138 must remain unobstructed',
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
    // West-East Noospheric Artery (index 0) and North-South Spine (index 3) cross at `(128.0, 84.0)`
    expect(veins[0].waypoints.contains((128.0, 84.0)), isTrue);
    expect(veins[3].waypoints.contains((128.0, 84.0)), isTrue);
  });

  test(
      'SimulationWorld on 256x168 terra_3021_nexus resolves O(1) Crystal Socket snapping, occupancy, FlowField triple-bridge traversal, and boundary guards',
      () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 302101,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );

    // Verify all 25 `res_terravein_node` entities spawned into ECS
    var spawnedSockets = 0;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] == 0) continue;
      if (catalog.byIndex(world.specIndices[i]).id == 'res_terravein_node') {
        spawnedSockets++;
      }
    }
    expect(spawnedSockets, equals(25));

    // Exact & tolerance snapping to Central Alveolus `Cor-Nexus (128, 84)`
    expect(world.findSnapCrystalSocket(128, 84), equals((128, 84)));
    expect(world.findSnapCrystalSocket(128, 84, maxDistMilli: 0), equals((128, 84)));
    expect(world.findSnapCrystalSocket(126, 84), equals((128, 84)));
    expect(world.findSnapCrystalSocket(126, 84, maxDistMilli: 500), isNull);

    // Out-of-bounds & corner edge cases never throw and return null cleanly
    expect(world.findSnapCrystalSocket(-500, -500), isNull);
    expect(world.findSnapCrystalSocket(0, 0), isNull);
    expect(world.findSnapCrystalSocket(255, 167), isNull);
    expect(world.findSnapCrystalSocket(99999, 99999), isNull);

    // Ground FlowField from West `(35, 84)` toward East `(220, 84)` flows freely across Cor-Nexus `(128, 84)`
    // AND across Passarela Boreal `(128, 36)` and Passarela Austral `(128, 132)`, while blocking Crystal Water `(128, 54)`.
    final flowOpen =
        FlowFieldGrid(width: world.mapWidth, height: world.mapHeight);
    for (var i = 0; i < world.terrainBlocked.length; i++) {
      if (world.terrainBlocked[i] != 0) {
        flowOpen.costs[i] = FlowFieldGrid.impassableCost;
      }
    }
    expect(flowOpen.isBlocked(128, 54), isTrue);
    expect(flowOpen.isBlocked(128, 84), isFalse);
    expect(flowOpen.isBlocked(128, 36), isFalse);
    expect(flowOpen.isBlocked(128, 132), isFalse);
    flowOpen.compute(220, 84);
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(35), Fix32.fromInt(84)),
      isNot(equals(FixVec2.zero)),
    );
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(128), Fix32.fromInt(84)),
      isNot(equals(FixVec2.zero)),
    );
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(128), Fix32.fromInt(36)),
      isNot(equals(FixVec2.zero)),
    );
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(128), Fix32.fromInt(132)),
      isNot(equals(FixVec2.zero)),
    );

    // Plugging a Crystal into `(128, 84)` marks it occupied while keeping bridge lane `(128, 85)` open!
    expect(
      world.canPlaceStructure('str_crystal_solar', SimulationWorld.team0, 128, 84),
      isTrue,
    );
    final crystalId = world.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(128),
      y: Fix32.fromInt(84),
    );
    expect(crystalId, greaterThan(0));
    expect(world.findSnapCrystalSocket(128, 84), isNull);
    expect(
      world.canPlaceStructure('str_crystal_virus', SimulationWorld.team1, 128, 84),
      isFalse,
    );

    // Boundary & water-cell building placement guards
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 0, 0), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 1, 84), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 254, 84), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 255, 167), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 128, 54), isFalse);

    // Real combat destruction on Cor-Nexus `(128, 84)` clears `terrainBlocked` and re-opens socket!
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
    final raiderA = world.spawnEntity(
      specId: 'mac_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(131),
      y: Fix32.fromInt(84),
    );
    final raiderB = world.spawnEntity(
      specId: 'hero_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(131),
      y: Fix32.fromInt(85),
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
      reason: 'Plugged Crystal on Cor-Nexus (128,84) must be destroyed by combat ticks',
    );
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
    expect(world.terrainBlocked[84 * world.mapWidth + 128], equals(0));
    expect(world.findSnapCrystalSocket(128, 84), equals((128, 84)));
    expect(
      world.canPlaceStructure('str_crystal_virus', SimulationWorld.team1, 128, 84),
      isTrue,
    );
    final repluggedId = world.spawnEntity(
      specId: 'str_crystal_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(128),
      y: Fix32.fromInt(84),
    );
    expect(repluggedId, greaterThan(0));
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team1), equals(1));
  });

  test(
      'CampaignActs, MatchReplay empty-JSON fallback, and all 6 Sovereign Live Showcases preserve deterministic invariants on 256x168 terra_3021_nexus',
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

    // Warm-up JIT before timing showcase creation on 256x168
    SimulationWorld.forSovereignShowcase(
      catalog: catalog,
      sovereignFaction: FactionId.solarHuman,
      seed: 302149,
    );

    // All 6 Sovereign Showcases spawn bit-identically on `256x168 terra_3021_nexus` within sub-15ms budget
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
        lessThan(15),
        reason: 'forSovereignShowcase(${fac.name}) on 256x168 must stay < 15ms',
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

    // Independent oversized FlowFieldGrid (`80x60` = 4800 cells) grows its own FlowFieldScratch cleanly
    final largeGrid = FlowFieldGrid(width: 80, height: 60);
    largeGrid.setBlockedRect(39, 10, 41, 48);
    largeGrid.compute(75, 30);
    expect(
      largeGrid.lookupDirection(Fix32.fromInt(5), Fix32.fromInt(30)),
      isNot(equals(FixVec2.zero)),
    );
  });
}
