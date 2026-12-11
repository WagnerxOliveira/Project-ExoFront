import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'iso_volumetric_primitives.dart';
import 'v690_aurelio_special_q_envelopes.dart';

/// Fixed-capacity Zero-GC buffer storing **permanent** ground scratches/Lichtenberg
/// fissures torn into terrain by Aurélio Vance's Special `[Q]` strikes.
///
/// Entries **never expire** during a match (matching terrain-scar persistence);
/// the buffer is reset only via [clear] on match restart/dispose.
class PermanentSolarGroundScarBuffer {
  PermanentSolarGroundScarBuffer({this.capacity = 256})
      : active = Uint8List(capacity),
        variant = Uint8List(capacity),
        wx = Float32List(capacity),
        wy = Float32List(capacity),
        radiusCells = Float32List(capacity),
        tickCreated = Int32List(capacity),
        seedAngle = Float32List(capacity),
        craterSlotHint = Int32List(capacity);

  final int capacity;
  final Uint8List active;
  final Uint8List variant;
  final Float32List wx;
  final Float32List wy;
  final Float32List radiusCells;
  final Int32List tickCreated;
  final Float32List seedAngle;
  final Int32List craterSlotHint;

  int _count = 0;
  int _head = 0;

  int get count => _count;
  int get activeCount => _count;

  void clear() {
    active.fillRange(0, capacity, 0);
    variant.fillRange(0, capacity, 0);
    tickCreated.fillRange(0, capacity, 0);
    craterSlotHint.fillRange(0, capacity, -1);
    _count = 0;
    _head = 0;
  }

  /// Registers or updates a permanent ground scar in `O(1)`/`O(active)` while
  /// cleanly deduplicating same-tick / overlapping crater slots (`<= 2.2` cells).
  int record({
    required int variantIndex,
    required double worldX,
    required double worldY,
    required double radCells,
    required int createdTick,
    int craterSlot = -1,
  }) {
    final v = variantIndex.clamp(0, V690AurelioSpecialQEnvelopes.variantCount - 1);
    final safeRad = radCells > 0.5 ? radCells : 5.2;

    // 1. Exact duplicate prevention (SimEventType.abilityPulse + crater sync on same tick)
    for (var i = 0; i < _count; i++) {
      if (active[i] == 0 || tickCreated[i] != createdTick) continue;
      final dx = wx[i] - worldX;
      final dy = wy[i] - worldY;
      final d2 = dx * dx + dy * dy;
      if (d2 <= 0.25 || (craterSlot >= 0 && craterSlotHint[i] == craterSlot)) {
        variant[i] = v;
        wx[i] = worldX;
        wy[i] = worldY;
        radiusCells[i] = safeRad;
        if (craterSlot >= 0) craterSlotHint[i] = craterSlot;
        return i;
      }
    }

    int slot;
    if (_count < capacity) {
      slot = _count++;
    } else {
      slot = _head;
      _head = (_head + 1) % capacity;
    }

    active[slot] = 1;
    variant[slot] = v;
    wx[slot] = worldX;
    wy[slot] = worldY;
    radiusCells[slot] = safeRad;
    tickCreated[slot] = createdTick;
    seedAngle[slot] = (((v * 137 + createdTick * 29) & 0xFF) / 255.0) * 0.42 - 0.21;
    craterSlotHint[slot] = craterSlot;
    return slot;
  }
}

/// Fixed-capacity Zero-GC pool tracking active 3D falling lightning columns and
/// synchronized ground starburst impacts across `SOM 01..04`.
class ActiveSolarLightningStrikePool {
  ActiveSolarLightningStrikePool({this.capacity = 16})
      : active = Uint8List(capacity),
        variant = Uint8List(capacity),
        wx = Float32List(capacity),
        wy = Float32List(capacity),
        radiusCells = Float32List(capacity),
        elapsedSec = Float32List(capacity),
        durationSec = Float32List(capacity);

  final int capacity;
  final Uint8List active;
  final Uint8List variant;
  final Float32List wx;
  final Float32List wy;
  final Float32List radiusCells;
  final Float32List elapsedSec;
  final Float32List durationSec;

  int _head = 0;
  int _activeCount = 0;

  int get activeStrikeCount => _activeCount;

  void clear() {
    active.fillRange(0, capacity, 0);
    _head = 0;
    _activeCount = 0;
  }

  void spawn({
    required int variantIndex,
    required double worldX,
    required double worldY,
    required double radCells,
  }) {
    final v = variantIndex.clamp(0, V690AurelioSpecialQEnvelopes.variantCount - 1);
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
    } else {
      _activeCount++;
    }
    active[slot] = 1;
    variant[slot] = v;
    wx[slot] = worldX;
    wy[slot] = worldY;
    radiusCells[slot] = radCells > 0.5 ? radCells : 5.2;
    elapsedSec[slot] = 0.0;
    durationSec[slot] = V690AurelioSpecialQEnvelopes.durationSec(v);
  }

  void update(double dt) {
    if (_activeCount <= 0 || dt <= 0.0) return;
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      elapsedSec[i] += dt;
      if (elapsedSec[i] >= durationSec[i]) {
        active[i] = 0;
        if (_activeCount > 0) _activeCount--;
      }
    }
  }

  /// Computes client-only envelope-coupled micro camera shake (Zero-GC, `0..9.5 px`).
  double currentShakeAmpPx(
    double camCenterWx,
    double camCenterWy,
    double viewSpanCells,
  ) {
    if (_activeCount <= 0) return 0.0;
    var best = 0.0;
    final maxDist = math.max(36.0, viewSpanCells * 1.45);
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final t = elapsedSec[i].toDouble();
      final env = V690AurelioSpecialQEnvelopes.sampleNormalized(variant[i], t);
      if (env <= 0.05) continue;
      final dx = wx[i] - camCenterWx;
      final dy = wy[i] - camCenterWy;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist >= maxDist) continue;
      final atten = (1.0 - dist / maxDist).clamp(0.0, 1.0);
      final variantScale = variant[i] == 2 ? 9.5 : (variant[i] == 0 ? 8.8 : 7.2);
      final amp = env * atten * variantScale;
      if (amp > best) best = amp;
    }
    return best;
  }
}

/// Dedicated `O(1)` Zero-GC Blender `3.6.23` EEVEE PBR VFX renderer for
/// **Sovereign Aurélio Vance's Special `[Q]` (`hero_solar`, `solar_helioprism_dome`)**:
/// - 4 distinct volumetric 3D lightning strike meshes synced to 4 random studio MP3s;
/// - 8-stage slowly excavating 3D crater (`0% -> 100%`) synced to audio archetype curves;
/// - Permanent pixel-registered ground scratches + animated sub-crustal lightning pulses
///   running inside the ground fissures for the entire match.
class V690AurelioSpecialQRenderer {
  V690AurelioSpecialQRenderer._();

  static final V690AurelioSpecialQRenderer instance =
      V690AurelioSpecialQRenderer._();

  static const String manifestAssetPath =
      'assets/atlases/v690/aurelio_special_q_v690_manifest.json';
  static const String lightningSheetAssetPath =
      'assets/atlases/v690/aurelio_q_lightning_4variants_sheet.png';
  static const String craterSheetAssetPath =
      'assets/atlases/v690/aurelio_q_crater_excavation_8stages_sheet.png';
  static const String groundScarsSheetAssetPath =
      'assets/atlases/v690/aurelio_q_ground_scars_4variants_sheet.png';

  static const int lightningCols = 6;
  static const int lightningRows = 4;
  static const double lightningFrameW = 256.0;
  static const double lightningFrameH = 384.0;
  static const double lightningAnchorU = 0.50;
  static const double lightningAnchorV = 0.88;

  static const int craterCols = 4;
  static const int craterRows = 2;
  static const double craterFrameSide = 256.0;

  static const int scarCols = 2;
  static const int scarRows = 4;
  static const double scarFrameSide = 320.0;

  static const List<Offset> _som04NodeOffsetsNorm = <Offset>[
    Offset(-0.42, -0.06),
    Offset(-0.14, 0.14),
    Offset(0.16, -0.10),
    Offset(0.42, 0.08),
  ];

  ui.Image? _lightningImage;
  ui.Image? _craterImage;
  ui.Image? _groundScarsImage;
  bool _isLoading = false;
  Future<void>? _loadFuture;

  final PermanentSolarGroundScarBuffer scarBuffer =
      PermanentSolarGroundScarBuffer(capacity: 256);
  final ActiveSolarLightningStrikePool strikePool =
      ActiveSolarLightningStrikePool(capacity: 16);

  // Pre-allocated Paint / Path scratch objects (strict Zero-GC per frame).
  final Paint _scarDarkPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true
    ..color = const Color(0xF2FFFFFF);
  final Paint _scarGlowPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true
    ..blendMode = BlendMode.plus;
  final Paint _craterBlendPaint = Paint()
    ..filterQuality = FilterQuality.high
    ..isAntiAlias = true;
  final Paint _craterGlowPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true
    ..blendMode = BlendMode.plus;
  final Paint _lightningPaint = Paint()
    ..filterQuality = FilterQuality.high
    ..isAntiAlias = true
    ..blendMode = BlendMode.plus;
  final Paint _groundBoltOuterPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;
  final Paint _groundBoltCorePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;
  final Path _scratchClipPath = Path();
  final Path _scratchBoltPath = Path();

  bool get isLoaded =>
      _lightningImage != null &&
      _craterImage != null &&
      _groundScarsImage != null;
  bool get hasCraterSheet => _craterImage != null;
  bool get hasScarsSheet => _groundScarsImage != null;
  bool get hasLightningSheet => _lightningImage != null;

  void installForTest({
    ui.Image? lightningSheet,
    ui.Image? craterSheet,
    ui.Image? groundScarsSheet,
  }) {
    if (lightningSheet != null) _lightningImage = lightningSheet;
    if (craterSheet != null) _craterImage = craterSheet;
    if (groundScarsSheet != null) _groundScarsImage = groundScarsSheet;
    _isLoading = false;
  }

  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    if (_isLoading && _loadFuture != null) return _loadFuture!;
    _isLoading = true;
    _loadFuture = _performLoad();
    return _loadFuture!;
  }

  Future<ui.Image?> _decodeAssetImage(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } on Object {
      return null;
    }
  }

  Future<void> _performLoad() async {
    try {
      _lightningImage ??= await _decodeAssetImage(lightningSheetAssetPath);
      _craterImage ??= await _decodeAssetImage(craterSheetAssetPath);
      _groundScarsImage ??= await _decodeAssetImage(groundScarsSheetAssetPath);
    } finally {
      _isLoading = false;
    }
  }

  void clearDynamicState() {
    scarBuffer.clear();
    strikePool.clear();
  }

  void update(double dt) {
    strikePool.update(dt);
  }

  int recordScar({
    required int variant,
    required double wx,
    required double wy,
    required double radiusCells,
    required int tickCreated,
    int craterSlot = -1,
  }) {
    return scarBuffer.record(
      variantIndex: variant,
      worldX: wx,
      worldY: wy,
      radCells: radiusCells,
      createdTick: tickCreated,
      craterSlot: craterSlot,
    );
  }

  void ensureScarForAbilityCrater(int craterSlot, SimulationWorld world) {
    if (craterSlot < 0 || craterSlot >= SimulationWorld.maxAbilityCraters) return;
    if (world.abilityCraterActive[craterSlot] == 0) return;
    if (world.abilityCraterFaction[craterSlot] != FactionId.solarHuman.index) {
      return;
    }
    final wx = Fix32.fromRaw(world.abilityCraterXRaw[craterSlot]).toDouble();
    final wy = Fix32.fromRaw(world.abilityCraterYRaw[craterSlot]).toDouble();
    final rad = world.abilityCraterRadiusMilli[craterSlot] / 1000.0;
    scarBuffer.record(
      variantIndex: world.abilityCraterVariant[craterSlot],
      worldX: wx,
      worldY: wy,
      radCells: rad,
      createdTick: world.abilityCraterTickCreated[craterSlot],
      craterSlot: craterSlot,
    );
  }

  void spawnStrike({
    required int variant,
    required double wx,
    required double wy,
    required double radiusCells,
  }) {
    strikePool.spawn(
      variantIndex: variant,
      worldX: wx,
      worldY: wy,
      radCells: radiusCells,
    );
  }

  /// Syncs solar craters into [scarBuffer] cleanly (`O(maxAbilityCraters)`).
  void syncSolarCraters(SimulationWorld world) {
    if (world.abilityCraterCount <= 0) return;
    for (var c = 0; c < SimulationWorld.maxAbilityCraters; c++) {
      if (world.abilityCraterActive[c] != 0 &&
          world.abilityCraterFaction[c] == FactionId.solarHuman.index) {
        ensureScarForAbilityCrater(c, world);
      }
    }
  }

  /// Renders permanent radial ground scratches & live sub-crustal in-ground
  /// lightning animations (`Step 2.52`, strictly under units/buildings/brushes).
  void renderPermanentGroundScars(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
    required double subTickAlpha,
    required double visualTime,
    required int localTeam,
    required bool revealAllFog,
  }) {
    final total = scarBuffer.count;
    if (total <= 0) return;

    final cullLeft = visibleWorldRect.left;
    final cullTop = visibleWorldRect.top;
    final cullRight = visibleWorldRect.right;
    final cullBottom = visibleWorldRect.bottom;
    const secPerTick = 1.0 / SimulationWorld.ticksPerSecond;

    for (var i = 0; i < total; i++) {
      if (scarBuffer.active[i] == 0) continue;
      final wx = scarBuffer.wx[i].toDouble();
      final wy = scarBuffer.wy[i].toDouble();
      if (!revealAllFog &&
          world.cellFogState(localTeam, wx.floor(), wy.floor()) ==
              SimulationWorld.fogUnexplored) {
        continue;
      }

      final radCells = scarBuffer.radiusCells[i].toDouble();
      final spanPx = radCells * cellSize * 2.55;
      final halfSpan = spanPx * 0.5;
      final elevLift =
          world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final cx = wx * cellSize;
      final cy = wy * cellSize - elevLift;

      if (cx + halfSpan < cullLeft ||
          cx - halfSpan > cullRight ||
          cy + halfSpan < cullTop ||
          cy - halfSpan > cullBottom) {
        continue;
      }

      final v = scarBuffer.variant[i];
      final elapsedTicks =
          (world.currentTick - scarBuffer.tickCreated[i]) + subTickAlpha;
      final elapsedSec = math.max(0.0, elapsedTicks * secPerTick);
      final revealDur = V690AurelioSpecialQEnvelopes.scarRevealDurationSec(v);
      final reveal =
          revealDur > 0.0 ? (elapsedSec / revealDur).clamp(0.0, 1.0) : 1.0;
      if (reveal <= 0.01) continue;

      final audioDur = V690AurelioSpecialQEnvelopes.durationSec(v);
      final env = V690AurelioSpecialQEnvelopes.sampleNormalized(v, elapsedSec);

      // Smooth cooling after the thunder audio stops (~2.8s), leaving subtle
      // vitrified hot cracks permanently embedded in the scar floor.
      double emberAlpha;
      if (elapsedSec <= audioDur) {
        emberAlpha = (0.38 + env * 0.62).clamp(0.0, 1.0);
      } else {
        final coolT = ((elapsedSec - audioDur) / 2.8).clamp(0.0, 1.0);
        final smolder = 0.14 + 0.04 * math.sin(visualTime * 3.1 + i);
        emberAlpha = 0.38 * (1.0 - coolT) + smolder * coolT;
      }

      final dstRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: spanPx,
        height: spanPx * 0.90,
      );

      final clipped = reveal < 0.995;
      if (clipped) {
        final rCur = halfSpan * (0.14 + 0.86 * reveal);
        _scratchClipPath.reset();
        _scratchClipPath.addOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: rCur * 2.0,
            height: rCur * 2.0 * Iso3D.tiltY * 1.18,
          ),
        );
        canvas.save();
        canvas.clipPath(_scratchClipPath);
      }

      final scarsImg = _groundScarsImage;
      if (scarsImg != null) {
        // Col 0: Permanent Carbonized & Vitrified Ground Scar (always persists!)
        final srcDark = Rect.fromLTWH(
          0.0,
          v * scarFrameSide,
          scarFrameSide,
          scarFrameSide,
        );
        _scarDarkPaint.color = const Color(0xEEFFFFFF);
        canvas.drawImageRect(scarsImg, srcDark, dstRect, _scarDarkPaint);

        // Col 1: Channeled In-Ground Lightning & Magma Vein Mask (real RMS envelope)
        final srcGlow = Rect.fromLTWH(
          scarFrameSide,
          v * scarFrameSide,
          scarFrameSide,
          scarFrameSide,
        );
        _scarGlowPaint.color = Color.fromRGBO(
          255,
          255,
          255,
          emberAlpha.clamp(0.0, 1.0),
        );
        canvas.drawImageRect(scarsImg, srcGlow, dstRect, _scarGlowPaint);
      } else {
        _renderProceduralFallbackScars(
          canvas,
          cx: cx,
          cy: cy,
          radiusPx: halfSpan * 0.92,
          variant: v,
          emberAlpha: emberAlpha,
          seedOffset: scarBuffer.seedAngle[i].toDouble(),
        );
      }

      // Live traveling sub-crustal electric arcs racing INSIDE the ground fissures!
      if (elapsedSec <= audioDur + 2.8) {
        _renderInGroundAnimatedBolts(
          canvas,
          cx: cx,
          cy: cy,
          radiusPx: halfSpan * 0.86,
          variant: v,
          elapsedSec: elapsedSec,
          audioDur: audioDur,
          env: env,
          seedAngle: scarBuffer.seedAngle[i].toDouble(),
        );
      }

      if (clipped) {
        canvas.restore();
      }
    }
  }

  void _renderProceduralFallbackScars(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radiusPx,
    required int variant,
    required double emberAlpha,
    required double seedOffset,
  }) {
    final rayCount = variant == 2 ? 7 : 10;
    _groundBoltOuterPaint
      ..color = const Color(0xDE120E0B)
      ..strokeWidth = (radiusPx * 0.028).clamp(1.6, 4.2)
      ..blendMode = BlendMode.srcOver;
    _groundBoltCorePaint
      ..color = Color.fromRGBO(255, 166, 43, (emberAlpha * 0.85).clamp(0.0, 1.0))
      ..strokeWidth = (radiusPx * 0.012).clamp(0.8, 2.0)
      ..blendMode = BlendMode.plus;

    for (var r = 0; r < rayCount; r++) {
      final baseAng = (r / rayCount) * math.pi * 2.0 + seedOffset;
      _scratchBoltPath.reset();
      _scratchBoltPath.moveTo(cx, cy);
      for (var s = 1; s <= 4; s++) {
        final u = s / 4.0;
        final wigg = (variant == 1 ? 0.03 : 0.14) *
            math.sin(r * 2.3 + s * 1.9 + variant);
        final rr = radiusPx * u;
        final px = cx + math.cos(baseAng + wigg) * rr;
        final py = cy + math.sin(baseAng + wigg) * rr * Iso3D.tiltY * 1.18;
        _scratchBoltPath.lineTo(px, py);
      }
      canvas.drawPath(_scratchBoltPath, _groundBoltOuterPaint);
      canvas.drawPath(_scratchBoltPath, _groundBoltCorePaint);
    }
    _groundBoltOuterPaint.blendMode = BlendMode.plus;
  }

  void _renderInGroundAnimatedBolts(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radiusPx,
    required int variant,
    required double elapsedSec,
    required double audioDur,
    required double env,
    required double seedAngle,
  }) {
    final activeFactor = elapsedSec <= audioDur
        ? (0.42 + env * 0.58)
        : (1.0 - ((elapsedSec - audioDur) / 2.8)).clamp(0.0, 1.0) * 0.42;
    if (activeFactor <= 0.02) return;

    final pulseFreq = variant == 1 ? 3.4 : (variant == 3 ? 2.6 : 2.1);
    final travel = (elapsedSec * pulseFreq) % 1.0;
    final segStart = (travel - 0.34).clamp(0.05, 0.92);
    final segEnd = (travel + 0.16).clamp(0.14, 1.0);
    final flicker = 0.72 + 0.28 * math.sin(elapsedSec * 44.0 + variant * 1.7);
    final alpha = (activeFactor * flicker).clamp(0.0, 1.0);

    _groundBoltOuterPaint
      ..blendMode = BlendMode.plus
      ..color = Color.fromRGBO(0, 232, 255, alpha * 0.78)
      ..strokeWidth = (radiusPx * 0.024).clamp(1.4, 3.6);
    _groundBoltCorePaint
      ..blendMode = BlendMode.plus
      ..color = Color.fromRGBO(245, 252, 255, alpha * 0.95)
      ..strokeWidth = (radiusPx * 0.011).clamp(0.8, 1.8);

    final rayCount = variant == 2 ? 7 : 9;
    final subStep = 5;
    for (var r = 0; r < rayCount; r++) {
      final nodeOff = variant == 3
          ? _som04NodeOffsetsNorm[r % _som04NodeOffsetsNorm.length]
          : Offset.zero;
      final ox = cx + nodeOff.dx * radiusPx * 0.55;
      final oy = cy + nodeOff.dy * radiusPx * 0.55 * Iso3D.tiltY * 1.18;
      final rayR = variant == 3 ? radiusPx * 0.52 : radiusPx;
      final baseAng = (r / rayCount) * math.pi * 2.0 + seedAngle;

      _scratchBoltPath.reset();
      for (var s = 0; s <= subStep; s++) {
        final u = segStart + (segEnd - segStart) * (s / subStep);
        final jit = (variant == 1 ? 0.04 : 0.16) *
            math.sin(u * 14.0 + r * 3.1 + (elapsedSec * 12.0).floor());
        final rr = rayR * u;
        final px = ox + math.cos(baseAng + jit) * rr;
        final py = oy + math.sin(baseAng + jit) * rr * Iso3D.tiltY * 1.18;
        if (s == 0) {
          _scratchBoltPath.moveTo(px, py);
        } else {
          _scratchBoltPath.lineTo(px, py);
        }
      }
      canvas.drawPath(_scratchBoltPath, _groundBoltOuterPaint);
      canvas.drawPath(_scratchBoltPath, _groundBoltCorePaint);
    }
  }

  /// Renders Aurélio Vance's slowly excavating 8-stage 3D isometric crater
  /// (`Step 2.55`, cross-blended `floor(stageFloat)` -> `ceil(stageFloat)`).
  /// Returns `true` when the Blender crater sheet is loaded.
  bool renderProgressiveCrater(
    Canvas canvas, {
    required int variant,
    required double cx,
    required double cy,
    required double radiusPx,
    required double elapsedSec,
    required double visualTime,
  }) {
    final img = _craterImage;
    if (img == null) return false;

    final progress = V690AurelioSpecialQEnvelopes.craterProgress(variant, elapsedSec);
    final stageFloat = (progress * 7.0).clamp(0.0, 7.0);
    final loStage = stageFloat.floor().clamp(0, 7);
    final hiStage = stageFloat.ceil().clamp(0, 7);
    final frac = (stageFloat - loStage).clamp(0.0, 1.0);

    // Smooth visual bowl opening from localized thermal puncture to full ~4.5-cell crater
    final scale = 0.44 + 0.56 * math.pow(progress, 0.72).toDouble();
    final side = radiusPx * 2.15 * scale;
    final dstRect = Rect.fromCenter(center: Offset(cx, cy), width: side, height: side);

    void drawStage(int stageIdx, double alpha) {
      if (alpha <= 0.005) return;
      final col = stageIdx % craterCols;
      final row = stageIdx ~/ craterCols;
      final src = Rect.fromLTWH(
        col * craterFrameSide,
        row * craterFrameSide,
        craterFrameSide,
        craterFrameSide,
      );
      _craterBlendPaint.color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
      canvas.drawImageRect(img, src, dstRect, _craterBlendPaint);
    }

    if (loStage == hiStage || frac <= 0.01) {
      drawStage(loStage, 0.98);
    } else {
      drawStage(loStage, (1.0 - frac) * 0.98);
      drawStage(hiStage, frac * 0.98);
    }

    // Subtle acoustic-coupled thermal rim shimmer during thunder duration
    final env = V690AurelioSpecialQEnvelopes.sampleNormalized(variant, elapsedSec);
    if (env > 0.02) {
      final glowAlpha = (0.16 + env * 0.52).clamp(0.0, 0.72);
      final col = hiStage % craterCols;
      final row = hiStage ~/ craterCols;
      final src = Rect.fromLTWH(
        col * craterFrameSide,
        row * craterFrameSide,
        craterFrameSide,
        craterFrameSide,
      );
      _craterGlowPaint.color = Color.fromRGBO(255, 220, 150, glowAlpha);
      canvas.drawImageRect(img, src, dstRect, _craterGlowPaint);
    }

    // Permanent subtle ember flicker in crater rim once finished
    final ember = 0.14 + 0.06 * math.sin(visualTime * 3.4 + cx * 0.02);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: radiusPx * 1.48 * scale,
        height: radiusPx * 1.48 * scale * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(const Color(0xFFF59E0B), ember * (0.45 + 0.55 * progress)),
      1.3,
    );
    return true;
  }

  /// Renders active volumetric 3D falling lightning bolts synced to audio envelope
  /// (`Step 5b3`, above ground entities and strictly below Fog of War / HUD labels).
  void renderActiveLightningStrikes(
    Canvas canvas, {
    required SimulationWorld world,
    required double cellSize,
    required Rect visibleWorldRect,
    required double visualTime,
    required int localTeam,
    required bool revealAllFog,
  }) {
    if (strikePool.activeStrikeCount <= 0) return;
    final cullLeft = visibleWorldRect.left - cellSize * 6.0;
    final cullTop = visibleWorldRect.top - cellSize * 6.0;
    final cullRight = visibleWorldRect.right + cellSize * 6.0;
    final cullBottom = visibleWorldRect.bottom + cellSize * 12.0;

    final img = _lightningImage;

    for (var i = 0; i < strikePool.capacity; i++) {
      if (strikePool.active[i] == 0) continue;
      final wx = strikePool.wx[i].toDouble();
      final wy = strikePool.wy[i].toDouble();
      if (!revealAllFog &&
          world.cellFogState(localTeam, wx.floor(), wy.floor()) ==
              SimulationWorld.fogUnexplored) {
        continue;
      }

      final radCells = strikePool.radiusCells[i].toDouble();
      final radPx = radCells * cellSize;
      final elevLift =
          world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      final px = wx * cellSize;
      final py = wy * cellSize - elevLift;
      if (px + radPx < cullLeft ||
          px - radPx > cullRight ||
          py + radPx < cullTop ||
          py - radPx * 3.5 > cullBottom) {
        continue;
      }

      final v = strikePool.variant[i];
      final t = strikePool.elapsedSec[i].toDouble();
      final dur = strikePool.durationSec[i].toDouble();
      final env = V690AurelioSpecialQEnvelopes.sampleNormalized(v, t);

      // Gentle tail fade across final 0.55s of audio echo while early flash stays bold
      final tailFade = t > dur - 0.60 ? ((dur - t) / 0.60).clamp(0.0, 1.0) : 1.0;
      final intensity = ((0.30 + env * 0.85) * tailFade).clamp(0.0, 1.0);
      if (intensity <= 0.015) continue;

      final pulseW = 0.90 + env * 0.24;
      final boltH = radPx * 4.95;
      final boltW = boltH * (lightningFrameW / lightningFrameH) * pulseW;

      // Ground starburst & concentric shockwave flash
      final ringW = radPx * (0.65 + (t / math.max(0.5, dur)).clamp(0.0, 1.0) * 1.35);
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset(px, py),
          width: radPx * (0.55 + env * 0.55),
          height: radPx * (0.55 + env * 0.55) * Iso3D.tiltY,
        ),
        Color.fromRGBO(224, 248, 255, intensity * 0.34),
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(px, py),
          width: ringW,
          height: ringW * Iso3D.tiltY,
        ),
        Color.fromRGBO(56, 189, 248, intensity * 0.52),
        1.8,
      );

      if (img != null) {
        int colIdx;
        if (v == 3) {
          // SOM 04: progressive 4-node ignite (frames 0..3) aligned to cascade peaks -> quad flicker (4<->5)
          if (t < 0.72) {
            colIdx = 0;
          } else if (t < 1.15) {
            colIdx = 1;
          } else if (t < 1.60) {
            colIdx = 2;
          } else if (t < 2.15) {
            colIdx = 3;
          } else {
            colIdx = 4 + (((t * 18.0).floor()) & 1);
          }
        } else {
          colIdx = ((t * 22.0).floor()) % lightningCols;
        }
        final srcRect = Rect.fromLTWH(
          colIdx * lightningFrameW,
          v * lightningFrameH,
          lightningFrameW,
          lightningFrameH,
        );
        final dstRect = Rect.fromLTWH(
          px - boltW * lightningAnchorU,
          py - boltH * lightningAnchorV,
          boltW,
          boltH,
        );
        _lightningPaint.color = Color.fromRGBO(
          255,
          255,
          255,
          (0.45 + intensity * 0.55).clamp(0.0, 1.0),
        );
        canvas.drawImageRect(img, srcRect, dstRect, _lightningPaint);
      } else {
        // Vector fallback when headless unit test skips loading sheet bytes
        _groundBoltOuterPaint
          ..color = Color.fromRGBO(0, 229, 255, intensity * 0.85)
          ..strokeWidth = (radPx * 0.08).clamp(3.0, 9.0);
        _groundBoltCorePaint
          ..color = Color.fromRGBO(255, 255, 255, intensity)
          ..strokeWidth = (radPx * 0.032).clamp(1.4, 4.0);
        _scratchBoltPath
          ..reset()
          ..moveTo(px - radPx * 0.14, py - boltH * 0.85)
          ..lineTo(px + radPx * 0.10, py - boltH * 0.52)
          ..lineTo(px - radPx * 0.08, py - boltH * 0.24)
          ..lineTo(px, py);
        canvas.drawPath(_scratchBoltPath, _groundBoltOuterPaint);
        canvas.drawPath(_scratchBoltPath, _groundBoltCorePaint);
      }

      if (v == 3) {
        // Secondary local bursts across the 4 spread nodes
        for (var n = 0; n < 4; n++) {
          final off = _som04NodeOffsetsNorm[n];
          final nx = px + off.dx * radPx * 0.72;
          final ny = py + off.dy * radPx * 0.42;
          final nodeGlow = 0.25 + 0.75 * math.sin(visualTime * 28.0 + n * 1.4).abs();
          Iso3D.fillCircle(
            canvas,
            Offset(nx, ny),
            radPx * 0.12 * intensity * nodeGlow,
            Color.fromRGBO(125, 211, 252, intensity * 0.65),
          );
        }
      }
    }
  }
}
