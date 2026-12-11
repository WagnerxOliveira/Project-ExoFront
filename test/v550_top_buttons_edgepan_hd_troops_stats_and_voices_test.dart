import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront/src/services/tactical_cursor_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/main_menu_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_command_deck_hud.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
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

  Future<void> ensureHdAtlasesLoaded(WidgetTester tester) async {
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
  }

  testWidgets(
      '1. Vertical Ergonomic Inversion & O(1) HUD Safe-Zone Edge-Scroll Shield: [A][S][B][1..6] & 6 Troop Squares sit at TOP of console, and mouse over HUD/Build never triggers downward pan',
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
            enemyFaction: FactionId.axiomMachine,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);

    final minimap =
        tester.widget<TacticalMinimap>(find.byType(TacticalMinimap));
    final ExoFrontFlameGame game = minimap.game;

    final deckRect =
        tester.getRect(find.byKey(const Key('tactical_command_deck_hud')));
    final topCmdRect =
        tester.getRect(find.byKey(const Key('left_wing_top_command_row')));
    final buildBtnRect =
        tester.getRect(find.byKey(const Key('deck_cmd_build_b')));
    final powerQRect =
        tester.getRect(find.byKey(const Key('sovereign_active_power_button')));
    final leftStatsRect =
        tester.getRect(find.byKey(const Key('left_wing_combat_stats_bar')));
    final topSquadRect =
        tester.getRect(find.byKey(const Key('right_wing_top_squad_grid')));
    final rightStatsRect =
        tester.getRect(find.byKey(const Key('right_wing_combat_stats_bar')));
    final vidaRect = tester.getRect(find.textContaining('VIDA:').first);

    // Command/Build/Forge row & 6 Squad Troop Squares are in the TOP half of TacticalCommandDeckHud!
    expect(
      topCmdRect.center.dy,
      lessThan(deckRect.center.dy),
      reason: '[A][S][B]|[1..6] row must sit in upper half of console',
    );
    expect(
      buildBtnRect.center.dy,
      lessThan(deckRect.center.dy),
      reason: 'Construir (B) must sit in upper half of console',
    );
    expect(
      topSquadRect.center.dy,
      lessThan(deckRect.center.dy),
      reason: '6 Squad Troop Squares must sit in upper half of console',
    );
    expect(topCmdRect.bottom, lessThanOrEqualTo(powerQRect.top + 2.0));
    expect(powerQRect.bottom, lessThan(vidaRect.top + 2.0));
    expect(vidaRect.bottom, lessThan(leftStatsRect.top + 2.0));
    expect(topSquadRect.bottom, lessThan(rightStatsRect.top));

    // Create a real mouse pointer and hover over `Construir (B)` and bottom edge of console (`y = 712`)
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(640, 360));
    await tester.pump();

    // Hover directly over `Construir (B)`
    await mouse.moveTo(buildBtnRect.center);
    await tester.pump();
    expect(
      game.mouseEdgePanVelocityPx,
      equals(Offset.zero),
      reason: 'Hovering Construir (B) must NEVER pan the map downward',
    );
    expect(
      TacticalCursorService.instance.current,
      isNot(equals(TacticalCursorKind.panS)),
    );

    // Hover near absolute bottom of screen INSIDE TacticalCommandDeckHud (`y = 720 - 8 = 712`)
    await mouse.moveTo(Offset(buildBtnRect.center.dx, 712.0));
    await tester.pump();
    expect(
      game.mouseEdgePanVelocityPx,
      equals(Offset.zero),
      reason:
          'Hovering bottom border of TacticalCommandDeckHud must be shielded from downward edge-pan!',
    );
    expect(
      TacticalCursorService.instance.current,
      isNot(equals(TacticalCursorKind.panS)),
    );

    // Move mouse to FREE bottom-left corner OUTSIDE compact 980px console (`x = 20, y = 710`) -> edge-pan IS active!
    await mouse.moveTo(const Offset(20.0, 710.0));
    await tester.pump();
    expect(game.mouseEdgePanVelocityPx.dx, lessThan(0.0));
    expect(game.mouseEdgePanVelocityPx.dy, greaterThan(0.0));

    // Move mouse back onto bottom console -> edge-pan zeroes out immediately!
    await mouse.moveTo(const Offset(640.0, 712.0));
    await tester.pump();
    expect(game.mouseEdgePanVelocityPx, equals(Offset.zero));
  });

  testWidgets(
      '2. Fluid Desktop/Browser Keyboard Controls (A, S, B, 1..6, Q, W, E, R, H, Tab) + Tactile Key-Press Flash without hijacking by Control Groups or WASD camera drift',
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

    final game =
        tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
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

    // Give enough Mana & 3 plugged crystals so all 6 slots `[1]..[6]` and structures are unlocked
    game.simWorld.teamMinerals[SimulationWorld.team0] = 5000;
    game.simWorld.teamPluggedCrystals[SimulationWorld.team0] = 3;
    final heroId = game.hudNotifier.value.commanderEntityId!;
    final heroSlot = game.simWorld.findSlotByEntityId(heroId);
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
    game.simWorld.spawnEntity(
      specId: 'rea_solar',
      teamId: SimulationWorld.team0,
      x: hx - Fix32.fromInt(6),
      y: hy - Fix32.fromInt(6),
    );
    final tankId = game.simWorld.spawnEntity(
      specId: 'mac_solar',
      teamId: SimulationWorld.team0,
      x: hx + Fix32.fromInt(3),
      y: hy,
    );
    final tankSlot = game.simWorld.findSlotByEntityId(tankId);
    game.simWorld.hp[tankSlot] -= 260;
    final hpBefore = game.simWorld.hp[tankSlot];

    // 1. Plain W, A, S, D NEVER move `game.keyboardPanDir`, whereas Arrow Keys DO!
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    expect(game.keyboardPanDir, equals(Offset.zero));
    expect(game.activeHotkeyFlashNotifier.value, equals('A'));
    expect(
      TacticalCursorService.instance.current,
      equals(TacticalCursorKind.attack),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);

    // Second `A` toggles Attack-Move back off to standard select
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    expect(
      TacticalCursorService.instance.current,
      isNot(equals(TacticalCursorKind.attack)),
    );

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    expect(game.keyboardPanDir.dx, greaterThan(0.0));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(game.keyboardPanDir, equals(Offset.zero));

    // Before Citadel-Temple consecration, Hold-[B] + [X] selects `bas_solar`, then cancel via Esc and consecrate Temple
    game.selectSovereignHero();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    expect(game.activeHotkeyFlashNotifier.value, equals('B'));
    await tester.pump();
    expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyX);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyX);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(game.pendingBuildSpecId, equals('bas_solar'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    game.simWorld.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: hx - Fix32.fromInt(4),
      y: hy + Fix32.fromInt(4),
      startUnderConstruction: false,
    );
    game.simWorld.stepTick();
    await tester.pump();

    // 2. Assign tank to Control Group 1 (`Ctrl+1`), then verify plain `1` STILL queues `spc_solar` production!
    game.selectedEntityIds
      ..clear()
      ..add(tankId);
    game.update(0.05);
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(game.controlGroups[1], contains(tankId));

    final manaBeforeSlot1 = game.simWorld.teamMinerals[SimulationWorld.team0];
    await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
    expect(game.activeHotkeyFlashNotifier.value, equals('1'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
    game.simWorld.stepTick();
    game.simWorld.stepTick();
    expect(
      game.simWorld.teamMinerals[SimulationWorld.team0],
      lessThan(manaBeforeSlot1),
      reason:
          'Plain key [1] must ALWAYS trigger [1] MNT production even when Control Group 1 is populated!',
    );

    // `Alt+1` (or `F1`) recalls Control Group 1!
    game.selectSovereignHero(centerCamera: false);
    expect(game.selectedEntityIds, equals(<int>{heroId}));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.f1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.f1);
    expect(game.selectedEntityIds, equals(<int>{tankId}));

    // 3. `W`, `E`, `R` fire Troop Tactical Abilities Slots 0, 1, 2 and flash `'W'`, `'E'`, `'R'`!
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    expect(game.keyboardPanDir, equals(Offset.zero));
    expect(game.activeHotkeyFlashNotifier.value, equals('W'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.troopFireBuffTicks[tankSlot], greaterThan(0));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyE);
    expect(game.activeHotkeyFlashNotifier.value, equals('E'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyE);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.troopSpeedBuffTicks[tankSlot], greaterThan(0));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
    expect(game.activeHotkeyFlashNotifier.value, equals('R'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.hp[tankSlot], greaterThan(hpBefore));

    // 4. `S` issues Stop without downward camera pan
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS);
    expect(game.keyboardPanDir, equals(Offset.zero));
    expect(game.activeHotkeyFlashNotifier.value, equals('S'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);

    // 5. `Q` fires Sovereign Active Power (`flash == 'Q'`) when Hero is selected,
    //    `B` opens Build Menu (`flash == 'B'`) & `C` picks Reactor!
    game.selectSovereignHero(centerCamera: false);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
    expect(game.activeHotkeyFlashNotifier.value, equals('Q'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.simWorld.abilityCooldownLeft[heroSlot], greaterThan(0));

    game.selectSovereignHero();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    expect(game.activeHotkeyFlashNotifier.value, equals('B'));
    await tester.pump();
    expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(game.pendingBuildSpecId, equals('rea_solar'));

    // Flash decays cleanly to `null` after >= 0.20s in `game.update(dt)` (Zero-GC, zero timers!)
    game.update(0.10);
    game.update(0.10);
    game.update(0.05);
    expect(game.activeHotkeyFlashNotifier.value, isNull);
  });

  testWidgets(
      '3. Bespoke Animated HD Troop Art in 6 Squad Squares & Holo Compass Chamber + TacticalCombatStatsBar (ATK / DMG / ARMOR / RANGE) across all 6 Factions',
      (WidgetTester tester) async {
    await ensureHdAtlasesLoaded(tester);
    expect(HdIsometricAtlasRenderer.instance.isLoaded, isTrue);

    Future<Uint8List> rasterize(GlobalKey key) async {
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

    int countDiffPixels(Uint8List a, Uint8List b) {
      expect(a.length, equals(b.length));
      var diff = 0;
      for (var i = 0; i < a.length; i += 4) {
        final d = (a[i] - b[i]).abs() +
            (a[i + 1] - b[i + 1]).abs() +
            (a[i + 2] - b[i + 2]).abs();
        if (d >= 12) diff++;
      }
      return diff;
    }

    final factionSignatures = <FactionId, Uint8List>{};

    for (final fac in FactionId.playable) {
      final fSpec = catalog.factionById(fac);
      final tankSpec = catalog.byId(fSpec.machineSpecId);
      final phase = ValueNotifier<double>(0.2);
      final holoKey = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: RepaintBoundary(
                key: holoKey,
                child: LiveTroopHoloPortraitWidget(
                  spec: tankSpec,
                  width: 96,
                  height: 140,
                  phaseListenable: phase,
                  hpRatio: 0.92,
                  shieldRatio: 0.88,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final frameA = await rasterize(holoKey);
      factionSignatures[fac] = frameA;

      phase.value = 1.4;
      await tester.pump();
      final frameB = await rasterize(holoKey);
      final motionPx = countDiffPixels(frameA, frameB);
      expect(
        motionPx,
        greaterThan(150),
        reason:
            'HD Troop Holo Chamber (${tankSpec.id}) must animate with real DP skeletal deformation & compass rotation ($motionPx px changed)',
      );
    }

    // Verify all 6 factions produce pairwise distinct HD troop pixel art!
    final playable = FactionId.playable;
    for (var i = 0; i < playable.length; i++) {
      for (var j = i + 1; j < playable.length; j++) {
        final pairDiff = countDiffPixels(
          factionSignatures[playable[i]]!,
          factionSignatures[playable[j]]!,
        );
        expect(
          pairDiff,
          greaterThan(450),
          reason:
              'HD troop portrait art for ${playable[i].name} vs ${playable[j].name} must be genuinely distinct ($pairDiff px)',
        );
      }
    }

    // Verify `TacticalCombatStatsBar` renders `ATK:`, `DMG`, `ARMOR:`, `RANGE:` capsules cleanly even at 800x360 @ TextScaler 2.0x
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 360);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 360),
          textScaler: TextScaler.linear(2.0),
        ),
        child: MaterialApp(
          home: BattleScreen(
            catalog: catalog,
            commanderService: CommanderService(),
            config: const BattleLaunchConfig(
              playerFaction: FactionId.axiomMachine,
              enemyFaction: FactionId.chromeCyborg,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('ATK:'), findsNWidgets(2));
    expect(find.text('ARMOR:'), findsNWidgets(2));
    expect(find.text('RANGE:'), findsNWidgets(2));
    expect(find.textContaining('DMG'), findsWidgets);
  });

  testWidgets(
      '4. Studio Voice Assets from audios/personagens/ (12 MP3s) & Strict Round-Robin Alternation in MainMenuScreen and In-Game Sovereign <-> Troop Switches',
      (WidgetTester tester) async {
    // 1. Verify all 12 mastered MP3 files exist on disk (> 8 KB) and load into TacticalAudioService
    const studios = <FactionId>[
      FactionId.solarHuman,
      FactionId.axiomMachine,
      FactionId.chromeCyborg,
    ];
    var totalCheckedMp3s = 0;
    for (final fac in studios) {
      final deck = TacticalAudioService.voiceDeckByFaction[fac.index];
      expect(deck.length, equals(4));
      for (final clip in deck) {
        expect(clip.assetPath, isNotNull);
        final f = File(clip.assetPath!);
        expect(f.existsSync(), isTrue, reason: 'Missing ${clip.assetPath}');
        expect(
          f.lengthSync(),
          greaterThan(8 * 1024),
          reason: '${clip.assetPath} must be a valid >8KB MP3',
        );
        totalCheckedMp3s++;
      }
    }
    expect(totalCheckedMp3s, equals(12));

    final audio = TacticalAudioService();
    await tester.runAsync(
      () => audio.ensureStudioVoicesLoaded(forceReload: true),
    );
    for (final fac in studios) {
      expect(audio.loadedStudioClipCount(fac), equals(4));
    }

    // Verify 8 consecutive calls on the same Sovereign strictly alternate (`phrase[k] != phrase[k-1]`) across all 4 studio clips!
    for (final fac in FactionId.playable) {
      final fSpec = catalog.factionById(fac);
      final heroName = catalog.byId(fSpec.heroSpecId).name;
      final seenUnique = <String>{};
      String? prev;
      for (var k = 0; k < 8; k++) {
        audio.speakHeroBattleCry(
          fSpec,
          heroName: heroName,
          bypassCooldown: true,
        );
        final cur = audio.voiceNotifier.value!.phrasePtBr;
        if (prev != null) {
          expect(
            cur,
            isNot(equals(prev)),
            reason:
                'Consecutive voice clip $k for ${fac.name} repeated "$cur"',
          );
        }
        seenUnique.add(cur);
        prev = cur;
      }
      expect(
        seenUnique.length,
        equals(4),
        reason: '${fac.name} must cycle through all 4 distinct pt-BR voice lines',
      );
    }

    // 2. Verify MainMenuScreen character switching alternates live voice lines on every switch!
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      MaterialApp(
        home: MainMenuScreen(
          catalog: catalog,
          updateController: UpdateController(),
          commanderService: CommanderService(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    // Initial greeting on Aurélio Vance = clip 0 ("Pela mente humana eterna — avante às veias solares!")
    expect(
      find.textContaining('Pela mente humana eterna'),
      findsOneWidget,
    );

    // Switch to AXIOM-0 -> speaks AXIOM-0 clip 0
    await tester.tap(find.text('AXIOM-0'));
    await tester.pump();
    expect(
      find.textContaining('Cálculo concluído'),
      findsOneWidget,
    );

    // Switch back to Aurélio Vance -> MUST speak Aurélio clip 1 ("Ergam a cúpula refrativa..."), NOT clip 0!
    await tester.tap(find.text('Aurélio Vance'));
    await tester.pump();
    expect(
      find.textContaining('Ergam a cúpula refrativa'),
      findsOneWidget,
    );

    // Switch to Valéria Kross -> speaks Valéria clip 0 ("Sangue quente e aço frio...")
    await tester.tap(find.text('Valéria Kross'));
    await tester.pump();
    expect(
      find.textContaining('Sangue quente e aço frio'),
      findsOneWidget,
    );

    // Switch back to AXIOM-0 -> MUST speak AXIOM-0 clip 1 ("Entropia anulada..."), NOT clip 0!
    await tester.tap(find.text('AXIOM-0'));
    await tester.pump();
    expect(
      find.textContaining('Entropia anulada'),
      findsOneWidget,
    );

    // Switch back to Valéria Kross -> MUST speak Valéria clip 1 ("Forjas de Ascensão acesas...")!
    await tester.tap(find.text('Valéria Kross'));
    await tester.pump();
    expect(
      find.textContaining('Forjas de Ascensão acesas'),
      findsOneWidget,
    );

    // 3. Verify In-Game (`BattleScreen`) Sovereign <-> Troop selection alternation!
    await tester.pumpWidget(
      MaterialApp(
        home: BattleScreen(
          catalog: catalog,
          commanderService: CommanderService(),
          config: const BattleLaunchConfig(
            playerFaction: FactionId.chromeCyborg,
            enemyFaction: FactionId.axiomMachine,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    final game =
        tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
    final recordedPhrases = <String>[
      game.audio.voiceNotifier.value!.phrasePtBr,
    ];
    // Match start always plays clip 0 (canonical master battle cry)
    expect(
      recordedPhrases.first,
      equals('Sangue quente e aço frio — avancem sem piedade!'),
    );

    // Rapid back-to-back selection clicks MUST NOT spam Sovereign voice lines within the 24s cooldown (v6.3.0+41)!
    await tester.tap(find.byKey(const Key('squad_mini_card_0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live_sovereign_portrait')));
    await tester.pump();
    expect(
      game.audio.voiceNotifier.value!.phrasePtBr,
      equals(recordedPhrases.first),
    );

    // Explicit milestone/menu voice triggers (`bypassCooldown: true`) strictly alternate across all 4 clips!
    final valSpec = catalog.factionById(FactionId.chromeCyborg);
    final valName = catalog.byId(valSpec.heroSpecId).name;
    for (var step = 0; step < 4; step++) {
      game.audio.speakHeroBattleCry(
        valSpec,
        heroName: valName,
        bypassCooldown: true,
      );
      recordedPhrases.add(game.audio.voiceNotifier.value!.phrasePtBr);
    }

    expect(recordedPhrases.length, equals(5));
    for (var i = 1; i < recordedPhrases.length; i++) {
      expect(
        recordedPhrases[i],
        isNot(equals(recordedPhrases[i - 1])),
        reason:
            'Round-robin Sovereign voice trigger #$i must never repeat previous phrase (${recordedPhrases[i]})',
      );
    }
    expect(recordedPhrases.toSet().length, equals(4));
  });

  testWidgets(
      '5. Renders v5.5.0 PNG Visual Audit Plates (battle_v550_1920x1080.png, deck_v550_closeup_2x.png & troop_squares_6_factions_hd.png) when RENDER_V550_AUDIT_PNGS=true',
      (WidgetTester tester) async {
    if (Platform.environment['RENDER_V550_AUDIT_PNGS'] != 'true') {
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
    });
    await ensureHdAtlasesLoaded(tester);

    final outDir = Directory('build/hud_audit_v550')
      ..createSync(recursive: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    // Plate 1 & 2: Full 1920x1080 BattleScreen + 2.2x Close-Up of TacticalCommandDeckHud
    tester.view.physicalSize = const Size(1920, 1080);
    final rootKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppConfig.buildTheme(),
        home: RepaintBoundary(
          key: rootKey,
          child: BattleScreen(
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

    final game =
        tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
    game.revealAllFog = true;

    final heroId = game.hudNotifier.value.commanderEntityId!;
    final heroSlot = game.simWorld.findSlotByEntityId(heroId);
    game.simWorld.heroMounted[heroSlot] = 1;
    game.simWorld.heroUltimateEquipped[heroSlot] = 1;
    game.simWorld.equippedWeaponSpecIndex[heroSlot] =
        catalog.indexOfId('ult_solar');
    game.simWorld.teamPluggedCrystals[SimulationWorld.team0] = 3;
    game.simWorld.teamMinerals[SimulationWorld.team0] = 1480;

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
    game.selectedEntityIds
      ..clear()
      ..addAll(squadIds);
    game.assignControlGroup(1);
    game.pulseHotkeyFlash('B', durationSec: 2.0);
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
    File('${outDir.path}/battle_v550_1920x1080.png')
        .writeAsBytesSync(fullPng.buffer.asUint8List());

    final deckRect = tester
        .getRect(find.byKey(const Key('tactical_command_deck_hud')))
        .inflate(8.0);
    final hiImg = (await tester.runAsync<ui.Image>(
      () => rootBoundary.toImage(pixelRatio: 2.2),
    ))!;
    final rec = ui.PictureRecorder();
    final cropW = deckRect.width * 2.2;
    final cropH = deckRect.height * 2.2;
    final c = Canvas(rec, Rect.fromLTWH(0, 0, cropW, cropH));
    c.drawImageRect(
      hiImg,
      Rect.fromLTWH(
        deckRect.left * 2.2,
        deckRect.top * 2.2,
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
    File('${outDir.path}/deck_v550_closeup_2x.png')
        .writeAsBytesSync(cropPng.buffer.asUint8List());

    // Plate 3: 6×5 Contact Sheet of All 6 Factions' HD Troop Portraits (Mount, Builder, Monster, Tank, Aircraft)
    tester.view.physicalSize = const Size(780, 620);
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
                  for (final fac in FactionId.playable)
                    Builder(
                      builder: (_) {
                        final fSpec = catalog.factionById(fac);
                        final troopIds = <String>[
                          fSpec.mountSpecId,
                          fSpec.builderSpecId,
                          fSpec.monsterSpecId,
                          fSpec.machineSpecId,
                          fSpec.aircraftSpecId,
                          fSpec.tacticalWeaponSpecId,
                        ];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3.5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var s = 0; s < troopIds.length; s++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  child: LiveTroopHoloPortraitWidget(
                                    spec: catalog.byId(troopIds[s]),
                                    width: 112.0,
                                    height: 92.0,
                                    phase: 0.65 + s * 0.45,
                                    hpRatio: 0.96,
                                    shieldRatio: 0.90,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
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
    File('${outDir.path}/troop_squares_6_factions_hd.png')
        .writeAsBytesSync(sheetPng.buffer.asUint8List());
  });
}
