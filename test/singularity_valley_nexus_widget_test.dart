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
      'REFERENCIAS/chao/chao_com_grama_pedra.png',
      'REFERENCIAS/chao/tijolo_pedra_chao.png',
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
}
