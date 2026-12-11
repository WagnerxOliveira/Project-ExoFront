import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/match_download_service.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/widgets/post_match_dossier_overlay.dart';
import 'package:exofront/src/ui/widgets/tactical_analog_clock.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadBundledFonts() async {
  final families = <String, List<String>>{
    'Orbitron': <String>[
      'assets/fonts/Orbitron-Bold.ttf',
      'assets/fonts/Orbitron-Black.ttf',
    ],
    'Rajdhani': <String>[
      'assets/fonts/Rajdhani-Medium.ttf',
      'assets/fonts/Rajdhani-SemiBold.ttf',
      'assets/fonts/Rajdhani-Bold.ttf',
    ],
    'JetBrainsMono': <String>[
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-Bold.ttf',
    ],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final p in entry.value) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      }
    }
    await loader.load();
  }
}

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final raw = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(raw);
    expect(catalog.checksumHex, equals('adc7834c'));
  });

  test(
    'v6.2.0 Core: 99-troop strategic logistics cap, FIFO queue depth > 6 up to 99, 3-tier upkeep, coop multi-builder build & forge boost, Obelisco guided missile flight & match-end recentEvents clear + determinism',
    () {
      SimulationWorld makeWorld() {
        final w = SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 620040,
          team0Faction: FactionId.solarHuman,
          team1Faction: FactionId.phageVirus,
          enableEnemyAi: false,
        );
        w.teamMinerals[0] = 90000;
        return w;
      }

      final w = makeWorld();
      final wMirror = makeWorld();

      // 1. Initial cap starts at 20 (NOT stalled at 6!)
      // 1. Initial cap starts at 8 during Sovereign Expedition before Citadel-Temple consecration
      expect(w.teamSupplyCap[0], equals(SimulationWorld.sovereignExpeditionBaseTroopCap));
      expect(SimulationWorld.maxTroopsPerTeam, equals(99));
      expect(SimulationWorld.maxProdQueue, equals(98));

      // Consecrate 1/1 Citadel-Temple (`bas_solar`) and expand infrastructure until hard cap clamps exactly at 99
      w.spawnEntity(
        specId: 'bas_solar',
        teamId: 0,
        x: Fix32.fromInt(36),
        y: Fix32.fromInt(44),
        startUnderConstruction: false,
      );
      w.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: 0,
        x: Fix32.fromInt(40),
        y: Fix32.fromInt(48),
        startUnderConstruction: false,
      );
      for (var k = 0; k < 7; k++) {
        w.spawnEntity(
          specId: 'rea_solar',
          teamId: 0,
          x: Fix32.fromInt(42 + k * 4),
          y: Fix32.fromInt(42),
          startUnderConstruction: false,
        );
      }
      expect(w.teamSupplyCap[0], equals(99));

      // 2. Enqueue 18 builders in FIFO order (> old limit of 6!) in a single base structure
      var baseId = 0;
      for (var i = 0; i <= w.activeHighWaterSlot; i++) {
        if (w.active[i] != 0 &&
            w.teamIds[i] == 0 &&
            catalog.byIndex(w.specIndices[i]).isMainBase) {
          baseId = w.entityIds[i];
          break;
        }
      }
      expect(baseId, greaterThan(0));
      for (var q = 0; q < 18; q++) {
        w.enqueueCommand(
          ProduceUnitCommand(
            scheduledTick: 1,
            teamId: 0,
            sequence: 100 + q,
            structureEntityId: baseId,
            unitSpecId: 'bld_solar',
          ),
        );
      }
      w.stepTick();
      w.stepTick();
      expect(w.teamQueuedTroopCount[0], equals(18));
      final baseSlot = w.findSlotByEntityId(baseId);
      expect(
        w.countQueuedSpecForStructure(baseSlot, catalog.indexOfId('bld_solar')),
        equals(18),
      );

      // 3. Deterministic 3-tier upkeep checks
      expect(SimulationWorld.upkeepPercentForTroopCount(10), equals(100));
      expect(SimulationWorld.upkeepPercentForTroopCount(35), equals(100));
      expect(SimulationWorld.upkeepPercentForTroopCount(36), equals(85));
      expect(SimulationWorld.upkeepPercentForTroopCount(68), equals(85));
      expect(SimulationWorld.upkeepPercentForTroopCount(69), equals(70));
      expect(SimulationWorld.upkeepPercentForTroopCount(99), equals(70));

      // Spawn active troops to hit heavy upkeep (85%) and confirm Mana/s reduction + cap at 99
      for (var n = 0; n < 40; n++) {
        w.spawnEntity(
          specId: 'bld_solar',
          teamId: 0,
          x: Fix32.fromInt(48 + (n % 10) * 2),
          y: Fix32.fromInt(52 + (n ~/ 10) * 2),
        );
      }
      expect(w.teamUpkeepPercent[0], equals(85));
      expect(w.teamManaPerSec[0], lessThan(w.teamBaseManaPerSec[0]));

      // 4. Cooperative BuildStructureCommand with helperEntityIds assigns ALL helpers immediately
      wMirror.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: 0,
        x: Fix32.fromInt(36),
        y: Fix32.fromInt(48),
      );
      wMirror.spawnEntity(
        specId: 'bas_solar',
        teamId: 0,
        x: Fix32.fromInt(32),
        y: Fix32.fromInt(44),
        startUnderConstruction: false,
      );
      final b1 = wMirror.spawnEntity(
        specId: 'bld_solar',
        teamId: 0,
        x: Fix32.fromInt(58),
        y: Fix32.fromInt(74),
      );
      final b2 = wMirror.spawnEntity(
        specId: 'bld_solar',
        teamId: 0,
        x: Fix32.fromInt(60),
        y: Fix32.fromInt(74),
      );
      final b3 = wMirror.spawnEntity(
        specId: 'bld_solar',
        teamId: 0,
        x: Fix32.fromInt(61),
        y: Fix32.fromInt(74),
      );
      wMirror.enqueueCommand(
        BuildStructureCommand(
          scheduledTick: 1,
          teamId: 0,
          sequence: 1,
          workerEntityId: b1,
          structureSpecId: 'bar_solar',
          cellX: 60,
          cellY: 78,
          helperEntityIds: <int>[b2, b3],
        ),
      );
      wMirror.stepTick();
      wMirror.stepTick();
      final s1 = wMirror.findSlotByEntityId(b1);
      final s2 = wMirror.findSlotByEntityId(b2);
      final s3 = wMirror.findSlotByEntityId(b3);
      expect(wMirror.orders[s1], equals(EntityOrder.constructStructure.index));
      expect(wMirror.orders[s2], equals(EntityOrder.constructStructure.index));
      expect(wMirror.orders[s3], equals(EntityOrder.constructStructure.index));
      expect(wMirror.targetEntityIds[s1], equals(wMirror.targetEntityIds[s2]));
      expect(wMirror.targetEntityIds[s2], equals(wMirror.targetEntityIds[s3]));

      // 5. Cooperative Forge Synergy accelerates Sovereign troop creation with nearby builders
      final wSolo = makeWorld();
      final wCoop = makeWorld();
      wSolo.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: 0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(22),
        startUnderConstruction: false,
      );
      wCoop.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: 0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(22),
        startUnderConstruction: false,
      );
      wSolo.spawnEntity(
        specId: 'bas_solar',
        teamId: 0,
        x: Fix32.fromInt(14),
        y: Fix32.fromInt(14),
        startUnderConstruction: false,
      );
      wCoop.spawnEntity(
        specId: 'bas_solar',
        teamId: 0,
        x: Fix32.fromInt(14),
        y: Fix32.fromInt(14),
        startUnderConstruction: false,
      );
      var soloHeroId = 0;
      var coopHeroId = 0;
      var coopHeroX = 60;
      var coopHeroY = 60;
      for (var i = 0; i <= wSolo.activeHighWaterSlot; i++) {
        if (wSolo.active[i] != 0 &&
            wSolo.teamIds[i] == 0 &&
            catalog.byIndex(wSolo.specIndices[i]).isCommander) {
          soloHeroId = wSolo.entityIds[i];
          coopHeroId = wCoop.entityIds[i];
          coopHeroX = Fix32.fromRaw(wCoop.posXRaw[i]).toIntRound();
          coopHeroY = Fix32.fromRaw(wCoop.posYRaw[i]).toIntRound();
          break;
        }
      }
      // Move solo starting builder far away so wSolo gets 0% coop bonus
      for (var i = 0; i <= wSolo.activeHighWaterSlot; i++) {
        if (wSolo.active[i] != 0 &&
            wSolo.teamIds[i] == 0 &&
            catalog.byIndex(wSolo.specIndices[i]).isHarvester) {
          wSolo.posXRaw[i] = Fix32.fromInt(20).raw;
          wSolo.posYRaw[i] = Fix32.fromInt(20).raw;
        }
      }
      for (var k = 0; k < 3; k++) {
        wCoop.spawnEntity(
          specId: 'bld_solar',
          teamId: 0,
          x: Fix32.fromInt(coopHeroX + 1 + k),
          y: Fix32.fromInt(coopHeroY),
        );
      }
      wSolo.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: 1,
          teamId: 0,
          sequence: 1,
          structureEntityId: soloHeroId,
          unitSpecId: 'mon_solar',
        ),
      );
      wCoop.enqueueCommand(
        ProduceUnitCommand(
          scheduledTick: 1,
          teamId: 0,
          sequence: 1,
          structureEntityId: coopHeroId,
          unitSpecId: 'mon_solar',
        ),
      );
      for (var t = 0; t < 20; t++) {
        wSolo.stepTick();
        wCoop.stepTick();
      }
      final soloLeft =
          wSolo.productionTicksLeft[wSolo.findSlotByEntityId(soloHeroId)];
      final coopLeft =
          wCoop.productionTicksLeft[wCoop.findSlotByEntityId(coopHeroId)];
      expect(soloLeft, greaterThan(0));
      expect(coopLeft, lessThan(soloLeft));

      // 6. Obelisco Colossal Hélio-Sentinela MK-V launches physical guided missile (44 ticks) then impacts!
      final wOb = makeWorld();
      wOb.spawnEntity(
        specId: 'wep_solar_siege_colossus',
        teamId: 0,
        x: Fix32.fromInt(100),
        y: Fix32.fromInt(84),
      );
      final dummyEnemy = wOb.spawnEntity(
        specId: 'bas_virus',
        teamId: 1,
        x: Fix32.fromInt(111),
        y: Fix32.fromInt(84),
      );
      final dummySlot = wOb.findSlotByEntityId(dummyEnemy);
      final enemyEhpBefore = wOb.hp[dummySlot] + wOb.shield[dummySlot];
      var sawLaunch = false;
      var sawInFlight = false;
      var sawImpact = false;
      for (var t = 0; t < 90; t++) {
        wOb.stepTick();
        for (final ev in wOb.recentEvents) {
          if (ev.type == SimEventType.nuclearMissileLaunch &&
              ev.specId == 'wep_solar_siege_colossus') {
            sawLaunch = true;
          }
          if (ev.type == SimEventType.orbitalLaserStrike &&
              ev.specId == 'wep_solar_siege_colossus') {
            sawImpact = true;
          }
        }
        for (var m = 0; m < SimulationWorld.maxHomingIcbms; m++) {
          if (wOb.icbmActive[m] != 0 &&
              wOb.icbmKind[m] == SimulationWorld.homingKindSolarObeliscoMissile) {
            sawInFlight = true;
          }
        }
      }
      expect(sawLaunch, isTrue);
      expect(sawInFlight, isTrue);
      expect(sawImpact, isTrue);
      final dummySlotAfter = wOb.findSlotByEntityId(dummyEnemy);
      expect(
        wOb.hp[dummySlotAfter] + wOb.shield[dummySlotAfter],
        lessThan(enemyEhpBefore),
      );
      expect(wOb.teamTotalDamageDealt[0], greaterThan(0));
      expect(
        wOb.buildCombatLedgerForTeam(0).any((r) => r.specId == 'wep_solar_siege_colossus' && r.damageDealt > 0),
        isTrue,
      );

      // 7. Match-end guard: stepTick() MUST clear recentEvents so SFX can never loop after game over!
      wOb.matchStatus = MatchStatus.team0Victory;
      wOb.recentEvents.add(
        SimVfxEvent(
          type: SimEventType.explosion,
          tick: wOb.currentTick,
          teamId: 0,
          x: Fix32.fromInt(100),
          y: Fix32.fromInt(84),
          radius: Fix32.two,
        ),
      );
      wOb.stepTick();
      expect(wOb.recentEvents, isEmpty);

      // 8. Bit-exact determinism check
      final dA = makeWorld();
      final dB = makeWorld();
      for (var t = 0; t < 30; t++) {
        dA.stepTick();
        dB.stepTick();
      }
      expect(dA.stateHashHex, equals(dB.stateHashHex));
    },
  );

  testWidgets(
    'v6.2.0 UX & Audio: pure LMB selection never auto-opens menu, Hold-[B] contextual & cooperative only, 20 build/cancel cycles never lock selection, analog clock present, solar SFX assets & audio stopAll lock verified',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Verify mastered Aurélio Vance SFX MP3 assets exist and are non-empty
      expect(File(TacticalAudioService.solarTankColossoShotAsset).lengthSync(), greaterThan(10000));
      expect(File(TacticalAudioService.solarObeliscoImpactAsset).lengthSync(), greaterThan(25000));

      final audio = TacticalAudioService();
      await tester.runAsync(audio.ensureStudioSfxLoaded);
      expect(audio.hasSolarTankShotSfxLoaded, isTrue);
      expect(audio.hasSolarObeliscoImpactSfxLoaded, isTrue);
      audio.playTroopWeaponShot(catalog.byId('mac_solar'));
      expect(audio.solarTankShotTriggerCount, equals(1));
      audio.playSolarObeliscoImpact();
      expect(audio.solarObeliscoImpactTriggerCount, equals(1));
      audio.onMatchConcluded(won: true);
      expect(audio.isMatchAudioLocked, isTrue);
      expect(audio.stopAllSfxCallCount, equals(1));
      // Subsequent calls while locked MUST be suppressed (zero repeating post-match buzz!)
      audio.playTroopWeaponShot(catalog.byId('mac_solar'));
      audio.playSolarObeliscoImpact();
      expect(audio.solarTankShotTriggerCount, equals(1));
      expect(audio.solarObeliscoImpactTriggerCount, equals(1));

      await tester.pumpWidget(
        MaterialApp(
          home: BattleScreen(
            catalog: catalog,
            commanderService: CommanderService(),
            config: const BattleLaunchConfig(
              playerFaction: FactionId.solarHuman,
              enemyFaction: FactionId.phageVirus,
              difficulty: AiDifficulty.pacifistSandbox,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Discreet circular real-time analog clock mounted in top-right quadrant!
      final clockFinder = find.byKey(const Key('tactical_analog_clock'));
      expect(clockFinder, findsOneWidget);
      final clockRect = tester.getRect(clockFinder);
      expect(clockRect.center.dx, greaterThan(1260.0));
      expect(clockRect.center.dy, lessThan(80.0));

      // Arsenal menu MUST NOT be auto-open on initial selection
      expect(find.byKey(const Key('tactical_arsenal_window')), findsNothing);

      // Hold [B] with Sovereign Hero selected -> opens contextual menu; release [B] -> closes!
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_arsenal_window')), findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_arsenal_window')), findsNothing);

      // 20 consecutive cycles of Hold-[B] -> pick building [Z] -> cancel via RMB (must never lock clicks!)
      for (var c = 0; c < 20; c++) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
        await tester.pump();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyG);
        await tester.pump();
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyG);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
        await tester.pump();
        // Cancel placement using right-click (previously left `_touchMode == buildPlace` permanently stuck!)
        final rmb = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await rmb.down(const Offset(540, 320));
        await rmb.up();
        await tester.pump();
        expect(find.text('Cancelar'), findsNothing);
      }

      // After all 20 RMB cancels, holding [B] cleanly re-opens the menu
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_arsenal_window')), findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
    },
  );

  testWidgets(
    'v6.2.0 Post-Match Dossier AAA, Download Export & Master Visual Audit Plate (Blender Missile + 4-Stage Helionova-Ω + Clock + Dossier)',
    (WidgetTester tester) async {
      await _loadBundledFonts();
      final manifest = jsonDecode(
        File(V620SolarOrdnanceAndVfxRenderer.manifestAsset).readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(manifest['schema'], equals('6.2.0'));

      // Decode real Blender v6.2.0 sheets via runAsync
      ui.Image? missileImg;
      ui.Image? expImg;
      await tester.runAsync(() async {
        final mb = File(V620SolarOrdnanceAndVfxRenderer.missileSheetAsset).readAsBytesSync();
        missileImg = (await (await ui.instantiateImageCodec(mb)).getNextFrame()).image;
        final eb = File(V620SolarOrdnanceAndVfxRenderer.explosionSheetAsset).readAsBytesSync();
        expImg = (await (await ui.instantiateImageCodec(eb)).getNextFrame()).image;
      });
      V620SolarOrdnanceAndVfxRenderer.instance.installForTest(
        missileSheet: missileImg,
        explosionSheet: expImg,
      );
      expect(V620SolarOrdnanceAndVfxRenderer.instance.isLoaded, isTrue);

      final report = MatchPostReport(
        won: true,
        winningCauseCode: SimulationWorld.winCauseCommanderEliminated,
        localTeam: 0,
        enemyTeam: 1,
        localFaction: FactionId.solarHuman,
        enemyFaction: FactionId.phageVirus,
        mapId: 'terra_3021_nexus',
        mapName: 'Vale da Singularidade Viva',
        difficultyLabel: 'Difícil — Estrategista Soberano',
        mode: 'skirmish_ai',
        finalTick: 15098,
        durationSeconds: 754,
        finalStateHashHex: '71f90615',
        catalogChecksumHex: catalog.checksumHex,
        playerKills: 48,
        enemyKills: 19,
        playerTroopsKilled: 41,
        enemyTroopsKilled: 17,
        playerDamageDealt: 28450,
        enemyDamageDealt: 11290,
        playerStructuresBuilt: 16,
        enemyStructuresBuilt: 11,
        playerCrystalsPlugged: 6,
        enemyCrystalsPlugged: 3,
        playerUnitsTrained: 64,
        enemyUnitsTrained: 38,
        playerPeakTroops: 52,
        enemyPeakTroops: 29,
        playerTotalMana: 18420,
        enemyTotalMana: 12110,
        playerRoster: const <TeamSpecCombatStat>[
          TeamSpecCombatStat(specId: 'hero_solar', trainedCount: 1, aliveCount: 1, killsCount: 12, damageDealt: 7820),
          TeamSpecCombatStat(specId: 'mac_solar', trainedCount: 14, aliveCount: 11, killsCount: 18, damageDealt: 10940),
          TeamSpecCombatStat(specId: 'wep_solar_siege_colossus', trainedCount: 2, aliveCount: 2, killsCount: 9, damageDealt: 5860),
          TeamSpecCombatStat(specId: 'air_solar', trainedCount: 8, aliveCount: 6, killsCount: 6, damageDealt: 2890),
          TeamSpecCombatStat(specId: 'bld_solar', trainedCount: 6, aliveCount: 6, killsCount: 0, damageDealt: 0),
        ],
        enemyRoster: const <TeamSpecCombatStat>[
          TeamSpecCombatStat(specId: 'hero_virus', trainedCount: 1, aliveCount: 0, killsCount: 5, damageDealt: 3910),
          TeamSpecCombatStat(specId: 'mac_virus', trainedCount: 9, aliveCount: 2, killsCount: 8, damageDealt: 4680),
        ],
      );
      final replay = MatchReplay(
        title: 'Vale da Singularidade Viva',
        mode: 'skirmish_ai',
        mapId: 'terra_3021_nexus',
        playerFaction: 'solarHuman',
        enemyFaction: 'phageVirus',
        aiTeam: SimulationWorld.team1,
        aiDifficulty: AiDifficulty.veteran.id,
        enableEnemyAi: true,
        rngSeed: 620040,
        catalogChecksum: catalog.checksumHex,
        finalTick: 15098,
        finalStateHash: '71f90615',
        recordedAtIso: '2026-12-10T03:30:00Z',
        commands: const <CommandIntent>[],
      );

      // Verify lossless downloadable JSON contains full MatchReplay + matchMetrics
      final exportedJson = MatchDownloadService.buildExportJson(
        replay: replay,
        report: report,
        catalog: catalog,
      );
      final parsedReplay = MatchReplay.fromJsonString(exportedJson);
      expect(parsedReplay.finalTick, equals(15098));
      expect(parsedReplay.finalStateHash, equals('71f90615'));
      final decoded = jsonDecode(exportedJson) as Map<String, dynamic>;
      expect((decoded['matchMetrics'] as Map)['player']['damageDealt'], equals(28450));

      final savedPath = await tester.runAsync(
        () => MatchDownloadService.downloadMatch(
          replay: replay,
          report: report,
          catalog: catalog,
        ),
      );
      expect(savedPath, isNotNull);
      final exportedFile = File(savedPath!);
      expect(exportedFile.existsSync(), isTrue);
      exportedFile.deleteSync();

      // Verify zero overflow across 1920x1080, 1366x768, and 800x360 + capture dossier PNG
      final boundaryKey = GlobalKey();
      ui.Image? dossierShot;
      for (final sz in const <Size>[Size(1920, 1080), Size(1366, 768), Size(800, 360)]) {
        tester.view.physicalSize = sz;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Scaffold(
              backgroundColor: AppConfig.bgVoid,
              body: RepaintBoundary(
                key: boundaryKey,
                child: Stack(
                  children: [
                    PostMatchDossierOverlay(
                      report: report,
                      catalog: catalog,
                      replay: replay,
                      onNewBattle: () {},
                      onWatchReplay: () {},
                      onMainMenu: () {},
                      onDownloadOverride: () async => 'terravein_demo.terravein.json',
                    ),
                    Positioned(
                      top: 8,
                      right: 12,
                      child: TacticalAnalogClockWidget(
                        size: sz.height < 460 ? 28.0 : 34.0,
                        nowProvider: () => DateTime(2026, 12, 10, 10, 9, 36),
                        matchTickProvider: () => 15098,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('download_match_report_button')), findsOneWidget);
        if (sz == const Size(1366, 768)) {
          await tester.tap(find.byKey(const Key('download_match_report_button')));
          await tester.pump(const Duration(milliseconds: 80));
          expect(find.byKey(const Key('download_match_status_text')), findsOneWidget);
          await tester.runAsync(() async {
            final ro = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            dossierShot = await ro.toImage(pixelRatio: 1.0);
          });
        }
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();

      // Compose master v6.2.0 visual QA plate (`docs/assets/v620_helionova_missile_clock_and_postmatch_audit.png`)
      await tester.runAsync(() async {
        const w = 1440.0;
        const h = 1120.0;
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));
        canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF060E1A));

        void drawLabel(String text, Offset pos, {double size = 14.0, Color color = const Color(0xFFF8FAFC), bool display = true}) {
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: display
                  ? AppConfig.displayStyle(fontSize: size, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.8)
                  : AppConfig.monoStyle(fontSize: size, color: color),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, pos);
        }

        drawLabel('TERRAVEIN: SOVEREIGNS OF 3021 (v6.2.0+40) — VISUAL AUDIT PLATE', const Offset(28, 18), size: 20, color: const Color(0xFFFACC15));
        drawLabel('1. BLENDER 3.6.23 MÍSSIL 3D HELIOPRISMA (SAÍDA DO CANHÃO → APOGEU → MERGULHO) & EXPLOSÃO 4-ESTÁGIOS HELIONOVA-Ω', const Offset(28, 52), size: 12.2, color: const Color(0xFF38BDF8));

        // Left sub-panel: ballistic trajectory showcase of the 3D Blender missile
        const trajRect = Rect.fromLTWH(28, 76, 560, 320);
        canvas.save();
        canvas.clipRect(trajRect);
        canvas.drawRect(trajRect, Paint()..color = const Color(0xFF0A192B));
        for (final prog in const <double>[0.10, 0.34, 0.58, 0.86]) {
          V620SolarOrdnanceAndVfxRenderer.instance.renderGuidedMissile3D(
            canvas,
            startX: 112,
            startY: 368,
            targetX: 486,
            targetY: 356,
            progress: prog,
            cellSize: 22,
            visualTime: prog * 4.2,
            primary: const Color(0xFF00E5FF),
            accent: const Color(0xFFFACC15),
            isNuclearUltimate: false,
          );
        }
        canvas.restore();
        canvas.drawRect(trajRect, Paint()..style = PaintingStyle.stroke..color = const Color(0x5500E5FF));
        drawLabel('01. SAÍDA DO CANHÃO    02. SUBIDA    03. APOGEU ÍON    04. MERGULHO', const Offset(44, 376), size: 10, color: const Color(0xFF94A3B8), display: false);

        // Right sub-panel: 4 stages of Helionova-Omega explosion side by side
        const expRect = Rect.fromLTWH(604, 76, 808, 320);
        canvas.save();
        canvas.clipRect(expRect);
        canvas.drawRect(expRect, Paint()..color = const Color(0xFF0A192B));
        final stageSamples = <(double, String)>[
          (0.03, '01. IGNIÇÃO / FLASH'),
          (0.18, '02. FIREBALL'),
          (0.46, '03. WILSON RINGS'),
          (0.76, '04. PLUMA MADURA'),
        ];
        for (var i = 0; i < stageSamples.length; i++) {
          final cx = 604.0 + 101.0 + i * 202.0;
          V620SolarOrdnanceAndVfxRenderer.instance.renderHelionovaExplosion4Stage(
            canvas,
            impactX: cx,
            impactY: 332,
            progress: stageSamples[i].$1,
            radiusCells: 3.1,
            cellSize: 24,
            primary: const Color(0xFF00E5FF),
            accent: const Color(0xFFFACC15),
            windShearRad: 0.066,
            isNuclearUltimate: true,
          );
          drawLabel(stageSamples[i].$2, Offset(cx - 66, 372), size: 9.8, color: const Color(0xFFE2E8F0), display: false);
        }
        canvas.restore();
        canvas.drawRect(expRect, Paint()..style = PaintingStyle.stroke..color = const Color(0x55FACC15));

        drawLabel('2. NOVO DOSSIÊ PÓS-PARTIDA AAA (MÉTRICAS, TROPAS + CARACTERÍSTICAS, DOWNLOAD .TERRAVEIN.JSON) & RELÓGIO ANALÓGICO', const Offset(28, 414), size: 12.2, color: const Color(0xFF34D399));
        if (dossierShot != null) {
          final ds = dossierShot!;
          canvas.drawImageRect(
            ds,
            Rect.fromLTWH(0, 0, ds.width.toDouble(), ds.height.toDouble()),
            const Rect.fromLTWH(28, 438, 1384, 658),
            Paint()..filterQuality = FilterQuality.high,
          );
        }

        final pic = rec.endRecording();
        final outImg = await pic.toImage(w.toInt(), h.toInt());
        final bd = await outImg.toByteData(format: ui.ImageByteFormat.png);
        File('docs/assets/v620_helionova_missile_clock_and_postmatch_audit.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });

      expect(
        File('docs/assets/v620_helionova_missile_clock_and_postmatch_audit.png').lengthSync(),
        greaterThan(80000),
      );
    },
  );
}
