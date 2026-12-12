import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/ui/widgets/model_3d_preview_widget.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _renderV670HeroPatch({
  required GameObjectSpec spec,
  required double yaw,
  double visualTime = 0.0,
  double stridePhase = 0.0,
  double locomotionBlend = 0.0,
  bool isFiring = false,
  double recoilProgress = 0.0,
  bool isConstructing = false,
  double constructPhase = 0.0,
  double castProgress = 0.0,
  int size = 160,
}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(
    rec,
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
  );
  final ok = V670HeroSolarRenderer.instance.renderHeroSolar(
    canvas,
    spec: spec,
    cx: size * 0.50,
    cy: size * 0.80,
    radius: 22.0,
    yaw: yaw,
    primary: AppConfig.factionPrimaryColor(spec.faction),
    accent: AppConfig.factionAccentColor(spec.faction),
    visualTime: visualTime,
    stridePhase: stridePhase,
    locomotionBlend: locomotionBlend,
    isFiring: isFiring,
    recoilProgress: recoilProgress,
    isConstructing: isConstructing,
    constructPhase: constructPhase,
    castProgress: castProgress,
    abilityReady: true,
    drawGroundShadow: true,
  );
  expect(ok, isTrue, reason: 'V670HeroSolarRenderer must render ${spec.id}');
  final pic = rec.endRecording();
  final img = await pic.toImage(size, size);
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  pic.dispose();
  img.dispose();
  return bd!.buffer.asUint8List();
}

int _countOpaquePixels(Uint8List rgba) {
  var count = 0;
  for (var i = 3; i < rgba.length; i += 4) {
    if (rgba[i] > 20) count++;
  }
  return count;
}

int _countDiffPixels(Uint8List a, Uint8List b) {
  var diff = 0;
  for (var i = 0; i < a.length; i += 4) {
    final dr = (a[i] - b[i]).abs();
    final dg = (a[i + 1] - b[i + 1]).abs();
    final db = (a[i + 2] - b[i + 2]).abs();
    final da = (a[i + 3] - b[i + 3]).abs();
    if (dr + dg + db + da > 26) diff++;
  }
  return diff;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;
  late Map<String, dynamic> manifestJson;

  setUpAll(() async {
    final raw = await File('assets/data/game_objects.json').readAsString();
    catalog = GameCatalog.fromJsonString(raw);
    manifestJson = jsonDecode(
      await File(V670HeroSolarRenderer.manifestAssetPath).readAsString(),
    ) as Map<String, dynamic>;

    await Future.wait<void>(<Future<void>>[
      V670HeroSolarRenderer.instance.preloadWithCustomLoader(
        readText: (path) => File(path).readAsString(),
        readBytes: (path) => File(path).readAsBytes(),
        forceReload: true,
      ),
      SovereignHeroBlenderRenderer.instance.preloadWithCustomLoader(
        readText: (path) => File(path).readAsString(),
        readBytes: (path) => File(path).readAsBytes(),
        forceReload: true,
      ),
    ]);
  });

  test('v6.7.0+45: catalog 6.8.0|748feb0c|149 & hero_solar stats remain untouched', () {
    expect(catalog.checksumHex, equals('748feb0c'));
    expect(catalog.schemaVersion, equals('7.1.0'));
    final hero = catalog.byId('hero_solar');
    expect(hero.maxHp, equals(3500));
    expect(hero.maxShield, equals(1450));
    expect(hero.armor, equals(6));
    expect(hero.collisionRadiusMilliCells, equals(720));
    expect(hero.moveSpeedMilliCellsPerSec, equals(3500));
  });

  test('v6.7.0+45: dual 2560x2048 GPU-safe sheets, 160 sockets & 54+13=67 bone rigAudit', () {
    final v670 = V670HeroSolarRenderer.instance;
    expect(v670.isLoaded, isTrue);

    final locoImg = v670.locoImage!;
    final actionImg = v670.actionImage!;
    expect(locoImg.width, equals(2560));
    expect(locoImg.height, equals(2048));
    expect(actionImg.width, equals(2560));
    expect(actionImg.height, equals(2048));
    expect(locoImg.width, lessThanOrEqualTo(4096));
    expect(actionImg.width, lessThanOrEqualTo(4096));

    final handSockets = manifestJson['handSockets'] as Map<String, dynamic>;
    final crownSockets = manifestJson['crownSockets'] as Map<String, dynamic>;
    final coreSockets = manifestJson['coreSockets'] as Map<String, dynamic>;
    final capeTailSockets = manifestJson['capeTailSockets'] as Map<String, dynamic>;
    expect(handSockets.length, equals(160));
    expect(crownSockets.length, equals(160));
    expect(coreSockets.length, equals(160));
    expect(capeTailSockets.length, equals(160));

    final audit = v670.rigAudit;
    expect(audit['deformBoneCount'], equals(54));
    expect(audit['controlBoneCount'], equals(13));
    expect(audit['totalBoneCount'], equals(67));
    expect((audit['quadRatio'] as num).toDouble(), greaterThanOrEqualTo(0.92));
    expect((audit['crownClearanceMeters'] as num).toDouble(), greaterThanOrEqualTo(0.18));
    expect((audit['pelvisHoverBaseMeters'] as num).toDouble(), equals(0.18));
    expect((audit['maxCapePenetrationMeters'] as num).toDouble(), equals(0.0));
    expect((audit['minBorderMarginRatio'] as num).toDouble(), greaterThanOrEqualTo(0.03));
  });

  test('v6.7.0+45: 160 tiles have zero border clipping, Row 2 crown air gap & Row 6 translucent cyan+gold cape', () async {
    final v670 = V670HeroSolarRenderer.instance;
    final locoImg = v670.locoImage!;
    final actionImg = v670.actionImage!;
    final locoBd = await locoImg.toByteData(format: ui.ImageByteFormat.rawRgba);
    final actionBd = await actionImg.toByteData(format: ui.ImageByteFormat.rawRgba);
    final locoPx = locoBd!.buffer.asUint8List();
    final actionPx = actionBd!.buffer.asUint8List();

    const sheetW = 2560;
    const tile = 256;

    double checkAtlasMargins(Uint8List px, String label) {
      var minMarginPx = tile;
      for (var row = 0; row < 8; row++) {
        for (var col = 0; col < 10; col++) {
          var minX = tile;
          var maxX = -1;
          var minY = tile;
          var maxY = -1;
          final ox = col * tile;
          final oy = row * tile;
          for (var y = 0; y < tile; y++) {
            final rowStart = ((oy + y) * sheetW + ox) * 4;
            for (var x = 0; x < tile; x++) {
              if (px[rowStart + x * 4 + 3] > 14) {
                if (x < minX) minX = x;
                if (x > maxX) maxX = x;
                if (y < minY) minY = y;
                if (y > maxY) maxY = y;
              }
            }
          }
          expect(maxX, greaterThan(minX), reason: '$label r$row c$col must not be empty');
          final margin = math.min(
            math.min(minX, tile - 1 - maxX),
            math.min(minY, tile - 1 - maxY),
          );
          if (margin < minMarginPx) minMarginPx = margin;
        }
      }
      return minMarginPx / tile;
    }

    expect(checkAtlasMargins(locoPx, 'loco'), greaterThanOrEqualTo(0.03));
    expect(checkAtlasMargins(actionPx, 'action'), greaterThanOrEqualTo(0.03));

    // Row 2 Col 0 (South Front Idle 0): transparent crown gap in center band (x in 43%..57%)
    const r2Ox = 0;
    const r2Oy = 2 * tile;
    final xStart = (tile * 0.43).round();
    final xEnd = (tile * 0.57).round();
    var minAlphaRow = -1;
    var maxAlphaRow = -1;
    final rowOccupied = List<bool>.filled(tile, false);
    for (var y = 0; y < tile; y++) {
      final rowStart = ((r2Oy + y) * sheetW + r2Ox) * 4;
      var anyOpaqueInBand = false;
      for (var x = xStart; x <= xEnd; x++) {
        if (locoPx[rowStart + x * 4 + 3] > 28) {
          anyOpaqueInBand = true;
          break;
        }
      }
      rowOccupied[y] = anyOpaqueInBand;
      if (anyOpaqueInBand) {
        if (minAlphaRow < 0) minAlphaRow = y;
        maxAlphaRow = y;
      }
    }
    expect(minAlphaRow, greaterThanOrEqualTo(0));
    var curGap = 0;
    var maxAirGap = 0;
    for (var y = minAlphaRow; y <= (minAlphaRow + (maxAlphaRow - minAlphaRow) * 0.45).round(); y++) {
      if (!rowOccupied[y]) {
        curGap++;
        if (curGap > maxAirGap) maxAirGap = curGap;
      } else {
        curGap = 0;
      }
    }
    expect(maxAirGap, greaterThanOrEqualTo(3), reason: 'Floating crown must maintain clear air gap above skull');

    // Row 6 Col 0 (North Rear Idle 0): translucent cyan cape + gold trim hem
    const r6Oy = 6 * tile;
    var translucentCyan = 0;
    var goldHem = 0;
    for (var y = 0; y < tile; y++) {
      final rowStart = ((r6Oy + y) * sheetW) * 4;
      for (var x = 0; x < tile; x++) {
        final i = rowStart + x * 4;
        final r = locoPx[i];
        final g = locoPx[i + 1];
        final b = locoPx[i + 2];
        final a = locoPx[i + 3];
        if (a >= 65 && a <= 215 && b >= g * 0.85 && b > r + 15) {
          translucentCyan++;
        } else if (a >= 180 && r > 155 && g > 120 && b < r - 35) {
          goldHem++;
        }
      }
    }
    expect(translucentCyan, greaterThan(1500), reason: 'Rear single-piece cape must render translucent cyan');
    expect(goldHem, greaterThan(500), reason: 'Rear cape must exhibit radiant golden trim hem');
  });

  test('v6.7.0+45: RGBA differentiation across directions, Hover Idle/Glide, Attack, Build & [Q] Cast', () async {
    final hero = catalog.byId('hero_solar');
    final v670 = V670HeroSolarRenderer.instance;
    v670.clearDynamicState();

    // Directions S, SE, E, NW, N
    final imgS = await _renderV670HeroPatch(spec: hero, yaw: math.pi * 0.5);
    final imgSE = await _renderV670HeroPatch(spec: hero, yaw: math.pi * 0.25);
    final imgE = await _renderV670HeroPatch(spec: hero, yaw: 0.0);
    final imgNW = await _renderV670HeroPatch(spec: hero, yaw: math.pi * 1.25);
    final imgN = await _renderV670HeroPatch(spec: hero, yaw: math.pi * 1.5);

    expect(_countOpaquePixels(imgS), greaterThan(700));
    expect(_countDiffPixels(imgS, imgSE), greaterThan(260));
    expect(_countDiffPixels(imgS, imgE), greaterThan(260));
    expect(_countDiffPixels(imgE, imgNW), greaterThan(260));
    expect(_countDiffPixels(imgNW, imgN), greaterThan(260));

    // Hover Idle 0 vs Hover Idle 2
    final idle0 = await _renderV670HeroPatch(spec: hero, yaw: math.pi * 0.5, visualTime: 0.0);
    final idle2 = await _renderV670HeroPatch(spec: hero, yaw: math.pi * 0.5, visualTime: 0.62);
    expect(_countDiffPixels(idle0, idle2), greaterThan(90));

    // Idle vs Hover Glide
    final glideE = await _renderV670HeroPatch(
      spec: hero,
      yaw: 0.0,
      stridePhase: 0.4,
      locomotionBlend: 1.0,
    );
    expect(_countDiffPixels(imgE, glideE), greaterThan(260));

    // Primary Attack
    final atkS = await _renderV670HeroPatch(
      spec: hero,
      yaw: math.pi * 0.5,
      isFiring: true,
      recoilProgress: 0.15,
    );
    expect(_countDiffPixels(imgS, atkS), greaterThan(260));

    // Dual-Arm Build + 3D Hand socket displacement
    final buildA = await _renderV670HeroPatch(
      spec: hero,
      yaw: math.pi * 0.25,
      isConstructing: true,
      constructPhase: 0.2,
    );
    expect(SovereignHeroBlenderRenderer.lastHandScreenCoordsValid, isTrue);
    final handLA = Offset(
      SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
      SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
    );
    final handRA = Offset(
      SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
      SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
    );
    final buildB = await _renderV670HeroPatch(
      spec: hero,
      yaw: math.pi * 0.25,
      isConstructing: true,
      constructPhase: math.pi + 0.2,
    );
    final handLB = Offset(
      SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
      SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
    );
    final handRB = Offset(
      SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
      SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
    );
    expect(_countDiffPixels(buildA, buildB), greaterThan(180));
    expect((handLA - handLB).distance + (handRA - handRB).distance, greaterThan(3.0));

    // [Q] Cast Anticipation vs Apex
    final castEarly = await _renderV670HeroPatch(
      spec: hero,
      yaw: math.pi * 0.5,
      castProgress: 0.12,
    );
    final castApex = await _renderV670HeroPatch(
      spec: hero,
      yaw: math.pi * 0.5,
      castProgress: 0.62,
    );
    expect(_countDiffPixels(castEarly, castApex), greaterThan(260));

    // Advance Zero-GC ember buffer and clean up cleanly
    v670.update(0.05);
    v670.clearDynamicState();
    expect(v670.activeEmberCount, equals(0));
  });

  test('v6.7.0+45: strict isolation preserves other 5 Sovereign Heroes on SovereignHeroBlenderRenderer', () async {
    expect(V670HeroSolarRenderer.specId, equals('hero_solar'));
    final otherIds = SovereignHeroBlenderRenderer.allHeroIds
        .where((id) => id != 'hero_solar')
        .toList();
    expect(otherIds.length, equals(5));

    for (final otherId in otherIds) {
      final spec = catalog.byId(otherId);
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 128, 128));
      final handledByV670 = V670HeroSolarRenderer.instance.renderHeroSolar(
        canvas,
        spec: spec,
        cx: 64,
        cy: 98,
        radius: 20,
        yaw: math.pi * 0.5,
        primary: AppConfig.factionPrimaryColor(spec.faction),
        accent: AppConfig.factionAccentColor(spec.faction),
        visualTime: 1.0,
      );
      expect(handledByV670, isFalse, reason: 'V670 must strictly ignore $otherId');

      final handledByV590 = SovereignHeroBlenderRenderer.instance.renderSovereignHero(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: 64,
        cy: 98,
        radius: 20,
        yaw: math.pi * 0.5,
        primary: AppConfig.factionPrimaryColor(spec.faction),
        accent: AppConfig.factionAccentColor(spec.faction),
        visualTime: 1.0,
      );
      expect(handledByV590, isTrue, reason: '$otherId must remain on SovereignHeroBlenderRenderer');
      final pic = rec.endRecording();
      pic.dispose();
    }
  });

  testWidgets('v6.7.0+45: Model3DPreviewWidget renders SOLO hero_solar cleanly at 108x108 & 280x280', (tester) async {
    final hero = catalog.byId('hero_solar');
    for (final boxSize in const <double>[108.0, 280.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Model3DPreviewWidget(
                spec: hero,
                size: boxSize,
                phase: 0.72,
                heroMounted: false,
                heroHasUltimate: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
