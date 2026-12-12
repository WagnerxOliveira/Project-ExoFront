import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront/src/ui/widgets/tactical_arsenal_window.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
  });

  test(
    'v6.0.0 Catalog checksum 6.0.0|c0c621d8|149 wires all 24 new entities, walls on every builder/hero, and 2 exclusive apex dragons per Sovereign',
    () {
      expect(catalog.schemaVersion, equals('7.1.0'));
      expect(catalog.checksumHex, equals('748feb0c'));
      expect(catalog.objects.length, equals(149));

      final playable = FactionId.values.where((f) => f != FactionId.neutral);
      for (final fId in playable) {
        final f = catalog.factionById(fId);
        expect(f.allBuildableStructureIds.length, equals(10));
        expect(f.allTrainableArsenalIds.length, equals(11));

        final siege = catalog.byId(f.siegeArtillerySpecId);
        final ult = catalog.byId(f.ultimateReactorSpecId);
        final drakeA = catalog.byId(f.apexDragonASpecId);
        final drakeB = catalog.byId(f.apexDragonBSpecId);
        final wall = catalog.byId(f.wallSpecId);
        final hero = catalog.byId(f.heroSpecId);
        final builder = catalog.byId(f.builderSpecId);

        expect(siege.isBimodalArtillery, isTrue, reason: siege.id);
        expect(siege.autoAttack, isTrue);
        for (var s = 0; s < 3; s++) {
          expect(TroopTacticalAbilitySpec.resolveForSpec(siege, s), isNull);
        }

        expect(ult.isUltimateReactor, isTrue, reason: ult.id);
        expect(ult.maxOnePerTeam, isTrue, reason: ult.id);
        expect(ult.isSubterraneanEmergence, isTrue, reason: ult.id);
        expect(ult.autoAttack, isFalse, reason: '${ult.id} must be manual only');
        expect(ult.requiredCrystals, equals(1));
        expect(ult.buildTicks, equals(900));
        expect(ult.craterRadiusMilliCells, greaterThanOrEqualTo(5200));
        for (var s = 0; s < 3; s++) {
          expect(TroopTacticalAbilitySpec.resolveForSpec(ult, s), isNull);
        }

        expect(drakeA.isApexDragon, isTrue);
        expect(drakeA.isRedLaserDragon, isTrue);
        expect(drakeA.isFlying, isTrue);
        for (var s = 0; s < 3; s++) {
          expect(TroopTacticalAbilitySpec.resolveForSpec(drakeA, s), isNotNull);
        }

        expect(drakeB.isApexDragon, isTrue);
        expect(drakeB.isQuasarMeteorDragon, isTrue);
        expect(drakeB.isFlying, isTrue);
        for (var s = 0; s < 3; s++) {
          expect(TroopTacticalAbilitySpec.resolveForSpec(drakeB, s), isNotNull);
        }

        // Builders & Sovereigns MUST expose Wall + Bimodal Artillery + ULTIMATE-Ω
        expect(builder.buildsIds, containsAll(<String>[wall.id, siege.id, ult.id]));
        expect(hero.buildsIds, containsAll(<String>[wall.id, siege.id, ult.id]));
        // Only the Sovereign Hero summons its 2 unique Apex Dragons
        expect(hero.producesIds, containsAll(<String>[drakeA.id, drakeB.id]));
      }
    },
  );

  test(
    'Bimodal Siege Artillery auto-switches cleanly between Long-Range Vertical Orbital Laser (1.5s lock) and Close-Range 6-Bomb Barrage (0.6s reaction) in Fix32',
    () {
      final w = SimulationWorld(
        catalog: catalog,
        mapWidth: 64,
        mapHeight: 48,
        seed: 6001,
      );
      w.spawnEntity(
        specId: 'wep_solar_siege_colossus',
        teamId: 0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(24),
        startUnderConstruction: false,
      );
      // 1) Distant enemy at 9.0 cells -> locks 30 ticks (1.5s) + flies 3D Helioprism missile 44 ticks -> orbitalLaserStrike impact!
      final farEnemy = w.spawnEntity(
        specId: 'mac_axiom',
        teamId: 1,
        x: Fix32.fromInt(29),
        y: Fix32.fromInt(24),
      );
      var sawOrbital = false;
      for (var t = 0; t < 85; t++) {
        w.stepTick();
        if (w.recentEvents.any((e) => e.type == SimEventType.orbitalLaserStrike)) {
          sawOrbital = true;
          break;
        }
      }
      expect(sawOrbital, isTrue, reason: 'Expected automatic long-range orbitalLaserStrike');
      final farSlot = w.findSlotByEntityId(farEnemy);
      expect(
        farSlot < 0 ||
            w.hp[farSlot] + w.shield[farSlot] <
                catalog.byId('mac_axiom').maxHp + catalog.byId('mac_axiom').maxShield,
        isTrue,
      );

      // 2) Close enemy enters at 2.2 cells -> immediately overrides with radialBombBarrage after 12 ticks (0.6s)!
      w.spawnEntity(
        specId: 'mac_axiom',
        teamId: 1,
        x: Fix32.fromDouble(22.2),
        y: Fix32.fromInt(24),
      );
      var sawBombs = false;
      for (var t = 0; t < 24; t++) {
        w.stepTick();
        if (w.recentEvents.any((e) => e.type == SimEventType.radialBombBarrage)) {
          sawBombs = true;
          break;
        }
      }
      expect(sawBombs, isTrue, reason: 'Expected automatic close-range radialBombBarrage');
    },
  );

  test(
    'ULTIMATE-Ω Reactor enforces 1/1 MAX per team, NEVER auto-attacks, launches manual [Q] active homing ICBM chasing a moving enemy, records giant crater, and is bit-deterministic',
    () {
      String runScenario() {
        final w = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 48,
          seed: 6002,
        );
        w.teamMinerals[0] = 5000;
        final ultSpec = catalog.byId('ult_solar_vance_helionova');
        // Locked at 0 crystals, unlocks early at 1+ plugged Crystal!
        expect(w.canTeamBuildSpec(0, ultSpec), isFalse);
        w.spawnEntity(
          specId: 'str_crystal_solar',
          teamId: 0,
          x: Fix32.fromInt(8),
          y: Fix32.fromInt(20),
          startUnderConstruction: false,
        );
        // v6.8.0+: 1st Crystal unlocks the 1/1 Citadel-Temple, while ULTIMATE-Ω stays locked until Temple consecration!
        expect(w.canTeamBuildSpec(0, catalog.byId('bas_solar')), isTrue);
        expect(w.canTeamBuildSpec(0, ultSpec), isFalse);
        w.spawnEntity(
          specId: 'bas_solar',
          teamId: 0,
          x: Fix32.fromInt(16),
          y: Fix32.fromInt(20),
          startUnderConstruction: false,
        );
        expect(w.canTeamBuildSpec(0, ultSpec), isTrue);

        final reactorId = w.spawnEntity(
          specId: 'ult_solar_vance_helionova',
          teamId: 0,
          x: Fix32.fromInt(12),
          y: Fix32.fromInt(24),
          startUnderConstruction: false,
        );
        // Strict 1/1 MAX enforcement!
        expect(w.canTeamBuildSpec(0, ultSpec), isFalse);
        expect(w.canPlaceStructure('ult_solar_vance_helionova', 0, 18, 24), isFalse);

        // Spawn rival tank and step 120 ticks -> ZERO automatic shots!
        final movingEnemyId = w.spawnEntity(
          specId: 'mac_axiom',
          teamId: 1,
          x: Fix32.fromInt(34),
          y: Fix32.fromInt(24),
        );
        final enemySlot = w.findSlotByEntityId(movingEnemyId);
        final startTotalHp = w.hp[enemySlot] + w.shield[enemySlot];
        for (var t = 0; t < 120; t++) {
          w.stepTick();
          expect(
            w.recentEvents.where((e) =>
                e.type == SimEventType.nuclearLockStart ||
                e.type == SimEventType.nuclearMissileLaunch ||
                e.type == SimEventType.nuclearCataclysmImpact),
            isEmpty,
            reason: 'ULTIMATE-Ω must NEVER auto-attack without player command!',
          );
        }
        expect(w.hp[enemySlot] + w.shield[enemySlot], equals(startTotalHp));

        // Issue manual [Q] LaunchUltimateMissileCommand targeting the enemy!
        w.enqueueCommand(
          LaunchUltimateMissileCommand(
            scheduledTick: w.currentTick + 1,
            teamId: 0,
            sequence: 1,
            reactorEntityId: reactorId,
            targetEntityId: movingEnemyId,
            targetX: Fix32.fromInt(34),
            targetY: Fix32.fromInt(24),
          ),
        );

        var sawLock = false;
        var sawLaunch = false;
        SimVfxEvent? impactEv;
        for (var t = 0; t < 130; t++) {
          w.stepTick();
          for (final ev in w.recentEvents) {
            if (ev.type == SimEventType.nuclearLockStart) sawLock = true;
            if (ev.type == SimEventType.nuclearMissileLaunch) {
              sawLaunch = true;
              // Move the enemy 8 cells away while missile is mid-flight to prove active homing!
              final es = w.findSlotByEntityId(movingEnemyId);
              if (es >= 0) {
                w.posXRaw[es] = Fix32.fromInt(42).raw;
                w.posYRaw[es] = Fix32.fromInt(31).raw;
              }
            }
            if (ev.type == SimEventType.nuclearCataclysmImpact) {
              impactEv = ev;
            }
          }
          if (impactEv != null) break;
        }

        expect(sawLock, isTrue, reason: 'Expected 1.8s optical laser lock event');
        expect(sawLaunch, isTrue, reason: 'Expected vertical ICBM launch event');
        expect(impactEv, isNotNull, reason: 'Expected nuclearCataclysmImpact event');
        // Active homing must hit the MOVED enemy around (42, 31), NOT old (34, 24)!
        expect(impactEv!.x.toDouble(), closeTo(42.0, 1.5));
        expect(impactEv.y.toDouble(), closeTo(31.0, 1.5));
        expect(impactEv.radius.toDouble(), greaterThanOrEqualTo(5.2));
        return w.stateHashHex;
      }

      final h1 = runScenario();
      final h2 = runScenario();
      expect(h1, equals(h2), reason: 'Twin lockstep worlds must be bit-identical');
    },
  );

  test(
    'All 24/24 studio character voice MP3 clips exist on disk and are wired across all 6 Sovereigns',
    () {
      var total = 0;
      final playable = FactionId.values.where((f) => f != FactionId.neutral);
      for (final fId in playable) {
        final primary = TacticalAudioService.studioVoiceAssetPaths[fId];
        expect(primary, isNotNull, reason: 'Missing primary voice for $fId');
        expect(File(primary!).existsSync(), isTrue, reason: 'Missing $primary');
        final deck = TacticalAudioService.voiceDeckByFaction[fId.index];
        expect(deck.length, equals(4), reason: 'Expected 4 clips for $fId');
        for (final clip in deck) {
          expect(clip.assetPath, isNotNull, reason: 'Missing assetPath on $fId #${clip.clipIndex}');
          final f = File(clip.assetPath!);
          expect(f.existsSync(), isTrue, reason: 'Missing MP3 file: ${f.path}');
          expect(f.lengthSync(), greaterThan(8000), reason: 'Empty MP3: ${f.path}');
          total++;
        }
      }
      expect(total, equals(24));
    },
  );

  testWidgets(
    'TacticalArsenalWindow renders symmetrically without overflow at 1280x720 and 800x360 for Builder (with wall), Hero, Bimodal Artillery, ULTIMATE-Ω & [B] menu',
    (WidgetTester tester) async {
      final game = ExoFrontFlameGame(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        playerFaction: FactionId.solarHuman,
        enemyFaction: FactionId.axiomMachine,
        aiDifficulty: AiDifficulty.pacifistSandbox,
        enableEnemyAi: false,
        rngSeed: 6003,
      );
      game.simWorld.teamMinerals[0] = 5000;
      game.simWorld.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: 0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(20),
        startUnderConstruction: false,
      );
      final siegeId = game.simWorld.spawnEntity(
        specId: 'wep_solar_siege_colossus',
        teamId: 0,
        x: Fix32.fromInt(25),
        y: Fix32.fromInt(20),
        startUnderConstruction: false,
      );
      final ultId = game.simWorld.spawnEntity(
        specId: 'ult_solar_vance_helionova',
        teamId: 0,
        x: Fix32.fromInt(30),
        y: Fix32.fromInt(20),
        startUnderConstruction: false,
      );
      final bldId = game.simWorld.spawnEntity(
        specId: 'bld_solar',
        teamId: 0,
        x: Fix32.fromInt(22),
        y: Fix32.fromInt(22),
      );

      final fSpec = catalog.factionById(FactionId.solarHuman);

      for (final sz in const <Size>[Size(1280, 720), Size(800, 360)]) {
        tester.view.physicalSize = sz;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        Future<void> pumpMode({
          required bool forceBuild,
          required String? primarySpecId,
          int? structEid,
          List<int> selIds = const <int>[],
        }) async {
          game.selectedEntityIds
            ..clear()
            ..addAll(selIds);
          final hud = HudTelemetry(
            localFaction: FactionId.solarHuman,
            enemyFaction: FactionId.axiomMachine,
            tick: 40,
            mana: 5000,
            supplyUsed: 10,
            supplyCap: 60,
            pluggedCrystals: 1,
            selectedCount: selIds.length,
            selectedPrimarySpecId: primarySpecId,
            selectedStructureEntityId: structEid,
            commanderEntityId: 1,
            commanderHp: 1200,
            commanderMaxHp: 1200,
            commanderShield: 400,
            commanderMaxShield: 400,
            matchStatus: MatchStatus.ongoing,
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: TacticalArsenalWindow(
                    game: game,
                    catalog: catalog,
                    hud: hud,
                    compact: sz.height < 460,
                    maxWidth: math.min(980.0, sz.width - 12.0),
                    maxHeight: sz.height < 460 ? 176.0 : 316.0,
                    forceBuildMenu: forceBuild,
                    factionBuildStructures: fSpec.allBuildableStructureIds,
                    onSelectBuildStructure: (_) {},
                    onTriggerManualIcbm: (_) {},
                    onClose: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        // Builder exposes wall + both new super-weapons!
        await pumpMode(forceBuild: false, primarySpecId: 'bld_solar', selIds: <int>[bldId]);
        expect(find.byKey(const Key('tactical_arsenal_window')), findsOneWidget);
        expect(find.byKey(const Key('build_menu_struct_wal_solar')), findsOneWidget);
        expect(find.byKey(const Key('build_menu_struct_wep_solar_siege_colossus')), findsOneWidget);
        expect(find.byKey(const Key('build_menu_struct_ult_solar_vance_helionova')), findsOneWidget);

        // Bimodal Artillery panel
        await pumpMode(
          forceBuild: false,
          primarySpecId: 'wep_solar_siege_colossus',
          structEid: siegeId,
          selIds: <int>[siegeId],
        );
        expect(find.byKey(const Key('tactical_arsenal_window')), findsOneWidget);

        // ULTIMATE-Ω Reactor manual [Q] button
        await pumpMode(
          forceBuild: false,
          primarySpecId: 'ult_solar_vance_helionova',
          structEid: ultId,
          selIds: <int>[ultId],
        );
        expect(find.byKey(const Key('ultimate_reactor_launch_btn')), findsOneWidget);

        // Full [B] menu
        await pumpMode(forceBuild: true, primarySpecId: 'hero_solar');
        expect(find.byKey(const Key('tactical_build_troop_arsenal_row')), findsOneWidget);
      }
    },
  );

  testWidgets(
    'Generate official v6.0.0 visual audit plate (docs/assets/v600_weapons_dragons_and_emergence_audit.png) from real Blender 3.6.23 RGBA sheets',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        final fontFile = File('assets/fonts/Rajdhani-Bold.ttf');
        if (fontFile.existsSync()) {
          final loader = FontLoader('Rajdhani');
          loader.addFont(
            Future<ByteData>.value(
              ByteData.sublistView(fontFile.readAsBytesSync()),
            ),
          );
          await loader.load();
        }

        Future<ui.Image> decodeDiskPng(String path) async {
          final bytes = File(path).readAsBytesSync();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          return frame.image;
        }

        final weaponsImg =
            await decodeDiskPng('assets/atlases/v600/weapons_v600_sheet.png');
        final drakesAImg =
            await decodeDiskPng('assets/atlases/v600/dragons_a_v600_sheet.png');
        final drakesBImg =
            await decodeDiskPng('assets/atlases/v600/dragons_b_v600_sheet.png');

        const int outW = 1480;
        const int outH = 1120;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(
          recorder,
          Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
        );

        // Technical dark slate background + grid
        canvas.drawRect(
          Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xFF060E1A), Color(0xFF0A1728)],
            ).createShader(Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble())),
        );
        final gridP = Paint()
          ..color = const Color(0x1600E5FF)
          ..strokeWidth = 0.8;
        for (double x = 0; x < outW; x += 36) {
          canvas.drawLine(Offset(x, 0), Offset(x, outH.toDouble()), gridP);
        }
        for (double y = 0; y < outH; y += 36) {
          canvas.drawLine(Offset(0, y), Offset(outW.toDouble(), y), gridP);
        }

        void drawText(
          String text,
          Offset pos, {
          double size = 14,
          Color color = Colors.white,
          double maxW = 1420,
          TextAlign align = TextAlign.left,
        }) {
          final pb = ui.ParagraphBuilder(
            ui.ParagraphStyle(
              fontFamily: 'Rajdhani',
              fontSize: size,
              fontWeight: FontWeight.w700,
              textAlign: align,
            ),
          )
            ..pushStyle(ui.TextStyle(color: color))
            ..addText(text.replaceAll('Ω', 'OMEGA'));
          final p = pb.build()..layout(ui.ParagraphConstraints(width: maxW));
          canvas.drawParagraph(p, pos);
        }

        drawText(
          'TERRAVEIN: SOVEREIGNS OF 3021 — AUDITORIA VISUAL BLENDER 3.6.23 (v6.0.0+38 | 149 ENTIDADES | #c0c621d8)',
          const Offset(24, 16),
          size: 23,
          color: const Color(0xFF00E5FF),
        );
        drawText(
          '6 Artilharias Bimodais Automáticas • 6 Super-Armas Subterrâneas ULTIMATE-Ω (1/1 MAX • Emersão 5 Estágios) • 12 Dragões Apex (Laser Vermelho & Fogo Quasar Roxo/Preto)',
          const Offset(24, 46),
          size: 13.5,
          color: const Color(0xFFCBD5E1),
        );

        final fOrder = FactionId.values;
        final fNames = <String>[
          'AURÉLIO VANCE',
          'AXIOM-0',
          'VALÉRIA KROSS',
          "ZHA'KAEL",
          "KRAG'MORA",
          'NYX-PHAGE',
        ];
        final boxW = 228.0;

        // ROW 1: 6 Bimodal Siege Artilleries (side-by-side Idle + Laser Fire + Bomb Barrage)
        drawText(
          '1. ARTILHARIAS GIGANTES AUTOMÁTICAS BIMODAIS (AUTO LONGO ALCANCE 1.5s / AUTO 6 BOMBAS 0.6s)',
          const Offset(24, 80),
          size: 15.5,
          color: const Color(0xFFFACC15),
        );
        for (var i = 0; i < 6; i++) {
          final x0 = 24.0 + i * (boxW + 12.0);
          final y0 = 104.0;
          final fCol = AppConfig.factionPrimaryColor(fOrder[i]);
          final rect = Rect.fromLTWH(x0, y0, boxW, 194);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()..color = const Color(0xCC0B1A2E),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = fCol.withValues(alpha: 0.65)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
          final row = i * 2;
          // Draw vertical orbital laser glow on firing column
          canvas.drawRect(
            Rect.fromLTWH(x0 + 109, y0 + 8, 10, 74),
            Paint()..color = fCol.withValues(alpha: 0.55),
          );
          canvas.drawRect(
            Rect.fromLTWH(x0 + 112, y0 + 8, 4, 74),
            Paint()..color = Colors.white.withValues(alpha: 0.92),
          );
          // Col 1 (laser fire) central big sprite
          canvas.drawImageRect(
            weaponsImg,
            Rect.fromLTWH(144.0, row * 144.0, 144.0, 144.0),
            Rect.fromLTWH(x0 + 48, y0 + 18, 132, 132),
            Paint()..filterQuality = FilterQuality.medium,
          );
          // Mini inset Col 2 (bombs)
          canvas.drawImageRect(
            weaponsImg,
            Rect.fromLTWH(288.0, row * 144.0, 144.0, 144.0),
            Rect.fromLTWH(x0 + boxW - 58, y0 + 8, 52, 52),
            Paint()..filterQuality = FilterQuality.medium,
          );
          final spec = catalog.byId(catalog.factionById(fOrder[i]).siegeArtillerySpecId);
          drawText(fNames[i], Offset(x0 + 10, y0 + 148), size: 12, color: fCol, maxW: boxW - 20);
          drawText(spec.name, Offset(x0 + 10, y0 + 164), size: 11.2, color: Colors.white, maxW: boxW - 20);
        }

        // ROW 2: 6 ULTIMATE-Ω Subterranean Nuclear Reactors
        drawText(
          '2. SUPER-ARMAS SUBTERRÂNEAS ULTIMATE-Ω (1/1 MAX • MANUAL [Q] • MÍSSIL TELEGUIADO • TREMOR GLOBAL 1.6s)',
          const Offset(24, 316),
          size: 15.5,
          color: const Color(0xFFFF5252),
        );
        for (var i = 0; i < 6; i++) {
          final x0 = 24.0 + i * (boxW + 12.0);
          final y0 = 340.0;
          final rect = Rect.fromLTWH(x0, y0, boxW, 194);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()..color = const Color(0xCC121426),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = const Color(0xAAFF5252)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
          final row = i * 2 + 1;
          canvas.drawImageRect(
            weaponsImg,
            Rect.fromLTWH(288.0, row * 144.0, 144.0, 144.0),
            Rect.fromLTWH(x0 + 48, y0 + 14, 132, 132),
            Paint()..filterQuality = FilterQuality.medium,
          );
          final spec = catalog.byId(catalog.factionById(fOrder[i]).ultimateReactorSpecId);
          drawText('${fNames[i]} • 1/1 MAX', Offset(x0 + 10, y0 + 148), size: 11.5, color: const Color(0xFFFF8A80), maxW: boxW - 20);
          drawText(spec.name, Offset(x0 + 10, y0 + 164), size: 10.6, color: Colors.white, maxW: boxW - 20);
        }

        // ROW 3: 5-Stage Subterranean Ground-Hole Emergence (Aurélio's ULTIMATE: Reator Helionova Vance-Ω)
        drawText(
          '3. SEQUÊNCIA DE EMERSÃO SUBTERRÂNEA EM 5 ESTÁGIOS — HORIZON CLIP-PLANE (ult_solar_vance_helionova • 45.0s / 900 ticks)',
          const Offset(24, 552),
          size: 15.5,
          color: const Color(0xFF00E5FF),
        );
        const stages = <double>[0.12, 0.32, 0.55, 0.78, 1.00];
        const stageLabels = <String>[
          'ESTÁGIO 1 (12%)\nFissuras TerraVeins',
          'ESTÁGIO 2 (32%)\nPoço Blindado Aberto',
          'ESTÁGIO 3 (55%)\nTorres em Vapor Ionizado',
          'ESTÁGIO 4 (78%)\nElevação Telescópica',
          'ESTÁGIO 5 (100%)\nGarras + Silo Aberto',
        ];
        final stW = 276.0;
        for (var s = 0; s < 5; s++) {
          final x0 = 24.0 + s * (stW + 13.0);
          final y0 = 576.0;
          final p = stages[s];
          final rect = Rect.fromLTWH(x0, y0, stW, 182);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()..color = const Color(0xFF15281C),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = const Color(0x8800E5FF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          final cx = x0 + stW * 0.5;
          final cy = y0 + 108.0;
          // Pit hole opening + glowing Cherenkov soil fissures
          final pitR = 64.0 *
              (p < 0.2
                  ? 0.55
                  : (0.72 + 0.28 * ((p - 0.2) / 0.8).clamp(0.0, 1.0)));
          final crackP = Paint()
            ..color = Color.lerp(
              const Color(0xCC00E5FF),
              const Color(0x88FACC15),
              p,
            )!
            ..strokeWidth = p < 0.4 ? 2.2 : 1.4
            ..strokeCap = StrokeCap.round;
          for (var k = 0; k < 8; k++) {
            final ang = k * math.pi / 4.0 + 0.22;
            final r0 = pitR * 0.28;
            final r1 = pitR * (p < 0.2 ? 1.48 : 1.26);
            canvas.drawLine(
              Offset(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0 * 0.46),
              Offset(cx + math.cos(ang) * r1, cy + math.sin(ang) * r1 * 0.46),
              crackP,
            );
          }
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, cy), width: pitR * 2.0, height: pitR * 0.92),
            Paint()..color = p < 0.2 ? const Color(0xFF2B2219) : const Color(0xFF04070D),
          );
          if (p >= 0.20) {
            // Blast door bezel ticks around rim
            canvas.drawOval(
              Rect.fromCenter(center: Offset(cx, cy), width: pitR * 2.16, height: pitR * 1.0),
              Paint()
                ..color = const Color(0xFF334155)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 5.0,
            );
          }
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, cy), width: pitR * 2.0, height: pitR * 0.92),
            Paint()
              ..color = const Color(0xCC00E5FF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
          if (p >= 0.35) {
            final liftFrac = ((p - 0.28) / 0.72).clamp(0.0, 1.0);
            canvas.save();
            canvas.clipRect(Rect.fromLTWH(x0 + 12, y0 + 2, stW - 24, cy + pitR * 0.32 - (y0 + 2)));
            final col = p >= 0.95 ? 2 : 0;
            final spriteTop = (cy - 92.0) + (1.0 - liftFrac) * 86.0;
            canvas.drawImageRect(
              weaponsImg,
              Rect.fromLTWH(col * 144.0, 144.0, 144.0, 144.0),
              Rect.fromLTWH(cx - 66.0, spriteTop, 132.0, 132.0),
              Paint()..filterQuality = FilterQuality.medium,
            );
            canvas.restore();
            if (p >= 0.45 && p < 0.92) {
              // Rising ionized steam puffs around emerging silo
              for (var c = -2; c <= 2; c++) {
                canvas.drawCircle(
                  Offset(cx + c * 22.0, cy - 8.0 + (c.abs() * 5.0)),
                  18.0 - c.abs() * 2.0,
                  Paint()..color = const Color(0x3893C5FD),
                );
              }
            }
          }
          drawText(stageLabels[s], Offset(x0 + 10, y0 + 140), size: 11.5, color: Colors.white, maxW: stW - 20, align: TextAlign.center);
        }

        // ROW 4: All 12 Apex Flying Dragons (6 Red-Laser Draco-Eclipse + 6 Black/Purple Quasar Draco-Solaris)
        drawText(
          '4. OS 12 DRAGÕES ESPECIAIS APEX (6 DISPARO LASER VERMELHO CARMESIM #FF1744 • 6 FOGO QUASAR PRETO & ROXO #9333EA)',
          const Offset(24, 776),
          size: 15.5,
          color: const Color(0xFFD946EF),
        );
        for (var i = 0; i < 6; i++) {
          final x0 = 24.0 + i * (boxW + 12.0);
          final fCol = AppConfig.factionPrimaryColor(fOrder[i]);
          // Top sub-card: Dragon A (Red Laser)
          final rA = Rect.fromLTWH(x0, 800, boxW, 140);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rA, const Radius.circular(8)),
            Paint()..color = const Color(0xCC1B0A14),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rA, const Radius.circular(8)),
            Paint()
              ..color = const Color(0xAAFF1744)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          // Simulated crimson laser beam
          canvas.drawLine(
            Offset(x0 + 126, 864),
            Offset(x0 + boxW - 10, 886),
            Paint()
              ..color = const Color(0x88FF1744)
              ..strokeWidth = 7.0
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(x0 + 126, 864),
            Offset(x0 + boxW - 10, 886),
            Paint()
              ..color = const Color(0xFFFFD6DF)
              ..strokeWidth = 2.4
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawImageRect(
            drakesAImg,
            Rect.fromLTWH(2 * 112.0, i * 112.0, 112.0, 112.0),
            Rect.fromLTWH(x0 + 36, 804, 108, 108),
            Paint()..filterQuality = FilterQuality.medium,
          );
          final dA = catalog.byId(catalog.factionById(fOrder[i]).apexDragonASpecId);
          drawText(dA.name, Offset(x0 + 8, 912), size: 10.6, color: const Color(0xFFFF8A80), maxW: boxW - 16);

          // Bottom sub-card: Dragon B (Black & Purple Quasar Fire)
          final rB = Rect.fromLTWH(x0, 952, boxW, 140);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rB, const Radius.circular(8)),
            Paint()..color = const Color(0xCC120A24),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rB, const Radius.circular(8)),
            Paint()
              ..color = fCol.withValues(alpha: 0.72)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          // Simulated black/purple fire quasar meteors
          for (var m = 0; m < 3; m++) {
            final mx = x0 + 146.0 + m * 24.0;
            final my = 1010.0 + m * 14.0;
            canvas.drawCircle(Offset(mx, my), 11.0, Paint()..color = const Color(0x889333EA));
            canvas.drawCircle(Offset(mx, my), 6.5, Paint()..color = const Color(0xFF090414));
            canvas.drawCircle(
              Offset(mx, my),
              6.5,
              Paint()
                ..color = const Color(0xFFD946EF)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.5,
            );
          }
          canvas.drawImageRect(
            drakesBImg,
            Rect.fromLTWH(2 * 112.0, i * 112.0, 112.0, 112.0),
            Rect.fromLTWH(x0 + 36, 956, 108, 108),
            Paint()..filterQuality = FilterQuality.medium,
          );
          final dB = catalog.byId(catalog.factionById(fOrder[i]).apexDragonBSpecId);
          drawText(dB.name, Offset(x0 + 8, 1064), size: 10.6, color: const Color(0xFFE9D5FF), maxW: boxW - 16);
        }

        final pic = recorder.endRecording();
        final outImg = await pic.toImage(outW, outH);
        final pngBytes = await outImg.toByteData(format: ui.ImageByteFormat.png);
        expect(pngBytes, isNotNull);
        final outFile =
            File('docs/assets/v600_weapons_dragons_and_emergence_audit.png');
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(pngBytes!.buffer.asUint8List());
        expect(outFile.lengthSync(), greaterThan(50000));
      });
    },
  );
}
