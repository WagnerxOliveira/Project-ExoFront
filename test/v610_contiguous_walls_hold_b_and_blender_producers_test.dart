import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_arsenal_window.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _loadDiskImage(String path) async {
  final bytes = File(path).readAsBytesSync();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}

Future<void> _installV610ProducersFromDisk() async {
  final raw = File('assets/atlases/v610_producers_manifest.json').readAsStringSync();
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final img = await _loadDiskImage(map['sheetAssetPath'] as String);
  final entries = <String, V610ProducerEntry>{};
  for (final kv in (map['entries'] as Map<String, dynamic>).entries) {
    final e = kv.value as Map<String, dynamic>;
    entries[kv.key] = V610ProducerEntry(
      specId: e['specId'] as String,
      row: (e['row'] as num).toInt(),
      idleCol: (e['idleCol'] as num).toInt(),
      activeCol: (e['activeCol'] as num).toInt(),
      frameSize: (e['frameSize'] as num).toInt(),
      anchorX: (e['anchorX'] as num).toDouble(),
      anchorY: (e['anchorY'] as num).toDouble(),
    );
  }
  V610BlenderProducersRenderer.instance.installForTest(
    sheetImage: img,
    entries: entries,
  );
}

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
  });

  test(
    'v6.1.0 Contiguous 1x1 Walls: flush cardinal & diagonal adjacency succeeds, duplicate cell rejected, O(1) 8-way mask accurate, enemies blocked & lockstep deterministic',
    () {
      String runWallSim() {
        final w = SimulationWorld(
          catalog: catalog,
          mapWidth: 48,
          mapHeight: 36,
          seed: 6101,
        );
        // Spawn a tight horizontal & L-corner wall barrier (1-cell spacing — zero holes!)
        for (var x = 20; x <= 26; x++) {
          expect(
            w.canPlaceStructure('wal_solar', 0, x, 18),
            isTrue,
            reason: 'Wall at ($x, 18) must snap flush adjacent to (${x - 1}, 18)!',
          );
          w.spawnEntity(
            specId: 'wal_solar',
            teamId: 0,
            x: Fix32.fromInt(x),
            y: Fix32.fromInt(18),
          );
        }
        // Duplicate on exact same cell MUST be rejected
        expect(w.canPlaceStructure('wal_solar', 0, 23, 18), isFalse);

        // Vertical flush neighbor forming seamless 90° L-corner + T-junction
        expect(w.canPlaceStructure('wal_solar', 0, 20, 19), isTrue);
        w.spawnEntity(specId: 'wal_solar', teamId: 0, x: Fix32.fromInt(20), y: Fix32.fromInt(19));
        expect(w.canPlaceStructure('wal_solar', 0, 23, 17), isTrue);
        w.spawnEntity(specId: 'wal_solar', teamId: 0, x: Fix32.fromInt(23), y: Fix32.fromInt(17));

        // Diagonal contiguous neighbor also permitted (d = 1.414 >= 0.92)
        expect(w.canPlaceStructure('wal_solar', 0, 27, 19), isTrue);
        w.spawnEntity(specId: 'wal_solar', teamId: 0, x: Fix32.fromInt(27), y: Fix32.fromInt(19));

        // Verify strict O(1) 8-way spatial-grid bitmask
        final cornerMask = w.wallConnectMaskAtCellO1(0, 20, 18);
        expect(cornerMask & (1 | 4), equals(1 | 4)); // East + South
        final tMask = w.wallConnectMaskAtCellO1(0, 23, 18);
        expect(tMask & (1 | 2 | 8), equals(1 | 2 | 8)); // East + West + North
        final diagMask = w.wallConnectMaskAtCellO1(0, 26, 18);
        expect(diagMask & (2 | 16), equals(2 | 16)); // West + South-East

        // Verify a wall sealed across an entire row prevents enemy ground unit from crossing!
        for (var x = 2; x < 46; x++) {
          if (w.canPlaceStructure('wal_solar', 0, x, 10)) {
            w.spawnEntity(specId: 'wal_solar', teamId: 0, x: Fix32.fromInt(x), y: Fix32.fromInt(10));
          }
        }
        final raiderId = w.spawnEntity(
          specId: 'mac_axiom',
          teamId: 1,
          x: Fix32.fromInt(24),
          y: Fix32.fromInt(7),
        );
        w.enqueueCommand(
          MoveUnitsCommand(
            scheduledTick: w.currentTick + 1,
            teamId: 1,
            sequence: 1,
            entityIds: <int>[raiderId],
            targetX: Fix32.fromInt(24),
            targetY: Fix32.fromInt(14),
          ),
        );
        for (var t = 0; t < 120; t++) {
          w.stepTick();
        }
        final rs = w.findSlotByEntityId(raiderId);
        expect(
          Fix32.fromRaw(w.posYRaw[rs]).toDouble(),
          lessThan(10.0),
          reason: 'Enemy ground tank must NEVER squeeze through contiguous 1x1 wall!',
        );
        return w.stateHashHex;
      }

      expect(runWallSim(), equals(runWallSim()));

      // Verify Bresenham contiguous 1-cell drag-line helper
      final line = ExoFrontFlameGame.computeWallLineCells(10, 10, 15, 10);
      expect(line.length, equals(6));
      expect(line.first, equals((10, 10)));
      expect(line.last, equals((15, 10)));
    },
  );

  testWidgets(
    'v6.1.0 Hold-[B] UX: mouse click on Construir (B) does NOTHING, holding [B] opens matrix, clicking structure closes immediately & keeps suppressed until release, releasing [B] closes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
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
      await tester.pump(const Duration(milliseconds: 120));

      final buildBadge = find.byKey(const Key('deck_cmd_build_b'));
      expect(buildBadge, findsOneWidget);

      // 1. Desktop mouse click on Construir (B) MUST do NOTHING!
      await tester.tap(buildBadge, kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(
        find.byKey(const Key('tactical_build_popover')),
        findsNothing,
        reason: 'Mouse click on Construir (B) must be completely inert!',
      );

      // 2. Pressing & holding [B] opens the structured 3-sector matrix!
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);
      expect(find.byKey(const Key('build_sector_economy')), findsOneWidget);
      expect(find.byKey(const Key('build_sector_defense')), findsOneWidget);
      expect(find.byKey(const Key('build_sector_military')), findsOneWidget);

      // 3. OS key repeat while holding [B] keeps menu steadily open (never flickers closed!)
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);

      // 4. Releasing [B] closes the menu immediately!
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_build_popover')), findsNothing);

      // 5. Hold [B] again -> click Wall card with mouse -> menu disappears IMMEDIATELY even while [B] is still held!
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      final wallCard = find.byKey(const Key('build_menu_struct_wal_solar'));
      expect(wallCard, findsOneWidget);
      await tester.tap(wallCard, kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(
        find.byKey(const Key('tactical_build_popover')),
        findsNothing,
        reason: 'Clicking a structure card while holding [B] must hide the menu immediately!',
      );

      // Key repeat before finger leaves [B] MUST NOT re-open the menu!
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_build_popover')), findsNothing);

      // Releasing & pressing [B] again cleanly re-opens the matrix
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(find.byKey(const Key('tactical_build_popover')), findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'v6.1.0 Blender 3.6.23 18 Producers manifest verified + zero-overflow matrix capture across 1920x1080, 1366x768 & 800x360 + regenerate all 6 faction structure plates, walls plate & master audit plate',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        Future<void> loadFamily(String family, List<String> files) async {
          final loader = FontLoader(family);
          for (final fname in files) {
            final f = File('assets/fonts/$fname');
            if (f.existsSync()) {
              loader.addFont(Future<ByteData>.value(ByteData.sublistView(f.readAsBytesSync())));
            }
          }
          await loader.load();
        }

        await loadFamily('Rajdhani', <String>['Rajdhani-Medium.ttf', 'Rajdhani-SemiBold.ttf', 'Rajdhani-Bold.ttf']);
        await loadFamily('Orbitron', <String>['Orbitron-Bold.ttf', 'Orbitron-Black.ttf']);
        await loadFamily('JetBrainsMono', <String>['JetBrainsMono-Medium.ttf', 'JetBrainsMono-Bold.ttf']);
        await _installV610ProducersFromDisk();
        await V600BlenderArsenalRenderer.instance.preloadFromBundle();
      });

      final prodRenderer = V610BlenderProducersRenderer.instance;
      expect(prodRenderer.isLoaded, isTrue);
      expect(prodRenderer.loadedCount, equals(18));

      final playable = FactionId.values.where((f) => f != FactionId.neutral).toList();
      for (final fId in playable) {
        final f = catalog.factionById(fId);
        expect(prodRenderer.hasProducer(f.barracksSpecId), isTrue);
        expect(prodRenderer.hasProducer(f.factorySpecId), isTrue);
        expect(prodRenderer.hasProducer(f.hangarSpecId), isTrue);
      }

      // Render matrix widget across 1920x1080, 1366x768, and 800x360 (zero overflow) + snapshot 1280px preview
      final game = ExoFrontFlameGame(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        playerFaction: FactionId.solarHuman,
        enemyFaction: FactionId.axiomMachine,
        aiDifficulty: AiDifficulty.pacifistSandbox,
        enableEnemyAi: false,
        rngSeed: 6102,
      );
      game.simWorld.teamMinerals[0] = 2400;
      final bldId = game.simWorld.spawnEntity(
        specId: 'bld_solar',
        teamId: 0,
        x: Fix32.fromInt(20),
        y: Fix32.fromInt(20),
      );
      final fSolar = catalog.factionById(FactionId.solarHuman);
      final captureKey = GlobalKey();
      ui.Image? matrixSnapshot;

      for (final sz in const <Size>[Size(1920, 1080), Size(1366, 768), Size(800, 360)]) {
        tester.view.physicalSize = sz;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final compact = sz.height < 460 || sz.width < 920;
        for (final mode in const <String>['holdB', 'builder', 'producer']) {
          final hud = HudTelemetry(
            localFaction: FactionId.solarHuman,
            enemyFaction: FactionId.axiomMachine,
            tick: 120,
            mana: 2400,
            supplyUsed: 12,
            supplyCap: 46,
            pluggedCrystals: 3,
            selectedCount: 1,
            selectedPrimarySpecId: mode == 'builder'
                ? 'bld_solar'
                : (mode == 'producer' ? 'bar_solar' : 'hero_solar'),
            commanderEntityId: 1,
            commanderHp: 1800,
            commanderMaxHp: 1800,
            commanderShield: 600,
            commanderMaxShield: 600,
            matchStatus: MatchStatus.ongoing,
          );
          if (mode == 'builder') {
            game.selectedEntityIds
              ..clear()
              ..add(bldId);
          }
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                backgroundColor: const Color(0xFF040B14),
                body: Center(
                  child: RepaintBoundary(
                    key: (sz.width == 1366 && mode == 'holdB') ? captureKey : null,
                    child: TacticalArsenalWindow(
                      game: game,
                      catalog: catalog,
                      hud: hud,
                      compact: compact,
                      maxWidth: math.min(980.0, sz.width - 12.0),
                      maxHeight: compact ? 182.0 : 420.0,
                      forceBuildMenu: mode == 'holdB',
                      factionBuildStructures: fSolar.allBuildableStructureIds,
                      onSelectBuildStructure: (_) {},
                      onTriggerManualIcbm: (_) {},
                      onClose: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Overflow on $sz mode=$mode');
          if (sz.width == 1366 && mode == 'holdB') {
            final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            matrixSnapshot = await tester.runAsync<ui.Image>(() => boundary.toImage(pixelRatio: 1.0));
          }
        }
      }

      // Regenerate all 6 faction structure plates (`docs/assets/arsenal/structures_v560_*.png`),
      // seamless glued walls plate (`docs/assets/sovereign_walls_v570.png`),
      // and master audit plate (`docs/assets/v610_producers_walls_and_hold_b_matrix_audit.png`)!
      await tester.runAsync(() async {
        final sheetImg = await _loadDiskImage('assets/atlases/v610/producers_v610_sheet.png');

        void drawTxt(
          Canvas canvas,
          String text,
          Offset pos, {
          double size = 14,
          Color color = Colors.white,
          double maxW = 1400,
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
            ..addText(text.replaceAll('Ω', 'OMEGA').replaceAll('💎', ' CRISTAIS'));
          final p = pb.build()..layout(ui.ParagraphConstraints(width: maxW));
          canvas.drawParagraph(p, pos);
        }

        Future<void> saveCanvas(ui.PictureRecorder rec, int w, int h, String path) async {
          final img = await rec.endRecording().toImage(w, h);
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          final f = File(path);
          f.parent.createSync(recursive: true);
          f.writeAsBytesSync(data!.buffer.asUint8List());
          expect(f.lengthSync(), greaterThan(25000));
        }

        const prefixes = <String>['solar', 'axiom', 'cyborg', 'alien', 'gaia', 'virus'];
        const factionTitles = <String>[
          'ORDEM NOOSFÉRICA HELIOPRISMA (AURÉLIO VANCE)',
          'DOMÍNIO SOBERANO AXIOM-ZERO (AXIOM-0)',
          'LEGIÃO CROMO-VALQUÍRIA (VALÉRIA KROSS)',
          "CONCLAVE ASTRAL DE VEYR (ZHA'KAEL)",
          "PROLE SENCIENTE GAIA-FERAL (KRAG'MORA)",
          'ENXAME CONSCIENTE PHAGE-OMEGA (NYX-PHAGE)',
        ];

        // A. 6 Faction Producer Structure Showcase PNGs (`structures_v560_<prefix>.png`)
        for (var r = 0; r < 6; r++) {
          final fId = playable[r];
          final fSpec = catalog.factionById(fId);
          final fCol = AppConfig.factionPrimaryColor(fId);
          const pw = 1320;
          const ph = 460;
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1320, 460));
          canvas.drawRect(
            const Rect.fromLTWH(0, 0, 1320, 460),
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFF06101E), Color(0xFF09172A)],
              ).createShader(const Rect.fromLTWH(0, 0, 1320, 460)),
          );
          drawTxt(
            canvas,
            '${factionTitles[r]} — QUARTEL, FÁBRICA & HANGAR 3D PBR (BLENDER 3.6.23 • v6.1.0+39)',
            const Offset(24, 16),
            size: 20,
            color: fCol,
            maxW: 1272,
          );
          final ids = <String>[fSpec.barracksSpecId, fSpec.factorySpecId, fSpec.hangarSpecId];
          final tierTags = <String>['[1+ CRISTAL] QUARTEL', '[2+ CRISTAIS] FÁBRICA', '[3+ CRISTAIS] HANGAR'];
          for (var k = 0; k < 3; k++) {
            final spec = catalog.byId(ids[k]);
            final x0 = 24.0 + k * 428.0;
            final card = Rect.fromLTWH(x0, 56, 412, 382);
            canvas.drawRRect(
              RRect.fromRectAndRadius(card, const Radius.circular(12)),
              Paint()..color = const Color(0xCC0B1A2E),
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(card, const Radius.circular(12)),
              Paint()
                ..color = fCol.withValues(alpha: 0.72)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.6,
            );
            // Idle (left) + Active producing (right inset)
            canvas.drawImageRect(
              sheetImg,
              Rect.fromLTWH((k * 2 + 1) * 208.0, r * 208.0, 208.0, 208.0),
              Rect.fromLTWH(x0 + 62, 72, 212, 212),
              Paint()..filterQuality = FilterQuality.high,
            );
            canvas.drawImageRect(
              sheetImg,
              Rect.fromLTWH((k * 2) * 208.0, r * 208.0, 208.0, 208.0),
              Rect.fromLTWH(x0 + 300, 74, 96, 96),
              Paint()..filterQuality = FilterQuality.high,
            );
            drawTxt(canvas, 'ATIVO', Offset(x0 + 148, 272), size: 11, color: const Color(0xFF34D399), maxW: 80);
            drawTxt(canvas, 'IDLE', Offset(x0 + 334, 168), size: 10.5, color: const Color(0xFF94A3B8), maxW: 60);
            drawTxt(canvas, '${spec.name}  ${tierTags[k]}', Offset(x0 + 16, 298), size: 15, color: const Color(0xFFFACC15), maxW: 380);
            final prodNames = spec.producesIds.map((pid) => '${catalog.byId(pid).name} (${catalog.byId(pid).manaCost}M)').join(' • ');
            drawTxt(
              canvas,
              'Custo: ${spec.manaCost} Mana • HP ${spec.maxHp} • Esc ${spec.maxShield} • Sup +${spec.supplyProvided}',
              Offset(x0 + 16, 326),
              size: 12.5,
              color: Colors.white,
              maxW: 380,
            );
            drawTxt(
              canvas,
              'Gera: $prodNames',
              Offset(x0 + 16, 350),
              size: 11.8,
              color: const Color(0xFFCBD5E1),
              maxW: 380,
            );
          }
          await saveCanvas(rec, pw, ph, 'docs/assets/arsenal/structures_v560_${prefixes[r]}.png');
        }

        // B. Update Seamless Contiguous 1x1 Walls Showcase (`docs/assets/sovereign_walls_v570.png`)
        {
          const ww = 1380;
          const wh = 460;
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1380, 460));
          canvas.drawRect(const Rect.fromLTWH(0, 0, 1380, 460), Paint()..color = const Color(0xFF07111E));
          drawTxt(
            canvas,
            'TERRAVEIN 3021 — OS 6 MUROS DEFENSIVOS 3D CONTÍGUOS (1×1 COLADOS SEM BURACOS • LINHA, CANTO L & T • v6.1.0+39)',
            const Offset(24, 16),
            size: 20,
            color: const Color(0xFF00E5FF),
          );
          const cellPx = 42.0;
          const wallR = cellPx * 0.72;
          // L + T shape relative coordinates (col, row)
          const shape = <(int, int, int)>[
            (0, 0, 1 | 4),
            (1, 0, 1 | 2),
            (2, 0, 1 | 2 | 4),
            (3, 0, 2),
            (0, 1, 4 | 8),
            (2, 1, 8),
            (0, 2, 8),
          ];
          for (var i = 0; i < 6; i++) {
            final fId = playable[i];
            final fCol = AppConfig.factionPrimaryColor(fId);
            final fAcc = AppConfig.factionAccentColor(fId);
            final wSpec = catalog.byId(catalog.factionById(fId).wallSpecId);
            final x0 = 24.0 + i * 224.0;
            final box = Rect.fromLTWH(x0, 62, 212, 370);
            canvas.drawRRect(
              RRect.fromRectAndRadius(box, const Radius.circular(10)),
              Paint()..color = const Color(0xFF15291C),
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(box, const Radius.circular(10)),
              Paint()
                ..color = fCol.withValues(alpha: 0.75)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.4,
            );
            // Subtle 1x1 placement grid behind fused wall rampart
            final ox = x0 + 44.0;
            final oy = 144.0;
            final gp = Paint()
              ..color = const Color(0x22FFFFFF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8;
            for (var r = 0; r < 3; r++) {
              for (var c = 0; c < 4; c++) {
                canvas.drawRect(
                  Rect.fromCenter(center: Offset(ox + c * cellPx, oy + r * cellPx), width: cellPx, height: cellPx),
                  gp,
                );
              }
            }
            for (final (c, r, mask) in shape) {
              SovereignWalls3DRenderer.renderWall3D(
                canvas,
                faction: fId,
                cx: ox + c * cellPx,
                cy: oy + r * cellPx,
                radius: wallR,
                primary: fCol,
                accent: fAcc,
                visualTime: 0.9,
                hpRatio: 1.0,
                connectMask: mask,
                seedSlot: c * 3 + r,
              );
            }
            drawTxt(canvas, prefixes[i].toUpperCase(), Offset(x0 + 12, 316), size: 12, color: fCol, maxW: 188);
            drawTxt(canvas, wSpec.name, Offset(x0 + 12, 336), size: 13.5, color: Colors.white, maxW: 188);
            drawTxt(canvas, 'HP ${wSpec.maxHp} • ESC ${wSpec.maxShield} • 40M • 1×1', Offset(x0 + 12, 386), size: 11.5, color: const Color(0xFFCBD5E1), maxW: 188);
          }
          await saveCanvas(rec, ww, wh, 'docs/assets/sovereign_walls_v570.png');
        }

        // C. Master Visual Audit Plate (`docs/assets/v610_producers_walls_and_hold_b_matrix_audit.png`)
        {
          const mw = 1480;
          const mh = 1220;
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1480, 1220));
          canvas.drawRect(const Rect.fromLTWH(0, 0, 1480, 1220), Paint()..color = const Color(0xFF060E1A));
          drawTxt(
            canvas,
            'TERRAVEIN: SOVEREIGNS OF 3021 — AUDITORIA VISUAL v6.1.0+39 (18 EDIFÍCIOS BLENDER 3.6.23, MUROS 1×1 COLADOS & MATRIZ HOLD-[B])',
            const Offset(24, 16),
            size: 21,
            color: const Color(0xFF00E5FF),
          );
          drawTxt(
            canvas,
            '1. TODOS OS 18 QUARTÉIS (bar_*), FÁBRICAS (fac_*) E HANGARES (hng_*) MODELADOS EM BLENDER 3.6.23 EEVEE PBR (ESTADO ATIVO)',
            const Offset(24, 52),
            size: 14.5,
            color: const Color(0xFFFACC15),
          );
          for (var r = 0; r < 6; r++) {
            final fId = playable[r];
            final fCol = AppConfig.factionPrimaryColor(fId);
            final x0 = 24.0 + r * 240.0;
            final colRect = Rect.fromLTWH(x0, 76, 228, 416);
            canvas.drawRRect(
              RRect.fromRectAndRadius(colRect, const Radius.circular(10)),
              Paint()..color = const Color(0xCC0B1A2E),
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(colRect, const Radius.circular(10)),
              Paint()
                ..color = fCol.withValues(alpha: 0.65)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.3,
            );
            final fSpec = catalog.factionById(fId);
            final heroLabel = catalog.byId(fSpec.heroSpecId).name.toUpperCase();
            drawTxt(canvas, heroLabel, Offset(x0 + 10, 84), size: 12.0, color: fCol, maxW: 208, align: TextAlign.center);
            const kLabels = <String>['QUARTEL (1+)', 'FÁBRICA (2+)', 'HANGAR (3+)'];
            for (var k = 0; k < 3; k++) {
              final yy = 104.0 + k * 126.0;
              canvas.drawImageRect(
                sheetImg,
                Rect.fromLTWH((k * 2 + 1) * 208.0, r * 208.0, 208.0, 208.0),
                Rect.fromLTWH(x0 + 58, yy, 112, 112),
                Paint()..filterQuality = FilterQuality.medium,
              );
              drawTxt(canvas, kLabels[k], Offset(x0 + 8, yy + 106), size: 10.5, color: const Color(0xFFCBD5E1), maxW: 212, align: TextAlign.center);
            }
          }

          drawTxt(
            canvas,
            '2. MUROS 3D 1×1 COLADOS SEM BURACOS (minClear = 0.92 cél. • FUSÃO 8 DIREÇÕES O(1) • PINCEL CONTÍNUO POR ARRASTE)',
            const Offset(24, 510),
            size: 14.5,
            color: const Color(0xFF10B981),
          );
          const wallStrip = <(int, int, int)>[
            (0, 0, 1 | 4),
            (1, 0, 1 | 2),
            (2, 0, 1 | 2),
            (3, 0, 2 | 4),
            (0, 1, 8),
            (3, 1, 8),
          ];
          const cp = 38.0;
          for (var i = 0; i < 6; i++) {
            final fId = playable[i];
            final fCol = AppConfig.factionPrimaryColor(fId);
            final fAcc = AppConfig.factionAccentColor(fId);
            final x0 = 24.0 + i * 240.0;
            canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromLTWH(x0, 534, 228, 134), const Radius.circular(9)),
              Paint()..color = const Color(0xFF15291C),
            );
            for (final (c, r, mask) in wallStrip) {
              SovereignWalls3DRenderer.renderWall3D(
                canvas,
                faction: fId,
                cx: x0 + 56.0 + c * cp,
                cy: 582.0 + r * cp,
                radius: cp * 0.72,
                primary: fCol,
                accent: fAcc,
                visualTime: 0.9,
                connectMask: mask,
              );
            }
          }

          drawTxt(
            canvas,
            '3. NOVA MATRIZ HOLOGRÁFICA ESTRUTURADA HOLD-[B] (3 SETORES ARQUITETÔNICOS + 3 SETORES DE ARSENAL • ZERO CORTE / ZERO ÓRFÃOS)',
            const Offset(24, 686),
            size: 14.5,
            color: const Color(0xFF38BDF8),
          );
          if (matrixSnapshot != null) {
            final sw = matrixSnapshot.width.toDouble();
            final sh = matrixSnapshot.height.toDouble();
            final scale = math.min(1380.0 / sw, 470.0 / sh);
            final dw = sw * scale;
            final dh = sh * scale;
            canvas.drawImageRect(
              matrixSnapshot,
              Rect.fromLTWH(0, 0, sw, sh),
              Rect.fromLTWH((mw - dw) * 0.5, 718.0 + (470.0 - dh) * 0.5, dw, dh),
              Paint()..filterQuality = FilterQuality.high,
            );
          }

          await saveCanvas(rec, mw, mh, 'docs/assets/v610_producers_walls_and_hold_b_matrix_audit.png');
        }
      });
    },
  );
}
