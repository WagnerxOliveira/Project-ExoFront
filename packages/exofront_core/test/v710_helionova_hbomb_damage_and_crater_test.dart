import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonPath = File('../../assets/data/game_objects.json').existsSync()
        ? '../../assets/data/game_objects.json'
        : 'assets/data/game_objects.json';
    catalog = GameCatalog.fromJsonString(File(jsonPath).readAsStringSync());
  });

  SimulationWorld makeWorld({int seed = 71049}) {
    final w = SimulationWorld(
      catalog: catalog,
      seed: seed,
      mapWidth: 128,
      mapHeight: 96,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.gaiaMonster,
      enableEnemyAi: false,
    );
    w.spawnEntity(
      specId: 'hero_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(14),
      y: Fix32.fromInt(14),
    );
    w.spawnEntity(
      specId: 'hero_gaia',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(120),
      y: Fix32.fromInt(90),
    );
    return w;
  }

  /// Launches the H-bomb at (70, 40) and returns the tick-of-impact snapshot.
  ({SimulationWorld w, List<int> eids, List<int> hpBefore, List<int> hpAfter, List<double> xBefore, List<double> xAfter, List<int> blockedAtLaunch})
      detonate({int seed = 71049}) {
    final w = makeWorld(seed: seed);
    w.teamMinerals[0] = 5000;
    final reactorId = w.spawnEntity(
      specId: 'ult_solar_vance_helionova',
      teamId: 0,
      x: Fix32.fromInt(12),
      y: Fix32.fromInt(24),
      startUnderConstruction: false,
    );
    // Homing magnet exactly at ground zero: the missile locks the nearest enemy to the target point.
    w.spawnEntity(
      specId: 'mac_gaia',
      teamId: 1,
      x: Fix32.fromInt(70),
      y: Fix32.fromInt(40),
    );
    const dists = <int>[4, 14, 23, 30];
    final eids = <int>[];
    for (final d in dists) {
      final id = w.spawnEntity(
        specId: 'mac_gaia',
        teamId: 1,
        x: Fix32.fromInt(70 + d),
        y: Fix32.fromInt(40),
      );
      final s = w.findSlotByEntityId(id);
      w.hp[s] = 1000000;
      w.shield[s] = 0;
      eids.add(id);
    }
    w.enqueueCommand(
      LaunchUltimateMissileCommand(
        scheduledTick: w.currentTick + 1,
        teamId: 0,
        sequence: 1,
        reactorEntityId: reactorId,
        targetEntityId: 0,
        targetX: Fix32.fromInt(70),
        targetY: Fix32.fromInt(40),
      ),
    );
    final hpBefore = <int>[for (final id in eids) w.hp[w.findSlotByEntityId(id)]];
    final xBefore = <double>[
      for (final id in eids) w.posXRaw[w.findSlotByEntityId(id)] / Fix32.scaleFactor,
    ];
    final blockedAtLaunch = List<int>.from(w.terrainBlocked);
    var impacted = false;
    for (var t = 0; t < 900 && !impacted; t++) {
      w.stepTick();
      for (final ev in w.recentEvents) {
        if (ev.type == SimEventType.nuclearCataclysmImpact) impacted = true;
      }
    }
    expect(impacted, isTrue, reason: 'H-bomb must reach its target');
    final hpAfter = <int>[for (final id in eids) w.hp[w.findSlotByEntityId(id)]];
    final xAfter = <double>[
      for (final id in eids) w.posXRaw[w.findSlotByEntityId(id)] / Fix32.scaleFactor,
    ];
    return (w: w, eids: eids, hpBefore: hpBefore, hpAfter: hpAfter, xBefore: xBefore, xAfter: xAfter, blockedAtLaunch: blockedAtLaunch);
  }

  test('Catalog v7.1.0 carries the hydrogen-bomb 26-cell blast and 6.5-cell crater radii (checksum 748feb0c)', () {
    expect(catalog.schemaVersion, equals('7.1.0'));
    expect(catalog.checksumHex, equals('748feb0c'));
    final spec = catalog.byId('ult_solar_vance_helionova');
    expect(spec.splashRadiusMilliCells, equals(26000));
    expect(spec.craterRadiusMilliCells, equals(6500));
  });

  test('hBombDamageAtMilli follows the 3 zones exactly (2800 / 2800->950 / 950->260 / 0 beyond 26 cells)', () {
    expect(SimulationWorld.hBombDamageAtMilli(0), equals(2800));
    expect(SimulationWorld.hBombDamageAtMilli(8500), equals(2800));
    expect(SimulationWorld.hBombDamageAtMilli(17500), equals(950));
    expect(SimulationWorld.hBombDamageAtMilli(26000), equals(260));
    expect(SimulationWorld.hBombDamageAtMilli(26001), equals(0));
    expect(SimulationWorld.hBombDamageAtMilli(30000), equals(0));
    var prev = SimulationWorld.hBombDamageAtMilli(8500);
    for (var d = 8600; d <= 26000; d += 100) {
      final v = SimulationWorld.hBombDamageAtMilli(d);
      expect(v, lessThanOrEqualTo(prev), reason: 'damage must be non-increasing at $d');
      prev = v;
    }
  });

  test('Blast at 4/14/23/30 cells: zone damage ordering, knockback only in zone 2, 30 cells unharmed', () {
    final r = detonate();
    final loss = <int>[for (var i = 0; i < 4; i++) r.hpBefore[i] - r.hpAfter[i]];
    expect(loss[0], greaterThan(0));
    expect(loss[0], lessThanOrEqualTo(2800));
    expect(loss[1], greaterThan(0));
    expect(loss[1], lessThanOrEqualTo(SimulationWorld.hBombDamageAtMilli(14000)));
    expect(loss[2], greaterThan(0));
    expect(loss[2], lessThanOrEqualTo(SimulationWorld.hBombDamageAtMilli(23000)));
    expect(loss[0], greaterThan(loss[1]));
    expect(loss[1], greaterThan(loss[2]));
    expect(loss[3], equals(0), reason: '30 cells is outside the 26-cell blast');
    // Zone 1 (4 cells): no knockback; zone 2 (14 cells): pushed away from ground zero.
    expect((r.xAfter[0] - r.xBefore[0]).abs(), lessThan(0.05));
    expect(r.xAfter[1] - r.xBefore[1], greaterThan(1.0));
    expect((r.xAfter[3] - r.xBefore[3]).abs(), lessThan(0.05));
  });

  test('Deep crater: -3200 at center, terrainBlocked untouched, build-block r<5.8, residual 35 dmg per 20 ticks', () {
    final w = makeWorld();
    final placeFarBefore = w.canPlaceStructure('wal_solar', 0, 82, 40);
    final r = detonate();
    final cw = r.w;
    final blockedBefore = r.blockedAtLaunch;
    expect(cw.nuclearCraterCount, equals(1));
    expect(cw.terrainElevationMilliAtO1(70, 40), equals(SimulationWorld.nuclearCraterDepthMilli));
    expect(cw.terrainElevationMilliAtO1(70, 40), equals(-3200));
    // Rim is raised, outside the crater untouched.
    expect(cw.terrainElevationMilliAtO1(70 + 6, 40), greaterThan(0));
    expect(cw.terrainElevationMilliAtO1(70 + 12, 40), equals(0));
    for (var i = 0; i < blockedBefore.length; i++) {
      expect(cw.terrainBlocked[i], equals(blockedBefore[i]), reason: 'crater must never block terrain (cell $i)');
    }
    expect(cw.isInsideNuclearCraterBuildBlock(75, 40), isTrue);
    expect(cw.isInsideNuclearCraterBuildBlock(77, 40), isFalse);
    expect(cw.canPlaceStructure('wal_solar', 0, 73, 40), isFalse);
    expect(cw.canPlaceStructure('wal_solar', 0, 82, 40), equals(placeFarBefore));

    // Residual thermal hazard: 35 per 20 ticks inside r <= 5.5 (use the 4-cell enemy, still alive).
    final s = cw.findSlotByEntityId(r.eids[0]);
    cw.hp[s] = 1000000;
    // Keep the unit exactly 4 cells from the crater center.
    cw.posXRaw[s] = Fix32.fromInt(74).raw;
    cw.posYRaw[s] = Fix32.fromInt(40).raw;
    final hp0 = cw.hp[s];
    for (var t = 0; t < 120; t++) {
      cw.posXRaw[s] = Fix32.fromInt(74).raw;
      cw.posYRaw[s] = Fix32.fromInt(40).raw;
      cw.stepTick();
    }
    final dealt = hp0 - cw.hp[s];
    expect(dealt, greaterThan(0), reason: 'residual hazard must hurt enemies inside r <= 5.5');
    expect(dealt, lessThanOrEqualTo(35 * 7));
  });

  test('Crater is traversable: ally Sovereign enters the -3200 basin and exits to cx+10', () {
    final r = detonate();
    final w = r.w;
    // Remove every enemy combatant so only terrain (the crater) is under test.
    for (var s = 0; s <= w.activeHighWaterSlot; s++) {
      if (w.active[s] != 0 && w.teamIds[s] == 1) {
        w.posXRaw[s] = Fix32.fromInt(120).raw;
        w.posYRaw[s] = Fix32.fromInt(5).raw;
      }
    }
    final heroSlot = () {
      for (var s = 0; s <= w.activeHighWaterSlot; s++) {
        if (w.active[s] != 0 && w.teamIds[s] == 0 && catalog.byIndex(w.specIndices[s]).id == 'hero_solar') return s;
      }
      return -1;
    }();
    expect(heroSlot, greaterThanOrEqualTo(0));
    final heroId = w.entityIds[heroSlot];
    w.posXRaw[heroSlot] = Fix32.fromInt(60).raw;
    w.posYRaw[heroSlot] = Fix32.fromInt(40).raw;

    var seq = 100;
    double minElev = 0;
    var lastPos = '';
    bool reach(double tx, double ty, int maxTicks) {
      w.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: w.currentTick + 1,
          teamId: 0,
          sequence: seq++,
          entityIds: <int>[heroId],
          targetX: Fix32.fromDouble(tx),
          targetY: Fix32.fromDouble(ty),
        ),
      );
      for (var t = 0; t < maxTicks; t++) {
        w.stepTick();
        final s = w.findSlotByEntityId(heroId);
        if (s < 0) return false;
        final px = w.posXRaw[s] / Fix32.scaleFactor;
        final py = w.posYRaw[s] / Fix32.scaleFactor;
        final e = w.terrainElevationAtWorld(px, py);
        if (e < minElev) minElev = e;
        lastPos = '$px,$py hp=${w.hp[s]} minElev=$minElev';
        if ((px - tx).abs() < 1.3 && (py - ty).abs() < 1.3) return true;
      }
      return false;
    }

    expect(reach(70, 40, 700), isTrue, reason: 'Sovereign must reach the crater center ($lastPos)');
    expect(minElev, lessThan(-2.5), reason: 'unit sinks into the basin (zOffsetPx < 0)');
    expect(reach(80, 40, 700), isTrue, reason: 'Sovereign must exit to cx+10');
  });

  test('Twin simulations stay bit-identical through the H-bomb blast, knockback and crater relief', () {
    final a = detonate(seed: 4242);
    final b = detonate(seed: 4242);
    expect(a.w.stateHashHex, equals(b.w.stateHashHex));
    for (var i = 0; i < 20; i++) {
      a.w.stepTick();
      b.w.stepTick();
    }
    expect(a.w.stateHashHex, equals(b.w.stateHashHex));
  });
}
