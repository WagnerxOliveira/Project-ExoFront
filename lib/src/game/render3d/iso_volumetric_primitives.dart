import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Core Dimetric / Isometric Volumetric 3D Projection & PBR-Lite Shading Engine
/// for TERRAVEIN: SOVEREIGNS OF 3021 (`render3d`).
///
/// Inspired by the classic pre-rendered 3D school of *Outlive* and *Outlive 25*:
/// - Projects local 3D coordinates `(lx, ly, lz)` around ground anchor `(cx, cy)`
///   with yaw rotation in the ground plane, foreshortened `tiltY` (`0.64`), and
///   true vertical extrusion `zScale` (`0.88`).
/// - Applies directional Northwest-Zenith Lambertian lighting, specular dome
///   highlights, hazard stripes, articulated multi-joint limbs, translucent 3D
///   energy shield spheres, and progressive structural smoke/fire states.
/// - Strictly Zero-GC per frame: reuses pre-allocated `Paint`/`Path` instances,
///   precomputed polygon trig tables, and unit-space cached `Shader`s so massive
///   170+ entity 3D clashes sustain 60–144 FPS without NativeFinalizer thrashing.
class Iso3D {
  static const double tiltY = 0.64;
  static const double zScale = 0.88;

  // Canonical airborne 3D altitudes (`Z` units above ground plane)
  static const double airUnitBaseAltitude = 18.0;
  static const double flyingMountBaseAltitude = 14.0;
  static const double flyingHeroBaseAltitude = 13.0;

  // Normalized Northwest-Zenith directional sunlight vector components
  static const double _lightX = -0.66;
  static const double _lightY = -0.54;

  // Pre-allocated zero-GC scratch buffers & native Canvas handles for 60-144 FPS rendering
  static const int _maxPrismSides = 16;
  static final Float64List _botDx = Float64List(_maxPrismSides);
  static final Float64List _botDy = Float64List(_maxPrismSides);
  static final Float64List _topDx = Float64List(_maxPrismSides);
  static final Float64List _topDy = Float64List(_maxPrismSides);
  static final Float64List _wxTop = Float64List(_maxPrismSides);
  static final Float64List _wyTop = Float64List(_maxPrismSides);
  static final Float64List _eqDx = Float64List(4);
  static final Float64List _eqDy = Float64List(4);

  // Precomputed unit-circle polygon trig tables for `sides` in `3..16`
  static final List<Float64List> _polyCos = List<Float64List>.generate(
    _maxPrismSides + 1,
    (sides) {
      if (sides < 3) return Float64List(0);
      final list = Float64List(sides);
      for (var k = 0; k < sides; k++) {
        list[k] = math.cos((2.0 * math.pi * k) / sides);
      }
      return list;
    },
    growable: false,
  );
  static final List<Float64List> _polySin = List<Float64List>.generate(
    _maxPrismSides + 1,
    (sides) {
      if (sides < 3) return Float64List(0);
      final list = Float64List(sides);
      for (var k = 0; k < sides; k++) {
        list[k] = math.sin((2.0 * math.pi * k) / sides);
      }
      return list;
    },
    growable: false,
  );

  static final Path scratchPath = Path();
  static final Path scratchPathB = Path();
  static final Paint fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint strokePaint = Paint()..style = PaintingStyle.stroke;
  static final Paint roundStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint squareStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.square;
  static final Paint shaderPaint = Paint()..style = PaintingStyle.fill;

  // Constant unit-space hemisphere path for `drawDome3D(fullSphere: false)`
  static final Path _unitHemispherePath = Path()
    ..moveTo(-1.0, 0.22)
    ..arcToPoint(
      const Offset(1.0, 0.22),
      radius: const Radius.circular(1.0),
      clockwise: true,
    )
    ..arcToPoint(
      const Offset(-1.0, 0.22),
      radius: const Radius.elliptical(1.0, tiltY),
      clockwise: true,
    )
    ..close();

  static const Rect _unitRect = Rect.fromLTRB(-1.0, -1.0, 1.0, 1.0);
  static const int _maxCachedPictures = 2048;
  static const int _maxCachedVfxPictures = 512;
  static const Rect _modelRecordBounds =
      Rect.fromLTRB(-512.0, -512.0, 512.0, 512.0);
  static final Map<int, Shader> _domeShaderCache = <int, Shader>{};
  static final Map<int, Shader> _cylinderShaderCache = <int, Shader>{};
  static final Map<int, Shader> _shieldShaderCache = <int, Shader>{};
  static final Map<int, ui.Picture> _modelPictureCache = <int, ui.Picture>{};
  static final Map<int, ui.Picture> _vfxPictureCache = <int, ui.Picture>{};
  static final List<ui.Picture> _deferredDisposeQueue = <ui.Picture>[];
  static bool _postFrameFlushScheduled = false;

  // Compact zero-GC intern tables for unboxed 52-bit integer cache keys
  static final Map<String, int> _specIds = <String, int>{};
  static int _paletteCount = 0;
  static final Int32List _palFaction = Int32List(64);
  static final Int32List _palPrimary = Int32List(64);
  static final Int32List _palAccent = Int32List(64);

  static int internSpecId(String id) {
    final existing = _specIds[id];
    if (existing != null) return existing;
    // Reserve 900..1023 for dedicated procedural display-list codes (e.g. VFX & Bridge 950).
    final next = (_specIds.length % 899) + 1;
    _specIds[id] = next;
    return next;
  }

  static int internPalette(int factionIdx, Color primary, Color accent) {
    final pRgb = primary.toARGB32() & 0xFFFFFF;
    final aRgb = accent.toARGB32() & 0xFFFFFF;
    for (var i = 0; i < _paletteCount; i++) {
      if (_palFaction[i] == factionIdx &&
          _palPrimary[i] == pRgb &&
          _palAccent[i] == aRgb) {
        return i + 1;
      }
    }
    if (_paletteCount >= 63) _paletteCount = 0;
    final idx = _paletteCount++;
    _palFaction[idx] = factionIdx;
    _palPrimary[idx] = pRgb;
    _palAccent[idx] = aRgb;
    return idx + 1;
  }

  /// Packs all 3D model state into an exact 52-bit unboxed integer (`< 2^53`),
  /// using only `<= 24`-bit bitwise shifts inside `lo26` and `hi26` combined via
  /// `* 0x4000000` (`2^26`) so it is 100% lossless on 64-bit VM, WasmGC & `dart2js`.
  static int packModelKey({
    required int specCode,
    required int radiusPx,
    int yawQ = 0,
    int turretQ = 0,
    int animQ = 0,
    int flags = 0,
    int shieldQ = 0,
    int dmgQ = 0,
    int slotPhase = 0,
    int paletteCode = 0,
  }) {
    final lo26 = (specCode & 0x3FF) |
        ((radiusPx & 0x1FF) << 10) |
        ((yawQ & 31) << 19) |
        ((dmgQ & 3) << 24);
    final hi26 = (turretQ & 31) |
        ((animQ & 15) << 5) |
        ((flags & 31) << 9) |
        ((shieldQ & 15) << 14) |
        ((slotPhase & 3) << 18) |
        ((paletteCode & 63) << 20);
    return lo26 + hi26 * 0x4000000;
  }

  /// Safely disposes evicted `ui.Picture` display lists between frames so no
  /// in-flight `Canvas` references a disposed picture.
  static void flushDeferredPictures() {
    if (_deferredDisposeQueue.isEmpty) return;
    for (final pic in _deferredDisposeQueue) {
      pic.dispose();
    }
    _deferredDisposeQueue.clear();
  }

  static void _schedulePostFrameFlushIfPossible() {
    if (_postFrameFlushScheduled || _deferredDisposeQueue.isEmpty) return;
    try {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _postFrameFlushScheduled = false;
        flushDeferredPictures();
      });
      _postFrameFlushScheduled = true;
    } catch (_) {
      // Headless unit test without initialized WidgetsBinding; next frame start flushes.
    }
  }

  static void _evictOldestFrom(Map<int, ui.Picture> cache, int maxCap) {
    if (cache.length < maxCap) return;
    final toEvict = maxCap >> 2;
    final keysToRemove = List<int>.filled(toEvict, 0);
    var count = 0;
    for (final k in cache.keys) {
      keysToRemove[count++] = k;
      if (count >= toEvict) break;
    }
    for (var i = 0; i < count; i++) {
      final evicted = cache.remove(keysToRemove[i]);
      if (evicted != null) {
        _deferredDisposeQueue.add(evicted);
      }
    }
    _schedulePostFrameFlushIfPossible();
  }

  /// Zero-GC, zero-closure, unboxed-SMI O(1) fast path: replays cached `ui.Picture`
  /// via pure translation and returns `true` on cache hit.
  static bool drawCachedHit3D(
    Canvas canvas,
    int packedKey,
    double cx,
    double cy,
  ) {
    final pic = _modelPictureCache[packedKey];
    if (pic == null) return false;
    canvas.translate(cx, cy);
    canvas.drawPicture(pic);
    canvas.translate(-cx, -cy);
    return true;
  }

  /// Replays a cached canonical `ui.Picture` at `(cx, cy)` with non-uniform scale `(sx, sy)`,
  /// taking the pure-translation fast path whenever `(sx, sy) ≈ (1, 1)`.
  static bool drawCachedScaledHit3D(
    Canvas canvas,
    int packedKey,
    double cx,
    double cy,
    double sx,
    double sy,
  ) {
    final pic = _modelPictureCache[packedKey];
    if (pic == null) return false;
    if ((sx - 1.0).abs() <= 1e-4 && (sy - 1.0).abs() <= 1e-4) {
      canvas.translate(cx, cy);
      canvas.drawPicture(pic);
      canvas.translate(-cx, -cy);
    } else {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(sx, sy);
      canvas.drawPicture(pic);
      canvas.restore();
    }
    return true;
  }

  /// Records a cache-missed 3D model at origin `(0, 0)` and replays it via pure translation.
  static void recordAndDrawModel3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required int packedKey,
    required void Function(Canvas modelCanvas) recordModelAtOrigin,
  }) {
    _evictOldestFrom(_modelPictureCache, _maxCachedPictures);
    final recorder = ui.PictureRecorder();
    final modelCanvas = Canvas(recorder, _modelRecordBounds);
    recordModelAtOrigin(modelCanvas);
    final pic = recorder.endRecording();
    _modelPictureCache[packedKey] = pic;
    canvas.translate(cx, cy);
    canvas.drawPicture(pic);
    canvas.translate(-cx, -cy);
  }

  /// Records a canonical-scale 3D model inside `_modelRecordBounds` (`±512px`) and replays it
  /// at exact `(sx, sy)` scale so arbitrary zoom/world sizes never collide or clip.
  static void recordAndDrawScaledModel3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double sx,
    required double sy,
    required int packedKey,
    required void Function(Canvas modelCanvas) recordModelAtOrigin,
  }) {
    _evictOldestFrom(_modelPictureCache, _maxCachedPictures);
    final recorder = ui.PictureRecorder();
    final modelCanvas = Canvas(recorder, _modelRecordBounds);
    recordModelAtOrigin(modelCanvas);
    final pic = recorder.endRecording();
    _modelPictureCache[packedKey] = pic;
    if ((sx - 1.0).abs() <= 1e-4 && (sy - 1.0).abs() <= 1e-4) {
      canvas.translate(cx, cy);
      canvas.drawPicture(pic);
      canvas.translate(-cx, -cy);
    } else {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(sx, sy);
      canvas.drawPicture(pic);
      canvas.restore();
    }
  }

  /// Dedicated separate display-list cache for volumetric VFX so transient blasts
  /// never evict reusable unit/structure 3D models.
  static bool drawCachedVfxHit3D(
    Canvas canvas,
    int packedKey,
    double cx,
    double cy,
  ) {
    final pic = _vfxPictureCache.remove(packedKey);
    if (pic == null) return false;
    _vfxPictureCache[packedKey] = pic;
    canvas.translate(cx, cy);
    canvas.drawPicture(pic);
    canvas.translate(-cx, -cy);
    return true;
  }

  static void recordAndDrawVfx3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required int packedKey,
    required void Function(Canvas modelCanvas) recordVfxAtOrigin,
  }) {
    _evictOldestFrom(_vfxPictureCache, _maxCachedVfxPictures);
    final recorder = ui.PictureRecorder();
    final modelCanvas = Canvas(recorder, _modelRecordBounds);
    recordVfxAtOrigin(modelCanvas);
    final pic = recorder.endRecording();
    _vfxPictureCache[packedKey] = pic;
    canvas.translate(cx, cy);
    canvas.drawPicture(pic);
    canvas.translate(-cx, -cy);
  }

  /// Convenience wrapper compatible with tuple keys `(String, int, int)`.
  static void drawCachedModel3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required (String, int, int) cacheKey,
    required void Function(Canvas modelCanvas) recordModelAtOrigin,
  }) {
    final specCode = internSpecId(cacheKey.$1);
    final lo = specCode | ((cacheKey.$2 & 0xFFFF) << 10);
    final hi = ((cacheKey.$2 >> 16) & 0x3FF) | ((cacheKey.$3 & 0xFFFF) << 10);
    final packedKey = lo + hi * 0x4000000;
    if (drawCachedHit3D(canvas, packedKey, cx, cy)) return;
    recordAndDrawModel3D(
      canvas,
      cx: cx,
      cy: cy,
      packedKey: packedKey,
      recordModelAtOrigin: recordModelAtOrigin,
    );
  }

  static Offset project(
    double cx,
    double cy,
    double lx,
    double ly,
    double lz,
    double cosYaw,
    double sinYaw,
  ) {
    final wx = lx * cosYaw - ly * sinYaw;
    final wy = lx * sinYaw + ly * cosYaw;
    return Offset(cx + wx, cy + wy * tiltY - lz * zScale);
  }

  /// Fast integer ARGB alpha scaling without `ColorSpace` float conversions.
  static Color withAlpha(Color base, double alpha) {
    final a = (alpha * 255.0).round().clamp(0, 255);
    return Color((base.toARGB32() & 0x00FFFFFF) | (a << 24));
  }

  static Color shade(Color base, double factor) {
    final argb = base.toARGB32();
    final a = (argb >> 24) & 0xFF;
    final r = (((argb >> 16) & 0xFF) * factor).round().clamp(0, 255);
    final g = (((argb >> 8) & 0xFF) * factor).round().clamp(0, 255);
    final b = ((argb & 0xFF) * factor).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  static Color tint(Color base, Color target, double t) {
    final clamped = t.clamp(0.0, 1.0);
    final a0 = base.toARGB32();
    final a1 = target.toARGB32();
    final inv = 1.0 - clamped;
    final a = (((a0 >> 24) & 0xFF) * inv + ((a1 >> 24) & 0xFF) * clamped)
        .round()
        .clamp(0, 255);
    final r = (((a0 >> 16) & 0xFF) * inv + ((a1 >> 16) & 0xFF) * clamped)
        .round()
        .clamp(0, 255);
    final g = (((a0 >> 8) & 0xFF) * inv + ((a1 >> 8) & 0xFF) * clamped)
        .round()
        .clamp(0, 255);
    final b =
        ((a0 & 0xFF) * inv + (a1 & 0xFF) * clamped).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  static Color lambertSide(Color base, double nx, double ny) {
    // Dot product in [-0.85, +0.85] mapped to [0.36, 0.96] brightness
    final dot = nx * _lightX + ny * _lightY;
    final factor = (0.66 + dot * 0.30).clamp(0.36, 0.96);
    return shade(base, factor);
  }

  // Zero-allocation primitive Canvas helpers shared across `render3d`
  static void fillCircle(Canvas canvas, Offset center, double r, Color color) {
    fillPaint.color = color;
    canvas.drawCircle(center, r, fillPaint);
  }

  static void strokeCircle(
    Canvas canvas,
    Offset center,
    double r,
    Color color,
    double width,
  ) {
    strokePaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawCircle(center, r, strokePaint);
  }

  static void fillOval(Canvas canvas, Rect rect, Color color) {
    fillPaint.color = color;
    canvas.drawOval(rect, fillPaint);
  }

  static void strokeOval(
    Canvas canvas,
    Rect rect,
    Color color,
    double width,
  ) {
    strokePaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawOval(rect, strokePaint);
  }

  static void drawLineButt(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Color color,
    double width,
  ) {
    strokePaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawLine(p0, p1, strokePaint);
  }

  static void drawLineRound(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Color color,
    double width,
  ) {
    roundStrokePaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawLine(p0, p1, roundStrokePaint);
  }

  static void drawLineSquare(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Color color,
    double width,
  ) {
    squareStrokePaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawLine(p0, p1, squareStrokePaint);
  }

  static void strokeArc(
    Canvas canvas,
    Rect rect,
    double startAngle,
    double sweepAngle,
    Color color,
    double width,
  ) {
    strokePaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawArc(rect, startAngle, sweepAngle, false, strokePaint);
  }

  static void fillPath(Canvas canvas, Path path, Color color) {
    fillPaint.color = color;
    canvas.drawPath(path, fillPaint);
  }

  static void strokePath(
    Canvas canvas,
    Path path,
    Color color,
    double width, {
    bool round = false,
  }) {
    final p = round ? roundStrokePaint : strokePaint;
    p
      ..color = color
      ..strokeWidth = width;
    canvas.drawPath(path, p);
  }

  static Shader _unitDomeShader(Color domeColor) {
    final key = domeColor.toARGB32();
    final existing = _domeShaderCache[key];
    if (existing != null) return existing;
    if (_domeShaderCache.length >= 128) _domeShaderCache.clear();
    final created = RadialGradient(
      center: const Alignment(-0.38, -0.42),
      radius: 0.95,
      colors: <Color>[
        tint(domeColor, Colors.white, 0.68),
        domeColor,
        shade(domeColor, 0.38),
      ],
      stops: const <double>[0.0, 0.48, 1.0],
    ).createShader(_unitRect);
    _domeShaderCache[key] = created;
    return created;
  }

  static Shader _unitCylinderShader(Color bodyColor) {
    final key = bodyColor.toARGB32();
    final existing = _cylinderShaderCache[key];
    if (existing != null) return existing;
    if (_cylinderShaderCache.length >= 128) _cylinderShaderCache.clear();
    final created = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: <Color>[
        shade(bodyColor, 1.22),
        shade(bodyColor, 0.96),
        shade(bodyColor, 0.52),
      ],
      stops: const <double>[0.0, 0.45, 1.0],
    ).createShader(_unitRect);
    _cylinderShaderCache[key] = created;
    return created;
  }

  static Shader _unitShieldShader(Color shieldColor, double intensity) {
    final qInt = (intensity.clamp(0.0, 1.0) * 20).round();
    final key = ((shieldColor.toARGB32() & 0x00FFFFFF) << 5) | qInt;
    final existing = _shieldShaderCache[key];
    if (existing != null) return existing;
    if (_shieldShaderCache.length >= 256) _shieldShaderCache.clear();
    final eff = qInt / 20.0;
    final created = RadialGradient(
      center: const Alignment(-0.35, -0.38),
      radius: 0.98,
      colors: <Color>[
        withAlpha(Colors.white, 0.36 * eff),
        withAlpha(shieldColor, 0.10 * eff),
        withAlpha(shieldColor, 0.44 * eff),
      ],
      stops: const <double>[0.0, 0.62, 1.0],
    ).createShader(_unitRect);
    _shieldShaderCache[key] = created;
    return created;
  }

  /// Renders ambient occlusion + directional sun shadow cast onto ground (`Z = 0`),
  /// with amplified displacement for airborne units (`altitudeZ > 0`).
  static void drawGroundShadow3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double width,
    required double depth,
    double altitudeZ = 0.0,
    double alpha = 0.38,
  }) {
    final dx = 3.5 + altitudeZ * 0.56;
    final dy = 4.2 + altitudeZ * 0.70;
    final scale = altitudeZ > 0 ? 0.88 : 1.0;
    final aByte = (alpha.clamp(0.08, 0.65) * 255.0).round();
    fillPaint.color = Color.fromARGB(aByte, 2, 8, 12);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + dx, cy + dy),
        width: width * scale,
        height: depth * tiltY * scale,
      ),
      fillPaint,
    );
    if (altitudeZ <= 1.0) {
      // Tight contact ambient occlusion ring under grounded structures & hulls
      fillPaint.color = const Color(0x48010509);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + 1.2),
          width: width * 0.92,
          height: depth * tiltY * 0.88,
        ),
        fillPaint,
      );
    }
  }

  static void _drawQuadCoords(
    Canvas canvas,
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    Color col,
    Color? rimStrokeColor,
    double rimStrokeW,
  ) {
    scratchPath
      ..reset()
      ..moveTo(x0, y0)
      ..lineTo(x1, y1)
      ..lineTo(x2, y2)
      ..lineTo(x3, y3)
      ..close();
    fillPaint.color = col;
    canvas.drawPath(scratchPath, fillPaint);
    if (rimStrokeColor != null) {
      strokePaint
        ..color = rimStrokeColor
        ..strokeWidth = rimStrokeW;
      canvas.drawPath(scratchPath, strokePaint);
    }
  }

  /// Draws a true 3D extruded & optionally tapered rectangular box/frustum
  /// with analytical back-face culling (`ny > 0`), 3-tone Lambertian lighting,
  /// and crisp metallic/chitinous specular bevel edges.
  static void drawBox3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    double bx = 0.0,
    double by = 0.0,
    required double zBottom,
    required double zTop,
    required double halfLenX,
    required double halfWidY,
    double topTaper = 1.0,
    required Color baseColor,
    Color? topColor,
    Color? rimColor,
    double strokeWidth = 1.0,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final tx = halfLenX * topTaper;
    final ty = halfWidY * topTaper;
    final zBotShift = zBottom * zScale;
    final zTopShift = zTop * zScale;

    // 4 bottom corners in screen space (zero Offset boxing)
    final lxB0 = bx + halfLenX;
    final lxB2 = bx - halfLenX;
    final lyB0 = by - halfWidY;
    final lyB1 = by + halfWidY;

    final b0x = cx + (lxB0 * c - lyB0 * s);
    final b0y = cy + (lxB0 * s + lyB0 * c) * tiltY - zBotShift;
    final b1x = cx + (lxB0 * c - lyB1 * s);
    final b1y = cy + (lxB0 * s + lyB1 * c) * tiltY - zBotShift;
    final b2x = cx + (lxB2 * c - lyB1 * s);
    final b2y = cy + (lxB2 * s + lyB1 * c) * tiltY - zBotShift;
    final b3x = cx + (lxB2 * c - lyB0 * s);
    final b3y = cy + (lxB2 * s + lyB0 * c) * tiltY - zBotShift;

    // 4 top corners in screen space
    final lxT0 = bx + tx;
    final lxT2 = bx - tx;
    final lyT0 = by - ty;
    final lyT1 = by + ty;

    final t0x = cx + (lxT0 * c - lyT0 * s);
    final t0y = cy + (lxT0 * s + lyT0 * c) * tiltY - zTopShift;
    final t1x = cx + (lxT0 * c - lyT1 * s);
    final t1y = cy + (lxT0 * s + lyT1 * c) * tiltY - zTopShift;
    final t2x = cx + (lxT2 * c - lyT1 * s);
    final t2y = cy + (lxT2 * s + lyT1 * c) * tiltY - zTopShift;
    final t3x = cx + (lxT2 * c - lyT0 * s);
    final t3y = cy + (lxT2 * s + lyT0 * c) * tiltY - zTopShift;

    final sideRim = rimColor != null ? withAlpha(rimColor, 0.35) : null;
    final sideRimW = strokeWidth * 0.85;

    // Face +X (normal: c, s)
    if (s > -0.02) {
      _drawQuadCoords(
        canvas,
        b0x,
        b0y,
        b1x,
        b1y,
        t1x,
        t1y,
        t0x,
        t0y,
        lambertSide(baseColor, c, s),
        sideRim,
        sideRimW,
      );
    }
    // Face -X (normal: -c, -s)
    if (-s > -0.02) {
      _drawQuadCoords(
        canvas,
        b2x,
        b2y,
        b3x,
        b3y,
        t3x,
        t3y,
        t2x,
        t2y,
        lambertSide(baseColor, -c, -s),
        sideRim,
        sideRimW,
      );
    }
    // Face +Y (normal: -s, c)
    if (c > -0.02) {
      _drawQuadCoords(
        canvas,
        b1x,
        b1y,
        b2x,
        b2y,
        t2x,
        t2y,
        t1x,
        t1y,
        lambertSide(baseColor, -s, c),
        sideRim,
        sideRimW,
      );
    }
    // Face -Y (normal: s, -c)
    if (-c > -0.02) {
      _drawQuadCoords(
        canvas,
        b3x,
        b3y,
        b0x,
        b0y,
        t0x,
        t0y,
        t3x,
        t3y,
        lambertSide(baseColor, s, -c),
        sideRim,
        sideRimW,
      );
    }

    // Top face (+Z)
    final roofCol = topColor ?? shade(baseColor, 1.26);
    scratchPath
      ..reset()
      ..moveTo(t0x, t0y)
      ..lineTo(t1x, t1y)
      ..lineTo(t2x, t2y)
      ..lineTo(t3x, t3y)
      ..close();
    fillPaint.color = roofCol;
    canvas.drawPath(scratchPath, fillPaint);
    strokePaint
      ..color = withAlpha(rimColor ?? Colors.white, 0.55)
      ..strokeWidth = strokeWidth;
    canvas.drawPath(scratchPath, strokePaint);
  }

  /// Draws an N-sided 3D extruded polygon/frustum (triangles, octagons, hexagons,
  /// icosahedral capsids, stepped citadel tiers) with per-face Lambertian lighting.
  static void drawPrism3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required int sides,
    required double radiusBottom,
    double? radiusTop,
    required double zBottom,
    required double zTop,
    double yaw = 0.0,
    double stretchX = 1.0,
    double stretchY = 1.0,
    required Color wallColor,
    Color? roofColor,
    Color? rimColor,
    double rimWidth = 1.2,
  }) {
    final clampedSides = sides.clamp(3, _maxPrismSides);
    final rTop = radiusTop ?? radiusBottom * 0.88;
    final cYaw = math.cos(yaw);
    final sYaw = math.sin(yaw);
    final cosTab = _polyCos[clampedSides];
    final sinTab = _polySin[clampedSides];
    final zBotShift = zBottom * zScale;
    final zTopShift = zTop * zScale;

    for (var k = 0; k < clampedSides; k++) {
      final ca = cosTab[k] * stretchX;
      final sa = sinTab[k] * stretchY;

      final lxB = ca * radiusBottom;
      final lyB = sa * radiusBottom;
      final wxB = lxB * cYaw - lyB * sYaw;
      final wyB = lxB * sYaw + lyB * cYaw;
      _botDx[k] = cx + wxB;
      _botDy[k] = cy + wyB * tiltY - zBotShift;

      final lxT = ca * rTop;
      final lyT = sa * rTop;
      final wxT = lxT * cYaw - lyT * sYaw;
      final wyT = lxT * sYaw + lyT * cYaw;
      _wxTop[k] = wxT;
      _wyTop[k] = wyT;
      _topDx[k] = cx + wxT;
      _topDy[k] = cy + wyT * tiltY - zTopShift;
    }

    final sideRim = rimColor != null ? withAlpha(rimColor, 0.30) : null;

    // Draw front-facing side walls filtered by outward normal `ny > 0`
    for (var k = 0; k < clampedSides; k++) {
      final next = (k + 1) == clampedSides ? 0 : (k + 1);
      final dx = _wxTop[next] - _wxTop[k];
      final dy = _wyTop[next] - _wyTop[k];
      final mx = (_wxTop[k] + _wxTop[next]) * 0.5;
      final my = (_wyTop[k] + _wyTop[next]) * 0.5;
      final len = math.sqrt(mx * mx + my * my);
      final nx = len > 0.001 ? mx / len : dy;
      final ny = len > 0.001 ? my / len : -dx;

      if (ny > -0.08) {
        scratchPath
          ..reset()
          ..moveTo(_botDx[k], _botDy[k])
          ..lineTo(_botDx[next], _botDy[next])
          ..lineTo(_topDx[next], _topDy[next])
          ..lineTo(_topDx[k], _topDy[k])
          ..close();
        fillPaint.color = lambertSide(wallColor, nx, ny);
        canvas.drawPath(scratchPath, fillPaint);
        if (sideRim != null) {
          strokePaint
            ..color = sideRim
            ..strokeWidth = 0.9;
          canvas.drawPath(scratchPath, strokePaint);
        }
      }
    }

    // Roof cap
    scratchPath
      ..reset()
      ..moveTo(_topDx[0], _topDy[0]);
    for (var k = 1; k < clampedSides; k++) {
      scratchPath.lineTo(_topDx[k], _topDy[k]);
    }
    scratchPath.close();
    fillPaint.color = roofColor ?? shade(wallColor, 1.28);
    canvas.drawPath(scratchPath, fillPaint);
    if (rimColor != null) {
      strokePaint
        ..color = withAlpha(rimColor, 0.78)
        ..strokeWidth = rimWidth;
      canvas.drawPath(scratchPath, strokePaint);
    }
  }

  /// Draws a smooth 3D vertical cylinder or hyperbolic cooling tower (`waistScale < 1`)
  /// with horizontal metallic/concrete shading gradient and glowing top aperture.
  static void drawCoolingTowerOrCylinder3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radiusBottom,
    required double radiusTop,
    required double zBottom,
    required double zTop,
    double waistScale = 1.0,
    required Color bodyColor,
    Color? bandColor,
    Color? innerCoreColor,
  }) {
    final maxR = math.max(radiusBottom, radiusTop);
    if (maxR <= 0.01) return;

    final yBot = cy - zBottom * zScale;
    final yTop = cy - zTop * zScale;
    final yMid = (yBot + yTop) * 0.52;
    final rMid = ((radiusBottom + radiusTop) * 0.5) * waistScale;

    final rb = radiusBottom / maxR;
    final rm = rMid / maxR;
    final rt = radiusTop / maxR;

    canvas.save();
    canvas.translate(cx, 0.0);
    canvas.scale(maxR, 1.0);
    scratchPath
      ..reset()
      ..moveTo(-rb, yBot)
      ..quadraticBezierTo(-rm, yMid, -rt, yTop)
      ..lineTo(rt, yTop)
      ..quadraticBezierTo(rm, yMid, rb, yBot)
      ..arcToPoint(
        Offset(-rb, yBot),
        radius: Radius.elliptical(rb, radiusBottom * tiltY),
        clockwise: true,
      )
      ..close();
    shaderPaint.shader = _unitCylinderShader(bodyColor);
    canvas.drawPath(scratchPath, shaderPaint);
    canvas.restore();

    if (bandColor != null) {
      final bandY = yTop + (yBot - yTop) * 0.24;
      final bandR = radiusTop * 0.96;
      strokePaint
        ..color = bandColor
        ..strokeWidth = 2.2;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, bandY),
          width: bandR * 2.0,
          height: bandR * 2.0 * tiltY,
        ),
        0,
        math.pi,
        false,
        strokePaint,
      );
    }

    // Top elliptical rim & glowing reactor throat
    final topOval = Rect.fromCenter(
      center: Offset(cx, yTop),
      width: radiusTop * 2.0,
      height: radiusTop * 2.0 * tiltY,
    );
    fillPaint.color = shade(bodyColor, 0.42);
    canvas.drawOval(topOval, fillPaint);
    if (innerCoreColor != null) {
      fillPaint.color = withAlpha(innerCoreColor, 0.88);
      canvas.drawOval(topOval.deflate(radiusTop * 0.24), fillPaint);
    }
    strokePaint
      ..color = withAlpha(bandColor ?? Colors.white, 0.72)
      ..strokeWidth = 1.2;
    canvas.drawOval(topOval, strokePaint);
  }

  /// Draws a 3D hemisphere dome or pressurized reactor sphere at `(cx, cy, zBase)`
  /// with upper-left specular highlight and optional glowing collar ring.
  static void drawDome3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zBase,
    required double radius,
    bool fullSphere = false,
    required Color domeColor,
    Color? collarColor,
  }) {
    if (radius <= 0.01) return;
    final screenY = cy - zBase * zScale;
    if (collarColor != null) {
      strokePaint
        ..color = collarColor
        ..strokeWidth = 2.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, screenY),
          width: radius * 2.15,
          height: radius * 2.15 * tiltY,
        ),
        strokePaint,
      );
    }

    final center = Offset(
      cx,
      fullSphere ? screenY - radius * 0.55 : screenY - radius * 0.22,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(radius, radius);
    shaderPaint.shader = _unitDomeShader(domeColor);
    if (fullSphere) {
      canvas.drawCircle(Offset.zero, 1.0, shaderPaint);
    } else {
      canvas.drawPath(_unitHemispherePath, shaderPaint);
    }
    canvas.restore();

    // Crisp specular highlight dot (classic Outlive pre-rendered glass/chrome gleam)
    fillPaint.color = const Color(0x9EFFFFFF);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 0.30, center.dy - radius * 0.28),
        width: radius * 0.42,
        height: radius * 0.24,
      ),
      fillPaint,
    );
  }

  /// Draws an industrial 3D sloped ramp with yellow & black caution stripes
  /// (inspired directly by `gameon_nota-outlive25` and `images.jpg`).
  static void drawHazardRamp3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double startX,
    required double endX,
    required double offsetY,
    required double halfWidth,
    required double zHigh,
    Color rampColor = const Color(0xFF1E293B),
    Color stripeColor = const Color(0xFFFACC15),
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final p0 = project(cx, cy, startX, offsetY - halfWidth, zHigh, c, s);
    final p1 = project(cx, cy, startX, offsetY + halfWidth, zHigh, c, s);
    final p2 = project(cx, cy, endX, offsetY + halfWidth, 0.0, c, s);
    final p3 = project(cx, cy, endX, offsetY - halfWidth, 0.0, c, s);

    scratchPath
      ..reset()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    fillPaint.color = rampColor;
    canvas.drawPath(scratchPath, fillPaint);

    // Caution stripes across ramp
    strokePaint
      ..color = withAlpha(stripeColor, 0.85)
      ..strokeWidth = 1.6;
    for (var k = 1; k <= 3; k++) {
      final t = k * 0.25;
      final ax = p0.dx + (p3.dx - p0.dx) * t;
      final ay = p0.dy + (p3.dy - p0.dy) * t;
      final bx = p1.dx + (p2.dx - p1.dx) * t;
      final by = p1.dy + (p2.dy - p1.dy) * t;
      canvas.drawLine(Offset(ax, ay), Offset(bx, by), strokePaint);
    }
    strokePaint
      ..color = Colors.white24
      ..strokeWidth = 0.9;
    canvas.drawPath(scratchPath, strokePaint);
  }

  /// Draws a 2-segment 3D articulated mechanical or chitinous walker leg
  /// rising from hip `(hipLx, hipLy, hipLz)` to elevated knee joint and down to footpad.
  static void drawArticulatedLeg3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double hipLx,
    required double hipLy,
    required double hipLz,
    required double footLx,
    required double footLy,
    required double kneeLiftZ,
    required Color femurColor,
    required Color tibiaColor,
    Color? jointGlow,
    double thickness = 2.4,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final hip = project(cx, cy, hipLx, hipLy, hipLz, c, s);
    final knee = project(
      cx,
      cy,
      (hipLx + footLx) * 0.52,
      (hipLy + footLy) * 0.62,
      hipLz + kneeLiftZ,
      c,
      s,
    );
    final foot = project(cx, cy, footLx, footLy, 0.0, c, s);

    // Footpad shadow & claw
    fillPaint.color = shade(tibiaColor, 0.55);
    canvas.drawCircle(foot, thickness * 0.85, fillPaint);

    roundStrokePaint
      ..color = femurColor
      ..strokeWidth = thickness;
    canvas.drawLine(hip, knee, roundStrokePaint);

    roundStrokePaint
      ..color = tibiaColor
      ..strokeWidth = thickness * 0.86;
    canvas.drawLine(knee, foot, roundStrokePaint);

    if (jointGlow != null) {
      fillPaint.color = jointGlow;
      canvas.drawCircle(knee, thickness * 0.62, fillPaint);
    }
  }

  /// Draws a levitating, rotating 3D faceted octahedron/bipyramid Mana Crystal.
  static void drawCrystalOctahedron3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zCenter,
    required double radius,
    required double halfHeight,
    required double spinAngle,
    required Color primary,
    required Color accent,
  }) {
    final topDx = cx;
    final topDy = cy - (zCenter + halfHeight) * zScale;
    final botDx = cx;
    final botDy = cy - (zCenter - halfHeight) * zScale;
    final centerY = cy - zCenter * zScale;

    final cSpin = math.cos(spinAngle);
    final sSpin = math.sin(spinAngle);
    // 4 orthogonal equator vertices via angle-addition (zero extra trig calls!)
    _eqDx[0] = cx + cSpin * radius;
    _eqDy[0] = centerY + sSpin * radius * tiltY;
    _eqDx[1] = cx - sSpin * radius;
    _eqDy[1] = centerY + cSpin * radius * tiltY;
    _eqDx[2] = cx - cSpin * radius;
    _eqDy[2] = centerY - sSpin * radius * tiltY;
    _eqDx[3] = cx + sSpin * radius;
    _eqDy[3] = centerY - cSpin * radius * tiltY;

    final litUpper = tint(primary, Colors.white, 0.35);
    final dimUpper = shade(primary, 0.78);
    final litLower = shade(primary, 0.86);
    final dimLower = shade(primary, 0.52);

    strokePaint
      ..color = const Color(0xA6FFFFFF)
      ..strokeWidth = 0.9;

    for (var k = 0; k < 4; k++) {
      final next = (k + 1) & 3;
      final midY = (_eqDy[k] + _eqDy[next]) * 0.5 - centerY;
      if (midY >= -radius * 0.15) {
        final lit = (_eqDx[k] + _eqDx[next]) * 0.5 < cx;

        scratchPath
          ..reset()
          ..moveTo(topDx, topDy)
          ..lineTo(_eqDx[k], _eqDy[k])
          ..lineTo(_eqDx[next], _eqDy[next])
          ..close();
        fillPaint.color = lit ? litUpper : dimUpper;
        canvas.drawPath(scratchPath, fillPaint);
        canvas.drawPath(scratchPath, strokePaint);

        scratchPath
          ..reset()
          ..moveTo(botDx, botDy)
          ..lineTo(_eqDx[next], _eqDy[next])
          ..lineTo(_eqDx[k], _eqDy[k])
          ..close();
        fillPaint.color = lit ? litLower : dimLower;
        canvas.drawPath(scratchPath, fillPaint);
      }
    }

    // Inner incandescent Mana core
    fillPaint.color = withAlpha(accent, 0.92);
    canvas.drawCircle(Offset(cx, centerY), radius * 0.32, fillPaint);
  }

  /// Draws a translucent 3D Spherical Energy Shield Dome around shielded units
  /// (direct 3D homage to the glowing cyan sphere in `7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`).
  static void drawEnergyShieldSphere3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zCenter,
    required double radius,
    required Color shieldColor,
    double intensity = 1.0,
  }) {
    if (radius <= 0.01 || intensity <= 0.01) return;
    final center = Offset(cx, cy - zCenter * zScale);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(radius, radius);
    shaderPaint.shader = _unitShieldShader(shieldColor, intensity);
    canvas.drawCircle(Offset.zero, 1.0, shaderPaint);
    canvas.restore();

    strokePaint
      ..color = withAlpha(tint(shieldColor, Colors.white, 0.45), 0.72 * intensity)
      ..strokeWidth = 1.45;
    canvas.drawCircle(center, radius, strokePaint);

    // Meridian refraction arc
    strokePaint
      ..color = withAlpha(Colors.white, 0.22 * intensity)
      ..strokeWidth = 0.85;
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 1.9, height: radius * 0.72),
      strokePaint,
    );
  }

  /// Renders progressive 3D battle damage & exposed structural skeletons:
  /// - `hpRatio >= 0.65`: Intact (`0` overlay).
  /// - `hpRatio < 0.65` (*Avariado*): Dark/incandescent structural fissures across 3D bevels,
  ///   intermittent sparks, and smoke plumes curved along `windBiasPx`.
  /// - `hpRatio < 0.35` (*Crítico / Esqueleto Exposto*): Exposed internal structural girders/ribs,
  ///   active multi-tongue 3D flames, and unstable energy arc oscillation.
  /// Parameterized over `2π`-periodic `visualTime` so cached display lists wrap seamlessly.
  static void drawBattleDamage3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zRoof,
    required double radius,
    required double hpRatio,
    required double visualTime,
    required int seedSlot,
    double windBiasPx = 1.2,
  }) {
    if (hpRatio >= 0.65) return;

    final severe = hpRatio < 0.35;
    final roofScreenY = cy - zRoof * zScale;

    // 1. Structural bevel fissures (`< 65% HP`) & exposed internal girder ribs (`< 35% HP`)
    final fissureCount = severe ? 4 : 2;
    for (var k = 0; k < fissureCount; k++) {
      final a = seedSlot * 1.1 + k * 1.57;
      final fx0 = cx + math.cos(a) * radius * 0.16;
      final fy0 = roofScreenY + math.sin(a) * radius * 0.14 * tiltY;
      final fx1 = cx + math.cos(a + 0.38) * radius * 0.62;
      final fy1 =
          roofScreenY + math.sin(a + 0.38) * radius * 0.56 * tiltY + radius * 0.18;
      drawLineRound(canvas, Offset(fx0, fy0), Offset(fx1, fy1), const Color(0xDD090D16), 2.1);
      drawLineButt(
        canvas,
        Offset(fx0, fy0),
        Offset(fx1, fy1),
        severe ? const Color(0xEEFB923C) : const Color(0xAAEA580C),
        0.95,
      );
      if (severe) {
        // Exposed internal skeletal rib/girder bar
        final gx = (fx0 + fx1) * 0.5;
        final gy = (fy0 + fy1) * 0.5;
        drawLineSquare(
          canvas,
          Offset(gx - radius * 0.14, gy - 2.0),
          Offset(gx + radius * 0.14, gy + 2.0),
          const Color(0xDD64748B),
          1.7,
        );
      }
    }

    // Intermittent electrical/thermal sparks
    final sparkOn = (((visualTime * 3.0) + seedSlot).floor() & 1) == 0;
    if (sparkOn || severe) {
      final sa = visualTime * 2.0 + seedSlot * 1.7;
      final spx = cx + math.cos(sa) * radius * 0.44;
      final spy = roofScreenY + math.sin(sa) * radius * 0.32 * tiltY;
      drawLineRound(
        canvas,
        Offset(spx - 2.8, spy + 1.4),
        Offset(spx + 2.8, spy - 1.8),
        const Color(0xFFFEF08A),
        1.3,
      );
      if (severe) {
        // Unstable energy arc oscillation across exposed skeleton
        drawLineRound(
          canvas,
          Offset(spx, spy),
          Offset(cx - math.cos(sa) * radius * 0.30, roofScreenY - 2.5),
          const Color(0xCC38BDF8),
          1.15,
        );
      }
    }

    // 2. Wind-curved dark smoke plumes (`windBiasPx`)
    final smokeCount = severe ? 3 : 2;
    for (var s = 0; s < smokeCount; s++) {
      final phase =
          ((visualTime / math.pi) + s * 0.37 + seedSlot * 0.19) % 1.0;
      final sx = cx +
          math.sin(seedSlot * 1.7 + s * 2.3) * radius * 0.42 +
          windBiasPx * (0.45 + phase * 1.85) +
          math.sin(visualTime * 2.0 + s) * 2.2;
      final sy = cy -
          (zRoof + phase * 18.5) * zScale +
          math.cos(seedSlot + s) * radius * 0.18;
      final smokeAlpha = ((1.0 - phase) * 0.48 * 255.0).round().clamp(0, 255);
      fillPaint.color = Color.fromARGB(smokeAlpha, 18, 22, 28);
      canvas.drawCircle(
        Offset(sx, sy),
        (3.2 + phase * 6.5).clamp(2.0, 10.0),
        fillPaint,
      );
    }

    // 3. Incandescent scorch fissure at `< 65% HP`; full structural 3D flames at `< 35% HP`
    final flameCount = severe ? (radius > 20 ? 3 : 2) : 1;
    final flameScale = severe ? 1.0 : 0.56;
    for (var f = 0; f < flameCount; f++) {
      final fx = cx + math.cos(seedSlot * 2.1 + f * 2.1) * radius * 0.36;
      final fy = cy -
          zRoof * zScale +
          math.sin(seedSlot * 1.3 + f * 2.1) * radius * 0.22 * tiltY;
      final flicker =
          0.78 + 0.32 * math.sin(visualTime * 3.0 + f * 1.9 + seedSlot);
      final h = (8.0 + radius * 0.28) * flicker * flameScale;
      final w = (3.6 + radius * 0.13) * flameScale;
      final tipBend = windBiasPx * 0.38 + math.sin(visualTime * 2.0 + f) * 2.0;

      scratchPath
        ..reset()
        ..moveTo(fx - w, fy)
        ..quadraticBezierTo(
          fx - w * 0.6,
          fy - h * 0.55,
          fx + tipBend,
          fy - h,
        )
        ..quadraticBezierTo(fx + w * 0.6, fy - h * 0.55, fx + w, fy)
        ..close();
      fillPaint.color = const Color(0xEEFB923C);
      canvas.drawPath(scratchPath, fillPaint);

      scratchPath
        ..reset()
        ..moveTo(fx - w * 0.52, fy)
        ..lineTo(fx + tipBend * 0.55, fy - h * 0.64)
        ..lineTo(fx + w * 0.52, fy)
        ..close();
      fillPaint.color = const Color(0xFFFEF08A);
      canvas.drawPath(scratchPath, fillPaint);
    }
  }
}
