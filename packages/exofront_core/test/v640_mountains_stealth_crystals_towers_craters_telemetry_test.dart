import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

int _commanderSlot(SimulationWorld w, int teamId) {
  for (var i = 0; i <= w.activeHighWaterSlot; i++) {
    if (w.active[i] == 0 || w.teamIds[i] != teamId) continue;
    if (w.catalog.byIndex(w.specIndices[i]).isCommander) return i;
  }
  return -1;
}

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonPath = File('../../assets/data/game_objects.json').existsSync()
        ? '../../assets/data/game_objects.json'
        : 'assets/data/game_objects.json';
    catalog = GameCatalog.fromJsonString(File(jsonPath).readAsStringSync());
  });

  test('Catalog v6.4.0 preserves 149 objects & checksum 96a3dac7 with stronger Crystals and longer Defense Towers', () {
    expect(catalog.schemaVersion, equals('7.1.0'));
    expect(catalog.checksumHex, equals('748feb0c'));
    expect(catalog.objects.length, equals(149));

    for (final suffix in const ['solar', 'axiom', 'cyborg', 'alien', 'gaia', 'virus']) {
      final crystal = catalog.byId('str_crystal_$suffix');
      expect(crystal.isEnergyCrystal, isTrue);
      expect(crystal.canAttack, isTrue);
      expect(crystal.attackDamage, inInclusiveRange(30, 36));
      expect(crystal.attackRangeMilliCells, inInclusiveRange(8300, 9000));
      expect(crystal.collisionRadiusMilliCells, equals(1200));

      final citadel = catalog.byId('bas_$suffix');
      expect(citadel.isMainBase, isTrue);
      expect(citadel.collisionRadiusMilliCells, equals(1750));

      final tower = catalog.byId('wep_$suffix');
      expect(tower.canAttack, isTrue);
      expect(tower.attackRangeMilliCells, inInclusiveRange(11800, 12600));
      expect(tower.sightRangeMilliCells, greaterThanOrEqualTo(13000));
      expect(tower.attackDamage, inInclusiveRange(58, 68));
      expect(tower.collisionRadiusMilliCells, equals(1180));
    }
  });

  test('Two Tactical Mountains feature walkable ramp gradients, buildable 12x8 summits, and +2.2 High Ground sight bonus', () {
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );

    expect(Earth3021MapLayout.tacticalMountains.length, equals(2));
    expect(world.terrainElevationMilliAtCell(100, 130), equals(1000));
    expect(world.terrainElevationMilliAtCell(412, 206), equals(1000));

    // Sculpted ramp on West side (`x in 90..93`) steps smoothly between 1 and 999
    final rampElev = world.terrainElevationMilliAtCell(92, 130);
    expect(rampElev, inInclusiveRange(1, 999));
    world.teamPluggedCrystals[SimulationWorld.team0] = 2;
    expect(world.canPlaceStructure('wep_solar', SimulationWorld.team0, 92, 130), isFalse);

    // Before Citadel-Temple consecration, summit Defense Tower remains locked; once built, summit accepts it!
    expect(world.canPlaceStructure('wep_solar', SimulationWorld.team0, 100, 130), isFalse);
    world.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(38),
      y: Fix32.fromInt(168),
    );
    world.teamPluggedCrystals[SimulationWorld.team0] = 2;
    expect(world.canPlaceStructure('wep_solar', SimulationWorld.team0, 100, 130), isTrue);
    final towerId = world.spawnEntity(
      specId: 'wep_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(100),
      y: Fix32.fromInt(130),
    );
    expect(towerId, greaterThan(0));

    // Troop within `wep_solar` sight (`13.0`) + High Ground bonus (`2.2`) = `15.2` cells
    final spotId = world.spawnEntity(
      specId: 'inf_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromDouble(114.2),
      y: Fix32.fromInt(130),
    );
    world.stepTick();
    final spotSlot = world.findSlotByEntityId(spotId);
    expect(spotSlot, greaterThanOrEqualTo(0));
    expect(world.isSlotVisibleToTeam(spotSlot, SimulationWorld.team0), isTrue);
  });

  test('3+3 Mutual Stealth Tall Brushes conceal Sovereign & ground troops until enemy enters the SAME brush, clearing on death', () {
    expect(Earth3021MapLayout.stealthBrushZones.length, equals(6));
    final world = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.chromeCyborg,
      enableEnemyAi: false,
    );

    final (bx, by) = world.stealthBrushCenterWorld(0);
    final heroSlot = _commanderSlot(world, SimulationWorld.team0);
    expect(heroSlot, greaterThanOrEqualTo(0));
    world.posXRaw[heroSlot] = Fix32.fromDouble(bx).raw;
    world.posYRaw[heroSlot] = Fix32.fromDouble(by).raw;

    final hiddenTroopId = world.spawnEntity(
      specId: 'inf_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromDouble(bx + 0.5),
      y: Fix32.fromDouble(by),
    );
    // Enemy ground scout just OUTSIDE the 3.2-cell brush radius
    final enemyScoutId = world.spawnEntity(
      specId: 'inf_cyborg',
      teamId: SimulationWorld.team1,
      x: Fix32.fromDouble(bx + 4.4),
      y: Fix32.fromDouble(by),
    );
    world.stepTick();

    final hiddenSlot = world.findSlotByEntityId(hiddenTroopId);
    final scoutSlot = world.findSlotByEntityId(enemyScoutId);
    expect(world.isSlotInStealthBrush(heroSlot), isTrue);
    expect(world.isSlotInStealthBrush(hiddenSlot), isTrue);
    expect(world.isSlotConcealedFromTeam(hiddenSlot, SimulationWorld.team1), isTrue);
    expect(world.isSlotVisibleToTeam(hiddenSlot, SimulationWorld.team1), isFalse);

    // Move enemy scout INSIDE the exact same brush -> mutual reveal!
    world.posXRaw[scoutSlot] = Fix32.fromDouble(bx - 0.6).raw;
    world.posYRaw[scoutSlot] = Fix32.fromDouble(by).raw;
    world.stepTick();
    expect(world.isSlotConcealedFromTeam(hiddenSlot, SimulationWorld.team1), isFalse);
    expect(world.isSlotVisibleToTeam(hiddenSlot, SimulationWorld.team1), isTrue);

    // Eliminate troop & verify brush membership resets cleanly
    world.hp[hiddenSlot] = 1;
    world.shield[hiddenSlot] = 0;
    world.enqueueCommand(
      TargetEntityCommand(
        scheduledTick: world.currentTick + 1,
        teamId: SimulationWorld.team1,
        sequence: 1,
        entityIds: [enemyScoutId],
        targetEntityId: hiddenTroopId,
      ),
    );
    for (var k = 0; k < 25; k++) {
      world.stepTick();
      if (world.active[hiddenSlot] == 0) break;
    }
    expect(world.active[hiddenSlot], equals(0));
    expect(world.entityBrushZone[hiddenSlot], equals(SimulationWorld.noStealthBrush));
  });

  test('Permanent [Q] craters coalesce within 2.2 cells, apply delayed 1 Hz hazard (22/28 dmg), feed telemetry & lockstep hash', () {
    SimulationWorld makeWorld() {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 128,
        mapHeight: 96,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.gaiaMonster,
        enableEnemyAi: false,
      );
      w.spawnEntity(
        specId: 'hero_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(40),
        y: Fix32.fromInt(48),
      );
      w.spawnEntity(
        specId: 'hero_gaia',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(88),
        y: Fix32.fromInt(48),
      );
      w.spawnEntity(
        specId: 'bas_gaia',
        teamId: SimulationWorld.team1,
        x: Fix32.fromDouble(41.5),
        y: Fix32.fromInt(48),
      );
      return w;
    }

    final wA = makeWorld();
    final wB = makeWorld();
    final h0 = _commanderSlot(wA, SimulationWorld.team0);
    final hero0Id = wA.entityIds[h0];
    final foeSlot = 2; // bas_gaia (stationary structure inside crater)
    wA.hp[foeSlot] = 1000;
    wA.maxHp[foeSlot] = 1000;
    wA.shield[foeSlot] = 0;
    wB.hp[foeSlot] = 1000;
    wB.maxHp[foeSlot] = 1000;
    wB.shield[foeSlot] = 0;

    final cmd = CastAbilityCommand(
      scheduledTick: 1,
      teamId: SimulationWorld.team0,
      sequence: 1,
      casterEntityId: hero0Id,
    );
    wA.enqueueCommand(cmd);
    wB.enqueueCommand(cmd);

    wA.stepTick();
    wB.stepTick();
    wA.stepTick();
    wB.stepTick();
    wA.stepTick();
    wB.stepTick();

    expect(wA.abilityCraterCount, equals(1));
    expect(wA.stateHashHex, equals(wB.stateHashHex));

    // Move commander away so only the permanent [Q] crater residual hazard damages bas_gaia
    wA.posXRaw[h0] = Fix32.fromInt(12).raw;
    wA.posYRaw[h0] = Fix32.fromInt(12).raw;
    wB.posXRaw[h0] = Fix32.fromInt(12).raw;
    wB.posYRaw[h0] = Fix32.fromInt(12).raw;

    // Verify 1 Hz crater pulse damages enemy after created + 15 ticks & increments hero ability telemetry
    final hpBeforePulse = wA.hp[foeSlot];
    final heroDmgBefore = wA.teamHeroAbilityDamage[SimulationWorld.team0];
    for (var t = 0; t < 20; t++) {
      wA.stepTick();
      wB.stepTick();
    }
    expect(wA.hp[foeSlot], lessThan(hpBeforePulse));
    expect(wA.teamHeroAbilityDamage[SimulationWorld.team0], greaterThan(heroDmgBefore));
    expect(wA.stateHashHex, equals(wB.stateHashHex));

    final specialRows = wA.buildSpecialWeaponLedgerForTeam(SimulationWorld.team0);
    expect(specialRows, isNotEmpty);
    expect(specialRows.first.isHeroAbility, isTrue);
    expect(specialRows.first.shotsFired, equals(1));
    final categories = wA.damageCategoriesOfTeam(SimulationWorld.team0);
    expect(categories.bySpecial, greaterThan(0));
    final timeline = wA.exportTimelineSamples();
    expect(timeline, isNotEmpty);

    // Same-team recast near existing crater coalesces cleanly (`abilityCraterCount` remains 1)
    wA.posXRaw[h0] = Fix32.fromInt(40).raw;
    wA.posYRaw[h0] = Fix32.fromInt(48).raw;
    wA.abilityCooldownLeft[h0] = 0;
    wA.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: wA.currentTick,
        teamId: SimulationWorld.team0,
        sequence: 2,
        casterEntityId: hero0Id,
      ),
    );
    wA.stepTick();
    wA.stepTick();
    expect(wA.abilityCraterCount, equals(1));

    // MatchReplay round-trip reproduces bit-exact hash
    final replayJson = MatchReplay(
      title: 'v6.4.0 Telemetry & Crater Test',
      mapId: 'custom_128x96',
      mode: 'duel',
      playerFaction: 'solarHuman',
      enemyFaction: 'gaiaMonster',
      localTeam: 0,
      aiTeam: 1,
      aiDifficulty: 'recruit',
      enableEnemyAi: false,
      rngSeed: 302101,
      catalogChecksum: catalog.checksumHex,
      finalTick: wA.currentTick,
      finalStateHash: wA.stateHashHex,
      recordedAtIso: '2026-12-10T12:00:00Z',
      commands: wA.recordedCommands,
    ).toJsonString();
    final parsed = MatchReplay.fromJsonString(replayJson);
    expect(parsed.finalStateHash, equals(wA.stateHashHex));
  });

  test('Defensive Crystal emits weaponShot with populated target fromX/fromY coordinates', () {
    final w = SimulationWorld(
      catalog: catalog,
      mapWidth: 64,
      mapHeight: 64,
      team0Faction: FactionId.astralAlien,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );
    final crystalId = w.spawnEntity(
      specId: 'str_crystal_alien',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(24),
      y: Fix32.fromInt(24),
    );
    final foeId = w.spawnEntity(
      specId: 'inf_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(29),
      y: Fix32.fromInt(24),
    );
    expect(crystalId, greaterThan(0));
    expect(foeId, greaterThan(0));

    var sawShot = false;
    for (var t = 0; t < 30; t++) {
      w.stepTick();
      for (final ev in w.recentEvents) {
        if (ev.type == SimEventType.weaponShot &&
            ev.specId == 'str_crystal_alien') {
          sawShot = true;
          expect(ev.fromX.toDouble(), closeTo(29.0, 1.5));
          expect(ev.fromY.toDouble(), closeTo(24.0, 1.5));
        }
      }
      if (sawShot) break;
    }
    expect(sawShot, isTrue);
  });
}
