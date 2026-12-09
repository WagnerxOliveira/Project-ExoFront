import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/main_menu_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_art_icons.dart';
import 'package:exofront/src/ui/widgets/tactical_command_deck_hud.dart';
import 'package:flame/components.dart' show Vector2;

Future<void> _loadSystemFontsForHeadlessPng() async {
  Future<void> tryLoad(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final bytes = await f.readAsBytes();
    final loader = FontLoader(family)..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await tryLoad('SegoeUI', r'C:\Windows\Fonts\segoeui.ttf');
  await tryLoad('SegoeUIBold', r'C:\Windows\Fonts\segoeuib.ttf');
  await tryLoad('Consolas', r'C:\Windows\Fonts\consola.ttf');
}

void _drawText(
  Canvas canvas,
  String text,
  Offset pos, {
  double fontSize = 14,
  Color color = Colors.white,
  bool bold = false,
  String? family,
  double maxWidth = 600,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family ?? (bold ? 'SegoeUIBold' : 'SegoeUI'),
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  tp.paint(canvas, pos);
}

Future<void> _savePictureToPng(ui.Picture pic, int w, int h, String path) async {
  final img = await pic.toImage(w, h);
  final bd = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  pic.dispose();
  if (bd == null) return;
  final out = File(path);
  out.parent.createSync(recursive: true);
  await out.writeAsBytes(bd.buffer.asUint8List());
}

void main() {
  late GameCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(raw);
    await _loadSystemFontsForHeadlessPng();
  });

  test('Individual 2.5D troop selection, Marquee group box, RMB continuous drag-follow, hover inspector & hammer indicator', () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.chromeCyborg,
      enableEnemyAi: false,
      rngSeed: 57101,
    );
    game.onGameResize(Vector2(1280, 720));

    // Spawn 2 allied troops right next to the Citadel + 1 unfinished allied wall
    final bldId = game.simWorld.spawnEntity(
      specId: 'bld_solar',
      teamId: game.localTeam,
      x: Fix32.fromInt(52),
      y: Fix32.fromInt(168),
    );
    final tankId = game.simWorld.spawnEntity(
      specId: 'mac_solar',
      teamId: game.localTeam,
      x: Fix32.fromInt(55),
      y: Fix32.fromInt(168),
    );
    final wallId = game.simWorld.spawnEntity(
      specId: 'wal_solar',
      teamId: game.localTeam,
      x: Fix32.fromInt(58),
      y: Fix32.fromInt(168),
      startUnderConstruction: true,
    );
    final wallSlot = game.simWorld.findSlotByEntityId(wallId);
    game.centerCameraOnWorldCell(54, 168);

    // 1. Click on the UPPER BODY / TORSO (24px above ground) of the tank -> must select ONLY the tank!
    final tankGround = game.worldCellToScreen(55, 168);
    game.handleTapSelectionOrCommand(
      Offset(tankGround.dx, tankGround.dy - 22.0),
      mode: TacticalTouchMode.select,
    );
    expect(game.selectedEntityIds, equals(<int>{tankId}));

    // 2. Drag Marquee Box around both Builder & Tank -> selects BOTH mobile troops!
    final bldGround = game.worldCellToScreen(52, 168);
    game.completeBoxSelection(
      Offset(bldGround.dx - 35, bldGround.dy - 55),
      Offset(tankGround.dx + 35, tankGround.dy + 25),
    );
    expect(game.selectedEntityIds.contains(bldId), isTrue);
    expect(game.selectedEntityIds.contains(tankId), isTrue);

    // 3. Hover over the Tank -> Battlefield Hover Inspector populates Name, HP, Shield, ATK, Abilities & Cooldowns!
    game.updateHoverAtScreen(Offset(tankGround.dx, tankGround.dy - 14));
    final hovered = game.hoveredUnitNotifier.value;
    expect(hovered, isNotNull);
    expect(hovered!.specId, 'mac_solar');
    expect(hovered.abilities.length, 3);
    expect(hovered.maxHp, greaterThan(0));

    // 4. Hover over the unfinished Wall while Builder is selected -> Hammer indicator activates!
    final wallGround = game.worldCellToScreen(58, 168);
    game.updateHoverAtScreen(wallGround);
    expect(game.hoveredAssistConstructionSlot, equals(wallSlot));

    // 5. Continuous RMB Drag-Follow dispatches MoveUnitsCommand smoothly
    final targetPos = game.worldCellToScreen(64, 168);
    game.issueContinuousFollowMoveAtScreen(targetPos);
    for (var t = 0; t < 15; t++) {
      game.simWorld.stepTick();
    }
    final tankSlot = game.simWorld.findSlotByEntityId(tankId);
    expect(
      Fix32.fromRaw(game.simWorld.posXRaw[tankSlot]).toDouble(),
      greaterThan(55.1),
    );
  });

  testWidgets('MainMenuScreen displays creative difficulty tiers with explicit prefix, 125 entities & 3D Muro slot with zero overflow', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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

    expect(find.text('FÁCIL'), findsOneWidget);
    expect(find.text('Aprendiz do Vale'), findsOneWidget);
    expect(find.text('NORMAL'), findsOneWidget);
    expect(find.text('Sentinela das Veias'), findsOneWidget);
    expect(find.text('DIFÍCIL'), findsOneWidget);
    expect(find.text('EXTREMO'), findsOneWidget);
    expect(find.text('3D Muro'), findsOneWidget);
    expect(find.textContaining('149 Entidades'), findsOneWidget);

    // Tap 3D Muro preview slot & Fácil difficulty chip
    final muroChip = find.text('3D Muro');
    await tester.ensureVisible(muroChip);
    await tester.tap(muroChip, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const Key('difficulty_chip_pacifist_sandbox')));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bespoke [B] Structure Icons, Ability Icons & Hover Inspector Overlay render cleanly with zero exceptions', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.phageVirus,
      enableEnemyAi: false,
      rngSeed: 57102,
    );
    final fSpec = catalog.factionById(FactionId.solarHuman);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: AppConfig.bgVoid,
          body: Stack(
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: TacticalCommandDeckHud(
                  game: game,
                  catalog: catalog,
                  hud: game.hudNotifier.value,
                  touchMode: TacticalTouchMode.select,
                  showBuildMenu: true,
                  factionBuildStructures: fSpec.allBuildableStructureIds,
                  factionCraftAndTrainIds: <String>[
                    fSpec.mountSpecId,
                    fSpec.builderSpecId,
                    fSpec.monsterSpecId,
                    fSpec.machineSpecId,
                    fSpec.aircraftSpecId,
                    fSpec.ultimateWeaponSpecId,
                  ],
                  onToggleAttackMove: () {},
                  onToggleBuildMenu: () {},
                  onSelectBuildStructure: (_) {},
                ),
              ),
              BattlefieldHoverInspectorOverlay(game: game, catalog: catalog),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byKey(const Key('tactical_arsenal_window')), findsOneWidget);
    for (final sId in fSpec.allBuildableStructureIds) {
      expect(find.byKey(Key('build_menu_struct_$sId')), findsOneWidget);
    }
    expect(fSpec.allBuildableStructureIds.length, equals(10));
    expect(find.byType(BespokeAbilityIconWidget), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'v5.7.1 Regression: MainMenuScreen never crashes into grey ErrorWidget even with legacy catalog lacking wallSpecId',
    (WidgetTester tester) async {
      final raw = File('assets/data/game_objects.json').readAsStringSync();
      // Simulate stale browser-cached legacy catalog where wallSpecId is omitted
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final f in (decoded['factions'] as List<dynamic>)) {
        (f as Map<String, dynamic>).remove('wallSpecId');
      }
      final legacyCatalog = GameCatalog.fromJsonString(jsonEncode(decoded));
      expect(legacyCatalog.factionById(FactionId.solarHuman).wallSpecId, isEmpty);
      expect(legacyCatalog.tryById(''), isNull);

      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppConfig.buildTheme(),
          home: MainMenuScreen(
            catalog: legacyCatalog,
            updateController: UpdateController(),
            commanderService: CommanderService(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const Key('sovereign_central_console')), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test('Generate official v5.7.0 Wall Showcase PNGs (docs/assets/) + RGBA visual audit plates', () async {
    // 1. Official Plate A: All 6 Sovereign Unique Defensive Walls (`docs/assets/sovereign_walls_v570.png`)
    const wA = 1320;
    const hA = 560;
    final recA = ui.PictureRecorder();
    final cA = Canvas(recA, const Rect.fromLTWH(0, 0, 1320, 560));
    cA.drawRect(const Rect.fromLTWH(0, 0, 1320, 560), Paint()..color = const Color(0xFF06101B));
    _drawText(
      cA,
      'TERRAVEIN: SOVEREIGNS OF 3021 — OS 6 MUROS DEFENSIVOS EXCLUSIVOS (v5.7.0)',
      const Offset(28, 22),
      fontSize: 22,
      bold: true,
      color: const Color(0xFF00E5FF),
      maxWidth: 1260,
    );
    _drawText(
      cA,
      'Arquitetura 3D modular auto-conectavel com colisao solida Fix32, HP, Armadura, Escudo e 5 estagios progressivos de destruicao.',
      const Offset(28, 52),
      fontSize: 13.5,
      color: const Color(0xFF94A3B8),
      maxWidth: 1260,
    );

    final factions = catalog.playableFactions;
    for (var i = 0; i < factions.length; i++) {
      final f = factions[i];
      final wall = catalog.byId(f.wallSpecId);
      final col = i % 3;
      final row = i ~/ 3;
      final bx = 28.0 + col * 426.0;
      final by = 92.0 + row * 224.0;
      final primary = AppConfig.factionPrimaryColor(f.id);
      final accent = AppConfig.factionAccentColor(f.id);
      cA.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, 410, 206), const Radius.circular(12)),
        Paint()..color = const Color(0xFF0C1C2E),
      );
      cA.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, 410, 206), const Radius.circular(12)),
        Paint()
          ..color = primary.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      // Draw 3 connected wall segments forming a real perimeter rampart!
      for (final seg in const <(double, int)>[(108.0, 1), (170.0, 3), (232.0, 2)]) {
        SovereignWalls3DRenderer.renderWall3D(
          cA,
          faction: f.id,
          cx: bx + seg.$1,
          cy: by + 114.0,
          radius: 34.0,
          primary: primary,
          accent: accent,
          visualTime: 1.2,
          hpRatio: 1.0,
          connectMask: seg.$2,
        );
      }
      _drawText(cA, wall.name, Offset(bx + 16, by + 14), fontSize: 14.5, bold: true, color: primary, maxWidth: 380);
      _drawText(
        cA,
        '${f.name} (${wall.id})',
        Offset(bx + 16, by + 35),
        fontSize: 11.2,
        color: const Color(0xFFCBD5E1),
        maxWidth: 380,
      );
      _drawText(
        cA,
        'HP: ${wall.maxHp} | Escudo: ${wall.maxShield} | Arm: ${wall.armor} | ${wall.manaCost} Mana',
        Offset(bx + 16, by + 176),
        fontSize: 10.6,
        bold: true,
        family: 'Consolas',
        color: accent,
        maxWidth: 382,
      );
    }
    await _savePictureToPng(recA.endRecording(), wA, hA, 'docs/assets/sovereign_walls_v570.png');

    // 2. Official Plate B: Complete 5-Stage HP Destruction Matrix (`docs/assets/sovereign_walls_damage_stages_v570.png`)
    const wB = 1340;
    const hB = 820;
    final recB = ui.PictureRecorder();
    final cB = Canvas(recB, const Rect.fromLTWH(0, 0, 1340, 820));
    cB.drawRect(const Rect.fromLTWH(0, 0, 1340, 820), Paint()..color = const Color(0xFF06101B));
    _drawText(
      cB,
      'FASES PROGRESSIVAS DE DESTRUICAO DOS 6 MUROS POR HP (100% -> 65% -> 35% -> 15% -> 0% RUINA)',
      const Offset(24, 18),
      fontSize: 20,
      bold: true,
      color: const Color(0xFFFACC15),
      maxWidth: 1290,
    );
    const stages = <(double, String)>[
      (1.00, '100% Integro'),
      (0.65, '65% Fissurado'),
      (0.35, '35% Rompido'),
      (0.15, '15% Critico/Chamas'),
      (0.00, '0% Ruina'),
    ];
    for (var s = 0; s < stages.length; s++) {
      _drawText(
        cB,
        stages[s].$2,
        Offset(245.0 + s * 214.0, 56),
        fontSize: 13.0,
        bold: true,
        color: const Color(0xFFE2E8F0),
        maxWidth: 200,
      );
    }
    for (var row = 0; row < factions.length; row++) {
      final f = factions[row];
      final wall = catalog.byId(f.wallSpecId);
      final primary = AppConfig.factionPrimaryColor(f.id);
      final accent = AppConfig.factionAccentColor(f.id);
      final ry = 88.0 + row * 118.0;
      cB.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(20, ry, 1300, 108), const Radius.circular(9)),
        Paint()..color = const Color(0xFF0C1A2B),
      );
      _drawText(cB, wall.name, Offset(34, ry + 18), fontSize: 12.2, bold: true, color: primary, maxWidth: 196);
      _drawText(
        cB,
        'HP ${wall.maxHp} | ARM ${wall.armor}',
        Offset(34, ry + 64),
        fontSize: 10.6,
        family: 'Consolas',
        color: const Color(0xFF94A3B8),
        maxWidth: 196,
      );
      for (var s = 0; s < stages.length; s++) {
        final cx = 305.0 + s * 214.0;
        SovereignWalls3DRenderer.renderWall3D(
          cB,
          faction: f.id,
          cx: cx,
          cy: ry + 72.0,
          radius: 30.0,
          primary: primary,
          accent: accent,
          visualTime: 1.4,
          hpRatio: stages[s].$1,
          connectMask: s < 4 ? 3 : 0,
          seedSlot: row + s,
        );
      }
    }
    await _savePictureToPng(recB.endRecording(), wB, hB, 'docs/assets/sovereign_walls_damage_stages_v570.png');

    // 3. Visual Audit Proof C: 8-Angle 3D Perspective Wheels (`VehicleWheelSystem3D`) + Organic Sand & Dust
    await BiomeTerrainRenderer.instance.preloadFromBundle();
    const wC = 1200;
    const hC = 640;
    final recC = ui.PictureRecorder();
    final cC = Canvas(recC, const Rect.fromLTWH(0, 0, 1200, 640));
    // Bake a real organic sand road terrain chunk (horizontal highway at y=168!) in the lower half!
    cC.save();
    cC.clipRect(const Rect.fromLTWH(0, 310, 1200, 330));
    cC.translate(-1700, -4220);
    BiomeTerrainRenderer.instance.bakeTerrainChunkPbr(
      cC,
      mapW: 512,
      mapH: 336,
      x0Cell: 60,
      y0Cell: 160,
      x1Cell: 106,
      y1Cell: 176,
      refCell: 28.0,
    );
    cC.restore();

    // Top half: 8-angle (`0..315 deg`) VehicleWheelSystem3D proof (wheeled + tracked)
    cC.drawRect(const Rect.fromLTWH(0, 0, 1200, 310), Paint()..color = const Color(0xFF071320));
    _drawText(
      cC,
      'AUDITORIA 3D v5.7.0 — RODAS ELIPTICAS PERSPECTIVAS EM 8 ANGULOS (0°..315°) + AREIA ORGANICA ESPALHADA & POEIRA',
      const Offset(24, 16),
      fontSize: 16,
      bold: true,
      color: const Color(0xFF00E5FF),
      maxWidth: 1150,
    );
    for (var k = 0; k < 8; k++) {
      final yaw = k * (math.pi * 0.25);
      final x = 86.0 + k * 144.0;
      _drawText(cC, '${k * 45}°', Offset(x - 14, 52), fontSize: 12, bold: true, color: const Color(0xFFFACC15));
      // Wheeled 6x6 chassis + far/near 3D extruded cylindrical wheels
      VehicleWheelSystem3D.renderWheeledAxleSide3D(
        cC,
        cx: x,
        cy: 124,
        yaw: yaw,
        wheelPhase: k * 0.8,
        farSide: true,
        axleHalfLength: 22,
        axleHalfWidth: 16,
        wheelRadius: 6.2,
        tireWidth: 6.4,
        wheelCenterZ: 6.0,
        axleCount: 3,
        style: WheelVisualStyle.solarIndustrial,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
      );
      Iso3D.drawBox3D(
        cC,
        cx: x,
        cy: 124,
        halfLenX: 24,
        halfWidY: 16,
        zBottom: 6,
        zTop: 22,
        yaw: yaw,
        baseColor: const Color(0xFFCBD5E1),
      );
      VehicleWheelSystem3D.renderWheeledAxleSide3D(
        cC,
        cx: x,
        cy: 124,
        yaw: yaw,
        wheelPhase: k * 0.8,
        farSide: false,
        axleHalfLength: 22,
        axleHalfWidth: 16,
        wheelRadius: 6.2,
        tireWidth: 6.4,
        wheelCenterZ: 6.0,
        axleCount: 3,
        style: WheelVisualStyle.solarIndustrial,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
      );

      // Tracked tank chassis + far/near integrated 3D caterpillar treads
      VehicleWheelSystem3D.renderTrackedSide3D(
        cC,
        cx: x,
        cy: 236,
        yaw: yaw,
        wheelPhase: k * 0.8,
        farSide: true,
        halfLength: 26,
        trackCenterY: 18,
        trackHeight: 9,
        trackWidth: 9,
        roadWheelCount: 4,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
      );
      Iso3D.drawBox3D(
        cC,
        cx: x,
        cy: 236,
        halfLenX: 25,
        halfWidY: 15,
        zBottom: 7,
        zTop: 20,
        yaw: yaw,
        baseColor: const Color(0xFF475569),
      );
      VehicleWheelSystem3D.renderTrackedSide3D(
        cC,
        cx: x,
        cy: 236,
        yaw: yaw,
        wheelPhase: k * 0.8,
        farSide: false,
        halfLength: 26,
        trackCenterY: 18,
        trackHeight: 9,
        trackWidth: 9,
        roadWheelCount: 4,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
      );
    }

    // Emit discreet sand dust behind rolling tanks in the lower organic sand preview!
    final dust = SandDustPuffRingBuffer(capacity: 64);
    for (var s = 0; s < 14; s++) {
      dust.emitWheelDust(
        wx: 12.0 + s * 0.55,
        wy: 14.5,
        yawRad: 0.0,
        halfGaugeCells: 0.42,
        isTank: true,
        seed: s,
      );
      dust.step(0.06);
    }
    dust.renderVisible(
      cC,
      cellSize: 32.0,
      cullLeft: 0,
      cullRight: 1200,
      cullTop: 310,
      cullBottom: 640,
    );

    const auditDir = r'C:\Users\Wagner Oliveira\.gemini\antigravity\brain\c0327cae-294a-44f2-b705-e7cd63c7a1dc\scratch\audit_v570';
    await _savePictureToPng(recC.endRecording(), wC, hC, '$auditDir/wheels_and_organic_sand_v570.png');

    expect(File('docs/assets/sovereign_walls_v570.png').existsSync(), isTrue);
    expect(File('docs/assets/sovereign_walls_damage_stages_v570.png').existsSync(), isTrue);
  });
}
