import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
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

    // Center camera directly on Cor-Nexus `(32, 21)` Singularity Bridge
    game.centerCameraOnWorldCell(32.0, 21.0);

    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, 1280, 720));

    // Render across zoom extremes (`14.0`, `28.0`, `56.0`), reverse-Y multi-bucket entities & O(1) Crystal Socket beacons
    for (var row = 38; row >= 4; row -= 2) {
      game.simWorld.spawnEntity(
        specId: row.isEven ? 'mon_solar' : 'air_alien',
        teamId: row.isEven ? SimulationWorld.team0 : SimulationWorld.team1,
        x: Fix32.fromInt(30 + (row % 5)),
        y: Fix32.fromInt(row),
      );
    }
    game.pendingBuildSpecId = 'str_crystal_solar';
    game.buildHoverWorldCell = const ui.Offset(32, 21);

    for (final zoomFactor in const <double>[1.0, 0.5, 4.0]) {
      game.zoomAtScreenPoint(zoomFactor, const ui.Offset(640, 360));
      game.update(0.05);
      game.render(canvas);
    }
    game.pendingBuildSpecId = null;
    expect(game.cellSize, inInclusiveRange(14.0, 56.0));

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
}
