import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders REAL in-engine 3D captures of the Valley (`ExoFrontFlameGame`) into
/// `docs/assets/valley_objects/` so the docs show the true isometric volumetric map,
/// not only schematic plates. Regenerate with `REGENERATE_DOCS_ATLAS=true`.
void main() {
  late GameCatalog catalog;

  setUpAll(() {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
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

    // Plug 3 crystals per side on the canonical sockets and mass forces on the bridge.
    for (final s in const <(int, int)>[(16, 9), (16, 33), (27, 19)]) {
      game.simWorld.spawnEntity(
        specId: 'str_crystal_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(s.$1),
        y: Fix32.fromInt(s.$2),
      );
    }
    for (final s in const <(int, int)>[(48, 9), (48, 33), (37, 23)]) {
      game.simWorld.spawnEntity(
        specId: 'str_crystal_alien',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(s.$1),
        y: Fix32.fromInt(s.$2),
      );
    }
    for (var k = 0; k < 6; k++) {
      game.simWorld.spawnEntity(
        specId: 'mon_solar',
        teamId: SimulationWorld.team0,
        x: Fix32.fromInt(28 + k % 3),
        y: Fix32.fromInt(20 + k ~/ 3),
      );
      game.simWorld.spawnEntity(
        specId: 'mon_alien',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(35 + k % 3),
        y: Fix32.fromInt(20 + k ~/ 3),
      );
    }
    game.groundCraters.recordImpact(
      kind: GroundScarKind.ballisticCrater,
      wx: 30.5,
      wy: 24.5,
      radius: 1.6,
    );
    game.groundCraters.recordImpact(
      kind: GroundScarKind.quantumVeinCrater,
      wx: 34.0,
      wy: 18.0,
      radius: 1.9,
      faction: FactionId.astralAlien,
    );

    game.cellSize = cellSize;
    game.centerCameraOnWorldCell(focusX, focusY);
    for (var i = 0; i < 6; i++) {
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

  test('real in-engine 3D captures of the Valley exist and are valid PNGs',
      () async {
    await capture(
      relPath: 'docs/assets/valley_objects/terra_3021_nexus_ingame_full.png',
      width: 1920,
      height: 1260,
      cellSize: 30.0,
      focusX: 32.0,
      focusY: 21.0,
    );
    await capture(
      relPath: 'docs/assets/valley_objects/terra_3021_nexus_ingame_bridge.png',
      width: 1600,
      height: 900,
      cellSize: 60.0,
      focusX: 32.0,
      focusY: 21.0,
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
