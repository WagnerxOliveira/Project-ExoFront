import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _decode(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final frame = await codec.getNextFrame();
  return frame.image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;
  setUpAll(() {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
  });

  test('Catalog v7.1.0 checksum and hydrogen-bomb radii are canonical', () {
    expect(catalog.schemaVersion, equals('7.1.0'));
    expect(catalog.checksumHex, equals('748feb0c'));
    final spec = catalog.byId('ult_solar_vance_helionova');
    expect(spec.splashRadiusMilliCells, equals(26000));
  });

  test('Seismic distanceFactor follows max(0.06, 1/(1+(d/45)^1.60)) and flash attenuation spans 0.95 -> 0.08', () {
    for (final d in <double>[0, 10, 45, 55, 140, 260, 600]) {
      final expected = math.max(0.06, 1.0 / (1.0 + math.pow(d / 45.0, 1.60)));
      expect(MapWideSeismicTremorController.distanceFactor(d), closeTo(expected, 1e-9));
    }
    expect(HelionovaFlashRenderer.computePeakAlpha(0), closeTo(0.95, 1e-9));
    expect(HelionovaFlashRenderer.computePeakAlpha(160), closeTo(0.08, 1e-9));
    expect(HelionovaFlashRenderer.computePeakAlpha(300), closeTo(0.08, 1e-9));
  });

  test('Mushroom frame timeline: 64 non-decreasing frame times covering the audio shock peak (~4.8-4.95s)', () {
    final t = V710HelionovaHBombRenderer.frameTimesSec;
    expect(t.length, equals(64));
    for (var i = 1; i < t.length; i++) {
      expect(t[i], greaterThanOrEqualTo(t[i - 1]));
    }
    expect(V710HelionovaHBombRenderer.frameIndexAt(0.0), equals(0));
    expect(V710HelionovaHBombRenderer.frameIndexAt(1000.0), equals(63));
    final hasPeak = t.any((x) => x >= 4.7 && x <= 5.0);
    expect(hasPeak, isTrue);
  });

  testWidgets(
    'HelionovaExplosion3DVfx renders the monumental 3D mushroom at t=0.4/3.8/5.2/9.0 with no horizontal white band',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        final a = await _decode('assets/atlases/v710/helionova_hbomb_mushroom_a_v710_sheet.png');
        final b = await _decode('assets/atlases/v710/helionova_hbomb_mushroom_b_v710_sheet.png');
        final c = await _decode('assets/atlases/v710/helionova_hbomb_crater_v710_sheet.png');
        final r = V710HelionovaHBombRenderer.instance;
        r.installForTest(sheetA: a, sheetB: b, crater: c);
        expect(r.isMushroomLoaded, isTrue);
        expect(V710HelionovaHBombRenderer.mushroomFrameWidth, greaterThanOrEqualTo(512));

        final world = SimulationWorld(
          catalog: catalog,
          seed: 7101,
          mapWidth: 64,
          mapHeight: 48,
          team0Faction: FactionId.solarHuman,
          team1Faction: FactionId.gaiaMonster,
          enableEnemyAi: false,
        );

        const tileW = 760.0;
        const tileH = 640.0;
        const cell = 14.0;
        const times = <double>[0.4, 3.8, 5.2, 9.0];
        final sheetRec = ui.PictureRecorder();
        final sheetCanvas = Canvas(sheetRec, const Rect.fromLTWH(0, 0, tileW * 2, tileH * 2));
        sheetCanvas.drawRect(
          const Rect.fromLTWH(0, 0, tileW * 2, tileH * 2),
          Paint()..color = const Color(0xFF0B1220),
        );

        for (var i = 0; i < times.length; i++) {
          final t = times[i];
          r.clearDynamicState();
          final vfx = r.spawnDetonation(wx: 27.0, wy: 35.0);
          vfx.elapsedSec = t;
          expect(vfx.active, isTrue);
          expect(vfx.hasTexture, isTrue);
          expect(vfx.textureFrameWidth, greaterThanOrEqualTo(512));
          expect(vfx.worldWidth, greaterThanOrEqualTo(24.0));

          // 1) Render one tile into its own picture so we can scan its pixels.
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, tileW, tileH));
          canvas.drawRect(
            const Rect.fromLTWH(0, 0, tileW, tileH),
            Paint()..color = const Color(0xFF16212F),
          );
          r.renderCraterBack(canvas, px: 27.0 * cell, py: 35.0 * cell, cellSize: cell, elapsedSec: t);
          r.flushFissureFireAtlas(canvas);
          r.renderCraterFront(canvas, px: 27.0 * cell, py: 35.0 * cell, cellSize: cell, elapsedSec: t);
          r.renderHighAltitudeVfx(
            canvas,
            world: world,
            cellSize: cell,
            visibleWorldRectPx: const Rect.fromLTWH(0, 0, tileW, tileH),
            localTeam: 0,
            revealAllFog: true,
          );
          final pic = rec.endRecording();
          final img = await pic.toImage(tileW.toInt(), tileH.toInt());
          final bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          final px = bytes.buffer.asUint8List();

          // Horizontal white band detector: a row where >60% of the pixels are near-white.
          var worstRowFraction = 0.0;
          for (var y = 0; y < tileH.toInt(); y++) {
            var white = 0;
            for (var x = 0; x < tileW.toInt(); x++) {
              final o = (y * tileW.toInt() + x) * 4;
              if (px[o] > 235 && px[o + 1] > 235 && px[o + 2] > 235) white++;
            }
            worstRowFraction = math.max(worstRowFraction, white / tileW);
          }
          expect(worstRowFraction, lessThan(0.60), reason: 't=$t has a horizontal white band');

          // The mushroom / fireball region above ground zero must contain rendered (non-background) pixels.
          var lit = 0;
          for (var y = 40; y < 520; y++) {
            for (var x = 180; x < 580; x++) {
              final o = (y * tileW.toInt() + x) * 4;
              final dr = (px[o] - 0x16).abs() + (px[o + 1] - 0x21).abs() + (px[o + 2] - 0x2F).abs();
              if (dr > 60) lit++;
            }
          }
          if (t >= 3.0) {
            expect(lit, greaterThan(6000), reason: 'mushroom must be visible at t=$t (lit=$lit)');
          } else {
            expect(lit, greaterThan(1500), reason: 'ignition glare must be visible at t=$t (lit=$lit)');
          }

          sheetCanvas.save();
          sheetCanvas.translate((i % 2) * tileW, (i ~/ 2) * tileH);
          sheetCanvas.drawImage(img, Offset.zero, Paint());
          sheetCanvas.restore();
        }

        final sheet = await sheetRec.endRecording().toImage((tileW * 2).toInt(), (tileH * 2).toInt());
        final png = (await sheet.toByteData(format: ui.ImageByteFormat.png))!;
        final out = File('build/v710_hbomb_render_audit.png');
        out.parent.createSync(recursive: true);
        out.writeAsBytesSync(Uint8List.view(png.buffer));
        expect(out.lengthSync(), greaterThan(20000));
      });
    },
  );

  testWidgets('Pool is Zero-GC: 8 simultaneous detonations never grow the pool and expire after the audio envelope', (tester) async {
    final r = V710HelionovaHBombRenderer.instance;
    r.clearDynamicState();
    final poolLen = r.vfxPool.length;
    for (var i = 0; i < poolLen + 5; i++) {
      r.spawnDetonation(wx: 10.0 + i, wy: 10.0);
    }
    expect(r.vfxPool.length, equals(poolLen));
    expect(r.vfxPool.where((v) => v.active).length, equals(poolLen));
    for (var k = 0; k < 400; k++) {
      r.update(0.1);
    }
    expect(r.vfxPool.where((v) => v.active).length, equals(0));
  });
}
