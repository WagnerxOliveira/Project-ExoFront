import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'iso_volumetric_primitives.dart';
import 'v700_helionova_explosion_envelopes.dart';

/// Distance-attenuation helpers for the hydrogen-bomb ignition glare (kept for deterministic tests).
class HelionovaFlashRenderer {
  HelionovaFlashRenderer._();

  static const double peakAlphaAtEpicenter = 0.95;
  static const double minAlphaFarMap = 0.08;
  static const double flashDurationSec = 4.0;

  /// Peak additive intensity for a camera [distanceCells] away from ground zero (`0.95 -> 0.08`).
  static double computePeakAlpha(double distanceCells) {
    final u = distanceCells.clamp(0.0, 160.0) / 160.0;
    final decay = math.pow(1.0 - u, 1.45).toDouble();
    return (minAlphaFarMap + (peakAlphaAtEpicenter - minAlphaFarMap) * decay)
        .clamp(minAlphaFarMap, peakAlphaAtEpicenter)
        .toDouble();
  }

  /// Normalized ignition glare envelope `0..1`: sharp ramp (`0..0.06s`), blinding plateau to `0.45s`,
  /// exponential cool-down to an `0.22` afterglow at `1.8s`, fading to `0` at `4.0s`.
  static double envelopeAt(double elapsedSec) {
    if (elapsedSec <= 0.0 || elapsedSec >= flashDurationSec) return 0.0;
    if (elapsedSec < 0.06) return elapsedSec / 0.06;
    if (elapsedSec <= 0.45) return 1.0 - 0.10 * ((elapsedSec - 0.06) / 0.39);
    if (elapsedSec <= 1.8) {
      final u = (elapsedSec - 0.45) / 1.35;
      return 0.90 + (0.22 - 0.90) * u;
    }
    final u = (elapsedSec - 1.8) / (flashDurationSec - 1.8);
    return 0.22 * (1.0 - u);
  }

  static double computeAlphaAt(double elapsedSec, double distanceCells) {
    return envelopeAt(elapsedSec) * computePeakAlpha(distanceCells);
  }
}

/// Radial anamorphic-free thermonuclear ignition glare (`ui.Gradient.radial`, `BlendMode.plus`).
/// NEVER draws a straight rectangle: all light is soft radial falloff centered on ground zero.
class HelionovaIgnitionGlareRenderer {
  HelionovaIgnitionGlareRenderer._();

  static const double glareRadiusCells = 32.0;

  static final Paint _glarePaint = Paint()
    ..blendMode = BlendMode.plus
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  static ui.Shader? _unitGlowShader;

  static ui.Shader get unitGlowShader => _unitGlowShader ??= ui.Gradient.radial(
        Offset.zero,
        1.0,
        const <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFFFF3C4),
          Color(0x66FFB833),
          Color(0x00FF8A1F),
        ],
        const <double>[0.0, 0.18, 0.55, 1.0],
      );

  /// Radius (cells) of the glare disc at [elapsedSec] (`6 -> 32` in `0.6s`).
  static double radiusCellsAt(double elapsedSec) {
    final u = (elapsedSec / 0.6).clamp(0.0, 1.0);
    final e = 1.0 - math.pow(1.0 - u, 2.2).toDouble();
    return 6.0 + (glareRadiusCells - 6.0) * e;
  }

  static void render(
    Canvas canvas, {
    required double px,
    required double py,
    required double cellSize,
    required double elapsedSec,
  }) {
    final env = HelionovaFlashRenderer.envelopeAt(elapsedSec);
    if (env <= 0.004) return;
    final r = radiusCellsAt(elapsedSec) * cellSize;
    _glarePaint.shader = unitGlowShader;
    // 1) Ground illumination ellipse (iso foreshortened) — lights the terrain around ground zero.
    _glarePaint.color = Color.fromRGBO(255, 255, 255, (0.80 * env).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(px, py);
    canvas.scale(r, r * Iso3D.tiltY);
    canvas.drawCircle(Offset.zero, 1.0, _glarePaint);
    canvas.restore();
    // 2) Fireball bloom (circular, above the epicenter)
    final bloomR = r * 0.55;
    _glarePaint.color = Color.fromRGBO(255, 255, 255, (0.95 * env).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(px, py - cellSize * 3.2);
    canvas.scale(bloomR, bloomR);
    canvas.drawCircle(Offset.zero, 1.0, _glarePaint);
    canvas.restore();
  }
}

/// Zero-GC fixed-pool descriptor of one live hydrogen-bomb mushroom (`HelionovaExplosion3DVfx`).
class HelionovaExplosion3DVfx {
  /// World-space footprint of the 512x640 Blender frame on the RTS map (`26.0 x 32.5` cells).
  static const double worldWidthCells = 26.0;
  static const double worldHeightCells = 32.5;
  static const double anchorX = 0.50;
  static const double anchorY = 0.84;
  static const double shockMaxRadiusCells = 32.0;
  static const double blastRadiusCells = 26.0;
  static const double totalDurationSec = V700HelionovaExplosionEnvelopes.durationSec;

  bool active = false;
  double worldX = 0.0;
  double worldY = 0.0;
  double elapsedSec = 0.0;

  /// Width in pixels of one RGBA mushroom frame in the loaded atlas (`512` when loaded, `0` otherwise).
  int get textureFrameWidth =>
      V710HelionovaHBombRenderer.instance.isMushroomLoaded
          ? V710HelionovaHBombRenderer.mushroomFrameWidth
          : 0;
  bool get hasTexture => V710HelionovaHBombRenderer.instance.isMushroomLoaded;

  /// Current on-map width of the mushroom quad in cells.
  double get worldWidth => worldWidthCells;
  double get worldHeight => worldHeightCells;
  bool get usesHighAltitudeLayer => true;
}

class V710HelionovaHBombRenderer {
  V710HelionovaHBombRenderer._();

  static final V710HelionovaHBombRenderer instance = V710HelionovaHBombRenderer._();

  static const String mushroomAssetA =
      'assets/atlases/v710/helionova_hbomb_mushroom_a_v710_sheet.png';
  static const String mushroomAssetB =
      'assets/atlases/v710/helionova_hbomb_mushroom_b_v710_sheet.png';
  static const String craterAsset =
      'assets/atlases/v710/helionova_hbomb_crater_v710_sheet.png';
  static const String manifestAsset =
      'assets/atlases/v710/helionova_hbomb_v710_manifest.json';

  static const int mushroomFrameWidth = 512;
  static const int mushroomFrameHeight = 640;
  static const int mushroomFrameCount = 64;
  static const int mushroomFramesPerSheet = 32;
  static const int craterFrameWidth = 768;
  static const int craterFrameHeight = 576;
  static const double craterWorldWidthCells = 15.0;
  static const int maxVfx = 4;
  static const int maxQueuedFires = SimulationWorld.maxNuclearCraters;

  /// Frame timeline (seconds) of the 64 Blender frames, locked to the existing detonation audio.
  static final Float64List frameTimesSec = _buildFrameTimes();

  static Float64List _buildFrameTimes() {
    final l = <double>[0.0, 0.10, 0.20, 0.35, 0.50, 0.70, 0.95, 1.25];
    for (var i = 0; i < 8; i++) {
      l.add(1.8 + i * 0.175);
    }
    for (var i = 0; i < 10; i++) {
      l.add(3.2 + i * 0.15);
    }
    l.addAll(<double>[4.70, 4.78, 4.86, 4.95, 5.05, 5.20, 5.40, 5.60, 5.80, 6.00, 6.20, 6.40, 6.60, 6.75]);
    for (var i = 0; i < 14; i++) {
      l.add(6.8 + i * (4.7 / 13.0));
    }
    for (var i = 0; i < 10; i++) {
      l.add(11.5 + i * 0.5);
    }
    return Float64List.fromList(l);
  }

  /// Returns the lower frame index for [t] (binary search over [frameTimesSec]).
  static int frameIndexAt(double t) {
    if (t <= frameTimesSec[0]) return 0;
    var lo = 0;
    var hi = mushroomFrameCount - 1;
    if (t >= frameTimesSec[hi]) return hi;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (frameTimesSec[mid] <= t) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  /// Blend factor `0..1` toward the next frame at time [t].
  static double frameBlendAt(double t) {
    final i = frameIndexAt(t);
    if (i >= mushroomFrameCount - 1) return 0.0;
    final a = frameTimesSec[i];
    final b = frameTimesSec[i + 1];
    if (b <= a) return 0.0;
    return ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  }

  final List<HelionovaExplosion3DVfx> vfxPool = List<HelionovaExplosion3DVfx>.generate(
    maxVfx,
    (_) => HelionovaExplosion3DVfx(),
    growable: false,
  );
  int _vfxHead = 0;

  ui.Image? _mushroomA;
  ui.Image? _mushroomB;
  ui.Image? _craterSheet;
  Map<String, dynamic>? manifest;
  Future<void>? _loadFuture;
  String? lastLoadError;

  bool get isMushroomLoaded => _mushroomA != null && _mushroomB != null;
  bool get isCraterLoaded => _craterSheet != null;
  bool get isLoaded => isMushroomLoaded && isCraterLoaded;
  int get activeVfxCount {
    var n = 0;
    for (final v in vfxPool) {
      if (v.active) n++;
    }
    return n;
  }

  // Zero-GC queued eternal fissure-fire instances (drawAtlas)
  final Float64List _qX = Float64List(maxQueuedFires);
  final Float64List _qY = Float64List(maxQueuedFires);
  final Float64List _qScale = Float64List(maxQueuedFires);
  final Int32List _qFrame = Int32List(maxQueuedFires);
  final Float64List _qAlpha = Float64List(maxQueuedFires);
  int _queuedFires = 0;

  final List<List<RSTransform>> _xformsByLen = List<List<RSTransform>>.generate(
    maxQueuedFires + 1,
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
  final List<List<Rect>> _rectsByLen = List<List<Rect>>.generate(
    maxQueuedFires + 1,
    (len) => List<Rect>.filled(len, Rect.zero),
    growable: false,
  );
  final List<List<Color>> _colorsByLen = List<List<Color>>.generate(
    maxQueuedFires + 1,
    (len) => List<Color>.filled(len, const Color(0xFFFFFFFF)),
    growable: false,
  );

  static final Paint _spritePaint = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.medium;
  static final Paint _atlasFirePaint = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.medium;
  static final Paint _fallbackPaint = Paint()..isAntiAlias = true;
  static final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;
  static final Paint _ringSoftPaint = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.0);
  static final Paint _aoPaint = Paint()..style = PaintingStyle.fill;
  static ui.Shader? _aoShader;
  static final Path _reticlePath = Path();

  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    return _loadFuture ??= _loadAll();
  }

  Future<void> _loadAll() async {
    Future<ui.Image> loadImg(String assetPath) async {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    }

    try {
      final rawJson = await rootBundle.loadString(manifestAsset);
      manifest = jsonDecode(rawJson) as Map<String, dynamic>?;
      _mushroomA ??= await loadImg(mushroomAssetA);
      _mushroomB ??= await loadImg(mushroomAssetB);
      _craterSheet ??= await loadImg(craterAsset);
      lastLoadError = null;
    } on Object catch (e, st) {
      // Never swallow silently: record + log loudly, and let the renderer draw a VISIBLE monumental fallback.
      lastLoadError = '$e';
      debugPrint('V710HelionovaHBombRenderer asset load FAILED: $e\n$st');
      _loadFuture = null;
    }
  }

  /// Test hook: installs decoded sheets without touching the asset bundle.
  void installForTest({ui.Image? sheetA, ui.Image? sheetB, ui.Image? crater}) {
    _mushroomA = sheetA;
    _mushroomB = sheetB;
    _craterSheet = crater;
  }

  void clearDynamicState() {
    for (final v in vfxPool) {
      v.active = false;
      v.elapsedSec = 0.0;
    }
    _vfxHead = 0;
    _queuedFires = 0;
  }

  HelionovaExplosion3DVfx spawnDetonation({required double wx, required double wy}) {
    HelionovaExplosion3DVfx? slot;
    for (final v in vfxPool) {
      if (!v.active) {
        slot = v;
        break;
      }
    }
    slot ??= vfxPool[_vfxHead];
    _vfxHead = (_vfxHead + 1) % maxVfx;
    slot
      ..active = true
      ..worldX = wx
      ..worldY = wy
      ..elapsedSec = 0.0;
    return slot;
  }

  void update(double dtSec) {
    final dt = dtSec.clamp(0.0, 0.12);
    for (final v in vfxPool) {
      if (!v.active) continue;
      v.elapsedSec += dt;
      if (v.elapsedSec >= HelionovaExplosion3DVfx.totalDurationSec) {
        v.active = false;
      }
    }
  }

  // ------------------------------------------------------------------ crater (ground layer)

  static int craterStageIndex(double elapsedSec) {
    final p = V700HelionovaExplosionEnvelopes.sampleCraterExcavation(elapsedSec);
    if (p < 0.28) return 0;
    if (p < 0.58) return 1;
    if (p < 0.86) return 2;
    return 3;
  }

  /// Continuous excavation position `0..3` (progressive, synchronized to the audio envelope).
  static double craterStagePosition(double elapsedSec) {
    final p = V700HelionovaExplosionEnvelopes.sampleCraterExcavation(elapsedSec);
    return (p * 3.0).clamp(0.0, 3.0).toDouble();
  }

  static int fissureFireFrameIndex(double elapsedSec) {
    final t = elapsedSec < 0.0 ? 0.0 : elapsedSec;
    return (t * 10.0).floor() % 12;
  }

  static double fissureFireAlpha(double elapsedSec) {
    if (elapsedSec <= 0.80) return 0.0;
    if (elapsedSec < 2.80) return ((elapsedSec - 0.80) / 2.0) * 0.90;
    return 0.90;
  }

  Rect _craterDst(double px, double py, double cellSize) {
    final w = craterWorldWidthCells * cellSize;
    final h = w * (craterFrameHeight / craterFrameWidth);
    return Rect.fromLTWH(px - w * 0.5, py - h * 0.5, w, h);
  }

  Rect _craterSrc(int col, int row) => Rect.fromLTWH(
        col * craterFrameWidth.toDouble(),
        row * craterFrameHeight.toDouble(),
        craterFrameWidth.toDouble(),
        craterFrameHeight.toDouble(),
      );

  /// Draws the crater basin (back layer, cross-faded between excavation stages) at ground anchor `(px, py)`.
  void renderCraterBack(
    Canvas canvas, {
    required double px,
    required double py,
    required double cellSize,
    required double elapsedSec,
  }) {
    final sheet = _craterSheet;
    final dst = _craterDst(px, py, cellSize);
    if (sheet != null) {
      final pos = craterStagePosition(elapsedSec);
      final i = pos.floor().clamp(0, 3);
      final f = pos - i;
      _spritePaint.color = const Color(0xFFFFFFFF);
      canvas.drawImageRect(sheet, _craterSrc(i, 0), dst, _spritePaint);
      if (i < 3 && f > 0.01) {
        _spritePaint.color = Color.fromRGBO(255, 255, 255, f);
        canvas.drawImageRect(sheet, _craterSrc(i + 1, 0), dst, _spritePaint);
      }
    } else {
      final rx = 6.5 * cellSize;
      final ry = rx * Iso3D.tiltY;
      _fallbackPaint
        ..style = PaintingStyle.fill
        ..color = const Color(0xE61B1715);
      canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: rx * 2, height: ry * 2), _fallbackPaint);
      _fallbackPaint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = const Color(0xCC8B6B4A);
      canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: rx * 1.9, height: ry * 1.9), _fallbackPaint);
    }
    final fAlpha = fissureFireAlpha(elapsedSec);
    if (fAlpha > 0.02 && _queuedFires < maxQueuedFires) {
      final slot = _queuedFires++;
      _qX[slot] = px;
      _qY[slot] = py;
      _qScale[slot] = dst.width / craterFrameWidth;
      _qFrame[slot] = fissureFireFrameIndex(elapsedSec);
      _qAlpha[slot] = fAlpha;
    }
  }

  void flushFissureFireAtlas(Canvas canvas) {
    final count = _queuedFires;
    _queuedFires = 0;
    if (count <= 0) return;
    final sheet = _craterSheet;
    if (sheet == null) {
      _fallbackPaint
        ..style = PaintingStyle.fill
        ..strokeWidth = 1.0;
      for (var i = 0; i < count; i++) {
        final flicker = 0.72 + 0.28 * math.sin(_qFrame[i] * 1.0472);
        _fallbackPaint.color = Color.fromRGBO(249, 115, 22, (_qAlpha[i] * flicker * 0.75).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(_qX[i], _qY[i]), 20.0 * _qScale[i] * flicker, _fallbackPaint);
      }
      return;
    }
    final xf = _xformsByLen[count];
    final rects = _rectsByLen[count];
    final colors = _colorsByLen[count];
    for (var i = 0; i < count; i++) {
      final fi = _qFrame[i];
      rects[i] = _craterSrc(fi % 4, 2 + (fi ~/ 4));
      xf[i] = RSTransform.fromComponents(
        rotation: 0.0,
        scale: _qScale[i],
        anchorX: craterFrameWidth * 0.5,
        anchorY: craterFrameHeight * 0.5,
        translateX: _qX[i],
        translateY: _qY[i],
      );
      colors[i] = Color.fromARGB((_qAlpha[i] * 255.0).round().clamp(0, 255), 255, 255, 255);
    }
    canvas.drawAtlas(sheet, xf, rects, colors, BlendMode.modulate, null, _atlasFirePaint);
  }

  /// Foreground crest crescent (Split-Rim depth sorting) + soft ambient-occlusion (`~12%`) inside the basin.
  /// Call AFTER units/structures so the near rim partially occludes feet of units deep in the crater.
  void renderCraterFront(
    Canvas canvas, {
    required double px,
    required double py,
    required double cellSize,
    required double elapsedSec,
  }) {
    final rPx = 5.6 * cellSize;
    _aoShader ??= ui.Gradient.radial(
      Offset.zero,
      1.0,
      const <Color>[Color(0x24000000), Color(0x12000000), Color(0x00000000)],
      const <double>[0.0, 0.7, 1.0],
    );
    _aoPaint.shader = _aoShader;
    canvas.save();
    canvas.translate(px, py);
    canvas.scale(rPx, rPx * Iso3D.tiltY);
    canvas.drawCircle(Offset.zero, 1.0, _aoPaint);
    canvas.restore();

    final sheet = _craterSheet;
    if (sheet == null) return;
    final pos = craterStagePosition(elapsedSec);
    final i = pos.floor().clamp(0, 3);
    final f = pos - i;
    final dst = _craterDst(px, py, cellSize);
    _spritePaint.color = const Color(0xFFFFFFFF);
    canvas.drawImageRect(sheet, _craterSrc(i, 1), dst, _spritePaint);
    if (i < 3 && f > 0.01) {
      _spritePaint.color = Color.fromRGBO(255, 255, 255, f);
      canvas.drawImageRect(sheet, _craterSrc(i + 1, 1), dst, _spritePaint);
    }
  }

  // ------------------------------------------------------------------ high-altitude VFX layer

  /// Renders every active hydrogen-bomb mushroom in the **High-Altitude VFX Layer**: ignition glare,
  /// pyroclastic ground flash/shock rings and the 26.0 x 32.5 cell Blender mushroom (frame-blended).
  void renderHighAltitudeVfx(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRectPx,
    required int localTeam,
    required bool revealAllFog,
  }) {
    for (final v in vfxPool) {
      if (!v.active) continue;
      final wx = v.worldX;
      final wy = v.worldY;
      if (!revealAllFog &&
          world.cellFogState(localTeam, wx.floor(), wy.floor()) ==
              SimulationWorld.fogUnexplored) {
        continue;
      }
      final px = wx * cellSize;
      final py = wy * cellSize - world.terrainBaseElevationAtWorld(wx, wy) * cellSize * 1.45;
      final halfW = HelionovaExplosion3DVfx.shockMaxRadiusCells * cellSize;
      final bounds = Rect.fromLTRB(px - halfW, py - halfW * 1.6, px + halfW, py + halfW * 0.8);
      if (!bounds.overlaps(visibleWorldRectPx)) continue;

      final t = v.elapsedSec;
      HelionovaIgnitionGlareRenderer.render(
        canvas,
        px: px,
        py: py,
        cellSize: cellSize,
        elapsedSec: t,
      );
      _renderShockRings(canvas, px, py, cellSize, t);
      _renderMushroom(canvas, px, py, cellSize, t);
    }
  }

  void _renderShockRings(Canvas canvas, double px, double py, double cellSize, double t) {
    // A) Thermal / damage-radius flash ring expanding to 26.0 cells during the first 1.8s
    if (t < 1.8) {
      final u = (t / 1.8).clamp(0.0, 1.0);
      final r = HelionovaExplosion3DVfx.blastRadiusCells * cellSize * (1.0 - math.pow(1.0 - u, 2.4).toDouble());
      final a = (1.0 - u) * 0.85;
      _ringSoftPaint
        ..strokeWidth = 10.0
        ..color = Color.fromRGBO(255, 214, 140, a * 0.7);
      canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: r * 2.0, height: r * 2.0 * Iso3D.tiltY), _ringSoftPaint);
      _ringPaint
        ..strokeWidth = 2.4
        ..color = Color.fromRGBO(255, 244, 214, a);
      canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: r * 2.0, height: r * 2.0 * Iso3D.tiltY), _ringPaint);
    }
    // B) Supersonic shockwave front to 32 cells starting at the audio peak (4.7s)
    if (t >= 4.7 && t < 8.6) {
      final u = ((t - 4.7) / 3.9).clamp(0.0, 1.0);
      final r = HelionovaExplosion3DVfx.shockMaxRadiusCells * cellSize * (1.0 - math.pow(1.0 - u, 1.8).toDouble());
      final a = (1.0 - u) * 0.9;
      final rect = Rect.fromCenter(center: Offset(px, py), width: r * 2.0, height: r * 2.0 * Iso3D.tiltY);
      _ringSoftPaint
        ..strokeWidth = 16.0
        ..color = Color.fromRGBO(255, 255, 255, a * 0.35);
      canvas.drawOval(rect, _ringSoftPaint);
      _ringPaint
        ..strokeWidth = 3.2
        ..color = Color.fromRGBO(255, 255, 255, a);
      canvas.drawOval(rect, _ringPaint);
      _ringPaint
        ..strokeWidth = 1.2
        ..color = Color.fromRGBO(186, 230, 253, a * 0.9);
      canvas.drawOval(rect.deflate(5.0 + 6.0 * (1.0 - u)), _ringPaint);
    }
  }

  void _renderMushroom(Canvas canvas, double px, double py, double cellSize, double t) {
    final w = HelionovaExplosion3DVfx.worldWidthCells * cellSize;
    final h = HelionovaExplosion3DVfx.worldHeightCells * cellSize;
    final dst = Rect.fromLTWH(
      px - w * HelionovaExplosion3DVfx.anchorX,
      py - h * HelionovaExplosion3DVfx.anchorY,
      w,
      h,
    );
    final fade = t > 15.0 ? (1.0 - (t - 15.0)).clamp(0.0, 1.0).toDouble() : 1.0;
    if (isMushroomLoaded) {
      final i = frameIndexAt(t);
      final f = frameBlendAt(t);
      _drawMushroomFrame(canvas, i, dst, fade);
      if (f > 0.01 && i < mushroomFrameCount - 1) {
        _drawMushroomFrame(canvas, i + 1, dst, fade * f);
      }
    } else {
      // VISIBLE monumental fallback (never an invisible pixel): radial fireball + stem + cap.
      final u = (t / HelionovaExplosion3DVfx.totalDurationSec).clamp(0.0, 1.0);
      final rise = math.min(1.0, u * 2.4);
      _fallbackPaint
        ..style = PaintingStyle.fill
        ..color = Color.fromRGBO(255, 170, 70, 0.80 * fade);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(px, py - h * 0.55 * rise), width: w * (0.5 + 0.2 * rise), height: w * 0.32),
        _fallbackPaint,
      );
      _fallbackPaint.color = Color.fromRGBO(255, 236, 190, 0.85 * fade);
      canvas.drawRect(
        Rect.fromLTRB(px - w * 0.06, py - h * 0.55 * rise, px + w * 0.06, py),
        _fallbackPaint,
      );
    }
  }

  void _drawMushroomFrame(Canvas canvas, int index, Rect dst, double alpha) {
    final sheet = index < mushroomFramesPerSheet ? _mushroomA! : _mushroomB!;
    final local = index % mushroomFramesPerSheet;
    final src = Rect.fromLTWH(
      (local % 8) * mushroomFrameWidth.toDouble(),
      (local ~/ 8) * mushroomFrameHeight.toDouble(),
      mushroomFrameWidth.toDouble(),
      mushroomFrameHeight.toDouble(),
    );
    _spritePaint.color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
    canvas.drawImageRect(sheet, src, dst, _spritePaint);
  }

  static final Paint _screenFlashPaint = Paint()
    ..blendMode = BlendMode.plus
    ..style = PaintingStyle.fill;
  static ui.Shader? _screenFlashShader;

  /// Screen-space solar flash: a soft RADIAL wash (never a rectangle or a horizontal band) whose intensity is the
  /// strongest `envelope * distanceAttenuation` among all live detonations (`0.95` at ground zero -> `0.08` far away).
  void renderScreenFlash(
    Canvas canvas, {
    required Size viewportSize,
    required double camCenterWx,
    required double camCenterWy,
  }) {
    var best = 0.0;
    for (final v in vfxPool) {
      if (!v.active) continue;
      final dx = v.worldX - camCenterWx;
      final dy = v.worldY - camCenterWy;
      final d = math.sqrt(dx * dx + dy * dy);
      final a = HelionovaFlashRenderer.computeAlphaAt(v.elapsedSec, d);
      if (a > best) best = a;
    }
    if (best <= 0.01) return;
    final cx = viewportSize.width * 0.5;
    final cy = viewportSize.height * 0.5;
    final r = math.sqrt(cx * cx + cy * cy) * 1.15;
    _screenFlashShader ??= ui.Gradient.radial(
      Offset.zero,
      1.0,
      const <Color>[Color(0xFFFFFFFF), Color(0xCCFFF1C7), Color(0x00FFC864)],
      const <double>[0.0, 0.55, 1.0],
    );
    _screenFlashPaint
      ..shader = _screenFlashShader
      ..color = Color.fromRGBO(255, 255, 255, (best * 0.55).clamp(0.0, 0.9));
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(r, r);
    canvas.drawCircle(Offset.zero, 1.0, _screenFlashPaint);
    canvas.restore();
  }
  // ------------------------------------------------------------------ nuclear aim reticle

  /// Terrain-hugging nuclear targeting reticle: continuous crimson-solar hairline at [outerCells]
  /// (26.0 for the H-bomb), inner vaporization ring [innerCells] (8.5), crater ring and alert glyph.
  void renderAimReticle(
    Canvas canvas, {
    required SimulationWorld world,
    required double wx,
    required double wy,
    required double cellSize,
    required double visualTime,
    double outerCells = 26.0,
    double innerCells = 8.5,
    double craterCells = 6.5,
  }) {
    // The map is a 1:1 plan view with oval decals: draw rings around the true world cell center.
    final centerLift = world.terrainBaseElevationAtWorld(wx, wy) * cellSize * 1.45;
    final cx = wx * cellSize;
    final cy = wy * cellSize - centerLift;
    final pulse = 0.5 + 0.5 * math.sin(visualTime * 5.0);

    void oval(double rCells, Color color, double stroke) {
      final rect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: rCells * 2.0 * cellSize,
        height: rCells * 2.0 * cellSize * Iso3D.tiltY,
      );
      _ringPaint
        ..strokeWidth = stroke
        ..color = color;
      canvas.drawOval(rect, _ringPaint);
    }

    // Soft fill of the vaporization zone + outer hairline
    _aoPaint.shader = null;
    _aoPaint.color = Color.fromRGBO(255, 40, 40, 0.07 + 0.03 * pulse);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: innerCells * 2.0 * cellSize,
        height: innerCells * 2.0 * cellSize * Iso3D.tiltY,
      ),
      _aoPaint,
    );
    oval(outerCells, Color.fromRGBO(255, 94, 70, 0.62), 1.4);
    oval(innerCells, Color.fromRGBO(255, 150, 150, 0.78 + 0.12 * pulse), 1.6);
    oval(craterCells, Color.fromRGBO(253, 224, 71, 0.40), 1.0);
    // Nuclear alert glyph (triangle + crosshair)
    final g = cellSize * 0.9;
    _ringPaint
      ..strokeWidth = 2.0
      ..color = Color.fromRGBO(254, 240, 138, 0.95);
    final tri = _reticlePath
      ..reset()
      ..moveTo(cx, cy - g)
      ..lineTo(cx - g * 0.9, cy + g * 0.6)
      ..lineTo(cx + g * 0.9, cy + g * 0.6)
      ..close();
    canvas.drawPath(tri, _ringPaint);
    canvas.drawLine(Offset(cx - g * 1.6, cy), Offset(cx + g * 1.6, cy), _ringPaint);
    canvas.drawLine(Offset(cx, cy - g * 1.6), Offset(cx, cy + g * 1.6), _ringPaint);
  }
}
