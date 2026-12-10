import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class V610ProducerEntry {
  final String specId;
  final int row;
  final int idleCol;
  final int activeCol;
  final int frameSize;
  final double anchorX;
  final double anchorY;

  const V610ProducerEntry({
    required this.specId,
    required this.row,
    required this.idleCol,
    required this.activeCol,
    required this.frameSize,
    required this.anchorX,
    required this.anchorY,
  });
}

/// `O(1)` Zero-GC Blender `3.6.23` EEVEE PBR Renderer for ALL **18 Faction Producer Structures**
/// (`bar_*` Tier 1 Barracks/Hatchery, `fac_*` Tier 2 Foundry/Cavern, `hng_*` Tier 3 Aerospace Hangar/Eyrie)
/// across all 6 Playable Sovereigns, each baked in both `Idle` and `Active Producing` states (`208×208 px` RGBA).
class V610BlenderProducersRenderer {
  V610BlenderProducersRenderer._();

  static final V610BlenderProducersRenderer instance =
      V610BlenderProducersRenderer._();

  static const String manifestAssetPath =
      'assets/atlases/v610_producers_manifest.json';

  static final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  static final Paint _shadowPaint = Paint()
    ..color = const Color(0x6E020617)
    ..isAntiAlias = true;

  static final Paint _activeHaloPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0
    ..isAntiAlias = true;

  ui.Image? _sheetImage;
  final Map<String, V610ProducerEntry> _entries = <String, V610ProducerEntry>{};
  bool _loaded = false;
  Future<void>? _loadingFuture;

  bool get isLoaded => _loaded && _sheetImage != null && _entries.isNotEmpty;

  bool hasProducer(String specId) =>
      _sheetImage != null && _entries.containsKey(specId);

  int get loadedCount => _entries.length;

  /// Explicitly injects decoded image + manifest entries (used by headless tests).
  void installForTest({
    required ui.Image sheetImage,
    required Map<String, V610ProducerEntry> entries,
  }) {
    _sheetImage = sheetImage;
    _entries
      ..clear()
      ..addAll(entries);
    _loaded = true;
  }

  /// Preloads the `producers_v610_sheet.png` atlas asynchronously and idempotently (WebAssembly-safe).
  Future<void> ensureLoaded() {
    if (_loaded) return Future<void>.value();
    return _loadingFuture ??= _loadInternal();
  }

  Future<void> _loadInternal() async {
    try {
      final rawJson = await rootBundle.loadString(manifestAssetPath);
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final sheetPath = map['sheetAssetPath'] as String;
      final byteData = await rootBundle.load(sheetPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final decoded = frame.image;
      final rawEntries = map['entries'] as Map<String, dynamic>;
      final parsed = <String, V610ProducerEntry>{};
      for (final kv in rawEntries.entries) {
        final e = kv.value as Map<String, dynamic>;
        parsed[kv.key] = V610ProducerEntry(
          specId: e['specId'] as String,
          row: (e['row'] as num).toInt(),
          idleCol: (e['idleCol'] as num).toInt(),
          activeCol: (e['activeCol'] as num).toInt(),
          frameSize: (e['frameSize'] as num).toInt(),
          anchorX: (e['anchorX'] as num).toDouble(),
          anchorY: (e['anchorY'] as num).toDouble(),
        );
      }
      _sheetImage = decoded;
      _entries
        ..clear()
        ..addAll(parsed);
      _loaded = true;
    } catch (_) {
      // Safe fallback to procedural geometry if asset bundle is unavailable in minimal unit test.
      _loadingFuture = null;
    }
  }

  /// Renders `bar_*`, `fac_*`, or `hng_*` on the battlefield canvas in `O(1)` Zero-GC.
  bool renderProducer(
    Canvas canvas, {
    required String specId,
    required double cx,
    required double cy,
    required double radius,
    required Color primary,
    required double visualTime,
    bool isProducing = false,
    bool drawGroundShadow = true,
  }) {
    final img = _sheetImage;
    final entry = _entries[specId];
    if (img == null || entry == null) return false;

    final fs = entry.frameSize.toDouble();
    final col = (isProducing && math.sin(visualTime * 5.2) > -0.45)
        ? entry.activeCol
        : entry.idleCol;
    final src = Rect.fromLTWH(col * fs, entry.row * fs, fs, fs);
    final drawSize = radius * 3.12;
    final left = cx - drawSize * entry.anchorX;
    final top = cy - drawSize * entry.anchorY;
    final dst = Rect.fromLTWH(left, top, drawSize, drawSize);

    if (drawGroundShadow) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + radius * 0.08, cy + radius * 0.14),
          width: radius * 2.55,
          height: radius * 1.48,
        ),
        _shadowPaint,
      );
    }

    if (isProducing) {
      final pulse = 0.5 + 0.5 * math.sin(visualTime * 4.4);
      _activeHaloPaint.color = primary.withValues(alpha: 0.28 + 0.36 * pulse);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + radius * 0.08),
          width: radius * (2.52 + 0.14 * pulse),
          height: radius * (1.46 + 0.08 * pulse),
        ),
        _activeHaloPaint,
      );
    }

    canvas.drawImageRect(img, src, dst, _spritePaint);
    return true;
  }

  /// Draws a crisp centered UI icon or showcase thumbnail inside [bounds] in `O(1)` Zero-GC.
  bool drawProducerIcon(
    Canvas canvas, {
    required String specId,
    required Rect bounds,
    bool active = false,
  }) {
    final img = _sheetImage;
    final entry = _entries[specId];
    if (img == null || entry == null) return false;
    final fs = entry.frameSize.toDouble();
    final col = active ? entry.activeCol : entry.idleCol;
    // Slight tight crop trims empty transparent outer padding so silhouettes fill cards crisply!
    final pad = fs * 0.05;
    final src = Rect.fromLTWH(
      col * fs + pad,
      entry.row * fs + pad,
      fs - pad * 2.0,
      fs - pad * 2.0,
    );
    canvas.drawImageRect(img, src, bounds, _spritePaint);
    return true;
  }
}
