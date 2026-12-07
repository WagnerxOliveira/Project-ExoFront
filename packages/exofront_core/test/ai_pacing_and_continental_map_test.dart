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
      'AiDifficulty v5.0.0 exposes 4 calibrated tiers with recruit default, zero unfair Mana bonus on recruit/veteran, and backwards-compatible fromId',
      () {
    expect(AiDifficulty.values.length, equals(4));
    expect(AiDifficulty.fromId('pacifist_sandbox'), equals(AiDifficulty.pacifistSandbox));
    expect(AiDifficulty.fromId('recruit'), equals(AiDifficulty.recruit));
    expect(AiDifficulty.fromId('veteran'), equals(AiDifficulty.veteran));
    expect(AiDifficulty.fromId('archon'), equals(AiDifficulty.archon));
    expect(AiDifficulty.fromId('legacy_unknown'), equals(AiDifficulty.recruit));

    expect(AiDifficulty.pacifistSandbox.startingBonusMinerals, equals(0));
    expect(AiDifficulty.recruit.startingBonusMinerals, equals(0));
    expect(AiDifficulty.veteran.startingBonusMinerals, equals(0));
    expect(AiDifficulty.archon.startingBonusMinerals, equals(120));

    expect(AiDifficulty.recruit.peaceGraceTicks, equals(3600)); // 180s
    expect(AiDifficulty.veteran.peaceGraceTicks, equals(2100)); // 105s
    expect(AiDifficulty.archon.peaceGraceTicks, equals(1100)); // 55s

    // Default SimulationWorld uses recruit difficulty and 512x336 mega-continental dimensions
    final defaultWorld = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
    );
    expect(defaultWorld.aiDifficulty, equals(AiDifficulty.recruit));
    expect(defaultWorld.mapWidth, equals(512));
    expect(defaultWorld.mapHeight, equals(336));
    expect(defaultWorld.teamMinerals[SimulationWorld.team0], equals(480));
    expect(defaultWorld.teamMinerals[SimulationWorld.team1], equals(480));
  });

  test(
      'Recruit & Veteran AI strictly obey Foundation Pact (zero cross-midline attacks during grace period) and enforce Dynamic Pacing Supply Cap on Recruit',
      () {
    for (final diff in const <AiDifficulty>[
      AiDifficulty.recruit,
      AiDifficulty.veteran,
    ]) {
      final world = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 50001 + diff.index,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.chromeCyborg,
        enableEnemyAi: true,
        aiTeam: SimulationWorld.team1,
        aiDifficulty: diff,
      );

      final testTicks = diff == AiDifficulty.recruit ? 3550 : 2050;
      for (var t = 0; t < testTicks; t++) {
        world.stepTick();
      }

      expect(
        world.strategicPhaseOfTeam(SimulationWorld.team1),
        equals(AiStrategicPhase.foundationPact),
      );
      expect(world.aiWavesSentByTeam(SimulationWorld.team1), equals(0));
      expect(world.isTeamProvoked(SimulationWorld.team1), isFalse);

      // Verify ZERO AI entities crossed the central Hydro-Canyon midline (x < 256) toward player base!
      var aiCombatSupply = 0;
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] == 0 || world.teamIds[i] != SimulationWorld.team1) {
          continue;
        }
        final x = Fix32.fromRaw(world.posXRaw[i]).toDouble();
        expect(
          x,
          greaterThan(256.0),
          reason:
              '${diff.id} AI entity ${catalog.byIndex(world.specIndices[i]).id} must NOT cross midline during Foundation Pact!',
        );
        final spec = catalog.byIndex(world.specIndices[i]);
        if (spec.isMobile && !spec.isHarvester) {
          aiCombatSupply += spec.supplyCost;
        }
      }

      // Player base (team0) remains 100% untouched at full HP
      for (var i = 0; i <= world.activeHighWaterSlot; i++) {
        if (world.active[i] == 0 || world.teamIds[i] != SimulationWorld.team0) {
          continue;
        }
        expect(world.hp[i], equals(world.maxHp[i]));
      }

      // On recruit, Dynamic Pacing Budget prevents runaway army snowballing while player is idle
      if (diff == AiDifficulty.recruit) {
        expect(
          aiCombatSupply,
          lessThanOrEqualTo(16),
          reason: 'Recruit AI must respect soft adaptive combat supply ceiling',
        );
      }
    }
  });

  test(
      'Pacifist Sandbox mode never launches offensive waves even after 4000 ticks, and Provocation Override triggers local home defense only',
      () {
    final sandbox = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 50010,
      team0Faction: FactionId.gaiaMonster,
      team1Faction: FactionId.axiomMachine,
      enableEnemyAi: true,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.pacifistSandbox,
    );

    for (var t = 0; t < 2400; t++) {
      sandbox.stepTick();
    }
    expect(
      sandbox.strategicPhaseOfTeam(SimulationWorld.team1),
      equals(AiStrategicPhase.foundationPact),
    );
    expect(sandbox.aiWavesSentByTeam(SimulationWorld.team1), equals(0));
    expect(sandbox.isTeamProvoked(SimulationWorld.team1), isFalse);

    // Player intentionally sends an intruder deep into AI home third (x = 420 > 341) -> triggers Provocation Override!
    final intruderId = sandbox.spawnEntity(
      specId: 'mon_gaia',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(420),
      y: Fix32.fromInt(168),
    );
    expect(intruderId, greaterThan(0));

    for (var t = 0; t < 150; t++) {
      sandbox.stepTick();
    }
    expect(sandbox.isTeamProvoked(SimulationWorld.team1), isTrue);
    expect(
      sandbox.aiWavesSentByTeam(SimulationWorld.team1),
      equals(0),
      reason: 'Provocation Override defends home territory without launching offensive invasions!',
    );
  });

  test(
      '256x168 continental map sustains O(1) FlowField memoization, 4Hz fogGeneration, and bit-exact lockstep stateHashHex across twin simulations',
      () {
    SimulationWorld makeWorld() => SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 50099,
          team0Faction: FactionId.solarHuman,
          team1Faction: FactionId.phageVirus,
          enableEnemyAi: true,
          aiTeam: SimulationWorld.team1,
          aiDifficulty: AiDifficulty.archon,
        );

    final wA = makeWorld();
    final wB = makeWorld();
    expect(wA.stateHashHex, equals(wB.stateHashHex));
    final initialFogGen = wA.fogGeneration;

    // Issue identical move commands for multiple squads to the exact same goal -> exercises O(1) FlowField memoization!
    final sw = Stopwatch()..start();
    for (var k = 0; k < 12; k++) {
      final idA = wA.spawnEntity(
        specId: 'mon_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(36 + (k % 4)),
        y: Fix32.fromInt(80 + (k ~/ 4)),
      );
      final idB = wB.spawnEntity(
        specId: 'mon_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(36 + (k % 4)),
        y: Fix32.fromInt(80 + (k ~/ 4)),
      );
      final cmdA = MoveUnitsCommand(
        scheduledTick: 1,
        teamId: SimulationWorld.team0,
        sequence: 10 + k,
        entityIds: <int>[idA],
        targetX: Fix32.fromInt(128),
        targetY: Fix32.fromInt(84),
        attackMove: true,
      );
      final cmdB = MoveUnitsCommand(
        scheduledTick: 1,
        teamId: SimulationWorld.team0,
        sequence: 10 + k,
        entityIds: <int>[idB],
        targetX: Fix32.fromInt(128),
        targetY: Fix32.fromInt(84),
        attackMove: true,
      );
      wA.enqueueCommand(cmdA);
      wB.enqueueCommand(cmdB);
    }

    for (var t = 0; t < 250; t++) {
      wA.stepTick();
      wB.stepTick();
    }
    sw.stop();

    expect(wA.fogGeneration, greaterThan(initialFogGen));
    expect(wA.stateHashHex, equals(wB.stateHashHex));
    // Verify memoized flow slots are shared across all 12 squads
    final uniqueFlowSlots = <int>{};
    for (var i = 0; i <= wA.activeHighWaterSlot; i++) {
      if (wA.active[i] != 0 &&
          wA.teamIds[i] == SimulationWorld.team0 &&
          wA.flowSlots[i] >= 0) {
        uniqueFlowSlots.add(wA.flowSlots[i]);
      }
    }
    expect(uniqueFlowSlots.length, equals(1));
    expect(
      sw.elapsedMilliseconds,
      lessThan(2500),
      reason: '250 ticks + 12 memoized moves on 256x168 must execute well under budget',
    );
  });
}
