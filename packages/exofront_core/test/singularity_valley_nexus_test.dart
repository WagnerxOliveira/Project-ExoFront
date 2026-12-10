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
      'Earth3021MapLayout (terra_3021_nexus) enforces 512x336 (172,032 cells = 64x), 37 Crystal Sanctuaries, Cor-Nexus (256,168), 5 Bridges & exact point-reflection symmetry',
      () {
    final map = TheaterMaps.terra3021Nexus;
    expect(map.id, equals('terra_3021_nexus'));
    expect(map.width, equals(512));
    expect(map.height, equals(336));
    expect(map.width * map.height, equals(172032));
    expect(map.team0BaseX, equals(48));
    expect(map.team0BaseY, equals(168));
    expect(map.team1BaseX, equals(464));
    expect(map.team1BaseY, equals(168));
    expect(map.team1BaseX - map.team0BaseX, equals(416));

    // Legacy & boundary mapId lookups resolve cleanly in O(1) to terra_3021_nexus
    expect(TheaterMaps.byId('terra_3021_nexus').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('sector_cinza_01').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('').id, equals('terra_3021_nexus'));
    expect(TheaterMaps.byId('non_existent_id').id, equals('terra_3021_nexus'));

    // 37 Sacred Crystal Sanctuaries (`res_terravein_node`) including central Cor-Nexus `(256, 168)`
    const sockets = Earth3021MapLayout.crystalSockets;
    expect(sockets.length, equals(37));
    expect(sockets.toSet().length, equals(37), reason: 'All 37 sockets must be unique');
    expect(sockets.contains((256, 168)), isTrue, reason: 'Cor-Nexus (256, 168) must exist');

    final socketSet = sockets.toSet();
    for (final s in sockets) {
      expect(s.$1, inInclusiveRange(2, map.width - 3));
      expect(s.$2, inInclusiveRange(2, map.height - 3));
      // Point-reflection symmetry `(x, y) <-> (512 - x, 336 - y)` around `(256, 168)`
      expect(
        socketSet.contains((map.width - s.$1, map.height - s.$2)),
        isTrue,
        reason: 'Socket $s must have radial mirror (${map.width - s.$1}, ${map.height - s.$2})',
      );
    }

    // 24 Pearl-Solar Residential Domes (`obs_habitat_dome_3021` — Protocolo Véspera)
    const domes = Earth3021MapLayout.habitatDomes3021;
    expect(domes.length, equals(24));
    final domeSet = domes.toSet();
    expect(domeSet.length, equals(24));
    for (final d in domes) {
      expect(domeSet.contains((map.width - d.$1, map.height - d.$2)), isTrue);
    }

    // 12 Quantum Resonance Arches (`obs_tech_arch_3021`)
    const arches = Earth3021MapLayout.techArches3021;
    expect(arches.length, equals(12));
    final archSet = arches.toSet();
    expect(archSet.length, equals(12));
    for (final a in arches) {
      expect(archSet.contains((map.width - a.$1, map.height - a.$2)), isTrue);
    }

    // 84 Bioluminescent Techno-Trees (`obs_techno_tree`)
    const trees = Earth3021MapLayout.technoTrees;
    expect(trees.length, equals(84));
    final treeSet = trees.toSet();
    expect(treeSet.length, equals(84));
    for (final t in trees) {
      expect(treeSet.contains((map.width - t.$1, map.height - t.$2)), isTrue);
    }

    // 46 Hyper-Crystalline Water Cells (`obs_crystal_water`) are symmetric and leave ALL 5 bridges open!
    const waters = Earth3021MapLayout.crystalWaterCells;
    expect(waters.length, equals(46));
    final waterSet = waters.toSet();
    expect(waterSet.length, equals(46));
    for (final w in waters) {
      expect(
        waterSet.contains((map.width - w.$1, map.height - w.$2)),
        isTrue,
        reason: 'Water cell $w must be point-reflection symmetric',
      );
      for (final b in Earth3021MapLayout.hydroBridgeCenters) {
        if ((w.$1 - b.$1).abs() <= 14) {
          expect(
            (w.$2 - b.$2).abs() > 7,
            isTrue,
            reason: 'Bridge lane $b must remain unobstructed by water cell $w',
          );
        }
      }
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
    // West-East Noospheric Artery (index 0) and North-South Spine (index 3) cross at `(256.0, 168.0)`
    expect(veins[0].waypoints.contains((256.0, 168.0)), isTrue);
    expect(veins[3].waypoints.contains((256.0, 168.0)), isTrue);
  });

  test(
      'SimulationWorld on 512x336 terra_3021_nexus resolves O(1) Crystal Socket snapping, occupancy, FlowField 5-bridge traversal, and boundary guards',
      () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 302101,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );

    // Verify all 37 `res_terravein_node` entities spawned into ECS
    var spawnedSockets = 0;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] == 0) continue;
      if (catalog.byIndex(world.specIndices[i]).id == 'res_terravein_node') {
        spawnedSockets++;
      }
    }
    expect(spawnedSockets, equals(37));

    // Exact & tolerance snapping to Central Alveolus `Cor-Nexus (256, 168)`
    expect(world.findSnapCrystalSocket(256, 168), equals((256, 168)));
    expect(world.findSnapCrystalSocket(256, 168, maxDistMilli: 0), equals((256, 168)));
    expect(world.findSnapCrystalSocket(254, 168), equals((256, 168)));
    expect(world.findSnapCrystalSocket(254, 168, maxDistMilli: 500), isNull);

    // Out-of-bounds & corner edge cases never throw and return null cleanly
    expect(world.findSnapCrystalSocket(-500, -500), isNull);
    expect(world.findSnapCrystalSocket(0, 0), isNull);
    expect(world.findSnapCrystalSocket(511, 335), isNull);
    expect(world.findSnapCrystalSocket(99999, 99999), isNull);

    // Ground FlowField from West `(56, 168)` toward East `(456, 168)` flows freely across ALL 5 bridges
    // while blocking Crystal Water `(256, 124)`.
    final flowOpen =
        FlowFieldGrid(width: world.mapWidth, height: world.mapHeight);
    for (var i = 0; i < world.terrainBlocked.length; i++) {
      if (world.terrainBlocked[i] != 0) {
        flowOpen.costs[i] = FlowFieldGrid.impassableCost;
      }
    }
    expect(flowOpen.isBlocked(256, 124), isTrue);
    for (final b in Earth3021MapLayout.hydroBridgeCenters) {
      expect(flowOpen.isBlocked(b.$1, b.$2), isFalse);
    }
    flowOpen.compute(456, 168);
    expect(
      flowOpen.lookupDirection(Fix32.fromInt(56), Fix32.fromInt(168)),
      isNot(equals(FixVec2.zero)),
    );
    for (final b in Earth3021MapLayout.hydroBridgeCenters) {
      expect(
        flowOpen.lookupDirection(Fix32.fromInt(b.$1), Fix32.fromInt(b.$2)),
        isNot(equals(FixVec2.zero)),
      );
    }

    // Plugging a Crystal into `(256, 168)` marks it occupied while keeping bridge lane open!
    expect(
      world.canPlaceStructure('str_crystal_solar', SimulationWorld.team0, 256, 168),
      isTrue,
    );
    final crystalId = world.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(256),
      y: Fix32.fromInt(168),
    );
    expect(crystalId, greaterThan(0));
    expect(world.findSnapCrystalSocket(256, 168), isNull);
    expect(
      world.canPlaceStructure('str_crystal_virus', SimulationWorld.team1, 256, 168),
      isFalse,
    );

    // Boundary & water-cell building placement guards
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 0, 0), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 1, 168), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 510, 168), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 511, 335), isFalse);
    expect(world.canPlaceStructure('bas_solar', SimulationWorld.team0, 256, 124), isFalse);

    // Real combat destruction on Cor-Nexus `(256, 168)` clears `terrainBlocked` and re-opens socket!
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
    final raiderA = world.spawnEntity(
      specId: 'mac_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(259),
      y: Fix32.fromInt(168),
    );
    final raiderB = world.spawnEntity(
      specId: 'hero_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(259),
      y: Fix32.fromInt(169),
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
      reason: 'Plugged Crystal on Cor-Nexus (256,168) must be destroyed by combat ticks',
    );
    expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
    expect(world.terrainBlocked[168 * world.mapWidth + 256], equals(0));
    expect(world.findSnapCrystalSocket(256, 168), equals((256, 168)));
    expect(
      world.canPlaceStructure('str_crystal_virus', SimulationWorld.team1, 256, 168),
      isTrue,
    );
    final repluggedId = world.spawnEntity(
      specId: 'str_crystal_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(256),
      y: Fix32.fromInt(168),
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

    // All 6 Sovereign Showcases spawn bit-identically on `512x336 terra_3021_nexus` within sub-30ms CI budget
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
        lessThan(30),
        reason: 'forSovereignShowcase(${fac.name}) on 512x336 must stay < 30ms',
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
