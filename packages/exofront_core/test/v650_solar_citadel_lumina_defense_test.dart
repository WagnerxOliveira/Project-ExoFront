import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

int _spawnSlot(
  SimulationWorld w, {
  required String specId,
  required int teamId,
  required Fix32 x,
  required Fix32 y,
  bool startUnderConstruction = false,
}) {
  final id = w.spawnEntity(
    specId: specId,
    teamId: teamId,
    x: x,
    y: y,
    startUnderConstruction: startUnderConstruction,
  );
  return w.findSlotByEntityId(id);
}

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonPath = File('../../assets/data/game_objects.json').existsSync()
        ? '../../assets/data/game_objects.json'
        : 'assets/data/game_objects.json';
    catalog = GameCatalog.fromJsonString(File(jsonPath).readAsStringSync());
  });

  SimulationWorld makeBlankWorld({int seed = 65043}) {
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
      x: Fix32.fromInt(114),
      y: Fix32.fromInt(82),
    );
    return w;
  }

  test('Catalog v6.5.0|eb81e3c9|149 upgrades ONLY bas_solar and preserves producesIds & other 5 Citadels', () {
    expect(catalog.schemaVersion, equals('6.8.0'));
    expect(catalog.checksumHex, equals('adc7834c'));
    expect(catalog.objects.length, equals(149));

    final solarBase = catalog.byId('bas_solar');
    expect(solarBase.attackDamage, equals(120));
    expect(solarBase.attackRangeMilliCells, equals(11500));
    expect(solarBase.sightRangeMilliCells, equals(13000));
    expect(solarBase.attackCooldownTicks, equals(20));
    expect(solarBase.collisionRadiusMilliCells, equals(1750));
    expect(solarBase.maxHp, equals(2600));
    expect(solarBase.maxShield, equals(600));
    expect(solarBase.armor, equals(5));
    expect(solarBase.manaCost, equals(320));
    expect(solarBase.manaPerSec, equals(6));
    expect(solarBase.supplyProvided, equals(16));
    expect(solarBase.buildTicks, equals(440));
    expect(solarBase.isMainBase, isTrue);
    expect(solarBase.isResourceDropoff, isTrue);
    expect(
      solarBase.producesIds,
      equals(const <String>[
        'bld_solar',
        'mon_solar',
        'mac_solar',
        'air_solar',
        'inf_solar',
        'veh_solar',
      ]),
    );

    // Other 5 Sovereign Citadels MUST remain untouched!
    for (final otherId in const <String>[
      'bas_axiom',
      'bas_cyborg',
      'bas_alien',
      'bas_gaia',
      'bas_virus',
    ]) {
      final other = catalog.byId(otherId);
      expect(other.attackDamage, lessThan(100), reason: '$otherId must stay untouched');
      expect(other.attackRangeMilliCells, lessThan(10000), reason: '$otherId must stay untouched');
      expect(other.collisionRadiusMilliCells, equals(1750));
    }
  });

  test('bas_solar engages up to 4 distinct targets across 4 distinct spheres (0..3), ignoring 5th/out-of-range & locking hull facing', () {
    final w = makeBlankWorld();
    final baseSlot = _spawnSlot(
      w,
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(64),
      y: Fix32.fromInt(48),
    );
    w.stepTick(); // Prime initial Fog of War (`sightRange: 13.0`) around bas_solar
    final initFacingX = w.facingXRaw[baseSlot];
    final initFacingY = w.facingYRaw[baseSlot];

    // 4 closer enemies arranged around N, E, S, W at distance 9.0 cells
    final eN = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromInt(39));
    final eE = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(73), y: Fix32.fromInt(48));
    final eS = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromInt(57));
    final eW = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(55), y: Fix32.fromInt(48));
    // 5th farther enemy still inside 11.5 cells (distance 11.0)
    final e5 = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(75), y: Fix32.fromInt(48));
    // 6th enemy outside 11.5 cells (distance 12.2)
    final eOut = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromDouble(76.2), y: Fix32.fromInt(48));

    for (final s in <int>[eN, eE, eS, eW, e5, eOut]) {
      w.shield[s] = 0;
      w.hp[s] = 1000;
      w.maxHp[s] = 1000;
    }

    w.stepTick();
    final arcs = w.recentEvents
        .where((e) => e.type == SimEventType.citadelVoltaicArc)
        .toList();
    expect(arcs.length, equals(4));

    final emitters = arcs.map((e) => e.emitterIndex).toSet();
    expect(emitters, equals(<int>{0, 1, 2, 3}));

    final hitIds = arcs.map((e) => e.targetEntityId).toSet();
    expect(
      hitIds,
      equals(<int>{w.entityIds[eN], w.entityIds[eE], w.entityIds[eS], w.entityIds[eW]}),
    );
    expect(w.hp[e5], equals(1000));
    expect(w.hp[eOut], equals(1000));
    expect(w.cooldownTicks[baseSlot], equals(20));

    // Architectural hull facing MUST stay locked (never spin to aim)
    expect(w.facingXRaw[baseSlot], equals(initFacingX));
    expect(w.facingYRaw[baseSlot], equals(initFacingY));
  });

  test('Fewer than 4 targets fires strictly 1 discharge per target & breaks distance ties by ascending entityId', () {
    final w = makeBlankWorld();
    _spawnSlot(
      w,
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(64),
      y: Fix32.fromInt(48),
    );
    w.stepTick(); // Prime Fog of War around bas_solar
    final a = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(74), y: Fix32.fromInt(48));
    final b = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(54), y: Fix32.fromInt(48));
    w.shield[a] = 0;
    w.shield[b] = 0;
    w.hp[a] = 800;
    w.hp[b] = 800;

    w.stepTick();
    final arcs = w.recentEvents
        .where((e) => e.type == SimEventType.citadelVoltaicArc)
        .toList();
    expect(arcs.length, equals(2));
    expect(w.hp[a], equals(680));
    expect(w.hp[b], equals(680));
    expect(arcs.map((e) => e.emitterIndex).toSet().length, equals(2));

    // Distance tie-breaker across 5 equidistant enemies at exactly 10.0 cells (picks lowest 4 entityIds)
    final wTie = makeBlankWorld(seed: 999);
    _spawnSlot(wTie, specId: 'bas_solar', teamId: SimulationWorld.team0, x: Fix32.fromInt(64), y: Fix32.fromInt(48));
    wTie.stepTick(); // Prime Fog of War around bas_solar
    final ids = <int>[];
    for (final off in const <(int, int)>[(10, 0), (-10, 0), (0, 10), (0, -10), (6, 8)]) {
      final s = _spawnSlot(
        wTie,
        specId: 'inf_gaia',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(64 + off.$1),
        y: Fix32.fromInt(48 + off.$2),
      );
      wTie.shield[s] = 0;
      wTie.hp[s] = 800;
      ids.add(wTie.entityIds[s]);
    }
    wTie.stepTick();
    final tieArcs = wTie.recentEvents
        .where((e) => e.type == SimEventType.citadelVoltaicArc)
        .toList();
    expect(tieArcs.length, equals(4));
    expect(tieArcs.map((e) => e.targetEntityId).toSet(), equals(ids.take(4).toSet()));
  });

  test('Exact Fix32 damage tiers: 120 base, 135 CRIT (1.125x), and 145 CRIT (1.2083x) bypassing kinetic armor', () {
    final w = makeBlankWorld();
    _spawnSlot(
      w,
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(64),
      y: Fix32.fromInt(48),
    );
    w.stepTick(); // Prime Fog of War around bas_solar
    // 1. Light enemy in outer ring (dist = 9.5 > 7.5) -> 120 non-crit
    final lightOuter = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromDouble(73.5), y: Fix32.fromInt(48));
    // 2. Light enemy in inner zone (dist = 5.5 <= 7.5) -> 135 CRIT
    final lightInner = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromDouble(58.5), y: Fix32.fromInt(48));
    // 3. Mechanized armored enemy in outer ring (dist = 9.5 > 7.5) -> 135 CRIT
    final mechOuter = _spawnSlot(w, specId: 'mac_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromDouble(38.5));
    // 4. Mechanized armored enemy in inner zone (dist = 5.5 <= 7.5) -> 145 CRIT
    final mechInner = _spawnSlot(w, specId: 'mac_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromDouble(53.5));

    for (final s in <int>[lightOuter, lightInner, mechOuter, mechInner]) {
      w.shield[s] = 0;
      w.hp[s] = 1000;
      w.maxHp[s] = 1000;
    }

    w.stepTick();
    final byTarget = <int, SimVfxEvent>{
      for (final ev in w.recentEvents.where((e) => e.type == SimEventType.citadelVoltaicArc))
        ev.targetEntityId: ev,
    };

    expect(byTarget[w.entityIds[lightOuter]]!.amount, equals(120));
    expect(byTarget[w.entityIds[lightOuter]]!.isCritical, isFalse);
    expect(w.hp[lightOuter], equals(880));

    expect(byTarget[w.entityIds[lightInner]]!.amount, equals(135));
    expect(byTarget[w.entityIds[lightInner]]!.isCritical, isTrue);
    expect(w.hp[lightInner], equals(865));

    expect(byTarget[w.entityIds[mechOuter]]!.amount, equals(135));
    expect(byTarget[w.entityIds[mechOuter]]!.isCritical, isTrue);
    expect(w.hp[mechOuter], equals(865));

    expect(byTarget[w.entityIds[mechInner]]!.amount, equals(145));
    expect(byTarget[w.entityIds[mechInner]]!.isCritical, isTrue);
    expect(w.hp[mechInner], equals(855));
    expect(SimulationWorld.solarCitadelCritTier2Damage, equals(145));
  });

  test('Unstarted blueprints and unfinished bas_solar scaffolds NEVER fire voltaic arcs', () {
    final w = makeBlankWorld();
    final bp = _spawnSlot(
      w,
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(64),
      y: Fix32.fromInt(48),
      startUnderConstruction: true,
    );
    w.constructionStarted[bp] = 0; // unstarted blueprint
    final foe = _spawnSlot(w, specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(69), y: Fix32.fromInt(48));
    w.spawnEntity(specId: 'bld_solar', teamId: SimulationWorld.team0, x: Fix32.fromInt(69), y: Fix32.fromInt(44));
    w.shield[foe] = 0;
    w.hp[foe] = 800;

    w.stepTick();
    expect(w.recentEvents.where((e) => e.type == SimEventType.citadelVoltaicArc), isEmpty);
    expect(w.hp[foe], equals(800));

    // Started but unfinished scaffold
    w.constructionStarted[bp] = 1;
    w.stepTick();
    expect(w.recentEvents.where((e) => e.type == SimEventType.citadelVoltaicArc), isEmpty);
    expect(w.hp[foe], equals(800));
  });

  test('Respects O(1) mutual tall-brush stealth: concealed enemy is ignored until an ally enters the same brush', () {
    final w = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      seed: 65077,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.gaiaMonster,
      enableEnemyAi: false,
    );
    w.spawnEntity(specId: 'hero_solar', teamId: SimulationWorld.team0, x: Fix32.fromInt(20), y: Fix32.fromInt(20));
    w.spawnEntity(specId: 'hero_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(480), y: Fix32.fromInt(310));

    final (bx, by) = w.stealthBrushCenterWorld(0);
    _spawnSlot(
      w,
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromDouble(bx - 7.5),
      y: Fix32.fromDouble(by),
    );
    final hidden = _spawnSlot(
      w,
      specId: 'inf_gaia',
      teamId: SimulationWorld.team1,
      x: Fix32.fromDouble(bx),
      y: Fix32.fromDouble(by),
    );
    w.shield[hidden] = 0;
    w.hp[hidden] = 900;
    w.syncStealthBrushes();

    w.stepTick();
    expect(w.recentEvents.where((e) => e.type == SimEventType.citadelVoltaicArc), isEmpty);
    expect(w.hp[hidden], equals(900));

    // Move an allied scout builder into the exact same stealth brush -> reveals hidden enemy!
    w.spawnEntity(
      specId: 'bld_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromDouble(bx + 0.5),
      y: Fix32.fromDouble(by),
    );
    w.syncStealthBrushes();
    var struck = false;
    for (var t = 0; t < 6; t++) {
      w.stepTick();
      if (w.recentEvents.any((e) =>
          e.type == SimEventType.citadelVoltaicArc &&
          e.targetEntityId == w.entityIds[hidden])) {
        struck = true;
        break;
      }
    }
    expect(struck, isTrue);
    expect(w.hp[hidden], lessThan(900));
  });

  test('Twin Lockstep determinism: stateHashHex & MatchReplay round-trip stay bit-identical across multi-sphere volleys', () {
    SimulationWorld buildScenario() {
      final w = makeBlankWorld(seed: 65099);
      w.spawnEntity(specId: 'bas_solar', teamId: SimulationWorld.team0, x: Fix32.fromInt(64), y: Fix32.fromInt(48));
      w.spawnEntity(specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(73), y: Fix32.fromInt(48));
      w.spawnEntity(specId: 'mac_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(58), y: Fix32.fromInt(48));
      w.spawnEntity(specId: 'mac_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromInt(38));
      w.spawnEntity(specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromInt(54));
      return w;
    }

    final wA = buildScenario();
    final wB = buildScenario();
    for (var t = 0; t < 45; t++) {
      wA.stepTick();
      wB.stepTick();
    }
    expect(wA.stateHashHex, equals(wB.stateHashHex));
    expect(wA.teamDamageByDefense[SimulationWorld.team0], greaterThan(0));

    final replayJson = MatchReplay(
      title: 'v6.5.0 Solar Citadel Lumina Test',
      mapId: 'custom_128x96',
      mode: 'duel',
      playerFaction: 'solarHuman',
      enemyFaction: 'gaiaMonster',
      localTeam: 0,
      aiTeam: 1,
      aiDifficulty: 'recruit',
      enableEnemyAi: false,
      rngSeed: 65099,
      catalogChecksum: catalog.checksumHex,
      finalTick: wA.currentTick,
      finalStateHash: wA.stateHashHex,
      recordedAtIso: '2026-12-10T15:30:00Z',
      commands: wA.recordedCommands,
    ).toJsonString();
    final decoded = MatchReplay.fromJsonString(replayJson);
    expect(decoded.catalogChecksum, equals('adc7834c'));
    expect(decoded.finalStateHash, equals(wB.stateHashHex));
  });
}
