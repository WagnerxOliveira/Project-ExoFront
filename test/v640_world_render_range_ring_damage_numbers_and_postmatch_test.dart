import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/match_download_service.dart';
import 'package:exofront/src/ui/widgets/post_match_dossier_overlay.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
  });

  test('V640BlenderWorldRenderer maps all 18 structures cleanly and excludes siege colossus', () {
    final r = V640BlenderWorldRenderer.instance;
    for (final fac in const ['solar', 'axiom', 'cyborg', 'alien', 'gaia', 'virus']) {
      expect(r.hasStructure('str_crystal_$fac'), isTrue);
      expect(r.hasStructure('bas_$fac'), isTrue);
      expect(r.hasStructure('wep_$fac'), isTrue);
    }
    expect(r.hasStructure('wep_solar_siege_colossus'), isFalse);
    expect(r.hasStructure('bar_solar'), isFalse);
  });

  test('FloatingDamageNumberRingBuffer wraps safely at 256 capacity, expires over time, and renders Zero-GC onto elevated terrain', () {
    final w = SimulationWorld.forMap(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: false,
    );

    final buf = FloatingDamageNumberRingBuffer();
    for (var i = 0; i < 300; i++) {
      buf.spawnDamage(
        wx: 100.0 + (i % 7) * 0.5,
        wy: 130.0 + (i % 5) * 0.5,
        damage: 25 + i,
        critical: i % 11 == 0,
      );
    }
    expect(buf.activeCount, lessThanOrEqualTo(FloatingDamageNumberRingBuffer.capacity));
    expect(buf.activeCount, greaterThan(0));

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720));
    buf.render(
      canvas,
      cellSize: 36.0,
      world: w,
      visibleWorldRect: const Rect.fromLTWH(2800, 3800, 1800, 1200),
    );
    rec.endRecording().dispose();

    buf.update(2.5);
    expect(buf.activeCount, equals(0));
    buf.dispose();
  });

  test('Enemy Defense Tower LMB inspection sets inspectedEnemyEntityId without control & renders circular attack range ring', () async {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.phageVirus,
      enableEnemyAi: false,
    );
    await game.onLoad();
    game.onGameResize(Vector2(1280, 720));

    final foeTowerId = game.simWorld.spawnEntity(
      specId: 'wep_virus',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(26),
      y: Fix32.fromInt(168),
    );
    expect(foeTowerId, greaterThan(0));
    final foeSlot = game.simWorld.findSlotByEntityId(foeTowerId);
    game.simWorld.stepTick();
    game.revealAllFog = true;

    game.centerCameraOnWorldCell(26, 168);
    final towerScreen = game.worldCellToScreen(26, 168);
    game.handleTapSelectionOrCommand(
      towerScreen,
      mode: TacticalTouchMode.select,
    );
    expect(game.inspectedEnemyEntityId, equals(foeTowerId));
    expect(game.selectedEntityIds, isEmpty);
    expect(game.hudNotifier.value.inspectedEnemyEntityId, equals(foeTowerId));
    expect(
      game.hudNotifier.value.inspectedEnemyRangeCells,
      closeTo(catalog.byId('wep_virus').attackRangeMilliCells / 1000.0, 0.05),
    );

    final rec = ui.PictureRecorder();
    game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720)));
    rec.endRecording().dispose();

    // Tapping empty ground clears inspected enemy tower
    game.handleTapSelectionOrCommand(
      Offset(towerScreen.dx + 220, towerScreen.dy),
      mode: TacticalTouchMode.select,
    );
    expect(game.inspectedEnemyEntityId, isNull);
    expect(foeSlot, greaterThanOrEqualTo(0));
    game.onRemove();
  });

  test('MatchPostReport v6.4.0 JSON archive exports damageTaken, damageCategories, specialWeapons & timeline', () {
    final w = SimulationWorld(
      catalog: catalog,
      mapWidth: 128,
      mapHeight: 96,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.axiomMachine,
      enableEnemyAi: false,
    );
    final h0Id = w.spawnEntity(
      specId: 'hero_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(40),
      y: Fix32.fromInt(48),
    );
    w.spawnEntity(
      specId: 'hero_axiom',
      teamId: SimulationWorld.team1,
      x: Fix32.fromDouble(41.5),
      y: Fix32.fromInt(48),
    );
    w.enqueueCommand(
      CastAbilityCommand(
        scheduledTick: 2,
        teamId: SimulationWorld.team0,
        sequence: 1,
        casterEntityId: h0Id,
      ),
    );
    for (var t = 0; t < 40; t++) {
      w.stepTick();
    }
    final report = MatchPostReport.capture(
      world: w,
      localTeam: 0,
      mapId: 'terra_3021_nexus',
      mapName: 'Vale da Singularidade Vivo',
      mode: 'duel',
    );
    final replay = MatchReplay(
      title: 'v6.4.0 Metrics Check',
      mapId: 'terra_3021_nexus',
      mode: 'duel',
      playerFaction: 'solarHuman',
      enemyFaction: 'axiomMachine',
      localTeam: 0,
      aiTeam: 1,
      aiDifficulty: 'recruit',
      enableEnemyAi: false,
      rngSeed: 302101,
      catalogChecksum: catalog.checksumHex,
      finalTick: w.currentTick,
      finalStateHash: w.stateHashHex,
      recordedAtIso: '2026-12-10T12:00:00Z',
      commands: w.recordedCommands,
    );
    final raw = MatchDownloadService.buildExportJson(
      replay: replay,
      report: report,
      catalog: catalog,
    );
    expect(raw, contains('"exportFormat": "terravein_match_archive_v6.4.0"'));
    expect(raw, contains('"damageTaken"'));
    expect(raw, contains('"damageCategories"'));
    expect(raw, contains('"specialWeapons"'));
    expect(raw, contains('"timeline"'));
  });

  testWidgets(
      'PostMatchDossierOverlay renders VITORIOSO & DERROTADO side-by-side and toggles Ver Gráficos cleanly at 1920x1080, 1280x720 & 800x360',
      (tester) async {
    final report = MatchPostReport(
      won: true,
      winningCauseCode: SimulationWorld.winCauseCommanderEliminated,
      localTeam: 0,
      enemyTeam: 1,
      localFaction: FactionId.solarHuman,
      enemyFaction: FactionId.phageVirus,
      mapId: 'terra_3021_nexus',
      mapName: 'Vale da Singularidade Vivo',
      difficultyLabel: 'Veterano',
      mode: 'duel',
      finalTick: 3200,
      durationSeconds: 160,
      finalStateHashHex: '96a3dac7',
      catalogChecksumHex: catalog.checksumHex,
      playerKills: 24,
      enemyKills: 9,
      playerTroopsKilled: 18,
      enemyTroopsKilled: 7,
      playerDamageDealt: 14200,
      enemyDamageDealt: 6400,
      playerDamageTaken: 6400,
      enemyDamageTaken: 14200,
      playerStructuresBuilt: 11,
      enemyStructuresBuilt: 6,
      playerCrystalsPlugged: 3,
      enemyCrystalsPlugged: 1,
      playerUnitsTrained: 28,
      enemyUnitsTrained: 15,
      playerPeakTroops: 22,
      enemyPeakTroops: 11,
      playerTotalMana: 4200,
      enemyTotalMana: 2100,
      playerRoster: const <TeamSpecCombatStat>[
        TeamSpecCombatStat(
          specId: 'hero_solar',
          trainedCount: 1,
          aliveCount: 1,
          killsCount: 8,
          damageDealt: 5400,
          damageTaken: 1800,
        ),
        TeamSpecCombatStat(
          specId: 'mac_solar',
          trainedCount: 6,
          aliveCount: 4,
          killsCount: 10,
          damageDealt: 6200,
          damageTaken: 3100,
        ),
      ],
      enemyRoster: const <TeamSpecCombatStat>[
        TeamSpecCombatStat(
          specId: 'hero_virus',
          trainedCount: 1,
          aliveCount: 0,
          killsCount: 4,
          damageDealt: 3200,
          damageTaken: 7800,
        ),
      ],
      playerSpecialWeapons: const <TeamSpecialWeaponStat>[
        TeamSpecialWeaponStat(
          specId: 'hero_solar',
          label: 'Convergência Helioprisma (Aurélio Vance)',
          shotsFired: 5,
          damageDealt: 2850,
          isHeroAbility: true,
        ),
      ],
      enemySpecialWeapons: const <TeamSpecialWeaponStat>[],
      playerDamageCategories: const TeamDamageCategoryTotals(
        byHero: 3100,
        byTroops: 6200,
        byDefense: 2050,
        bySpecial: 2850,
      ),
      enemyDamageCategories: const TeamDamageCategoryTotals(
        byHero: 2400,
        byTroops: 2900,
        byDefense: 1100,
        bySpecial: 0,
      ),
      timelineSamples: const <MatchTimelineSample>[
        MatchTimelineSample(
          tick: 0,
          damageDealt0: 0,
          damageDealt1: 0,
          damageTaken0: 0,
          damageTaken1: 0,
          mana0: 480,
          mana1: 480,
          troops0: 2,
          troops1: 2,
          kills0: 0,
          kills1: 0,
          crystals0: 0,
          crystals1: 0,
        ),
        MatchTimelineSample(
          tick: 1600,
          damageDealt0: 6800,
          damageDealt1: 2900,
          damageTaken0: 2900,
          damageTaken1: 6800,
          mana0: 2100,
          mana1: 1100,
          troops0: 14,
          troops1: 8,
          kills0: 10,
          kills1: 3,
          crystals0: 2,
          crystals1: 1,
        ),
        MatchTimelineSample(
          tick: 3200,
          damageDealt0: 14200,
          damageDealt1: 6400,
          damageTaken0: 6400,
          damageTaken1: 14200,
          mana0: 4200,
          mana1: 2100,
          troops0: 22,
          troops1: 11,
          kills0: 24,
          kills1: 9,
          crystals0: 3,
          crystals1: 1,
        ),
      ],
    );

    for (final sz in const <Size>[
      Size(1920, 1080),
      Size(1280, 720),
      Size(800, 360),
    ]) {
      tester.view.physicalSize = sz;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            backgroundColor: AppConfig.bgVoid,
            body: PostMatchDossierOverlay(
              report: report,
              catalog: catalog,
              replay: null,
              onNewBattle: () {},
              onMainMenu: () {},
              onDownloadOverride: () async => 'demo.terravein.json',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('post_match_winner_column')), findsOneWidget);
      expect(find.byKey(const Key('post_match_loser_column')), findsOneWidget);
      expect(find.text('VITORIOSO'), findsOneWidget);
      expect(find.text('DERROTADO'), findsOneWidget);
      expect(find.text('VOCÊ'), findsOneWidget);
      expect(find.text('RIVAL'), findsOneWidget);
      expect(find.text('ARMAS ESPECIAIS & PODER [Q]'), findsNWidgets(2));

      // Toggle to Ver Gráficos Observatory
      await tester.tap(find.byKey(const Key('post_match_view_charts_button')));
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('post_match_charts_observatory')), findsOneWidget);
      expect(find.text('Soberano'), findsOneWidget);
      expect(find.text('Especiais'), findsOneWidget);

      // Toggle back to Split-Screen Dossier
      await tester.tap(find.byKey(const Key('post_match_view_charts_button')));
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('post_match_winner_column')), findsOneWidget);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
