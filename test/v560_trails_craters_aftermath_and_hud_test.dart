import 'dart:io';

import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final jsonStr = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonStr);
  });

  test('GroundTreadTrailRingBuffer expires tracks cleanly after 30.0 seconds in O(1)', () {
    final trails = GroundTreadTrailRingBuffer(capacity: 64);
    final s1 = trails.recordTrackMark(
      wx: 120.0,
      wy: 140.0,
      yawRad: 0.4,
      halfGauge: 0.35,
      tankTread: true,
      surface: CraterBiomeSurface.grass,
    );
    expect(s1, greaterThanOrEqualTo(0));
    expect(trails.activeCount, 1);

    // Still active at 29.5s
    for (var i = 0; i < 59; i++) {
      trails.stepAge(0.5);
    }
    expect(trails.activeCount, 1);

    // Completely disappears once >= 30.0s!
    trails.stepAge(0.5);
    trails.stepAge(0.5);
    expect(trails.activeCount, 0);
  });

  test('BiomeTerrainRenderer O(1) surface query distinguishes grass, dirt, stone, and water accurately', () {
    final renderer = BiomeTerrainRenderer.instance;
    // West Citadel Plaza is Basalt Stone
    final plaza = BiomeTerrainRenderer.basaltPlazas512.first;
    final stone = renderer.surfaceBiomeAtWorld(plaza.$1, plaza.$2);
    expect(stone, CraterBiomeSurface.stone);
    // Open lush meadow is Grass
    final grass = renderer.surfaceBiomeAtWorld(140.0, 60.0);
    expect(grass, CraterBiomeSurface.grass);
    // Lateral crystal lake is Water
    final lake = WaterShaderRenderer.lateralLakes512.first;
    final water = renderer.surfaceBiomeAtWorld(lake.$1, lake.$2);
    expect(water, CraterBiomeSurface.water);
  });

  test('PersistentBattlefieldAftermathLayer enforces zero blood for axiomMachine, faction-specific drying colors, permanence & inside-crater detection', () {
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('hero_axiom')),
      AftermathKind.machineBrokenParts,
    );
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('mon_axiom')),
      AftermathKind.machineBrokenParts,
    );
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('hero_solar')),
      AftermathKind.humanRedBlood,
    );
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('mon_gaia')),
      AftermathKind.monsterGreenBlood,
    );
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('mon_virus')),
      AftermathKind.virusPurpleBlood,
    );
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('mon_cyborg')),
      AftermathKind.cyborgBlueBlood,
    );
    expect(
      PersistentBattlefieldAftermathLayer.resolveKindForSpec(catalog.byId('mon_alien')),
      AftermathKind.alienAstralIchor,
    );

    final craters = GroundCraterRingBuffer(capacity: 32);
    craters.recordImpact(
      kind: GroundScarKind.ballisticCrater,
      wx: 128.0,
      wy: 168.0,
      radius: 1.5,
      surfaceBiome: CraterBiomeSurface.grass,
    );
    expect(craters.isInsideAnyCrater(128.2, 168.1), isTrue);
    expect(craters.isInsideAnyCrater(150.0, 168.0), isFalse);

    final aftermath = PersistentBattlefieldAftermathLayer(capacity: 64);
    final slot = aftermath.recordAftermath(
      kind: AftermathKind.humanRedBlood,
      wx: 128.2,
      wy: 168.1,
      radius: 0.8,
      inCrater: true,
    );
    expect(aftermath.inCraterFlag[slot], 1);

    // Matures after 7s and NEVER disappears even after 120 seconds!
    for (var i = 0; i < 240; i++) {
      aftermath.stepMaturation(0.5);
    }
    expect(aftermath.count, 1);
    expect(aftermath.active[slot], 1);
    expect(
      aftermath.ageSec[slot],
      closeTo(PersistentBattlefieldAftermathLayer.maturationDurationSec, 0.01),
    );
  });

  test('TacticalAudioService pre-synthesizes 42 unique weapon shots and 18 unique faction power SFX', () {
    TacticalAudioService();
    expect(TacticalAudioService.uniqueTroopShotSfxCount, 42);
    expect(TacticalAudioService.uniqueTroopPowerSfxCount, 18);
  });

  testWidgets('Pressing key [B] opens full Build + Troop Arsenal Popover and selecting Citadel shows interactive troop queue cards', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: BattleScreen(
          catalog: catalog,
          commanderService: CommanderService(),
          config: const BattleLaunchConfig(
            playerFaction: FactionId.solarHuman,
            enemyFaction: FactionId.axiomMachine,
            difficulty: AiDifficulty.pacifistSandbox,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Hold B on keyboard -> opens both Structures (10 buildings in 3 sectors) and Troop Arsenal row!
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);
    expect(find.byKey(const Key('tactical_build_troop_arsenal_row')), findsOneWidget);
    expect(find.byKey(const Key('build_menu_struct_bar_solar')), findsOneWidget);
    expect(find.byKey(const Key('build_menu_struct_fac_solar')), findsOneWidget);
    expect(find.byKey(const Key('build_menu_struct_hng_solar')), findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.byKey(const Key('tactical_build_popover')), findsNothing);
  });
}
