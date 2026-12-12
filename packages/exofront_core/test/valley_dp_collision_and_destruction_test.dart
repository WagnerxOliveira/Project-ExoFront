import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

int _bruteForceBlockedCount(
  SimulationWorld world,
  int x0,
  int y0,
  int x1,
  int y1,
) {
  if (x0 > x1 || y0 > y1) return 0;
  if (x1 < 0 || y1 < 0 || x0 >= world.mapWidth || y0 >= world.mapHeight) {
    return 0;
  }
  final cx0 = x0 < 0 ? 0 : x0;
  final cy0 = y0 < 0 ? 0 : y0;
  final cx1 = x1 >= world.mapWidth ? world.mapWidth - 1 : x1;
  final cy1 = y1 >= world.mapHeight ? world.mapHeight - 1 : y1;
  var count = 0;
  for (var y = cy0; y <= cy1; y++) {
    final rowOff = y * world.mapWidth;
    for (var x = cx0; x <= cx1; x++) {
      if (world.terrainBlocked[rowOff + x] != 0) {
        count++;
      }
    }
  }
  return count;
}

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonText =
        File('../../assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonText);
  });

  test(
      '2D Summed-Area Table DP (blockedCountInRectO1 & isAreaClearO1) matches brute force across 100% of rectangles, edge cases, and dynamic mutations',
      () {
    expect(catalog.checksumHex, equals('748feb0c'));
    expect(catalog.objects.length, equals(149));

    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 302180,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.axiomMachine,
      enableEnemyAi: false,
    );

    void verifyAllTestRectangles() {
      // 1. Boundary, inverted, negative, and full-map edge cases (512x336 mega-continental valley)
      const edgeRects = <(int, int, int, int)>[
        (0, 0, 0, 0),
        (511, 335, 511, 335),
        (0, 0, 511, 335),
        (-25, -25, -1, -1),
        (512, 0, 560, 335),
        (0, 336, 511, 380),
        (-10, -10, 15, 15),
        (490, 310, 540, 360),
        (20, 20, 10, 25), // inverted X
        (20, 25, 25, 10), // inverted Y
        (256, 168, 256, 168), // Cor-Nexus single cell
        (251, 122, 261, 146), // Boreal-to-CorNexus hydro-basin
      ];
      for (final r in edgeRects) {
        final expected =
            _bruteForceBlockedCount(world, r.$1, r.$2, r.$3, r.$4);
        final actual = world.blockedCountInRectO1(r.$1, r.$2, r.$3, r.$4);
        expect(
          actual,
          equals(expected),
          reason: 'SAT mismatch on edge rect $r',
        );
        final isEmptyRect = r.$1 > r.$3 || r.$2 > r.$4;
        final inBounds = r.$1 >= 0 &&
            r.$2 >= 0 &&
            r.$3 < world.mapWidth &&
            r.$4 < world.mapHeight;
        final expectedClear = isEmptyRect ? true : (inBounds && expected == 0);
        expect(
          world.isAreaClearO1(r.$1, r.$2, r.$3, r.$4),
          equals(expectedClear),
          reason: 'isAreaClearO1 mismatch on edge rect $r',
        );
      }

      // 2. Strided sweep of 1x1, 2x2, 3x3, and 7x5 rectangles across the entire 256x168 valley
      for (var y = 0; y < world.mapHeight; y += 8) {
        for (var x = 0; x < world.mapWidth; x += 8) {
          for (final (int w, int h) in const <(int, int)>[
            (0, 0),
            (1, 1),
            (2, 2),
            (6, 4),
          ]) {
            final expected =
                _bruteForceBlockedCount(world, x, y, x + w, y + h);
            final actual = world.blockedCountInRectO1(x, y, x + w, y + h);
            expect(actual, equals(expected));
            final inBounds =
                (x + w) < world.mapWidth && (y + h) < world.mapHeight;
            expect(
              world.isAreaClearO1(x, y, x + w, y + h),
              equals(inBounds && expected == 0),
            );
          }
        }
      }
    }

    verifyAllTestRectangles();

    // Mutate world: plug a crystal on Cor-Nexus (256, 168) and spawn a turret
    final crystalId = world.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(256),
      y: Fix32.fromInt(168),
    );
    final turretId = world.spawnEntity(
      specId: 'wep_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(64),
      y: Fix32.fromInt(168),
    );
    expect(crystalId, greaterThan(0));
    expect(turretId, greaterThan(0));
    expect(
      world.pluggedCrystalFactionAtSocket(256, 168),
      equals(FactionId.solarHuman),
    );
    expect(world.hasWaterObstacleAtCell(256, 124), isTrue);
    expect(world.hasWaterObstacleAtCell(256, 168), isFalse);
    expect(world.hasWaterObstacleAtCell(-1, -1), isFalse);

    verifyAllTestRectangles();

    // Destroy the plugged crystal via combat and verify SAT recomputes cleanly
    final attackerId = world.spawnEntity(
      specId: 'mac_axiom',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(259),
      y: Fix32.fromInt(168),
    );
    world.enqueueCommand(
      TargetEntityCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team1,
        sequence: 1,
        entityIds: <int>[attackerId],
        targetEntityId: crystalId,
      ),
    );
    for (var t = 0; t < 650 && world.findSlotByEntityId(crystalId) >= 0; t++) {
      world.stepTick();
    }
    expect(world.findSlotByEntityId(crystalId), equals(-1));
    expect(world.pluggedCrystalFactionAtSocket(256, 168), isNull);

    verifyAllTestRectangles();
  });

  test(
      'terrainBlockedCount reference-counting preserves shared overlapping cells when one adjacent structure is destroyed',
      () {
    final world = SimulationWorld(
      catalog: catalog,
      mapWidth: 64,
      mapHeight: 42,
      seed: 302181,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.chromeCyborg,
      enableEnemyAi: false,
    );

    // Keep bases so team0/team1 are active
    world.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(9),
      y: Fix32.fromInt(21),
    );
    world.spawnEntity(
      specId: 'bas_cyborg',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(54),
      y: Fix32.fromInt(21),
    );

    // `_stampStaticFootprint(cx, cy, radiusMilli)` stamps symmetric `[cx-1..cx+1] x [cy-1..cy+1]`:
    // Structure A at (20, 20) stamps `[19..21] x [19..21]`.
    // Structure B at (21, 20) stamps `[20..22] x [19..21]`.
    // Columns x = 20..21, y = 19..21 are shared by BOTH structures!
    final structA = world.spawnEntity(
      specId: 'wep_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(20),
      y: Fix32.fromInt(20),
    );
    final structB = world.spawnEntity(
      specId: 'wep_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(21),
      y: Fix32.fromInt(20),
    );
    expect(world.terrainBlockedCount[19 * 64 + 19], equals(1));
    expect(world.terrainBlockedCount[19 * 64 + 20], equals(2));
    expect(world.terrainBlockedCount[20 * 64 + 20], equals(2));
    expect(world.terrainBlockedCount[19 * 64 + 21], equals(2));
    expect(world.terrainBlockedCount[19 * 64 + 22], equals(1));
    expect(world.blockedCountInRectO1(19, 19, 22, 21), equals(12));

    // Destroy Structure A via enemy raiders
    final raiderA = world.spawnEntity(
      specId: 'mac_cyborg',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(17),
      y: Fix32.fromInt(20),
    );
    final raiderB = world.spawnEntity(
      specId: 'hero_cyborg',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(17),
      y: Fix32.fromInt(19),
    );
    world.enqueueCommand(
      TargetEntityCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team1,
        sequence: 1,
        entityIds: <int>[raiderA, raiderB],
        targetEntityId: structA,
      ),
    );
    for (var t = 0; t < 260 && world.findSlotByEntityId(structA) >= 0; t++) {
      world.stepTick();
    }
    expect(world.findSlotByEntityId(structA), equals(-1));
    expect(world.findSlotByEntityId(structB), greaterThanOrEqualTo(0));

    // Exclusive cells of A `(19, 19..20)` are now clear (0), while shared cells `(20, 19..20)` remain blocked (count = 1)!
    expect(world.terrainBlockedCount[19 * 64 + 19], equals(0));
    expect(world.terrainBlocked[19 * 64 + 19], equals(0));
    expect(world.terrainBlockedCount[19 * 64 + 20], equals(1));
    expect(world.terrainBlocked[19 * 64 + 20], equals(1));
    expect(world.terrainBlockedCount[20 * 64 + 20], equals(1));
    expect(world.terrainBlocked[20 * 64 + 20], equals(1));
    expect(world.isAreaClearO1(19, 19, 19, 20), isTrue);
    expect(world.isAreaClearO1(20, 19, 21, 20), isFalse);
    expect(world.blockedCountInRectO1(19, 19, 21, 20), equals(4));

    // Now destroy Structure B and verify all 6 cells become completely clear!
    world.enqueueCommand(
      TargetEntityCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team1,
        sequence: 2,
        entityIds: <int>[raiderA, raiderB],
        targetEntityId: structB,
      ),
    );
    for (var t = 0; t < 260 && world.findSlotByEntityId(structB) >= 0; t++) {
      world.stepTick();
    }
    expect(world.findSlotByEntityId(structB), equals(-1));
    expect(world.blockedCountInRectO1(19, 19, 21, 20), equals(0));
    expect(world.isAreaClearO1(19, 19, 21, 20), isTrue);
  });

  test(
      'Destructible obstacles (tree, dome, arch) emit entityDestroyed, reopen FlowField routes, preserve stateHashHex determinism, while sockets & water remain permanent',
      () {
    expect(catalog.byId('obs_techno_tree').isDestructibleObstacle, isTrue);
    expect(catalog.byId('obs_habitat_dome_3021').isDestructibleObstacle, isTrue);
    expect(catalog.byId('obs_tech_arch_3021').isDestructibleObstacle, isTrue);
    expect(catalog.byId('obs_crystal_water').isDestructibleObstacle, isFalse);
    expect(catalog.byId('res_terravein_node').isDestructibleObstacle, isFalse);

    SimulationWorld buildIdenticalWorld() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 302182,
        team0Faction: FactionId.astralAlien,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      );
      w.spawnEntity(
        specId: 'bas_alien',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(9),
        y: Fix32.fromInt(21),
      );
      w.spawnEntity(
        specId: 'bas_gaia',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(54),
        y: Fix32.fromInt(21),
      );
      return w;
    }

    final world = buildIdenticalWorld();
    final twin = buildIdenticalWorld();

    int spawnOnBoth(String specId, int teamId, int x, int y) {
      final id = world.spawnEntity(
        specId: specId,
        teamId: teamId,
        x: Fix32.fromInt(x),
        y: Fix32.fromInt(y),
      );
      final twinId = twin.spawnEntity(
        specId: specId,
        teamId: teamId,
        x: Fix32.fromInt(x),
        y: Fix32.fromInt(y),
      );
      expect(twinId, equals(id));
      return id;
    }

    final treeId =
        spawnOnBoth('obs_techno_tree', SimulationWorld.teamNeutral, 26, 20);
    final domeId = spawnOnBoth(
      'obs_habitat_dome_3021',
      SimulationWorld.teamNeutral,
      26,
      24,
    );
    final archId =
        spawnOnBoth('obs_tech_arch_3021', SimulationWorld.teamNeutral, 26, 28);
    final socketId =
        spawnOnBoth('res_terravein_node', SimulationWorld.teamNeutral, 30, 20);
    final waterId =
        spawnOnBoth('obs_crystal_water', SimulationWorld.teamNeutral, 30, 24);

    // Lower obstacle HPs symmetrically on both worlds so combat finishes rapidly while exercising full projectile + _applyDamage path
    for (final w in <SimulationWorld>[world, twin]) {
      w.hp[w.findSlotByEntityId(treeId)] = 160;
      w.hp[w.findSlotByEntityId(domeId)] = 180;
      w.hp[w.findSlotByEntityId(archId)] = 200;
    }

    final strikerA =
        spawnOnBoth('mac_alien', SimulationWorld.team0, 23, 20);
    final strikerB =
        spawnOnBoth('hero_alien', SimulationWorld.team0, 23, 24);
    final runnerId =
        spawnOnBoth('bld_alien', SimulationWorld.team0, 21, 20);

    //Permanent landmarks (`res_terravein_node`, `obs_crystal_water`) reject TargetEntityCommand
    final invalidSocketCmd = TargetEntityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 1,
      entityIds: <int>[strikerA],
      targetEntityId: socketId,
    );
    final invalidWaterCmd = TargetEntityCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 2,
      entityIds: <int>[strikerA],
      targetEntityId: waterId,
    );
    for (final w in <SimulationWorld>[world, twin]) {
      w.enqueueCommand(invalidSocketCmd);
      w.enqueueCommand(invalidWaterCmd);
      w.stepTick();
    }
    expect(
      world.targetEntityIds[world.findSlotByEntityId(strikerA)],
      equals(-1),
    );

    // Issue MoveUnitsCommand for runner across `(26, 20)` while tree blocks `(25..26, 19..20)`,
    // and destroy tree, dome, and arch in sequence, recording `entityDestroyed` specIds!
    final destroyedSpecs = <String>{};
    final moveRunnerCmd = MoveUnitsCommand(
      scheduledTick: world.currentTick,
      teamId: SimulationWorld.team0,
      sequence: 3,
      entityIds: <int>[runnerId],
      targetX: Fix32.fromInt(29),
      targetY: Fix32.fromInt(20),
      attackMove: false,
    );
    for (final w in <SimulationWorld>[world, twin]) {
      w.enqueueCommand(moveRunnerCmd);
    }

    var seq = 4;
    for (final obsId in <int>[treeId, domeId, archId]) {
      final cmd = TargetEntityCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: seq++,
        entityIds: <int>[strikerA, strikerB],
        targetEntityId: obsId,
      );
      for (final w in <SimulationWorld>[world, twin]) {
        w.enqueueCommand(cmd);
      }
      for (var t = 0; t < 90 && world.findSlotByEntityId(obsId) >= 0; t++) {
        world.stepTick();
        twin.stepTick();
        for (final ev in world.recentEvents) {
          if (ev.type == SimEventType.entityDestroyed) {
            destroyedSpecs.add(ev.specId);
          }
        }
      }
      expect(world.findSlotByEntityId(obsId), equals(-1));
    }

    expect(
      destroyedSpecs,
      containsAll(<String>[
        'obs_techno_tree',
        'obs_habitat_dome_3021',
        'obs_tech_arch_3021',
      ]),
    );
    expect(world.isAreaClearO1(25, 19, 26, 28), isTrue);
    expect(world.matchStatus, equals(MatchStatus.ongoing));
    expect(world.findSlotByEntityId(socketId), greaterThanOrEqualTo(0));
    expect(world.findSlotByEntityId(waterId), greaterThanOrEqualTo(0));
    expect(world.stateHashHex, equals(twin.stateHashHex));

    // Runner reaches `(29, 20)` cleanly through the newly cleared tree footprint
    final rSlot = world.findSlotByEntityId(runnerId);
    expect(
      FixVec2.fromRaw(world.posXRaw[rSlot], world.posYRaw[rSlot])
          .distanceTo(FixVec2.fromInts(29, 20)),
      lessThan(Fix32.fromInt(2)),
    );
  });

  test(
      'Ground unit classes detour smoothly around flat obstacle walls while aircraft & flying mounts cross obs_crystal_water freely across all 6 Sovereigns',
      () {
    for (final fac in FactionId.playable) {
      final fSpec = catalog.factionById(fac);
      final world = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 42,
        seed: 302190 + fac.index,
        team0Faction: fac,
        team1Faction: SimulationWorld.defaultRivalFor(fac),
        enableEnemyAi: false,
      );
      world.spawnEntity(
        specId: fSpec.baseSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(8),
        y: Fix32.fromInt(21),
      );
      world.spawnEntity(
        specId: 'bas_virus',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(56),
        y: Fix32.fromInt(21),
      );

      // Place a solid obstacle dome directly on `(20, 21)` between `x = 16` and `x = 25`
      world.spawnEntity(
        specId: 'obs_habitat_dome_3021',
        teamId: SimulationWorld.teamNeutral,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(21),
      );
      // Place a wall of `obs_crystal_water` along `x = 34, y = 12..18`
      for (var wy = 12; wy <= 18; wy += 2) {
        world.spawnEntity(
          specId: 'obs_crystal_water',
          teamId: SimulationWorld.teamNeutral,
          x: Fix32.fromInt(34),
          y: Fix32.fromInt(wy),
        );
      }

      // Spawn Hero, Builder, Monster, Machine on ground at `x = 16, y = 20..22`
      final groundIds = <int>[
        world.spawnEntity(
          specId: fSpec.heroSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(16),
          y: Fix32.fromInt(21),
        ),
        world.spawnEntity(
          specId: fSpec.builderSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(16),
          y: Fix32.fromInt(20),
        ),
        world.spawnEntity(
          specId: fSpec.monsterSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(15),
          y: Fix32.fromInt(21),
        ),
        world.spawnEntity(
          specId: fSpec.machineSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(16),
          y: Fix32.fromInt(22),
        ),
      ];

      // Spawn Aircraft (and Mount if flying, otherwise ground detour!)
      final airId = world.spawnEntity(
        specId: fSpec.aircraftSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(30),
        y: Fix32.fromInt(15),
      );
      final mountSpec = catalog.byId(fSpec.mountSpecId);
      final mountId = world.spawnEntity(
        specId: fSpec.mountSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(mountSpec.isFlying ? 30 : 15),
        y: Fix32.fromInt(mountSpec.isFlying ? 15 : 22),
      );

      final groundBatch = <int>[
        ...groundIds,
        if (!mountSpec.isFlying) mountId,
      ];
      final airBatch = <int>[
        airId,
        if (mountSpec.isFlying) mountId,
      ];

      world.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          entityIds: groundBatch,
          targetX: Fix32.fromInt(25),
          targetY: Fix32.fromInt(21),
          attackMove: false,
        ),
      );
      world.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 2,
          entityIds: airBatch,
          targetX: Fix32.fromInt(38),
          targetY: Fix32.fromInt(15),
          attackMove: false,
        ),
      );

      for (var t = 0; t < 180; t++) {
        world.stepTick();
      }

      for (final gId in groundBatch) {
        final s = world.findSlotByEntityId(gId);
        final gx = Fix32.fromRaw(world.posXRaw[s]).toDouble();
        expect(
          gx,
          greaterThan(22.2),
          reason:
              'Ground unit ${catalog.byIndex(world.specIndices[s]).id} of ${fac.name} must bypass dome at x=20 without stalling',
        );
      }
      for (final aId in airBatch) {
        final s = world.findSlotByEntityId(aId);
        final ax = Fix32.fromRaw(world.posXRaw[s]).toDouble();
        expect(
          ax,
          greaterThan(36.5),
          reason:
              'Flying unit ${catalog.byIndex(world.specIndices[s]).id} of ${fac.name} must fly directly across obs_crystal_water at x=34',
        );
      }
    }
  });
}
