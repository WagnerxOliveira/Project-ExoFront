import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _decodePngFile(String path) async {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: 'Missing Blender PNG asset: $path');
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<Uint8List> _imageToRgba(ui.Image image) async {
  final bd = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return bd!.buffer.asUint8List();
}

void _drawText(
  Canvas canvas,
  String text,
  Offset offset, {
  double fontSize = 13,
  FontWeight weight = FontWeight.w700,
  Color color = Colors.white,
  String fontFamily = 'Rajdhani',
  double maxWidth = 700,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: weight,
        fontFamily: fontFamily,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 2,
  )..layout(maxWidth: maxWidth);
  tp.paint(canvas, offset);
  tp.dispose();
}

Future<void> _loadTestFonts() async {
  Future<void> loadFont(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    final loader = FontLoader(family);
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await loadFont('Orbitron', 'assets/fonts/Orbitron-Bold.ttf');
  await loadFont('Rajdhani', 'assets/fonts/Rajdhani-Bold.ttf');
}

Future<void> _writeV690AuditPlate({
  required GameCatalog catalog,
  required ui.Image lightningImg,
  required ui.Image craterImg,
  required ui.Image scarsImg,
}) async {
  const width = 1600;
  const height = 960;

  final auditWorld = SimulationWorld(
    catalog: catalog,
    seed: 69047,
    team0Faction: FactionId.solarHuman,
    team1Faction: FactionId.phageVirus,
    enableEnemyAi: false,
  );

  final renderer = V690AurelioSpecialQRenderer.instance;
  renderer.installForTest(
    lightningSheet: lightningImg,
    craterSheet: craterImg,
    groundScarsSheet: scarsImg,
  );

  final rec = ui.PictureRecorder();
  final canvas = Canvas(
    rec,
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );

  // Dark tactical background + crisp reference grid
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = const Color(0xFF0A111D),
  );
  final gridPaint = Paint()
    ..color = const Color(0xFF152236)
    ..strokeWidth = 1.0;
  for (double x = 0; x <= width; x += 40.0) {
    canvas.drawLine(Offset(x, 0), Offset(x, height.toDouble()), gridPaint);
  }
  for (double y = 0; y <= height; y += 40.0) {
    canvas.drawLine(Offset(0, y), Offset(width.toDouble(), y), gridPaint);
  }

  // Header
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 1600, 66),
    Paint()..color = const Color(0xFF0F1B2E),
  );
  canvas.drawLine(
    const Offset(0, 66),
    const Offset(1600, 66),
    Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 2.0,
  );
  _drawText(
    canvas,
    'TERRAVEIN: SOVEREIGNS OF 3021 (v6.9.0+47)  •  AURÉLIO VANCE [Q] — BLENDER 3.6.23 VFX',
    const Offset(26, 12),
    fontSize: 18,
    weight: FontWeight.w800,
    color: const Color(0xFFF8FAFC),
    fontFamily: 'Orbitron',
    maxWidth: 1540,
  );
  _drawText(
    canvas,
    '4 Variantes Aleatórias Sincronizadas (SOM 01..04)  |  Cratera Lenta 8 Estágios (0% -> 100%)  |  Riscos Permanentes c/ Raios Dentro do Chão',
    const Offset(26, 40),
    fontSize: 14,
    weight: FontWeight.w700,
    color: const Color(0xFF7DD3FC),
    fontFamily: 'Rajdhani',
    maxWidth: 1540,
  );

  final heroSpec = catalog.byId('hero_solar');
  const cardW = 372.0;
  const cardH = 422.0;
  const cardGap = 20.0;
  const startX = 26.0;
  const row1Y = 82.0;
  const cellSize = 18.0;

  // Row 1: 4 Variant Cards (SOM 01..04)
  for (var v = 0; v < 4; v++) {
    final cx = startX + v * (cardW + cardGap);
    final rect = Rect.fromLTWH(cx, row1Y, cardW, cardH);
    canvas.save();
    canvas.clipRect(rect);

    // Card tactical soil backdrop
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()..color = const Color(0xFF101926),
    );
    final soilCenter = Offset(cx + cardW * 0.56, row1Y + 305);
    canvas.drawOval(
      Rect.fromCenter(center: soilCenter, width: 320, height: 150),
      Paint()
        ..shader = ui.Gradient.radial(
          soilCenter,
          160,
          <Color>[const Color(0xFF283424), const Color(0xFF101926)],
        ),
    );

    // Draw permanent scar + progressive crater + Blender 3D lightning strike at peak
    renderer.clearDynamicState();
    final wx = soilCenter.dx / cellSize;
    final wy = soilCenter.dy / cellSize;
    final peakT = V690AurelioSpecialQEnvelopes.peakTimeSec(v, 1);
    final scarTick =
        auditWorld.currentTick - (peakT * SimulationWorld.ticksPerSecond).round();
    renderer.recordScar(
      variant: v,
      wx: wx,
      wy: wy,
      radiusCells: 4.8,
      tickCreated: scarTick,
    );
    renderer.renderPermanentGroundScars(
      canvas,
      world: auditWorld,
      cellSize: cellSize,
      visibleWorldRect: rect,
      subTickAlpha: 0.0,
      visualTime: peakT,
      localTeam: SimulationWorld.team0,
      revealAllFog: true,
    );
    final craterSec = V690AurelioSpecialQEnvelopes.craterOpenDurationSec(v) * 0.85;
    renderer.renderProgressiveCrater(
      canvas,
      variant: v,
      cx: soilCenter.dx,
      cy: soilCenter.dy,
      radiusPx: 4.8 * cellSize,
      elapsedSec: craterSec,
      visualTime: peakT,
    );

    renderer.spawnStrike(
      variant: v,
      wx: wx,
      wy: wy,
      radiusCells: 4.8,
    );
    renderer.strikePool.elapsedSec[0] = peakT;
    renderer.renderActiveLightningStrikes(
      canvas,
      world: auditWorld,
      cellSize: cellSize,
      visibleWorldRect: rect,
      visualTime: peakT,
      localTeam: SimulationWorld.team0,
      revealAllFog: true,
    );

    // Overlay Aurélio Vance [Q] cast pose on left edge of card
    if (V670HeroSolarRenderer.instance.isLoaded) {
      V670HeroSolarRenderer.instance.renderHeroSolar(
        canvas,
        spec: heroSpec,
        cx: cx + 62,
        cy: row1Y + 292,
        radius: 17.5,
        yaw: 0.65,
        primary: AppConfig.factionPrimaryColor(FactionId.solarHuman),
        accent: AppConfig.factionAccentColor(FactionId.solarHuman),
        visualTime: peakT,
        stridePhase: 0.0,
        locomotionBlend: 0.0,
        isFiring: false,
        recoilProgress: 0.0,
        isConstructing: false,
        constructPhase: 0.0,
        castProgress: 0.45,
        abilityReady: true,
        drawGroundShadow: true,
      );
    }

    // Header badge
    canvas.drawRect(
      Rect.fromLTWH(cx, row1Y, cardW, 54),
      Paint()..color = const Color(0xCC0C1422),
    );
    _drawText(
      canvas,
      V690AurelioSpecialQEnvelopes.variantTitles[v],
      Offset(cx + 12, row1Y + 8),
      fontSize: 13.5,
      weight: FontWeight.w700,
      color: const Color(0xFFFACC15),
      maxWidth: cardW - 24,
    );
    _drawText(
      canvas,
      'Áudio: ${V690AurelioSpecialQEnvelopes.durationSec(v).toStringAsFixed(2)}s  •  Cratera 100%: ${V690AurelioSpecialQEnvelopes.craterOpenDurationSec(v).toStringAsFixed(2)}s',
      Offset(cx + 12, row1Y + 30),
      fontSize: 11.5,
      weight: FontWeight.w500,
      color: const Color(0xFFBAE6FD),
      maxWidth: cardW - 24,
    );

    // Bottom 64-bin acoustic RMS LUT bar graph
    final waveRect = Rect.fromLTWH(cx, row1Y + cardH - 42, cardW, 42);
    canvas.drawRect(waveRect, Paint()..color = const Color(0xD90A111D));
    final dur = V690AurelioSpecialQEnvelopes.durationSec(v);
    final barPaint = Paint()..color = const Color(0xFF38BDF8);
    final barW = (cardW - 24.0) / 64.0;
    for (var b = 0; b < 64; b++) {
      final tSample = (b / 63.0) * dur;
      final amp = V690AurelioSpecialQEnvelopes.sampleNormalized(v, tSample);
      final bh = math.max(2.0, amp * 26.0);
      canvas.drawRect(
        Rect.fromLTWH(
          cx + 12.0 + b * barW,
          row1Y + cardH - 8.0 - bh,
          math.max(1.5, barW - 1.2),
          bh,
        ),
        barPaint,
      );
    }

    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  // Row 2 Left: Progressive Crater Excavation (0% -> 33% -> 66% -> 100%)
  const row2Y = 524.0;
  const panelW = 760.0;
  const panelH = 414.0;
  const leftX = 26.0;
  const rightX = 814.0;

  void drawPanelFrame(double x, String title) {
    final pRect = Rect.fromLTWH(x, row2Y, panelW, panelH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pRect, const Radius.circular(10)),
      Paint()..color = const Color(0xFF101926),
    );
    canvas.drawRect(
      Rect.fromLTWH(x, row2Y, panelW, 38),
      Paint()..color = const Color(0xFF0E1729),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pRect, const Radius.circular(10)),
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawText(
      canvas,
      title,
      Offset(x + 14, row2Y + 10),
      fontSize: 13.5,
      weight: FontWeight.w700,
      color: const Color(0xFFF8FAFC),
      maxWidth: panelW - 28,
    );
  }

  drawPanelFrame(
    leftX,
    'ABERTURA LENTA PROGRESSIVA DA CRATERA 3D (renderProgressiveCrater • 0% -> 100%)',
  );
  final openDur0 = V690AurelioSpecialQEnvelopes.craterOpenDurationSec(0);
  final craterTimes = <double>[
    0.05,
    openDur0 * 0.34,
    openDur0 * 0.68,
    openDur0 * 1.15,
  ];
  const stageLabels = <String>[
    '0% • Ignição',
    '~34% • Escavação',
    '~68% • Ruptura',
    '100% • Bacia Final',
  ];
  const tileW = 174.0;
  const tileH = 342.0;
  for (var s = 0; s < 4; s++) {
    final tx = leftX + 16.0 + s * (tileW + 10.0);
    final ty = row2Y + 54.0;
    final tRect = Rect.fromLTWH(tx, ty, tileW, tileH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF182230),
    );
    renderer.renderProgressiveCrater(
      canvas,
      variant: 0,
      cx: tx + tileW * 0.5,
      cy: ty + tileH * 0.50,
      radiusPx: 74.0,
      elapsedSec: craterTimes[s],
      visualTime: craterTimes[s],
    );
    _drawText(
      canvas,
      stageLabels[s],
      Offset(tx + 12, ty + 14),
      fontSize: 12.5,
      weight: FontWeight.w700,
      color: const Color(0xFFFDE047),
      maxWidth: tileW - 24,
    );
    _drawText(
      canvas,
      't = ${craterTimes[s].toStringAsFixed(2)}s',
      Offset(tx + 12, ty + tileH - 30),
      fontSize: 12,
      weight: FontWeight.w500,
      color: const Color(0xFF94A3B8),
      maxWidth: tileW - 24,
    );
  }

  // Row 2 Right: Permanent Scars & Active vs Cooled In-Ground Lightning
  drawPanelFrame(
    rightX,
    'RISCOS PERMANENTES & RAIOS DENTRO DO CHÃO (ATIVO EM BATALHA vs RESFRIADO 125s+)',
  );
  const scarVariants = <int>[0, 3, 0, 2];
  const scarElapsedList = <double>[0.50, 1.25, 130.0, 130.0];
  const scarLabels = <String>[
    'SOM 01 • Ativo (0.5s)',
    'SOM 04 • Ativo (1.25s)',
    'SOM 01 • Eterno (130s)',
    'SOM 03 • Eterno (130s)',
  ];
  for (var s = 0; s < 4; s++) {
    final tx = rightX + 16.0 + s * (tileW + 10.0);
    final ty = row2Y + 54.0;
    final tRect = Rect.fromLTWH(tx, ty, tileW, tileH);
    canvas.save();
    canvas.clipRect(tRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF1A251B),
    );
    renderer.clearDynamicState();
    final wx = (tx + tileW * 0.5) / cellSize;
    final wy = (ty + tileH * 0.54) / cellSize;
    final createdTick = auditWorld.currentTick -
        (scarElapsedList[s] * SimulationWorld.ticksPerSecond).round();
    renderer.recordScar(
      variant: scarVariants[s],
      wx: wx,
      wy: wy,
      radiusCells: 4.1,
      tickCreated: createdTick,
    );
    renderer.renderPermanentGroundScars(
      canvas,
      world: auditWorld,
      cellSize: cellSize,
      visibleWorldRect: tRect,
      subTickAlpha: 0.0,
      visualTime: scarElapsedList[s],
      localTeam: SimulationWorld.team0,
      revealAllFog: true,
    );
    _drawText(
      canvas,
      scarLabels[s],
      Offset(tx + 10, ty + 14),
      fontSize: 12,
      weight: FontWeight.w700,
      color: s < 2 ? const Color(0xFF38BDF8) : const Color(0xFFFBBF24),
      maxWidth: tileW - 20,
    );
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(tRect, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  final pic = rec.endRecording();
  final img = await pic.toImage(width, height);
  final pngBd = await img.toByteData(format: ui.ImageByteFormat.png);
  pic.dispose();
  img.dispose();

  final outFile = File(
    'docs/assets/v690_aurelio_special_q_4_intensities_craters_and_scars.png',
  );
  outFile.parent.createSync(recursive: true);
  await outFile.writeAsBytes(pngBd!.buffer.asUint8List(), flush: true);
  renderer.clearDynamicState();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;
  late ui.Image lightningImg;
  late ui.Image craterImg;
  late ui.Image scarsImg;

  setUpAll(() async {
    await _loadTestFonts();
    final raw = await File('assets/data/game_objects.json').readAsString();
    catalog = GameCatalog.fromJsonString(raw);

    lightningImg = await _decodePngFile(
      V690AurelioSpecialQRenderer.lightningSheetAssetPath,
    );
    craterImg = await _decodePngFile(
      V690AurelioSpecialQRenderer.craterSheetAssetPath,
    );
    scarsImg = await _decodePngFile(
      V690AurelioSpecialQRenderer.groundScarsSheetAssetPath,
    );

    V690AurelioSpecialQRenderer.instance.installForTest(
      lightningSheet: lightningImg,
      craterSheet: craterImg,
      groundScarsSheet: scarsImg,
    );
    await V670HeroSolarRenderer.instance.preloadWithCustomLoader(
      readText: (path) => File(path).readAsString(),
      readBytes: (path) => File(path).readAsBytes(),
      forceReload: true,
    );
  });

  group('v6.9.0+47 — RMB Light-Blue Marquee Box & Aurelio Vance [Q]', () {
    test('A. 4 mastered MP3 assets, 64-bin RMS envelopes, audio routing & monotonic craterProgress curves', () {
      expect(catalog.schemaVersion, equals('7.1.0'));
      expect(catalog.checksumHex, equals('748feb0c'));
      expect(
        V690AurelioSpecialQEnvelopes.assetPaths,
        hasLength(V690AurelioSpecialQEnvelopes.variantCount),
      );

      final audioSvc = TacticalAudioService();
      audioSvc.resetMatchAudioLock();
      audioSvc.muted = false;
      final beforeTriggers = audioSvc.aurelioSpecialQTriggerCount;

      for (var v = 0; v < V690AurelioSpecialQEnvelopes.variantCount; v++) {
        final mp3 = File(V690AurelioSpecialQEnvelopes.assetPaths[v]);
        expect(mp3.existsSync(), isTrue, reason: 'Missing MP3 variant $v');
        expect(mp3.lengthSync(), greaterThan(50000));

        audioSvc.playAurelioSpecialQLightning(v, nowMs: 10000 + v * 500);
        expect(audioSvc.lastAurelioSpecialQVariant, equals(v));

        final dur = V690AurelioSpecialQEnvelopes.durationSec(v);
        final openDur = V690AurelioSpecialQEnvelopes.craterOpenDurationSec(v);
        final scarDur = V690AurelioSpecialQEnvelopes.scarRevealDurationSec(v);
        expect(dur, greaterThan(4.5));
        expect(openDur, greaterThan(1.8));
        expect(scarDur, greaterThan(0.8));

        double minAmp = 1.0;
        double maxAmp = 0.0;
        for (var b = 0; b < V690AurelioSpecialQEnvelopes.binCount; b++) {
          final a = V690AurelioSpecialQEnvelopes.sampleNormalized(
            v,
            (b / 63.0) * dur,
          );
          if (a < minAmp) minAmp = a;
          if (a > maxAmp) maxAmp = a;
        }
        expect(minAmp, lessThan(0.35), reason: 'Expected decay tail on SOM ${v + 1}');
        expect(maxAmp, greaterThanOrEqualTo(0.90), reason: 'Expected normalized peak on SOM ${v + 1}');

        // Strictly non-decreasing monotonic crater excavation across [0..openDur]
        expect(V690AurelioSpecialQEnvelopes.craterProgress(v, 0.0), equals(0.0));
        double prevP = -0.001;
        for (var k = 0; k <= 24; k++) {
          final p = V690AurelioSpecialQEnvelopes.craterProgress(
            v,
            (k / 24.0) * openDur,
          );
          expect(p, greaterThanOrEqualTo(prevP));
          prevP = p;
        }
        expect(V690AurelioSpecialQEnvelopes.craterProgress(v, openDur + 0.5), equals(1.0));
      }

      expect(
        audioSvc.aurelioSpecialQTriggerCount,
        equals(beforeTriggers + V690AurelioSpecialQEnvelopes.variantCount),
      );
    });

    test('B. 3 Blender 3.6.23 PBR sheets RGBA integrity, crater progression, eternal ground scars & audit plate', () async {
      expect(lightningImg.width, equals(1536));
      expect(lightningImg.height, equals(1536));
      expect(craterImg.width, equals(1024));
      expect(craterImg.height, equals(512));
      expect(scarsImg.width, equals(640));
      expect(scarsImg.height, equals(1280));

      final manifestFile = File(V690AurelioSpecialQRenderer.manifestAssetPath);
      expect(manifestFile.existsSync(), isTrue);
      final manifest = jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
      final lightningMeta = manifest['lightningSheet'] as Map<String, dynamic>;
      expect((lightningMeta['variants'] as List<dynamic>).length, equals(4));

      // Verify clean transparent corners & vibrant opaque cores on all 3 sheets
      for (final pair in <(ui.Image, int, int, int, int)>[
        (lightningImg, 6, 4, 256, 384),
        (craterImg, 4, 2, 256, 256),
        (scarsImg, 2, 4, 320, 320),
      ]) {
        final img = pair.$1;
        final cols = pair.$2;
        final rows = pair.$3;
        final fw = pair.$4;
        final fh = pair.$5;
        final rgba = await _imageToRgba(img);
        final stride = img.width * 4;
        for (var r = 0; r < rows; r++) {
          for (var c = 0; c < cols; c++) {
            final tlAlpha = rgba[((r * fh + 2) * stride) + ((c * fw + 2) * 4) + 3];
            expect(tlAlpha, lessThan(20), reason: 'Opaque corner haze at cell ($c,$r)');
            var opaque = 0;
            for (var py = r * fh; py < (r + 1) * fh; py += 6) {
              for (var px = c * fw; px < (c + 1) * fw; px += 6) {
                if (rgba[py * stride + px * 4 + 3] > 28) opaque++;
              }
            }
            expect(opaque, greaterThan(45), reason: 'Empty Blender cell at ($c,$r)');
          }
        }
      }

      // Render progression comparison: crater early (0.05s) < mature (4.40s)
      final renderer = V690AurelioSpecialQRenderer.instance;
      renderer.installForTest(
        lightningSheet: lightningImg,
        craterSheet: craterImg,
        groundScarsSheet: scarsImg,
      );

      Future<Uint8List> renderCraterPatch(double elapsed) async {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec, const Rect.fromLTWH(0, 0, 220, 220));
        renderer.renderProgressiveCrater(
          c,
          variant: 0,
          cx: 110,
          cy: 110,
          radiusPx: 75,
          elapsedSec: elapsed,
          visualTime: elapsed,
        );
        final pic = rec.endRecording();
        final out = await pic.toImage(220, 220);
        final rgba = await _imageToRgba(out);
        pic.dispose();
        out.dispose();
        return rgba;
      }

      final earlyCrater = await renderCraterPatch(0.05);
      final finalCrater = await renderCraterPatch(4.40);
      int countCraterOpaque(Uint8List buf) {
        var n = 0;
        for (var i = 3; i < buf.length; i += 4) {
          if (buf[i] > 24) n++;
        }
        return n;
      }
      expect(countCraterOpaque(finalCrater), greaterThan(countCraterOpaque(earlyCrater) + 1200));

      // Permanent ground scar persistence (>120s / 2400 ticks) & active vs cooled differentiation
      final world = SimulationWorld(
        catalog: catalog,
        seed: 69011,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );
      renderer.clearDynamicState();
      renderer.recordScar(
        variant: 0,
        wx: 120.0,
        wy: 84.0,
        radiusCells: 4.8,
        tickCreated: world.currentTick,
      );

      Future<(int opaqueCount, int luminousSum)> renderScarPatch(int worldTicksAhead) async {
        while (world.currentTick < worldTicksAhead) {
          world.stepTick();
        }
        final rec = ui.PictureRecorder();
        final c = Canvas(rec, const Rect.fromLTWH(0, 0, 240, 240));
        const cs = 18.0;
        final cxPx = 120.0 * cs;
        final cyPx = 84.0 * cs - world.terrainElevationAtWorld(120.0, 84.0) * cs * 1.45;
        c.translate(120.0 - cxPx, 120.0 - cyPx);
        renderer.renderPermanentGroundScars(
          c,
          world: world,
          cellSize: cs,
          visibleWorldRect: Rect.fromCenter(center: Offset(cxPx, cyPx), width: 240, height: 240),
          subTickAlpha: 0.0,
          visualTime: world.currentTick / SimulationWorld.ticksPerSecond,
          localTeam: SimulationWorld.team0,
          revealAllFog: true,
        );
        final pic = rec.endRecording();
        final img = await pic.toImage(240, 240);
        final rgba = await _imageToRgba(img);
        pic.dispose();
        img.dispose();

        var opaque = 0;
        var lum = 0;
        for (var i = 0; i < rgba.length; i += 4) {
          final a = rgba[i + 3];
          if (a > 20) opaque++;
          if (rgba[i + 2] > 120 || rgba[i] > 140) {
            lum += rgba[i] + rgba[i + 1] + rgba[i + 2];
          }
        }
        return (opaque, lum);
      }

      // Active lightning pulse inside cracks (~0.60s = tick 12)
      final activeMetrics = await renderScarPatch(12);
      // Cooled permanent scar well past 120s (2500 ticks)
      final cooledMetrics = await renderScarPatch(2500);
      expect(renderer.scarBuffer.activeCount, equals(1));
      expect(activeMetrics.$1, greaterThan(1500));
      expect(cooledMetrics.$1, greaterThan(1500));
      expect(
        activeMetrics.$2,
        greaterThan((cooledMetrics.$2 * 1.15).round()),
        reason: 'Active scar must pulse brighter in-ground lightning than cooled permanent scar',
      );

      // Generate visual audit plate
      await _writeV690AuditPlate(
        catalog: catalog,
        lightningImg: lightningImg,
        craterImg: craterImg,
        scarsImg: scarsImg,
      );
      final plateFile = File(
        'docs/assets/v690_aurelio_special_q_4_intensities_craters_and_scars.png',
      );
      expect(plateFile.existsSync(), isTrue);
      expect(plateFile.lengthSync(), greaterThan(40000));
    });

    test('C. Core determinism, anti-back-to-back-repeat across 12 [Q] casts, hazard & MatchReplay parity', () {
      final mapId = TheaterMaps.all.first.id;
      final w1 = SimulationWorld.forMap(
        catalog: catalog,
        mapId: mapId,
        seed: 69099,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );

      var heroSlot = -1;
      var heroId = -1;
      for (var i = 0; i <= w1.activeHighWaterSlot; i++) {
        if (w1.active[i] != 0 &&
            w1.teamIds[i] == SimulationWorld.team0 &&
            catalog.byIndex(w1.specIndices[i]).isCommander) {
          heroSlot = i;
          heroId = w1.entityIds[i];
          break;
        }
      }
      expect(heroId, greaterThan(0));
      final heroSpec = catalog.byIndex(w1.specIndices[heroSlot]);

      // Spawn an enemy near Sovereign to verify crater residual hazard deals damage
      final victimId = w1.spawnEntity(
        specId: 'mac_virus',
        teamId: SimulationWorld.team1,
        x: Fix32.fromRaw(w1.posXRaw[heroSlot]) + Fix32.fromInt(2),
        y: Fix32.fromRaw(w1.posYRaw[heroSlot]),
      );
      final victimSlot = w1.findSlotByEntityId(victimId);
      final victimHpInitial = w1.hp[victimSlot];

      final baseHeroX = Fix32.fromRaw(w1.posXRaw[heroSlot]);
      final baseHeroY = Fix32.fromRaw(w1.posYRaw[heroSlot]);

      final pickedVariants = <int>[];
      var seq = 1;
      for (var cast = 0; cast < 12; cast++) {
        if (cast > 0) {
          final col = cast % 6;
          final row = cast ~/ 6;
          w1.enqueueCommand(
            MoveUnitsCommand(
              scheduledTick: w1.currentTick,
              teamId: SimulationWorld.team0,
              sequence: seq++,
              entityIds: <int>[heroId],
              targetX: baseHeroX + Fix32.fromInt(col * 4),
              targetY: baseHeroY + Fix32.fromInt(row * 4),
            ),
          );
        }
        // Ensure cooldown elapsed cleanly via real simulation ticks while Sovereign repositions
        while (w1.abilityCooldownLeft[heroSlot] > 0) {
          w1.stepTick();
        }
        w1.enqueueCommand(
          CastAbilityCommand(
            scheduledTick: w1.currentTick,
            teamId: SimulationWorld.team0,
            sequence: seq++,
            casterEntityId: heroId,
          ),
        );
        w1.stepTick();
        final pulseEvents = w1.recentEvents
            .where(
              (e) =>
                  e.type == SimEventType.abilityPulse &&
                  e.specId == 'solar_helioprism_dome',
            )
            .toList();
        expect(pulseEvents, hasLength(1));
        final v = pulseEvents.single.emitterIndex;
        expect(v, inInclusiveRange(0, 3));
        if (pickedVariants.isNotEmpty) {
          expect(
            v,
            isNot(equals(pickedVariants.last)),
            reason: 'Anti-back-to-back-repeat failed at cast $cast',
          );
        }
        pickedVariants.add(v);
      }

      // All 4 audio/VFX variants {0,1,2,3} must be visited within 12 casts
      expect(pickedVariants.toSet(), equals(<int>{0, 1, 2, 3}));
      expect(w1.abilityCraterCount, greaterThanOrEqualTo(6));
      expect(
        w1.active[victimSlot] == 0 || w1.hp[victimSlot] < victimHpInitial,
        isTrue,
      );

      // Replay bit-exact parity via MatchReplay / recordedCommands
      final replayWorld = SimulationWorld.forMap(
        catalog: catalog,
        mapId: mapId,
        seed: 69099,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.phageVirus,
        enableEnemyAi: false,
      );
      final replayHeroSlot = replayWorld.findSlotByEntityId(heroId);
      replayWorld.spawnEntity(
        specId: 'mac_virus',
        teamId: SimulationWorld.team1,
        x: Fix32.fromRaw(replayWorld.posXRaw[replayHeroSlot]) +
            Fix32.fromInt(2),
        y: Fix32.fromRaw(replayWorld.posYRaw[replayHeroSlot]),
      );

      final cmdsByTick = <int, List<CommandIntent>>{};
      for (final cmd in w1.recordedCommands) {
        cmdsByTick.putIfAbsent(cmd.scheduledTick, () => <CommandIntent>[]).add(cmd);
      }
      while (replayWorld.currentTick < w1.currentTick) {
        final batch = cmdsByTick[replayWorld.currentTick];
        if (batch != null) {
          for (final cmd in batch) {
            replayWorld.enqueueCommand(cmd, recordForReplay: false);
          }
        }
        replayWorld.stepTick();
      }

      expect(replayWorld.computeStateHash(), equals(w1.computeStateHash()));
      for (var c = 0; c < w1.abilityCraterCount; c++) {
        expect(
          replayWorld.abilityCraterVariant[c],
          equals(w1.abilityCraterVariant[c]),
        );
      }
      expect(heroSpec.abilityCooldownTicks, greaterThan(0));
    });

    testWidgets(
      'D. Light-Blue RMB Marquee Box renders #38BDF8/#7DD3FC, works even over Hero/troop with active selection, shrinks cleanly & moves Hero+Troops',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: BattleScreen(
              catalog: catalog,
              commanderService: CommanderService(),
              config: const BattleLaunchConfig(
                playerFaction: FactionId.solarHuman,
                enemyFaction: FactionId.phageVirus,
                difficulty: AiDifficulty.pacifistSandbox,
                rngSeed: 69044,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));

        final game =
            tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
        game.revealAllFog = true;

        int heroId = -1;
        for (var i = 0; i <= game.simWorld.activeHighWaterSlot; i++) {
          if (game.simWorld.active[i] != 0 &&
              game.simWorld.teamIds[i] == game.localTeam &&
              catalog.byIndex(game.simWorld.specIndices[i]).isCommander) {
            heroId = game.simWorld.entityIds[i];
            game.simWorld.posXRaw[i] = Fix32.fromInt(78).raw;
            game.simWorld.posYRaw[i] = Fix32.fromInt(168).raw;
            break;
          }
        }
        expect(heroId, greaterThan(0));

        final infId = game.simWorld.spawnEntity(
          specId: 'inf_solar',
          teamId: game.localTeam,
          x: Fix32.fromInt(68),
          y: Fix32.fromInt(168),
        );
        final tankId = game.simWorld.spawnEntity(
          specId: 'mac_solar',
          teamId: game.localTeam,
          x: Fix32.fromInt(72),
          y: Fix32.fromInt(168),
        );
        final barId = game.simWorld.spawnEntity(
          specId: 'bar_solar',
          teamId: game.localTeam,
          x: Fix32.fromInt(72),
          y: Fix32.fromInt(174),
          startUnderConstruction: false,
        );
        final enemyId = game.simWorld.spawnEntity(
          specId: 'inf_virus',
          teamId: SimulationWorld.team1,
          x: Fix32.fromInt(82),
          y: Fix32.fromInt(168),
        );

        game.centerCameraOnWorldCell(74, 168);
        // Start with Sovereign Hero ALREADY selected -> RMB drag starting OVER a troop MUST still open Light-Blue Marquee!
        game.selectedEntityIds
          ..clear()
          ..add(heroId);
        await tester.pump();

        final startOverInf = game.worldCellToScreen(67.2, 166.5);
        final dragPastHero = game.worldCellToScreen(83.0, 171.0);
        final shrinkBeforeHero = game.worldCellToScreen(74.5, 170.0);

        final beforeCmds = game.simWorld.recordedCommands.length;
        final marquee = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await marquee.down(startOverInf);
        await tester.pump();
        expect(game.isRmbMarqueeSelecting, isFalse);

        // Expand box across infId, tankId, heroId (plus nearby barId/enemyId)
        await marquee.moveTo(dragPastHero);
        await tester.pump();
        expect(game.isRmbMarqueeSelecting, isTrue);
        expect(game.selectedEntityIds, containsAll(<int>[infId, tankId, heroId]));
        expect(game.selectedEntityIds.contains(barId), isFalse);
        expect(game.selectedEntityIds.contains(enemyId), isFalse);

        // Render offscreen image while RMB marquee is active & verify Light-Blue border pixels (#38BDF8/#7DD3FC/#E0F2FE)
        final box = Rect.fromPoints(
          game.rmbMarqueeStartScreen!,
          game.rmbMarqueeCurrentScreen!,
        );
        final blueBorderPixels = await tester.runAsync(() async {
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720));
          game.render(canvas);
          final pic = rec.endRecording();
          final img = await pic.toImage(1280, 720);
          final rgba = await _imageToRgba(img);
          pic.dispose();
          img.dispose();

          var hits = 0;
          final yTop = box.top.round().clamp(1, 718);
          for (var x = box.left.round().clamp(0, 1279);
              x <= box.right.round().clamp(0, 1279);
              x++) {
            for (var dy = -1; dy <= 1; dy++) {
              final idx = ((yTop + dy) * 1280 + x) * 4;
              final r = rgba[idx];
              final g = rgba[idx + 1];
              final b = rgba[idx + 2];
              if (b >= 220 && g >= 180 && b > r + 40) {
                hits++;
                break;
              }
            }
          }
          return hits;
        });
        expect(
          blueBorderPixels,
          greaterThan((box.width * 0.55).round()),
          reason: 'Top border of RMB marquee must visibly draw light-blue contour',
        );

        // Dynamic shrink: shrink left before heroId -> heroId leaves selection while box stays live
        await marquee.moveTo(shrinkBeforeHero);
        await tester.pump();
        expect(game.selectedEntityIds, containsAll(<int>[infId, tankId]));
        expect(game.selectedEntityIds.contains(heroId), isFalse);

        // Expand back over heroId before release -> Hero + Troops selected cohesively!
        await marquee.moveTo(dragPastHero);
        await tester.pump();
        expect(game.selectedEntityIds, containsAll(<int>[infId, tankId, heroId]));

        await marquee.up();
        await tester.pump();
        expect(game.isRmbMarqueeSelecting, isFalse);
        expect(
          game.simWorld.recordedCommands.sublist(beforeCmds).whereType<MoveUnitsCommand>(),
          isEmpty,
        );

        // Short RMB click (<6px) moves Hero + Troops together!
        final moveTarget = game.worldCellToScreen(86.0, 165.0);
        final clickMove = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await clickMove.down(moveTarget);
        await tester.pump();
        await clickMove.up();
        await tester.pump();
        final moveCmds = game.simWorld.recordedCommands
            .sublist(beforeCmds)
            .whereType<MoveUnitsCommand>()
            .toList();
        expect(moveCmds, isNotEmpty);
        expect(moveCmds.last.entityIds, containsAll(<int>[infId, tankId, heroId]));
      },
    );

    testWidgets(
      'E. Unified Sovereign [Q] Triggers: Key Q requires Hero selected, HUD LMB tap works independently, cooldown locked out cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: BattleScreen(
              catalog: catalog,
              commanderService: CommanderService(),
              config: const BattleLaunchConfig(
                playerFaction: FactionId.solarHuman,
                enemyFaction: FactionId.phageVirus,
                difficulty: AiDifficulty.pacifistSandbox,
                rngSeed: 69077,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));

        final game =
            tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
        var heroSlot = -1;
        var heroId = -1;
        for (var i = 0; i <= game.simWorld.activeHighWaterSlot; i++) {
          if (game.simWorld.active[i] != 0 &&
              game.simWorld.teamIds[i] == game.localTeam &&
              catalog.byIndex(game.simWorld.specIndices[i]).isCommander) {
            heroSlot = i;
            heroId = game.simWorld.entityIds[i];
            break;
          }
        }
        expect(heroId, greaterThan(0));
        final tankId = game.simWorld.spawnEntity(
          specId: 'mac_solar',
          teamId: game.localTeam,
          x: Fix32.fromInt(70),
          y: Fix32.fromInt(168),
        );

        // 1. Only tank selected -> pressing Q does NOT cast Hero ability!
        game.selectedEntityIds
          ..clear()
          ..add(tankId);
        await tester.pump();
        expect(game.isLocalCommanderSelected, isFalse);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
        await tester.pump(const Duration(milliseconds: 80));
        expect(game.simWorld.abilityCooldownLeft[heroSlot], equals(0));

        // 2. Select Hero + Tank together -> pressing Q casts [Q], flashes 'Q' & locks cooldown!
        game.selectedEntityIds.add(heroId);
        await tester.pump();
        expect(game.isLocalCommanderSelected, isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
        expect(game.activeHotkeyFlashNotifier.value, equals('Q'));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
        await tester.pump(const Duration(milliseconds: 120));
        expect(game.simWorld.abilityCooldownLeft[heroSlot], greaterThan(0));

        // 3. Re-pressing Q during cooldown emits ZERO extra CastAbilityCommand!
        final cmdsBeforeCd = game.simWorld.recordedCommands
            .whereType<CastAbilityCommand>()
            .length;
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
        await tester.pump(const Duration(milliseconds: 80));
        expect(
          game.simWorld.recordedCommands.whereType<CastAbilityCommand>().length,
          equals(cmdsBeforeCd),
        );

        // 4. Fresh BattleScreen: HUD button left-click works directly even with only Tank selected!
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.pumpWidget(
          MaterialApp(
            home: BattleScreen(
              catalog: catalog,
              commanderService: CommanderService(),
              config: const BattleLaunchConfig(
                playerFaction: FactionId.solarHuman,
                enemyFaction: FactionId.phageVirus,
                difficulty: AiDifficulty.pacifistSandbox,
                rngSeed: 69088,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));

        final game2 =
            tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
        var heroSlot2 = -1;
        for (var i = 0; i <= game2.simWorld.activeHighWaterSlot; i++) {
          if (game2.simWorld.active[i] != 0 &&
              game2.simWorld.teamIds[i] == game2.localTeam &&
              catalog.byIndex(game2.simWorld.specIndices[i]).isCommander) {
            heroSlot2 = i;
            break;
          }
        }
        final tankId2 = game2.simWorld.spawnEntity(
          specId: 'mac_solar',
          teamId: game2.localTeam,
          x: Fix32.fromInt(70),
          y: Fix32.fromInt(168),
        );
        game2.selectedEntityIds
          ..clear()
          ..add(tankId2);
        await tester.pump();

        await tester.tap(find.byKey(const Key('sovereign_active_power_button')));
        await tester.pump(const Duration(milliseconds: 120));
        expect(game2.simWorld.abilityCooldownLeft[heroSlot2], greaterThan(0));
        final cmdsAfterHudTap = game2.simWorld.recordedCommands
            .whereType<CastAbilityCommand>()
            .length;
        expect(cmdsAfterHudTap, equals(1));

        // Re-tapping HUD button during cooldown is also cleanly ignored
        await tester.tap(find.byKey(const Key('sovereign_active_power_button')));
        await tester.pump(const Duration(milliseconds: 80));
        expect(
          game2.simWorld.recordedCommands.whereType<CastAbilityCommand>().length,
          equals(1),
        );
      },
    );
  });
}
