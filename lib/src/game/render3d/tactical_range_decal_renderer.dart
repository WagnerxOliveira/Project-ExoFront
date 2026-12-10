import 'dart:math' as math;
import 'dart:typed_data';

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import 'iso_volumetric_primitives.dart';

/// Zero-GC, `O(1)` Terrain-Hugging Continuous Hairline Ground Decal Renderer
/// (`v6.6.0+44`) for **100% of structures across all 6 playable Sovereigns**.
///
/// Design invariants:
/// - **Zero dotted/dashed segments, zero yellow secondary rings, zero interior tint,
///   and zero opaque label boxes**.
/// - Samples `128` radial vertices on the `1:1` horizontal world ground plane (matching
///   Euclidean `Fix32` weapon radii) and warps vertically in `O(1)` by real terrain
///   elevation (`terrainElevationMilliAtWorldO1` on Tactical Mountains `A.1`/`A.2` ramps,
///   plateaus, geological fissures, and permanent `[Q]` crater rims/basins).
/// - Modulates stroke opacity subtly across steep shaded slopes (`×0.80`), attenuates
///   inside `fogExplored` (`×0.60`), and cleanly dissolves out at `fogUnexplored` (`0.0`).
/// - Strictly rendered inside the Ground Decal layer below 3D structures, Heroes,
///   troops, tall stealth brushes, and Fog of War.
class TacticalRangeDecalRenderer {
  static const int vertexCount = 128;

  /// `96 / 128 * 2π == 3π/2`, corresponding strictly to North (`cos = 0, sin = -1`).
  static const int northVertexIndex = 96;

  static const double fadeInDurationSec = 0.16;
  static const double breathingHz = 0.4;
  static const double defaultZoomRefCellSize = 36.0;

  static final Float32List cosTable = _buildTrigTable(isCos: true);
  static final Float32List sinTable = _buildTrigTable(isCos: false);

  static Float32List _buildTrigTable({required bool isCos}) {
    final table = Float32List(vertexCount);
    const step = (math.pi * 2.0) / vertexCount;
    for (var i = 0; i < vertexCount; i++) {
      final theta = i * step;
      table[i] = isCos ? math.cos(theta) : math.sin(theta);
    }
    return table;
  }

  // Band IDs:
  // 0: fogUnexplored (0.00 - skipped)
  // 1: fogExplored + shaded slope (0.48)
  // 2: fogExplored flat (0.60)
  // 3: fogVisible + shaded slope (0.80)
  // 4: fogVisible flat (1.00)
  static double _bandMultiplier(int band) {
    return switch (band) {
      1 => 0.48,
      2 => 0.60,
      3 => 0.80,
      4 => 1.00,
      _ => 0.0,
    };
  }

  /// Desaturated ultra-discreet allied core hairline hues per Sovereign.
  static Color allyCoreColor(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => const Color(0xFF66D9FF),
      FactionId.axiomMachine => const Color(0xFF5CE1E6),
      FactionId.chromeCyborg => const Color(0xFF73C7E6),
      FactionId.astralAlien => const Color(0xFF7AA8FF),
      FactionId.gaiaMonster => const Color(0xFF5ED9B5),
      FactionId.phageVirus => const Color(0xFF59D4CC),
      FactionId.neutral => const Color(0xFF66D9FF),
    };
  }

  /// Desaturated ground-scatter Fresnel fringe hues per Sovereign.
  static Color allyFringeColor(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => const Color(0xFF40B8D9),
      FactionId.axiomMachine => const Color(0xFF38A3B8),
      FactionId.chromeCyborg => const Color(0xFF4D94B3),
      FactionId.astralAlien => const Color(0xFF5678CC),
      FactionId.gaiaMonster => const Color(0xFF3DA688),
      FactionId.phageVirus => const Color(0xFF3B9E99),
      FactionId.neutral => const Color(0xFF40B8D9),
    };
  }

  static const Color enemyCoreColor = Color(0xFFE66771);
  static const Color enemyFringeColor = Color(0xFFB34750);

  static int paletteIndex(FactionId faction, {required bool isEnemyOrInvalid}) {
    if (isEnemyOrInvalid) return 6;
    return switch (faction) {
      FactionId.solarHuman => 0,
      FactionId.axiomMachine => 1,
      FactionId.chromeCyborg => 2,
      FactionId.astralAlien => 3,
      FactionId.gaiaMonster => 4,
      FactionId.phageVirus => 5,
      FactionId.neutral => 0,
    };
  }

  // Pre-allocated Zero-GC per-vertex & scratch buffers
  final Float32List _projX = Float32List(vertexCount + 1);
  final Float32List _projY = Float32List(vertexCount + 1);
  final Float32List _elevMilli = Float32List(vertexCount + 1);
  final Uint8List _band = Uint8List(vertexCount);
  final Path _reusablePath = Path();

  final Paint _fringePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);
  final Paint _corePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  final Paint _foundationPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  final Paint _foundationFillPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  final Paint _rallyPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  final Paint _rallyDotPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  final Paint _labelFadePaint = Paint();

  // O(1) Pre-cached `[ ALCANCE: X.X ]` TextPainters (Zero allocations during render)
  final Map<int, TextPainter> _labelCache = <int, TextPainter>{};

  // Temporal 160ms easeOutCubic fade-in tracking
  int _selectionSignature = 0;
  double _selectionFadeSec = fadeInDurationSec;
  double _lastDt = 0.0;
  double _lastEffectiveCoreAlpha = 0.0;

  // O(1) Bimodal artillery range smoothing buffers (`15.5 <-> 3.2`)
  final Int32List _bimodalEntityId = Int32List(SimulationWorld.maxEntities);
  final Float32List _bimodalRadiusCells = Float32List(SimulationWorld.maxEntities);

  Float32List get lastProjectedX => _projX;
  Float32List get lastProjectedY => _projY;
  Uint8List get lastVertexBands => _band;
  double get lastEffectiveCoreAlpha => _lastEffectiveCoreAlpha;

  double get currentSelectionFadeAlpha {
    final t = (_selectionFadeSec / fadeInDurationSec).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(t);
  }

  void syncSelectionSignature(int signature) {
    if (signature == _selectionSignature) return;
    _selectionSignature = signature;
    _selectionFadeSec = signature == 0 ? fadeInDurationSec : 0.0;
  }

  void update(double dt) {
    final safeDt = dt < 0.0 ? 0.0 : dt;
    _lastDt = safeDt;
    if (_selectionFadeSec < fadeInDurationSec) {
      _selectionFadeSec =
          (_selectionFadeSec + safeDt).clamp(0.0, fadeInDurationSec);
    }
  }

  /// Resolves smoothed active tactical radius (`O(1)` per slot) for bimodal weapons.
  double resolveSmoothedRangeCells({
    required int slot,
    required int entityId,
    required double targetRangeCells,
  }) {
    if (slot < 0 || slot >= SimulationWorld.maxEntities) {
      return targetRangeCells;
    }
    if (_bimodalEntityId[slot] != entityId) {
      _bimodalEntityId[slot] = entityId;
      _bimodalRadiusCells[slot] = targetRangeCells;
      return targetRangeCells;
    }
    final cur = _bimodalRadiusCells[slot];
    if ((cur - targetRangeCells).abs() <= 0.015 || _lastDt <= 0.0) {
      _bimodalRadiusCells[slot] = targetRangeCells;
      return targetRangeCells;
    }
    final alpha = 1.0 - math.exp(-_lastDt / 0.065);
    final next = cur + (targetRangeCells - cur) * alpha;
    _bimodalRadiusCells[slot] = next;
    return next;
  }

  /// `O(1)` terrain + crater micro-relief elevation probe in milli-cells (`0..1000+`).
  double sampleVertexElevationMilli(
    SimulationWorld world,
    double wx,
    double wy,
  ) {
    var elev = world.terrainElevationMilliAtWorldO1(wx, wy).toDouble();
    if (world.abilityCraterCount > 0) {
      for (var c = 0; c < SimulationWorld.maxAbilityCraters; c++) {
        if (world.abilityCraterActive[c] == 0) continue;
        final cx = world.abilityCraterXRaw[c] / Fix32.scaleFactor;
        final cy = world.abilityCraterYRaw[c] / Fix32.scaleFactor;
        final r = math.max(0.5, world.abilityCraterRadiusMilli[c] / 1000.0);
        final outer = r * 1.18;
        final dx = wx - cx;
        final dy = wy - cy;
        final dSq = dx * dx + dy * dy;
        if (dSq >= outer * outer) continue;
        final d = math.sqrt(dSq);
        final norm = d / r;
        if (norm < 0.72) {
          final k = norm / 0.72;
          elev -= 55.0 * (1.0 - k * k);
        } else {
          final rimNorm = ((norm - 0.90).abs() / 0.28).clamp(0.0, 1.0);
          elev += 42.0 * (1.0 - rimNorm * rimNorm);
        }
      }
    }
    return elev;
  }

  /// Renders the 128-vertex terrain-hugging ultra-discreet continuous hairline range decal.
  /// Returns `true` if at least one vertex is visible in range of Fog of War.
  bool renderRangeDecal(
    Canvas canvas, {
    required SimulationWorld world,
    required int viewerTeam,
    required bool revealAllFog,
    required FactionId ownerFaction,
    required double centerWorldX,
    required double centerWorldY,
    required double radiusCells,
    required double cellSize,
    required double visualTime,
    bool isEnemyOrInvalid = false,
    double opacityScale = 1.0,
    double? coreAlphaOverride,
  }) {
    if (radiusCells <= 0.1 || cellSize <= 0.1 || opacityScale <= 0.005) {
      _lastEffectiveCoreAlpha = 0.0;
      return false;
    }

    var allVisibleFlat = true;
    var anyVisible = false;
    for (var i = 0; i < vertexCount; i++) {
      final wx = centerWorldX + radiusCells * cosTable[i];
      final wy = centerWorldY + radiusCells * sinTable[i];
      final elev = sampleVertexElevationMilli(world, wx, wy);
      _elevMilli[i] = elev;
      _projX[i] = wx * cellSize;
      _projY[i] = wy * cellSize - (elev / 1000.0) * cellSize * 1.45;
    }
    _elevMilli[vertexCount] = _elevMilli[0];
    _projX[vertexCount] = _projX[0];
    _projY[vertexCount] = _projY[0];

    for (var i = 0; i < vertexCount; i++) {
      final wx = centerWorldX + radiusCells * cosTable[i];
      final wy = centerWorldY + radiusCells * sinTable[i];
      final fog = revealAllFog
          ? SimulationWorld.fogVisible
          : world.cellFogState(viewerTeam, wx.floor(), wy.floor());
      if (fog == SimulationWorld.fogUnexplored) {
        _band[i] = 0;
        allVisibleFlat = false;
        continue;
      }
      anyVisible = true;
      final prev = (i - 1) & (vertexCount - 1);
      final next = (i + 1) & (vertexCount - 1);
      final tanDiff = (_elevMilli[next] - _elevMilli[prev]).abs();
      final inElev = world
          .terrainElevationMilliAtWorldO1(
            wx - cosTable[i] * 0.45,
            wy - sinTable[i] * 0.45,
          )
          .toDouble();
      final radDiff = (_elevMilli[i] - inElev).abs();
      final shaded = math.max(tanDiff, radDiff) >= 24.0;
      final b = fog == SimulationWorld.fogExplored
          ? (shaded ? 1 : 2)
          : (shaded ? 3 : 4);
      _band[i] = b;
      if (b != 4) allVisibleFlat = false;
    }

    if (!anyVisible) {
      _lastEffectiveCoreAlpha = 0.0;
      return false;
    }

    final zoom = (cellSize / defaultZoomRefCellSize).clamp(0.4, 2.5);
    final zoomScale = math.pow(zoom, 0.15).toDouble();
    final coreWidth = (1.0 / zoomScale).clamp(0.85, 1.10);
    final fringeWidth = (3.4 / zoomScale).clamp(2.4, 4.2);

    final breath =
        0.011 * math.sin(visualTime * breathingHz * 2.0 * math.pi);
    final baseCoreAlpha = coreAlphaOverride ??
        ((isEnemyOrInvalid ? (0.148 + breath).clamp(0.13, 0.16) : (0.138 + breath).clamp(0.11, 0.15)) *
            opacityScale.clamp(0.0, 1.0));
    final baseFringeAlpha = (baseCoreAlpha * 0.30).clamp(0.0, 0.048);
    _lastEffectiveCoreAlpha = baseCoreAlpha;
    if (baseCoreAlpha <= 0.002) {
      return false;
    }

    final coreCol =
        isEnemyOrInvalid ? enemyCoreColor : allyCoreColor(ownerFaction);
    final fringeCol =
        isEnemyOrInvalid ? enemyFringeColor : allyFringeColor(ownerFaction);

    if (allVisibleFlat) {
      _reusablePath
        ..reset()
        ..moveTo(_projX[0], _projY[0]);
      for (var i = 1; i < vertexCount; i++) {
        _reusablePath.lineTo(_projX[i], _projY[i]);
      }
      _reusablePath.close();

      if (baseFringeAlpha > 0.002) {
        _fringePaint
          ..color = Iso3D.withAlpha(fringeCol, baseFringeAlpha)
          ..strokeWidth = fringeWidth;
        canvas.drawPath(_reusablePath, _fringePaint);
      }
      _corePaint
        ..color = Iso3D.withAlpha(coreCol, baseCoreAlpha)
        ..strokeWidth = coreWidth;
      canvas.drawPath(_reusablePath, _corePaint);
      return true;
    }

    // Mixed terrain/fog path: stroke maximal contiguous band runs joined cleanly at
    // shared segment midpoints (zero overlaps, zero gaps, zero dashes, zero draw inside unexplored fog).
    var startAnchor = -1;
    for (var i = 0; i < vertexCount; i++) {
      final prev = (i - 1) & (vertexCount - 1);
      if (_band[i] != _band[prev]) {
        startAnchor = i;
        break;
      }
    }

    if (startAnchor < 0) {
      // Uniform non-zero band across all 128 vertices (e.g., all explored flat)
      final mult = _bandMultiplier(_band[0]);
      _reusablePath
        ..reset()
        ..moveTo(_projX[0], _projY[0]);
      for (var i = 1; i < vertexCount; i++) {
        _reusablePath.lineTo(_projX[i], _projY[i]);
      }
      _reusablePath.close();
      final fAlpha = baseFringeAlpha * mult;
      if (fAlpha > 0.002) {
        _fringePaint
          ..color = Iso3D.withAlpha(fringeCol, fAlpha)
          ..strokeWidth = fringeWidth;
        canvas.drawPath(_reusablePath, _fringePaint);
      }
      _corePaint
        ..color = Iso3D.withAlpha(coreCol, baseCoreAlpha * mult)
        ..strokeWidth = coreWidth;
      canvas.drawPath(_reusablePath, _corePaint);
      return true;
    }

    var cursor = 0;
    while (cursor < vertexCount) {
      final runStart = (startAnchor + cursor) & (vertexCount - 1);
      final band = _band[runStart];
      var runLen = 1;
      while (cursor + runLen < vertexCount &&
          _band[(startAnchor + cursor + runLen) & (vertexCount - 1)] == band) {
        runLen++;
      }
      cursor += runLen;
      if (band == 0) continue;

      final mult = _bandMultiplier(band);
      final runEnd = (runStart + runLen - 1) & (vertexCount - 1);
      final prevIdx = (runStart - 1) & (vertexCount - 1);
      final nextIdx = (runEnd + 1) & (vertexCount - 1);
      final prevBand = _band[prevIdx];
      final nextBand = _band[nextIdx];

      _reusablePath.reset();
      if (prevBand > 0) {
        _reusablePath.moveTo(
          0.5 * (_projX[prevIdx] + _projX[runStart]),
          0.5 * (_projY[prevIdx] + _projY[runStart]),
        );
        _reusablePath.lineTo(_projX[runStart], _projY[runStart]);
      } else {
        _reusablePath.moveTo(_projX[runStart], _projY[runStart]);
      }
      for (var step = 1; step < runLen; step++) {
        final idx = (runStart + step) & (vertexCount - 1);
        _reusablePath.lineTo(_projX[idx], _projY[idx]);
      }
      if (nextBand > 0) {
        _reusablePath.lineTo(
          0.5 * (_projX[runEnd] + _projX[nextIdx]),
          0.5 * (_projY[runEnd] + _projY[nextIdx]),
        );
      }

      if (runLen > 1 || prevBand > 0 || nextBand > 0) {
        final fAlpha = baseFringeAlpha * mult;
        if (fAlpha > 0.002) {
          _fringePaint
            ..color = Iso3D.withAlpha(fringeCol, fAlpha)
            ..strokeWidth = fringeWidth;
          canvas.drawPath(_reusablePath, _fringePaint);
        }
        _corePaint
          ..color = Iso3D.withAlpha(coreCol, baseCoreAlpha * mult)
          ..strokeWidth = coreWidth;
        canvas.drawPath(_reusablePath, _corePaint);
      }

      // Soft terminal taper at exact border of fogUnexplored (dissolves cleanly before fog wall)
      if (prevBand == 0) {
        _reusablePath
          ..reset()
          ..moveTo(_projX[runStart], _projY[runStart])
          ..lineTo(
            0.5 * (_projX[runStart] + _projX[prevIdx]),
            0.5 * (_projY[runStart] + _projY[prevIdx]),
          );
        _corePaint
          ..color = Iso3D.withAlpha(coreCol, baseCoreAlpha * mult * 0.30)
          ..strokeWidth = coreWidth;
        canvas.drawPath(_reusablePath, _corePaint);
      }
      if (nextBand == 0) {
        _reusablePath
          ..reset()
          ..moveTo(_projX[runEnd], _projY[runEnd])
          ..lineTo(
            0.5 * (_projX[runEnd] + _projX[nextIdx]),
            0.5 * (_projY[runEnd] + _projY[nextIdx]),
          );
        _corePaint
          ..color = Iso3D.withAlpha(coreCol, baseCoreAlpha * mult * 0.30)
          ..strokeWidth = coreWidth;
        canvas.drawPath(_reusablePath, _corePaint);
      }
    }
    return true;
  }

  /// Renders the frameless, boxless `[ ALCANCE: X.X ]` label right above the north arc.
  void renderRangeLabel(
    Canvas canvas, {
    required SimulationWorld world,
    required int viewerTeam,
    required bool revealAllFog,
    required FactionId ownerFaction,
    required double centerWorldX,
    required double centerWorldY,
    required double radiusCells,
    required double cellSize,
    required Rect visibleWorldRect,
    bool isEnemyOrInvalid = false,
    double opacityScale = 1.0,
  }) {
    if (radiusCells <= 0.1 || cellSize <= 0.1 || opacityScale <= 0.05) return;
    final wxN = centerWorldX;
    final wyN = centerWorldY - radiusCells;
    if (!revealAllFog &&
        world.cellFogState(viewerTeam, wxN.floor(), wyN.floor()) ==
            SimulationWorld.fogUnexplored) {
      return;
    }
    final elevN = sampleVertexElevationMilli(world, wxN, wyN);
    final pxN = wxN * cellSize;
    final pyN = wyN * cellSize - (elevN / 1000.0) * cellSize * 1.45;
    if (pxN < visibleWorldRect.left - 80.0 ||
        pxN > visibleWorldRect.right + 80.0 ||
        pyN < visibleWorldRect.top - 80.0 ||
        pyN > visibleWorldRect.bottom + 80.0) {
      return;
    }

    final rangeTenths = (radiusCells * 10.0).round().clamp(1, 9999);
    final colIdx = paletteIndex(
      ownerFaction,
      isEnemyOrInvalid: isEnemyOrInvalid,
    );
    final cacheKey = (colIdx << 20) | rangeTenths;
    final coreCol =
        isEnemyOrInvalid ? enemyCoreColor : allyCoreColor(ownerFaction);
    final tp = _labelCache.putIfAbsent(cacheKey, () {
      return TextPainter(
        text: TextSpan(
          text: '[ ALCANCE: ${(rangeTenths / 10.0).toStringAsFixed(1)} ]',
          style: AppConfig.displayStyle(
            fontSize: 9.8,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
            height: 1.0,
            color: Iso3D.withAlpha(coreCol, isEnemyOrInvalid ? 0.44 : 0.42),
            shadows: const <Shadow>[
              Shadow(
                color: Color(0x52000000),
                blurRadius: 2.0,
                offset: Offset(0.0, 1.0),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
    });

    final drawOffset = Offset(pxN - tp.width * 0.5, pyN - tp.height - 6.0);
    if (opacityScale < 0.99) {
      _labelFadePaint.color =
          Color.fromRGBO(255, 255, 255, opacityScale.clamp(0.0, 1.0));
      canvas.saveLayer(
        Rect.fromLTWH(
          drawOffset.dx - 4.0,
          drawOffset.dy - 4.0,
          tp.width + 8.0,
          tp.height + 8.0,
        ),
        _labelFadePaint,
      );
      tp.paint(canvas, drawOffset);
      canvas.restore();
    } else {
      tp.paint(canvas, drawOffset);
    }
  }

  /// Renders a continuous ultra-fine foundation ground contour for any selected/inspected
  /// structure (and optional faint ghost base during placement preview, zero dashes!).
  void renderFoundationContour(
    Canvas canvas, {
    required FactionId ownerFaction,
    required double cx,
    required double cy,
    required double footprintRadiusPx,
    required double cellSize,
    bool isEnemyOrInvalid = false,
    double strokeAlpha = 0.18,
    double fillAlpha = 0.0,
  }) {
    final coreCol =
        isEnemyOrInvalid ? enemyCoreColor : allyCoreColor(ownerFaction);
    final zoom = (cellSize / defaultZoomRefCellSize).clamp(0.4, 2.5);
    final zoomScale = math.pow(zoom, 0.15).toDouble();
    final strokeW = (1.0 / zoomScale).clamp(0.85, 1.15);
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: footprintRadiusPx * 2.12,
      height: footprintRadiusPx * 2.12 * Iso3D.tiltY,
    );
    if (fillAlpha > 0.002) {
      _foundationFillPaint.color = Iso3D.withAlpha(coreCol, fillAlpha);
      canvas.drawOval(rect, _foundationFillPaint);
    }
    if (strokeAlpha > 0.002) {
      _foundationPaint
        ..color = Iso3D.withAlpha(coreCol, strokeAlpha)
        ..strokeWidth = strokeW;
      canvas.drawOval(rect, _foundationPaint);
    }
  }

  /// Renders an ultra-discreet continuous hairline rally-point vector (`alpha: 0.16`)
  /// from an allied producer foundation to its rally point on the ground plane.
  void renderRallyHairline(
    Canvas canvas, {
    required FactionId ownerFaction,
    required double startPxX,
    required double startPxY,
    required double endPxX,
    required double endPxY,
    required double cellSize,
  }) {
    final coreCol = allyCoreColor(ownerFaction);
    final zoom = (cellSize / defaultZoomRefCellSize).clamp(0.4, 2.5);
    final zoomScale = math.pow(zoom, 0.15).toDouble();
    final strokeW = (0.95 / zoomScale).clamp(0.80, 1.10);
    _rallyPaint
      ..color = Iso3D.withAlpha(coreCol, 0.16)
      ..strokeWidth = strokeW;
    canvas.drawLine(
      Offset(startPxX, startPxY),
      Offset(endPxX, endPxY),
      _rallyPaint,
    );
    _rallyDotPaint.color = Iso3D.withAlpha(coreCol, 0.30);
    canvas.drawCircle(Offset(endPxX, endPxY), 2.3, _rallyDotPaint);
  }

  void dispose() {
    for (final tp in _labelCache.values) {
      tp.dispose();
    }
    _labelCache.clear();
  }
}
