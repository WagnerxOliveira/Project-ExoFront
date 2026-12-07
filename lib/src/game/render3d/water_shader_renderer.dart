import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'iso_volumetric_primitives.dart';

/// Real-Time GPU Fragment Shader Water Renderer (`shaders/living_water_3021.frag`).
/// Renders bathymetric depth gradients, refracted seamless riverbed pebbles (`water_bed_seamless.png`),
/// dynamic Voronoi caustics, Fresnel solar glints, submerged TerraVein pulses, and shoreline/bridge foam
/// strictly within the visible bounding box of water bodies (`O(1)` early-exit, Zero-GC per frame!).
class WaterShaderRenderer {
  WaterShaderRenderer._();

  static final WaterShaderRenderer instance = WaterShaderRenderer._();

  static const String shaderAssetPath = 'shaders/living_water_3021.frag';
  static const String waterBedAssetPath = 'assets/biomes/water_bed_seamless.png';

  ui.FragmentProgram? _program;
  ui.FragmentShader? _shader;
  ui.Image? _waterBedImage;
  bool _loaded = false;
  Future<void>? _pendingLoad;

  final Paint _shaderPaint = Paint();
  final Paint _fallbackPaint = Paint();

  bool get isShaderReady => _shader != null && _waterBedImage != null;
  bool get hasWaterBedImage => _waterBedImage != null;
  ui.Image? get waterBedImage => _waterBedImage;

  /// Canonical highland lateral lakes `(cx, cy, rx, ry)` on `512×336` `terra_3021_nexus`.
  static const List<(double, double, double, double)> lateralLakes512 =
      <(double, double, double, double)>[
    (178.0, 84.0, 10.5, 8.2),
    (178.0, 252.0, 10.5, 8.2),
    (334.0, 84.0, 10.5, 8.2),
    (334.0, 252.0, 10.5, 8.2),
  ];

  Future<void> preloadFromBundle({AssetBundle? bundle}) {
    if (_loaded) return Future<void>.value();
    return _pendingLoad ??= _doLoad(bundle ?? rootBundle);
  }

  Future<void> _doLoad(AssetBundle bundle) async {
    try {
      final bd = await bundle.load(waterBedAssetPath);
      final codec = await ui.instantiateImageCodec(bd.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _waterBedImage = frame.image;
    } on Object {
      // Headless or missing asset fallback
    }

    try {
      _program = await ui.FragmentProgram.fromAsset(shaderAssetPath);
      _shader = _program!.fragmentShader();
    } on Object {
      _program = null;
      _shader = null;
    }
    _loaded = true;
  }

  /// Renders the Great Hydro-Canyon and all 4 Lateral Highland Lakes strictly inside the visible
  /// viewport rect (`O(1)` early-exit when no water intersects `[cullLeft..cullRight]`).
  void renderWaterBodies(
    Canvas canvas, {
    required int mapW,
    required int mapH,
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    required double visualTime,
    required double windDirX,
  }) {
    final sxScale = mapW / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = mapH / Earth3021MapLayout.continentalHeight.toDouble();
    final canyonCenterCell = Earth3021MapLayout.corNexusX * sxScale;
    final canyonHalfCells = 18.0 * math.max(0.55, sxScale);

    // 1. Main North-South Hydro-Canyon (early-exit `O(1)` when off-screen!)
    final canyonLeftPx = (canyonCenterCell - canyonHalfCells) * cellSize;
    final canyonRightPx = (canyonCenterCell + canyonHalfCells) * cellSize;
    if (canyonRightPx >= cullLeft && canyonLeftPx <= cullRight) {
      final visLeft = math.max(canyonLeftPx, cullLeft);
      final visRight = math.min(canyonRightPx, cullRight);
      final visTop = math.max(0.0, cullTop);
      final visBottom = math.min(mapH * cellSize, cullBottom);
      if (visRight > visLeft + 1.0 && visBottom > visTop + 1.0) {
        final rect = Rect.fromLTRB(visLeft, visTop, visRight, visBottom);
        _drawWaterRect(
          canvas,
          rect: rect,
          worldLeftCell: visLeft / cellSize / math.max(0.01, sxScale),
          worldTopCell: visTop / cellSize / math.max(0.01, syScale),
          worldSpanW: (visRight - visLeft) / cellSize / math.max(0.01, sxScale),
          worldSpanH: (visBottom - visTop) / cellSize / math.max(0.01, syScale),
          visualTime: visualTime,
          windDirX: windDirX,
          isOval: false,
          centerWorldX: Earth3021MapLayout.corNexusX.toDouble(),
        );
      }
    }

    // 2. 4 Symmetric Highland Lateral Lakes (early-exit `O(1)` per lake!)
    for (final lake in lateralLakes512) {
      final lx = lake.$1 * sxScale * cellSize;
      final ly = lake.$2 * syScale * cellSize;
      final rx = lake.$3 * sxScale * cellSize;
      final ry = lake.$4 * syScale * cellSize;
      if (lx + rx < cullLeft ||
          lx - rx > cullRight ||
          ly + ry < cullTop ||
          ly - ry > cullBottom) {
        continue;
      }
      final rect = Rect.fromCenter(center: Offset(lx, ly), width: rx * 2, height: ry * 2);
      _drawWaterRect(
        canvas,
        rect: rect,
        worldLeftCell: lake.$1 - lake.$3,
        worldTopCell: lake.$2 - lake.$4,
        worldSpanW: lake.$3 * 2.0,
        worldSpanH: lake.$4 * 2.0,
        visualTime: visualTime,
        windDirX: windDirX,
        isOval: true,
        centerWorldX: lake.$1,
      );
    }
  }

  void _drawWaterRect(
    Canvas canvas, {
    required Rect rect,
    required double worldLeftCell,
    required double worldTopCell,
    required double worldSpanW,
    required double worldSpanH,
    required double visualTime,
    required double windDirX,
    required bool isOval,
    required double centerWorldX,
  }) {
    final shader = _shader;
    final bed = _waterBedImage;
    if (shader != null && bed != null) {
      // Translate locally to rect.topLeft so FlutterFragCoord().xy stays strictly in [0..rect.width]
      // instead of raw world pixels (up to ~22,712px at max zoom), preventing fp16 quantization on mobile GPUs!
      canvas.save();
      canvas.translate(rect.left, rect.top);
      shader
        ..setFloat(0, 0.0)
        ..setFloat(1, 0.0)
        ..setFloat(2, rect.width)
        ..setFloat(3, rect.height)
        ..setFloat(4, worldLeftCell)
        ..setFloat(5, worldTopCell)
        ..setFloat(6, worldSpanW)
        ..setFloat(7, worldSpanH)
        ..setFloat(8, visualTime)
        ..setFloat(9, windDirX)
        ..setFloat(10, isOval ? 1.0 : 0.0)
        ..setFloat(11, centerWorldX)
        ..setImageSampler(0, bed);

      _shaderPaint.shader = shader;
      canvas.drawRect(Rect.fromLTWH(0.0, 0.0, rect.width, rect.height), _shaderPaint);
      canvas.restore();
      return;
    }

    // Deterministic high-contrast fallback for headless VM environments without GPU shader backend
    final shimmer = 0.5 + 0.5 * math.sin(visualTime * 2.4);
    _fallbackPaint.shader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: <Color>[
        const Color(0x000284C7),
        Color.lerp(const Color(0xCC0EA5E9), const Color(0xCC38BDF8), shimmer)!,
        const Color(0xEE042F4B),
        Color.lerp(const Color(0xCC0EA5E9), const Color(0xCC38BDF8), 1.0 - shimmer)!,
        const Color(0x000284C7),
      ],
      stops: const <double>[0.0, 0.18, 0.50, 0.82, 1.0],
    ).createShader(rect);
    if (isOval) {
      canvas.drawOval(rect, _fallbackPaint);
    } else {
      canvas.drawRect(rect, _fallbackPaint);
    }
    // Animated caustic ripple streaks in fallback mode
    final stepY = math.max(18.0, rect.height / 14.0);
    final phaseOff = (visualTime * 22.0) % stepY;
    for (var y = rect.top + phaseOff; y < rect.bottom; y += stepY) {
      final wOff = math.sin(y * 0.05 + visualTime * 1.8) * rect.width * 0.12;
      Iso3D.drawLineRound(
        canvas,
        Offset(rect.center.dx - rect.width * 0.22 + wOff, y),
        Offset(rect.center.dx + rect.width * 0.22 + wOff, y + 3.0),
        Iso3D.withAlpha(const Color(0xFFBAE6FD), 0.34 + 0.22 * shimmer),
        2.0,
      );
    }
  }
}
