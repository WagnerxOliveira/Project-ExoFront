import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'iso_volumetric_primitives.dart';
import 'v700_helionova_explosion_envelopes.dart';

/// Distance-attenuated atmospheric screen glare controller for `ult_solar_vance_helionova`
/// (peaks at `0.78` near epicenter and attenuates smoothly to `0.08` at `>= 160` cells,
/// never capped to the legacy `0.42`).
class HelionovaFlashRenderer {
  HelionovaFlashRenderer._();

  static const double peakAlphaAtEpicenter = 0.78;
  static const double minAlphaFarMap = 0.08;
  static const double flashDurationSec = 1.80;

  static final Paint _glarePaint = Paint()..style = PaintingStyle.fill;
  static final Paint _flareStreakPaint = Paint()..style = PaintingStyle.fill;

  /// Computes initial screen glare peak alpha for a camera centered [distanceCells]
  /// away from ground zero.
  static double computePeakAlpha(double distanceCells) {
    final u = (distanceCells.clamp(0.0, 160.0) / 160.0);
    final decay = math.pow(1.0 - u, 1.45).toDouble();
    return (minAlphaFarMap + (peakAlphaAtEpicenter - minAlphaFarMap) * decay)
        .clamp(minAlphaFarMap, peakAlphaAtEpicenter)
        .toDouble();
  }

  /// Evaluates instantaneous glare alpha at [elapsedSec] after nuclear impact.
  static double computeAlphaAt(double elapsedSec, double distanceCells) {
    if (elapsedSec < 0.0 || elapsedSec >= flashDurationSec) return 0.0;
    final peak = computePeakAlpha(distanceCells);
    if (elapsedSec < 0.06) {
      return peak * (elapsedSec / 0.06);
    }
    if (elapsedSec <= 0.45) {
      final u = (elapsedSec - 0.06) / 0.39;
      return peak * (1.0 - 0.14 * u);
    }
    final tailU = (elapsedSec - 0.45) / (flashDurationSec - 0.45);
    return (peak * 0.86 * math.exp(-(elapsedSec - 0.45) * 2.65) * (1.0 - tailU))
        .clamp(0.0, peak)
        .toDouble();
  }

  /// Renders screen-space solar flash glare without modifying simulation state.
  static void render(
    Canvas canvas, {
    required Size viewportSize,
    required double alpha,
  }) {
    if (alpha <= 0.005 || viewportSize.isEmpty) return;
    final w = viewportSize.width;
    final h = viewportSize.height;
    _glarePaint.color = Color.fromRGBO(255, 248, 214, alpha.clamp(0.0, 0.85));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _glarePaint);

    final streakAlpha = (alpha * 0.60).clamp(0.0, 0.55);
    if (streakAlpha > 0.01) {
      _flareStreakPaint.color = Color.fromRGBO(255, 252, 232, streakAlpha);
      final bandH = math.max(10.0, h * 0.055 * (0.4 + alpha));
      canvas.drawRect(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.5), width: w, height: bandH),
        _flareStreakPaint,
      );
    }
  }
}

/// Zero-GC fixed pool (`4` concurrent detonations) driving the `16.00s` Blender
/// volumetric mushroom cloud evolution & camera glare.
class ActiveHelionovaDetonationPool {
  static const int capacity = 4;
  static const double totalDurationSec =
      V700HelionovaExplosionEnvelopes.durationSec;

  final Uint8List active = Uint8List(capacity);
  final Float64List wx = Float64List(capacity);
  final Float64List wy = Float64List(capacity);
  final Float32List radiusCells = Float32List(capacity);
  final Float64List elapsedSec = Float64List(capacity);
  int _head = 0;

  void clear() {
    active.fillRange(0, capacity, 0);
    _head = 0;
  }

  int spawn({
    required double worldX,
    required double worldY,
    double blastRadiusCells = 6.5,
  }) {
    var slot = -1;
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) {
        slot = i;
        break;
      }
    }
    if (slot < 0) {
      slot = _head;
      _head = (_head + 1) % capacity;
    }
    active[slot] = 1;
    wx[slot] = worldX;
    wy[slot] = worldY;
    radiusCells[slot] = blastRadiusCells;
    elapsedSec[slot] = 0.0;
    return slot;
  }

  void update(double dtSec) {
    final dt = dtSec.clamp(0.0, 0.12);
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final t = elapsedSec[i] + dt;
      elapsedSec[i] = t;
      if (t >= totalDurationSec) {
        active[i] = 0;
      }
    }
  }
}

/// Renders Blender `3.6.23` volumetric nuclear explosions, 8-octant parallax blend,
/// deep `-3.2m` vitrified craters, eternal `12`-frame `Canvas.drawAtlas` fissure fires,
/// and distance-attenuated atmospheric screen glare for `ult_solar_vance_helionova`.
class V700HelionovaNuclearRenderer {
  V700HelionovaNuclearRenderer._();

  static final V700HelionovaNuclearRenderer instance =
      V700HelionovaNuclearRenderer._();

  static const String sequenceAsset =
      'assets/atlases/v700/helionova_blast_sequence_v700_sheet.png';
  static const String octantsAsset =
      'assets/atlases/v700/helionova_blast_octants_v700_sheet.png';
  static const String craterAndFireAsset =
      'assets/atlases/v700/helionova_deep_crater_and_fire_v700_sheet.png';
  static const String manifestAsset =
      'assets/atlases/v700/helionova_v700_manifest.json';

  static const double _seqFrameSize = 384.0;
  static const double _octFrameSize = 256.0;
  static const double _crfFrameSize = 384.0;
  static const double _blastAnchorX = 0.50;
  static const double _blastAnchorY = 0.69;
  static const double _craterAnchorX = 0.50;
  static const double _craterAnchorY = 0.54;

  static const List<double> _octantBandTimesSec = <double>[2.50, 4.10, 5.55, 9.20];

  final ActiveHelionovaDetonationPool detonationPool =
      ActiveHelionovaDetonationPool();

  ui.Image? _sequenceSheet;
  ui.Image? _octantsSheet;
  ui.Image? _craterAndFireSheet;
  Map<String, dynamic>? _manifestJson;
  Future<void>? _loadFuture;

  // Pre-allocated Zero-GC drawAtlas scratch pools for eternal fissure fire (max 8 craters)
  static const int _maxQueuedFires = SimulationWorld.maxNuclearCraters;
  final Float64List _qFireScreenX = Float64List(_maxQueuedFires);
  final Float64List _qFireScreenY = Float64List(_maxQueuedFires);
  final Float64List _qFireScale = Float64List(_maxQueuedFires);
  final Int32List _qFireFrameIdx = Int32List(_maxQueuedFires);
  final Float64List _qFireAlpha = Float64List(_maxQueuedFires);
  int _queuedFireCount = 0;

  // Fixed-size pre-allocated lists (lengths 0..8) eliminate all per-frame heap allocations!
  final List<List<RSTransform>> _fireTransformsByLen = List<List<RSTransform>>.generate(
    _maxQueuedFires + 1,
    (len) => List<RSTransform>.filled(
      len,
      RSTransform.fromComponents(
        rotation: 0.0,
        scale: 1.0,
        anchorX: 0.0,
        anchorY: 0.0,
        translateX: 0.0,
        translateY: 0.0,
      ),
    ),
    growable: false,
  );
  final List<List<Rect>> _fireRectsByLen = List<List<Rect>>.generate(
    _maxQueuedFires + 1,
    (len) => List<Rect>.filled(len, Rect.zero),
    growable: false,
  );
  final List<List<Color>> _fireColorsByLen = List<List<Color>>.generate(
    _maxQueuedFires + 1,
    (len) => List<Color>.filled(len, const Color(0xFFFFFFFF)),
    growable: false,
  );

  static final Paint _spritePaint = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.medium;
  static final Paint _octantOverlayPaint = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.medium;
  static final Paint _atlasFirePaint = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.medium;
  static final Paint _fallbackPaint = Paint()..isAntiAlias = true;

  bool get isLoaded =>
      _sequenceSheet != null &&
      _octantsSheet != null &&
      _craterAndFireSheet != null;
  Map<String, dynamic>? get manifest => _manifestJson;

  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    return _loadFuture ??= _loadAll();
  }

  Future<void> _loadAll() async {
    Future<ui.Image?> loadImg(String assetPath) async {
      try {
        final data = await rootBundle.load(assetPath);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        return frame.image;
      } on Object {
        return null;
      }
    }

    try {
      final rawJson = await rootBundle.loadString(manifestAsset);
      _manifestJson = jsonDecode(rawJson) as Map<String, dynamic>?;
    } on Object {
      // Optional in minimal test harnesses
    }

    final imgs = await Future.wait<ui.Image?>(<Future<ui.Image?>>[
      loadImg(sequenceAsset),
      loadImg(octantsAsset),
      loadImg(craterAndFireAsset),
    ]);
    _sequenceSheet ??= imgs[0];
    _octantsSheet ??= imgs[1];
    _craterAndFireSheet ??= imgs[2];
    if (!isLoaded) {
      _loadFuture = null;
    }
  }

  void clearDynamicState() {
    detonationPool.clear();
    _queuedFireCount = 0;
  }

  void spawnDetonation({
    required double wx,
    required double wy,
    double radiusCells = 6.5,
  }) {
    detonationPool.spawn(
      worldX: wx,
      worldY: wy,
      blastRadiusCells: radiusCells,
    );
  }

  void update(double dtSec) {
    detonationPool.update(dtSec);
  }

  /// Periodic `12`-frame fissure fire loop index at any match timestamp
  /// (infinite cycling modulo `12` at `10 Hz`; never expires at `t > 25s`).
  static int fissureFireFrameIndex(double elapsedSec) {
    final t = elapsedSec < 0.0 ? 0.0 : elapsedSec;
    return (t * 10.0).floor() % 12;
  }

  /// Eternal subtle `<800K` fissure flame visibility `[0.0 -> 0.90]`, ramping in cleanly
  /// after blinding plasma clears (`0.8s..2.8s`) and staying locked forever thereafter.
  static double fissureFireAlpha(double elapsedSec) {
    if (elapsedSec <= 0.80) return 0.0;
    if (elapsedSec < 2.80) {
      return ((elapsedSec - 0.80) / 2.0) * 0.90;
    }
    return 0.90;
  }

  /// Crater excavation sprite column `[0..3]` driven continuously by acoustic excavation curve.
  static int craterStageIndex(double elapsedSec) {
    final p = V700HelionovaExplosionEnvelopes.sampleCraterExcavation(elapsedSec);
    if (p < 0.28) return 0;
    if (p < 0.58) return 1;
    if (p < 0.86) return 2;
    return 3;
  }

  /// Renders a permanent `-3.2m` terraced nuclear crater and queues its eternal fissure fire
  /// for single-call Zero-GC [flushFissureFireAtlas].
  void renderPermanentDeepCrater(
    Canvas canvas, {
    required double px,
    required double py,
    required double radiusCells,
    required double cellSize,
    required double elapsedSec,
    required double visualTime,
  }) {
    final craterDiameterPx = radiusCells * cellSize * 1.48;
    final sheet = _craterAndFireSheet;

    if (sheet != null) {
      final col = craterStageIndex(elapsedSec);
      final src = Rect.fromLTWH(col * _crfFrameSize, 0.0, _crfFrameSize, _crfFrameSize);
      final dstW = craterDiameterPx;
      final dstH = craterDiameterPx;
      final dst = Rect.fromLTWH(
        px - dstW * _craterAnchorX,
        py - dstH * _craterAnchorY,
        dstW,
        dstH,
      );
      _spritePaint.color = const Color(0xFFFFFFFF);
      canvas.drawImageRect(sheet, src, dst, _spritePaint);
    } else {
      // Minimal dark volcanic basin fallback before atlas finishes decoding
      final rx = radiusCells * cellSize * 0.88;
      final ry = rx * Iso3D.tiltY;
      _fallbackPaint.color = const Color(0xD81B1715);
      _fallbackPaint.style = PaintingStyle.fill;
      canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: rx * 2, height: ry * 2), _fallbackPaint);
      _fallbackPaint.color = const Color(0xAA44403C);
      _fallbackPaint.style = PaintingStyle.stroke;
      _fallbackPaint.strokeWidth = 2.0;
      canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: rx * 1.9, height: ry * 1.9), _fallbackPaint);
    }

    // Queue eternal fissure fire layer using steady match `elapsedSec` (persists at t > 25s+)
    final fAlpha = fissureFireAlpha(elapsedSec);
    if (fAlpha > 0.02 && _queuedFireCount < _maxQueuedFires) {
      final slot = _queuedFireCount++;
      _qFireScreenX[slot] = px;
      _qFireScreenY[slot] = py;
      _qFireScale[slot] = craterDiameterPx / _crfFrameSize;
      // Offset loop smoothly by `visualTime` + crater age so neighboring craters stay alive even if paused toggle is clear
      _qFireFrameIdx[slot] = fissureFireFrameIndex(elapsedSec + visualTime * 0.01);
      _qFireAlpha[slot] = fAlpha;
    }
  }

  /// Flushes all queued eternal fissure fires in a single `Canvas.drawAtlas` call (`O(1)` heap alloc).
  void flushFissureFireAtlas(Canvas canvas) {
    final count = _queuedFireCount;
    _queuedFireCount = 0;
    if (count <= 0) return;

    final sheet = _craterAndFireSheet;
    if (sheet == null) {
      // Clean amber ember fallback points when headless/loading
      _fallbackPaint.style = PaintingStyle.fill;
      for (var i = 0; i < count; i++) {
        final alpha = _qFireAlpha[i];
        final frame = _qFireFrameIdx[i];
        final sc = _qFireScale[i];
        final flicker = 0.72 + 0.28 * math.sin(frame * 1.0472);
        _fallbackPaint.color = Color.fromRGBO(249, 115, 22, (alpha * flicker * 0.75).clamp(0.0, 1.0));
        canvas.drawCircle(
          Offset(_qFireScreenX[i], _qFireScreenY[i] - 4.0 * sc),
          14.0 * sc * flicker,
          _fallbackPaint,
        );
      }
      return;
    }

    final transforms = _fireTransformsByLen[count];
    final rects = _fireRectsByLen[count];
    final colors = _fireColorsByLen[count];
    for (var i = 0; i < count; i++) {
      final frameIdx = _qFireFrameIdx[i]; // 0..11
      final row = 1 + (frameIdx ~/ 4);
      final col = frameIdx % 4;
      rects[i] = Rect.fromLTWH(
        col * _crfFrameSize,
        row * _crfFrameSize,
        _crfFrameSize,
        _crfFrameSize,
      );
      final sc = _qFireScale[i];
      transforms[i] = RSTransform.fromComponents(
        rotation: 0.0,
        scale: sc,
        anchorX: _crfFrameSize * _craterAnchorX,
        anchorY: _crfFrameSize * _craterAnchorY,
        translateX: _qFireScreenX[i],
        translateY: _qFireScreenY[i],
      );
      final a = (_qFireAlpha[i] * 255.0).round().clamp(0, 255);
      colors[i] = Color.fromARGB(a, 255, 255, 255);
    }

    canvas.drawAtlas(
      sheet,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      _atlasFirePaint,
    );
  }

  /// Renders active `16.00s` Blender volumetric mushroom cloud detonations + octant parallax crossfade.
  void renderActiveDetonations(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
    required double camCenterWx,
    required double camCenterWy,
    required int localTeam,
    required bool revealAllFog,
  }) {
    for (var i = 0; i < ActiveHelionovaDetonationPool.capacity; i++) {
      if (detonationPool.active[i] == 0) continue;
      final wx = detonationPool.wx[i];
      final wy = detonationPool.wy[i];
      final radCells = detonationPool.radiusCells[i];
      if (!revealAllFog &&
          world.cellFogState(localTeam, wx.floor(), wy.floor()) ==
              SimulationWorld.fogUnexplored) {
        continue;
      }
      if (wx + radCells * 2.5 < visibleWorldRect.left ||
          wx - radCells * 2.5 > visibleWorldRect.right ||
          wy + radCells * 2.5 < visibleWorldRect.top ||
          wy - radCells * 2.5 > visibleWorldRect.bottom) {
        continue;
      }

      final t = detonationPool.elapsedSec[i];
      final elevLift = world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final px = wx * cellSize;
      final py = wy * cellSize - elevLift;
      final drawSpan = radCells * cellSize * 3.15;

      final seqSheet = _sequenceSheet;
      if (seqSheet != null) {
        final norm = (t / ActiveHelionovaDetonationPool.totalDurationSec).clamp(0.0, 1.0);
        final seqIdx = (norm * 31.0).round().clamp(0, 31);
        final col = seqIdx % 8;
        final row = seqIdx ~/ 8;
        final src = Rect.fromLTWH(col * _seqFrameSize, row * _seqFrameSize, _seqFrameSize, _seqFrameSize);
        final dst = Rect.fromLTWH(
          px - drawSpan * _blastAnchorX,
          py - drawSpan * _blastAnchorY,
          drawSpan,
          drawSpan,
        );
        final fadeOut = t > 13.8 ? (1.0 - (t - 13.8) / 2.2).clamp(0.0, 1.0) : 1.0;
        _spritePaint.color = Color.fromRGBO(255, 255, 255, fadeOut);
        canvas.drawImageRect(seqSheet, src, dst, _spritePaint);

        // Subtle camera-relative 8-azimuth octant parallax blend during mushroom cloud ascent/peak
        final octSheet = _octantsSheet;
        if (octSheet != null && t >= 2.2 && t <= 10.6) {
          final dx = wx - camCenterWx;
          final dy = wy - camCenterWy;
          final deg = ((math.atan2(dy, dx) * 180.0 / math.pi) + 360.0) % 360.0;
          final octIdx = ((deg + 22.5) ~/ 45) % 8;
          var bestBand = 0;
          var bestDist = 999.0;
          for (var b = 0; b < _octantBandTimesSec.length; b++) {
            final diff = (t - _octantBandTimesSec[b]).abs();
            if (diff < bestDist) {
              bestDist = diff;
              bestBand = b;
            }
          }
          final octSrc = Rect.fromLTWH(
            octIdx * _octFrameSize,
            bestBand * _octFrameSize,
            _octFrameSize,
            _octFrameSize,
          );
          _octantOverlayPaint.color = Color.fromRGBO(255, 255, 255, 0.24 * fadeOut);
          canvas.drawImageRect(octSheet, octSrc, dst, _octantOverlayPaint);
        }
      } else {
        // Minimal translucent fallback fireball when headless
        final p = (t / ActiveHelionovaDetonationPool.totalDurationSec).clamp(0.0, 1.0);
        final rPx = radCells * cellSize * (0.45 + 0.75 * math.min(1.0, p * 2.2));
        _fallbackPaint.style = PaintingStyle.fill;
        _fallbackPaint.color = Color.fromRGBO(251, 146, 60, (1.0 - p * 0.8).clamp(0.0, 0.75));
        canvas.drawCircle(Offset(px, py - rPx * 0.45), rPx * 0.62, _fallbackPaint);
      }
    }
  }

  /// Renders screen-space solar flash glare aggregated across active detonations (`O(1)`).
  void renderScreenGlare(
    Canvas canvas, {
    required Size viewportSize,
    required double camCenterWx,
    required double camCenterWy,
  }) {
    var bestAlpha = 0.0;
    for (var i = 0; i < ActiveHelionovaDetonationPool.capacity; i++) {
      if (detonationPool.active[i] == 0) continue;
      final dx = camCenterWx - detonationPool.wx[i];
      final dy = camCenterWy - detonationPool.wy[i];
      final dist = math.sqrt(dx * dx + dy * dy);
      final a = HelionovaFlashRenderer.computeAlphaAt(
        detonationPool.elapsedSec[i],
        dist,
      );
      if (a > bestAlpha) bestAlpha = a;
    }
    if (bestAlpha > 0.005) {
      HelionovaFlashRenderer.render(
        canvas,
        viewportSize: viewportSize,
        alpha: bestAlpha,
      );
    }
  }
}
