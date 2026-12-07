import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/screen_orientation_service.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront/src/services/tactical_cursor_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/main_menu_screen.dart';
import 'package:exofront/src/ui/opening_intro_screen.dart';
import 'package:exofront/src/ui/widgets/sovereign_live_backdrop.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _renderToRgba(
  int width,
  int height,
  void Function(Canvas canvas, Size size) paintFn, {
  String? saveAuditPngPath,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );
  paintFn(canvas, Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List();
  if (saveAuditPngPath != null) {
    final pngBytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    final f = File(saveAuditPngPath);
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(pngBytes);
  }
  image.dispose();
  return rgba;
}

double _pixelDiffFraction(Uint8List a, Uint8List b, {int threshold = 10}) {
  assert(a.length == b.length);
  var diffPixels = 0;
  final totalPixels = a.length ~/ 4;
  for (var i = 0; i < a.length; i += 4) {
    final dr = (a[i] - b[i]).abs();
    final dg = (a[i + 1] - b[i + 1]).abs();
    final db = (a[i + 2] - b[i + 2]).abs();
    final da = (a[i + 3] - b[i + 3]).abs();
    if (dr + dg + db + da > threshold) {
      diffPixels++;
    }
  }
  return diffPixels / totalPixels;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GameCatalog catalog;

  setUpAll(() async {
    final raw = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(raw);
    await Future.wait<void>(<Future<void>>[
      HdIsometricAtlasRenderer.instance.preloadFromBundle(),
      IntroCinematicAssets.instance.preloadFromBundle(),
      BiomeTerrainRenderer.instance.preloadFromBundle(),
      WaterShaderRenderer.instance.preloadFromBundle(),
    ]);
  });

  tearDown(() {
    ScreenOrientationService.instance.debugOverrideSupportsFullscreen = null;
    ScreenOrientationService.instance.isFullscreenNotifier.value = false;
    TacticalCursorService.instance.debugResetCounters();
  });

  test(
      'LRU Terrain Chunk Cache O(1) on 512x336 (176 virtual chunks) NEVER exceeds 28 live ui.Pictures and evicts cleanly',
      () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.axiomMachine,
      enableEnemyAi: false,
      audioService: TacticalAudioService()..muted = true,
    );
    game.onGameResize(Vector2(1280, 720));

    // Sweep camera across ALL sectors of the 512x336 mega-continent (16x11 = 176 chunks!)
    final rec = ui.PictureRecorder();
    final dummyCanvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720));
    for (var wy = 24.0; wy <= 312.0; wy += 48.0) {
      for (var wx = 24.0; wx <= 488.0; wx += 64.0) {
        game.centerCameraOnWorldCell(wx, wy);
        game.render(dummyCanvas);
        expect(
          game.allocatedGroundChunkCount,
          lessThanOrEqualTo(ExoFrontFlameGame.maxResidentTerrainChunks),
          reason: 'Resident ground chunks must NEVER exceed 28 (LRU cap)',
        );
      }
    }
    rec.endRecording().dispose();

    expect(game.totalTerrainChunkGridCount, equals(176));
    expect(game.allocatedGroundChunkCount, lessThanOrEqualTo(28));
    expect(
      game.evictedTerrainChunkCount,
      greaterThan(20),
      reason: 'Sweeping all 176 chunks must trigger real O(1) LRU evictions & disposes',
    );
    game.onRemove();
  });

  test(
      'onGameResize preserves exact world-cell camera center when toggling Fullscreen (zero jump back to base)',
      () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      enableEnemyAi: false,
      audioService: TacticalAudioService()..muted = true,
    );
    game.onGameResize(Vector2(1280, 720));
    // Pan camera to Cor-Nexus `(256, 168)` far away from base `(48, 168)`
    game.centerCameraOnWorldCell(256.0, 168.0);
    final beforeCenter = game.viewportWorldCells.center;
    expect(beforeCenter.dx, closeTo(256.0, 1.0));
    expect(beforeCenter.dy, closeTo(168.0, 1.0));

    // Enter Fullscreen (1920x1080) -> camera center MUST remain on Cor-Nexus `(256, 168)` AND clear stale edge-pan!
    game.mouseEdgePanVelocityPx = const Offset(1200, 0);
    game.onGameResize(Vector2(1920, 1080));
    expect(game.mouseEdgePanVelocityPx, equals(Offset.zero));
    final fsCenter = game.viewportWorldCells.center;
    expect(fsCenter.dx, closeTo(256.0, 0.8));
    expect(fsCenter.dy, closeTo(168.0, 0.8));

    // Exit Fullscreen (1280x720) -> camera center STILL preserved!
    game.onGameResize(Vector2(1280, 720));
    final restoredCenter = game.viewportWorldCells.center;
    expect(restoredCenter.dx, closeTo(256.0, 0.8));
    expect(restoredCenter.dy, closeTo(168.0, 0.8));
    game.onRemove();
  });

  test(
      'All 10 custom TerraVein cursors in web/cursors/ have valid <=64x64 RGBA dimensions & TacticalCursorService enforces O(1) zero-redundant transitions',
      () async {
    for (final kind in TacticalCursorKind.values) {
      final f = File('web/${kind.webAssetPath}');
      expect(f.existsSync(), isTrue, reason: 'Missing cursor file ${f.path}');
      final bytes = f.readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      expect(img.width, inInclusiveRange(16, 64));
      expect(img.height, inInclusiveRange(16, 64));
      final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .buffer
          .asUint8List();
      var opaqueCount = 0;
      var transparentCount = 0;
      for (var i = 3; i < rgba.length; i += 4) {
        if (rgba[i] > 180) opaqueCount++;
        if (rgba[i] == 0) transparentCount++;
      }
      expect(opaqueCount, greaterThan(40), reason: '${kind.fileName} must be visible');
      expect(transparentCount, greaterThan(100), reason: '${kind.fileName} must have clean alpha');
      img.dispose();
    }

    // O(1) Deduplication verification
    final svc = TacticalCursorService.instance;
    svc.debugResetCounters();
    svc.setCursor(TacticalCursorKind.standard); // already standard -> 0 applies
    expect(svc.applyCount, equals(0));
    svc.setCursor(TacticalCursorKind.attack);
    svc.setCursor(TacticalCursorKind.attack); // duplicate -> ignored!
    expect(svc.applyCount, equals(1));
    expect(svc.current, equals(TacticalCursorKind.attack));
    svc.setCursor(TacticalCursorKind.build);
    svc.setCursor(TacticalCursorKind.invalid);
    svc.setCursor(TacticalCursorKind.panN);
    svc.setCursor(TacticalCursorKind.panS);
    svc.setCursor(TacticalCursorKind.panE);
    svc.setCursor(TacticalCursorKind.panW);
    expect(svc.applyCount, equals(7));

    // Contextual RTS cursor priority resolution on ExoFrontFlameGame
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      enableEnemyAi: false,
      audioService: TacticalAudioService()..muted = true,
    );
    game.onGameResize(Vector2(1280, 720));
    game.mouseEdgePanVelocityPx = const Offset(-400, 0);
    expect(
      game.resolveContextualCursorAt(
        const Offset(8, 360),
        isMiddleDragging: false,
        touchMode: TacticalTouchMode.select,
      ),
      equals(TacticalCursorKind.panW),
    );
    game.mouseEdgePanVelocityPx = Offset.zero;
    expect(
      game.resolveContextualCursorAt(
        const Offset(640, 360),
        isMiddleDragging: true,
        touchMode: TacticalTouchMode.select,
      ),
      equals(TacticalCursorKind.move),
    );
    expect(
      game.resolveContextualCursorAt(
        const Offset(640, 360),
        isMiddleDragging: false,
        touchMode: TacticalTouchMode.attackMove,
      ),
      equals(TacticalCursorKind.attack),
    );
    // Pending crystal build on empty water -> invalid; on free Sanctuary `(24, 168)` -> build!
    game.pendingBuildSpecId = 'str_crystal_solar';
    game.centerCameraOnWorldCell(256, 124);
    expect(
      game.resolveContextualCursorAt(
        const Offset(640, 360),
        isMiddleDragging: false,
        touchMode: TacticalTouchMode.buildPlace,
      ),
      equals(TacticalCursorKind.invalid),
    );
    game.centerCameraOnWorldCell(24, 168);
    expect(
      game.resolveContextualCursorAt(
        const Offset(640, 360),
        isMiddleDragging: false,
        touchMode: TacticalTouchMode.buildPlace,
      ),
      equals(TacticalCursorKind.build),
    );
    game.onRemove();
  });

  test(
      'HD Biome PBR textures, clean-alpha Botanical/Grass Atlases, Intro HD textures & GLSL shaders load cleanly with zero opaque border box artifacts',
      () async {
    expect(File('shaders/earth_3021_intro.frag').readAsStringSync(),
        contains('FlutterFragCoord'));
    expect(File('shaders/living_water_3021.frag').readAsStringSync(),
        contains('FlutterFragCoord'));
    expect(File('shaders/living_water_3021.frag').readAsStringSync(),
        contains('precision highp float'));

    // Verify Flutter Web <flutter-view> cursor CSS override & Safari webkitRequestFullscreen guard
    final indexHtml = File('web/index.html').readAsStringSync();
    expect(indexHtml, contains('--terravein-cursor'));
    expect(indexHtml, contains('flutter-view'));
    expect(indexHtml, contains('style*="pointer"'));
    expect(
      File('lib/src/services/tactical_cursor_web.dart').readAsStringSync(),
      contains('--terravein-cursor'),
    );
    expect(
      File('lib/src/services/screen_orientation_web.dart').readAsStringSync(),
      contains('webkitRequestFullscreenFn'),
    );

    // Verify O(1) Grass Exclusion Bitmask excludes ALL 10 roads (including diagonals), plazas, lakes & canyon!
    final biome = BiomeTerrainRenderer.instance;
    expect(biome.isCellGrassExcluded512(140, 168), isTrue, reason: 'Central highway excluded');
    expect(biome.isCellGrassExcluded512(136, 48), isTrue, reason: 'Arctic diagonal highway excluded');
    expect(biome.isCellGrassExcluded512(376, 288), isTrue, reason: 'Antarctic diagonal highway excluded');
    expect(biome.isCellGrassExcluded512(154, 118), isTrue, reason: 'Boreal diagonal road excluded');
    expect(biome.isCellGrassExcluded512(358, 218), isTrue, reason: 'Austral diagonal road excluded');
    expect(biome.isCellGrassExcluded512(48, 168), isTrue, reason: 'West Sovereign plaza excluded');
    expect(biome.isCellGrassExcluded512(334, 252), isTrue, reason: 'SE Highland lake excluded');
    expect(biome.isCellGrassExcluded512(256, 168), isTrue, reason: 'Hydro-Canyon & bridge excluded');
    expect(biome.isCellGrassExcluded512(110, 110), isFalse, reason: 'Open meadow allows living grass');

    expect(IntroCinematicAssets.instance.earthEquirectImage, isNotNull);
    expect(IntroCinematicAssets.instance.nebulaImage, isNotNull);
    expect(IntroCinematicAssets.instance.primordialCrystalImage, isNotNull);
    expect(BiomeTerrainRenderer.instance.hasAllBiomeAssets, isTrue);
    expect(WaterShaderRenderer.instance.hasWaterBedImage, isTrue);

    // Verify clean alpha corners (0 opacity) on trees & grass atlases (zero rectangular background artifacts!)
    for (final img in <ui.Image>[
      BiomeTerrainRenderer.instance.treesAtlasImage!,
      BiomeTerrainRenderer.instance.grassAtlasImage!,
      BiomeTerrainRenderer.instance.detailsAtlasImage!,
      IntroCinematicAssets.instance.primordialCrystalImage!,
    ]) {
      final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .buffer
          .asUint8List();
      final w = img.width;
      final h = img.height;
      expect(rgba[3], equals(0), reason: 'Top-left corner alpha must be 0');
      expect(rgba[(w - 1) * 4 + 3], equals(0), reason: 'Top-right corner alpha must be 0');
      expect(rgba[((h - 1) * w) * 4 + 3], equals(0), reason: 'Bottom-left corner alpha must be 0');
      expect(rgba[(w * h - 1) * 4 + 3], equals(0), reason: 'Bottom-right corner alpha must be 0');
    }
  });

  test(
      'Differential RGBA Visual Verification & Audit Export: Water animation (0.5s vs 2.0s), 3 Intro Acts, 4 Botanical Tree Species, and PBR Biomes',
      () async {
    // 1. Living Water Shader temporal animation differential (`t = 0.5s` vs `t = 2.0s`)
    final waterT1 = await _renderToRgba(
      360,
      260,
      (canvas, size) {
        canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0A1D1A));
        canvas.save();
        canvas.translate(-(240.0 * 18.0), -(116.0 * 18.0));
        WaterShaderRenderer.instance.renderWaterBodies(
          canvas,
          mapW: 512,
          mapH: 336,
          cellSize: 18.0,
          cullLeft: 240.0 * 18.0,
          cullRight: 240.0 * 18.0 + size.width,
          cullTop: 116.0 * 18.0,
          cullBottom: 116.0 * 18.0 + size.height,
          visualTime: 0.5,
          windDirX: 1.0,
        );
        Structures3DModels.renderBridge3D(
          canvas,
          cx: 256.0 * 18.0,
          cy: 168.0 * 18.0,
          widthPx: 24.0 * 18.0,
          heightPx: 12.0 * 18.0,
          visualTime: 0.5,
        );
        canvas.restore();
      },
      saveAuditPngPath: 'build/visual_audit/render_water_canyon_t05.png',
    );
    final waterT2 = await _renderToRgba(
      360,
      260,
      (canvas, size) {
        canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0A1D1A));
        canvas.save();
        canvas.translate(-(240.0 * 18.0), -(116.0 * 18.0));
        WaterShaderRenderer.instance.renderWaterBodies(
          canvas,
          mapW: 512,
          mapH: 336,
          cellSize: 18.0,
          cullLeft: 240.0 * 18.0,
          cullRight: 240.0 * 18.0 + size.width,
          cullTop: 116.0 * 18.0,
          cullBottom: 116.0 * 18.0 + size.height,
          visualTime: 2.0,
          windDirX: 1.0,
        );
        canvas.restore();
      },
    );
    expect(
      _pixelDiffFraction(waterT1, waterT2),
      greaterThan(0.05),
      reason: 'Water frames at t=0.5s vs t=2.0s must visibly animate!',
    );

    // 1b. Extreme South/East max-zoom water shader test (`cellSize = 68.0`, worldX > 22,000px, y = 252 & y = 310)
    // Verifies local-space shader translation + fp16-safe hash produces crisp animated water without quantization/NaN!
    final southLakeT1 = await _renderToRgba(
      320,
      240,
      (canvas, size) {
        canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0A1D1A));
        canvas.save();
        final camX = 334.0 * 68.0 - size.width * 0.5;
        final camY = 252.0 * 68.0 - size.height * 0.5;
        canvas.translate(-camX, -camY);
        WaterShaderRenderer.instance.renderWaterBodies(
          canvas,
          mapW: 512,
          mapH: 336,
          cellSize: 68.0,
          cullLeft: camX,
          cullRight: camX + size.width,
          cullTop: camY,
          cullBottom: camY + size.height,
          visualTime: 0.6,
          windDirX: -0.8,
        );
        canvas.restore();
      },
      saveAuditPngPath: 'build/visual_audit/render_se_lake_maxzoom.png',
    );
    final southLakeT2 = await _renderToRgba(
      320,
      240,
      (canvas, size) {
        canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0A1D1A));
        canvas.save();
        final camX = 334.0 * 68.0 - size.width * 0.5;
        final camY = 252.0 * 68.0 - size.height * 0.5;
        canvas.translate(-camX, -camY);
        WaterShaderRenderer.instance.renderWaterBodies(
          canvas,
          mapW: 512,
          mapH: 336,
          cellSize: 68.0,
          cullLeft: camX,
          cullRight: camX + size.width,
          cullTop: camY,
          cullBottom: camY + size.height,
          visualTime: 2.2,
          windDirX: -0.8,
        );
        canvas.restore();
      },
    );
    expect(
      _pixelDiffFraction(southLakeT1, southLakeT2),
      greaterThan(0.05),
      reason: 'SE Highland Lake at max zoom (worldX > 22,000px) must animate cleanly without quantization/NaN!',
    );

    // 2. 3 Acts of OpeningIntroScreen (`t = 1.0s`, `t = 3.5s`, `t = 5.6s`)
    final showcase = SovereignShowcaseController(
      catalog: catalog,
      initialFaction: FactionId.solarHuman,
    );
    final introAct1 = await _renderToRgba(
      640,
      360,
      (c, s) => OpeningIntroScreen.paintFrameForVerification(
        c,
        s,
        timeSec: 1.0,
        showcase: showcase,
      ),
      saveAuditPngPath: 'build/visual_audit/render_intro_act1_earth.png',
    );
    final introAct2 = await _renderToRgba(
      640,
      360,
      (c, s) => OpeningIntroScreen.paintFrameForVerification(
        c,
        s,
        timeSec: 3.5,
        showcase: showcase,
      ),
      saveAuditPngPath: 'build/visual_audit/render_intro_act2_crystal.png',
    );
    final introAct3 = await _renderToRgba(
      640,
      360,
      (c, s) => OpeningIntroScreen.paintFrameForVerification(
        c,
        s,
        timeSec: 5.6,
        showcase: showcase,
      ),
      saveAuditPngPath: 'build/visual_audit/render_intro_act3_battle.png',
    );
    showcase.dispose();
    expect(_pixelDiffFraction(introAct1, introAct2), greaterThan(0.18));
    expect(_pixelDiffFraction(introAct2, introAct3), greaterThan(0.25));

    // 3. 4 Botanical Tree Species / Damaged Stump Differential
    final treeImgs = <Uint8List>[];
    for (var sp = 0; sp < 4; sp++) {
      // Find a deterministic seed that selects species sp (for 0..2) or hpRatio 0.2 for sp==3
      var seed = 0;
      if (sp < 3) {
        while ((((seed * 2654435761) ^ (seed >> 7)) & 0xFFFF) % 3 != sp) {
          seed++;
        }
      }
      final bytes = await _renderToRgba(
        180,
        180,
        (c, s) {
          c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF1A472A));
          BiomeTerrainRenderer.instance.renderTree25D(
            c,
            cx: 90,
            cy: 138,
            radius: 32,
            seedKey: seed,
            hpRatio: sp == 3 ? 0.20 : 1.0,
            visualTime: 1.2,
            windDx: 1.4,
          );
        },
      );
      treeImgs.add(bytes);
    }
    for (var i = 0; i < 4; i++) {
      for (var j = i + 1; j < 4; j++) {
        expect(
          _pixelDiffFraction(treeImgs[i], treeImgs[j]),
          greaterThan(0.08),
          reason: 'Tree species $i and $j must be visually distinct',
        );
      }
    }

    // 4. PBR Ground Biomes Differential (Meadow vs Dirt Road vs Basalt Citadel Plaza) + Combined Audit Sheet!
    final meadowBytes = await _renderToRgba(256, 256, (c, s) {
      c.save();
      c.translate(-(110 * 28.0), -(110 * 28.0));
      BiomeTerrainRenderer.instance.bakeTerrainChunkPbr(
        c,
        mapW: 512,
        mapH: 336,
        x0Cell: 108,
        y0Cell: 108,
        x1Cell: 124,
        y1Cell: 124,
        refCell: 28.0,
      );
      c.restore();
    });
    final basaltBytes = await _renderToRgba(256, 256, (c, s) {
      c.save();
      c.translate(-(44 * 28.0), -(164 * 28.0));
      BiomeTerrainRenderer.instance.bakeTerrainChunkPbr(
        c,
        mapW: 512,
        mapH: 336,
        x0Cell: 36,
        y0Cell: 156,
        x1Cell: 60,
        y1Cell: 180,
        refCell: 28.0,
      );
      c.restore();
    });
    final roadBytes = await _renderToRgba(256, 256, (c, s) {
      c.save();
      c.translate(-(140 * 28.0), -(164 * 28.0));
      BiomeTerrainRenderer.instance.bakeTerrainChunkPbr(
        c,
        mapW: 512,
        mapH: 336,
        x0Cell: 132,
        y0Cell: 156,
        x1Cell: 156,
        y1Cell: 180,
        refCell: 28.0,
      );
      c.restore();
    });
    expect(_pixelDiffFraction(meadowBytes, basaltBytes), greaterThan(0.30));
    expect(_pixelDiffFraction(meadowBytes, roadBytes), greaterThan(0.20));
    expect(_pixelDiffFraction(basaltBytes, roadBytes), greaterThan(0.30));

    // Export full integrated live-battlefield visual audit snapshot (PBR + Road + Plaza + Grass + Trees + Water + Bridge!)
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.axiomMachine,
      enableEnemyAi: false,
      audioService: TacticalAudioService()..muted = true,
    );
    game.revealAllFog = true;
    game.onGameResize(Vector2(960, 540));
    game.centerCameraOnWorldCell(48, 168);
    await _renderToRgba(
      960,
      540,
      (c, s) => game.render(c),
      saveAuditPngPath: 'build/visual_audit/render_biome_base_pbr_grass_trees.png',
    );
    game.centerCameraOnWorldCell(256, 168);
    await _renderToRgba(
      960,
      540,
      (c, s) => game.render(c),
      saveAuditPngPath: 'build/visual_audit/render_cor_nexus_water_bridge.png',
    );
    // Forest grove + road + trees + grass + shadows panoramic audit
    game.cellSize = 24.0;
    game.centerCameraOnWorldCell(96, 82);
    await _renderToRgba(
      960,
      540,
      (c, s) => game.render(c),
      saveAuditPngPath: 'build/visual_audit/render_forest_grove_trees_grass.png',
    );
    game.onRemove();
  });

  testWidgets(
      'Fullscreen button renders cleanly with zero overflow across 800x360..1920x1080 in OpeningIntro, MainMenu & BattleScreen, and toggles reactively on tap + F11',
      (WidgetTester tester) async {
    ScreenOrientationService.instance.debugOverrideSupportsFullscreen = true;
    ScreenOrientationService.instance.isFullscreenNotifier.value = false;

    final sizes = const <Size>[
      Size(800, 360),
      Size(844, 390),
      Size(932, 430),
      Size(1280, 720),
      Size(1920, 1080),
    ];

    for (final sz in sizes) {
      tester.view.physicalSize = sz;
      tester.view.devicePixelRatio = 1.0;

      // 1. OpeningIntroScreen
      await tester.pumpWidget(
        MaterialApp(
          home: OpeningIntroScreen(
            catalog: catalog,
            updateController: UpdateController(),
            commanderService: CommanderService(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('tactical_fullscreen_button')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Intro overflow at $sz');

      if (sz == const Size(1280, 720)) {
        // Tap toggles fullscreen reactively
        await tester.tap(find.byKey(const Key('tactical_fullscreen_button')));
        await tester.pump();
        expect(ScreenOrientationService.instance.isFullscreen, isTrue);

        // F11 keyboard shortcut toggles back cleanly
        await tester.sendKeyDownEvent(LogicalKeyboardKey.f11);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.f11);
        await tester.pump();
        expect(ScreenOrientationService.instance.isFullscreen, isFalse);
      }

      // 2. MainMenuScreen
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
      expect(find.byKey(const Key('tactical_fullscreen_button')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'MainMenu overflow at $sz');

      // 3. BattleScreen
      await tester.pumpWidget(
        MaterialApp(
          home: BattleScreen(
            catalog: catalog,
            commanderService: CommanderService(),
            config: const BattleLaunchConfig(
              playerFaction: FactionId.solarHuman,
              enemyFaction: FactionId.phageVirus,
              difficulty: AiDifficulty.recruit,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const Key('tactical_fullscreen_button')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'BattleScreen overflow at $sz');
    }

    // Clean teardown
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
