import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'iso_volumetric_primitives.dart';

class _SolarFrameEntry {
  final Rect srcRect;
  final double groundU;
  final double groundV;
  final Float32List pylonU;
  final Float32List pylonV;
  final double spireBaseU;
  final double spireBaseV;
  final double spireTipU;
  final double spireTipV;
  final Float32List portalU;
  final Float32List portalV;

  _SolarFrameEntry({
    required this.srcRect,
    required this.groundU,
    required this.groundV,
    required this.pylonU,
    required this.pylonV,
    required this.spireBaseU,
    required this.spireBaseV,
    required this.spireTipU,
    required this.spireTipV,
    required this.portalU,
    required this.portalV,
  });
}

/// Dedicated `O(1)` Zero-GC Blender `3.6.23` EEVEE PBR renderer, animated astrolabe/orbital
/// ring compositor, fractal voltaic arc pool, ionized impact particle system, and persistent
/// foundation ruin buffer strictly for Sovereign Aurélio Vance's
/// **Cidadela Noosférica Lumina (`bas_solar`, `solarHuman`)**.
///
/// The other 5 Sovereign Citadels (`bas_axiom`, `bas_cyborg`, `bas_alien`, `bas_gaia`,
/// `bas_virus`) remain untouched in `V640BlenderWorldRenderer`.
class V650SolarCitadelRenderer {
  V650SolarCitadelRenderer._();

  static final V650SolarCitadelRenderer instance = V650SolarCitadelRenderer._();

  static const String specId = 'bas_solar';
  static const String manifestAssetPath =
      'assets/atlases/v650/bas_solar_lumina_v650_manifest.json';
  static const String sheetAssetPath =
      'assets/atlases/v650/bas_solar_lumina_v650_sheet.png';

  /// Visual bounding square side relative to entity collision radius (`1.75 * cellSize`).
  static const double spanRadiusMultiplier = 3.55;

  /// Duration (seconds) the 11.5-cell cyan range ring stays lit after a volley.
  static const double activeCombatRingDurationSec = 1.80;

  /// Fixed-capacity Zero-GC voltaic arc discharge ring buffer.
  static const int maxActiveArcs = 32;

  /// Fixed-capacity Zero-GC ionized impact spark & smoke particle ring buffer.
  static const int maxImpactParticles = 96;

  /// Fixed-capacity Zero-GC destroyed `bas_solar` 8-arm foundation ruin markers.
  static const int maxRuins = 8;

  static const int _arcSegments = 16;

  // Fallback normalized UV coordinates exported from Blender 3.6.23 (`bas_solar_intact`).
  static const double _defaultGroundU = 0.50;
  static const double _defaultGroundV = 0.69291;
  static const List<double> _defaultPylonU = <double>[
    0.54829,
    0.80487,
    0.45171,
    0.19513,
  ];
  static const List<double> _defaultPylonV = <double>[
    0.14860,
    0.37324,
    0.53645,
    0.31181,
  ];

  ui.Image? _sheetImage;
  bool _isLoading = false;
  Future<void>? _loadFuture;
  final Map<String, _SolarFrameEntry> _frames = <String, _SolarFrameEntry>{};

  // Per-slot Zero-GC heat [0..1] for each of the 4 Celestial Pylon spheres (`0=N, 1=E, 2=S, 3=W`).
  final Int32List _heatEntityId = Int32List(SimulationWorld.maxEntities);
  final Float32List _pylonHeat = Float32List(SimulationWorld.maxEntities * 4);
  final Float32List _combatRingLeft = Float32List(SimulationWorld.maxEntities);
  final Float32List _combatRingAge = Float32List(SimulationWorld.maxEntities);
  int _heatedSlotsHint = 0;

  // Fixed Zero-GC pool for branched fractal voltaic arcs.
  final Uint8List _arcActive = Uint8List(maxActiveArcs);
  final Int32List _arcSourceEntityId = Int32List(maxActiveArcs);
  final Int32List _arcTargetEntityId = Int32List(maxActiveArcs);
  final Uint8List _arcEmitterIndex = Uint8List(maxActiveArcs);
  final Uint8List _arcIsCrit = Uint8List(maxActiveArcs);
  final Float32List _arcFromWx = Float32List(maxActiveArcs);
  final Float32List _arcFromWy = Float32List(maxActiveArcs);
  final Float32List _arcToWx = Float32List(maxActiveArcs);
  final Float32List _arcToWy = Float32List(maxActiveArcs);
  final Float32List _arcAgeSec = Float32List(maxActiveArcs);
  final Float32List _arcDurationSec = Float32List(maxActiveArcs);
  final Int32List _arcSeed = Int32List(maxActiveArcs);
  int _arcHead = 0;
  int _activeArcCount = 0;

  // Fixed Zero-GC pool for impact flash (kind=0), incandescent sparks (kind=1), and short smoke (kind=2).
  final Uint8List _partActive = Uint8List(maxImpactParticles);
  final Uint8List _partKind = Uint8List(maxImpactParticles);
  final Uint8List _partIsCrit = Uint8List(maxImpactParticles);
  final Float32List _partWx = Float32List(maxImpactParticles);
  final Float32List _partWy = Float32List(maxImpactParticles);
  final Float32List _partZCells = Float32List(maxImpactParticles);
  final Float32List _partVx = Float32List(maxImpactParticles);
  final Float32List _partVy = Float32List(maxImpactParticles);
  final Float32List _partVz = Float32List(maxImpactParticles);
  final Float32List _partAge = Float32List(maxImpactParticles);
  final Float32List _partDur = Float32List(maxImpactParticles);
  final Float32List _partSize = Float32List(maxImpactParticles);
  int _partHead = 0;
  int _activePartCount = 0;

  // Persistent destroyed `bas_solar` 8-arm radial foundation ruins.
  final Uint8List _ruinActive = Uint8List(maxRuins);
  final Float32List _ruinWx = Float32List(maxRuins);
  final Float32List _ruinWy = Float32List(maxRuins);
  final Float32List _ruinRadiusCells = Float32List(maxRuins);
  int _ruinHead = 0;
  int _ruinCount = 0;

  // Pre-allocated scratch buffers & reused paints (strict Zero-GC in render loop).
  final Float32List _boltPtsX = Float32List(_arcSegments + 1);
  final Float32List _boltPtsY = Float32List(_arcSegments + 1);
  final Path _boltPath = Path();
  final Path _branchPath = Path();
  final Path _beamPath = Path();

  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _overloadPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..blendMode = BlendMode.plus;
  final Paint _shadowPaint = Paint()..color = const Color(0x70020617);
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _plusFillPaint = Paint()
    ..style = PaintingStyle.fill
    ..blendMode = BlendMode.plus;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _plusStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;

  bool get isLoaded => _sheetImage != null && _frames.isNotEmpty;
  int get activeArcCount => _activeArcCount;
  int get activeImpactParticleCount => _activePartCount;
  int get ruinCount => _ruinCount;

  bool hasStructure(String id) => id == specId;

  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    if (_isLoading && _loadFuture != null) return _loadFuture!;
    _isLoading = true;
    _loadFuture = _performLoad();
    return _loadFuture!;
  }

  Future<void> _performLoad() async {
    try {
      final raw = await rootBundle.loadString(manifestAssetPath);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final imgPath = (map['assetPath'] as String?) ?? sheetAssetPath;
      final data = await rootBundle.load(imgPath);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      codec.dispose();

      final parsed = <String, _SolarFrameEntry>{};
      final entries =
          (map['entries'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      for (final kv in entries.entries) {
        final v = kv.value as Map<String, dynamic>;
        final row = (v['row'] as num).toInt();
        final col = (v['col'] as num).toInt();
        final fw = (v['frameW'] as num).toDouble();
        final fh = (v['frameH'] as num).toDouble();
        final gnd = (v['groundAnchor'] as List<dynamic>?) ??
            const <num>[_defaultGroundU, _defaultGroundV];
        final pList = (v['pylonList'] as List<dynamic>?) ?? const <dynamic>[];
        final pyU = Float32List(4);
        final pyV = Float32List(4);
        for (var i = 0; i < 4; i++) {
          if (i < pList.length) {
            final pair = pList[i] as List<dynamic>;
            pyU[i] = (pair[0] as num).toDouble();
            pyV[i] = (pair[1] as num).toDouble();
          } else {
            pyU[i] = _defaultPylonU[i];
            pyV[i] = _defaultPylonV[i];
          }
        }
        final poList = (v['portalList'] as List<dynamic>?) ?? const <dynamic>[];
        final poU = Float32List(4);
        final poV = Float32List(4);
        for (var i = 0; i < 4; i++) {
          if (i < poList.length) {
            final pair = poList[i] as List<dynamic>;
            poU[i] = (pair[0] as num).toDouble();
            poV[i] = (pair[1] as num).toDouble();
          } else {
            poU[i] = 0.5;
            poV[i] = 0.72;
          }
        }
        final sb = (v['spireBase'] as List<dynamic>?) ?? const <num>[0.5, 0.34];
        final st = (v['spireTip'] as List<dynamic>?) ?? const <num>[0.5, 0.20];
        parsed[kv.key] = _SolarFrameEntry(
          srcRect: Rect.fromLTWH(col * fw, row * fh, fw, fh),
          groundU: (gnd[0] as num).toDouble(),
          groundV: (gnd[1] as num).toDouble(),
          pylonU: pyU,
          pylonV: pyV,
          spireBaseU: (sb[0] as num).toDouble(),
          spireBaseV: (sb[1] as num).toDouble(),
          spireTipU: (st[0] as num).toDouble(),
          spireTipV: (st[1] as num).toDouble(),
          portalU: poU,
          portalV: poV,
        );
      }

      _sheetImage = frame.image;
      _frames
        ..clear()
        ..addAll(parsed);
    } on Object {
      // Fall back gracefully to V640BlenderWorldRenderer if bundle assets are unavailable.
    } finally {
      _isLoading = false;
    }
  }

  /// Clears all per-match dynamic arcs, impact sparks, pylon heat, combat ring timers & ruins.
  void clearDynamicState() {
    _heatEntityId.fillRange(0, SimulationWorld.maxEntities, 0);
    _pylonHeat.fillRange(0, SimulationWorld.maxEntities * 4, 0.0);
    _combatRingLeft.fillRange(0, SimulationWorld.maxEntities, 0.0);
    _combatRingAge.fillRange(0, SimulationWorld.maxEntities, 0.0);
    _heatedSlotsHint = 0;
    _arcActive.fillRange(0, maxActiveArcs, 0);
    _arcHead = 0;
    _activeArcCount = 0;
    _partActive.fillRange(0, maxImpactParticles, 0);
    _partHead = 0;
    _activePartCount = 0;
    _ruinActive.fillRange(0, maxRuins, 0);
    _ruinHead = 0;
    _ruinCount = 0;
  }

  /// Resolves the sub-pixel pixel offset `(dx, dy)` from the Citadel's ground center
  /// to Celestial Pylon plasma sphere [pylonIndex] (`0=N, 1=E, 2=S, 3=W`) for a sprite
  /// drawn at square side [renderSpanPx].
  Offset resolvePylonWorldOffset(int pylonIndex, double renderSpanPx,
      {double hpRatio = 1.0}) {
    final idx = pylonIndex.clamp(0, 3);
    final frameKey = hpRatio <= 0.35 ? 'bas_solar_critical' : 'bas_solar_intact';
    final entry = _frames[frameKey] ?? _frames['bas_solar_intact'];
    final gu = entry != null ? entry.groundU : _defaultGroundU;
    final gv = entry != null ? entry.groundV : _defaultGroundV;
    final pu = entry != null ? entry.pylonU[idx] : _defaultPylonU[idx];
    final pv = entry != null ? entry.pylonV[idx] : _defaultPylonV[idx];
    return Offset((pu - gu) * renderSpanPx, (pv - gv) * renderSpanPx);
  }

  /// Returns `[0..1]` smooth fade alpha for the active-combat `11.5`-cell perimeter ring on [slot].
  double combatRingAlphaForSlot(int slot, int entityId) {
    if (slot < 0 || slot >= SimulationWorld.maxEntities) return 0.0;
    if (_heatEntityId[slot] != entityId) return 0.0;
    final left = _combatRingLeft[slot];
    if (left <= 0.0) return 0.0;
    final fadeIn = (_combatRingAge[slot] / 0.12).clamp(0.0, 1.0);
    final fadeOut = (left / 0.55).clamp(0.0, 1.0);
    return fadeIn < fadeOut ? fadeIn : fadeOut;
  }

  /// Stamps the exposed radial 8-arm octagonal foundation ruin where a `bas_solar` fell.
  void recordDestroyedCitadelRuin({
    required double wx,
    required double wy,
    required double radiusCells,
  }) {
    final slot = _ruinHead;
    _ruinHead = (_ruinHead + 1) % maxRuins;
    if (_ruinActive[slot] == 0) {
      _ruinActive[slot] = 1;
      _ruinCount++;
    }
    _ruinWx[slot] = wx;
    _ruinWy[slot] = wy;
    _ruinRadiusCells[slot] = radiusCells;
  }

  /// Registers one voltaic arc discharge emitted by Celestial Pylon [emitterIndex] (`0..3`),
  /// heating that individual sphere, illuminating the `11.5`-cell combat range ring, and
  /// injecting an ionized flash + golden-orange thermal sparks + short smoke plumes (Zero-GC).
  void registerVoltaicArc({
    required int sourceSlot,
    required int sourceEntityId,
    required int targetEntityId,
    required int emitterIndex,
    required double fromWx,
    required double fromWy,
    required double toWx,
    required double toWy,
    required bool isCrit,
    required int seed,
  }) {
    final pIdx = emitterIndex.clamp(0, 3);
    if (sourceSlot >= 0 && sourceSlot < SimulationWorld.maxEntities) {
      if (_heatEntityId[sourceSlot] != sourceEntityId) {
        _heatEntityId[sourceSlot] = sourceEntityId;
        final base4 = sourceSlot * 4;
        _pylonHeat[base4] = 0.0;
        _pylonHeat[base4 + 1] = 0.0;
        _pylonHeat[base4 + 2] = 0.0;
        _pylonHeat[base4 + 3] = 0.0;
        _combatRingAge[sourceSlot] = 0.0;
      }
      if (_combatRingLeft[sourceSlot] <= 0.0) {
        _combatRingAge[sourceSlot] = 0.0;
      }
      _pylonHeat[sourceSlot * 4 + pIdx] = 1.0;
      _combatRingLeft[sourceSlot] = activeCombatRingDurationSec;
      if (sourceSlot + 1 > _heatedSlotsHint) {
        _heatedSlotsHint = sourceSlot + 1;
      }
    }

    final aSlot = _arcHead;
    _arcHead = (_arcHead + 1) % maxActiveArcs;
    if (_arcActive[aSlot] == 0) {
      _arcActive[aSlot] = 1;
      _activeArcCount++;
    }
    _arcSourceEntityId[aSlot] = sourceEntityId;
    _arcTargetEntityId[aSlot] = targetEntityId;
    _arcEmitterIndex[aSlot] = pIdx;
    _arcIsCrit[aSlot] = isCrit ? 1 : 0;
    _arcFromWx[aSlot] = fromWx;
    _arcFromWy[aSlot] = fromWy;
    _arcToWx[aSlot] = toWx;
    _arcToWy[aSlot] = toWy;
    _arcAgeSec[aSlot] = 0.0;
    _arcDurationSec[aSlot] = isCrit ? 0.32 : 0.27;
    _arcSeed[aSlot] = seed;

    // 1. Ionization flash core (0.16s)
    _spawnParticle(
      kind: 0,
      isCrit: isCrit,
      wx: toWx,
      wy: toWy,
      z: 0.34,
      vx: 0.0,
      vy: 0.0,
      vz: 0.08,
      dur: isCrit ? 0.19 : 0.16,
      size: isCrit ? 0.88 : 0.68,
    );

    // 2. Incandescent golden-orange thermal sparks flying radially off armor/chassis
    final sparkCount = isCrit ? 9 : 6;
    for (var s = 0; s < sparkCount; s++) {
      final h = _hashInt(seed ^ (s * 2654435761));
      final ang = (h & 0xFFFF) * (math.pi * 2.0 / 65536.0);
      final spd = 1.15 + ((h >> 16) & 0xFF) * (isCrit ? 0.011 : 0.0085);
      final vz = 1.05 + ((h >> 24) & 0x7F) * 0.014;
      _spawnParticle(
        kind: 1,
        isCrit: isCrit,
        wx: toWx,
        wy: toWy,
        z: 0.32,
        vx: math.cos(ang) * spd,
        vy: math.sin(ang) * spd * 0.72,
        vz: vz,
        dur: 0.24 + (s % 3) * 0.075,
        size: isCrit ? 0.12 : 0.095,
      );
    }

    // 3. Short dark slate volumetric smoke plumes
    final smokeCount = isCrit ? 3 : 2;
    for (var m = 0; m < smokeCount; m++) {
      final h = _hashInt(seed ^ ((m + 31) * 1597334677));
      final ox = (((h & 0xFF) / 255.0) - 0.5) * 0.42;
      final oy = ((((h >> 8) & 0xFF) / 255.0) - 0.5) * 0.30;
      _spawnParticle(
        kind: 2,
        isCrit: isCrit,
        wx: toWx + ox,
        wy: toWy + oy,
        z: 0.28 + m * 0.08,
        vx: ox * 0.75,
        vy: oy * 0.55 - 0.18,
        vz: 0.62 + m * 0.14,
        dur: 0.44 + m * 0.09,
        size: isCrit ? 0.52 : 0.40,
      );
    }
  }

  void _spawnParticle({
    required int kind,
    required bool isCrit,
    required double wx,
    required double wy,
    required double z,
    required double vx,
    required double vy,
    required double vz,
    required double dur,
    required double size,
  }) {
    final slot = _partHead;
    _partHead = (_partHead + 1) % maxImpactParticles;
    if (_partActive[slot] == 0) {
      _partActive[slot] = 1;
      _activePartCount++;
    }
    _partKind[slot] = kind;
    _partIsCrit[slot] = isCrit ? 1 : 0;
    _partWx[slot] = wx;
    _partWy[slot] = wy;
    _partZCells[slot] = z;
    _partVx[slot] = vx;
    _partVy[slot] = vy;
    _partVz[slot] = vz;
    _partAge[slot] = 0.0;
    _partDur[slot] = dur;
    _partSize[slot] = size;
  }

  /// Advances sphere heat decay, active combat range ring fades, voltaic arcs & sparks.
  void update(double dt) {
    if (dt <= 0.0) return;

    if (_heatedSlotsHint > 0) {
      final heatDecay = math.exp(-dt * 4.2);
      var highest = 0;
      for (var s = 0; s < _heatedSlotsHint; s++) {
        if (_heatEntityId[s] == 0) continue;
        final b4 = s * 4;
        var anyAlive = false;
        for (var p = 0; p < 4; p++) {
          final next = _pylonHeat[b4 + p] * heatDecay;
          if (next > 0.015) {
            _pylonHeat[b4 + p] = next;
            anyAlive = true;
          } else {
            _pylonHeat[b4 + p] = 0.0;
          }
        }
        final rLeft = _combatRingLeft[s] - dt;
        if (rLeft > 0.0) {
          _combatRingLeft[s] = rLeft;
          _combatRingAge[s] += dt;
          anyAlive = true;
        } else {
          _combatRingLeft[s] = 0.0;
        }
        if (anyAlive) {
          highest = s + 1;
        } else {
          _heatEntityId[s] = 0;
        }
      }
      _heatedSlotsHint = highest;
    }

    if (_activeArcCount > 0) {
      for (var i = 0; i < maxActiveArcs; i++) {
        if (_arcActive[i] == 0) continue;
        final next = _arcAgeSec[i] + dt;
        if (next >= _arcDurationSec[i]) {
          _arcActive[i] = 0;
          _activeArcCount--;
        } else {
          _arcAgeSec[i] = next;
        }
      }
    }

    if (_activePartCount > 0) {
      for (var i = 0; i < maxImpactParticles; i++) {
        if (_partActive[i] == 0) continue;
        final next = _partAge[i] + dt;
        if (next >= _partDur[i]) {
          _partActive[i] = 0;
          _activePartCount--;
          continue;
        }
        _partAge[i] = next;
        _partWx[i] += _partVx[i] * dt;
        _partWy[i] += _partVy[i] * dt;
        _partZCells[i] = math.max(0.0, _partZCells[i] + _partVz[i] * dt);
        if (_partKind[i] == 1) {
          _partVz[i] -= 4.2 * dt; // Gravity arc on thermal sparks
          _partVx[i] *= 0.96;
          _partVy[i] *= 0.96;
        } else if (_partKind[i] == 2) {
          _partVx[i] *= 0.94;
          _partVy[i] *= 0.94;
        }
      }
    }
  }

  /// Renders persistent destroyed `bas_solar` 8-arm octagonal foundation ruins beneath living units.
  void renderRuins(
    Canvas canvas, {
    required double cellSize,
    required SimulationWorld world,
    required Rect visibleWorldRect,
  }) {
    final img = _sheetImage;
    if (_ruinCount <= 0 || img == null) return;
    final entry = _frames['bas_solar_ruin'];
    if (entry == null) return;

    for (var i = 0; i < maxRuins; i++) {
      if (_ruinActive[i] == 0) continue;
      final wx = _ruinWx[i];
      final wy = _ruinWy[i];
      final sizePx = _ruinRadiusCells[i] * cellSize * spanRadiusMultiplier;
      final cx = wx * cellSize;
      final cy =
          wy * cellSize - world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
      if (cx + sizePx < visibleWorldRect.left ||
          cx - sizePx > visibleWorldRect.right ||
          cy + sizePx < visibleWorldRect.top ||
          cy - sizePx > visibleWorldRect.bottom) {
        continue;
      }
      final dst = Rect.fromLTWH(
        cx - sizePx * entry.groundU,
        cy - sizePx * entry.groundV,
        sizePx,
        sizePx,
      );
      canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);
    }
  }

  /// Renders the Cidadela Noosférica Lumina (`bas_solar`) in locked isometric `C4` orientation
  /// with progressive damage states, bottom-to-top holographic construction reveal, portal
  /// production pulse, animated golden astrolabe shimmer, outer cyan rune ring, zenith solar
  /// beam, crossed golden micro-orbital rings & per-sphere overload flare.
  bool renderCitadel(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double visualTime,
    required double hpRatio,
    required bool isProducing,
    required int seedSlot,
    int entityId = -1,
    bool underConstruction = false,
    double constructionProgress = 1.0,
    bool forceRuin = false,
    double previewOverload = 0.0,
  }) {
    final img = _sheetImage;
    if (!isLoaded || img == null) return false;

    final clampedHp = hpRatio.clamp(0.0, 1.0);
    final frameKey = forceRuin
        ? 'bas_solar_ruin'
        : (clampedHp > 0.70
            ? 'bas_solar_intact'
            : (clampedHp > 0.35 ? 'bas_solar_damaged' : 'bas_solar_critical'));
    final entry = _frames[frameKey] ?? _frames['bas_solar_intact'];
    if (entry == null) return false;

    final sizePx = radius * spanRadiusMultiplier;
    final left = cx - sizePx * entry.groundU;
    final top = cy - sizePx * entry.groundV;
    final dst = Rect.fromLTWH(left, top, sizePx, sizePx);

    // Soft grounded shadow underneath the stepped octagonal plinth
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + radius * 0.06, cy + radius * 0.10),
        width: radius * 2.86,
        height: radius * 2.86 * Iso3D.tiltY,
      ),
      _shadowPaint,
    );

    if (forceRuin) {
      canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);
      return true;
    }

    // Bottom-to-top holographic reveal emerging from the 8-arm octagonal foundation schematic
    if (underConstruction) {
      final prog = constructionProgress.clamp(0.06, 1.0);
      final ruinEntry = _frames['bas_solar_ruin'];
      if (ruinEntry != null) {
        _spritePaint.color = const Color(0xCCFFFFFF);
        canvas.drawImageRect(img, ruinEntry.srcRect, dst, _spritePaint);
        _spritePaint.color = const Color(0xFFFFFFFF);
      }
      final bottomY = dst.bottom - sizePx * 0.04;
      final topY = dst.top + sizePx * 0.08;
      final scanY = bottomY - (bottomY - topY) * prog;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(dst.left, scanY, dst.right, dst.bottom));
      canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);
      canvas.restore();

      // Cyan-gold horizontal assembly hologram scanline
      _plusStrokePaint
        ..color = const Color(0xAA00F0FF)
        ..strokeWidth = (sizePx * 0.022).clamp(2.2, 6.0);
      canvas.drawLine(
        Offset(cx - radius * 1.38, scanY),
        Offset(cx + radius * 1.38, scanY),
        _plusStrokePaint,
      );
      _strokePaint
        ..color = const Color(0xFFFDE047)
        ..strokeWidth = 1.6;
      canvas.drawLine(
        Offset(cx - radius * 1.28, scanY),
        Offset(cx + radius * 1.28, scanY),
        _strokePaint,
      );
      return true;
    }

    // Resolve live sphere heats for this slot (`0..1`)
    final hasSlotHeat = seedSlot >= 0 &&
        seedSlot < SimulationWorld.maxEntities &&
        (entityId <= 0 || _heatEntityId[seedSlot] == entityId);
    final base4 = hasSlotHeat ? seedSlot * 4 : -1;
    var peakHeat = previewOverload.clamp(0.0, 1.0);
    if (base4 >= 0) {
      for (var p = 0; p < 4; p++) {
        final h = _pylonHeat[base4 + p];
        if (h > peakHeat) peakHeat = h;
      }
    }
    final inCombat = peakHeat > 0.02 ||
        (hasSlotHeat && _combatRingLeft[seedSlot] > 0.0);

    // 1. Primary sculpted Filmic PBR frame
    canvas.drawImageRect(img, entry.srcRect, dst, _spritePaint);

    // 2. Proportional overload energy surge bloom when firing (`Emission 14.0` layer)
    final overEntry = _frames['bas_solar_overload'];
    if (overEntry != null && peakHeat > 0.02 && clampedHp > 0.35) {
      final alpha = (peakHeat * 0.58 * 255.0).round().clamp(0, 255);
      _overloadPaint.color = Color.fromARGB(alpha, 255, 255, 255);
      canvas.drawImageRect(img, overEntry.srcRect, dst, _overloadPaint);
    }

    // 3. Subtle holographic doorway pulse on front portals while producing troops in FIFO queue
    if (isProducing) {
      final pulse = 0.5 + 0.5 * math.sin(visualTime * 4.4 + seedSlot * 0.7);
      final pr = sizePx * (0.048 + 0.016 * pulse);
      for (var po = 0; po < 2; po++) {
        final px = left + entry.portalU[po] * sizePx;
        final py = top + entry.portalV[po] * sizePx;
        _plusFillPaint.color =
            Color.fromARGB((56 + (pulse * 78).round()), 0, 240, 255);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(px, py), width: pr * 2.1, height: pr * 1.25),
          _plusFillPaint,
        );
      }
    }

    // 4. Vertical volumetric golden-solar zenith beam & rising luminous motes
    final sbX = left + entry.spireBaseU * sizePx;
    final sbY = top + entry.spireBaseV * sizePx;
    final stX = left + entry.spireTipU * sizePx;
    final stY = top + entry.spireTipV * sizePx;
    final beamBoost = inCombat ? (1.0 + peakHeat * 0.65) : 1.0;
    final shimmer = 0.86 + 0.14 * math.sin(visualTime * 5.2 + seedSlot);
    final beamH = sizePx * (0.28 + (inCombat ? 0.09 : 0.0));
    final beamBaseW = sizePx * 0.042 * beamBoost;

    _beamPath
      ..reset()
      ..moveTo(stX - beamBaseW, stY + sizePx * 0.05)
      ..lineTo(stX + beamBaseW, stY + sizePx * 0.05)
      ..lineTo(stX + beamBaseW * 0.16, stY - beamH)
      ..lineTo(stX - beamBaseW * 0.16, stY - beamH)
      ..close();
    _plusFillPaint.color = Color.fromARGB(
      ((clampedHp <= 0.35 ? 36 : 74) * shimmer * beamBoost).round().clamp(0, 175),
      250,
      204,
      68,
    );
    canvas.drawPath(_beamPath, _plusFillPaint);

    _beamPath
      ..reset()
      ..moveTo(stX - beamBaseW * 0.42, stY + sizePx * 0.03)
      ..lineTo(stX + beamBaseW * 0.42, stY + sizePx * 0.03)
      ..lineTo(stX, stY - beamH * 0.92)
      ..close();
    _plusFillPaint.color = Color.fromARGB(
      ((clampedHp <= 0.35 ? 48 : 118) * shimmer * beamBoost).round().clamp(0, 220),
      255,
      248,
      204,
    );
    canvas.drawPath(_beamPath, _plusFillPaint);

    // Rising golden motes drifting upward around the photonic prism
    for (var m = 0; m < 5; m++) {
      final phase = (visualTime * 0.62 + m * 0.2 + seedSlot * 0.13) % 1.0;
      final mx = sbX +
          math.sin(visualTime * 2.4 + m * 1.9) * sizePx * (0.045 + m * 0.012);
      final my = stY + sizePx * 0.06 - phase * beamH * 0.88;
      final ma = ((1.0 - phase) * math.min(1.0, phase * 4.5) * 185).round();
      _plusFillPaint.color = Color.fromARGB(ma, 254, 224, 112);
      canvas.drawCircle(Offset(mx, my), (sizePx * 0.007).clamp(0.9, 2.4), _plusFillPaint);
    }

    // 5. Rotating outer segmented cyan holographic rune ring & 3 counter-rotating gold astrolabe arcs
    final astroCy = sbY + (stY - sbY) * 0.22;
    final outerRx = sizePx * 0.238;
    final outerRy = outerRx * 0.60;
    final runeRot = visualTime * 0.34 + seedSlot * 0.4;
    const runeSegs = 6;
    const runeStep = (math.pi * 2.0) / runeSegs;
    final runeAlpha = clampedHp <= 0.35 ? 62 : (inCombat ? 185 : 132);
    _plusStrokePaint
      ..color = Color.fromARGB(runeAlpha, 44, 240, 255)
      ..strokeWidth = (sizePx * 0.014).clamp(1.3, 3.6);
    final runeRect = Rect.fromCenter(
      center: Offset(sbX, astroCy),
      width: outerRx * 2.0,
      height: outerRy * 2.0,
    );
    for (var s = 0; s < runeSegs; s++) {
      canvas.drawArc(runeRect, runeRot + s * runeStep + 0.14, runeStep - 0.36, false, _plusStrokePaint);
    }
    // Delicate inner dashed cyan shimmer ticks inside the rune orbit
    _plusStrokePaint
      ..color = Color.fromARGB((runeAlpha * 0.72).round(), 165, 248, 255)
      ..strokeWidth = (sizePx * 0.006).clamp(0.8, 1.8);
    final innerRuneRect = runeRect.deflate(sizePx * 0.016);
    for (var s = 0; s < 12; s++) {
      canvas.drawArc(innerRuneRect, -runeRot * 1.25 + s * (math.pi / 6.0), 0.16, false, _plusStrokePaint);
    }

    // 3 gyroscopic counter-rotating golden specular arc sweeps tracing the engraved halos
    for (var hi = 0; hi < 3; hi++) {
      final hr = sizePx * (0.192 - hi * 0.048);
      final hy = astroCy + sizePx * (0.015 - hi * 0.028);
      final tilt = math.sin(visualTime * (0.75 + hi * 0.28) + hi * 1.3) * 0.065;
      final dir = hi.isEven ? 1.0 : -1.0;
      final ang = visualTime * (0.85 + hi * 0.36) * dir + hi * 2.1;
      canvas.save();
      canvas.translate(sbX, hy);
      canvas.rotate(tilt);
      _plusStrokePaint
        ..color = Color.fromARGB(inCombat ? 175 : 112, 252, 211, 77)
        ..strokeWidth = (sizePx * 0.009).clamp(1.0, 2.4);
      final hRect = Rect.fromCenter(center: Offset.zero, width: hr * 2.0, height: hr * 1.22);
      canvas.drawArc(hRect, ang, 1.05, false, _plusStrokePaint);
      canvas.drawArc(hRect, ang + math.pi, 0.85, false, _plusStrokePaint);
      canvas.restore();
    }

    // 6. 4 Peripheral Celestial Pylon Plasma Spheres: crossed rotating gold micro-orbital rings + firing flare
    final ringRx = sizePx * 0.056;
    final ringRy = sizePx * 0.024;
    for (var p = 0; p < 4; p++) {
      final isBrokenWest = clampedHp <= 0.35 && p == 3;
      if (isBrokenWest) continue;
      final px = left + entry.pylonU[p] * sizePx;
      final py = top + entry.pylonV[p] * sizePx;
      final heat = math.max(previewOverload * (p.isEven ? 1.0 : 0.72),
          base4 >= 0 ? _pylonHeat[base4 + p] : 0.0);
      final speed = 1.65 + heat * 4.4;
      final a1 = 0.56 + math.sin(visualTime * speed + p * 1.57) * 0.32;
      final a2 = -0.58 + math.cos(visualTime * (speed * 1.18) + p * 1.1) * 0.32;
      final orbRect = Rect.fromCenter(
        center: Offset.zero,
        width: ringRx * 2.0,
        height: ringRy * 2.0,
      );

      _strokePaint
        ..color = heat > 0.15 ? const Color(0xFFFDE68A) : const Color(0xFFD4AF37)
        ..strokeWidth = (sizePx * 0.0068).clamp(0.95, 2.1);

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(a1);
      canvas.drawOval(orbRect, _strokePaint);
      canvas.restore();

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(a2);
      canvas.drawOval(orbRect, _strokePaint);
      canvas.restore();

      // Subtle orbiting bright spark bead along micro-ring A
      final beadTheta = visualTime * (speed * 1.7) + p * 1.7;
      final bx = math.cos(beadTheta) * ringRx;
      final by = math.sin(beadTheta) * ringRy;
      final ca1 = math.cos(a1);
      final sa1 = math.sin(a1);
      _plusFillPaint.color = const Color(0xDD99F6FF);
      canvas.drawCircle(
        Offset(px + bx * ca1 - by * sa1, py + bx * sa1 + by * ca1),
        (sizePx * 0.008).clamp(1.0, 2.6),
        _plusFillPaint,
      );

      // Ambient electric readiness halo (inCombat) or blazing white-cyan overload discharge flare
      final glowAlpha = inCombat ? (0.24 + heat * 0.76) : (0.12 + 0.06 * shimmer);
      if (glowAlpha > 0.04) {
        final flareR = sizePx * (0.054 + heat * 0.068);
        _plusFillPaint.color =
            Color.fromARGB((glowAlpha * 135).round().clamp(0, 225), 0, 224, 255);
        canvas.drawCircle(Offset(px, py), flareR, _plusFillPaint);
        if (heat > 0.08) {
          _plusFillPaint.color =
              Color.fromARGB((heat * 235).round().clamp(0, 255), 245, 254, 255);
          canvas.drawCircle(Offset(px, py), flareR * 0.46, _plusFillPaint);
        }
      }
    }

    return true;
  }

  /// Draws the dedicated hero 3/4 `bas_solar_icon` frame cleanly inside [bounds] (Zero-GC).
  bool drawIcon(Canvas canvas, {required Rect bounds}) {
    final img = _sheetImage;
    if (!isLoaded || img == null) return false;
    final entry = _frames['bas_solar_icon'] ?? _frames['bas_solar_intact'];
    if (entry == null) return false;
    final pad = entry.srcRect.width * 0.04;
    canvas.drawImageRect(img, entry.srcRect.deflate(pad), bounds, _spritePaint);
    return true;
  }

  /// Renders all live branched fractal voltaic arcs connecting each Celestial Pylon sphere
  /// (`pylon_n/e/s/w`) directly to its struck enemy target, plus ionization flashes, radial
  /// golden-orange thermal sparks, and translucent slate smoke plumes (strict Zero-GC).
  void renderVoltaicArcsAndImpacts(
    Canvas canvas, {
    required double cellSize,
    required SimulationWorld world,
    required Rect visibleWorldRect,
  }) {
    if ((_activeArcCount <= 0 && _activePartCount <= 0) || cellSize <= 0.1) {
      return;
    }

    // 1. Short smoke plumes underneath bright additive arcs
    if (_activePartCount > 0) {
      for (var i = 0; i < maxImpactParticles; i++) {
        if (_partActive[i] == 0 || _partKind[i] != 2) continue;
        final wx = _partWx[i];
        final wy = _partWy[i];
        final sx = wx * cellSize;
        final elev = world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
        final sy = wy * cellSize - elev - _partZCells[i] * cellSize;
        if (sx < visibleWorldRect.left - 48 ||
            sx > visibleWorldRect.right + 48 ||
            sy < visibleWorldRect.top - 48 ||
            sy > visibleWorldRect.bottom + 48) {
          continue;
        }
        final t = (_partAge[i] / _partDur[i]).clamp(0.0, 1.0);
        final r = _partSize[i] * cellSize * (0.65 + t * 0.95);
        final a = ((1.0 - t) * 112.0).round().clamp(0, 140);
        _fillPaint.color = Color.fromARGB(a, 51, 65, 85);
        canvas.drawCircle(Offset(sx, sy), r, _fillPaint);
      }
    }

    // 2. Branched fractal voltaic arcs (`#00B4FF` halo -> `#00E5FF` body -> `#FFFFFF` core)
    if (_activeArcCount > 0) {
      final baseSpanPx = 1.75 * cellSize * spanRadiusMultiplier;
      for (var i = 0; i < maxActiveArcs; i++) {
        if (_arcActive[i] == 0) continue;
        final age = _arcAgeSec[i];
        final dur = _arcDurationSec[i];
        final progress = (age / dur).clamp(0.0, 1.0);
        final fade = 1.0 - progress * progress;
        if (fade <= 0.02) continue;

        final fw = _arcFromWx[i];
        final fy = _arcFromWy[i];
        final srcElev = world.terrainElevationAtWorld(fw, fy) * cellSize * 1.45;
        final srcSlot = world.findSlotByEntityId(_arcSourceEntityId[i]);
        final srcHpRatio = (srcSlot >= 0 && world.maxHp[srcSlot] > 0)
            ? (world.hp[srcSlot] / world.maxHp[srcSlot]).clamp(0.0, 1.0)
            : 1.0;
        final pyOff = resolvePylonWorldOffset(
          _arcEmitterIndex[i],
          baseSpanPx,
          hpRatio: srcHpRatio,
        );
        final sx = fw * cellSize + pyOff.dx;
        final sy = fy * cellSize - srcElev + pyOff.dy;

        var tw = _arcToWx[i];
        var ty = _arcToWy[i];
        final tgtSlot = world.findSlotByEntityId(_arcTargetEntityId[i]);
        if (tgtSlot >= 0 && world.active[tgtSlot] != 0) {
          tw = world.posXRaw[tgtSlot] / Fix32.scaleFactor;
          ty = world.posYRaw[tgtSlot] / Fix32.scaleFactor;
        }
        final tgtElev = world.terrainElevationAtWorld(tw, ty) * cellSize * 1.45;
        final ex = tw * cellSize;
        final ey = ty * cellSize - tgtElev - cellSize * 0.34;

        final minX = math.min(sx, ex) - 36.0;
        final maxX = math.max(sx, ex) + 36.0;
        final minY = math.min(sy, ey) - 36.0;
        final maxY = math.max(sy, ey) + 36.0;
        if (maxX < visibleWorldRect.left ||
            minX > visibleWorldRect.right ||
            maxY < visibleWorldRect.top ||
            minY > visibleWorldRect.bottom) {
          continue;
        }

        final dx = ex - sx;
        final dy = ey - sy;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist < 1.0) continue;
        final nx = -dy / dist;
        final ny = dx / dist;
        final isCrit = _arcIsCrit[i] != 0;
        final frameStep = (age / 0.045).floor();
        final jitterAmp = (dist * (isCrit ? 0.095 : 0.078)).clamp(4.0, 26.0);

        _boltPath.reset();
        _branchPath.reset();
        _boltPtsX[0] = sx;
        _boltPtsY[0] = sy;
        _boltPtsX[_arcSegments] = ex;
        _boltPtsY[_arcSegments] = ey;
        _boltPath.moveTo(sx, sy);

        for (var s = 1; s < _arcSegments; s++) {
          final t = s / _arcSegments;
          final env = math.sin(t * math.pi);
          final h = _hashInt(_arcSeed[i] ^ (frameStep * 73856093) ^ (s * 19349663));
          final rnd = ((h & 0xFFFF) / 32767.5) - 1.0;
          final off = rnd * jitterAmp * env;
          final px = sx + dx * t + nx * off;
          final py = sy + dy * t + ny * off;
          _boltPtsX[s] = px;
          _boltPtsY[s] = py;
          _boltPath.lineTo(px, py);

          // Fork 2-3 vivid secondary lightning branches off mid-bolt elbows
          if (s == 4 || s == 9 || (isCrit && s == 12)) {
            final side = ((h >> 16) & 1) == 0 ? 1.0 : -1.0;
            final bLen = (0.14 + ((h >> 17) & 0xF) * 0.008) * dist;
            final midX = px + (dx / dist) * bLen * 0.48 + nx * side * bLen * 0.36;
            final midY = py + (dy / dist) * bLen * 0.48 + ny * side * bLen * 0.36;
            final endX = midX + (dx / dist) * bLen * 0.52 + nx * side * bLen * 0.46;
            final endY = midY + (dy / dist) * bLen * 0.52 + ny * side * bLen * 0.46;
            _branchPath
              ..moveTo(px, py)
              ..lineTo(midX, midY)
              ..lineTo(endX, endY);
          }
        }
        _boltPath.lineTo(ex, ey);

        final wScale = (cellSize / 28.0).clamp(0.72, 1.55) * (isCrit ? 1.22 : 1.0);

        // Pass A: Wide electric cobalt-blue additive glow
        _plusStrokePaint
          ..color = Color.fromARGB((fade * 96).round().clamp(0, 255), 0, 180, 255)
          ..strokeWidth = 8.4 * wScale;
        canvas.drawPath(_boltPath, _plusStrokePaint);

        // Pass B: Vibrant cyan bolt spine & forked branches
        _plusStrokePaint
          ..color = Color.fromARGB((fade * 218).round().clamp(0, 255), 0, 229, 255)
          ..strokeWidth = 3.8 * wScale;
        canvas.drawPath(_boltPath, _plusStrokePaint);
        _plusStrokePaint
          ..color = Color.fromARGB((fade * 172).round().clamp(0, 255), 56, 218, 255)
          ..strokeWidth = 1.9 * wScale;
        canvas.drawPath(_branchPath, _plusStrokePaint);

        // Subtle radiant golden overcharge trim on CRIT arcs near emitter & impact
        if (isCrit) {
          _plusStrokePaint
            ..color = Color.fromARGB((fade * 145).round().clamp(0, 255), 253, 224, 71)
            ..strokeWidth = 2.4 * wScale;
          canvas.drawLine(
            Offset(_boltPtsX[0], _boltPtsY[0]),
            Offset(_boltPtsX[2], _boltPtsY[2]),
            _plusStrokePaint,
          );
          canvas.drawLine(
            Offset(_boltPtsX[_arcSegments - 2], _boltPtsY[_arcSegments - 2]),
            Offset(ex, ey),
            _plusStrokePaint,
          );
        }

        // Pass C: Razor-crisp pure white voltaic core
        _plusStrokePaint
          ..color = Color.fromARGB((fade * 255).round().clamp(0, 255), 255, 255, 255)
          ..strokeWidth = 1.65 * wScale;
        canvas.drawPath(_boltPath, _plusStrokePaint);
        _plusStrokePaint.strokeWidth = 0.85 * wScale;
        canvas.drawPath(_branchPath, _plusStrokePaint);
      }
    }

    // 3. Additive impact ionization flash cores & golden-orange incandescent thermal sparks
    if (_activePartCount > 0) {
      for (var i = 0; i < maxImpactParticles; i++) {
        if (_partActive[i] == 0) continue;
        final kind = _partKind[i];
        if (kind == 2) continue;
        final wx = _partWx[i];
        final wy = _partWy[i];
        final sx = wx * cellSize;
        final elev = world.terrainElevationAtWorld(wx, wy) * cellSize * 1.45;
        final sy = wy * cellSize - elev - _partZCells[i] * cellSize;
        if (sx < visibleWorldRect.left - 48 ||
            sx > visibleWorldRect.right + 48 ||
            sy < visibleWorldRect.top - 48 ||
            sy > visibleWorldRect.bottom + 48) {
          continue;
        }
        final t = (_partAge[i] / _partDur[i]).clamp(0.0, 1.0);
        final fade = 1.0 - t;
        final isCrit = _partIsCrit[i] != 0;

        if (kind == 0) {
          final r = _partSize[i] * cellSize * (0.48 + t * 0.85);
          _plusFillPaint.color = Color.fromARGB(
            (fade * 175).round().clamp(0, 255),
            isCrit ? 120 : 0,
            224,
            255,
          );
          canvas.drawCircle(Offset(sx, sy), r, _plusFillPaint);
          _plusFillPaint.color =
              Color.fromARGB((fade * 245).round().clamp(0, 255), 255, 255, 255);
          canvas.drawCircle(Offset(sx, sy), r * 0.44, _plusFillPaint);
        } else {
          final tail = 0.042;
          final tx = sx - _partVx[i] * cellSize * tail;
          final ty = sy - (_partVy[i] - _partVz[i] * 0.72) * cellSize * tail;
          _plusStrokePaint
            ..color = Color.fromARGB(
              (fade * 240).round().clamp(0, 255),
              253,
              isCrit ? 224 : 186,
              isCrit ? 71 : 60,
            )
            ..strokeWidth = (_partSize[i] * cellSize * 0.65).clamp(1.2, 3.4);
          canvas.drawLine(Offset(tx, ty), Offset(sx, sy), _plusStrokePaint);
        }
      }
    }
  }

  static int _hashInt(int x) {
    var v = x & 0x7FFFFFFF;
    v = ((v >> 16) ^ v) * 0x45d9f3b;
    v = ((v >> 16) ^ v) * 0x45d9f3b;
    return ((v >> 16) ^ v) & 0x7FFFFFFF;
  }
}
