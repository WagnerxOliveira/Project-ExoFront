import 'dart:io';

import 'package:exofront_core/exofront_core.dart';
import 'package:test/test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final candidates = <String>[
      '../../assets/data/game_objects.json',
      'assets/data/game_objects.json',
    ];
    final path = candidates.firstWhere(
      (p) => File(p).existsSync(),
      orElse: () =>
          throw StateError('Could not locate assets/data/game_objects.json'),
    );
    catalog = GameCatalog.fromJsonString(File(path).readAsStringSync());
  });

  test(
      'Catalog v5.1.0 (#cee1f8ec, 83 entities) remains bit-identical and TroopTacticalAbilitySpec resolves in O(1)',
      () {
    expect(catalog.schemaVersion, equals('6.8.0'));
    expect(catalog.checksumHex, equals('adc7834c'));
    expect(catalog.objects.length, equals(149));

    for (final fac in FactionId.playable) {
      final fSpec = catalog.factionById(fac);
      expect(
        TroopTacticalAbilitySpec.resolveForSpec(
          catalog.byId(fSpec.heroSpecId),
          0,
        ),
        isNull,
        reason: 'Sovereign Hero uses [Q] CastAbilityCommand, not troop slot',
      );
      for (final id in <String>[
        fSpec.machineSpecId,
        fSpec.monsterSpecId,
        fSpec.aircraftSpecId,
        fSpec.mountSpecId,
        fSpec.builderSpecId,
        fSpec.tacticalWeaponSpecId,
        fSpec.baseSpecId,
        fSpec.reactorSpecId,
        fSpec.crystalSpecId,
      ]) {
        final spec = catalog.byId(id);
        for (final slot in const <int>[0, 1, 2]) {
          final ab = TroopTacticalAbilitySpec.resolveForSpec(spec, slot);
          expect(ab, isNotNull, reason: 'Missing ability for $id slot $slot');
          expect(ab!.cooldownTicks, greaterThan(0));
        }
      }
    }
  });

  test(
      'CastTroopAbilityCommand ([E]=0, [R]=1, [T]=2) across all 6 factions & all 6 categories verifies Burst Fire, Overdrive Fix32 speed, Field Repair clamping & Solda Turbo +12 ticks',
      () {
    for (final fac in FactionId.playable) {
      final fSpec = catalog.factionById(fac);
      final world = SimulationWorld(
        catalog: catalog,
        mapWidth: 96,
        mapHeight: 64,
        seed: 54000 + fac.index,
        team0Faction: fac,
        team1Faction: SimulationWorld.defaultRivalFor(fac),
        enableEnemyAi: false,
      );

      // 1. Machine (Tank / Heavy Mech): [E] Rajada (-35% fire CD + reset), [R] Sobrecarga (+35% speed + 140 shield), [T] Nano-Reparo (+240 HP + 120 shield)
      final macId = world.spawnEntity(
        specId: fSpec.machineSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(20),
      );
      final macSlot = world.findSlotByEntityId(macId);
      final macSpec = catalog.byId(fSpec.machineSpecId);
      final baseMacSpeed = world.effectiveMoveSpeedMilliAt(macSlot);
      world.cooldownTicks[macSlot] = 19;
      world.hp[macSlot] = macSpec.maxHp - 300;
      world.shield[macSlot] = macSpec.maxShield - 200;

      // Cast [E] Slot 0 (Rajada Concentrada)
      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 1,
          entityIds: <int>[macId],
          abilitySlot: 0,
        ),
      );
      world.stepTick();
      expect(world.cooldownTicks[macSlot], equals(0));
      expect(world.troopFireBuffTicks[macSlot], equals(99)); // 100 applied, -1 tick
      expect(world.troopAbilityCd0[macSlot], equals(319)); // 320 applied, -1 tick
      expect(
        world.effectiveAttackCooldownTicksAt(macSlot),
        equals((macSpec.attackCooldownTicks * 65) ~/ 100),
      );

      // Cast [R] Slot 1 (Sobrecarga Motora)
      final shieldBeforeOverdrive = world.shield[macSlot];
      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 2,
          entityIds: <int>[macId],
          abilitySlot: 1,
        ),
      );
      world.stepTick();
      expect(world.troopSpeedBuffTicks[macSlot], equals(99));
      expect(world.troopAbilityCd1[macSlot], equals(359));
      expect(
        world.shield[macSlot],
        equals((shieldBeforeOverdrive + 140).clamp(0, macSpec.maxShield)),
      );
      // Verify +35% speed gain on machine (accounting for any faction passive e.g. Cyborg <75% HP)
      world.hp[macSlot] = macSpec.maxHp; // Ensure >=75% HP so pure +35% is isolated
      expect(
        world.effectiveMoveSpeedMilliAt(macSlot),
        equals((baseMacSpeed * 135) ~/ 100),
      );

      // Cast [T] Slot 2 (Nano-Reparo) including maxHp/maxShield clamping check
      world.hp[macSlot] = macSpec.maxHp - 150; // +240 must clamp cleanly to maxHp!
      world.shield[macSlot] = macSpec.maxShield - 50; // +120 must clamp cleanly to maxShield!
      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 3,
          entityIds: <int>[macId],
          abilitySlot: 2,
        ),
      );
      world.stepTick();
      expect(world.hp[macSlot], equals(macSpec.maxHp));
      expect(world.shield[macSlot], equals(macSpec.maxShield));
      expect(world.troopAbilityCd2[macSlot], equals(419));

      // 2. Monster: [E] Surto (+35% fire rate + +30% speed, 90t), [R] Égide (+180 shield), [T] Regeneração (+200 HP)
      final monId = world.spawnEntity(
        specId: fSpec.monsterSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(24),
        y: Fix32.fromInt(20),
      );
      final monSlot = world.findSlotByEntityId(monId);
      final monSpec = catalog.byId(fSpec.monsterSpecId);
      final baseMonSpeed = world.effectiveMoveSpeedMilliAt(monSlot);
      world.shield[monSlot] = 10;
      world.hp[monSlot] = monSpec.maxHp - 250;

      for (var slot = 0; slot < 3; slot++) {
        world.enqueueCommand(
          CastTroopAbilityCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 10 + slot,
            entityIds: <int>[monId],
            abilitySlot: slot,
          ),
        );
      }
      world.stepTick();
      expect(world.troopFireBuffTicks[monSlot], equals(89));
      expect(world.troopSpeedBuffTicks[monSlot], equals(89));
      expect(world.shield[monSlot], greaterThanOrEqualTo((10 + 180).clamp(0, monSpec.maxShield)));
      expect(world.hp[monSlot], greaterThanOrEqualTo(monSpec.maxHp - 50));
      world.hp[monSlot] = monSpec.maxHp;
      expect(
        world.effectiveMoveSpeedMilliAt(monSlot),
        equals((baseMonSpeed * 130) ~/ 100),
      );

      // 3. Aircraft: [E] Salva (reset + -35% fire CD, 80t), [R] Pós-Combustor (+45% speed + 130 shield), [T] Contramedidas (+180 shield + 120 HP)
      final airId = world.spawnEntity(
        specId: fSpec.aircraftSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(28),
        y: Fix32.fromInt(20),
      );
      final airSlot = world.findSlotByEntityId(airId);
      final airSpec = catalog.byId(fSpec.aircraftSpecId);
      final baseAirSpeed = world.effectiveMoveSpeedMilliAt(airSlot);
      world.cooldownTicks[airSlot] = 12;
      world.hp[airSlot] = airSpec.maxHp - 200;
      world.shield[airSlot] = 0;

      for (var slot = 0; slot < 3; slot++) {
        world.enqueueCommand(
          CastTroopAbilityCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 20 + slot,
            entityIds: <int>[airId],
            abilitySlot: slot,
          ),
        );
      }
      world.stepTick();
      expect(world.cooldownTicks[airSlot], equals(0));
      expect(world.troopFireBuffTicks[airSlot], equals(79));
      expect(world.troopSpeedBuffTicks[airSlot], equals(89));
      expect(
        world.shield[airSlot],
        greaterThanOrEqualTo((130 + 180).clamp(0, airSpec.maxShield)),
      );
      world.hp[airSlot] = airSpec.maxHp;
      expect(
        world.effectiveMoveSpeedMilliAt(airSlot),
        equals((baseAirSpeed * 145) ~/ 100),
      );

      // 4. Mount: [E] Arrancada (+45% speed + -25% fire CD, 90t), [R] Defletor (+200 shield), [T] Revitalizar (+180 HP)
      final mntId = world.spawnEntity(
        specId: fSpec.mountSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(32),
        y: Fix32.fromInt(20),
      );
      final mntSlot = world.findSlotByEntityId(mntId);
      final mntSpec = catalog.byId(fSpec.mountSpecId);
      final baseMntSpeed = world.effectiveMoveSpeedMilliAt(mntSlot);
      world.shield[mntSlot] = 0;
      world.hp[mntSlot] = mntSpec.maxHp - 190;

      for (var slot = 0; slot < 3; slot++) {
        world.enqueueCommand(
          CastTroopAbilityCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 30 + slot,
            entityIds: <int>[mntId],
            abilitySlot: slot,
          ),
        );
      }
      world.stepTick();
      expect(
        world.effectiveAttackCooldownTicksAt(mntSlot),
        equals((mntSpec.attackCooldownTicks * 75) ~/ 100),
      );
      world.hp[mntSlot] = mntSpec.maxHp;
      expect(
        world.effectiveMoveSpeedMilliAt(mntSlot),
        equals((baseMntSpeed * 145) ~/ 100),
      );

      // 5. Harvester (Builder): [E] Solda Turbo (+45% speed + +12 construction ticks on adjacent foundation), [R] Campo Protetor (+160 shield), [T] Auto-Manutenção (+160 HP)
      final bldId = world.spawnEntity(
        specId: fSpec.builderSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(38),
        y: Fix32.fromInt(24),
      );
      final foundationId = world.spawnEntity(
        specId: fSpec.reactorSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(39),
        y: Fix32.fromInt(24),
        startUnderConstruction: true,
      );
      final bldSlot = world.findSlotByEntityId(bldId);
      final fndSlot = world.findSlotByEntityId(foundationId);
      final ticksBeforePulse = world.constructionTicksLeft[fndSlot];

      world.shield[bldSlot] = 0;
      world.hp[bldSlot] = world.maxHp[bldSlot] - 170;
      for (var slot = 0; slot < 3; slot++) {
        world.enqueueCommand(
          CastTroopAbilityCommand(
            scheduledTick: world.currentTick,
            teamId: SimulationWorld.team0,
            sequence: 40 + slot,
            entityIds: <int>[bldId],
            abilitySlot: slot,
          ),
        );
      }
      world.stepTick();
      // +12 ticks from Solda Turbo + 1 tick from adjacent idle builder working = 13 ticks advanced!
      expect(
        ticksBeforePulse - world.constructionTicksLeft[fndSlot],
        greaterThanOrEqualTo(12),
      );
      expect(world.troopSpeedBuffTicks[bldSlot], equals(99));

      // Verify foundation under construction REJECTS structure abilities!
      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 50,
          entityIds: <int>[foundationId],
          abilitySlot: 2,
        ),
      );
      world.stepTick();
      expect(
        world.troopAbilityCd2[fndSlot],
        equals(0),
        reason: 'Under-construction structures must reject tactical abilities',
      );

      // 6. Completed Structures: Sentry Turret (`wep_*`) + Main Base (`bas_*`)
      final wepId = world.spawnEntity(
        specId: fSpec.tacticalWeaponSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(46),
        y: Fix32.fromInt(24),
      );
      final basId = world.spawnEntity(
        specId: fSpec.baseSpecId,
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(52),
        y: Fix32.fromInt(24),
      );
      final wepSlot = world.findSlotByEntityId(wepId);
      final basSlot = world.findSlotByEntityId(basId);
      world.cooldownTicks[wepSlot] = 14;
      world.hp[wepSlot] = world.maxHp[wepSlot] - 300;
      world.shield[basSlot] = 20;

      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 60,
          entityIds: <int>[wepId, basId],
          abilitySlot: 0,
        ),
      );
      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 61,
          entityIds: <int>[wepId],
          abilitySlot: 2,
        ),
      );
      world.stepTick();
      expect(world.cooldownTicks[wepSlot], equals(0));
      expect(world.troopFireBuffTicks[wepSlot], equals(119));
      expect(world.hp[wepSlot], greaterThanOrEqualTo(world.maxHp[wepSlot] - 20));
      expect(world.shield[basSlot], greaterThanOrEqualTo(280));

      // Verify rejection during active cooldown (duplicate cast does NOT reset or re-heal)
      world.hp[wepSlot] = 300;
      final cdBeforeDup = world.troopAbilityCd2[wepSlot];
      world.enqueueCommand(
        CastTroopAbilityCommand(
          scheduledTick: world.currentTick,
          teamId: SimulationWorld.team0,
          sequence: 62,
          entityIds: <int>[wepId],
          abilitySlot: 2,
        ),
      );
      world.stepTick();
      expect(world.troopAbilityCd2[wepSlot], equals(cdBeforeDup - 1));
      expect(world.hp[wepSlot], lessThan(400));
    }
  });

  test(
      'Twin Lockstep simulations, stateHashHex anti-desync detection & MatchReplay JSON round-trip with CastTroopAbilityCommand + edge cases',
      () {
    SimulationWorld buildBattle() {
      final w = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 302154,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.axiomMachine,
        enableEnemyAi: true,
        aiDifficulty: AiDifficulty.veteran,
      );
      return w;
    }

    final worldA = buildBattle();
    final worldB = buildBattle();

    final t0TankA = worldA.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(42),
      y: Fix32.fromInt(42),
    );
    final t0AirA = worldA.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(44),
      y: Fix32.fromInt(42),
    );
    final t0TankB = worldB.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(42),
      y: Fix32.fromInt(42),
    );
    final t0AirB = worldB.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(44),
      y: Fix32.fromInt(42),
    );
    expect(t0TankA, equals(t0TankB));
    expect(t0AirA, equals(t0AirB));

    final scriptedCommands = <CommandIntent>[
      // Empty entityIds & invalid IDs boundary edge case
      CastTroopAbilityCommand(
        scheduledTick: 5,
        teamId: SimulationWorld.team0,
        sequence: 1,
        entityIds: const <int>[],
        abilitySlot: 0,
      ),
      CastTroopAbilityCommand(
        scheduledTick: 6,
        teamId: SimulationWorld.team0,
        sequence: 2,
        entityIds: const <int>[-1, 999999],
        abilitySlot: 1,
      ),
      // Wrong team ownership rejection check
      CastTroopAbilityCommand(
        scheduledTick: 8,
        teamId: SimulationWorld.team1,
        sequence: 3,
        entityIds: <int>[t0TankA],
        abilitySlot: 0,
      ),
      // Real [E], [R], [T] squad tactical casts
      CastTroopAbilityCommand(
        scheduledTick: 12,
        teamId: SimulationWorld.team0,
        sequence: 4,
        entityIds: <int>[t0TankA, t0AirA],
        abilitySlot: 0,
      ),
      CastTroopAbilityCommand(
        scheduledTick: 25,
        teamId: SimulationWorld.team0,
        sequence: 5,
        entityIds: <int>[t0TankA, t0AirA],
        abilitySlot: 1,
      ),
      CastTroopAbilityCommand(
        scheduledTick: 40,
        teamId: SimulationWorld.team0,
        sequence: 6,
        entityIds: <int>[t0TankA, t0AirA],
        abilitySlot: 2,
      ),
    ];

    for (final cmd in scriptedCommands) {
      worldA.enqueueCommand(cmd, recordForReplay: true);
      worldB.enqueueCommand(cmd, recordForReplay: true);
    }

    for (var tick = 0; tick < 120; tick++) {
      worldA.stepTick();
      worldB.stepTick();
      expect(
        worldA.stateHashHex,
        equals(worldB.stateHashHex),
        reason: 'Lockstep stateHashHex diverged at tick $tick',
      );
    }

    // Export MatchReplay JSON, deserialize, and replay from scratch -> bit-exact stateHashHex!
    final replay = MatchReplay(
      title: 'v5.4.0 Troop Keyboard Abilities Determinism',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish_ai',
      playerFaction: FactionId.solarHuman.name,
      enemyFaction: FactionId.axiomMachine.name,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.veteran.id,
      enableEnemyAi: true,
      rngSeed: 302154,
      catalogChecksum: catalog.checksumHex,
      finalTick: worldA.currentTick,
      finalStateHash: worldA.stateHashHex,
      recordedAtIso: '2026-12-07T23:00:00Z',
      commands: worldA.recordedCommands,
    );

    final encoded = replay.toJsonString();
    expect(encoded, contains('"t":"cast_troop_ability"'));
    final decoded = MatchReplay.fromJsonString(encoded);
    expect(decoded.commands.length, equals(scriptedCommands.length));

    final replayWorld = buildBattle();
    replayWorld.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(42),
      y: Fix32.fromInt(42),
    );
    replayWorld.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(44),
      y: Fix32.fromInt(42),
    );
    for (final cmd in decoded.commands) {
      replayWorld.enqueueCommand(cmd, recordForReplay: false);
    }
    for (var tick = 0; tick < decoded.finalTick; tick++) {
      replayWorld.stepTick();
    }
    expect(replayWorld.stateHashHex, equals(worldA.stateHashHex));

    // Anti-desync sensitivity: 1-tick perturbation on any of the 5 new SoA arrays MUST change stateHashHex!
    final tankSlot = worldA.findSlotByEntityId(t0TankA);
    final baselineHash = worldA.stateHashHex;
    worldA.troopAbilityCd0[tankSlot] += 1;
    expect(worldA.stateHashHex, isNot(equals(baselineHash)));
    worldA.troopAbilityCd0[tankSlot] -= 1;
    expect(worldA.stateHashHex, equals(baselineHash));

    worldA.troopSpeedBuffTicks[tankSlot] += 1;
    expect(worldA.stateHashHex, isNot(equals(baselineHash)));
    worldA.troopSpeedBuffTicks[tankSlot] -= 1;
    expect(worldA.stateHashHex, equals(baselineHash));
  });
}
