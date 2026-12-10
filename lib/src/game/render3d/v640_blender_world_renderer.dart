import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'iso_volumetric_primitives.dart';

class _V640SpriteEntry {
  final int sheetIndex; // 0 = mountains, 1 = nature, 2 = structures
  final Rect srcRect;
  final double anchorX;
  final double anchorY;
  final double orthoSpanCells;

  const _V640SpriteEntry({
    required this.sheetIndex,
    required this.srcRect,
    required this.anchorX,
    required this.anchorY,
    this.orthoSpanCells = 2.0,
  });
}

/// High-precision Zero-GC renderer for Blender `3.6.23` (`v6.4.0`) world & architectural assets:
/// - **2 Buildable 3D Tactical Mountains** (`mountain_west_bastion`, `mountain_east_monolith`)
/// - **3D Geological Fissures** replacing 100% of painted vein lines via `O(1)` CSR chunks + single-batch `Canvas.drawRawAtlas`
/// - **2-Pass Flowering Tall Stealth Brush** (`brush_base` + wind-swaying `brush_canopy`)
/// - **6 Permanent `[Q]` Ability Craters** (`crater_q_<fac>`)
/// - **18 Sculpted Defense Crystals, Monumental Citadels & Tall 360° Rotating Defense Towers**
class V640BlenderWorldRenderer {
  V640BlenderWorldRenderer._();

  static final V640BlenderWorldRenderer instance =
      V640BlenderWorldRenderer._();

  static const String manifestAssetPath =
      'assets/atlases/v640_world_and_structures_manifest.json';

  static const Set<String> _handledStructureIds = <String>{
    'str_crystal_solar',
    'str_crystal_axiom',
    'str_crystal_cyborg',
    'str_crystal_alien',
    'str_crystal_gaia',
    'str_crystal_virus',
    'bas_solar',
    'bas_axiom',
    'bas_cyborg',
    'bas_alien',
    'bas_gaia',
    'bas_virus',
    'wep_solar',
    'wep_axiom',
    'wep_cyborg',
    'wep_alien',
    'wep_gaia',
    'wep_virus',
  };

  static const List<String> _factionSuffixes = <String>[
    'solar',
    'axiom',
    'cyborg',
    'alien',
    'gaia',
    'virus',
  ];

  // Deterministic 7-cluster layout inside each circular tall stealth brush
  static const List<(double dxFactor, double dyFactor, double scaleFactor)>
      _brushTufts = <(double, double, double)>[
    (0.00, 0.00, 1.48),
    (-0.46, -0.28, 1.10),
    (0.46, -0.26, 1.08),
    (-0.56, 0.16, 1.12),
    (0.54, 0.18, 1.10),
    (-0.22, 0.48, 1.06),
    (0.26, 0.44, 1.06),
  ];

  ui.Image? _mountainsImage;
  ui.Image? _natureImage;
  ui.Image? _structuresImage;
  bool _isLoading = false;
  Future<void>? _loadFuture;

  final Map<String, _V640SpriteEntry> _entries = <String, _V640SpriteEntry>{};

  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _shadowPaint = Paint()..color = const Color(0x66020617);
  final Paint _auraPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.65;
  final Paint _craterPulsePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.85;

  // O(1) CSR spatial chunk index for Blender 3D geological fissures
  static const int _chunkSizeCells = 16;
  static const int _maxFissureBatch = 512;
  int _cachedMapW = -1;
  int _cachedMapH = -1;
  bool _cachedLandmarks = false;
  int _chunkCols = 0;
  int _chunkRows = 0;
  Int32List _chunkStart = Int32List(0);
  Int32List _chunkCount = Int32List(0);
  Float32List _fissureX = Float32List(0);
  Float32List _fissureY = Float32List(0);
  Float32List _fissureRot = Float32List(0);
  Float32List _fissureScale = Float32List(0);
  Uint8List _fissureVariant = Uint8List(0);

  // Zero-GC pre-allocated scratch buffers for Canvas.drawRawAtlas
  final Float32List _atlasRst = Float32List(_maxFissureBatch * 4);
  final Float32List _atlasRects = Float32List(_maxFissureBatch * 4);

  bool get isLoaded =>
      _mountainsImage != null &&
      _natureImage != null &&
      _structuresImage != null &&
      _entries.isNotEmpty;

  /// True for the 18 v6.4.0 Blender structures (`6` Crystals, `6` Citadels, `6` Defense Towers).
  /// Intentionally excludes `wep_*_siege_colossus` (which renders via `V600BlenderArsenalRenderer`).
  bool hasStructure(String specId) => _handledStructureIds.contains(specId);

  /// Preloads the 3 Blender `v6.4.0` sprite sheets asynchronously and idempotently (WebAssembly-safe).
  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    if (_isLoading && _loadFuture != null) return _loadFuture!;
    _isLoading = true;
    _loadFuture = _performLoad();
    return _loadFuture!;
  }

  Future<void> _performLoad() async {
    try {
      final rawManifest = await rootBundle.loadString(manifestAssetPath);
      final map = jsonDecode(rawManifest) as Map<String, dynamic>;
      final sheets =
          (map['sheets'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

      final mountainsPath = (sheets['mountains']?['assetPath'] as String?) ??
          'assets/atlases/v640/world_mountains_v640_sheet.png';
      final naturePath = (sheets['nature']?['assetPath'] as String?) ??
          'assets/atlases/v640/world_nature_craters_v640_sheet.png';
      final structuresPath = (sheets['structures']?['assetPath'] as String?) ??
          'assets/atlases/v640/structures_v640_sheet.png';

      final images = await Future.wait<ui.Image>(<Future<ui.Image>>[
        _decodeBundledImage(mountainsPath),
        _decodeBundledImage(naturePath),
        _decodeBundledImage(structuresPath),
      ]);

      final parsed = <String, _V640SpriteEntry>{};
      final rawEntries =
          (map['entries'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      for (final kv in rawEntries.entries) {
        final v = kv.value as Map<String, dynamic>;
        final sheetName = (v['sheet'] as String?) ?? 'structures';
        final sheetIndex = switch (sheetName) {
          'mountains' => 0,
          'nature' => 1,
          _ => 2,
        };
        final row = (v['row'] as num).toInt();
        final col = (v['col'] as num).toInt();
        final fw = (v['frameW'] as num).toDouble();
        final fh = (v['frameH'] as num).toDouble();
        parsed[kv.key] = _V640SpriteEntry(
          sheetIndex: sheetIndex,
          srcRect: Rect.fromLTWH(col * fw, row * fh, fw, fh),
          anchorX: (v['anchorX'] as num?)?.toDouble() ?? 0.5,
          anchorY: (v['anchorY'] as num?)?.toDouble() ?? 0.5,
          orthoSpanCells: (v['orthoSpanCells'] as num?)?.toDouble() ?? 2.0,
        );
      }

      _entries
        ..clear()
        ..addAll(parsed);
      _mountainsImage = images[0];
      _natureImage = images[1];
      _structuresImage = images[2];
    } catch (_) {
      // Headless unit tests or fallback mode gracefully use existing procedural 3D
    } finally {
      _isLoading = false;
    }
  }

  Future<ui.Image> _decodeBundledImage(String assetPath) async {
    final byteData = await rootBundle.load(assetPath);
    final bytes = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final codec = await ui.instantiateImageCodecFromBuffer(buffer);
      try {
        final frame = await codec.getNextFrame();
        return frame.image;
      } finally {
        codec.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  /// Installs synthetic sheet images in tests without loading disk bundles.
  @visibleForTesting
  void installForTest({
    required ui.Image mountainsImage,
    required ui.Image natureImage,
    required ui.Image structuresImage,
  }) {
    _mountainsImage = mountainsImage;
    _natureImage = natureImage;
    _structuresImage = structuresImage;
    _entries
      ..clear()
      ..addEntries(_buildDefaultManifestEntries().entries);
  }

  @visibleForTesting
  void resetForTest() {
    _mountainsImage = null;
    _natureImage = null;
    _structuresImage = null;
    _isLoading = false;
    _loadFuture = null;
    _entries.clear();
    _cachedMapW = -1;
    _cachedMapH = -1;
  }

  Map<String, _V640SpriteEntry> _buildDefaultManifestEntries() {
    final map = <String, _V640SpriteEntry>{
      'mountain_west_bastion': const _V640SpriteEntry(
        sheetIndex: 0,
        srcRect: Rect.fromLTWH(0, 0, 768, 576),
        anchorX: 0.5,
        anchorY: 0.5,
        orthoSpanCells: 26.4,
      ),
      'mountain_east_monolith': const _V640SpriteEntry(
        sheetIndex: 0,
        srcRect: Rect.fromLTWH(768, 0, 768, 576),
        anchorX: 0.5,
        anchorY: 0.5,
        orthoSpanCells: 26.4,
      ),
      'brush_base': const _V640SpriteEntry(
        sheetIndex: 1,
        srcRect: Rect.fromLTWH(4 * 256.0, 0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.5,
      ),
      'brush_canopy': const _V640SpriteEntry(
        sheetIndex: 1,
        srcRect: Rect.fromLTWH(5 * 256.0, 0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.56,
      ),
    };
    for (var i = 0; i < 4; i++) {
      map['fissure_$i'] = _V640SpriteEntry(
        sheetIndex: 1,
        srcRect: Rect.fromLTWH(i * 256.0, 0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.5,
      );
    }
    for (var r = 0; r < _factionSuffixes.length; r++) {
      final fac = _factionSuffixes[r];
      map['crater_q_$fac'] = _V640SpriteEntry(
        sheetIndex: 1,
        srcRect: Rect.fromLTWH(r * 256.0, 256.0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.5,
      );
      map['str_crystal_$fac'] = _V640SpriteEntry(
        sheetIndex: 2,
        srcRect: Rect.fromLTWH(0, r * 256.0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.69,
      );
      map['bas_$fac'] = _V640SpriteEntry(
        sheetIndex: 2,
        srcRect: Rect.fromLTWH(256.0, r * 256.0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.69,
      );
      map['wep_${fac}_base'] = _V640SpriteEntry(
        sheetIndex: 2,
        srcRect: Rect.fromLTWH(512.0, r * 256.0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.72,
      );
      map['wep_${fac}_turret'] = _V640SpriteEntry(
        sheetIndex: 2,
        srcRect: Rect.fromLTWH(768.0, r * 256.0, 256, 256),
        anchorX: 0.5,
        anchorY: 0.5,
      );
    }
    return map;
  }

  void _ensureFissureIndex(SimulationWorld world) {
    final w = world.mapWidth;
    final h = world.mapHeight;
    final landmarks = world.hasTacticalLandmarks;
    if (_cachedMapW == w &&
        _cachedMapH == h &&
        _cachedLandmarks == landmarks) {
      return;
    }
    _cachedMapW = w;
    _cachedMapH = h;
    _cachedLandmarks = landmarks;

    _chunkCols = (w + _chunkSizeCells - 1) ~/ _chunkSizeCells;
    _chunkRows = (h + _chunkSizeCells - 1) ~/ _chunkSizeCells;
    final totalChunks = _chunkCols * _chunkRows;
    _chunkStart = Int32List(totalChunks);
    _chunkCount = Int32List(totalChunks);

    if (!landmarks) {
      _fissureX = Float32List(0);
      _fissureY = Float32List(0);
      _fissureRot = Float32List(0);
      _fissureScale = Float32List(0);
      _fissureVariant = Uint8List(0);
      return;
    }

    final scaleX = w / Earth3021MapLayout.continentalWidth;
    final scaleY = h / Earth3021MapLayout.continentalHeight;

    final sxList = <double>[];
    final syList = <double>[];
    final rotList = <double>[];
    final scList = <double>[];
    final varList = <int>[];
    final chunkList = <int>[];

    var hashSeed = 0x5A17C0DE;
    for (var segIdx = 0;
        segIdx < Earth3021MapLayout.veinSegments.length;
        segIdx++) {
      final seg = Earth3021MapLayout.veinSegments[segIdx];
      final pts = seg.waypoints;
      for (var p = 0; p + 1 < pts.length; p++) {
        final x0 = pts[p].$1 * scaleX;
        final y0 = pts[p].$2 * scaleY;
        final x1 = pts[p + 1].$1 * scaleX;
        final y1 = pts[p + 1].$2 * scaleY;
        final dx = x1 - x0;
        final dy = y1 - y0;
        final segLen = math.sqrt(dx * dx + dy * dy);
        if (segLen < 1.5) continue;

        final angle = math.atan2(dy, dx);
        final nx = -dy / segLen;
        final ny = dx / segLen;
        const stepCells = 4.1;
        final count = math.max(1, (segLen / stepCells).round());
        for (var k = 0; k < count; k++) {
          final frac = (k + 0.5) / count;
          hashSeed = ((hashSeed * 1664525) + 1013904223) & 0x7FFFFFFF;
          final jitterNorm = ((hashSeed & 0xFF) / 255.0) - 0.5;
          final px = x0 + dx * frac + nx * jitterNorm * 0.72;
          final py = y0 + dy * frac + ny * jitterNorm * 0.72;
          final gx = px.floor();
          final gy = py.floor();
          if (gx < 1 || gx >= w - 1 || gy < 1 || gy >= h - 1) continue;

          // Keep sculpted mountain slopes/summits and crystal water basins free of flat vein fissures
          if (world.terrainElevationMilliAtCell(gx, gy) > 0) continue;

          var nearLandmark = false;
          for (final wc in Earth3021MapLayout.crystalWaterCells) {
            final wx = wc.$1 * scaleX;
            final wy = wc.$2 * scaleY;
            final ddx = px - wx;
            final ddy = py - wy;
            if (ddx * ddx + ddy * ddy < 7.5) {
              nearLandmark = true;
              break;
            }
          }
          if (nearLandmark) continue;

          // Avoid cluttering right on top of Cor-Nexus / central crystal sockets
          for (final sock in Earth3021MapLayout.crystalSockets) {
            final sx = sock.$1 * scaleX;
            final sy = sock.$2 * scaleY;
            final ddx = px - sx;
            final ddy = py - sy;
            if (ddx * ddx + ddy * ddy < 2.25) {
              nearLandmark = true;
              break;
            }
          }
          if (nearLandmark) continue;

          final cx = (gx ~/ _chunkSizeCells).clamp(0, _chunkCols - 1);
          final cy = (gy ~/ _chunkSizeCells).clamp(0, _chunkRows - 1);
          final chIdx = cy * _chunkCols + cx;

          sxList.add(px);
          syList.add(py);
          rotList.add(angle + jitterNorm * 0.42);
          scList.add(1.22 + ((hashSeed >> 8) & 15) * 0.025);
          varList.add((hashSeed >> 12) & 3);
          chunkList.add(chIdx);
          _chunkCount[chIdx]++;
        }
      }
    }

    // Build CSR prefix sum & scatter sorted points into packed flat arrays
    var running = 0;
    final writeHead = Int32List(totalChunks);
    for (var c = 0; c < totalChunks; c++) {
      _chunkStart[c] = running;
      writeHead[c] = running;
      running += _chunkCount[c];
    }

    _fissureX = Float32List(running);
    _fissureY = Float32List(running);
    _fissureRot = Float32List(running);
    _fissureScale = Float32List(running);
    _fissureVariant = Uint8List(running);

    for (var i = 0; i < sxList.length; i++) {
      final c = chunkList[i];
      final dst = writeHead[c]++;
      _fissureX[dst] = sxList[i];
      _fissureY[dst] = syList[i];
      _fissureRot[dst] = rotList[i];
      _fissureScale[dst] = scList[i];
      _fissureVariant[dst] = varList[i];
    }
  }

  /// Renders organic Blender 3D rocky geological fissures via `O(1)` chunk lookup
  /// and single-batch Zero-GC `Canvas.drawRawAtlas`.
  bool renderVisibleFissures(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
  }) {
    final img = _natureImage;
    if (!isLoaded || img == null) return false;
    _ensureFissureIndex(world);
    if (_fissureX.isEmpty) return true;

    final cMinX =
        ((visibleWorldRect.left / cellSize).floor() ~/ _chunkSizeCells)
            .clamp(0, _chunkCols - 1);
    final cMaxX =
        ((visibleWorldRect.right / cellSize).ceil() ~/ _chunkSizeCells)
            .clamp(0, _chunkCols - 1);
    final cMinY =
        ((visibleWorldRect.top / cellSize).floor() ~/ _chunkSizeCells)
            .clamp(0, _chunkRows - 1);
    final cMaxY =
        ((visibleWorldRect.bottom / cellSize).ceil() ~/ _chunkSizeCells)
            .clamp(0, _chunkRows - 1);

    final pad = cellSize * 2.2;
    final visL = visibleWorldRect.left - pad;
    final visR = visibleWorldRect.right + pad;
    final visT = visibleWorldRect.top - pad;
    final visB = visibleWorldRect.bottom + pad;

    final e0 = _entries['fissure_0'];
    final e1 = _entries['fissure_1'];
    final e2 = _entries['fissure_2'];
    final e3 = _entries['fissure_3'];
    if (e0 == null || e1 == null || e2 == null || e3 == null) return false;

    var count = 0;
    void flush() {
      if (count <= 0) return;
      canvas.drawRawAtlas(
        img,
        Float32List.sublistView(_atlasRst, 0, count * 4),
        Float32List.sublistView(_atlasRects, 0, count * 4),
        null,
        BlendMode.srcOver,
        visibleWorldRect,
        _spritePaint,
      );
      count = 0;
    }

    for (var cy = cMinY; cy <= cMaxY; cy++) {
      final rowBase = cy * _chunkCols;
      for (var cx = cMinX; cx <= cMaxX; cx++) {
        final cIdx = rowBase + cx;
        final n = _chunkCount[cIdx];
        if (n <= 0) continue;
        final start = _chunkStart[cIdx];
        final end = start + n;
        for (var i = start; i < end; i++) {
          final wxPx = _fissureX[i] * cellSize;
          final wyPx = _fissureY[i] * cellSize;
          if (wxPx < visL || wxPx > visR || wyPx < visT || wyPx > visB) {
            continue;
          }

          final entry = switch (_fissureVariant[i]) {
            0 => e0,
            1 => e1,
            2 => e2,
            _ => e3,
          };
          final src = entry.srcRect;
          final targetPx = _fissureScale[i] * cellSize;
          final scale = targetPx / src.width;
          final rot = _fissureRot[i];
          final scos = math.cos(rot) * scale;
          final ssin = math.sin(rot) * scale;
          final ax = src.width * entry.anchorX;
          final ay = src.height * entry.anchorY;

          final off4 = count * 4;
          _atlasRst[off4] = scos;
          _atlasRst[off4 + 1] = ssin;
          _atlasRst[off4 + 2] = wxPx - (scos * ax - ssin * ay);
          _atlasRst[off4 + 3] = wyPx - (ssin * ax + scos * ay);

          _atlasRects[off4] = src.left;
          _atlasRects[off4 + 1] = src.top;
          _atlasRects[off4 + 2] = src.right;
          _atlasRects[off4 + 3] = src.bottom;

          count++;
          if (count >= _maxFissureBatch) {
            flush();
          }
        }
      }
    }
    flush();
    return true;
  }

  /// Renders both Buildable 3D Tactical Mountains (`mountain_west_bastion` &
  /// `mountain_east_monolith`) in strict `O(1)` using baked Blender `45°` ortho projection
  /// aligned pixel-for-pixel with `elevLiftPx = elevNorm * cellSize * 1.45`.
  bool renderVisibleMountains(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
  }) {
    final img = _mountainsImage;
    if (!isLoaded || img == null || !world.hasTacticalLandmarks) return false;

    final scaleX = world.mapWidth / Earth3021MapLayout.continentalWidth;
    final scaleY = world.mapHeight / Earth3021MapLayout.continentalHeight;

    for (final m in Earth3021MapLayout.tacticalMountains) {
      final entry = _entries[m.id];
      if (entry == null) continue;
      final cxPx = (m.centerX * scaleX) * cellSize;
      final cyPx = (m.centerY * scaleY) * cellSize;
      final drawW = entry.orthoSpanCells * scaleX * cellSize;
      final drawH =
          drawW * (entry.srcRect.height / entry.srcRect.width);

      final dst = Rect.fromCenter(
        center: Offset(cxPx, cyPx),
        width: drawW,
        height: drawH,
      );
      if (!dst.overlaps(visibleWorldRect)) continue;
      canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);
    }
    return true;
  }

  /// Pass A (below entities): renders the grounded soil & lush grass bed for all visible `3+3` stealth brushes.
  void renderStealthBrushBase(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
  }) {
    final img = _natureImage;
    final entry = _entries['brush_base'];
    if (!isLoaded || img == null || entry == null || !world.hasTacticalLandmarks) {
      return;
    }

    for (var z = 0; z < SimulationWorld.maxStealthBrushes; z++) {
      final (wx, wy) = world.stealthBrushCenterWorld(z);
      final rCells = world.stealthBrushRadiusCells(z);
      if (rCells <= 0.1 || (wx == 0.0 && wy == 0.0)) continue;

      final cx = wx * cellSize;
      final cy = wy * cellSize;
      final radPx = rCells * cellSize;
      final bounds = Rect.fromCircle(center: Offset(cx, cy), radius: radPx * 1.45);
      if (!bounds.overlaps(visibleWorldRect)) continue;

      // Ground ambient foliage shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + radPx * 0.08),
          width: radPx * 2.15,
          height: radPx * 2.15 * Iso3D.tiltY,
        ),
        _shadowPaint,
      );

      final rotBase = z * 0.91;
      final cosR = math.cos(rotBase);
      final sinR = math.sin(rotBase);
      for (var k = 0; k < _brushTufts.length; k++) {
        final (ox, oy, sc) = _brushTufts[k];
        final rx = ox * cosR - oy * sinR;
        final ry = (ox * sinR + oy * cosR) * 0.86;
        final tx = cx + rx * radPx;
        final ty = cy + ry * radPx;
        final sz = radPx * 0.92 * sc;
        canvas.drawImageRect(
          img,
          entry.srcRect,
          Rect.fromCenter(center: Offset(tx, ty), width: sz, height: sz),
          _spritePaint,
        );
      }
    }
  }

  /// Pass B (above grounded units inside brush): renders flowering wildflower canopy swaying gently in wind.
  void renderStealthBrushCanopy(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
    required double visualTime,
  }) {
    final img = _natureImage;
    final entry = _entries['brush_canopy'];
    if (!isLoaded || img == null || entry == null || !world.hasTacticalLandmarks) {
      return;
    }

    for (var z = 0; z < SimulationWorld.maxStealthBrushes; z++) {
      final (wx, wy) = world.stealthBrushCenterWorld(z);
      final rCells = world.stealthBrushRadiusCells(z);
      if (rCells <= 0.1 || (wx == 0.0 && wy == 0.0)) continue;

      final cx = wx * cellSize;
      final cy = wy * cellSize;
      final radPx = rCells * cellSize;
      final bounds = Rect.fromCircle(center: Offset(cx, cy), radius: radPx * 1.45);
      if (!bounds.overlaps(visibleWorldRect)) continue;

      final rotBase = z * 0.91;
      final cosR = math.cos(rotBase);
      final sinR = math.sin(rotBase);
      for (var k = 0; k < _brushTufts.length; k++) {
        final (ox, oy, sc) = _brushTufts[k];
        final rx = ox * cosR - oy * sinR;
        final ry = (ox * sinR + oy * cosR) * 0.86;
        final sway =
            math.sin(visualTime * 1.85 + z * 1.15 + k * 0.82) * cellSize * 0.055;
        final tx = cx + rx * radPx + sway;
        final ty = cy + ry * radPx - cellSize * 0.12;
        final sz = radPx * 0.94 * sc;
        canvas.drawImageRect(
          img,
          entry.srcRect,
          Rect.fromLTWH(
            tx - sz * entry.anchorX,
            ty - sz * entry.anchorY,
            sz,
            sz,
          ),
          _spritePaint,
        );
      }
    }
  }

  /// Renders a permanent Sovereign `[Q]` crater scar baked in Blender `3.6.23`.
  bool renderAbilityCrater(
    Canvas canvas, {
    required int factionIndex,
    required double cx,
    required double cy,
    required double radiusPx,
    required double visualTime,
    required Color rimColor,
  }) {
    final img = _natureImage;
    if (!isLoaded || img == null) return false;
    final suffix = _factionSuffixes[factionIndex.clamp(0, 5)];
    final entry = _entries['crater_q_$suffix'];
    if (entry == null) return false;

    final drawSize = (radiusPx * 2.18).clamp(36.0, 320.0);
    final dst = Rect.fromCenter(
      center: Offset(cx, cy),
      width: drawSize,
      height: drawSize,
    );
    canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);

    // Subtle 1 Hz pulsing tectonic hazard rim indicating persistent damage zone
    final pulse = 0.5 + 0.5 * math.sin(visualTime * 3.14);
    _craterPulsePaint.color =
        rimColor.withValues(alpha: 0.22 + 0.24 * pulse);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: radiusPx * 1.92,
        height: radiusPx * 1.92 * Iso3D.tiltY,
      ),
      _craterPulsePaint,
    );
    return true;
  }

  /// Renders any `str_crystal_<fac>`, `bas_<fac>`, or tall rotating `wep_<fac>` tower
  /// baked in Blender `3.6.23`, returning `false` if not loaded.
  bool renderStructure(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required bool isProducing,
    required int seedSlot,
    double recoilProgress = 0.0,
  }) {
    final img = _structuresImage;
    if (!isLoaded || img == null || !hasStructure(spec.id)) return false;

    if (spec.id.startsWith('wep_')) {
      final baseEntry = _entries['${spec.id}_base'];
      final turretEntry = _entries['${spec.id}_turret'];
      if (baseEntry == null || turretEntry == null) return false;

      // Ground shadow & pedestal base (~1.45x taller silhouette than Heroes)
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + radius * 0.08, cy + radius * 0.14),
          width: radius * 2.45,
          height: radius * 2.45 * Iso3D.tiltY,
        ),
        _shadowPaint,
      );

      final sizePx = radius * 3.85;
      final baseDst = Rect.fromLTWH(
        cx - sizePx * baseEntry.anchorX,
        cy - sizePx * baseEntry.anchorY,
        sizePx,
        sizePx,
      );
      canvas.drawImageRect(img, baseEntry.srcRect, baseDst, _spritePaint);

      // Articulated 360° rotating turret head mounted on tower bearing collar
      final pivotY = cy - sizePx * 0.255;
      final turretSize = sizePx * (2.75 / 3.55);
      final recoilShift = -recoilProgress.clamp(0.0, 1.0) * radius * 0.18;

      canvas.save();
      canvas.translate(cx, pivotY);
      canvas.scale(1.0, 0.76);
      canvas.rotate(turretYaw);
      canvas.drawImageRect(
        img,
        turretEntry.srcRect,
        Rect.fromLTWH(
          -turretSize * turretEntry.anchorX + recoilShift,
          -turretSize * turretEntry.anchorY,
          turretSize,
          turretSize,
        ),
        _spritePaint,
      );
      canvas.restore();
      return true;
    }

    final entry = _entries[spec.id];
    if (entry == null) return false;

    final isCrystal = spec.isEnergyCrystal;
    final sizePx = radius * (isCrystal ? 3.35 : 3.25);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + radius * 0.06, cy + radius * 0.12),
        width: radius * (isCrystal ? 2.35 : 2.65),
        height: radius * (isCrystal ? 2.35 : 2.65) * Iso3D.tiltY,
      ),
      _shadowPaint,
    );

    if (isCrystal || isProducing) {
      final pulse = 0.5 + 0.5 * math.sin(visualTime * 3.8 + seedSlot * 0.6);
      _auraPaint.color =
          (isCrystal ? accent : primary).withValues(alpha: 0.28 + 0.36 * pulse);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + radius * 0.05),
          width: radius * (2.45 + 0.15 * pulse),
          height: radius * (2.45 + 0.15 * pulse) * Iso3D.tiltY,
        ),
        _auraPaint,
      );
    }

    final bob = isCrystal
        ? math.sin(visualTime * 2.6 + seedSlot * 0.7) * radius * 0.075
        : 0.0;
    final dst = Rect.fromLTWH(
      cx - sizePx * entry.anchorX,
      cy - sizePx * entry.anchorY - bob,
      sizePx,
      sizePx,
    );
    canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);
    return true;
  }

  /// Draws a crisp centered icon or dossier thumbnail inside [bounds] in `O(1)` Zero-GC.
  bool drawV640StructureIcon(
    Canvas canvas, {
    required String specId,
    required Rect bounds,
  }) {
    final img = _structuresImage;
    if (!isLoaded || img == null || !hasStructure(specId)) return false;

    if (specId.startsWith('wep_')) {
      final baseEntry = _entries['${specId}_base'];
      final turretEntry = _entries['${specId}_turret'];
      if (baseEntry == null || turretEntry == null) return false;
      final pad = baseEntry.srcRect.width * 0.06;
      final baseSrc = baseEntry.srcRect.deflate(pad);
      canvas.drawImageRect(img, baseSrc, bounds, _spritePaint);

      final pivot = Offset(
        bounds.left + bounds.width * 0.50,
        bounds.top + bounds.height * 0.34,
      );
      final turretW = bounds.width * 0.72;
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(1.0, 0.76);
      canvas.rotate(-0.35);
      canvas.drawImageRect(
        img,
        turretEntry.srcRect,
        Rect.fromCenter(center: Offset.zero, width: turretW, height: turretW),
        _spritePaint,
      );
      canvas.restore();
      return true;
    }

    final entry = _entries[specId];
    if (entry == null) return false;
    final pad = entry.srcRect.width * 0.06;
    canvas.drawImageRect(img, entry.srcRect.deflate(pad), bounds, _spritePaint);
    return true;
  }
}
