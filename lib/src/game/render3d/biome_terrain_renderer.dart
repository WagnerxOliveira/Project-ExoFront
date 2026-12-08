import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'iso_volumetric_primitives.dart';
import 'water_shader_renderer.dart';
import 'wind_field_dp.dart';

/// Surface material classification queried in strict `O(1)` for realistic craters & wheel trails.
enum CraterBiomeSurface {
  grass,
  dirt,
  stone,
  water,
}

/// Multi-Layer AAA PBR Terrain, Batched HD Living Grass (`Canvas.drawAtlas` Zero-GC)
/// & 2.5D/3D Pre-Rendered Botanical Tree Renderer for TERRAVEIN: SOVEREIGNS OF 3021.
class BiomeTerrainRenderer {
  BiomeTerrainRenderer._();

  static final BiomeTerrainRenderer instance = BiomeTerrainRenderer._();

  static const String meadowAsset = 'assets/biomes/ground_meadow_pbr.png';
  static const String dirtRoadAsset = 'assets/biomes/ground_dirt_road_pbr.png';
  static const String basaltCitadelAsset = 'assets/biomes/ground_basalt_citadel_pbr.png';
  static const String shoreRockAsset = 'assets/biomes/ground_shore_rock_pbr.png';
  static const String detailsAtlasAsset = 'assets/biomes/ground_details_atlas.png';
  static const String grassAtlasAsset = 'assets/biomes/grass_tufts_hd_atlas.png';
  static const String treesAtlasAsset = 'assets/biomes/trees_3021_hd_atlas.png';

  ui.Image? meadowImage;
  ui.Image? dirtRoadImage;
  ui.Image? basaltCitadelImage;
  ui.Image? shoreRockImage;
  ui.Image? detailsAtlasImage;
  ui.Image? grassAtlasImage;
  ui.Image? treesAtlasImage;

  ui.ImageShader? _meadowShaderPrimary;
  ui.ImageShader? _meadowShaderSecondary;
  ui.ImageShader? _dirtRoadShader;
  ui.ImageShader? _basaltShader;
  ui.ImageShader? _shoreRockShader;

  bool _loaded = false;
  Future<void>? _pendingLoad;

  // Pre-allocated Zero-GC buffers for batched `Canvas.drawAtlas` living grass tufts (up to 1024 tufts/frame!)
  static const int _maxVisibleTufts = 1024;
  final List<Rect> _grassSrcPool = List<Rect>.generate(
    8,
    (i) => Rect.fromLTWH(
      (i % 4) * 128.0 + 1.0,
      (i ~/ 4) * 128.0 + 1.0,
      126.0,
      126.0,
    ),
    growable: false,
  );
  final List<Rect> _detailSrcPool = List<Rect>.generate(
    8,
    (i) => Rect.fromLTWH(
      (i % 4) * 128.0 + 1.0,
      (i ~/ 4) * 128.0 + 1.0,
      126.0,
      126.0,
    ),
    growable: false,
  );
  final List<Rect> _treeSrcPool = List<Rect>.generate(
    4,
    (i) => Rect.fromLTWH(i * 256.0 + 1.0, 1.0, 254.0, 254.0),
    growable: false,
  );

  final Float32List _atlasRects = Float32List(_maxVisibleTufts * 4);
  final Float32List _atlasTransforms = Float32List(_maxVisibleTufts * 4);
  final Paint _atlasPaint = Paint()
    ..filterQuality = FilterQuality.low
    ..isAntiAlias = true;
  final Paint _treePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  final Paint _cloudShadowPaint = Paint()..color = const Color(0x16041018);

  static final Float64List _treeSkewMatrix = Float64List.fromList(
    const <double>[
      1, 0, 0, 0,
      0, 1, 0, 0,
      0, 0, 1, 0,
      0, 0, 0, 1,
    ],
  );

  bool get isLoaded => _loaded;
  bool get hasAllBiomeAssets =>
      meadowImage != null &&
      dirtRoadImage != null &&
      basaltCitadelImage != null &&
      shoreRockImage != null &&
      detailsAtlasImage != null &&
      grassAtlasImage != null &&
      treesAtlasImage != null;

  Future<void> preloadFromBundle({AssetBundle? bundle}) {
    if (_loaded) return Future<void>.value();
    return _pendingLoad ??= _doLoad(bundle ?? rootBundle);
  }

  Future<ui.Image?> _decodeAsset(AssetBundle bundle, String path) async {
    try {
      final bd = await bundle.load(path);
      final codec = await ui.instantiateImageCodec(bd.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      return frame.image;
    } on Object {
      return null;
    }
  }

  static Float64List _scaleRotMatrix(double scale, double rotRad) {
    final c = math.cos(rotRad) * scale;
    final s = math.sin(rotRad) * scale;
    return Float64List.fromList(<double>[
      c, s, 0, 0,
      -s, c, 0, 0,
      0, 0, 1, 0,
      0, 0, 0, 1,
    ]);
  }

  Future<void> _doLoad(AssetBundle bundle) async {
    final results = await Future.wait<ui.Image?>(<Future<ui.Image?>>[
      _decodeAsset(bundle, meadowAsset),
      _decodeAsset(bundle, dirtRoadAsset),
      _decodeAsset(bundle, basaltCitadelAsset),
      _decodeAsset(bundle, shoreRockAsset),
      _decodeAsset(bundle, detailsAtlasAsset),
      _decodeAsset(bundle, grassAtlasAsset),
      _decodeAsset(bundle, treesAtlasAsset),
    ]);
    meadowImage = results[0];
    dirtRoadImage = results[1];
    basaltCitadelImage = results[2];
    shoreRockImage = results[3];
    detailsAtlasImage = results[4];
    grassAtlasImage = results[5];
    treesAtlasImage = results[6];

    if (meadowImage != null) {
      _meadowShaderPrimary = ui.ImageShader(
        meadowImage!,
        TileMode.repeated,
        TileMode.repeated,
        _scaleRotMatrix(0.72, 0.0),
      );
      // Secondary rotated multi-octave anti-tiling shader eliminates grid repetition!
      _meadowShaderSecondary = ui.ImageShader(
        meadowImage!,
        TileMode.repeated,
        TileMode.repeated,
        _scaleRotMatrix(1.27, 0.63),
      );
    }
    if (dirtRoadImage != null) {
      _dirtRoadShader = ui.ImageShader(
        dirtRoadImage!,
        TileMode.repeated,
        TileMode.repeated,
        _scaleRotMatrix(0.55, 0.12),
      );
    }
    if (basaltCitadelImage != null) {
      _basaltShader = ui.ImageShader(
        basaltCitadelImage!,
        TileMode.repeated,
        TileMode.repeated,
        _scaleRotMatrix(0.45, 0.0),
      );
    }
    if (shoreRockImage != null) {
      _shoreRockShader = ui.ImageShader(
        shoreRockImage!,
        TileMode.repeated,
        TileMode.repeated,
        _scaleRotMatrix(0.52, 0.25),
      );
    }
    _loaded = true;
  }

  /// Canonical tactical road network connecting Sovereign Bases `(48, 168)` / `(464, 168)`
  /// to expansions and all 5 symmetric bridges on `512×336` `terra_3021_nexus`.
  static const List<List<(double, double)>> roadPolylines512 =
      <List<(double, double)>>[
    // Central Sovereign Highway (West & East -> Cor-Nexus Bridge)
    <(double, double)>[(48.0, 168.0), (108.0, 168.0), (196.0, 168.0), (242.0, 168.0)],
    <(double, double)>[(464.0, 168.0), (404.0, 168.0), (316.0, 168.0), (270.0, 168.0)],
    // Arctic Flanking Highways -> Passarela Ártica (256, 44)
    <(double, double)>[(48.0, 168.0), (64.0, 54.0), (136.0, 48.0), (222.0, 44.0), (244.0, 44.0)],
    <(double, double)>[(464.0, 168.0), (448.0, 54.0), (376.0, 48.0), (290.0, 44.0), (268.0, 44.0)],
    // Antarctic Flanking Highways -> Passarela Antártica (256, 292)
    <(double, double)>[(48.0, 168.0), (64.0, 282.0), (136.0, 288.0), (222.0, 292.0), (244.0, 292.0)],
    <(double, double)>[(464.0, 168.0), (448.0, 282.0), (376.0, 288.0), (290.0, 292.0), (268.0, 292.0)],
    // Boreal & Austral Mid-Highland Approaches -> Passarela Boreal (256, 104) & Austral (256, 232)
    <(double, double)>[(48.0, 168.0), (78.0, 112.0), (154.0, 118.0), (222.0, 104.0), (244.0, 104.0)],
    <(double, double)>[(464.0, 168.0), (434.0, 112.0), (358.0, 118.0), (290.0, 104.0), (268.0, 104.0)],
    <(double, double)>[(48.0, 168.0), (78.0, 224.0), (154.0, 218.0), (222.0, 232.0), (244.0, 232.0)],
    <(double, double)>[(464.0, 168.0), (434.0, 224.0), (358.0, 218.0), (290.0, 232.0), (268.0, 232.0)],
  ];

  /// Sovereign Citadel & Bridgehead Basalt Plazas `(cx, cy, radiusCells)` on `512×336`.
  static const List<(double, double, double)> basaltPlazas512 =
      <(double, double, double)>[
    (48.0, 168.0, 7.2),
    (464.0, 168.0, 7.2),
    (240.0, 168.0, 4.2),
    (272.0, 168.0, 4.2),
    (242.0, 44.0, 3.2),
    (270.0, 44.0, 3.2),
    (242.0, 104.0, 3.4),
    (270.0, 104.0, 3.4),
    (242.0, 232.0, 3.4),
    (270.0, 232.0, 3.4),
    (242.0, 292.0, 3.2),
    (270.0, 292.0, 3.2),
  ];

  /// Bakes one `32×32`-cell terrain chunk into [gCanvas] with multi-layer PBR splatting,
  /// anti-tiling macro blends, shoreline rock embankments, ochre roads, basalt plazas & HD decals.
  void bakeTerrainChunkPbr(
    Canvas gCanvas, {
    required int mapW,
    required int mapH,
    required int x0Cell,
    required int y0Cell,
    required int x1Cell,
    required int y1Cell,
    required double refCell,
  }) {
    final worldLeft = x0Cell * refCell;
    final worldTop = y0Cell * refCell;
    final chunkW = (x1Cell - x0Cell) * refCell;
    final chunkH = (y1Cell - y0Cell) * refCell;
    final refW = mapW * refCell;
    final refH = mapH * refCell;
    final worldRect = Rect.fromLTWH(worldLeft, worldTop, chunkW, chunkH);
    final paddedWorld = worldRect.inflate(refCell * 16.0);
    final sxScale = mapW / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = mapH / Earth3021MapLayout.continentalHeight.toDouble();
    final srScale = math.min(sxScale, syScale);

    // 1. Multi-Octave Anti-Tiling PBR Sunlit Meadow Base
    final baseGrad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        Color(0xFF153D25),
        Color(0xFF215833),
        Color(0xFF1B4B30),
        Color(0xFF133829),
      ],
    ).createShader(Rect.fromLTWH(0, 0, refW, refH));
    gCanvas.drawRect(worldRect, Paint()..shader = baseGrad);

    if (_meadowShaderPrimary != null && _meadowShaderSecondary != null) {
      gCanvas.drawRect(
        worldRect,
        Paint()
          ..shader = _meadowShaderPrimary
          ..color = const Color(0xDBFFFFFF),
      );
      // Anti-tiling secondary rotated octave blended smoothly to erase any repeat signature
      gCanvas.drawRect(
        worldRect,
        Paint()
          ..shader = _meadowShaderSecondary
          ..color = const Color(0x52FFFFFF),
      );
      // Warm sunlit directional tint + rich deep-valley shadow contrast
      gCanvas.drawRect(
        worldRect,
        Paint()
          ..shader = baseGrad
          ..color = const Color(0x40FFFFFF),
      );
    }

    // 2. Macro Moisture & Sunlit Glade Color Grading with Soft Radial Feathering (zero hard oval edges!)
    final gladePaint = Paint();
    final gxStart = (x0Cell ~/ 16) * 16;
    final gyStart = (y0Cell ~/ 16) * 16;
    for (var gy = gyStart; gy <= y1Cell + 16; gy += 16) {
      for (var gx = gxStart; gx <= x1Cell + 16; gx += 16) {
        final h = ((gx * 73856093) ^ (gy * 19349663)) & 0xFFFF;
        final cx = (gx + (h & 7) - 3.5) * refCell;
        final cy = (gy + ((h >> 3) & 7) - 3.5) * refCell;
        final rad = (11.0 + (h % 9)) * refCell;
        final ovalRect = Rect.fromCenter(
          center: Offset(cx, cy),
          width: rad * 2.2,
          height: rad * 1.7,
        );
        if (!worldRect.overlaps(ovalRect)) continue;
        final baseColor = (h % 3 == 0)
            ? const Color(0x2884CC16)
            : (h % 3 == 1 ? const Color(0x3016A34A) : const Color(0x30064E3B));
        gladePaint.shader = RadialGradient(
          colors: <Color>[baseColor, baseColor.withValues(alpha: 0.0)],
          stops: const <double>[0.0, 1.0],
        ).createShader(ovalRect);
        gCanvas.drawOval(ovalRect, gladePaint);
      }
    }

    // 3. Organic Rocky Shoreline Embankments along Hydro-Canyon & Lateral Lakes (`ground_shore_rock_pbr.png`)
    final canyonCenterX = mapW * 0.5 * refCell;
    if (worldLeft - refCell * 24.0 <= canyonCenterX &&
        worldLeft + chunkW + refCell * 24.0 >= canyonCenterX) {
      _paintRockyCanyonEmbankment(
        gCanvas,
        mapW: mapW,
        mapH: mapH,
        refCell: refCell,
        sxScale: sxScale,
        syScale: syScale,
        srScale: srScale,
      );
    }
    for (final lake in WaterShaderRenderer.lateralLakes512) {
      final lc = Offset(lake.$1 * sxScale * refCell, lake.$2 * syScale * refCell);
      final rx = lake.$3 * sxScale * refCell;
      final ry = lake.$4 * syScale * refCell;
      final shoreRect = Rect.fromCenter(
        center: lc,
        width: rx * 2.38,
        height: ry * 2.38,
      );
      if (!worldRect.overlaps(shoreRect)) continue;
      final shorePaint = _shoreRockShader != null
          ? (Paint()..shader = _shoreRockShader)
          : (Paint()..color = const Color(0xFF334155));
      gCanvas.drawOval(shoreRect, Paint()..color = const Color(0x551C2B22));
      gCanvas.drawOval(shoreRect.deflate(refCell * 0.5), shorePaint);
      gCanvas.drawOval(
        Rect.fromCenter(center: lc, width: rx * 2.02, height: ry * 2.02),
        Paint()..color = const Color(0xCC0C4A6E),
      );
    }

    // 4. Seamless Organic Scattered & Feathered PBR Rippled Sand Roads (`ground_dirt_road_pbr.png`)
    // Built as unified noise-perturbed left/right edge polygons (ZERO straight cuts, ZERO oval scalloping!)
    final roadHalfW = refCell * 1.65 * math.max(0.65, srScale);
    final vergePaint = Paint()
      ..color = const Color(0x6E8E6E42)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
    final sandCorePaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
    if (_dirtRoadShader != null) {
      sandCorePaint.shader = _dirtRoadShader;
    } else {
      sandCorePaint.color = const Color(0xE0A88252);
    }
    final sandScatterPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8);
    if (_dirtRoadShader != null) {
      sandScatterPaint
        ..shader = _dirtRoadShader
        ..color = const Color(0x9AFFFFFF);
    } else {
      sandScatterPaint.color = const Color(0x88B89260);
    }
    final sandGrainPaint = Paint();
    final grassInvadePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.45;

    final leftPts = <Offset>[];
    final rightPts = <Offset>[];
    final vergeLeftPts = <Offset>[];
    final vergeRightPts = <Offset>[];
    final centerSamples = <(double, double, double, double, double)>[];

    for (var polyIdx = 0; polyIdx < roadPolylines512.length; polyIdx++) {
      final poly = roadPolylines512[polyIdx];
      var minPx = double.infinity;
      var maxPx = double.negativeInfinity;
      var minPy = double.infinity;
      var maxPy = double.negativeInfinity;
      for (final p in poly) {
        final px = p.$1 * sxScale * refCell;
        final py = p.$2 * syScale * refCell;
        if (px < minPx) minPx = px;
        if (px > maxPx) maxPx = px;
        if (py < minPy) minPy = py;
        if (py > maxPy) maxPy = py;
      }
      if (!paddedWorld.overlaps(Rect.fromLTRB(minPx, minPy, maxPx, maxPy))) {
        continue;
      }

      leftPts.clear();
      rightPts.clear();
      vergeLeftPts.clear();
      vergeRightPts.clear();
      centerSamples.clear();

      for (var i = 1; i < poly.length; i++) {
        final x0 = poly[i - 1].$1 * sxScale * refCell;
        final y0 = poly[i - 1].$2 * syScale * refCell;
        final x1 = poly[i].$1 * sxScale * refCell;
        final y1 = poly[i].$2 * syScale * refCell;
        final bend = (i.isEven ? 1.0 : -1.0) * refCell * 1.15;
        final cxCtrl = (x0 + x1) * 0.5;
        final cyCtrl = (y0 + y1) * 0.5 + bend;
        final segLen = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
        final steps = (segLen / (refCell * 0.85)).ceil().clamp(6, 220);

        final startS = i == 1 ? 0 : 1;
        for (var s = startS; s <= steps; s++) {
          final u = s / steps;
          final inv = 1.0 - u;
          final bx = inv * inv * x0 + 2.0 * inv * u * cxCtrl + u * u * x1;
          final by = inv * inv * y0 + 2.0 * inv * u * cyCtrl + u * u * y1;
          final tx = 2.0 * inv * (cxCtrl - x0) + 2.0 * u * (x1 - cxCtrl);
          final ty = 2.0 * inv * (cyCtrl - y0) + 2.0 * u * (y1 - cyCtrl);
          final tLen = math.max(0.001, math.sqrt(tx * tx + ty * ty));
          final nx = -ty / tLen;
          final ny = tx / tLen;

          // Independent multi-octave noise on Left vs Right edges so borders meander organically!
          final nL = 1.0 +
              0.28 * math.sin(bx * 0.023 + by * 0.019 + polyIdx * 1.7) +
              0.16 * math.cos(bx * 0.061 - by * 0.047 + 0.9) +
              0.09 * math.sin(bx * 0.13 + by * 0.11);
          final nR = 1.0 +
              0.28 * math.cos(bx * 0.021 - by * 0.025 + polyIdx * 2.3) +
              0.16 * math.sin(bx * 0.057 + by * 0.053 + 1.4) +
              0.09 * math.cos(bx * 0.12 - by * 0.14);
          final wL = roadHalfW * nL;
          final wR = roadHalfW * nR;

          leftPts.add(Offset(bx + nx * wL, by + ny * wL));
          rightPts.add(Offset(bx - nx * wR, by - ny * wR));
          vergeLeftPts.add(Offset(bx + nx * (wL + refCell * 0.72), by + ny * (wL + refCell * 0.72)));
          vergeRightPts.add(Offset(bx - nx * (wR + refCell * 0.72), by - ny * (wR + refCell * 0.72)));
          if (paddedWorld.contains(Offset(bx, by))) {
            centerSamples.add((bx, by, nx, ny, (wL + wR) * 0.5));
          }
        }
      }

      if (leftPts.length < 2) continue;

      // Pass 1: Unified soft-feathered outer sandy-loam verge polygon
      final vergePath = Path()..moveTo(vergeLeftPts.first.dx, vergeLeftPts.first.dy);
      for (var k = 1; k < vergeLeftPts.length; k++) {
        vergePath.lineTo(vergeLeftPts[k].dx, vergeLeftPts[k].dy);
      }
      for (var k = vergeRightPts.length - 1; k >= 0; k--) {
        vergePath.lineTo(vergeRightPts[k].dx, vergeRightPts[k].dy);
      }
      vergePath.close();
      gCanvas.drawPath(vergePath, vergePaint);

      // Pass 2: Unified continuous rippled-sand PBR road body (ONE seamless polygon — zero oval seams!)
      final sandPath = Path()..moveTo(leftPts.first.dx, leftPts.first.dy);
      for (var k = 1; k < leftPts.length; k++) {
        sandPath.lineTo(leftPts[k].dx, leftPts[k].dy);
      }
      for (var k = rightPts.length - 1; k >= 0; k--) {
        sandPath.lineTo(rightPts[k].dx, rightPts[k].dy);
      }
      sandPath.close();
      gCanvas.drawPath(sandPath, sandCorePaint);

      // Pass 3: Scattered peripheral sand patches, loose sand specks & stray grass blades along margins!
      for (final cs in centerSamples) {
        final bx = cs.$1;
        final by = cs.$2;
        final nx = cs.$3;
        final ny = cs.$4;
        final halfW = cs.$5;
        final h = (((bx * 5.0).round() * 73856093) ^ ((by * 5.0).round() * 19349663)) & 0xFFFF;
        for (var side = -1; side <= 1; side += 2) {
          final sh = (h ^ (side * 2654435761)) & 0xFFFF;
          final dist = halfW * (0.98 + ((sh & 31) / 31.0) * 0.58);
          final sx = bx + nx * dist * side + (((sh >> 5) & 15) - 7.5) * 1.1;
          final sy = by + ny * dist * side + (((sh >> 9) & 15) - 7.5) * 1.1;
          final pr = refCell * (0.18 + ((sh >> 12) & 7) * 0.045);
          // Irregular scattered sand spill blending smoothly into meadow grass
          gCanvas.drawOval(
            Rect.fromCenter(center: Offset(sx, sy), width: pr * 2.1, height: pr * 1.35),
            sandScatterPaint,
          );
          // Fine loose sand specks further outward into the grass
          for (var g = 0; g < 2; g++) {
            final gh = (sh + g * 911) & 0xFF;
            final gx2 = sx + nx * side * refCell * (0.28 + (gh & 15) * 0.03) + ((gh >> 4) - 8) * 1.1;
            final gy2 = sy + ny * side * refCell * (0.28 + (gh & 15) * 0.03) - ((gh >> 4) - 8) * 0.9;
            sandGrainPaint.color = g == 0 ? const Color(0x8CD6B480) : const Color(0x709C7948);
            gCanvas.drawCircle(Offset(gx2, gy2), 1.3 + (gh & 3) * 0.65, sandGrainPaint);
          }
          // Occasional emerald grass tuft encroaching softly onto the sand margin
          if ((sh % 2) == 0) {
            final gbx = bx + nx * (halfW * 0.90) * side;
            final gby = by + ny * (halfW * 0.90) * side;
            grassInvadePaint.color = (sh & 4) == 0
                ? const Color(0x98207436)
                : const Color(0x88359642);
            gCanvas.drawLine(
              Offset(gbx, gby),
              Offset(gbx - nx * side * 3.5 + 1.4, gby - 4.8),
              grassInvadePaint,
            );
            gCanvas.drawLine(
              Offset(gbx + 2.0, gby + 0.6),
              Offset(gbx + 3.4, gby - 3.6),
              grassInvadePaint,
            );
          }
        }
      }
    }

    // 5. Weathered Basalt/Titanium Octagonal Sovereign Plazas & Bridgeheads (`ground_basalt_citadel_pbr.png`)
    final padApron = Paint()..color = const Color(0x6E5B4934);
    final padRim = Paint()..color = const Color(0xEE18222F);
    final padSurface = _basaltShader != null
        ? (Paint()..shader = _basaltShader)
        : (Paint()..color = const Color(0xEE2B3645));
    final padStroke = Paint()
      ..color = const Color(0x6694A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final padVeinLine = Paint()
      ..color = const Color(0x5200E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final octPath = Path();

    for (final plaza in basaltPlazas512) {
      final pc = Offset(plaza.$1 * sxScale * refCell, plaza.$2 * syScale * refCell);
      final rad = plaza.$3 * srScale * refCell;
      if (!worldRect.overlaps(Rect.fromCircle(center: pc, radius: rad * 1.5))) {
        continue;
      }
      final apronRect = Rect.fromCenter(
        center: pc,
        width: rad * 2.65,
        height: rad * 2.15,
      );
      padApron.shader = RadialGradient(
        colors: const <Color>[
          Color(0x885B4934),
          Color(0x485B4934),
          Color(0x005B4934),
        ],
        stops: const <double>[0.45, 0.76, 1.0],
      ).createShader(apronRect);
      gCanvas.drawOval(apronRect, padApron);
      void drawOct(double s, Paint paint) {
        octPath.reset();
        for (var k = 0; k < 8; k++) {
          final a = math.pi * 0.125 + k * (math.pi * 0.25);
          final ox = pc.dx + math.cos(a) * rad * s;
          final oy = pc.dy + math.sin(a) * rad * s * 0.80;
          if (k == 0) {
            octPath.moveTo(ox, oy);
          } else {
            octPath.lineTo(ox, oy);
          }
        }
        octPath.close();
        gCanvas.drawPath(octPath, paint);
      }

      drawOct(1.06, padRim);
      drawOct(0.98, padSurface);
      drawOct(0.98, padStroke);
      drawOct(0.66, padVeinLine);
    }

    // 6. HD Ground Details Atlas Decals (Mossy Boulders, Crystal Outcrops, 3021 Plates, Wildflowers, Roots)
    final detImg = detailsAtlasImage;
    final canyonMinX = (234.0 * sxScale).floor();
    final canyonMaxX = (278.0 * sxScale).ceil();
    final startGy = math.max(4, (y0Cell ~/ 5) * 5 + 2);
    final endGy = math.min(mapH - 5, y1Cell + 2);
    final startGx = math.max(4, (x0Cell ~/ 5) * 5 + 2);
    final endGx = math.min(mapW - 5, x1Cell + 2);
    final decalPaint = Paint()..filterQuality = FilterQuality.low;

    for (var gy = startGy; gy <= endGy; gy += 5) {
      for (var gx = startGx; gx <= endGx; gx += 5) {
        if (gx >= canyonMinX && gx <= canyonMaxX) continue;
        final h = ((gx * 92837111) ^ (gy * 689287499)) & 0xFFFF;
        if (h % 4 != 0) continue;
        if (_isNearBasaltPlazaOrLake(gx / math.max(0.01, sxScale), gy / math.max(0.01, syScale))) {
          continue;
        }
        final sx = (gx + ((h & 0xFF) / 255.0 - 0.5) * 2.4) * refCell;
        final sy = (gy + (((h >> 8) & 0xFF) / 255.0 - 0.5) * 2.4) * refCell;

        if (detImg != null) {
          // Pick decal: boulders/stones/flowers more frequent, crystals & 3021 plates rarer
          final roll = (h >> 4) % 16;
          final decalIdx = switch (roll) {
            0 || 1 || 2 => 0, // mossy boulder
            3 || 4 || 5 => 4, // smooth river stones
            6 || 7 || 8 => 6, // wildflowers
            9 || 10 => 7, // exposed roots
            11 || 12 => 3, // soil crack
            13 => 2, // 3021 weathered plate
            14 => 1, // cyan quartz crystal
            _ => 5, // golden amber crystal
          };
          final sz = refCell * (1.25 + ((h >> 10) % 4) * 0.22);
          gCanvas.drawImageRect(
            detImg,
            _detailSrcPool[decalIdx],
            Rect.fromCenter(center: Offset(sx, sy), width: sz, height: sz),
            decalPaint,
          );
        } else {
          // Headless fallback pebble
          gCanvas.drawCircle(
            Offset(sx, sy),
            refCell * 0.25,
            Paint()..color = const Color(0xCC475569),
          );
        }
      }
    }
  }

  void _paintRockyCanyonEmbankment(
    Canvas gCanvas, {
    required int mapW,
    required int mapH,
    required double refCell,
    required double sxScale,
    required double syScale,
    required double srScale,
  }) {
    final path = Path();
    for (var s = 0; s <= 64; s++) {
      final yCell = 4.0 + (328.0 * s) / 64.0;
      final meander = math.sin((yCell - 168.0) * 0.048) * 2.8 +
          math.cos((yCell - 84.0) * 0.095) * 1.15;
      final px = (256.0 + meander) * sxScale * refCell;
      final py = yCell * syScale * refCell;
      if (s == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    final shoreWidth = 22.0 * srScale * refCell;
    final vergePaint = Paint()
      ..color = const Color(0x701B2922)
      ..style = PaintingStyle.stroke
      ..strokeWidth = shoreWidth * 1.18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rockPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = shoreWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (_shoreRockShader != null) {
      rockPaint.shader = _shoreRockShader;
    } else {
      rockPaint.color = const Color(0xEE2B3A42);
    }
    final bedPaint = Paint()
      ..color = const Color(0xDD06263A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = shoreWidth * 0.72
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    gCanvas.drawPath(path, vergePaint);
    gCanvas.drawPath(path, rockPaint);
    gCanvas.drawPath(path, bedPaint);
  }

  Uint8List? _grassExclusionBits;

  /// Lazily builds a compact `21.5 KB` `O(1)` bitset over `512×336` marking all 10 dirt roads
  /// (including quadratic Bezier bends), 12 basalt plazas, 4 lateral lakes, the Hydro-Canyon,
  /// and all 5 bridges so living grass tufts & meadow decals NEVER spawn on roads, water, or decks!
  Uint8List _ensureGrassExclusionBits() {
    final existing = _grassExclusionBits;
    if (existing != null) return existing;

    const w = Earth3021MapLayout.continentalWidth; // 512
    const h = Earth3021MapLayout.continentalHeight; // 336
    final bits = Uint8List((w * h + 7) >> 3);

    void markDisc(double cx, double cy, double rx, double ry) {
      final minX = (cx - rx).floor().clamp(0, w - 1);
      final maxX = (cx + rx).ceil().clamp(0, w - 1);
      final minY = (cy - ry).floor().clamp(0, h - 1);
      final maxY = (cy + ry).ceil().clamp(0, h - 1);
      final invRx = 1.0 / math.max(0.5, rx);
      final invRy = 1.0 / math.max(0.5, ry);
      for (var y = minY; y <= maxY; y++) {
        final dy = (y - cy) * invRy;
        final dy2 = dy * dy;
        final row = y * w;
        for (var x = minX; x <= maxX; x++) {
          final dx = (x - cx) * invRx;
          if (dx * dx + dy2 <= 1.0) {
            final idx = row + x;
            bits[idx >> 3] |= 1 << (idx & 7);
          }
        }
      }
    }

    // 1. All 12 Basalt Citadel & Bridgehead Plazas
    for (final p in basaltPlazas512) {
      markDisc(p.$1, p.$2, p.$3 + 2.2, p.$3 + 2.2);
    }
    // 2. All 4 Symmetric Highland Lateral Crystal Lakes
    for (final lake in WaterShaderRenderer.lateralLakes512) {
      markDisc(lake.$1, lake.$2, lake.$3 + 2.5, lake.$4 + 2.5);
    }
    // 3. Hydro-Canyon & 5 Bridges (`x in 238..274`)
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 238; x <= 274; x++) {
        final idx = row + x;
        bits[idx >> 3] |= 1 << (idx & 7);
      }
    }
    // 4. All 10 Tactical Ochre Dirt Roads (matching quadratic Bezier path in `bakeTerrainChunkPbr`)
    for (final poly in roadPolylines512) {
      for (var i = 1; i < poly.length; i++) {
        final x0 = poly[i - 1].$1;
        final y0 = poly[i - 1].$2;
        final x1 = poly[i].$1;
        final y1 = poly[i].$2;
        final cx = (x0 + x1) * 0.5;
        final cy = (y0 + y1) * 0.5 + (i.isEven ? 0.95 : -0.95);
        final dist = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
        final steps = math.max(8, (dist * 0.75).ceil());
        for (var s = 0; s <= steps; s++) {
          final t = s / steps;
          final omt = 1.0 - t;
          final px = omt * omt * x0 + 2.0 * omt * t * cx + t * t * x1;
          final py = omt * omt * y0 + 2.0 * omt * t * cy + t * t * y1;
          markDisc(px, py, 2.8, 2.8);
        }
      }
    }

    _grassExclusionBits = bits;
    return bits;
  }

  /// Lazy `O(1)` `512×336` surface material raster (`0=grass, 1=dirt, 2=stone, 3=water`).
  Uint8List? _surfaceBiomeGrid512;

  Uint8List _ensureSurfaceBiomeGrid512() {
    final existing = _surfaceBiomeGrid512;
    if (existing != null) return existing;

    const w = Earth3021MapLayout.continentalWidth;
    const h = Earth3021MapLayout.continentalHeight;
    final grid = Uint8List(w * h); // 0 = grass by default

    void stampDisc(double cx, double cy, double rx, double ry, int val) {
      final minX = math.max(0, (cx - rx).floor());
      final maxX = math.min(w - 1, (cx + rx).ceil());
      final minY = math.max(0, (cy - ry).floor());
      final maxY = math.min(h - 1, (cy + ry).ceil());
      final invRx = 1.0 / math.max(0.5, rx);
      final invRy = 1.0 / math.max(0.5, ry);
      for (var y = minY; y <= maxY; y++) {
        final dy = (y - cy) * invRy;
        final dy2 = dy * dy;
        final row = y * w;
        for (var x = minX; x <= maxX; x++) {
          final dx = (x - cx) * invRx;
          if (dx * dx + dy2 <= 1.0) {
            grid[row + x] = val;
          }
        }
      }
    }

    // 1. Ochre dirt roads (`1 = dirt`)
    for (final poly in roadPolylines512) {
      for (var i = 1; i < poly.length; i++) {
        final x0 = poly[i - 1].$1;
        final y0 = poly[i - 1].$2;
        final x1 = poly[i].$1;
        final y1 = poly[i].$2;
        final cx = (x0 + x1) * 0.5;
        final cy = (y0 + y1) * 0.5 + (i.isEven ? 0.95 : -0.95);
        final dist = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
        final steps = math.max(8, (dist * 0.75).ceil());
        for (var s = 0; s <= steps; s++) {
          final t = s / steps;
          final omt = 1.0 - t;
          final px = omt * omt * x0 + 2.0 * omt * t * cx + t * t * x1;
          final py = omt * omt * y0 + 2.0 * omt * t * cy + t * t * y1;
          stampDisc(px, py, 2.7, 2.7, CraterBiomeSurface.dirt.index);
        }
      }
    }

    // 2. Basalt Citadel & Bridgehead Stone Plazas (`2 = stone`)
    for (final p in basaltPlazas512) {
      stampDisc(p.$1, p.$2, p.$3 + 1.4, p.$3 + 1.4, CraterBiomeSurface.stone.index);
    }

    // 3. Hydro-Canyon (`3 = water`), with the 5 Steel-Stone Bridges stamped as `2 = stone`
    for (var y = 0; y < h; y++) {
      final row = y * w;
      final onBridge =
          (y >= 158 && y <= 178) ||
          (y >= 62 && y <= 80) ||
          (y >= 256 && y <= 274) ||
          (y >= 18 && y <= 34) ||
          (y >= 302 && y <= 318);
      final val = onBridge
          ? CraterBiomeSurface.stone.index
          : CraterBiomeSurface.water.index;
      for (var x = 242; x <= 270; x++) {
        grid[row + x] = val;
      }
    }

    // 4. Lateral Highland Crystal Lakes (`3 = water`)
    for (final lake in WaterShaderRenderer.lateralLakes512) {
      stampDisc(lake.$1, lake.$2, lake.$3, lake.$4, CraterBiomeSurface.water.index);
    }

    _surfaceBiomeGrid512 = grid;
    return grid;
  }

  /// Strict `O(1)` surface lookup (single `Uint8List` read) returning `grass`, `dirt`, `stone`, or `water`
  /// for any world cell `(wx, wy)` on any map scale (`64×42`, `256×168`, or `512×336`).
  CraterBiomeSurface surfaceBiomeAtWorld(
    double wx,
    double wy, {
    int mapWidth = Earth3021MapLayout.continentalWidth,
    int mapHeight = Earth3021MapLayout.continentalHeight,
  }) {
    final sx = Earth3021MapLayout.continentalWidth / math.max(1, mapWidth);
    final sy = Earth3021MapLayout.continentalHeight / math.max(1, mapHeight);
    final x512 = (wx * sx).floor().clamp(0, Earth3021MapLayout.continentalWidth - 1);
    final y336 = (wy * sy).floor().clamp(0, Earth3021MapLayout.continentalHeight - 1);
    final grid = _ensureSurfaceBiomeGrid512();
    return CraterBiomeSurface
        .values[grid[y336 * Earth3021MapLayout.continentalWidth + x512]];
  }

  /// `O(1)` lookup returning `true` if cell `(x512, y336)` lies on any road, plaza, lake, canyon, or bridge.
  bool isCellGrassExcluded512(int x512, int y336) {
    if (x512 < 0 ||
        x512 >= Earth3021MapLayout.continentalWidth ||
        y336 < 0 ||
        y336 >= Earth3021MapLayout.continentalHeight) {
      return true;
    }
    final bits = _ensureGrassExclusionBits();
    final idx = y336 * Earth3021MapLayout.continentalWidth + x512;
    return (bits[idx >> 3] & (1 << (idx & 7))) != 0;
  }

  bool _isNearBasaltPlazaOrLake(double x512, double y336) =>
      isCellGrassExcluded512(x512.round(), y336.round());

  /// Module 7: Batched Zero-GC `Canvas.drawAtlas` Living Multi-Layer Grass Tufts with `WindFieldDP` Sway!
  /// Renders strictly inside the visible viewport (`O(V_viewport)`), never on water, bridges, plazas, or roads.
  void renderLivingGrassOverlay(
    Canvas canvas, {
    required int mapW,
    required int mapH,
    required double cellSize,
    required Offset cameraOriginPx,
    required Size viewportPx,
    required double visualTime,
    required WindFieldDP windField,
  }) {
    final atlas = grassAtlasImage;
    if (atlas == null || cellSize < 10.0) return;

    final sxScale = mapW / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = mapH / Earth3021MapLayout.continentalHeight.toDouble();

    final minCx = (cameraOriginPx.dx / cellSize).floor().clamp(2, mapW - 3);
    final maxCx = ((cameraOriginPx.dx + viewportPx.width) / cellSize)
        .ceil()
        .clamp(2, mapW - 3);
    final minCy = (cameraOriginPx.dy / cellSize).floor().clamp(2, mapH - 3);
    final maxCy = ((cameraOriginPx.dy + viewportPx.height) / cellSize)
        .ceil()
        .clamp(2, mapH - 3);

    // Adaptive LOD stride keeps drawAtlas <= 1024 tufts even when zoomed far out (`cellSize == 12`)
    final stride = cellSize < 18.0 ? 5 : (cellSize < 28.0 ? 3 : 2);
    final canyonMinX = (238.0 * sxScale).floor();
    final canyonMaxX = (274.0 * sxScale).ceil();

    var count = 0;
    final baseScale = (cellSize * 0.92) / 126.0;

    final startCy = (minCy ~/ stride) * stride;
    final startCx = (minCx ~/ stride) * stride;

    for (var cy = startCy; cy <= maxCy && count < _maxVisibleTufts; cy += stride) {
      if (cy < 2 || cy >= mapH - 2) continue;
      for (var cx = startCx; cx <= maxCx && count < _maxVisibleTufts; cx += stride) {
        if (cx < 2 || cx >= mapW - 2) continue;
        if (cx >= canyonMinX && cx <= canyonMaxX) continue;
        final h = ((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF;
        if (h % 3 == 0) continue;

        final x512 = (cx / math.max(0.01, sxScale)).round();
        final y336 = (cy / math.max(0.01, syScale)).round();
        if (isCellGrassExcluded512(x512, y336)) continue;

        final wx = (cx + ((h & 0xFF) / 255.0 - 0.5) * 1.45) * cellSize;
        final wy = (cy + (((h >> 8) & 0xFF) / 255.0 - 0.5) * 1.45) * cellSize;

        // Pick one of 8 HD grass/fern/wildflower/clover variations
        final variant = (h >> 2) & 7;
        final src = _grassSrcPool[variant];

        // Organic wind sway tilt angle driven by WindFieldDP (in radians, anchored at tuft base!)
        final swayPx = windField.sampleSwayPxAtCell(cx, cy);
        final wave = math.sin(visualTime * 2.1 + cx * 0.22 + cy * 0.14) * 0.04;
        final rot = (swayPx * 0.032 + wave).clamp(-0.22, 0.22);
        final tuftScale = baseScale * (0.78 + ((h >> 6) & 3) * 0.14);

        final scos = math.cos(rot) * tuftScale;
        final ssin = math.sin(rot) * tuftScale;
        // Anchor at bottom center (63, 114) of each 126x126 sprite cell
        const ax = 63.0;
        const ay = 114.0;
        final tx = wx - scos * ax + ssin * ay;
        final ty = wy - ssin * ax - scos * ay;

        final o = count * 4;
        _atlasRects[o] = src.left;
        _atlasRects[o + 1] = src.top;
        _atlasRects[o + 2] = src.right;
        _atlasRects[o + 3] = src.bottom;

        _atlasTransforms[o] = scos;
        _atlasTransforms[o + 1] = ssin;
        _atlasTransforms[o + 2] = tx;
        _atlasTransforms[o + 3] = ty;
        count++;
      }
    }

    if (count > 0) {
      canvas.drawRawAtlas(
        atlas,
        Float32List.sublistView(_atlasTransforms, 0, count * 4),
        Float32List.sublistView(_atlasRects, 0, count * 4),
        null,
        null,
        null,
        _atlasPaint,
      );
    }
  }

  /// Module 6: Subtle real-time drifting atmospheric cloud shadows over the mega-continent (`O(1)`!).
  void renderCloudShadowsOverlay(
    Canvas canvas, {
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    required double cellSize,
    required double visualTime,
  }) {
    final stridePx = cellSize * 46.0;
    if (stridePx < 120.0) return;
    final driftX = visualTime * cellSize * 0.85;
    final driftY = visualTime * cellSize * 0.32;
    final minIx = ((cullLeft - driftX) / stridePx).floor() - 1;
    final maxIx = ((cullRight - driftX) / stridePx).ceil() + 1;
    final minIy = ((cullTop - driftY) / stridePx).floor() - 1;
    final maxIy = ((cullBottom - driftY) / stridePx).ceil() + 1;

    for (var iy = minIy; iy <= maxIy; iy++) {
      for (var ix = minIx; ix <= maxIx; ix++) {
        final h = ((ix * 92837111) ^ (iy * 689287499)) & 0xFF;
        if (h % 3 != 0) continue;
        final cx = ix * stridePx + driftX + (h & 15) * cellSize;
        final cy = iy * stridePx + driftY + ((h >> 4) & 15) * cellSize;
        final rw = (18.0 + (h % 10)) * cellSize;
        final rh = rw * 0.56;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: rw, height: rh),
          _cloudShadowPaint,
        );
      }
    }
  }

  /// Module 8: Sculpted 2.5D/3D Pre-Rendered Botanical Tree Renderer (`trees_3021_hd_atlas.png`).
  /// Deterministically picks species `[0=Oak, 1=Pine, 2=Canopy]` or `[3=Damaged Stump]` at `<35% HP`,
  /// renders SE canopy ground shadow, and applies root-anchored `WindFieldDP` crown sway!
  /// Returns `true` if rendered via HD botanical atlas, `false` to fall back to procedural model.
  bool renderTree25D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required int seedKey,
    required double hpRatio,
    required double visualTime,
    required double windDx,
  }) {
    final atlas = treesAtlasImage;
    if (atlas == null) return false;

    final h = ((seedKey * 2654435761) ^ (seedKey >> 7)) & 0xFFFF;
    final isSeverelyDamaged = hpRatio < 0.35;
    final isModeratelyDamaged = hpRatio < 0.65 && !isSeverelyDamaged;
    final speciesIdx = isSeverelyDamaged ? 3 : (h % 3);
    final flipX = ((h >> 3) & 1) == 1;
    final sizeJitter = 0.88 + ((h >> 5) & 3) * 0.09;

    // Proportional world footprint so trees feel monumental yet crisp around squads
    final treeSize = radius * (speciesIdx == 1 ? 4.35 : 4.05) * sizeJitter;

    // 1. Directional SE canopy ground shadow (matches NW zenith sun of all 3D units!)
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx + radius * 0.42,
      cy: cy + radius * 0.28,
      width: isSeverelyDamaged ? treeSize * 0.48 : treeSize * 0.84,
      depth: isSeverelyDamaged ? treeSize * 0.32 : treeSize * 0.58,
      altitudeZ: isSeverelyDamaged ? 2.0 : 5.5,
      alpha: isSeverelyDamaged ? 0.32 : 0.42,
    );

    // 2. Root-anchored subtle horizontal crown skew synchronized to `WindFieldDP`!
    final swayAmt = isSeverelyDamaged
        ? 0.0
        : (math.sin(visualTime * 1.45 + (h & 31) * 0.3) * 0.028 +
                windDx * 0.014)
            .clamp(-0.085, 0.085);

    canvas.save();
    // Translate origin to exact root base `(cx, cy + radius * 0.35)` so roots stay locked to earth!
    canvas.translate(cx, cy + radius * 0.35);
    _treeSkewMatrix[0] = flipX ? -1.0 : 1.0;
    _treeSkewMatrix[4] = -swayAmt; // horizontal shear increases linearly with negative Y (height above roots!)
    canvas.transform(_treeSkewMatrix);

    final dst = Rect.fromLTWH(
      -treeSize * 0.50,
      -treeSize * 0.94,
      treeSize,
      treeSize,
    );
    _treePaint.colorFilter = isModeratelyDamaged
        ? const ColorFilter.mode(Color(0x36D97706), BlendMode.srcATop)
        : null;
    canvas.drawImageRect(atlas, _treeSrcPool[speciesIdx], dst, _treePaint);
    _treePaint.colorFilter = null;
    canvas.restore();
    return true;
  }
}
