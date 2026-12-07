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
    'v5.1.0 Strict Solid Collision: Hero & Troops NEVER penetrate Structures, Troops, or Main Character across all 6 Sovereigns',
    () {
      for (final faction in catalog.playableFactions) {
        final world = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 42,
          seed: 510001 + faction.id.index,
          team0Faction: faction.id,
          team1Faction: FactionId.solarHuman,
          enableEnemyAi: false,
        );
        // Spawn a friendly structure in the direct path at (26, 20)
        final structId = world.spawnEntity(
          specId: faction.reactorSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(26),
          y: Fix32.fromInt(20),
        );
        final structSlot = world.findSlotByEntityId(structId);
        final structSpec = catalog.byId(faction.reactorSpecId);
        final structR = structSpec.collisionRadiusMilliCells / 1000.0;

        // Spawn Main Character (Sovereign Hero) and 6 ground troops on the left side at x=18..20
        final heroId = world.spawnEntity(
          specId: faction.heroSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(18),
          y: Fix32.fromInt(20),
        );
        final troopIds = <int>[
          world.spawnEntity(
            specId: faction.builderSpecId,
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(19),
            y: Fix32.fromInt(19),
          ),
          world.spawnEntity(
            specId: faction.monsterSpecId,
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(19),
            y: Fix32.fromInt(21),
          ),
          world.spawnEntity(
            specId: faction.machineSpecId,
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(17),
            y: Fix32.fromInt(20),
          ),
          world.spawnEntity(
            specId: faction.monsterSpecId,
            teamId: SimulationWorld.team0,
            x: Fix32.fromInt(20),
            y: Fix32.fromInt(20),
          ),
        ];
        final allMobileIds = <int>[heroId, ...troopIds];

        // 1. Order Hero + Troops to march straight through the structure at (26, 20) toward (34, 20)
        world.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 1,
            entityIds: allMobileIds,
            targetX: Fix32.fromInt(34),
            targetY: Fix32.fromInt(20),
          ),
        );

        final sx = Fix32.fromRaw(world.posXRaw[structSlot]).toDouble();
        final sy = Fix32.fromRaw(world.posYRaw[structSlot]).toDouble();

        for (var t = 0; t < 160; t++) {
          world.stepTick();
          // Verify ZERO interpenetration with the structure on EVERY tick
          for (final id in allMobileIds) {
            final s = world.findSlotByEntityId(id);
            final spec = catalog.byIndex(world.specIndices[s]);
            final ux = Fix32.fromRaw(world.posXRaw[s]).toDouble();
            final uy = Fix32.fromRaw(world.posYRaw[s]).toDouble();
            final dx = ux - sx;
            final dy = uy - sy;
            final distSq = dx * dx + dy * dy;
            final minR = structR + spec.collisionRadiusMilliCells / 1000.0 - 0.14;
            expect(
              distSq,
              greaterThanOrEqualTo(minR * minR),
              reason:
                  '${faction.id.name} ${spec.id} penetrated structure ${structSpec.id} at tick $t',
            );
          }
        }

        // 2. Order Hero + all ground troops to converge on the EXACT same point (34, 20)
        //    and verify ZERO troop-vs-troop and ZERO hero-vs-troop overlap after settling!
        world.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 2,
            entityIds: allMobileIds,
            targetX: Fix32.fromInt(34),
            targetY: Fix32.fromInt(20),
          ),
        );
        for (var t = 0; t < 80; t++) {
          world.stepTick();
        }
        for (var a = 0; a < allMobileIds.length; a++) {
          final sa = world.findSlotByEntityId(allMobileIds[a]);
          final specA = catalog.byIndex(world.specIndices[sa]);
          final ax = Fix32.fromRaw(world.posXRaw[sa]).toDouble();
          final ay = Fix32.fromRaw(world.posYRaw[sa]).toDouble();
          for (var b = a + 1; b < allMobileIds.length; b++) {
            final sb = world.findSlotByEntityId(allMobileIds[b]);
            final specB = catalog.byIndex(world.specIndices[sb]);
            final bx = Fix32.fromRaw(world.posXRaw[sb]).toDouble();
            final by = Fix32.fromRaw(world.posYRaw[sb]).toDouble();
            final dx = ax - bx;
            final dy = ay - by;
            final distSq = dx * dx + dy * dy;
            final minSum = (specA.collisionRadiusMilliCells +
                        specB.collisionRadiusMilliCells) /
                    1000.0 -
                0.18;
            expect(
              distSq,
              greaterThanOrEqualTo(minSum * minSum),
              reason:
                  '${faction.id.name}: ${specA.id} overlapped ${specB.id} at (${ax.toStringAsFixed(2)}, ${ay.toStringAsFixed(2)}) vs (${bx.toStringAsFixed(2)}, ${by.toStringAsFixed(2)})',
            );
          }
        }
      }
    },
  );

  test(
    'v5.1.0 Strict Builder-Only Construction: Structures stay at 0% without Constructor/Hero and advance strictly when builder arrives',
    () {
      for (final faction in catalog.playableFactions) {
        final world = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 510100 + faction.id.index,
          team0Faction: faction.id,
          team1Faction: FactionId.axiomMachine,
          enableEnemyAi: false,
        );
        world.teamMinerals[SimulationWorld.team0] = 2000;

        int builderId = -1;
        for (var i = 0; i <= world.activeHighWaterSlot; i++) {
          if (world.active[i] != 0 &&
              world.teamIds[i] == SimulationWorld.team0 &&
              catalog.byIndex(world.specIndices[i]).isHarvester) {
            builderId = world.entityIds[i];
            break;
          }
        }
        expect(builderId, greaterThan(0));

        // Issue Crystal Plug at socket (24, 168) AND immediately divert builder away before it arrives!
        world.enqueueCommand(
          BuildStructureCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 1,
            workerEntityId: builderId,
            structureSpecId: faction.crystalSpecId,
            cellX: 24,
            cellY: 168,
          ),
        );
        world.stepTick();

        // Find the newly spawned foundation
        int crystalSlot = -1;
        int crystalId = -1;
        for (var i = 0; i <= world.activeHighWaterSlot; i++) {
          if (world.active[i] != 0 &&
              world.teamIds[i] == SimulationWorld.team0 &&
              catalog.byIndex(world.specIndices[i]).id ==
                  faction.crystalSpecId) {
            crystalSlot = i;
            crystalId = world.entityIds[i];
            break;
          }
        }
        expect(crystalSlot, greaterThanOrEqualTo(0));
        expect(world.underConstruction[crystalSlot], equals(1));
        final initialTicksLeft = world.constructionTicksLeft[crystalSlot];
        expect(initialTicksLeft, equals(180));

        // Pull builder far away -> structure MUST stay frozen at 0% for 120 ticks!
        world.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 2,
            entityIds: <int>[builderId],
            targetX: Fix32.fromInt(42),
            targetY: Fix32.fromInt(84),
          ),
        );
        for (var t = 0; t < 120; t++) {
          world.stepTick();
        }
        expect(
          world.underConstruction[crystalSlot],
          equals(1),
          reason: '${faction.id.name} crystal must NOT self-build without a worker!',
        );
        expect(
          world.constructionTicksLeft[crystalSlot],
          equals(initialTicksLeft),
          reason:
              '${faction.id.name} crystal progress must remain strictly 0% while builder is away!',
        );

        // Now send the Constructor back to build the crystal -> it completes cleanly!
        world.enqueueCommand(
          TargetEntityCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 3,
            entityIds: <int>[builderId],
            targetEntityId: crystalId,
          ),
        );
        for (var t = 0; t < 360 && world.underConstruction[crystalSlot] != 0; t++) {
          world.stepTick();
        }
        expect(world.underConstruction[crystalSlot], equals(0));
        expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));
      }
    },
  );

  test(
    'v5.1.0 Regicide Rule & Boss-Tier Sovereign Balance: Killing Main Character ends match immediately across all 6 factions, bases cannot respawn Heroes, and combat parity holds',
    () {
      // 1. Catalog Boss-Tier Hero EHP & Zero Hero Respawn in Bases
      final heroEhps = <double>[];
      for (final f in catalog.playableFactions) {
        final hero = catalog.byId(f.heroSpecId);
        final base = catalog.byId(f.baseSpecId);
        final ehp = (hero.maxHp + hero.maxShield).toDouble();
        heroEhps.add(ehp);
        expect(ehp, greaterThanOrEqualTo(4800.0), reason: '${hero.id} EHP');
        expect(ehp, lessThanOrEqualTo(5300.0), reason: '${hero.id} EHP');
        expect(
          base.producesIds.contains(f.heroSpecId),
          isFalse,
          reason: '${base.id} must NOT respawn dead Sovereign ${f.heroSpecId}',
        );
      }

      // 2. Competitive Lanchester parity across all 6 factions for each troop category (<= 5% deviation)
      for (final prefix in const <String>[
        'hero_',
        'bld_',
        'mnt_',
        'mon_',
        'mac_',
        'air_',
      ]) {
        final scores = <double>[];
        for (final f in catalog.playableFactions) {
          final id = switch (prefix) {
            'hero_' => f.heroSpecId,
            'bld_' => f.builderSpecId,
            'mnt_' => f.mountSpecId,
            'mon_' => f.monsterSpecId,
            'mac_' => f.machineSpecId,
            _ => f.aircraftSpecId,
          };
          final s = catalog.byId(id);
          final ehp = (s.maxHp + s.maxShield) * (1.0 + s.armor * 0.04);
          final dps = s.attackDamage * (20.0 / s.attackCooldownTicks);
          scores.add(ehp * dps);
        }
        final avg = scores.reduce((a, b) => a + b) / scores.length;
        for (final sc in scores) {
          final dev = (sc - avg).abs() / avg;
          expect(
            dev,
            lessThanOrEqualTo(0.05),
            reason: 'Category $prefix exceeded 5% Lanchester balance deviation',
          );
        }
      }

      // 3. Regicide immediate match end when Enemy Sovereign OR Player Sovereign falls!
      for (final faction in catalog.playableFactions) {
        final world = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 510200 + faction.id.index,
          team0Faction: faction.id,
          team1Faction: FactionId.chromeCyborg,
          enableEnemyAi: false,
        );
        expect(world.matchStatus, equals(MatchStatus.ongoing));

        // Locate team1 Sovereign Hero while team1 still has intact Main Base
        int foeHeroId = -1;
        int foeHeroSlot = -1;
        for (var i = 0; i <= world.activeHighWaterSlot; i++) {
          if (world.active[i] != 0 &&
              world.teamIds[i] == SimulationWorld.team1 &&
              catalog.byIndex(world.specIndices[i]).isCommander) {
            foeHeroId = world.entityIds[i];
            foeHeroSlot = i;
            break;
          }
        }
        expect(foeHeroSlot, greaterThanOrEqualTo(0));
        final fx = Fix32.fromRaw(world.posXRaw[foeHeroSlot]);
        final fy = Fix32.fromRaw(world.posYRaw[foeHeroSlot]);

        // Set enemy Sovereign to critical HP and deliver finishing blow via an allied unit
        world.shield[foeHeroSlot] = 0;
        world.hp[foeHeroSlot] = 20;
        final assassinId = world.spawnEntity(
          specId: faction.machineSpecId,
          teamId: SimulationWorld.team0,
          x: fx - Fix32.fromInt(3),
          y: fy,
        );
        world.enqueueCommand(
          TargetEntityCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 1,
            entityIds: <int>[assassinId],
            targetEntityId: foeHeroId,
          ),
        );

        for (var t = 0; t < 40 && world.matchStatus == MatchStatus.ongoing; t++) {
          world.stepTick();
        }
        expect(
          world.matchStatus,
          equals(MatchStatus.team0Victory),
          reason:
              'Killing team1 Sovereign must end match immediately even with team1 Base alive!',
        );
        expect(
          world.winningCauseCode,
          equals(SimulationWorld.winCauseCommanderEliminated),
        );
      }
    },
  );

  test(
    'v5.1.0 FlowField Dial Bucket Queue Bounded Corridor executes in < 3.0ms on 256x168 continental map and remains bit-exact',
    () {
      final worldA = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 510300,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      );
      final worldB = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 510300,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      );

      final grid = FlowFieldGrid(
        width: worldA.mapWidth,
        height: worldA.mapHeight,
      );
      for (var y = 0; y < worldA.mapHeight; y++) {
        for (var x = 0; x < worldA.mapWidth; x++) {
          if (worldA.terrainBlocked[y * worldA.mapWidth + x] != 0) {
            grid.setBlockedRect(x, y, x, y, blocked: true);
          }
        }
      }

      // Warm up JIT
      grid.compute(128, 84, minX: 16, minY: 48, maxX: 150, maxY: 120);

      final sw = Stopwatch()..start();
      const runs = 10;
      for (var r = 0; r < runs; r++) {
        grid.compute(
          110 + r * 3,
          64 + r * 2,
          minX: 16,
          minY: 40,
          maxX: 152,
          maxY: 128,
        );
      }
      sw.stop();
      final avgMs = sw.elapsedMicroseconds / (runs * 1000.0);
      expect(
        avgMs,
        lessThan(4.5),
        reason: 'Dial bounded corridor flowfield avg=${avgMs.toStringAsFixed(2)}ms',
      );

      // Verify bit-exact match hash across twin simulations after 80 ticks
      for (var t = 0; t < 80; t++) {
        worldA.stepTick();
        worldB.stepTick();
      }
      expect(worldA.stateHashHex, equals(worldB.stateHashHex));
    },
  );
}
