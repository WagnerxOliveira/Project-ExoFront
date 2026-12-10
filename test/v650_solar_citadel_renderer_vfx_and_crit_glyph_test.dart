import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;

  setUpAll(() {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
  });

  test('v6.5.0 bas_solar manifest, RGBA sheet (6 frames), sub-pixel anchors, DSP SFX & docs plate are valid', () async {
    final manifestFile = File('assets/atlases/v650/bas_solar_lumina_v650_manifest.json');
    final sheetFile = File('assets/atlases/v650/bas_solar_lumina_v650_sheet.png');
    final plateFile = File('docs/assets/v650_bas_solar_lumina_production_sheet.png');
    final sfxArc = File('assets/audio/sfx/bas_solar_voltaic_arc.mp3');
    final sfxCrit = File('assets/audio/sfx/bas_solar_voltaic_crit.mp3');

    expect(manifestFile.existsSync(), isTrue);
    expect(sheetFile.existsSync(), isTrue);
    expect(plateFile.existsSync(), isTrue);
    expect(sfxArc.existsSync(), isTrue);
    expect(sfxCrit.existsSync(), isTrue);
    expect(sfxArc.lengthSync(), greaterThan(1000));
    expect(sfxCrit.lengthSync(), greaterThan(1000));

    final map = jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
    expect(map['schemaVersion'], equals('6.5.0'));
    expect(map['specId'], equals('bas_solar'));
    expect(map['sheetWidth'], equals(1536));
    expect(map['sheetHeight'], equals(1024));
    expect(map['collisionRadiusMilliCells'], equals(1750));
    expect(map['attackRangeMilliCells'], equals(11500));

    final entries = map['entries'] as Map<String, dynamic>;
    for (final key in const <String>[
      'bas_solar_intact',
      'bas_solar_overload',
      'bas_solar_damaged',
      'bas_solar_critical',
      'bas_solar_ruin',
      'bas_solar_icon',
    ]) {
      final e = entries[key] as Map<String, dynamic>?;
      expect(e, isNotNull, reason: 'Missing frame $key');
      expect((e!['nonZeroPixels'] as num).toInt(), greaterThan(15000));

      void expectUvInUnitSquare(List<dynamic> uv, String label) {
        final u = (uv[0] as num).toDouble();
        final v = (uv[1] as num).toDouble();
        expect(u, inInclusiveRange(0.0, 1.0), reason: '$key.$label u out of range');
        expect(v, inInclusiveRange(0.0, 1.0), reason: '$key.$label v out of range');
      }

      expectUvInUnitSquare(e['groundAnchor'] as List<dynamic>, 'groundAnchor');
      expectUvInUnitSquare(e['spireBase'] as List<dynamic>, 'spireBase');
      expectUvInUnitSquare(e['spireTip'] as List<dynamic>, 'spireTip');
      final pylons = e['pylonList'] as List<dynamic>;
      final portals = e['portalList'] as List<dynamic>;
      expect(pylons.length, equals(4));
      expect(portals.length, equals(4));
      for (var i = 0; i < 4; i++) {
        expectUvInUnitSquare(pylons[i] as List<dynamic>, 'pylon[$i]');
        expectUvInUnitSquare(portals[i] as List<dynamic>, 'portal[$i]');
      }
    }

    // Verify clean transparent corner pixel alpha in decoded PNG
    final codec = await ui.instantiateImageCodec(sheetFile.readAsBytesSync());
    final frame = await codec.getNextFrame();
    codec.dispose();
    expect(frame.image.width, equals(1536));
    expect(frame.image.height, equals(1024));
    final rgba = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    expect(rgba, isNotNull);
    expect(rgba!.getUint8(3), equals(0), reason: 'Top-left corner alpha must be transparent');
    frame.image.dispose();
  });

  test('V650SolarCitadelRenderer intercepts ONLY bas_solar, renders all states, and preserves V640 fallback contract', () async {
    final v650 = V650SolarCitadelRenderer.instance;
    await v650.ensureLoaded();
    expect(v650.isLoaded, isTrue);
    expect(v650.hasStructure('bas_solar'), isTrue);
    for (final other in const <String>[
      'bas_axiom',
      'bas_cyborg',
      'bas_alien',
      'bas_gaia',
      'bas_virus',
      'wep_solar',
      'str_crystal_solar',
    ]) {
      expect(v650.hasStructure(other), isFalse);
    }
    expect(V640BlenderWorldRenderer.instance.hasStructure('bas_solar'), isTrue);

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 512, 512));
    for (final hp in const <double>[1.0, 0.55, 0.22]) {
      expect(
        v650.renderCitadel(
          canvas,
          cx: 256,
          cy: 300,
          radius: 56,
          visualTime: 1.25,
          hpRatio: hp,
          isProducing: true,
          seedSlot: 0,
          previewOverload: hp > 0.7 ? 0.8 : 0.0,
        ),
        isTrue,
      );
    }
    expect(
      v650.renderCitadel(
        canvas,
        cx: 256,
        cy: 300,
        radius: 56,
        visualTime: 0.6,
        hpRatio: 1.0,
        isProducing: false,
        seedSlot: 0,
        underConstruction: true,
        constructionProgress: 0.55,
      ),
      isTrue,
    );
    expect(
      v650.renderCitadel(
        canvas,
        cx: 256,
        cy: 300,
        radius: 56,
        visualTime: 0.0,
        hpRatio: 0.0,
        isProducing: false,
        seedSlot: 0,
        forceRuin: true,
      ),
      isTrue,
    );
    expect(v650.drawIcon(canvas, bounds: const Rect.fromLTWH(0, 0, 64, 64)), isTrue);
    rec.endRecording().dispose();
  });

  test('FloatingDamageNumberRingBuffer supports 18-glyph CRIT alphabet and stacked -135/-145 CRIT rendering within 256 cap', () {
    expect(FloatingDamageNumberRingBuffer.glyphColumnCount, equals(18));
    expect(FloatingDamageNumberRingBuffer.glyphAlphabet, equals('0123456789-+!KCRIT'));

    final w = SimulationWorld(
      catalog: catalog,
      mapWidth: 64,
      mapHeight: 64,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.gaiaMonster,
      enableEnemyAi: false,
    );
    final buf = FloatingDamageNumberRingBuffer();
    buf.spawnDamage(
      wx: 20,
      wy: 20,
      damage: 120,
      color: const Color(0xFF7CF3FF),
      critical: false,
      showCritTag: false,
      allowCoalesce: false,
    );
    buf.spawnDamage(
      wx: 22,
      wy: 20,
      damage: 135,
      color: const Color(0xFFFACC15),
      critical: true,
      showCritTag: true,
      allowCoalesce: false,
    );
    buf.spawnDamage(
      wx: 24,
      wy: 20,
      damage: 145,
      color: const Color(0xFFFACC15),
      critical: true,
      showCritTag: true,
      allowCoalesce: false,
    );
    expect(buf.activeCount, equals(3));
    expect(buf.showCritLabel[0], equals(0));
    expect(buf.showCritLabel[1], equals(1));
    expect(buf.showCritLabel[2], equals(1));

    final rec = ui.PictureRecorder();
    buf.render(
      Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720)),
      cellSize: 32,
      world: w,
      visibleWorldRect: const Rect.fromLTWH(0, 0, 1280, 720),
    );
    rec.endRecording().dispose();

    for (var i = 0; i < 280; i++) {
      buf.spawnDamage(wx: 10, wy: 10, damage: 145, critical: true, showCritTag: true, allowCoalesce: false);
    }
    expect(buf.activeCount, equals(FloatingDamageNumberRingBuffer.capacity));
    buf.dispose();
  });

  test('Live bas_solar 4-sphere volley emits 4 arcs, non-duplicated popups, combat ring fade, coalesced audio & enemy LMB range 11.5', () async {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.gaiaMonster,
      enableEnemyAi: false,
    );
    await game.onLoad();
    game.onGameResize(Vector2(1280, 720));
    game.revealAllFog = true;

    final baseId = game.simWorld.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(64),
      y: Fix32.fromInt(48),
    );
    final baseSlot = game.simWorld.findSlotByEntityId(baseId);
    game.simWorld.stepTick(); // Prime initial Fog of War around bas_solar

    // 4 enemies around bas_solar: 1 light outer (120), 1 light inner (135 CRIT), 1 mech outer (135 CRIT), 1 mech inner (145 CRIT)
    final ids = <int>[
      game.simWorld.spawnEntity(specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromDouble(73.5), y: Fix32.fromInt(48)),
      game.simWorld.spawnEntity(specId: 'inf_gaia', teamId: SimulationWorld.team1, x: Fix32.fromDouble(58.5), y: Fix32.fromInt(48)),
      game.simWorld.spawnEntity(specId: 'mac_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromDouble(38.5)),
      game.simWorld.spawnEntity(specId: 'mac_gaia', teamId: SimulationWorld.team1, x: Fix32.fromInt(64), y: Fix32.fromDouble(53.5)),
    ];
    for (final eid in ids) {
      final s = game.simWorld.findSlotByEntityId(eid);
      game.simWorld.shield[s] = 0;
      game.simWorld.hp[s] = 1000;
      game.simWorld.maxHp[s] = 1000;
    }

    // Prime baseline snapshot on tick delta buffer
    final beforeAudio = game.audio.solarCitadelVoltaicTriggerCount;
    game.floatingDamage.clear();
    game.update(0.055); // Steps exactly 1 fixed tick (20Hz = 0.05s)

    final v650 = V650SolarCitadelRenderer.instance;
    expect(v650.activeArcCount, equals(4));
    expect(v650.activeImpactParticleCount, greaterThan(0));
    // Exactly 4 popups (120, 135, 135, 145) — ZERO duplicate delta popups!
    expect(game.floatingDamage.activeCount, equals(4));
    expect(game.audio.solarCitadelVoltaicTriggerCount, equals(beforeAudio + 1));

    // Active combat range ring fades in then cleanly expires after 1.8s
    v650.update(0.14);
    expect(v650.combatRingAlphaForSlot(baseSlot, baseId), greaterThan(0.5));

    game.centerCameraOnWorldCell(64, 48);
    final rec = ui.PictureRecorder();
    game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720)));
    rec.endRecording().dispose();

    v650.update(2.0);
    expect(v650.combatRingAlphaForSlot(baseSlot, baseId), equals(0.0));

    // Enemy bas_solar read-only LMB inspection exposes 11.5-cell range ring
    final enemyGame = ExoFrontFlameGame(
      catalog: catalog,
      mapId: 'terra_3021_nexus',
      playerFaction: FactionId.gaiaMonster,
      enemyFaction: FactionId.solarHuman,
      enableEnemyAi: false,
    );
    await enemyGame.onLoad();
    enemyGame.onGameResize(Vector2(1280, 720));
    enemyGame.revealAllFog = true;
    final foeBaseId = enemyGame.simWorld.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team1,
      x: Fix32.fromInt(240),
      y: Fix32.fromInt(168),
    );
    enemyGame.centerCameraOnWorldCell(240, 168);
    final screenPt = enemyGame.worldCellToScreen(240, 168);
    enemyGame.handleTapSelectionOrCommand(screenPt, mode: TacticalTouchMode.select);
    expect(enemyGame.inspectedEnemyEntityId, equals(foeBaseId));
    expect(enemyGame.selectedEntityIds, isEmpty);
    expect(enemyGame.hudNotifier.value.inspectedEnemyRangeCells, closeTo(11.5, 0.05));

    game.onRemove();
    enemyGame.onRemove();
  });
}
