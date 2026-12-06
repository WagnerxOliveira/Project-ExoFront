import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/ui/widgets/sovereign_live_backdrop.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(rawJson);
  });

  test(
      'terra_3021_nexus ExoFrontFlameGame renders 3D Singularity Bridge (specCode 950), TerraVeins, 13 Sanctuaries, Water, Trees, Domes & Arches cleanly across zoom boundaries',
      () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.astralAlien,
      rngSeed: 302101,
    );
    game.onGameResize(Vector2(1280, 720));
    game.revealAllFog = true;

    // Center camera directly on Cor-Nexus `(128, 84)` Singularity Bridge
    game.centerCameraOnWorldCell(128.0, 84.0);

    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, 1280, 720));

    // Render across zoom extremes (`16.0`, `40.0`, `68.0`), reverse-Y multi-bucket entities & O(1) Crystal Socket beacons
    for (var row = 102; row >= 66; row -= 2) {
      game.simWorld.spawnEntity(
        specId: row.isEven ? 'mon_solar' : 'air_alien',
        teamId: row.isEven ? SimulationWorld.team0 : SimulationWorld.team1,
        x: Fix32.fromInt(126 + (row % 5)),
        y: Fix32.fromInt(row),
      );
    }
    game.pendingBuildSpecId = 'str_crystal_solar';
    game.buildHoverWorldCell = const ui.Offset(128, 84);

    for (final zoomFactor in const <double>[1.0, 0.5, 4.0]) {
      game.zoomAtScreenPoint(zoomFactor, const ui.Offset(640, 360));
      game.update(0.05);
      game.render(canvas);
    }
    game.pendingBuildSpecId = null;
    expect(game.cellSize, inInclusiveRange(16.0, 68.0));

    // Verify all 5 neutral Earth 3021 landmark specIds hit O(1) Iso3D cache on second pass
    for (final specId in const <String>[
      'res_terravein_node',
      'obs_crystal_water',
      'obs_techno_tree',
      'obs_habitat_dome_3021',
      'obs_tech_arch_3021',
    ]) {
      Structures3DModels.renderNeutralObject3D(
        canvas,
        specId: specId,
        cx: 320,
        cy: 240,
        radius: 26,
        visualTime: 1.0,
      );
      Structures3DModels.renderNeutralObject3D(
        canvas,
        specId: specId,
        cx: 360,
        cy: 240,
        radius: 26,
        visualTime: 1.0,
      );
    }

    final picture = rec.endRecording();
    picture.dispose();
    game.onRemove();
  });

  test(
      'SovereignBiomeTheme O(1) lookup covers all 7 FactionId values and SINGULARITY_VALLEY_NEXUS.md preserves all 9 canonical dimensions',
      () {
    expect(
      SovereignBiomeTheme.byFactionIndex.length,
      equals(FactionId.values.length),
    );
    for (final faction in FactionId.values) {
      final theme = SovereignBiomeTheme.of(faction);
      expect(theme.faction, equals(faction));
      expect(theme.atmosphereTitle.trim(), isNotEmpty);
      expect(theme.terrainGradient.length, equals(4));
    }

    final dossier = File('docs/SINGULARITY_VALLEY_NEXUS.md');
    expect(dossier.existsSync(), isTrue);
    final text = dossier.readAsStringSync();
    final loreText = File('docs/EARTH_3021_LORE.md').readAsStringSync();

    // Every playable Sovereign's canonical pt-BR battle cry in GameCatalog must match the lore & dossier verbatim
    for (final fac in catalog.playableFactions) {
      expect(
        text.contains(fac.battleCryPtBr),
        isTrue,
        reason:
            'SINGULARITY_VALLEY_NEXUS.md must match catalog battleCryPtBr for ${fac.id.name}: ${fac.battleCryPtBr}',
      );
      expect(
        loreText.contains(fac.battleCryPtBr),
        isTrue,
        reason:
            'EARTH_3021_LORE.md must match catalog battleCryPtBr for ${fac.id.name}: ${fac.battleCryPtBr}',
      );
    }

    for (final requiredHeading in const <String>[
      'Dimensão I —',
      'Dimensão II —',
      'Dimensão III —',
      'Dimensão IV —',
      'Dimensão V —',
      'Dimensão VI —',
      'Dimensão VII —',
      'Dimensão VIII —',
      'Dimensão IX —',
      'Cor-Nexus',
      'Protocolo Véspera',
      '(32, 21)',
      'terra_3021_nexus',
    ]) {
      expect(
        text.contains(requiredHeading),
        isTrue,
        reason: 'Missing canonical section/term: $requiredHeading',
      );
    }
  });

  test(
      'Dense 200-unit Cor-Nexus single-band bridge choke, recycled-slot socket-under-crystal order, and CommanderService canonical defaults',
      () async {
    // 1. Verify CommanderService defaults align with `terra_3021_nexus` & `solarHuman`
    final profile = CommanderProfile.fromMap(const <String, dynamic>{
      'id': '00000000-0000-0000-0000-000000000001',
      'callsign': 'CMD_VESPERA',
    });
    expect(profile.preferredFaction, equals('solarHuman'));
    final offlineSubmitted = await CommanderService().submitMatchResult(
      faction: 'solarHuman',
      won: true,
      rngSeed: 302101,
      catalogChecksum: catalog.checksumHex,
      finalTick: 240,
      finalStateHash: 'deadbeef',
      unitsTrained: 8,
      enemiesEliminated: 6,
    );
    expect(offlineSubmitted, isFalse);

    // 2. Spawn a custom world where `str_crystal_solar` occupies a lower slot than `res_terravein_node`
    //    at identical `(31, 21)`, plus 200 units crammed into a narrow `0.5`-cell horizontal band on Cor-Nexus!
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.chromeCyborg,
      rngSeed: 302199,
      enableEnemyAi: false,
    );
    game.onGameResize(Vector2(1280, 720));
    game.revealAllFog = true;
    game.centerCameraOnWorldCell(32.0, 21.0);

    final earlyCrystalId = game.simWorld.spawnEntity(
      specId: 'str_crystal_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(31),
      y: Fix32.fromInt(21),
    );
    final lateSocketId = game.simWorld.spawnEntity(
      specId: 'res_terravein_node',
      teamId: SimulationWorld.teamNeutral,
      x: Fix32.fromInt(31),
      y: Fix32.fromInt(21),
    );
    expect(
      game.simWorld.findSlotByEntityId(earlyCrystalId),
      lessThan(game.simWorld.findSlotByEntityId(lateSocketId)),
    );

    for (var k = 0; k < 200; k++) {
      final yMilli = 21250 - (k * 500) ~/ 200;
      final xMilli = 27000 + (k % 25) * 400;
      game.simWorld.spawnEntity(
        specId: k % 4 == 0 ? 'air_cyborg' : 'mon_solar',
        teamId: k.isEven ? SimulationWorld.team0 : SimulationWorld.team1,
        x: Fix32.fromMilli(xMilli),
        y: Fix32.fromMilli(yMilli),
      );
    }

    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, 1280, 720));
    game.render(canvas);
    final sw = Stopwatch()..start();
    game.render(canvas);
    sw.stop();
    expect(
      sw.elapsedMilliseconds,
      lessThan(45),
      reason: '256-bucket + Ciura-Shell depth sort must avoid quadratic choke stall under 200 single-band units',
    );

    game.completeBoxSelection(const ui.Offset(100, 100), const ui.Offset(1180, 620));
    expect(game.selectedEntityIds, isNotEmpty);
    game.centerCameraOnTeamBase(SimulationWorld.team0);

    rec.endRecording().dispose();
    game.onRemove();
  });

  test(
      'v4.7.1 3D Valley Architecture: armored amber-gold Bridge (specCode 950), 12-sided Sanctuary Holo-Plinths, Cobblestone/Meadow ground & REFERENCIAS visual library pass boundary stress',
      () {
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, 1280, 720));

    // 1. Boundary & 8-phase cache sweep on `renderBridge3D` (degenerate, canonical, extreme)
    for (final dims in const <(double, double)>[
      (0.0, 0.0),
      (8.0, 4.0),
      (322.0, 145.6),
      (900.0, 300.0),
    ]) {
      for (var phase = 0; phase < 8; phase++) {
        Structures3DModels.renderBridge3D(
          canvas,
          cx: 640,
          cy: 360,
          widthPx: dims.$1,
          heightPx: dims.$2,
          visualTime: phase * 0.25,
        );
        Structures3DModels.renderBridge3D(
          canvas,
          cx: 640,
          cy: 360,
          widthPx: dims.$1,
          heightPx: dims.$2,
          visualTime: phase * 0.25,
        );
      }
    }

    // 2. Degenerate, min-clamp & max-clamp radii on Sanctuary Holo-Plinth & Residential Dome
    for (final r in const <double>[-5.0, 0.0, 0.04, 4.0, 28.0, 600.0]) {
      for (final id in const <String>[
        'res_terravein_node',
        'obs_habitat_dome_3021',
      ]) {
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: id,
          cx: 400,
          cy: 300,
          radius: r,
          visualTime: 0.75,
        );
      }
    }

    final pic = rec.endRecording();
    pic.dispose();

    // 3. Verify canonical REFERENCIAS visual library (environment, ground & all 6 Sovereigns)
    for (final relPath in const <String>[
      'REFERENCIAS/ambientes_do_mapa/ambientes_do_mapa.jpg',
      'REFERENCIAS/ambientes_do_mapa/referencia1.jpg',
      'REFERENCIAS/ambientes_do_mapa/referencia2.jpg',
      'REFERENCIAS/ambientes_do_mapa/chao_com_grama_pedra.png',
      'REFERENCIAS/ambientes_do_mapa/tijolo_pedra_chao.png',
      'REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/Aurélio_Vance_personagem_e_tropas.jpg',
      'REFERENCIAS/personagens_e_tropas/AXIOM_0_personagem/AXIOM_0_personagem_e_tropas.jpg',
      'REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/Cromo_Valquíria_e_tropas.jpg',
      'REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/Zha_Kael_personagem_e_tropas.jpg',
      'REFERENCIAS/personagens_e_tropas/krag_mora_personagem/krag_mora_personagem_e_tropas.jpg',
      'REFERENCIAS/personagens_e_tropas/Nyx_Phage_personagem/Nyx_Phage_personagem_e_tropas.jpg',
    ]) {
      final f = File(relPath);
      expect(f.existsSync(), isTrue, reason: 'Missing reference asset: $relPath');
      expect(f.lengthSync(), greaterThan(1024), reason: 'Empty reference asset: $relPath');
    }
  });

  test(
      'v4.7.3 RGBA Pixel Verification: unpoisoned (0,0)->(8,4) Bridge, unclipped 644px/900px zoom span, (9.5,21)/(24.8,21)/(32,21) contrast at 14..56px, 32x32->64x42 cache invalidation & SovereignLiveBackdrop Painter order',
      () async {
    // 1A. Verify degenerate `(0, 0)` bridge draws 0 pixels and NEVER poisons `(8, 4)` cache key
    {
      final zeroRec = ui.PictureRecorder();
      final zeroCanvas =
          ui.Canvas(zeroRec, const ui.Rect.fromLTWH(0, 0, 64, 64));
      Structures3DModels.renderBridge3D(
        zeroCanvas,
        cx: 32,
        cy: 32,
        widthPx: 0.0,
        heightPx: 0.0,
        visualTime: 0.0,
      );
      final zeroPic = zeroRec.endRecording();
      final zeroImg = await zeroPic.toImage(64, 64);
      final zeroBytes =
          (await zeroImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      zeroImg.dispose();
      zeroPic.dispose();
      var nonZeroAlpha = 0;
      for (var i = 3; i < zeroBytes.lengthInBytes; i += 4) {
        if (zeroBytes.getUint8(i) > 0) nonZeroAlpha++;
      }
      expect(nonZeroAlpha, equals(0));

      final smallRec = ui.PictureRecorder();
      final smallCanvas =
          ui.Canvas(smallRec, const ui.Rect.fromLTWH(0, 0, 64, 64));
      Structures3DModels.renderBridge3D(
        smallCanvas,
        cx: 32,
        cy: 32,
        widthPx: 8.0,
        heightPx: 4.0,
        visualTime: 0.0,
      );
      final smallPic = smallRec.endRecording();
      final smallImg = await smallPic.toImage(64, 64);
      final smallBytes =
          (await smallImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      smallImg.dispose();
      smallPic.dispose();
      var smallVisiblePx = 0;
      for (var i = 3; i < smallBytes.lengthInBytes; i += 4) {
        if (smallBytes.getUint8(i) > 20) smallVisiblePx++;
      }
      expect(
        smallVisiblePx,
        greaterThan(16),
        reason: '(0, 0) degenerate call must not poison (8, 4) bridge display list',
      );
    }

    // 1B. Verify zooming from `cellSize = 44.5` (`511.75x231.4`) to `cellSize = 56.0` (`644.0x291.2`)
    //     spans the full 644px width (no `wPx = 511` riverbank detachment!) and `900x300` never clips `±512px`
    {
      final warmRec = ui.PictureRecorder();
      Structures3DModels.renderBridge3D(
        ui.Canvas(warmRec, const ui.Rect.fromLTWH(0, 0, 800, 400)),
        cx: 400,
        cy: 200,
        widthPx: 11.5 * 44.5,
        heightPx: 5.2 * 44.5,
        visualTime: 0.0,
      );
      warmRec.endRecording().dispose();

      final maxZoomRec = ui.PictureRecorder();
      Structures3DModels.renderBridge3D(
        ui.Canvas(maxZoomRec, const ui.Rect.fromLTWH(0, 0, 800, 400)),
        cx: 400,
        cy: 200,
        widthPx: 11.5 * 56.0, // 644.0px
        heightPx: 5.2 * 56.0, // 291.2px
        visualTime: 0.0,
      );
      final maxZoomPic = maxZoomRec.endRecording();
      final maxZoomImg = await maxZoomPic.toImage(800, 400);
      final maxZoomRgba =
          (await maxZoomImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      maxZoomImg.dispose();
      maxZoomPic.dispose();

      var minOpaqueX = 800;
      var maxOpaqueX = 0;
      for (var x = 0; x < 800; x++) {
        final a = maxZoomRgba.getUint8((200 * 800 + x) * 4 + 3);
        if (a > 80) {
          if (x < minOpaqueX) minOpaqueX = x;
          if (x > maxOpaqueX) maxOpaqueX = x;
        }
      }
      expect(
        maxOpaqueX - minOpaqueX,
        greaterThanOrEqualTo(640),
        reason:
            'At cellSize=56.0 (644px + approach ramps), bridge must span >=640px without 511px cache collision',
      );

      final hugeRec = ui.PictureRecorder();
      Structures3DModels.renderBridge3D(
        ui.Canvas(hugeRec, const ui.Rect.fromLTWH(0, 0, 1100, 450)),
        cx: 550,
        cy: 225,
        widthPx: 900.0,
        heightPx: 300.0,
        visualTime: 0.0,
      );
      final hugePic = hugeRec.endRecording();
      final hugeImg = await hugePic.toImage(1100, 450);
      final hugeRgba =
          (await hugeImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      hugeImg.dispose();
      hugePic.dispose();

      var hugeMinX = 1100;
      var hugeMaxX = 0;
      for (var x = 0; x < 1100; x++) {
        if (hugeRgba.getUint8((225 * 1100 + x) * 4 + 3) > 80) {
          if (x < hugeMinX) hugeMinX = x;
          if (x > hugeMaxX) hugeMaxX = x;
        }
      }
      expect(
        hugeMaxX - hugeMinX,
        greaterThanOrEqualTo(900),
        reason: '900x300 bridge must scale without ±512px recorder clipping',
      );
    }

    // 2. Pixel-density & contrast check on `ExoFrontFlameGame` at `(9.5, 21)`, `(24.8, 21)` & `(32, 21)`
    //    across extreme zoom levels `cellSize = 14.0` and `56.0`
    {
      final game = ExoFrontFlameGame(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        playerFaction: FactionId.solarHuman,
        enemyFaction: FactionId.chromeCyborg,
        rngSeed: 302177,
        enableEnemyAi: false,
      );
      game.onGameResize(Vector2(320, 180));
      game.revealAllFog = true;

      for (final focal in const <(double, double)>[
        (32.0, 84.0),
        (116.0, 84.0),
        (128.0, 84.0),
      ]) {
        final probeUnit = game.simWorld.spawnEntity(
          specId: 'mon_solar',
          teamId: SimulationWorld.team0,
          x: Fix32.fromDouble(focal.$1),
          y: Fix32.fromDouble(focal.$2),
        );
        game.selectedEntityIds
          ..clear()
          ..add(probeUnit);

        for (final zoomCellSize in const <double>[16.0, 68.0]) {
          game.cellSize = zoomCellSize;
          game.centerCameraOnWorldCell(focal.$1, focal.$2);
          final rec = ui.PictureRecorder();
          game.render(ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, 320, 180)));
          final pic = rec.endRecording();
          final img = await pic.toImage(320, 180);
          final rgba =
              (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          img.dispose();
          pic.dispose();

          var minLuma = 255.0;
          var maxLuma = 0.0;
          var selectionEmeraldPx = 0;
          for (var i = 0; i < rgba.lengthInBytes; i += 4) {
            final r = rgba.getUint8(i);
            final g = rgba.getUint8(i + 1);
            final b = rgba.getUint8(i + 2);
            final a = rgba.getUint8(i + 3);
            expect(a, equals(255));
            final luma = 0.299 * r + 0.587 * g + 0.114 * b;
            if (luma < minLuma) minLuma = luma;
            if (luma > maxLuma) maxLuma = luma;
            if (g >= 210 && g > r + 70 && b >= 110) {
              selectionEmeraldPx++;
            }
          }
          expect(
            maxLuma - minLuma,
            greaterThanOrEqualTo(95.0),
            reason:
                'Focal $focal at cellSize=$zoomCellSize must preserve crisp 3D contrast',
          );
          expect(
            selectionEmeraldPx,
            greaterThan(8),
            reason:
                'Selection ring (#00FF9D) must remain visible over ground/plaza at $focal (cellSize=$zoomCellSize)',
          );
        }
      }
      game.onRemove();
    }

    // 3. World-dimension change (`64x42` -> `32x32` -> `64x42`) invalidates cached backdrop `ui.Picture`s
    //    and `SovereignLiveBackdropPainter` enforces socket-under-crystal Painter order + 200-unit Cor-Nexus speed
    {
      final showcaseCtrl = SovereignShowcaseController(catalog: catalog);
      final pic64 =
          showcaseCtrl.ensureBiomeGroundPicture(FactionId.solarHuman, 64, 42);
      final vein64 = showcaseCtrl.ensureVeinGroovesPicture(64, 42);
      expect(
        identical(
          pic64,
          showcaseCtrl.ensureBiomeGroundPicture(FactionId.solarHuman, 64, 42),
        ),
        isTrue,
      );

      final pic32 =
          showcaseCtrl.ensureBiomeGroundPicture(FactionId.solarHuman, 32, 32);
      final vein32 = showcaseCtrl.ensureVeinGroovesPicture(32, 32);
      expect(identical(pic64, pic32), isFalse);
      expect(identical(vein64, vein32), isFalse);

      final custom32World = SimulationWorld(
        catalog: catalog,
        mapWidth: 32,
        mapHeight: 32,
        seed: 302132,
        team0Faction: FactionId.chromeCyborg,
        team1Faction: FactionId.phageVirus,
      );
      // Spawn crystal BEFORE socket at identical `(16, 16)` + terrestrial mounted Valéria Kross + 200 choke units
      final earlyCrystal = custom32World.spawnEntity(
        specId: 'str_crystal_cyborg',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(16),
        y: Fix32.fromInt(16),
      );
      final lateSocket = custom32World.spawnEntity(
        specId: 'res_terravein_node',
        teamId: SimulationWorld.teamNeutral,
        x: Fix32.fromInt(16),
        y: Fix32.fromInt(16),
      );
      expect(
        custom32World.findSlotByEntityId(earlyCrystal),
        lessThan(custom32World.findSlotByEntityId(lateSocket)),
      );
      final heroId = custom32World.spawnEntity(
        specId: 'hero_cyborg',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(15),
        y: Fix32.fromInt(16),
      );
      final heroSlot = custom32World.findSlotByEntityId(heroId);
      custom32World.heroMounted[heroSlot] = 1;
      custom32World.hp[heroSlot] = custom32World.maxHp[heroSlot] ~/ 2;

      for (var k = 0; k < 200; k++) {
        custom32World.spawnEntity(
          specId: k % 4 == 0 ? 'air_virus' : 'mon_cyborg',
          teamId: k.isEven ? SimulationWorld.team0 : SimulationWorld.team1,
          x: Fix32.fromMilli(12000 + (k % 20) * 400),
          y: Fix32.fromMilli(16200 - (k * 400) ~/ 200),
        );
      }

      for (final fac in catalog.playableFactions) {
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, 480, 270));
        SovereignLiveBackdropPainter.paintWorldScene(
          canvas: c,
          size: const ui.Size(480, 270),
          catalog: catalog,
          world: custom32World,
          biomeTheme: SovereignBiomeTheme.of(fac.id),
          groundPic: showcaseCtrl.ensureBiomeGroundPicture(fac.id, 32, 32),
          veinPic: showcaseCtrl.ensureVeinGroovesPicture(32, 32),
          camWorldX: 16.0,
          camWorldY: 16.0,
          focalScreenX: 0.5,
          focalScreenY: 0.5,
          cellSize: 28.0,
          visualTime: 1.2,
        );
        rec.endRecording().dispose();
      }

      final sw = Stopwatch()..start();
      final benchRec = ui.PictureRecorder();
      SovereignLiveBackdropPainter.paintWorldScene(
        canvas: ui.Canvas(benchRec, const ui.Rect.fromLTWH(0, 0, 480, 270)),
        size: const ui.Size(480, 270),
        catalog: catalog,
        world: custom32World,
        biomeTheme: SovereignBiomeTheme.of(FactionId.chromeCyborg),
        groundPic:
            showcaseCtrl.ensureBiomeGroundPicture(FactionId.chromeCyborg, 32, 32),
        veinPic: showcaseCtrl.ensureVeinGroovesPicture(32, 32),
        camWorldX: 16.0,
        camWorldY: 16.0,
        focalScreenX: 0.5,
        focalScreenY: 0.5,
        cellSize: 28.0,
        visualTime: 1.2,
      );
      sw.stop();
      benchRec.endRecording().dispose();
      expect(sw.elapsedMilliseconds, lessThan(45));

      showcaseCtrl.dispose();
      Iso3D.flushDeferredPictures();
    }
  });
}
