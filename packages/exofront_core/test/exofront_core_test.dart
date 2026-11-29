import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonText = File('../../assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonText);
  });

  test('Fix32 arithmetic and integer square root are bit-exact', () {
    final a = Fix32.fromInt(9);
    final b = Fix32.fromInt(16);
    final sum = a + b;
    expect(sum, equals(Fix32.fromInt(25)));
    expect(Fix32.sqrt(sum), equals(Fix32.fromInt(5)));

    final vec = FixVec2.fromInts(3, 4);
    expect(vec.length().toIntRound(), equals(5));
  });

  test('FlowFieldGrid routes cleanly around blocked obstacles without corner cutting', () {
    final grid = FlowFieldGrid(width: 12, height: 12);
    grid.setBlockedRect(5, 2, 5, 9, blocked: true);
    grid.compute(9, 5);

    final startDir = grid.lookupDirection(Fix32.fromInt(2), Fix32.fromInt(5));
    expect(startDir, isNot(equals(FixVec2.zero)));
    expect(grid.integration[grid.index(2, 5)], lessThan(FlowFieldGrid.unreachableIntegration));
  });

  test('Two independent SimulationWorlds produce identical state hashes after 250 ticks', () {
    SimulationWorld buildAndRun() {
      final world = SimulationWorld(catalog: catalog, seed: 777123);
      world.setupDefaultSkirmishScenario();

      // Issue identical command stream
      world.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: 5,
          teamId: SimulationWorld.teamVanguard,
          sequence: 1,
          entityIds: const [13, 14, 15, 16],
          targetX: Fix32.fromInt(20),
          targetY: Fix32.fromInt(14),
          attackMove: true,
        ),
      );
      world.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: 10,
          teamId: SimulationWorld.teamVanguard,
          sequence: 2,
          structureEntityId: 9,
          unitSpecId: 'unt_exo_trooper',
        ),
      );

      for (var t = 0; t < 250; t++) {
        world.stepTick();
      }
      return world;
    }

    final worldA = buildAndRun();
    final worldB = buildAndRun();

    expect(worldA.stateHashHex, equals(worldB.stateHashHex));
    expect(worldA.teamMinerals[SimulationWorld.teamVanguard], greaterThan(0));
  });
}
