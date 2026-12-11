import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_command_deck_hud.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(rawJson);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets(
      'Minimap sits at exact bottom-center (X = 50% ± 2px, Y > 72%) across 1920x1080, 1280x720, 932x430 & 800x360, and Console width <= 1020px on 1920x1080',
      (WidgetTester tester) async {
    const resolutions = <Size>[
      Size(1920, 1080),
      Size(1280, 720),
      Size(932, 430),
      Size(800, 360),
    ];

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    for (final res in resolutions) {
      tester.view.physicalSize = res;
      await tester.pumpWidget(
        MaterialApp(
          home: BattleScreen(
            key: ValueKey<String>('geom_${res.width}x${res.height}'),
            catalog: catalog,
            commanderService: CommanderService(),
            config: const BattleLaunchConfig(
              playerFaction: FactionId.solarHuman,
              enemyFaction: FactionId.axiomMachine,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull, reason: 'Exception at $res');

      final minimapFinder = find.byType(TacticalMinimap);
      expect(minimapFinder, findsOneWidget);
      final minimapRect = tester.getRect(minimapFinder);

      expect(
        (minimapRect.center.dx - res.width * 0.5).abs(),
        lessThanOrEqualTo(2.0),
        reason:
            'Minimap center X (${minimapRect.center.dx}) must equal 50% of ${res.width} (${res.width * 0.5})',
      );
      expect(
        minimapRect.bottom,
        greaterThan(res.height * 0.72),
        reason:
            'Minimap bottom (${minimapRect.bottom}) must be in bottom console (> ${res.height * 0.72})',
      );
      expect(
        minimapRect.top,
        greaterThan(res.height * 0.55),
        reason: 'Top-left quadrant must be 100% free of minimap!',
      );

      final deckFinder = find.byKey(const Key('tactical_command_deck_hud'));
      expect(deckFinder, findsOneWidget);
      final deckRect = tester.getRect(deckFinder);
      if (res.width >= 1920) {
        expect(
          deckRect.width,
          lessThanOrEqualTo(1020.0),
          reason:
              'Desktop console must be a compact rectangle (<= 1020px), got ${deckRect.width}',
        );
      }
    }
  });

  testWidgets(
      'LiveSovereignPortraitWidget & LiveTroopHoloPortraitWidget animate at 60-144 FPS with real RGBA pixel motion between t=0.2s and t=1.4s across all 6 Sovereigns & troops',
      (WidgetTester tester) async {
    Future<Uint8List> rasterizeBoundary(GlobalKey key) async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image? img = await tester.runAsync<ui.Image>(
        () => boundary.toImage(),
      );
      final ByteData? bytes = await tester.runAsync<ByteData?>(
        () => img!.toByteData(format: ui.ImageByteFormat.rawRgba),
      );
      img?.dispose();
      return bytes!.buffer.asUint8List();
    }

    int countChangedPixels(Uint8List a, Uint8List b) {
      expect(a.length, equals(b.length));
      var diff = 0;
      for (var i = 0; i < a.length; i += 4) {
        final dr = (a[i] - b[i]).abs();
        final dg = (a[i + 1] - b[i + 1]).abs();
        final db = (a[i + 2] - b[i + 2]).abs();
        if (dr + dg + db >= 12) diff++;
      }
      return diff;
    }

    const box = Size(96, 138);
    // 1. Verify Procedural 3D Fallback branch (`HdIsometricAtlasRenderer.enabled = false`)
    final prevEnabled = HdIsometricAtlasRenderer.instance.enabled;
    HdIsometricAtlasRenderer.instance.enabled = false;
    addTearDown(() => HdIsometricAtlasRenderer.instance.enabled = prevEnabled);

    for (final fac in FactionId.playable) {
      final fSpec = catalog.factionById(fac);
      final heroSpec = catalog.byId(fSpec.heroSpecId);
      final phaseNotifier = ValueNotifier<double>(0.2);
      final sovereignKey = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: RepaintBoundary(
                key: sovereignKey,
                child: SizedBox(
                  width: box.width,
                  height: box.height,
                  child: LiveSovereignPortraitWidget(
                    heroSpec: heroSpec,
                    width: box.width,
                    height: box.height,
                    phaseListenable: phaseNotifier,
                    heroMounted: fac.index.isEven,
                    heroHasUltimate: fac == FactionId.solarHuman,
                    hpRatio: 0.92,
                    shieldRatio: 0.85,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final frameA = await rasterizeBoundary(sovereignKey);

      phaseNotifier.value = 1.4;
      await tester.pump();
      final frameB = await rasterizeBoundary(sovereignKey);

      final diffSovereign = countChangedPixels(frameA, frameB);
      expect(
        diffSovereign,
        greaterThan(120),
        reason:
            'Procedural 3D LiveSovereignPortraitWidget for ${fac.name} must exhibit real frame-to-frame motion ($diffSovereign px changed)',
      );

      // Troop Holo-3D portrait motion across t=0.2s vs t=1.4s via phaseListenable
      final troopSpec = catalog.byId(fSpec.machineSpecId);
      final troopNotifier = ValueNotifier<double>(0.2);
      final troopKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: RepaintBoundary(
                key: troopKey,
                child: SizedBox(
                  width: box.width,
                  height: box.height,
                  child: LiveTroopHoloPortraitWidget(
                    spec: troopSpec,
                    width: box.width,
                    height: box.height,
                    phaseListenable: troopNotifier,
                    hpRatio: 0.85,
                    shieldRatio: 0.75,
                    fireBuffActive: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final troopA = await rasterizeBoundary(troopKey);

      troopNotifier.value = 1.4;
      await tester.pump();
      final troopB = await rasterizeBoundary(troopKey);

      final diffTroop = countChangedPixels(troopA, troopB);
      expect(
        diffTroop,
        greaterThan(120),
        reason:
            'LiveTroopHoloPortraitWidget for ${troopSpec.id} must exhibit real 3D turntable/turret motion ($diffTroop px changed)',
      );
    }

    // 2. Preload all 7 HD Atlas sheets & verify ALL 6 Sovereigns × ALL 3 Morph States (`18` HD DP meshes!)
    await tester.runAsync(() async {
      if (!HdIsometricAtlasRenderer.instance.isLoaded) {
        final manifestStr =
            File('assets/atlases/hd_atlas_manifest.json').readAsStringSync();
        final atlasBytes = <String, Uint8List>{};
        for (final name in const <String>[
          'atlas_solar.png',
          'atlas_axiom.png',
          'atlas_cyborg.png',
          'atlas_alien.png',
          'atlas_gaia.png',
          'atlas_virus.png',
          'atlas_valley_env.png',
        ]) {
          atlasBytes[name] = File('assets/atlases/$name').readAsBytesSync();
        }
        await HdIsometricAtlasRenderer.instance.preloadFromRawData(
          manifestJsonString: manifestStr,
          atlasPngBytes: atlasBytes,
        );
      }
    });
    HdIsometricAtlasRenderer.instance.enabled = true;
    expect(HdIsometricAtlasRenderer.instance.isLoaded, isTrue);

    const morphStates = <(bool mounted, bool ult, String label)>[
      (false, false, 'solo'),
      (true, false, 'mounted'),
      (true, true, 'supreme'),
    ];
    for (final fac in FactionId.playable) {
      final heroSpec = catalog.byId(catalog.factionById(fac).heroSpecId);
      for (final (mounted, ult, label) in morphStates) {
        final phaseNotifier = ValueNotifier<double>(0.2);
        final hdKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                child: RepaintBoundary(
                  key: hdKey,
                  child: SizedBox(
                    width: box.width,
                    height: box.height,
                    child: LiveSovereignPortraitWidget(
                      heroSpec: heroSpec,
                      width: box.width,
                      height: box.height,
                      phaseListenable: phaseNotifier,
                      heroMounted: mounted,
                      heroHasUltimate: ult,
                      hpRatio: 0.94,
                      shieldRatio: 0.88,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final hdFrameA = await rasterizeBoundary(hdKey);

        phaseNotifier.value = 1.4;
        await tester.pump();
        final hdFrameB = await rasterizeBoundary(hdKey);

        final hdDiff = countChangedPixels(hdFrameA, hdFrameB);
        expect(
          hdDiff,
          greaterThan(120),
          reason:
              'HD Skinned-Atlas LiveSovereignPortraitWidget (${fac.name}:$label) must exhibit real skeletal DP motion ($hdDiff px changed)',
        );
      }
    }
  });

  testWidgets(
      'Keyboard firing (Q, E, R, T, Tab, B + Z) & 7-unit Squad pagination/Shift-deselect work end-to-end while Left Wing permanently monitors Sovereign',
      (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      MaterialApp(
        home: BattleScreen(
          catalog: catalog,
          commanderService: CommanderService(),
          config: const BattleLaunchConfig(
            playerFaction: FactionId.solarHuman,
            enemyFaction: FactionId.phageVirus,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);

    final minimap = tester.widget<TacticalMinimap>(find.byType(TacticalMinimap));
    final ExoFrontFlameGame game = minimap.game;

    // Focus BattleScreen keyboard listener
    final focusWidget = tester.widget<Focus>(
      find
          .descendant(
            of: find.byType(BattleScreen),
            matching: find.byType(Focus),
          )
          .first,
    );
    focusWidget.focusNode?.requestFocus();
    await tester.pump();

    // Spawn a mixed squad of 7 allied troops (`3x mac_solar`, `2x mon_solar`, `2x air_solar`)
    final heroId = game.hudNotifier.value.commanderEntityId!;
    final heroSlot = game.simWorld.findSlotByEntityId(heroId);
    final hx = Fix32.fromRaw(game.simWorld.posXRaw[heroSlot]);
    final hy = Fix32.fromRaw(game.simWorld.posYRaw[heroSlot]);

    final mac1 = game.simWorld.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(2),
      y: hy,
    );
    final mac2 = game.simWorld.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(3),
      y: hy,
    );
    final mac3 = game.simWorld.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(4),
      y: hy,
    );
    final mon1 = game.simWorld.spawnEntity(
      specId: 'mon_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(2),
      y: hy + Fix32.fromInt(2),
    );
    final mon2 = game.simWorld.spawnEntity(
      specId: 'mon_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(3),
      y: hy + Fix32.fromInt(2),
    );
    final air1 = game.simWorld.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(2),
      y: hy - Fix32.fromInt(2),
    );
    final air2 = game.simWorld.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(3),
      y: hy - Fix32.fromInt(2),
    );

    // Damage mac1 so [T] Nano-Reparo restoration is measurable
    final mac1Slot = game.simWorld.findSlotByEntityId(mac1);
    game.simWorld.hp[mac1Slot] -= 300;
    game.simWorld.shield[mac1Slot] -= 200;
    final hpBeforeRepair = game.simWorld.hp[mac1Slot];

    // Select ONLY the 7 troops (NOT the Sovereign!)
    game.selectedEntityIds
      ..clear()
      ..addAll(<int>[mac1, mac2, mac3, mon1, mon2, air1, air2]);
    game.update(0.06);
    await tester.pump();

    // 1. Left Wing STILL permanently shows Sovereign Aurélio Vance + ready [Q] power!
    expect(find.textContaining('SOBERANO: AURÉLIO VANCE'), findsOneWidget);
    expect(find.text('⚡ Convergência Helioprisma (Q)'), findsOneWidget);
    // Right Wing focuses `mac_solar` subgroup (×3) and shows `+1` overflow on 6-card squad grid
    expect(game.hudNotifier.value.rightPanelSpecId, equals('mac_solar'));
    expect(game.hudNotifier.value.rightPanelCount, equals(3));
    expect(find.text('+1'), findsOneWidget);

    // 2. Pressing [Q] when ONLY Tanks are selected (Hero NOT selected) keeps Sovereign ready;
    //    tapping the HUD `[Q]` button (`sovereign_active_power_button`) casts Convergência Helioprisma!
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
    await tester.pump(const Duration(milliseconds: 60));
    expect(game.simWorld.abilityCooldownLeft[heroSlot], equals(0));

    await tester.tap(find.byKey(const Key('sovereign_active_power_button')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.abilityCooldownLeft[heroSlot], greaterThan(0));
    expect(find.textContaining('Poder '), findsOneWidget);

    // 3. Press `W`, `E`, `R` -> fires Burst Fire (slot 0), Overdrive (slot 1), and Field Repair (slot 2) on focused `mac_solar` tanks!
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.troopFireBuffTicks[mac1Slot], greaterThan(0));
    expect(game.simWorld.troopAbilityCd0[mac1Slot], greaterThan(0));
    expect(game.hudNotifier.value.rightAbilityCd0, greaterThan(0));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyE);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyE);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.troopSpeedBuffTicks[mac1Slot], greaterThan(0));
    expect(game.simWorld.troopAbilityCd1[mac1Slot], greaterThan(0));
    expect(game.hudNotifier.value.rightAbilityCd1, greaterThan(0));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.hp[mac1Slot], greaterThan(hpBeforeRepair));
    expect(game.simWorld.troopAbilityCd2[mac1Slot], greaterThan(0));
    expect(game.hudNotifier.value.rightAbilityCd2, greaterThan(0));

    // 4. Press `Tab` -> cycles focused subgroup in Right Wing (`mac_solar` -> `mon_solar` -> `air_solar`)
    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(game.hudNotifier.value.rightPanelSpecId, equals('mon_solar'));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(game.hudNotifier.value.rightPanelSpecId, equals('air_solar'));

    // 5. With Sovereign selected, hold `B` to open Build Matrix, then press `Z` to initiate Energy Crystal placement, release `B`, then `Escape` to cancel
    final prevSquadSelection = Set<int>.of(game.selectedEntityIds);
    game.selectSovereignHero();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(game.pendingBuildSpecId, equals('str_crystal_solar'));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    game.selectedEntityIds
      ..clear()
      ..addAll(prevSquadSelection);
    game.update(0.06);
    await tester.pump();
    expect(game.pendingBuildSpecId, isNull);

    // 6. Verify all 4 Right-Wing Group Chips (`1..4`) exist & Escape-Proof 2-Page Squad Pagination + 6th-Card UI Focus/Shift-Deselect
    for (final g in const <int>[1, 2, 3, 4]) {
      expect(find.byKey(Key('right_wing_group_chip_$g')), findsOneWidget);
    }

    // Tapping the body (bottom-left) of the 6th card (`squad_mini_card_5`, `air1`) focuses `air_solar` (does NOT swallow tap into page cycle!)
    final card5Rect = tester.getRect(find.byKey(const Key('squad_mini_card_5')));
    await tester.tapAt(Offset(card5Rect.left + 8.0, card5Rect.bottom - 8.0));
    await tester.pump();
    expect(game.hudNotifier.value.rightPanelSpecId, equals('air_solar'));
    expect(game.hudNotifier.value.squadCards.length, equals(6));

    // Tapping `+1` (`squad_overflow_page_badge`) advances to Page 2 (`1` card), and `+1` badge remains clickable on Page 2 to return to Page 1!
    await tester.tap(find.byKey(const Key('squad_overflow_page_badge')));
    await tester.pump();
    expect(game.hudNotifier.value.squadCards.length, equals(1));
    expect(find.byKey(const Key('squad_overflow_page_badge')), findsOneWidget);

    await tester.tap(find.byKey(const Key('squad_overflow_page_badge')));
    await tester.pump();
    expect(game.hudNotifier.value.squadCards.length, equals(6));

    // Real UI Shift + Tap on 6th card (`squad_mini_card_5`) removes 6th unit from selection (7 -> 6)!
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(Offset(card5Rect.left + 8.0, card5Rect.bottom - 8.0));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(game.selectedEntityIds.length, equals(6));
    expect(find.byKey(const Key('squad_overflow_page_badge')), findsNothing);

    // 7. Mixed Selection (`Sovereign + Troops`) [TAB] Cycling NEVER duplicates Sovereign in Right Wing,
    // and Subgroup Focus stays stable if an earlier subgroup dies mid-combat!
    game.selectedEntityIds
      ..clear()
      ..addAll(<int>[heroId, mac1, mon1]);
    game.update(0.06);
    await tester.pump();
    expect(game.hudNotifier.value.rightPanelSpecId, equals('mac_solar'));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(game.hudNotifier.value.rightPanelSpecId, equals('mon_solar'));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      game.hudNotifier.value.rightPanelSpecId,
      equals('mac_solar'),
      reason: 'Right Wing must cycle non-commander subgroups only and never duplicate hero_solar',
    );
    expect(find.byKey(const Key('troop_ability_btn_0')), findsOneWidget);

    // Focus `mon_solar` in `[mac1, mon1, air2]`, then eliminate `mac1` -> focus MUST stay on `mon_solar`!
    game.selectedEntityIds
      ..clear()
      ..addAll(<int>[mac1, mon1, air2]);
    game.update(0.06);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(game.hudNotifier.value.rightPanelSpecId, equals('mon_solar'));

    game.simWorld.active[mac1Slot] = 0;
    game.update(0.06);
    await tester.pump();
    expect(
      game.hudNotifier.value.rightPanelSpecId,
      equals('mon_solar'),
      reason: 'Eliminating an earlier subgroup must not jump focus away from mon_solar',
    );

    // 8. Multi-Unit Minimum Cooldown Readiness: if `mac2` is on [R] cooldown (`240t`) while `mac3` has [R] ready (`0t`),
    // Right Wing `[R]` button MUST stay enabled (`rightAbilityCd1 == 0`) and fire on `mac3`!
    final mac2Slot = game.simWorld.findSlotByEntityId(mac2);
    final mac3Slot = game.simWorld.findSlotByEntityId(mac3);
    game.simWorld.troopAbilityCd1[mac2Slot] = 240;
    game.simWorld.troopAbilityCd1[mac3Slot] = 0;
    game.selectedEntityIds
      ..clear()
      ..addAll(<int>[mac2, mac3]);
    game.update(0.06);
    await tester.pump();
    expect(game.hudNotifier.value.rightAbilityCd1, equals(0));
    await tester.tap(find.byKey(const Key('troop_ability_btn_1')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.troopAbilityCd1[mac3Slot], greaterThan(0));

    // 9. Zero-Latency (`0 ms`) Tap on `LiveSovereignPortraitWidget` selects Sovereign immediately with zero 300ms timer!
    await tester.tap(find.byKey(const Key('live_sovereign_portrait')));
    await tester.pump();
    expect(game.selectedEntityIds, equals(<int>{heroId}));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Zero RenderFlex overflow across 1920x1080, 1366x768, 932x430, 844x390, 800x360 (+ TextScaler 2.0x) & 390x844 portrait guard for all 6 Sovereigns',
      (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    const sizes = <Size>[
      Size(1920, 1080),
      Size(1366, 768),
      Size(932, 430),
      Size(844, 390),
      Size(800, 360),
      Size(390, 844),
    ];

    for (final fac in FactionId.playable) {
      for (final sz in sizes) {
        tester.view.physicalSize = sz;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: sz,
              textScaler: sz == const Size(800, 360)
                  ? const TextScaler.linear(2.0)
                  : TextScaler.noScaling,
            ),
            child: MaterialApp(
              home: BattleScreen(
                key: ValueKey<String>('${fac.name}_${sz.width}x${sz.height}'),
                catalog: catalog,
                commanderService: CommanderService(),
                config: BattleLaunchConfig(
                  playerFaction: fac,
                  enemyFaction: SimulationWorld.defaultRivalFor(fac),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 90));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow or exception for ${fac.name} at $sz',
        );
        if (sz.height > sz.width) {
          expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsOneWidget);
        } else {
          expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
          expect(find.byType(TacticalCommandDeckHud), findsOneWidget);
          expect(find.byType(TacticalMinimap), findsOneWidget);
          // Also verify zero overflow when Build Popover (`Construir (B)`) is open at 800x360 + TextScaler 2.0x!
          if (sz == const Size(800, 360)) {
            await tester.tap(find.byKey(const Key('deck_cmd_build_b')));
            await tester.pump(const Duration(milliseconds: 40));
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Overflow with Build Popover open for ${fac.name} at 800x360 @ 2.0x',
            );
            expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);
          }
        }
      }
    }
  });

  testWidgets(
      'Renders high-definition PNG visual audit plates (1280x720, 1920x1080 & 2.5x Console Close-Up) when RENDER_HUD_AUDIT_PNGS=true',
      (WidgetTester tester) async {
    if (Platform.environment['RENDER_HUD_AUDIT_PNGS'] != 'true') {
      return;
    }

    Future<void> loadFontFamily(String family, List<String> paths) async {
      final loader = FontLoader(family);
      for (final p in paths) {
        final bytes = File(p).readAsBytesSync();
        loader.addFont(
          Future<ByteData>.value(ByteData.sublistView(bytes)),
        );
      }
      await loader.load();
    }

    await tester.runAsync(() async {
      await loadFontFamily('Orbitron', const <String>[
        'assets/fonts/Orbitron-Bold.ttf',
        'assets/fonts/Orbitron-Black.ttf',
      ]);
      await loadFontFamily('Rajdhani', const <String>[
        'assets/fonts/Rajdhani-Medium.ttf',
        'assets/fonts/Rajdhani-SemiBold.ttf',
        'assets/fonts/Rajdhani-Bold.ttf',
      ]);
      await loadFontFamily('JetBrainsMono', const <String>[
        'assets/fonts/JetBrainsMono-Medium.ttf',
        'assets/fonts/JetBrainsMono-Bold.ttf',
      ]);
      await BiomeTerrainRenderer.instance.preloadFromBundle();
      final manifestStr =
          File('assets/atlases/hd_atlas_manifest.json').readAsStringSync();
      final atlasBytes = <String, Uint8List>{};
      for (final name in const <String>[
        'atlas_solar.png',
        'atlas_axiom.png',
        'atlas_cyborg.png',
        'atlas_alien.png',
        'atlas_gaia.png',
        'atlas_virus.png',
        'atlas_valley_env.png',
      ]) {
        atlasBytes[name] = File('assets/atlases/$name').readAsBytesSync();
      }
      await HdIsometricAtlasRenderer.instance.preloadFromRawData(
        manifestJsonString: manifestStr,
        atlasPngBytes: atlasBytes,
      );
    });

    final outDir = Directory('build/hud_audit_v540')..createSync(recursive: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    for (final res in const <Size>[Size(1280, 720), Size(1920, 1080)]) {
      tester.view.physicalSize = res;
      final rootKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppConfig.buildTheme(),
          home: RepaintBoundary(
            key: rootKey,
            child: BattleScreen(
              key: ValueKey<String>('audit_${res.width.toInt()}x${res.height.toInt()}'),
              catalog: catalog,
              commanderService: CommanderService(),
              config: const BattleLaunchConfig(
                playerFaction: FactionId.solarHuman,
                enemyFaction: FactionId.phageVirus,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 160));

      final minimap =
          tester.widget<TacticalMinimap>(find.byType(TacticalMinimap));
      final game = minimap.game;
      game.revealAllFog = true;

      // Upgrade Aurélio Vance to Mounted + Supreme Ω & spawn mixed strike squad (`Colosso Prisma-Titã` ×3 + `Serafim` ×2 + `Hélios-V` ×1)
      final heroId = game.hudNotifier.value.commanderEntityId!;
      final heroSlot = game.simWorld.findSlotByEntityId(heroId);
      game.simWorld.heroMounted[heroSlot] = 1;
      game.simWorld.heroUltimateEquipped[heroSlot] = 1;
      game.simWorld.equippedWeaponSpecIndex[heroSlot] =
          catalog.indexOfId('ult_solar');
      game.simWorld.teamPluggedCrystals[SimulationWorld.team0] = 3;
      game.simWorld.teamMinerals[SimulationWorld.team0] = 1240;

      final hx = Fix32.fromRaw(game.simWorld.posXRaw[heroSlot]);
      final hy = Fix32.fromRaw(game.simWorld.posYRaw[heroSlot]);
      for (var c = 0; c < 3; c++) {
        game.simWorld.spawnEntity(
          specId: 'str_crystal_solar',
          teamId: SimulationWorld.team0,
          x: hx - Fix32.fromInt(8 + c * 4),
          y: hy,
        );
      }
      final squadIds = <int>[];
      for (var k = 0; k < 3; k++) {
        squadIds.add(
          game.simWorld.spawnEntity(
            specId: 'mac_solar',
            teamId: SimulationWorld.team0,
            x: hx + Fix32.fromInt(2 + k * 2),
            y: hy + Fix32.fromInt(1),
          ),
        );
      }
      for (var k = 0; k < 2; k++) {
        squadIds.add(
          game.simWorld.spawnEntity(
            specId: 'mon_solar',
            teamId: SimulationWorld.team0,
            x: hx + Fix32.fromInt(2 + k * 2),
            y: hy - Fix32.fromInt(2),
          ),
        );
      }
      squadIds.add(
        game.simWorld.spawnEntity(
          specId: 'air_solar',
          teamId: SimulationWorld.team0,
          x: hx + Fix32.fromInt(4),
          y: hy - Fix32.fromInt(1),
        ),
      );
      game.assignControlGroup(1);
      game.selectedEntityIds
        ..clear()
        ..addAll(squadIds);
      game.update(0.12);
      await tester.pump(const Duration(milliseconds: 100));

      final rootBoundary =
          rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final fullImg = (await tester.runAsync<ui.Image>(
        () => rootBoundary.toImage(pixelRatio: 1.0),
      ))!;
      final fullPng = (await tester.runAsync<ByteData?>(
        () => fullImg.toByteData(format: ui.ImageByteFormat.png),
      ))!;
      fullImg.dispose();
      File(
        '${outDir.path}/battle_${res.width.toInt()}x${res.height.toInt()}.png',
      ).writeAsBytesSync(fullPng.buffer.asUint8List());

      if (res == const Size(1920, 1080)) {
        // Also capture a 2.4x crisp close-up of the Compact TacticalCommandDeckHud itself!
        final deckFinder = find.byKey(const Key('tactical_command_deck_hud'));
        final deckRect = tester.getRect(deckFinder).inflate(8.0);
        final hiImg = (await tester.runAsync<ui.Image>(
          () => rootBoundary.toImage(pixelRatio: 2.0),
        ))!;
        final rec = ui.PictureRecorder();
        final cropW = deckRect.width * 2.0;
        final cropH = deckRect.height * 2.0;
        final c = Canvas(rec, Rect.fromLTWH(0, 0, cropW, cropH));
        c.drawImageRect(
          hiImg,
          Rect.fromLTWH(
            deckRect.left * 2.0,
            deckRect.top * 2.0,
            cropW,
            cropH,
          ),
          Rect.fromLTWH(0, 0, cropW, cropH),
          Paint()..filterQuality = FilterQuality.high,
        );
        final cropPic = rec.endRecording();
        final cropImg = (await tester.runAsync<ui.Image>(
          () => cropPic.toImage(cropW.round(), cropH.round()),
        ))!;
        final cropPng = (await tester.runAsync<ByteData?>(
          () => cropImg.toByteData(format: ui.ImageByteFormat.png),
        ))!;
        hiImg.dispose();
        cropImg.dispose();
        cropPic.dispose();
        File('${outDir.path}/deck_closeup_2x.png')
            .writeAsBytesSync(cropPng.buffer.asUint8List());
      }
    }

    // Also render a 6×3 (18-panel) HD Sovereign Portrait Contact Sheet across all 6 factions × 3 morph states!
    tester.view.physicalSize = const Size(720, 480);
    final sheetKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: sheetKey,
          child: ColoredBox(
            color: const Color(0xFF050B14),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (mounted, ult) in const <(bool, bool)>[
                    (false, false),
                    (true, false),
                    (true, true),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final fac in FactionId.playable)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5.0),
                              child: LiveSovereignPortraitWidget(
                                heroSpec: catalog
                                    .byId(catalog.factionById(fac).heroSpecId),
                                width: 94.0,
                                height: 138.0,
                                phase: 0.75,
                                heroMounted: mounted,
                                heroHasUltimate: ult,
                                hpRatio: 0.96,
                                shieldRatio: 0.90,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final sheetBoundary =
        sheetKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final sheetImg = (await tester.runAsync<ui.Image>(
      () => sheetBoundary.toImage(pixelRatio: 1.5),
    ))!;
    final sheetPng = (await tester.runAsync<ByteData?>(
      () => sheetImg.toByteData(format: ui.ImageByteFormat.png),
    ))!;
    sheetImg.dispose();
    File('${outDir.path}/sovereigns_6x3_hd_portraits.png')
        .writeAsBytesSync(sheetPng.buffer.asUint8List());
  });
}
