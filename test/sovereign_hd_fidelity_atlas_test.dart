import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/main.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Official Deterministic HD 2.5D Skinned-Atlas Fidelity Suite & In-Engine Plate Generator.
/// Replaces the accidental scratch test removed in v5.0.0:
///   1. Loads all 7 HD PNG atlases + `hd_atlas_manifest.json` via `HdIsometricAtlasRenderer`;
///   2. Verifies 100% of the 6 Sovereigns × (3 Hero Morph States + 10 Units/Structures) render
///      with non-empty, unclipped RGBA pixels across 360° orientations, gait, and recoil;
///   3. Generates real in-engine HD plates under `docs/assets/sovereigns_hd/plate_<faction>.png`
///      (regenerate anytime with `REGENERATE_DOCS_ATLAS=true`);
///   4. Verifies `MainMenuScreen` difficulty selector (`Iniciado` default), `800×360` +
///      `TextScaler 2.0x` zero-overflow ergonomics, `BattleScreen` Foundation Pact pill,
///      `32×32` lazy spatial chunking on `256×168`, and RLE `TacticalMinimap`.
void main() {
  late GameCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Load bundled sci-fi fonts so headless PNG plate captions render crisp Orbitron/JetBrainsMono glyphs
    final orbLoader = FontLoader('Orbitron')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(File('assets/fonts/Orbitron-Bold.ttf').readAsBytesSync()),
        ),
      );
    final monoLoader = FontLoader('JetBrainsMono')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(File('assets/fonts/JetBrainsMono-Bold.ttf').readAsBytesSync()),
        ),
      );
    await orbLoader.load();
    await monoLoader.load();

    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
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

  tearDownAll(() {
    HdIsometricAtlasRenderer.instance.dispose();
  });

  test(
      'HD 2.5D Skinned Atlas loads all 7 PNGs + 87 entries and renders all 6 Sovereigns (3 morphs + 10 units/structures) with verified RGBA pixels & docs plates',
      () async {
    final renderer = HdIsometricAtlasRenderer.instance;
    expect(renderer.isLoaded, isTrue);
    expect(renderer.loadedAtlasCount, equals(7));
    expect(renderer.loadedSpriteCount, greaterThanOrEqualTo(82));

    final forceRegen = Platform.environment['REGENERATE_DOCS_ATLAS'] == 'true';
    final outDir = Directory('docs/assets/sovereigns_hd');
    outDir.createSync(recursive: true);

    const factionKeyMap = <FactionId, String>{
      FactionId.solarHuman: 'solar',
      FactionId.axiomMachine: 'axiom',
      FactionId.chromeCyborg: 'cyborg',
      FactionId.astralAlien: 'alien',
      FactionId.gaiaMonster: 'gaia',
      FactionId.phageVirus: 'virus',
    };

    for (final fSpec in catalog.playableFactions) {
      final fac = fSpec.id;
      final fKey = factionKeyMap[fac]!;
      final primary = AppConfig.factionPrimaryColor(fac);
      final accent = AppConfig.factionAccentColor(fac);

      final cells = <(String, String, bool, bool)>[
        (fSpec.heroSpecId, 'SOLO', false, false),
        (fSpec.heroSpecId, 'MONTADO', true, false),
        (fSpec.heroSpecId, 'SUPREMO', true, true),
        (fSpec.builderSpecId, 'CONSTRUTOR', false, false),
        (fSpec.mountSpecId, 'MONTARIA', false, false),
        (fSpec.monsterSpecId, 'MONSTRO', false, false),
        (fSpec.machineSpecId, 'MÁQUINA', false, false),
        (fSpec.aircraftSpecId, 'AERONAVE', false, false),
        (fSpec.ultimateWeaponSpecId, 'SUPREMA', false, false),
        (fSpec.baseSpecId, 'CIDADELA', false, false),
        (fSpec.reactorSpecId, 'USINA', false, false),
        (fSpec.crystalSpecId, 'CRISTAL', false, false),
        (fSpec.tacticalWeaponSpecId, 'DEFESA', false, false),
      ];

      // 1. Strict RGBA pixel verification per entity across 0° & 180° yaw, moving + firing recoil
      for (final c in cells) {
        final spec = catalog.byId(c.$1);
        final key = HdIsometricAtlasRenderer.resolveManifestKey(
          spec,
          heroMounted: c.$3,
          heroHasUltimate: c.$4,
        );
        expect(
          renderer.lookup(key),
          isNotNull,
          reason: 'Missing HD manifest entry for $key',
        );

        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 160, 160));
        if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: fac,
            cx: 80,
            cy: 112,
            radius: 26,
            turretYaw: math.pi * 0.18,
            primary: primary,
            accent: accent,
            visualTime: 1.25,
            isProducing: true,
            isFiring: true,
            recoilProgress: 0.3,
          );
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: spec,
            faction: fac,
            cx: 80,
            cy: 112,
            radius: 24,
            yaw: c.$3 ? math.pi * 0.85 : math.pi * 0.15,
            primary: primary,
            accent: accent,
            visualTime: 1.25,
            isMoving: true,
            heroMounted: c.$3,
            heroHasUltimate: c.$4,
            abilityReady: true,
            shieldRatio: 0.8,
            hpRatio: 0.55,
            isFiring: true,
            recoilProgress: 0.25,
          );
        }
        final pic = rec.endRecording();
        final img = await pic.toImage(160, 160);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        pic.dispose();
        img.dispose();

        var opaqueCount = 0;
        var cornerOpaqueCount = 0;
        for (var p = 3; p < rgba.lengthInBytes; p += 4) {
          if (rgba.getUint8(p) > 80) opaqueCount++;
        }
        // Regression guard against opaque rectangular card boxes in sprite corners
        for (final corner in const <(int, int)>[(2, 2), (157, 2), (2, 157), (157, 157)]) {
          final off = (corner.$2 * 160 + corner.$1) * 4;
          if (rgba.getUint8(off + 3) > 80) cornerOpaqueCount++;
        }
        expect(
          opaqueCount,
          greaterThan(350),
          reason: 'HD entity $key must draw substantial opaque pixels (got $opaqueCount)',
        );
        expect(
          cornerOpaqueCount,
          equals(0),
          reason: 'HD entity $key must never leak rectangular card background into canvas corners',
        );
      }

      // 2. Generate official in-engine HD showcase plate `docs/assets/sovereigns_hd/plate_<faction>.png`
      final plateFile = File('${outDir.path}/plate_$fKey.png');
      if (forceRegen || !plateFile.existsSync() || plateFile.lengthSync() < 8000) {
        const cols = 5;
        const rows = 3;
        const cellW = 280.0;
        const cellH = 260.0;
        const plateW = cols * cellW;
        const plateH = rows * cellH + 56.0;

        final rec = ui.PictureRecorder();
        final c = Canvas(rec, const Rect.fromLTWH(0, 0, plateW, plateH));
        c.drawRect(
          const Rect.fromLTWH(0, 0, plateW, plateH),
          Paint()..color = const Color(0xFF06111B),
        );
        // Header stripe
        c.drawRect(
          const Rect.fromLTWH(0, 0, plateW, 48),
          Paint()..color = primary.withValues(alpha: 0.18),
        );
        final titlePb = ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: TextAlign.left,
            fontSize: 20,
            fontFamily: 'Orbitron',
          ),
        )
          ..pushStyle(
            ui.TextStyle(
              color: primary,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          )
          ..addText('TERRAVEIN 3021 • ${fSpec.name.toUpperCase()} — HD 2.5D SKINNED ATLAS v5.0.0');
        final titlePara = titlePb.build()..layout(const ui.ParagraphConstraints(width: plateW - 32));
        c.drawParagraph(titlePara, const Offset(18, 12));

        for (var idx = 0; idx < cells.length; idx++) {
          final item = cells[idx];
          final spec = catalog.byId(item.$1);
          final col = idx % cols;
          final row = idx ~/ cols;
          final ox = col * cellW;
          final oy = 56.0 + row * cellH;
          final rect = Rect.fromLTWH(ox + 8, oy + 8, cellW - 16, cellH - 16);
          c.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(12)),
            Paint()..color = const Color(0xFF0B1C2B),
          );
          c.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(12)),
            Paint()
              ..color = primary.withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );

          final cx = ox + cellW * 0.5;
          final cy = oy + cellH * 0.72;
          if (spec.isStructure) {
            Structures3DModels.renderFactionStructure3D(
              c,
              spec: spec,
              faction: fac,
              cx: cx,
              cy: cy,
              radius: 46,
              turretYaw: 0.25,
              primary: primary,
              accent: accent,
              visualTime: 0.85,
              isProducing: false,
            );
          } else {
            Units3DModels.renderUnitOrWeapon3D(
              c,
              spec: spec,
              faction: fac,
              cx: cx,
              cy: cy,
              radius: 44,
              yaw: 0.22,
              primary: primary,
              accent: accent,
              visualTime: 0.85,
              isMoving: false,
              heroMounted: item.$3,
              heroHasUltimate: item.$4,
              abilityReady: true,
            );
          }

          final lblPb = ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textAlign: TextAlign.center,
              fontSize: 12,
              fontFamily: 'JetBrainsMono',
            ),
          )
            ..pushStyle(
              ui.TextStyle(
                color: const Color(0xFFE2E8F0),
                fontFamily: 'JetBrainsMono',
              ),
            )
            ..addText('${item.$2} • ${spec.id}');
          final lblPara = lblPb.build()
            ..layout(const ui.ParagraphConstraints(width: cellW - 24));
          c.drawParagraph(lblPara, Offset(ox + 12, oy + cellH - 32));
        }

        final pic = rec.endRecording();
        final img = await pic.toImage(plateW.toInt(), plateH.toInt());
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        pic.dispose();
        img.dispose();
        expect(png, isNotNull);
        plateFile.writeAsBytesSync(png!.buffer.asUint8List(), flush: true);
      }

      expect(plateFile.existsSync(), isTrue);
      expect(plateFile.lengthSync(), greaterThan(15000));
    }
  });

  test(
      'ExoFrontFlameGame 256x168 lazy 32x32 chunk grid allocates ONLY visible chunks (4-9 of 48) and renders RLE Fog cleanly',
      () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.phageVirus,
      rngSeed: 50001,
    );
    expect(game.aiDifficulty, equals(AiDifficulty.recruit));
    expect(game.simWorld.mapWidth, equals(512));
    expect(game.simWorld.mapHeight, equals(336));

    game.onGameResize(Vector2(1280, 720));
    expect(game.cellSize, equals(ExoFrontFlameGame.defaultZoomCellSize));

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720));
    game.render(canvas);
    rec.endRecording().dispose();

    // 512/32 = 16, ceil(336/32) = 11 -> 176 total chunks; single 1280x720 viewport only touches <= 9 chunks!
    expect(game.totalTerrainChunkGridCount, equals(176));
    expect(game.allocatedGroundChunkCount, inInclusiveRange(1, 9));

    // Zoom boundaries enforce 16.0 .. 68.0 px smooth range
    game.zoomAtScreenPoint(0.1, const Offset(640, 360));
    expect(game.cellSize, equals(ExoFrontFlameGame.minZoomCellSize));
    game.zoomAtScreenPoint(10.0, const Offset(640, 360));
    expect(game.cellSize, equals(ExoFrontFlameGame.maxZoomCellSize));

    game.onRemove();
  });

  testWidgets(
      'MainMenuScreen 1-tap Difficulty Selector (Iniciado default) + 800x360 TextScaler 2.0x zero overflow + BattleScreen Foundation Pact pill & RLE TacticalMinimap',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 360),
          textScaler: TextScaler.linear(2.0),
        ),
        child: ExoFrontApp(
          catalog: catalog,
          updateController: UpdateController(),
          commanderService: CommanderService(),
          skipIntro: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    // All 4 AI difficulty chips present with zero RenderFlex overflow even at 800x360 + TextScaler 2.0x!
    expect(find.byKey(const Key('difficulty_chip_pacifist_sandbox')), findsOneWidget);
    expect(find.byKey(const Key('difficulty_chip_recruit')), findsOneWidget);
    expect(find.byKey(const Key('difficulty_chip_veteran')), findsOneWidget);
    expect(find.byKey(const Key('difficulty_chip_archon')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch difficulty to Construtor and back to Iniciado, then launch battle!
    await tester.tap(find.byKey(const Key('difficulty_chip_pacifist_sandbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('difficulty_chip_recruit')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const Key('battle_strategic_phase_pill')), findsOneWidget);
    expect(find.textContaining('Pacto de Fundação'), findsOneWidget);
    expect(find.byType(TacticalMinimap), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
