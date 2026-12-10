import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

/// Fixed-capacity `256`-slot Zero-GC Floating Damage Number system.
/// Bakes an `Orbitron` bold outlined glyph atlas ONCE onto GPU texture and draws
/// ALL active combat damage popups across the entire battlefield in ONE `Canvas.drawRawAtlas`
/// batch with zero `TextPainter`, `String`, or heap allocations per frame.
class FloatingDamageNumberRingBuffer {
  static const int capacity = 256;
  static const int _glyphCellW = 48;
  static const int _glyphCellH = 64;
  static const int _glyphCols = 18;
  static const String _glyphChars = '0123456789-+!KCRIT';
  static const List<int> _critWordGlyphs = <int>[14, 15, 16, 17]; // C R I T
  static const int _maxBatchSprites = 512;

  static int get glyphColumnCount => _glyphCols;
  static String get glyphAlphabet => _glyphChars;

  final Float32List worldX = Float32List(capacity);
  final Float32List worldY = Float32List(capacity);
  final Float32List spreadX = Float32List(capacity);
  final Float32List liftCells = Float32List(capacity);
  final Float32List ageSec = Float32List(capacity);
  final Float32List durationSec = Float32List(capacity);
  final Int32List amount = Int32List(capacity);
  final Int32List colorArgb = Int32List(capacity);
  final Uint8List isCrit = Uint8List(capacity);
  final Uint8List showCritLabel = Uint8List(capacity);
  final Uint8List active = Uint8List(capacity);

  int _head = 0;
  int _activeCount = 0;

  ui.Image? _glyphAtlas;
  final Float32List _glyphAdvance = Float32List(_glyphCols);
  final Uint8List _digitBuf = Uint8List(16);
  final Float32List _atlasRst = Float32List(_maxBatchSprites * 4);
  final Float32List _atlasRects = Float32List(_maxBatchSprites * 4);
  final Int32List _atlasColors = Int32List(_maxBatchSprites);
  final Paint _atlasPaint = Paint()..filterQuality = FilterQuality.medium;

  int get activeCount => _activeCount;

  void clear() {
    active.fillRange(0, capacity, 0);
    showCritLabel.fillRange(0, capacity, 0);
    _head = 0;
    _activeCount = 0;
  }

  /// Inserts a floating combat hit readout in strict `O(1)` time without heap allocations.
  void spawnDamage({
    required double wx,
    required double wy,
    required int damage,
    Color color = const Color(0xFFF8FAFC),
    bool critical = false,
    bool showCritTag = false,
    bool allowCoalesce = true,
  }) {
    if (damage == 0) return;

    // Coalesce rapid micro-hits within ~0.12s & 0.35 cells on the same cluster
    final absDmg = damage.abs();
    final argb = color.toARGB32();
    if (allowCoalesce && !critical && !showCritTag && _activeCount > 0) {
      for (var step = 1; step <= 4; step++) {
        final idx = (_head - step + capacity) % capacity;
        if (active[idx] == 0 || showCritLabel[idx] != 0) continue;
        if (ageSec[idx] <= 0.12 &&
            colorArgb[idx] == argb &&
            (worldX[idx] - wx).abs() < 0.35 &&
            (worldY[idx] - wy).abs() < 0.35) {
          amount[idx] += absDmg;
          ageSec[idx] = 0.0;
          return;
        }
      }
    }

    final slot = _head;
    _head = (_head + 1) % capacity;
    if (active[slot] == 0) {
      active[slot] = 1;
      _activeCount++;
    }
    worldX[slot] = wx;
    worldY[slot] = wy;
    spreadX[slot] = ((slot % 5) - 2) * 0.14;
    liftCells[slot] = critical ? 0.58 : 0.36;
    ageSec[slot] = 0.0;
    durationSec[slot] = critical ? 1.18 : 0.88;
    amount[slot] = absDmg;
    colorArgb[slot] = argb;
    isCrit[slot] = critical ? 1 : 0;
    showCritLabel[slot] = showCritTag ? 1 : 0;
  }

  /// Advances active floating numbers in `O(capacity)` (instant early-out when empty).
  void update(double dt) {
    if (_activeCount <= 0 || dt <= 0.0) return;
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final nextAge = ageSec[i] + dt;
      if (nextAge >= durationSec[i]) {
        active[i] = 0;
        _activeCount--;
      } else {
        ageSec[i] = nextAge;
      }
    }
  }

  void _ensureGlyphAtlas() {
    if (_glyphAtlas != null) return;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final fillStyle = const TextStyle(
      fontFamily: 'Orbitron',
      fontSize: 38,
      fontWeight: FontWeight.w900,
      color: Color(0xFFFFFFFF),
      height: 1.0,
    );
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF000000);
    final strokeStyle = TextStyle(
      fontFamily: 'Orbitron',
      fontSize: 38,
      fontWeight: FontWeight.w900,
      foreground: strokePaint,
      height: 1.0,
    );

    final painter = TextPainter(textDirection: TextDirection.ltr);
    for (var g = 0; g < _glyphCols; g++) {
      final ch = _glyphChars[g];
      final cellX = g * _glyphCellW.toDouble();

      painter.text = TextSpan(text: ch, style: strokeStyle);
      painter.layout();
      final dx = cellX + (_glyphCellW - painter.width) * 0.5;
      final dy = (_glyphCellH - painter.height) * 0.5;
      painter.paint(canvas, Offset(dx, dy));

      painter.text = TextSpan(text: ch, style: fillStyle);
      painter.layout();
      painter.paint(canvas, Offset(dx, dy));

      _glyphAdvance[g] = painter.width.clamp(12.0, _glyphCellW.toDouble() - 6.0);
    }
    painter.dispose();

    final pic = recorder.endRecording();
    _glyphAtlas = pic.toImageSync(_glyphCols * _glyphCellW, _glyphCellH);
    pic.dispose();
  }

  /// Renders all visible floating damage numbers above elevated units in one Zero-GC `drawRawAtlas` batch.
  void render(
    Canvas canvas, {
    required double cellSize,
    required SimulationWorld world,
    required Rect visibleWorldRect,
  }) {
    if (_activeCount <= 0 || cellSize <= 0.1) return;
    _ensureGlyphAtlas();
    final atlas = _glyphAtlas;
    if (atlas == null) return;

    var spriteCount = 0;
    void flush() {
      if (spriteCount <= 0) return;
      canvas.drawRawAtlas(
        atlas,
        Float32List.sublistView(_atlasRst, 0, spriteCount * 4),
        Float32List.sublistView(_atlasRects, 0, spriteCount * 4),
        Int32List.sublistView(_atlasColors, 0, spriteCount),
        BlendMode.modulate,
        visibleWorldRect,
        _atlasPaint,
      );
      spriteCount = 0;
    }

    final baseGlyphScale = (cellSize * 0.0155).clamp(0.30, 0.72);
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final wx = worldX[i];
      final wy = worldY[i];
      final sx = (wx + spreadX[i]) * cellSize;
      final elevLift =
          world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final progress = (ageSec[i] / durationSec[i]).clamp(0.0, 1.0);
      final easeLift = 1.0 - (1.0 - progress) * (1.0 - progress);
      final sy = wy * cellSize -
          elevLift -
          (liftCells[i] + easeLift * 1.15) * cellSize;

      if (sx < visibleWorldRect.left - 80 ||
          sx > visibleWorldRect.right + 80 ||
          sy < visibleWorldRect.top - 80 ||
          sy > visibleWorldRect.bottom + 80) {
        continue;
      }

      // Format integer into pre-allocated _digitBuf (zero String allocation!)
      var len = 0;
      var val = amount[i].abs();
      final useK = val >= 10000;
      if (useK) {
        val = val ~/ 1000;
      }
      _digitBuf[len++] = 10; // '-' glyph index
      final numStart = len;
      if (val == 0) {
        _digitBuf[len++] = 0;
      } else {
        while (val > 0 && len < _digitBuf.length - 2) {
          _digitBuf[len++] = val % 10;
          val ~/= 10;
        }
        // Reverse digit segment in-place
        var lo = numStart;
        var hi = len - 1;
        while (lo < hi) {
          final tmp = _digitBuf[lo];
          _digitBuf[lo] = _digitBuf[hi];
          _digitBuf[hi] = tmp;
          lo++;
          hi--;
        }
      }
      if (useK && len < _digitBuf.length - 1) {
        _digitBuf[len++] = 13; // 'K'
      }
      final hasCritTag = showCritLabel[i] != 0;
      if (isCrit[i] != 0 && !hasCritTag && len < _digitBuf.length) {
        _digitBuf[len++] = 12; // '!'
      }

      // Elastic highlight curve (1.35x -> 1.0x) for `CRIT` tagged voltaic bursts
      final double popScale;
      if (hasCritTag) {
        if (progress < 0.12) {
          popScale = 0.92 + (progress / 0.12) * 0.43; // snaps up to 1.35x
        } else if (progress < 0.38) {
          final u = (progress - 0.12) / 0.26;
          popScale = 1.35 - 0.35 * (1.0 - (1.0 - u) * (1.0 - u));
        } else {
          popScale = 1.0;
        }
      } else {
        popScale = progress < 0.16
            ? (0.78 + (progress / 0.16) * 0.36)
            : (1.14 - (progress - 0.16) * 0.22);
      }
      final scale = baseGlyphScale *
          popScale *
          (hasCritTag ? 1.12 : (isCrit[i] != 0 ? 1.24 : 1.0));

      final fadeAlpha =
          ((1.0 - ((progress - 0.55) / 0.45).clamp(0.0, 1.0)) * 255.0)
              .round()
              .clamp(0, 255);
      final tintedArgb = (fadeAlpha << 24) | (colorArgb[i] & 0x00FFFFFF);

      var totalAdv = 0.0;
      for (var d = 0; d < len; d++) {
        totalAdv += (_glyphAdvance[_digitBuf[d]] + 2.0) * scale;
      }

      var curX = sx - totalAdv * 0.5;
      final cyOffset = _glyphCellH * 0.5 * scale;
      for (var d = 0; d < len; d++) {
        if (spriteCount >= _maxBatchSprites) {
          flush();
        }
        final g = _digitBuf[d];
        final adv = (_glyphAdvance[g] + 2.0) * scale;
        final gxCenter = curX + adv * 0.5;
        final off4 = spriteCount * 4;

        _atlasRst[off4] = scale;
        _atlasRst[off4 + 1] = 0.0;
        _atlasRst[off4 + 2] = gxCenter - (_glyphCellW * 0.5 * scale);
        _atlasRst[off4 + 3] = sy - cyOffset;

        final srcLeft = g * _glyphCellW.toDouble();
        _atlasRects[off4] = srcLeft;
        _atlasRects[off4 + 1] = 0.0;
        _atlasRects[off4 + 2] = srcLeft + _glyphCellW.toDouble();
        _atlasRects[off4 + 3] = _glyphCellH.toDouble();

        _atlasColors[spriteCount] = tintedArgb;
        spriteCount++;
        curX += adv;
      }

      // Stacked `CRIT` sub-label rendered directly underneath in the same Zero-GC drawRawAtlas batch
      if (hasCritTag) {
        final tagScale = scale * 0.52;
        var tagAdv = 0.0;
        for (var d = 0; d < _critWordGlyphs.length; d++) {
          tagAdv += (_glyphAdvance[_critWordGlyphs[d]] + 3.0) * tagScale;
        }
        var tx = sx - tagAdv * 0.5;
        final ty = sy + _glyphCellH * 0.24 * scale;
        for (var d = 0; d < _critWordGlyphs.length; d++) {
          if (spriteCount >= _maxBatchSprites) {
            flush();
          }
          final g = _critWordGlyphs[d];
          final adv = (_glyphAdvance[g] + 3.0) * tagScale;
          final gxCenter = tx + adv * 0.5;
          final off4 = spriteCount * 4;

          _atlasRst[off4] = tagScale;
          _atlasRst[off4 + 1] = 0.0;
          _atlasRst[off4 + 2] = gxCenter - (_glyphCellW * 0.5 * tagScale);
          _atlasRst[off4 + 3] = ty;

          final srcLeft = g * _glyphCellW.toDouble();
          _atlasRects[off4] = srcLeft;
          _atlasRects[off4 + 1] = 0.0;
          _atlasRects[off4 + 2] = srcLeft + _glyphCellW.toDouble();
          _atlasRects[off4 + 3] = _glyphCellH.toDouble();

          _atlasColors[spriteCount] = tintedArgb;
          spriteCount++;
          tx += adv;
        }
      }
    }
    flush();
  }

  void dispose() {
    _glyphAtlas?.dispose();
    _glyphAtlas = null;
  }
}
