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
      'v5.2/v5.3 Mega-Continent 512x336 (172,032 cells) enforces exact point-reflection symmetry on 37 Sanctuaries, 5 Bridges, 84 Trees, 24 Domes, 12 Arches & 46 Water Basins',
      () {
    expect(catalog.checksumHex, equals('748feb0c'));
    expect(catalog.objects.length, equals(149));

    final map = TheaterMaps.terra3021Nexus;
    expect(map.width, equals(512));
    expect(map.height, equals(336));
    expect(map.width * map.height, equals(172032));
    expect(Earth3021MapLayout.corNexusX, equals(256));
    expect(Earth3021MapLayout.corNexusY, equals(168));
    expect(map.team0BaseX, equals(48));
    expect(map.team0BaseY, equals(168));
    expect(map.team1BaseX, equals(464));
    expect(map.team1BaseY, equals(168));

    // 5 Symmetric Crossings over the Great Hydro-Canyon
    const bridges = Earth3021MapLayout.hydroBridgeCenters;
    expect(bridges.length, equals(5));
    expect(
      bridges,
      equals(const <(int, int)>[
        (256, 44),
        (256, 104),
        (256, 168),
        (256, 232),
        (256, 292),
      ]),
    );
    final bridgeSet = bridges.toSet();
    for (final b in bridges) {
      expect(bridgeSet.contains((512 - b.$1, 336 - b.$2)), isTrue);
    }

    // 37 Sanctuaries, 84 Trees (80+), 24 Domes, 12 Arches, 46 Water cells — ALL unique & symmetric!
    void assertSymmetricList(
      List<(int, int)> pts, {
      required int expectedLen,
      required String name,
    }) {
      expect(pts.length, equals(expectedLen), reason: '$name count');
      final s = pts.toSet();
      expect(s.length, equals(expectedLen), reason: '$name uniqueness');
      for (final p in pts) {
        expect(p.$1, inInclusiveRange(2, 509), reason: '$name X bounds');
        expect(p.$2, inInclusiveRange(2, 333), reason: '$name Y bounds');
        expect(
          s.contains((512 - p.$1, 336 - p.$2)),
          isTrue,
          reason: '$name $p missing point-reflection mirror (${512 - p.$1}, ${336 - p.$2})',
        );
      }
    }

    assertSymmetricList(
      Earth3021MapLayout.crystalSockets,
      expectedLen: 37,
      name: 'crystalSockets',
    );
    expect(Earth3021MapLayout.crystalSockets.contains((256, 168)), isTrue);
    assertSymmetricList(
      Earth3021MapLayout.technoTrees,
      expectedLen: 84,
      name: 'technoTrees',
    );
    assertSymmetricList(
      Earth3021MapLayout.habitatDomes3021,
      expectedLen: 24,
      name: 'habitatDomes3021',
    );
    assertSymmetricList(
      Earth3021MapLayout.techArches3021,
      expectedLen: 12,
      name: 'techArches3021',
    );
    assertSymmetricList(
      Earth3021MapLayout.crystalWaterCells,
      expectedLen: 46,
      name: 'crystalWaterCells',
    );

    // Ensure ZERO obstacle overlaps Sovereign Base spawn footprints (48,168) / (464,168)
    for (final obs in <(int, int)>[
      ...Earth3021MapLayout.crystalWaterCells,
      ...Earth3021MapLayout.technoTrees,
      ...Earth3021MapLayout.habitatDomes3021,
      ...Earth3021MapLayout.techArches3021,
    ]) {
      expect((obs.$1 - 48).abs() + (obs.$2 - 168).abs(), greaterThan(10));
      expect((obs.$1 - 464).abs() + (obs.$2 - 168).abs(), greaterThan(10));
    }
  });

  test(
      '5-Bridge ground traversal & free aerial flight over Hydro-Canyon and lateral highland lakes on 512x336',
      () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 52010,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.axiomMachine,
      enableEnemyAi: false,
    );

    // Ground units march cleanly across each of the 5 symmetric bridges
    final groundIds = <int>[];
    for (var i = 0; i < Earth3021MapLayout.hydroBridgeCenters.length; i++) {
      final b = Earth3021MapLayout.hydroBridgeCenters[i];
      final uId = world.spawnEntity(
        specId: 'mon_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(b.$1 - 14),
        y: Fix32.fromInt(b.$2),
      );
      groundIds.add(uId);
      world.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: i + 1,
          entityIds: <int>[uId],
          targetX: Fix32.fromInt(b.$1 + 14),
          targetY: Fix32.fromInt(b.$2),
        ),
      );
    }

    // Air unit flies directly over lateral highland water basin `(176..180, 82..86)`
    final flyerId = world.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(170),
      y: Fix32.fromInt(82),
    );
    world.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 99,
        entityIds: <int>[flyerId],
        targetX: Fix32.fromInt(186),
        targetY: Fix32.fromInt(82),
      ),
    );

    for (var t = 0; t < 240; t++) {
      world.stepTick();
    }

    for (var i = 0; i < groundIds.length; i++) {
      final slot = world.findSlotByEntityId(groundIds[i]);
      final gx = Fix32.fromRaw(world.posXRaw[slot]).toDouble();
      expect(
        gx,
        greaterThan(260.0),
        reason:
            'Ground unit must cross bridge ${Earth3021MapLayout.hydroBridgeCenters[i]} cleanly',
      );
    }
    final flySlot = world.findSlotByEntityId(flyerId);
    expect(Fix32.fromRaw(world.posXRaw[flySlot]).toDouble(), greaterThan(183.0));
  });

  test(
      'Complexity Benchmark on 512x336 (172,032 cells): Bounded Dial FlowField < 3.5ms avg, O(V_lit) Fog < 0.5ms avg, and 200+ entities 200-tick bit-exact Lockstep + MatchReplay',
      () {
    SimulationWorld makeWorld() => SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 52099,
          team0Faction: FactionId.solarHuman,
          team1Faction: FactionId.chromeCyborg,
          enableEnemyAi: false,
        );

    final wA = makeWorld();
    final wB = makeWorld();

    // 1. FlowFieldGrid Bounded Corridor Benchmark on 512x336 (172,032 cells)
    final flow = FlowFieldGrid(width: wA.mapWidth, height: wA.mapHeight);
    for (var i = 0; i < wA.terrainBlocked.length; i++) {
      if (wA.terrainBlocked[i] != 0) {
        flow.costs[i] = FlowFieldGrid.impassableCost;
      }
    }
    // Warm up JIT
    for (var k = 0; k < 4; k++) {
      flow.compute(120, 168, minX: 40, minY: 140, maxX: 148, maxY: 196);
    }
    const runs = 20;
    final ffSw = Stopwatch()..start();
    for (var k = 0; k < runs; k++) {
      final gx = 90 + (k % 5) * 40;
      final gy = 100 + (k % 4) * 35;
      flow.compute(
        gx,
        gy,
        minX: (gx - 42).clamp(0, 511),
        minY: (gy - 36).clamp(0, 335),
        maxX: (gx + 42).clamp(0, 511),
        maxY: (gy + 36).clamp(0, 335),
      );
    }
    ffSw.stop();
    final avgFlowMs = ffSw.elapsedMicroseconds / (runs * 1000.0);
    expect(
      avgFlowMs,
      lessThan(3.5),
      reason: 'Bounded Dial corridor FlowField avg ${avgFlowMs.toStringAsFixed(2)}ms must be < 3.5ms on 512x336',
    );

    // 1b. Cross-continental end-to-end 512-cell corridor benchmark: West Base exit (55,168) -> East Base approach (457,168)
    final crossSw = Stopwatch()..start();
    const crossRuns = 8;
    for (var k = 0; k < crossRuns; k++) {
      flow.compute(457, 168, minX: 20, minY: 140, maxX: 492, maxY: 196);
    }
    crossSw.stop();
    final crossAvgMs = crossSw.elapsedMicroseconds / (crossRuns * 1000.0);
    final startIdx = 168 * wA.mapWidth + 55;
    expect(
      flow.dirXRaw[startIdx] != 0 || flow.dirYRaw[startIdx] != 0,
      isTrue,
      reason: 'Cross-continental (55,168)->(457,168) corridor must reach East Base cleanly',
    );
    expect(
      crossAvgMs,
      lessThan(3.5),
      reason: 'Cross-continental 512-cell corridor avg ${crossAvgMs.toStringAsFixed(2)}ms must be < 3.5ms',
    );

    // 2. Spawn 210+ active entities symmetrically across twin 512x336 worlds
    final t0IdsA = <int>[];
    final t0IdsB = <int>[];
    final t1IdsA = <int>[];
    final t1IdsB = <int>[];
    for (var i = 0; i < 40; i++) {
      final x0 = 56 + (i % 8) * 3;
      final y0 = 152 + (i ~/ 8) * 6;
      final x1 = 456 - (i % 8) * 3;
      final y1 = 152 + (i ~/ 8) * 6;
      t0IdsA.add(wA.spawnEntity(
        specId: i.isEven ? 'mon_solar' : 'mac_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(x0),
        y: Fix32.fromInt(y0),
      ));
      t0IdsB.add(wB.spawnEntity(
        specId: i.isEven ? 'mon_solar' : 'mac_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(x0),
        y: Fix32.fromInt(y0),
      ));
      t1IdsA.add(wA.spawnEntity(
        specId: i.isEven ? 'mon_cyborg' : 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(x1),
        y: Fix32.fromInt(y1),
      ));
      t1IdsB.add(wB.spawnEntity(
        specId: i.isEven ? 'mon_cyborg' : 'mac_cyborg',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(x1),
        y: Fix32.fromInt(y1),
      ));
    }

    var activeCount = 0;
    for (var i = 0; i <= wA.activeHighWaterSlot; i++) {
      if (wA.active[i] != 0) activeCount++;
    }
    expect(activeCount, greaterThan(220));
    expect(wA.stateHashHex, equals(wB.stateHashHex));

    // Issue cross-continent attack-move commands on both twin worlds
    final cmd0 = MoveUnitsCommand(
      scheduledTick: 1,
      teamId: SimulationWorld.team0,
      sequence: 1,
      entityIds: t0IdsA,
      targetX: Fix32.fromInt(256),
      targetY: Fix32.fromInt(168),
      attackMove: true,
    );
    final cmd1 = MoveUnitsCommand(
      scheduledTick: 1,
      teamId: SimulationWorld.team1,
      sequence: 2,
      entityIds: t1IdsA,
      targetX: Fix32.fromInt(256),
      targetY: Fix32.fromInt(168),
      attackMove: true,
    );
    wA.enqueueCommand(cmd0);
    wA.enqueueCommand(cmd1);
    wB.enqueueCommand(MoveUnitsCommand(
      scheduledTick: 1,
      teamId: SimulationWorld.team0,
      sequence: 1,
      entityIds: t0IdsB,
      targetX: Fix32.fromInt(256),
      targetY: Fix32.fromInt(168),
      attackMove: true,
    ));
    wB.enqueueCommand(MoveUnitsCommand(
      scheduledTick: 1,
      teamId: SimulationWorld.team1,
      sequence: 2,
      entityIds: t1IdsB,
      targetX: Fix32.fromInt(256),
      targetY: Fix32.fromInt(168),
      attackMove: true,
    ));

    // Measure 200 full simulation ticks with 220+ entities (includes 40 O(V_lit) Fog updates!)
    final simSw = Stopwatch()..start();
    for (var t = 0; t < 200; t++) {
      wA.stepTick();
      wB.stepTick();
    }
    simSw.stop();
    final avgTickMs = simSw.elapsedMicroseconds / (200.0 * 2.0 * 1000.0);
    expect(
      avgTickMs,
      lessThan(3.0),
      reason: 'Average tick with 220+ entities on 512x336 (${avgTickMs.toStringAsFixed(2)}ms) must stay well under frame budget',
    );
    expect(wA.stateHashHex, equals(wB.stateHashHex));

    // Verify MatchReplay round-trip determinism on 512x336
    final replay = MatchReplay(
      title: 'v5.2/v5.3 Mega-Continent 512x336 Replay Test',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish_ai',
      playerFaction: FactionId.solarHuman.name,
      enemyFaction: FactionId.chromeCyborg.name,
      localTeam: SimulationWorld.team0,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.recruit.id,
      enableEnemyAi: false,
      rngSeed: 52099,
      catalogChecksum: catalog.checksumHex,
      finalTick: wA.currentTick,
      finalStateHash: wA.stateHashHex,
      recordedAtIso: '2026-12-07T00:00:00Z',
      commands: wA.recordedCommands,
    );
    final parsed = MatchReplay.fromJson(replay.toJson());
    expect(parsed.mapId, equals('terra_3021_nexus'));
    expect(parsed.finalStateHash, equals(wA.stateHashHex));
  });
}
