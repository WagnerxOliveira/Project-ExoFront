import 'dart:io';

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;

  setUpAll(() {
    final jsonText = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonText);
  });

  group('v6.8.0+46 Citadel-Temples (1/1 MAX unlocked at 1+ Crystal)', () {
    test('Catalog 6.8.0|adc7834c|149 enforces requiredCrystals=1 & maxOnePerTeam=true on all 6 Citadels cleanly', () {
      expect(catalog.schemaVersion, equals('6.8.0'));
      expect(catalog.checksumHex, equals('adc7834c'));
      expect(catalog.objects.length, equals(149));

      for (final faction in FactionId.playable) {
        final fSpec = catalog.factionById(faction);
        final bas = catalog.byId(fSpec.baseSpecId);
        expect(bas.isMainBase, isTrue, reason: bas.id);
        expect(bas.requiredCrystals, equals(1), reason: bas.id);
        expect(bas.maxOnePerTeam, isTrue, reason: bas.id);
        expect(
          bas.isUltimateReactor,
          isFalse,
          reason: '${bas.id} must NOT be misclassified as subterranean ULTIMATE-Ω reactor',
        );

        final ult = catalog.byId(fSpec.ultimateReactorSpecId);
        expect(ult.isUltimateReactor, isTrue, reason: ult.id);
        expect(ult.maxOnePerTeam, isTrue, reason: ult.id);
        expect(ult.isMainBase, isFalse, reason: ult.id);
      }
    });

    test('All 6 Sovereigns start Tick 0 with Expedition (520 Mana, +4/s, 8 cap, 0 Citadels); Showcase keeps Citadel + 3 Crystals', () {
      for (final faction in FactionId.playable) {
        final fSpec = catalog.factionById(faction);
        final world = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 68001 + faction.index,
          team0Faction: faction,
          team1Faction: FactionId.phageVirus,
          enableEnemyAi: false,
        );

        expect(world.manaOfTeam(SimulationWorld.team0), equals(520));
        expect(world.teamSupplyCap[SimulationWorld.team0], equals(8));
        expect(world.teamManaPerSec[SimulationWorld.team0], equals(4));
        expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(0));
        expect(world.hasCompletedMainBase(SimulationWorld.team0), isFalse);
        expect(world.hasActiveOrUnderConstructionMainBase(SimulationWorld.team0), isFalse);
        expect(world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isFalse);
        expect(
          world.canTeamBuildSpec(SimulationWorld.team0, catalog.byId(fSpec.baseSpecId)),
          isFalse,
        );
      }

      // Showcase scenario stays intact with Citadel + 3 Crystals at Tick 0
      final showcase = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: FactionId.solarHuman,
      );
      expect(showcase.hasCompletedMainBase(SimulationWorld.team0), isTrue);
      expect(showcase.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(3));
    });

    test('ExoFrontFlameGame.centerCameraOnTeamBase focuses Sovereign Hero cleanly when no Citadel exists at Tick 0', () {
      final game = ExoFrontFlameGame(
        catalog: catalog,
        playerFaction: FactionId.solarHuman,
        enemyFaction: FactionId.axiomMachine,
        enableEnemyAi: false,
      );
      game.onGameResize(Vector2(1280, 720));
      game.centerCameraOnTeamBase(SimulationWorld.team0);

      int heroSlot = -1;
      for (var i = 0; i <= game.simWorld.activeHighWaterSlot; i++) {
        if (game.simWorld.active[i] != 0 &&
            game.simWorld.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(game.simWorld.specIndices[i]).id == 'hero_solar') {
          heroSlot = i;
          break;
        }
      }
      expect(heroSlot, greaterThanOrEqualTo(0));
      final hx = Fix32.fromRaw(game.simWorld.posXRaw[heroSlot]).toDouble();
      final hy = Fix32.fromRaw(game.simWorld.posYRaw[heroSlot]).toDouble();
      final camCx = (game.cameraOriginPx.dx + game.size.x * 0.5) / game.cellSize;
      final camCy = (game.cameraOriginPx.dy + game.size.y * 0.5) / game.cellSize;
      expect((camCx - hx).abs(), lessThan(1.5));
      expect((camCy - hy).abs(), lessThan(1.5));
    });

    test('1st Crystal unlocks 1/1 Temple; Temple consecration unlocks tech/troops; blueprint loss recovers slot while completed Temple locks permanently & stays independent of ULTIMATE-Ω', () {
      for (final faction in FactionId.playable) {
        final fSpec = catalog.factionById(faction);
        final basSpec = catalog.byId(fSpec.baseSpecId);
        final reaSpec = catalog.byId(fSpec.reactorSpecId);
        final barSpec = catalog.byId(fSpec.barracksSpecId);
        final wepSpec = catalog.byId(fSpec.tacticalWeaponSpecId);
        final mntSpec = catalog.byId(fSpec.mountSpecId);
        final ultSpec = catalog.byId(fSpec.ultimateWeaponSpecId);
        final ultReactorSpec = catalog.byId(fSpec.ultimateReactorSpecId);
        final wallSpec = catalog.byId(fSpec.wallSpecId);

        final world = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 68100 + faction.index,
          team0Faction: faction,
          team1Faction: FactionId.solarHuman,
          enableEnemyAi: false,
        );
        world.teamMinerals[SimulationWorld.team0] = 5000;

        // Spawn 1st completed Crystal
        world.spawnEntity(
          specId: fSpec.crystalSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(24),
          y: Fix32.fromInt(168),
        );
        world.stepTick();
        expect(world.pluggedCrystalsOfTeam(SimulationWorld.team0), equals(1));

        // 1+ Crystal unlocks Citadel-Temple (`1/1`) AND Walls, while Temple-gated structures/mount report waiting
        expect(world.canTeamBuildSpec(SimulationWorld.team0, basSpec), isTrue);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, wallSpec), isTrue);
        for (final gated in <GameObjectSpec>[
          reaSpec,
          barSpec,
          wepSpec,
          mntSpec,
          ultReactorSpec,
        ]) {
          expect(
            world.isSpecWaitingForTemple(SimulationWorld.team0, gated),
            isTrue,
            reason: '${gated.id} must report waiting for Temple',
          );
          expect(
            world.isSpecUnlockedForTeam(SimulationWorld.team0, gated),
            isFalse,
            reason: '${gated.id} must stay locked before Temple consecration',
          );
        }

        // Unfinished Citadel blueprint consumes active slot temporarily, then cancelling/destroying it recovers 1/1 slot!
        final bpId = world.spawnEntity(
          specId: fSpec.baseSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(38),
          y: Fix32.fromInt(168),
          startUnderConstruction: true,
        );
        expect(world.hasTeamConsumedCitadelTemple(SimulationWorld.team0), isTrue);
        expect(world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isFalse);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, basSpec), isFalse);

        final bpSlot = world.findSlotByEntityId(bpId);
        world.active[bpSlot] = 0;
        world.stepTick();
        expect(world.hasTeamConsumedCitadelTemple(SimulationWorld.team0), isFalse);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, basSpec), isTrue);

        // Complete the single Citadel-Temple (`1/1`)
        final templeId = world.spawnEntity(
          specId: fSpec.baseSpecId,
          teamId: SimulationWorld.team0,
          x: Fix32.fromInt(38),
          y: Fix32.fromInt(168),
        );
        world.stepTick();
        expect(world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isTrue);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, basSpec), isFalse);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, reaSpec), isTrue);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, barSpec), isTrue);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, wepSpec), isTrue);
        expect(world.isSpecUnlockedForTeam(SimulationWorld.team0, mntSpec), isTrue);
        expect(world.isSpecWaitingForTemple(SimulationWorld.team0, mntSpec), isFalse);
        // Independent of ULTIMATE-Ω reactor `1/1`:
        expect(world.hasTeamBuiltUltimateReactor(SimulationWorld.team0), isFalse);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, ultReactorSpec), isTrue);

        // Even if the completed Citadel-Temple is destroyed later, 1/1 Temple limit stays permanently consumed
        final templeSlot = world.findSlotByEntityId(templeId);
        world.active[templeSlot] = 0;
        world.stepTick();
        expect(world.hasTeamConsecratedCitadelTemple(SimulationWorld.team0), isTrue);
        expect(world.hasTeamConsumedCitadelTemple(SimulationWorld.team0), isTrue);
        expect(world.canTeamBuildSpec(SimulationWorld.team0, basSpec), isFalse);
        expect(world.isSpecUnlockedForTeam(SimulationWorld.team0, reaSpec), isTrue);
        expect(ultSpec.requiredCrystals, equals(3));
      }
    });

    test('AI plugs 1st Crystal and consecrates its single 1/1 Citadel-Temple; twin MatchReplay reproduces identical stateHashHex', () {
      SimulationWorld buildAiWorld() => SimulationWorld.forMap(
            catalog: catalog,
            mapId: 'terra_3021_nexus',
            seed: 680202,
            team0Faction: FactionId.solarHuman,
            team1Faction: FactionId.chromeCyborg,
            enableEnemyAi: true,
            aiTeam: SimulationWorld.team1,
            aiDifficulty: AiDifficulty.veteran,
          );

      final wA = buildAiWorld();
      final wB = buildAiWorld();
      for (var t = 0; t < 2100; t++) {
        wA.stepTick();
        wB.stepTick();
      }
      expect(wA.stateHashHex, equals(wB.stateHashHex));
      expect(wA.pluggedCrystalsOfTeam(SimulationWorld.team1), greaterThanOrEqualTo(1));
      expect(wA.hasTeamConsecratedCitadelTemple(SimulationWorld.team1), isTrue);

      var aiBaseCount = 0;
      for (var i = 0; i <= wA.activeHighWaterSlot; i++) {
        if (wA.active[i] != 0 &&
            wA.teamIds[i] == SimulationWorld.team1 &&
            catalog.byIndex(wA.specIndices[i]).isMainBase) {
          aiBaseCount++;
        }
      }
      expect(aiBaseCount, equals(1));

      final replay = MatchReplay(
        title: 'v6.8.0 Temple Lockstep Replay',
        mapId: 'terra_3021_nexus',
        mode: 'skirmish',
        playerFaction: 'solarHuman',
        enemyFaction: 'chromeCyborg',
        localTeam: SimulationWorld.team0,
        aiTeam: SimulationWorld.team1,
        aiDifficulty: AiDifficulty.veteran.id,
        enableEnemyAi: true,
        rngSeed: 680202,
        catalogChecksum: catalog.checksumHex,
        finalTick: wA.currentTick,
        finalStateHash: wA.stateHashHex,
        recordedAtIso: '2026-12-10T21:00:00Z',
        commands: List<CommandIntent>.unmodifiable(wA.recordedCommands),
      );
      final decoded = MatchReplay.fromJsonString(replay.toJsonString());
      final wReplay = buildAiWorld();
      for (final cmd in decoded.commands) {
        wReplay.enqueueCommand(cmd, recordForReplay: false);
      }
      while (wReplay.currentTick < decoded.finalTick) {
        wReplay.stepTick();
      }
      expect(wReplay.stateHashHex, equals(wA.stateHashHex));
    });
  });

  group('v6.8.0+46 2.5D Spatial Combat Audio Engine', () {
    test('Distance attenuation, profile culling (88c / 145c / >=0.26 continental floor), zoom scaling, pan [-0.85,+0.85] & logarithmic LPF [950..20000 Hz]', () {
      final audio = TacticalAudioService();
      audio.updateListener(worldX: 256.0, worldY: 168.0, cellSize: 36.0);

      final near = audio.computeSpatialMix(
        worldX: 261.0,
        worldY: 168.0,
        profile: SpatialSoundProfile.skirmishWeapon,
      );
      final mid = audio.computeSpatialMix(
        worldX: 291.0,
        worldY: 168.0,
        profile: SpatialSoundProfile.skirmishWeapon,
      );
      final far = audio.computeSpatialMix(
        worldX: 331.0,
        worldY: 168.0,
        profile: SpatialSoundProfile.skirmishWeapon,
      );
      final culledSkirmish = audio.computeSpatialMix(
        worldX: 346.0, // +90c > 88c
        worldY: 168.0,
        profile: SpatialSoundProfile.skirmishWeapon,
      );
      expect(near.culled, isFalse);
      expect(mid.culled, isFalse);
      expect(far.culled, isFalse);
      expect(near.volume, greaterThan(mid.volume));
      expect(mid.volume, greaterThan(far.volume));
      expect(near.cutoffHz, equals(20000.0));
      expect(mid.cutoffHz, lessThan(20000.0));
      expect(far.cutoffHz, inInclusiveRange(950.0, mid.cutoffHz));
      expect(culledSkirmish.culled, isTrue);
      expect(culledSkirmish.volume, equals(0.0));

      // Heavy artillery/explosion audible at 100c, culled past 145c
      final heavy100 = audio.computeSpatialMix(
        worldX: 356.0,
        worldY: 168.0,
        profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
      );
      final heavy150 = audio.computeSpatialMix(
        worldX: 406.0,
        worldY: 168.0,
        profile: SpatialSoundProfile.heavyArtilleryAndExplosion,
      );
      expect(heavy100.culled, isFalse);
      expect(heavy100.volume, greaterThan(0.05));
      expect(heavy150.culled, isTrue);

      // Continental cataclysm NEVER culled and stays >= 0.26 even 500+ cells away at min zoom (12.0 px)
      audio.updateListener(worldX: 10.0, worldY: 10.0, cellSize: 12.0);
      final cataclysm500 = audio.computeSpatialMix(
        worldX: 500.0,
        worldY: 320.0,
        profile: SpatialSoundProfile.continentalCataclysm,
      );
      expect(cataclysm500.culled, isFalse);
      expect(cataclysm500.volume, greaterThanOrEqualTo(0.26));
      expect(cataclysm500.cutoffHz, equals(950.0));

      // Zoom scaling bounds & stereo panning limits
      audio.updateListener(worldX: 256.0, worldY: 168.0, cellSize: 68.0);
      final zoomInMix = audio.computeSpatialMix(
        worldX: 256.0,
        worldY: 168.0,
        baseGain: 0.5,
      );
      audio.updateListener(worldX: 256.0, worldY: 168.0, cellSize: 12.0);
      final zoomOutMix = audio.computeSpatialMix(
        worldX: 256.0,
        worldY: 168.0,
        baseGain: 0.5,
      );
      expect(zoomInMix.volume, closeTo(0.5 * 1.12, 0.005));
      expect(zoomOutMix.volume, greaterThanOrEqualTo(0.5 * 0.76 - 0.005));
      expect(zoomInMix.volume, greaterThan(zoomOutMix.volume));

      final westPan = audio.computeSpatialMix(worldX: 200.0, worldY: 168.0);
      final eastPan = audio.computeSpatialMix(worldX: 312.0, worldY: 168.0);
      expect(westPan.pan, closeTo(-0.85, 1e-6));
      expect(eastPan.pan, closeTo(0.85, 1e-6));
    });

    test('Distance-priority throttle override (> prevGain + 0.18 && dt >= 24ms) prevents far shots muting point-blank shots', () {
      final audio = TacticalAudioService();
      final macSolar = catalog.byId('mac_solar');
      audio.updateListener(worldX: 256.0, worldY: 168.0, cellSize: 36.0, nowMs: 1000);
      final baseCount = audio.solarTankShotTriggerCount;

      // 1. Far shot (~125c away, low gain) fires cleanly
      audio.playTroopWeaponShot(macSolar, worldX: 381.0, worldY: 168.0, nowMs: 1000);
      expect(audio.solarTankShotTriggerCount, equals(baseCount + 1));

      // 2. Second far shot only 24ms later (< 110ms minGap) is throttled cleanly
      audio.playTroopWeaponShot(macSolar, worldX: 381.0, worldY: 168.0, nowMs: 1024);
      expect(audio.solarTankShotTriggerCount, equals(baseCount + 1));

      // 3. Point-blank shot at dt = 24ms overrides distance-priority threshold (> prevGain + 0.18)!
      audio.playTroopWeaponShot(macSolar, worldX: 256.0, worldY: 168.0, nowMs: 1024);
      expect(audio.solarTankShotTriggerCount, equals(baseCount + 2));

      // 4. Subsequent shot < 24ms (dt = 12ms) is always throttled to protect hardware mixer
      audio.playTroopWeaponShot(macSolar, worldX: 256.0, worldY: 168.0, nowMs: 1036);
      expect(audio.solarTankShotTriggerCount, equals(baseCount + 2));
    });

    test('16-slot hotspot ring buffer battle ambience ramps near clashes, decays away/expired (with realistic Float64List wall-clock epoch ms) & resets cleanly', () {
      final audio = TacticalAudioService();
      const int epochBaseMs = 1796936000000;

      audio.updateListener(worldX: 256.0, worldY: 168.0, cellSize: 36.0, nowMs: epochBaseMs);
      expect(audio.currentBattleProximityGain, equals(0.0));

      // Register combat bursts near camera with realistic 41-bit epoch timestamp
      audio.registerCombatHotspot(worldX: 258.0, worldY: 169.0, intensity: 1.2, nowMs: epochBaseMs);
      audio.registerCombatHotspot(worldX: 266.0, worldY: 166.0, intensity: 1.1, nowMs: epochBaseMs);
      audio.registerCombatHotspot(worldX: 274.0, worldY: 170.0, intensity: 1.0, nowMs: epochBaseMs);

      for (var step = 1; step <= 8; step++) {
        audio.updateListener(
          worldX: 256.0,
          worldY: 168.0,
          cellSize: 36.0,
          nowMs: epochBaseMs + step * 70,
        );
      }
      final nearBattleGain = audio.currentBattleProximityGain;
      expect(nearBattleGain, greaterThan(0.25));

      // Panning far away (> 145c) decays battle-proximity gain cleanly toward 0.0
      for (var step = 9; step <= 45; step++) {
        audio.updateListener(
          worldX: 40.0,
          worldY: 40.0,
          cellSize: 36.0,
          nowMs: epochBaseMs + step * 100,
        );
      }
      expect(audio.currentBattleProximityGain, equals(0.0));

      // Re-heat hotspots near (256,168), then verify hard resets on stopAll, mute, and match end
      audio.registerCombatHotspot(worldX: 256.0, worldY: 168.0, intensity: 1.4, nowMs: epochBaseMs + 6000);
      audio.registerCombatHotspot(worldX: 264.0, worldY: 168.0, intensity: 1.4, nowMs: epochBaseMs + 6000);
      for (var step = 1; step <= 6; step++) {
        audio.updateListener(
          worldX: 256.0,
          worldY: 168.0,
          nowMs: epochBaseMs + 6000 + step * 80,
        );
      }
      expect(audio.currentBattleProximityGain, greaterThan(0.20));

      audio.stopAllActiveSfxAndLoops();
      expect(audio.currentBattleProximityGain, equals(0.0));

      audio.registerCombatHotspot(worldX: 256.0, worldY: 168.0, intensity: 1.4, nowMs: epochBaseMs + 7000);
      for (var step = 1; step <= 5; step++) {
        audio.updateListener(
          worldX: 256.0,
          worldY: 168.0,
          nowMs: epochBaseMs + 7000 + step * 80,
        );
      }
      expect(audio.currentBattleProximityGain, greaterThan(0.10));
      audio.muted = true;
      expect(audio.currentBattleProximityGain, equals(0.0));

      audio.muted = false;
      audio.resetMatchAudioLock();
      audio.registerCombatHotspot(worldX: 256.0, worldY: 168.0, intensity: 1.4, nowMs: epochBaseMs + 8000);
      for (var step = 1; step <= 5; step++) {
        audio.updateListener(
          worldX: 256.0,
          worldY: 168.0,
          nowMs: epochBaseMs + 8000 + step * 80,
        );
      }
      expect(audio.currentBattleProximityGain, greaterThan(0.10));
      audio.onMatchConcluded(won: true);
      expect(audio.isMatchAudioLocked, isTrue);
      expect(audio.currentBattleProximityGain, equals(0.0));
    });
  });
}
