import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders REAL in-engine HD 2.5D captures of the Continental 256×168 Valley (`ExoFrontFlameGame`)
/// into `docs/assets/valley_objects/` so the docs show the true isometric volumetric map + HD sprites.
/// Regenerate anytime with `REGENERATE_DOCS_ATLAS=true`.
void main() {
  late GameCatalog catalog;

  setUpAll(() async {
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

  Future<void> capture({
    required String relPath,
    required double width,
    required double height,
    required double cellSize,
    required double focusX,
    required double focusY,
  }) async {
    final out = File(relPath);
    final force = Platform.environment['REGENERATE_DOCS_ATLAS'] == 'true';
    if (!force && out.existsSync() && out.lengthSync() > 4096) return;

    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.astralAlien,
      rngSeed: 302101,
      enableEnemyAi: false,
    );
    game.onGameResize(Vector2(width, height));
    game.revealAllFog = true;

    // Plug 3 crystals per side on canonical 256×168 sockets and mass HD forces on Cor-Nexus (128, 84)
    for (final s in const <(int, int)>[(96, 62), (96, 106), (112, 36)]) {
      game.simWorld.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(s.$1),
        y: Fix32.fromInt(s.$2),
      );
    }
    for (final s in const <(int, int)>[(160, 62), (160, 106), (144, 132)]) {
      game.simWorld.spawnEntity(
        specId: 'str_crystal_alien',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(s.$1),
        y: Fix32.fromInt(s.$2),
      );
    }
    // Sovereign Heroes & combined ground/air strike forces meeting across Cor-Nexus Bridge (128, 84)
    final pHero = game.simWorld.spawnEntity(
      specId: 'hero_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(122),
      y: Fix32.fromInt(84),
    );
    final pSlot = game.simWorld.findSlotByEntityId(pHero);
    game.simWorld.heroMounted[pSlot] = 1;
    game.simWorld.heroUltimateEquipped[pSlot] = 1;

    final eHero = game.simWorld.spawnEntity(
      specId: 'hero_alien',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(134),
      y: Fix32.fromInt(84),
    );
    final eSlot = game.simWorld.findSlotByEntityId(eHero);
    game.simWorld.heroMounted[eSlot] = 1;
    game.simWorld.heroUltimateEquipped[eSlot] = 1;

    for (var k = 0; k < 4; k++) {
      game.simWorld.spawnEntity(
        specId: k.isEven ? 'mac_solar' : 'mon_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(118 + (k % 2) * 3),
        y: Fix32.fromInt(81 + (k ~/ 2) * 5),
      );
      game.simWorld.spawnEntity(
        specId: k.isEven ? 'mac_alien' : 'mon_alien',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(136 + (k % 2) * 3),
        y: Fix32.fromInt(81 + (k ~/ 2) * 5),
      );
    }
    game.groundCraters.recordImpact(
      kind: GroundScarKind.ballisticCrater,
      wx: 124.5,
      wy: 89.5,
      radius: 1.8,
    );
    game.groundCraters.recordImpact(
      kind: GroundScarKind.quantumVeinCrater,
      wx: 132.0,
      wy: 78.0,
      radius: 2.0,
      faction: FactionId.astralAlien,
    );

    game.cellSize = cellSize;
    game.centerCameraOnWorldCell(focusX, focusY);
    for (var i = 0; i < 4; i++) {
      game.update(0.05);
    }

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, width, height));
    game.render(canvas);
    Iso3D.flushDeferredPictures();
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    game.onRemove();
    expect(data, isNotNull);
    out.parent.createSync(recursive: true);
    out.writeAsBytesSync(data!.buffer.asUint8List(), flush: true);
  }

  test('real in-engine HD 2.5D captures of the 256x168 Valley exist and are valid PNGs',
      () async {
    await capture(
      relPath: 'docs/assets/valley_objects/terra_3021_nexus_ingame_full.png',
      width: 1920,
      height: 1260,
      cellSize: 7.5,
      focusX: 128.0,
      focusY: 84.0,
    );
    await capture(
      relPath: 'docs/assets/valley_objects/terra_3021_nexus_ingame_bridge.png',
      width: 1600,
      height: 900,
      cellSize: 44.0,
      focusX: 128.0,
      focusY: 84.0,
    );
    for (final p in const <String>[
      'docs/assets/valley_objects/terra_3021_nexus_ingame_full.png',
      'docs/assets/valley_objects/terra_3021_nexus_ingame_bridge.png',
    ]) {
      final bytes = File(p).readAsBytesSync();
      expect(bytes.length, greaterThan(50000), reason: p);
      expect(bytes.sublist(0, 8), equals(const [137, 80, 78, 71, 13, 10, 26, 10]));
    }
  });
}
