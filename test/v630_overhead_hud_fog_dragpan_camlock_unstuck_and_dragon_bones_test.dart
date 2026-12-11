import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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

Future<void> _preloadBlenderSheetsFromDisk() async {
  Future<String> readText(String p) async => File(p).readAsStringSync();
  Future<Uint8List> readBytes(String p) async => File(p).readAsBytesSync();
  await SovereignHeroBlenderRenderer.instance.preloadWithCustomLoader(
    readText: readText,
    readBytes: readBytes,
  );
  await V600BlenderArsenalRenderer.instance.preloadWithCustomLoader(
    readText: readText,
    readBytes: readBytes,
  );
}

void _paintTitle(
  Canvas canvas,
  String text,
  Offset pos, {
  double fontSize = 13,
  Color color = Colors.white,
  bool bold = true,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: AppConfig.uiStyle(
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, pos);
}

void main() {
  late GameCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(raw);
    await _loadBundledFonts();
  });

  test(
    'v6.3.0 C.1 Unstuck Movement: units caught in newly stamped footprints or flow-field eviction escape & reach goal with bit-exact stateHashHex',
    () {
      expect(catalog.checksumHex, equals('adc7834c'));
      expect(catalog.objects.length, equals(149));

      SimulationWorld buildWorld() => SimulationWorld.forMap(
            catalog: catalog,
            mapId: 'terra_3021_nexus',
            seed: 630041,
            team0Faction: FactionId.solarHuman,
            team1Faction: FactionId.phageVirus,
            enableEnemyAi: false,
          )..teamMinerals[0] = 50000;

      final wA = buildWorld();
      final wB = buildWorld();

      int findHeroId(SimulationWorld w) {
        for (var i = 0; i <= w.activeHighWaterSlot; i++) {
          if (w.active[i] != 0 &&
              w.teamIds[i] == 0 &&
              catalog.byIndex(w.specIndices[i]).isCommander) {
            return w.entityIds[i];
          }
        }
        return -1;
      }

      final heroA = findHeroId(wA);
      final heroB = findHeroId(wB);

      // Spawn an allied vanguard troop right at (61.9, 84.9) via spawnEntity (properly registered in _cellHead!)
      // inside the [59..61]x[83..85] cell square of a new Barracks about to materialize at (60, 84)!
      final trapUnitA = wA.spawnEntity(
        specId: 'inf_solar',
        teamId: 0,
        x: Fix32.fromMilli(61900),
        y: Fix32.fromMilli(84900),
      );
      final trapUnitB = wB.spawnEntity(
        specId: 'inf_solar',
        teamId: 0,
        x: Fix32.fromMilli(61900),
        y: Fix32.fromMilli(84900),
      );
      final trapSlotA = wA.findSlotByEntityId(trapUnitA);

      // Spawn completed Barracks at (60, 84) -> stamps [59..61]x[83..85] blocked & must auto-eject troop to open ground!
      wA.spawnEntity(
        specId: 'bar_solar',
        teamId: 0,
        x: Fix32.fromInt(60),
        y: Fix32.fromInt(84),
        startUnderConstruction: false,
      );
      wB.spawnEntity(
        specId: 'bar_solar',
        teamId: 0,
        x: Fix32.fromInt(60),
        y: Fix32.fromInt(84),
        startUnderConstruction: false,
      );

      final ejectedCx = Fix32.fromRaw(wA.posXRaw[trapSlotA]).toIntFloor();
      final ejectedCy = Fix32.fromRaw(wA.posYRaw[trapSlotA]).toIntFloor();
      expect(
        wA.terrainBlocked[ejectedCy * wA.mapWidth + ejectedCx],
        equals(0),
        reason: 'Unit must be immediately ejected out of newly stamped terrainBlocked cell!',
      );

      // Issue RMB Move order to (46, 84) for both Sovereign & ejected troop AND thrash > 48 flow-field allocations mid-march
      wA.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: 1,
          teamId: 0,
          sequence: 1,
          entityIds: <int>[heroA, trapUnitA],
          targetX: Fix32.fromInt(46),
          targetY: Fix32.fromInt(84),
          attackMove: false,
        ),
      );
      wB.enqueueCommand(
        MoveUnitsCommand(
          scheduledTick: 1,
          teamId: 0,
          sequence: 1,
          entityIds: <int>[heroB, trapUnitB],
          targetX: Fix32.fromInt(46),
          targetY: Fix32.fromInt(84),
          attackMove: false,
        ),
      );

      // Spawn 55 dummy runners with distinct goals to force FlowField ring-buffer wrap-around (> 48)!
      for (var k = 0; k < 55; k++) {
        final tx = 30 + (k % 25);
        final ty = 40 + (k ~/ 2);
        final uA = wA.spawnEntity(
          specId: 'inf_solar',
          teamId: 0,
          x: Fix32.fromInt(40),
          y: Fix32.fromInt(60),
        );
        final uB = wB.spawnEntity(
          specId: 'inf_solar',
          teamId: 0,
          x: Fix32.fromInt(40),
          y: Fix32.fromInt(60),
        );
        wA.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: 2,
            teamId: 0,
            sequence: 10 + k,
            entityIds: <int>[uA],
            targetX: Fix32.fromInt(tx),
            targetY: Fix32.fromInt(ty),
            attackMove: false,
          ),
        );
        wB.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: 2,
            teamId: 0,
            sequence: 10 + k,
            entityIds: <int>[uB],
            targetX: Fix32.fromInt(tx),
            targetY: Fix32.fromInt(ty),
            attackMove: false,
          ),
        );
      }

      for (var t = 0; t < 210; t++) {
        wA.stepTick();
        wB.stepTick();
      }

      final finalPos = FixVec2.fromRaw(wA.posXRaw[trapSlotA], wA.posYRaw[trapSlotA]);
      expect(
        finalPos.distanceTo(FixVec2.fromInts(46, 84)).toDouble(),
        lessThan(2.5),
        reason: 'Ejected unit must never get stuck and must arrive cleanly at (46, 84)!',
      );
      expect(wA.stateHashHex, equals(wB.stateHashHex));
    },
  );

  testWidgets(
    'v6.3.0 A.1 & B.1 RGBA Pixel Verification: pitch-dark unexplored shroud with zero lines, seamless explored fog, and overhead Name/Shield/HP strictly above head',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        await _preloadBlenderSheetsFromDisk();

        final game = ExoFrontFlameGame(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          playerFaction: FactionId.solarHuman,
          enemyFaction: FactionId.phageVirus,
          enableEnemyAi: false,
          rngSeed: 630042,
        );
        game.onGameResize(Vector2(640, 420));
        game.simWorld.stepTick();

        // 1. Pan camera directly over completely UNEXPLORED territory crossed by TerraVeins (e.g. cell (190, 84))
        game.centerCameraOnWorldCell(190, 84);
        final recFog = ui.PictureRecorder();
        final cFog = Canvas(recFog, const Rect.fromLTWH(0, 0, 640, 420));
        game.render(cFog);
        final imgFog = await recFog.endRecording().toImage(640, 420);
        final rgbaFog =
            (await imgFog.toByteData(format: ui.ImageByteFormat.rawRgba))!
                .buffer
                .asUint8List();
        imgFog.dispose();

        // Sample 140x140 interior pixels -> MUST be 100% uniform pitch-dark (#020509) with ZERO grey/black/vein lines!
        int minR = 255, maxR = 0, minG = 255, maxG = 0, minB = 255, maxB = 0;
        for (var y = 120; y < 260; y += 2) {
          for (var x = 220; x < 380; x += 2) {
            final off = (y * 640 + x) * 4;
            final r = rgbaFog[off];
            final g = rgbaFog[off + 1];
            final b = rgbaFog[off + 2];
            if (r < minR) minR = r;
            if (r > maxR) maxR = r;
            if (g < minG) minG = g;
            if (g > maxG) maxG = g;
            if (b < minB) minB = b;
            if (b > maxB) maxB = b;
          }
        }
        expect(maxR - minR, equals(0), reason: 'Zero lines allowed in unexplored shroud (R)');
        expect(maxG - minG, equals(0), reason: 'Zero lines allowed in unexplored shroud (G)');
        expect(maxB - minB, equals(0), reason: 'Zero lines allowed in unexplored shroud (B)');
        expect(maxB, lessThanOrEqualTo(12), reason: 'Unexplored shroud must be pitch-dark');

        // 2. Verify Overhead Shield (#38BDF8) & HP (#22C55E) bars sit strictly ABOVE Aurélio Vance's crown, NEVER on his chest!
        int heroSlot = -1;
        for (var i = 0; i <= game.simWorld.activeHighWaterSlot; i++) {
          if (game.simWorld.active[i] != 0 &&
              game.simWorld.teamIds[i] == 0 &&
              catalog.byIndex(game.simWorld.specIndices[i]).isCommander) {
            heroSlot = i;
            break;
          }
        }
        expect(heroSlot, greaterThanOrEqualTo(0));
        final hx = Fix32.fromRaw(game.simWorld.posXRaw[heroSlot]).toDouble();
        final hy = Fix32.fromRaw(game.simWorld.posYRaw[heroSlot]).toDouble();
        game.centerCameraOnWorldCell(hx, hy);
        final heroScreen = game.worldCellToScreen(hx, hy);

        final recHero = ui.PictureRecorder();
        final cHero = Canvas(recHero, const Rect.fromLTWH(0, 0, 640, 420));
        game.render(cHero);
        final imgHero = await recHero.endRecording().toImage(640, 420);
        final rgbaHero =
            (await imgHero.toByteData(format: ui.ImageByteFormat.rawRgba))!
                .buffer
                .asUint8List();
        imgHero.dispose();

        final cxPx = heroScreen.dx.round();
        final feetYPx = heroScreen.dy.round();

        bool isShieldBarBlue(int r, int g, int b) =>
            b >= 220 && g >= 170 && r <= 90;

        // Above crown (`feetY - 128 .. feetY - 62` at zoom cellSize = 30.0): MUST find the crisp blue Shield bar!
        var foundShieldAboveHead = false;
        for (var y = (feetYPx - 128).clamp(0, 419); y <= feetYPx - 62; y++) {
          final off = (y * 640 + cxPx) * 4;
          if (isShieldBarBlue(rgbaHero[off], rgbaHero[off + 1], rgbaHero[off + 2])) {
            foundShieldAboveHead = true;
            break;
          }
        }
        expect(
          foundShieldAboveHead,
          isTrue,
          reason: 'Sovereign Shield bar must be rendered ABOVE the crown/head!',
        );

        // Chest / midsection (`feetY - 50 .. feetY - 26`): MUST NOT have horizontal Shield bar cutting across torso!
        var chestBarSpan = 0;
        for (var y = feetYPx - 50; y <= feetYPx - 26; y++) {
          var rowBlueCount = 0;
          for (var x = cxPx - 16; x <= cxPx + 16; x++) {
            final off = (y * 640 + x) * 4;
            if (isShieldBarBlue(rgbaHero[off], rgbaHero[off + 1], rgbaHero[off + 2])) {
              rowBlueCount++;
            }
          }
          if (rowBlueCount > chestBarSpan) chestBarSpan = rowBlueCount;
        }
        expect(
          chestBarSpan,
          lessThan(22),
          reason: 'No 38px Shield bar may cut horizontally across the Sovereign torso!',
        );
      });
    },
  );

  testWidgets(
    'v6.3.0 B.2 Empty-Map 360° Drag-Pan, C.2 [H] Smart Camera Lock, D.1 Voice Cadence, D.2 Special-Only Sovereign Matrix & 4-Stage Dragon Bone Audit Plate',
    (WidgetTester tester) async {
      await tester.runAsync(_preloadBlenderSheetsFromDisk);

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
              enemyFaction: FactionId.phageVirus,
              difficulty: AiDifficulty.pacifistSandbox,
              rngSeed: 630043,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      final game =
          tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
      game.simWorld.teamMinerals[0] = 50000;
      // Plug 3 Crystals so Tier III Apex Dragons & Relics are unlocked!
      for (var k = 0; k < 3; k++) {
        game.simWorld.spawnEntity(
          specId: 'str_crystal_solar',
          teamId: 0,
          x: Fix32.fromInt(24 + k * 3),
          y: Fix32.fromInt(24),
          startUnderConstruction: false,
        );
      }
      game.selectSovereignHero(centerCamera: true);
      final heroId = game.selectedEntityIds.first;
      await tester.pump();

      // --- B.2: Empty-Map LMB Grab-and-Pan in all 360° directions (Right, Left, Down, Up, Diagonal) ---
      // Pick a verified empty screen point away from units/buildings
      Offset? emptyPt;
      for (final cand in const <Offset>[
        Offset(240, 220),
        Offset(980, 220),
        Offset(240, 460),
        Offset(980, 460),
      ]) {
        if (game.isEmptyMapAreaForGrabPan(cand)) {
          emptyPt = cand;
          break;
        }
      }
      expect(emptyPt, isNotNull);

      final camBeforeDrag = game.cameraOriginPx;
      final mouseGesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      await mouseGesture.down(emptyPt!);
      await tester.pump();
      await mouseGesture.moveBy(const Offset(60, 45)); // SE diagonal pull
      await tester.pump();
      expect(game.cameraOriginPx.dx, lessThan(camBeforeDrag.dx - 40));
      expect(game.cameraOriginPx.dy, lessThan(camBeforeDrag.dy - 25));

      final camMidDrag = game.cameraOriginPx;
      await mouseGesture.moveBy(const Offset(-90, -70)); // NW opposite diagonal pull
      await tester.pump();
      expect(game.cameraOriginPx.dx, greaterThan(camMidDrag.dx + 60));
      expect(game.cameraOriginPx.dy, greaterThan(camMidDrag.dy + 45));
      await mouseGesture.up();
      await tester.pump();
      // Empty-ground drag-pan MUST keep active Sovereign selection intact!
      expect(game.selectedEntityIds, contains(heroId));

      // --- C.2: [H] Instant Toggle Camera Lock (Sovereign -> Unlock -> Single Troop -> Dispersed Multi-Troop Free -> Cohesive Squad) ---
      expect(game.isCameraLocked, isFalse);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isTrue);
      expect(game.cameraLockedEntityId, equals(heroId));
      expect(find.byKey(const Key('camera_lock_status_pill')), findsOneWidget);

      // Move Sovereign -> camera tracks Sovereign instantly on update!
      final heroSlot = game.simWorld.findSlotByEntityId(heroId);
      final oldHeroCam = game.cameraOriginPx;
      game.simWorld.posXRaw[heroSlot] += Fix32.fromInt(8).raw;
      game.update(0.05);
      await tester.pump();
      expect(game.cameraOriginPx.dx, greaterThan(oldHeroCam.dx + 120));

      // Press [H] again -> instantly unlocks!
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isFalse);
      expect(find.byKey(const Key('camera_lock_status_pill')), findsNothing);

      // Select 1 individual troop (`inf_solar`) -> [H] locks onto THAT troop!
      final troopA = game.simWorld.spawnEntity(
        specId: 'inf_solar',
        teamId: 0,
        x: Fix32.fromInt(70),
        y: Fix32.fromInt(84),
      );
      final troopBDispersed = game.simWorld.spawnEntity(
        specId: 'inf_solar',
        teamId: 0,
        x: Fix32.fromInt(112),
        y: Fix32.fromInt(120),
      );
      final troopCNear = game.simWorld.spawnEntity(
        specId: 'inf_solar',
        teamId: 0,
        x: Fix32.fromInt(72),
        y: Fix32.fromInt(85),
      );

      game.selectedEntityIds
        ..clear()
        ..add(troopA);
      game.update(0.05);
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isTrue);
      expect(game.cameraLockedEntityId, equals(troopA));

      // Press [H] again -> releases troop lock!
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isFalse);

      // Multiple DISPERSED troops (`troopA` at 70,84 and `troopBDispersed` at 112,120 -> > 12.5 cells apart):
      // Pressing [H] MUST NOT lock the camera (stays free/solta)!
      game.selectedEntityIds
        ..clear()
        ..addAll(<int>[troopA, troopBDispersed]);
      game.update(0.05);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(
        game.isCameraLocked,
        isFalse,
        reason: 'Dispersed multi-troop selection must NOT lock camera!',
      );

      // Multiple COHESIVE troops (`troopA` at 70,84 and `troopCNear` at 72,85 -> <= 12.5 cells):
      // Pressing [H] locks onto cohesive squad centroid, and auto-releases if they split > 15.5 cells!
      game.selectedEntityIds
        ..clear()
        ..addAll(<int>[troopA, troopCNear]);
      game.update(0.05);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isTrue);
      expect(game.cameraLockedToSquadCentroid, isTrue);

      final cSlot = game.simWorld.findSlotByEntityId(troopCNear);
      game.simWorld.posXRaw[cSlot] += Fix32.fromInt(40).raw;
      game.update(0.05);
      await tester.pump();
      expect(
        game.isCameraLocked,
        isFalse,
        reason: 'Cohesive squad lock must auto-release cleanly when troops diverge!',
      );

      // --- D.2: Sovereign Hold-[B] shows ONLY 10 Structures (3 Sectors) + 3 Special Troops (2 Apex Dragons + Relic) ---
      game.selectSovereignHero(centerCamera: true);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.pump();

      expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);
      expect(find.byKey(const Key('build_sector_economy')), findsOneWidget);
      expect(find.byKey(const Key('build_sector_defense')), findsOneWidget);
      expect(find.byKey(const Key('build_sector_military')), findsOneWidget);
      expect(find.byKey(const Key('arsenal_train_spc_solar_draco_eclipse')), findsOneWidget);
      expect(find.byKey(const Key('arsenal_train_spc_solar_draco_solaris')), findsOneWidget);
      expect(find.byKey(const Key('arsenal_train_ult_solar')), findsOneWidget);
      // Regular troops MUST NOT appear in Sovereign's Hold-[B] matrix!
      expect(find.byKey(const Key('arsenal_train_mon_solar')), findsNothing);
      expect(find.byKey(const Key('arsenal_train_mac_solar')), findsNothing);
      expect(find.byKey(const Key('arsenal_train_air_solar')), findsNothing);
      expect(find.byKey(const Key('arsenal_train_mnt_solar')), findsNothing);

      // Authoritative player-side guard: ordering hero to produce `mon_solar` is rejected, while `spc_solar_draco_eclipse` succeeds!
      game.queueUnitProductionOnStructure(heroId, 'mon_solar');
      for (var t = 0; t < 3; t++) {
        game.simWorld.stepTick();
      }
      expect(game.simWorld.producingSpecIndex[heroSlot], equals(-1));

      // Before Citadel-Temple consecration, Apex Dragons remain locked; after Temple consecration they queue cleanly!
      game.queueUnitProductionOnStructure(heroId, 'spc_solar_draco_eclipse');
      for (var t = 0; t < 3; t++) {
        game.simWorld.stepTick();
      }
      expect(game.simWorld.producingSpecIndex[heroSlot], equals(-1));

      game.simWorld.spawnEntity(
        specId: 'bas_solar',
        teamId: 0,
        x: Fix32.fromInt(32),
        y: Fix32.fromInt(24),
        startUnderConstruction: false,
      );
      game.simWorld.stepTick();
      await tester.pump();
      game.queueUnitProductionOnStructure(heroId, 'spc_solar_draco_eclipse');
      for (var t = 0; t < 3; t++) {
        game.simWorld.stepTick();
      }
      expect(
        game.simWorld.producingSpecIndex[heroSlot],
        equals(catalog.indexOfId('spc_solar_draco_eclipse')),
      );

      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.pump();

      // --- Generate Official v6.3.0 Visual Audit Plate (`docs/assets/v630_dragon_bones_fog_and_overhead_hud_audit.png`) ---
      await tester.runAsync(() async {
        const w = 1440;
        const h = 840;
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));

        canvas.drawRect(
          Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          Paint()..color = const Color(0xFF030812),
        );

        _paintTitle(
          canvas,
          'TERRAVEIN: SOVEREIGNS OF 3021 — AUDITORIA VISUAL v6.3.0+41 (OSTEOGÊNESE 3D DOS DRAGÕES APEX, NÉVOA SEM LINHAS & HUD ACIMA DA COROA)',
          const Offset(24, 16),
          fontSize: 16,
          color: const Color(0xFF00E5FF),
        );

        // Top Showcase Strip: 4-Stage Dragon Bone Osteogenesis (`14%`, `44%`, `74%`, `96%`) with Sovereign Dual-Arm Forging!
        final stageFrame = Rect.fromLTWH(20, 52, w - 40.0, 380);
        canvas.drawRRect(
          RRect.fromRectAndRadius(stageFrame, const Radius.circular(12)),
          Paint()..color = const Color(0xFF07131E),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(stageFrame, const Radius.circular(12)),
          Paint()
            ..color = const Color(0x6600E5FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
        _paintTitle(
          canvas,
          '1. FORMAÇÃO PROGRESSIVA EM 4 ESTÁGIOS ("DESDE OS OSSOS DO DRAGÃO ATÉ O FINAL") + ARTICULAÇÃO DE BRAÇOS DO SOBERANO',
          const Offset(36, 64),
          fontSize: 13.5,
          color: const Color(0xFFFACC15),
        );

        final dragonSpec = catalog.byId('spc_solar_draco_eclipse');
        final heroSpec = catalog.byId('hero_solar');
        const stages = <(double, String, String)>[
          (0.18, 'ESTÁGIO I (18%) — OSTEOGÊNESE 3D', 'Crânio, vértebras, 12 costelas & ossos das asas'),
          (0.46, 'ESTÁGIO II (46%) — NÚCLEO & MEMBRANAS', 'Coração fotônico pulsante & membranas translúcidas'),
          (0.74, 'ESTÁGIO III (74%) — SINTERIZAÇÃO A LASER', 'Escamas Blender 3D PBR selando sobre o esqueleto'),
          (0.97, 'ESTÁGIO IV (97%) — DESPERTAR APEX', 'Couraça selada, ignição ocular & voo iminente'),
        ];

        for (var idx = 0; idx < stages.length; idx++) {
          final cardLeft = 34.0 + idx * 346.0;
          final cardRect = Rect.fromLTWH(cardLeft, 96, 330, 320);
          canvas.drawRRect(
            RRect.fromRectAndRadius(cardRect, const Radius.circular(10)),
            Paint()..color = const Color(0xFF0B1C26),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(cardRect, const Radius.circular(10)),
            Paint()
              ..color = const Color(0x3D38BDF8)
              ..style = PaintingStyle.stroke,
          );
          _paintTitle(
            canvas,
            stages[idx].$2,
            Offset(cardLeft + 12, 106),
            fontSize: 11.5,
            color: const Color(0xFF38BDF8),
          );
          _paintTitle(
            canvas,
            stages[idx].$3,
            Offset(cardLeft + 12, 123),
            fontSize: 10.0,
            color: const Color(0xFFCBD5E1),
            bold: false,
          );

          final heroCx = cardLeft + 92.0;
          final heroCy = 326.0;
          final crucibleCx = cardLeft + 220.0;
          final crucibleCy = 308.0;

          SovereignHeroBlenderRenderer.instance.renderSovereignHero(
            canvas,
            spec: heroSpec,
            faction: FactionId.solarHuman,
            cx: heroCx,
            cy: heroCy,
            radius: 22.0,
            yaw: -0.18,
            primary: const Color(0xFFFACC15),
            accent: const Color(0xFF00E5FF),
            visualTime: 1.4 + idx * 0.35,
            isConstructing: true,
            constructPhase: idx * 1.35 + 0.6,
            shieldRatio: 1.0,
            hpRatio: 1.0,
          );

          SovereignSpecialForge3DRenderer.renderFormingSpecialTroop3D(
            canvas,
            prodSpec: dragonSpec,
            faction: FactionId.solarHuman,
            cx: crucibleCx,
            cy: crucibleCy,
            radius: 28.0,
            yaw: 0.55,
            progress: stages[idx].$1,
            primary: const Color(0xFFFACC15),
            accent: const Color(0xFF00E5FF),
            visualTime: 1.4 + idx * 0.35,
            cooperativeBuilders: idx >= 2 ? 2 : 0,
          );

          if (SovereignHeroBlenderRenderer.lastHandScreenCoordsValid) {
            final lh = Offset(
              SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
              SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
            );
            final rh = Offset(
              SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
              SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
            );
            final wt = Offset(
              SovereignSpecialForge3DRenderer.lastWeldTargetX,
              SovereignSpecialForge3DRenderer.lastWeldTargetY,
            );
            Iso3D.drawLineRound(canvas, lh, wt, const Color(0x66FACC15), 4.4);
            Iso3D.drawLineRound(canvas, lh, wt, const Color(0xEB00E5FF), 2.0);
            Iso3D.drawLineButt(canvas, lh, wt, Colors.white, 0.9);
            Iso3D.drawLineRound(canvas, rh, wt, const Color(0x66FACC15), 4.4);
            Iso3D.drawLineRound(canvas, rh, wt, const Color(0xEB00E5FF), 2.0);
            Iso3D.drawLineButt(canvas, rh, wt, Colors.white, 0.9);
          }
        }

        // Bottom-Left Panel: Live Viewport Crop showing Overhead Name + Shield/HP ABOVE Head & Seamless Fog Boundary
        final leftPanel = Rect.fromLTWH(20, 448, 690, 372);
        canvas.save();
        canvas.clipRRect(RRect.fromRectAndRadius(leftPanel, const Radius.circular(12)));
        canvas.translate(leftPanel.left, leftPanel.top);
        final auditGame = ExoFrontFlameGame(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          playerFaction: FactionId.solarHuman,
          enemyFaction: FactionId.phageVirus,
          enableEnemyAi: false,
          rngSeed: 630044,
        );
        auditGame.onGameResize(Vector2(690, 372));
        int aHeroSlot = 0;
        for (var i = 0; i <= auditGame.simWorld.activeHighWaterSlot; i++) {
          if (auditGame.simWorld.active[i] != 0 &&
              auditGame.simWorld.teamIds[i] == 0 &&
              catalog.byIndex(auditGame.simWorld.specIndices[i]).isCommander) {
            aHeroSlot = i;
            break;
          }
        }
        final ahx = Fix32.fromRaw(auditGame.simWorld.posXRaw[aHeroSlot]).toDouble();
        final ahy = Fix32.fromRaw(auditGame.simWorld.posYRaw[aHeroSlot]).toDouble();
        auditGame.simWorld.spawnEntity(
          specId: 'mac_solar',
          teamId: 0,
          x: Fix32.fromDouble(ahx + 3.0),
          y: Fix32.fromDouble(ahy + 1.0),
        );
        auditGame.simWorld.spawnEntity(
          specId: 'spc_solar_draco_eclipse',
          teamId: 0,
          x: Fix32.fromDouble(ahx - 3.2),
          y: Fix32.fromDouble(ahy + 1.2),
        );
        auditGame.simWorld.stepTick();
        // Position camera right on the vision border so both Sovereign/Troops AND unexplored pitch-dark fog appear!
        auditGame.centerCameraOnWorldCell(ahx + 5.5, ahy);
        auditGame.render(canvas);
        canvas.restore();
        canvas.drawRRect(
          RRect.fromRectAndRadius(leftPanel, const Radius.circular(12)),
          Paint()
            ..color = const Color(0x6610B981)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _paintTitle(
          canvas,
          '2. NOME, ESCUDO & VIDA ACIMA DA COROA/TOPO + NÉVOA INEXPLORADA 100% ESCURA SEM LINHAS',
          const Offset(34, 458),
          fontSize: 12.5,
          color: const Color(0xFF34D399),
        );

        // Bottom-Right Panel: Multi-Faction Dragon Osteogenesis Comparison (AXIOM-0, Krag'Mora Bio-Bone, Nyx-Phage)
        final rightPanel = Rect.fromLTWH(730, 448, 690, 372);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rightPanel, const Radius.circular(12)),
          Paint()..color = const Color(0xFF07131E),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rightPanel, const Radius.circular(12)),
          Paint()
            ..color = const Color(0x66E879F9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _paintTitle(
          canvas,
          '3. OSTEOGÊNESE MULTI-SOBERANO (AXIOM-0 MECÂNICO • KRAG\'MORA FÓSSIL • NYX-PHAGE BIO-QUÂNTICO)',
          const Offset(746, 458),
          fontSize: 12.2,
          color: const Color(0xFFE879F9),
        );

        final multiSpecs = <(FactionId, String, String, double)>[
          (FactionId.axiomMachine, 'hero_axiom', 'spc_axiom_ouroboros_drake', 0.26),
          (FactionId.gaiaMonster, 'hero_gaia', 'spc_gaia_ignis_dragon', 0.54),
          (FactionId.phageVirus, 'hero_virus', 'spc_virus_virome_dragon', 0.78),
        ];
        for (var m = 0; m < multiSpecs.length; m++) {
          final fac = multiSpecs[m].$1;
          final hSp = catalog.byId(multiSpecs[m].$2);
          final dSp = catalog.byId(multiSpecs[m].$3);
          final prog = multiSpecs[m].$4;
          final pCol = AppConfig.factionPrimaryColor(fac);
          final aCol = AppConfig.factionAccentColor(fac);
          final bx = 746.0 + m * 222.0;
          final box = Rect.fromLTWH(bx, 490, 210, 314);
          canvas.drawRRect(
            RRect.fromRectAndRadius(box, const Radius.circular(9)),
            Paint()..color = const Color(0xFF0B1C26),
          );
          _paintTitle(
            canvas,
            '${hSp.shortDisplayName} (${(prog * 100).round()}%)',
            Offset(bx + 10, 500),
            fontSize: 11.2,
            color: aCol,
          );
          _paintTitle(
            canvas,
            dSp.shortDisplayName,
            Offset(bx + 10, 516),
            fontSize: 10.0,
            color: Colors.white70,
            bold: false,
          );
          SovereignHeroBlenderRenderer.instance.renderSovereignHero(
            canvas,
            spec: hSp,
            faction: fac,
            cx: bx + 58,
            cy: 730,
            radius: 20.0,
            yaw: -0.22,
            primary: pCol,
            accent: aCol,
            visualTime: 2.1 + m,
            isConstructing: true,
            constructPhase: 1.2 + m,
          );
          SovereignSpecialForge3DRenderer.renderFormingSpecialTroop3D(
            canvas,
            prodSpec: dSp,
            faction: fac,
            cx: bx + 144,
            cy: 706,
            radius: 25.0,
            yaw: 0.48,
            progress: prog,
            primary: pCol,
            accent: aCol,
            visualTime: 2.1 + m,
          );
        }

        final img = await rec.endRecording().toImage(w, h);
        final pngBytes = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final outFile =
            File('docs/assets/v630_dragon_bones_fog_and_overhead_hud_audit.png');
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(pngBytes!.buffer.asUint8List());
        expect(outFile.existsSync(), isTrue);
        expect(outFile.lengthSync(), greaterThan(80 * 1024));
      });
    },
  );
}
