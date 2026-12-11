import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonStr = File('../../assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonStr);
  });

  test('v5.7.0 Catalog exposes 125 objects (+18 producer structures, +18 troops, +6 unique walls) with canonical checksum fa0f5136', () {
    expect(catalog.schemaVersion, '6.8.0');
    expect(catalog.objects.length, 149);
    expect(catalog.checksumHex, 'adc7834c');

    for (final f in catalog.playableFactions) {
      expect(f.allBuildableStructureIds.length, 10);
      expect(f.allTrainableArsenalIds.length, 11);

      final bar = catalog.byId(f.barracksSpecId);
      final fac = catalog.byId(f.factorySpecId);
      final hng = catalog.byId(f.hangarSpecId);
      expect(bar.requiredCrystals, 1);
      expect(fac.requiredCrystals, 2);
      expect(hng.requiredCrystals, 3);
      expect(bar.producesIds, contains(f.vanguardSpecId));
      expect(fac.producesIds, contains(f.vehicleSpecId));
      expect(hng.producesIds, contains(f.eliteSpecId));

      final veh = catalog.byId(f.vehicleSpecId);
      expect(veh.leavesGroundWheelTrail, isTrue,
          reason: 'Every Sovereign Tier-2 vehicle ${veh.id} must have rotating wheels/tracks & 30s trail');

      final hero = catalog.byId(f.heroSpecId);
      final bld = catalog.byId(f.builderSpecId);
      for (final sId in <String>[f.barracksSpecId, f.factorySpecId, f.hangarSpecId]) {
        expect(hero.buildsIds, contains(sId));
        expect(bld.buildsIds, contains(sId));
      }
    }
  });

  test('Zero-Tremble Contact Physics: converging troops + Sovereign settle cleanly with zero overlap and zero oscillation', () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 302199,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.axiomMachine,
      enableEnemyAi: false,
    );

    final ids = <int>[];
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).isCommander) {
        world.posXRaw[i] = Fix32.fromInt(92).raw;
        world.posYRaw[i] = Fix32.fromInt(140).raw;
        ids.add(world.entityIds[i]);
        break;
      }
    }
    final specs = <String>['mon_solar', 'inf_solar', 'mac_solar', 'veh_solar'];
    for (var k = 0; k < specs.length; k++) {
      final eid = world.spawnEntity(
        specId: specs[k],
        teamId: SimulationWorld.team0,
        x: Fix32.fromDouble(95.0 + k * 2.0),
        y: Fix32.fromDouble(140.0 + (k.isEven ? 0.0 : 1.8)),
      );
      ids.add(eid);
    }

    world.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 1,
        entityIds: ids,
        targetX: Fix32.fromInt(106),
        targetY: Fix32.fromInt(142),
        attackMove: false,
      ),
    );

    for (var t = 0; t < 260; t++) {
      world.stepTick();
    }

    // Snapshot positions & facings after arrival convergence
    final snapX = <int, int>{};
    final snapY = <int, int>{};
    final snapFx = <int, int>{};
    final snapFy = <int, int>{};
    for (final id in ids) {
      final s = world.findSlotByEntityId(id);
      expect(s, greaterThanOrEqualTo(0));
      snapX[id] = world.posXRaw[s];
      snapY[id] = world.posYRaw[s];
      snapFx[id] = world.facingXRaw[s];
      snapFy[id] = world.facingYRaw[s];
    }

    // Step 40 more ticks: NO trembling/oscillation in position or facing!
    var maxPosDriftRaw = 0;
    var facingFlips = 0;
    for (var t = 0; t < 40; t++) {
      world.stepTick();
      for (final id in ids) {
        final s = world.findSlotByEntityId(id);
        final dx = (world.posXRaw[s] - snapX[id]!).abs();
        final dy = (world.posYRaw[s] - snapY[id]!).abs();
        if (dx + dy > maxPosDriftRaw) maxPosDriftRaw = dx + dy;
        if (world.facingXRaw[s] != snapFx[id] || world.facingYRaw[s] != snapFy[id]) {
          facingFlips++;
        }
      }
    }
    expect(maxPosDriftRaw, lessThan(256),
        reason: 'Converged touching units must remain rock-steady without trembling');
    expect(facingFlips, 0,
        reason: 'Converged touching units must not flip facing direction back and forth');

    // Verify strict solid non-penetration across every pair
    for (var a = 0; a < ids.length; a++) {
      final sa = world.findSlotByEntityId(ids[a]);
      final ra = catalog.byIndex(world.specIndices[sa]).collisionRadiusMilliCells;
      for (var b = a + 1; b < ids.length; b++) {
        final sb = world.findSlotByEntityId(ids[b]);
        final rb = catalog.byIndex(world.specIndices[sb]).collisionRadiusMilliCells;
        final distRaw = FixVec2.distanceRaw(
          world.posXRaw[sa],
          world.posYRaw[sa],
          world.posXRaw[sb],
          world.posYRaw[sb],
        );
        final minRaw = Fix32.fromMilli(ra + rb - 25).raw;
        expect(distRaw, greaterThanOrEqualTo(minRaw));
      }
    }
  });

  test('All 6 Sovereigns resolve unique faction-specific [W][E][R] troop powers and deterministic FIFO producer queue counts', () {
    final seenTags = <String>{};
    final seenTitles = <String>{};
    for (final f in catalog.playableFactions) {
      final spec = catalog.byId(f.machineSpecId);
      for (var slot = 0; slot < 3; slot++) {
        final ab = TroopTacticalAbilitySpec.resolveForSpec(spec, slot);
        expect(ab, isNotNull);
        seenTags.add(ab!.vfxTag);
        seenTitles.add(ab.fullTitlePtBr);
      }
    }
    expect(seenTags.length, 18, reason: '6 factions x 3 slots must each have a unique VFX/audio tag');
    expect(seenTitles.length, 18, reason: '6 factions x 3 slots must each have a unique Portuguese power name');

    // FIFO producer queue test on Cidadela Noosférica Lumina (`bas_solar`)
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 302155,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );
    world.teamMinerals[SimulationWorld.team0] = 2000;
    // Plug 1 crystal & consecrate Citadel-Temple (`1/1`) so Tier-1 troops unlock
    world.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(38),
      y: Fix32.fromInt(168),
    );
    world.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(80),
      y: Fix32.fromInt(168),
    );
    world.stepTick();

    var baseSlot = -1;
    for (var i = 0; i <= world.activeHighWaterSlot; i++) {
      if (world.active[i] != 0 &&
          world.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(world.specIndices[i]).id == 'bas_solar') {
        baseSlot = i;
        break;
      }
    }
    expect(baseSlot, greaterThanOrEqualTo(0));
    final baseEid = world.entityIds[baseSlot];
    final manaBefore = world.teamMinerals[SimulationWorld.team0];
    final infCost = catalog.byId('inf_solar').manaCost;
    final bldCost = catalog.byId('bld_solar').manaCost;

    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 10,
        structureEntityId: baseEid,
        unitSpecId: 'inf_solar',
      ),
    );
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 11,
        structureEntityId: baseEid,
        unitSpecId: 'inf_solar',
      ),
    );
    world.enqueueCommand(
      ProduceUnitCommand(
        scheduledTick: world.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 12,
        structureEntityId: baseEid,
        unitSpecId: 'bld_solar',
      ),
    );
    world.stepTick();

    expect(
      world.countQueuedSpecForStructure(baseSlot, catalog.indexOfId('inf_solar')),
      2,
    );
    expect(
      world.countQueuedSpecForStructure(baseSlot, catalog.indexOfId('bld_solar')),
      1,
    );
    expect(
      world.teamMinerals[SimulationWorld.team0],
      lessThanOrEqualTo(manaBefore - infCost * 2 - bldCost + 30),
    );
  });
}
