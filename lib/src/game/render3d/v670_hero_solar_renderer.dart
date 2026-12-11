import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'iso_volumetric_primitives.dart';
import 'sovereign_hero_blender_renderer.dart';

/// Dedicated `O(1)` Zero-GC Blender `3.6.23` EEVEE PBR renderer exclusively for
/// **Sovereign Aurélio Vance (`SOLO • hero_solar`, `solarHuman`)** (`v6.7.0+45`).
///
/// Consumes 2 GPU-safe `2560x2048` (`10x8 @ 256x256` BOX-premul SSAA) sheets:
///   - `hero_solar_v670_loco_sheet.png`: Cols `0..3` Hover Idle, Cols `4..9` Hover Glide (20° lean)
///   - `hero_solar_v670_action_sheet.png`: Cols `0..1` Primary Attack, Cols `2..5` Dual-Arm Build, Cols `6..9` [Q] Cast
///
/// Preserves the other 5 Sovereign Heroes (`hero_axiom`, `hero_cyborg`, `hero_alien`,
/// `hero_gaia`, `hero_virus`), mounted forms, and `TacticalRangeDecalRenderer` 100% intact.
class V670HeroSolarRenderer {
  V670HeroSolarRenderer._();

  static final V670HeroSolarRenderer instance = V670HeroSolarRenderer._();

  static const String specId = 'hero_solar';
  static const String manifestAssetPath =
      'assets/atlases/v670/hero_solar_v670_manifest.json';
  static const String locoSheetAssetPath =
      'assets/atlases/v670/hero_solar_v670_loco_sheet.png';
  static const String actionSheetAssetPath =
      'assets/atlases/v670/hero_solar_v670_action_sheet.png';

  static const int cols = 10;
  static const int rows = 8;
  static const int frameSize = 256;
  static const int idleCols = 4;
  static const int glideStartCol = 4;
  static const int glideCols = 6;
  static const int attackStartCol = 0;
  static const int attackCols = 2;
  static const int buildStartCol = 2;
  static const int buildCols = 4;
  static const int castStartCol = 6;
  static const int castCols = 4;
  static const int totalPosesPerDir = 20;

  /// Autonomous gyroscopic rotation speed of the floating solar crown (15 deg/s).
  static const double crownSpinRadPerSec = math.pi / 12.0;

  /// Fixed-capacity Zero-GC particle ring buffer for floating photonic cape solar embers.
  static const int maxEmbers = 40;

  // Cached Paint instances (Zero-GC per frame).
  static final Paint _spriteMedPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  static final Paint _spriteHighPaint = Paint()
    ..filterQuality = FilterQuality.high
    ..isAntiAlias = true;

  ui.Image? _locoImage;
  ui.Image? _actionImage;
  bool _isLoading = false;
  Future<void>? _loadFuture;

  double _anchorX = 0.50;
  double _anchorY = 0.857;
  double _orthoScale = 3.04;
  Map<String, dynamic> _rigAudit = const <String, dynamic>{};

  // Flattened O(1) UV lookup tables indexed by cellIdx = dirRow * 20 + poseSlot:
  // poseSlot 0..9 = loco cols 0..9, poseSlot 10..19 = action cols 0..9.
  final Float32List _handUvs = Float32List(rows * totalPosesPerDir * 4);
  final Float32List _crownUvs = Float32List(rows * totalPosesPerDir * 2);
  final Float32List _coreUvs = Float32List(rows * totalPosesPerDir * 2);
  final Float32List _capeTailUvs = Float32List(rows * totalPosesPerDir * 6);
  final Uint8List _hasPoseMeta = Uint8List(rows * totalPosesPerDir);

  // Zero-GC fixed 40-slot cape ember pool (offsets normalized relative to frame spriteHeight).
  final Uint8List _emberActive = Uint8List(maxEmbers);
  final Int32List _emberSlotSeed = Int32List(maxEmbers);
  final Uint8List _emberIsGold = Uint8List(maxEmbers);
  final Float32List _emberDu = Float32List(maxEmbers);
  final Float32List _emberDv = Float32List(maxEmbers);
  final Float32List _emberVu = Float32List(maxEmbers);
  final Float32List _emberVv = Float32List(maxEmbers);
  final Float32List _emberAge = Float32List(maxEmbers);
  final Float32List _emberDur = Float32List(maxEmbers);
  final Float32List _emberSize = Float32List(maxEmbers);
  int _emberHead = 0;
  int _activeEmberCount = 0;
  final Float64List _lastEmberEmitBySlot = Float64List(8)..fillRange(0, 8, -10.0);

  bool get isLoaded => _locoImage != null && _actionImage != null;
  double get anchorX => _anchorX;
  double get anchorY => _anchorY;
  double get orthoScale => _orthoScale;
  int get activeEmberCount => _activeEmberCount;
  Map<String, dynamic> get rigAudit => _rigAudit;

  ui.Image? get locoImage => _locoImage;
  ui.Image? get actionImage => _actionImage;

  void clearDynamicState() {
    _emberActive.fillRange(0, maxEmbers, 0);
    _emberHead = 0;
    _activeEmberCount = 0;
    _lastEmberEmitBySlot.fillRange(0, 8, -10.0);
  }

  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    if (_isLoading && _loadFuture != null) return _loadFuture!;
    _isLoading = true;
    _loadFuture = _loadWithLoader(
      readText: (path) => rootBundle.loadString(path),
      readBytes: (path) async {
        final data = await rootBundle.load(path);
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      },
    );
    return _loadFuture!;
  }

  Future<void> preloadWithCustomLoader({
    required Future<String> Function(String assetPath) readText,
    required Future<Uint8List> Function(String assetPath) readBytes,
    bool forceReload = false,
  }) async {
    if (isLoaded && !forceReload) return;
    _isLoading = true;
    _loadFuture = _loadWithLoader(readText: readText, readBytes: readBytes);
    await _loadFuture;
  }

  Future<void> _loadWithLoader({
    required Future<String> Function(String assetPath) readText,
    required Future<Uint8List> Function(String assetPath) readBytes,
  }) async {
    try {
      final rawJson = await readText(manifestAssetPath);
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final locoPath = (map['locoAsset'] as String?) ?? locoSheetAssetPath;
      final actionPath = (map['actionAsset'] as String?) ?? actionSheetAssetPath;

      final results = await Future.wait<Uint8List>(<Future<Uint8List>>[
        readBytes(locoPath),
        readBytes(actionPath),
      ]);

      final locoCodec = await ui.instantiateImageCodec(results[0]);
      final locoFrame = await locoCodec.getNextFrame();
      locoCodec.dispose();

      final actionCodec = await ui.instantiateImageCodec(results[1]);
      final actionFrame = await actionCodec.getNextFrame();
      actionCodec.dispose();

      _anchorX = (map['anchorX'] as num?)?.toDouble() ?? 0.50;
      _anchorY = (map['anchorY'] as num?)?.toDouble() ?? 0.857;
      _orthoScale = (map['orthoScale'] as num?)?.toDouble() ?? 3.04;
      _rigAudit = Map<String, dynamic>.unmodifiable(
        (map['rigAudit'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
      );

      _hasPoseMeta.fillRange(0, rows * totalPosesPerDir, 0);
      final handMap =
          (map['handSockets'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      final crownMap =
          (map['crownSockets'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      final coreMap =
          (map['coreSockets'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      final capeMap =
          (map['capeTailSockets'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

      for (var row = 0; row < rows; row++) {
        for (var col = 0; col < cols; col++) {
          _ingestPoseMeta(
            row: row,
            poseSlot: col,
            key: 'loco_${row}_$col',
            handMap: handMap,
            crownMap: crownMap,
            coreMap: coreMap,
            capeMap: capeMap,
          );
          _ingestPoseMeta(
            row: row,
            poseSlot: cols + col,
            key: 'action_${row}_$col',
            handMap: handMap,
            crownMap: crownMap,
            coreMap: coreMap,
            capeMap: capeMap,
          );
        }
      }

      _locoImage = locoFrame.image;
      _actionImage = actionFrame.image;
    } catch (_) {
      _locoImage = null;
      _actionImage = null;
    } finally {
      _isLoading = false;
    }
  }

  void _ingestPoseMeta({
    required int row,
    required int poseSlot,
    required String key,
    required Map<String, dynamic> handMap,
    required Map<String, dynamic> crownMap,
    required Map<String, dynamic> coreMap,
    required Map<String, dynamic> capeMap,
  }) {
    final idx = row * totalPosesPerDir + poseSlot;
    final h = handMap[key] as List<dynamic>?;
    final cr = crownMap[key] as List<dynamic>?;
    final co = coreMap[key] as List<dynamic>?;
    final cp = capeMap[key] as List<dynamic>?;
    if (h == null || h.length < 4) return;
    _hasPoseMeta[idx] = 1;
    final hb = idx * 4;
    _handUvs[hb] = (h[0] as num).toDouble();
    _handUvs[hb + 1] = (h[1] as num).toDouble();
    _handUvs[hb + 2] = (h[2] as num).toDouble();
    _handUvs[hb + 3] = (h[3] as num).toDouble();

    final cb = idx * 2;
    if (cr != null && cr.length >= 2) {
      _crownUvs[cb] = (cr[0] as num).toDouble();
      _crownUvs[cb + 1] = (cr[1] as num).toDouble();
    } else {
      _crownUvs[cb] = 0.50;
      _crownUvs[cb + 1] = 0.19;
    }
    if (co != null && co.length >= 2) {
      _coreUvs[cb] = (co[0] as num).toDouble();
      _coreUvs[cb + 1] = (co[1] as num).toDouble();
    } else {
      _coreUvs[cb] = 0.50;
      _coreUvs[cb + 1] = 0.42;
    }

    final cpb = idx * 6;
    if (cp != null && cp.length >= 6) {
      for (var k = 0; k < 6; k++) {
        _capeTailUvs[cpb + k] = (cp[k] as num).toDouble();
      }
    } else {
      _capeTailUvs[cpb] = 0.42;
      _capeTailUvs[cpb + 1] = 0.72;
      _capeTailUvs[cpb + 2] = 0.50;
      _capeTailUvs[cpb + 3] = 0.73;
      _capeTailUvs[cpb + 4] = 0.58;
      _capeTailUvs[cpb + 5] = 0.72;
    }
  }

  /// Advances the Zero-GC solar ember particle ring buffer in O(maxEmbers).
  void update(double dt) {
    if (_activeEmberCount == 0 || dt <= 0.0) return;
    var alive = 0;
    for (var i = 0; i < maxEmbers; i++) {
      if (_emberActive[i] == 0) continue;
      final age = _emberAge[i] + dt;
      if (age >= _emberDur[i]) {
        _emberActive[i] = 0;
        continue;
      }
      _emberAge[i] = age;
      _emberDu[i] += _emberVu[i] * dt;
      _emberDv[i] += _emberVv[i] * dt;
      alive++;
    }
    _activeEmberCount = alive;
  }

  void _spawnEmber({
    required int seedSlot,
    required double u,
    required double v,
    required double vu,
    required double vv,
    required double dur,
    required double size,
    required bool isGold,
  }) {
    final slot = _emberHead;
    _emberHead = (_emberHead + 1) % maxEmbers;
    if (_emberActive[slot] == 0) {
      _activeEmberCount++;
    }
    _emberActive[slot] = 1;
    _emberSlotSeed[slot] = seedSlot;
    _emberIsGold[slot] = isGold ? 1 : 0;
    _emberDu[slot] = u;
    _emberDv[slot] = v;
    _emberVu[slot] = vu;
    _emberVv[slot] = vv;
    _emberAge[slot] = 0.0;
    _emberDur[slot] = dur;
    _emberSize[slot] = size;
  }

  /// Renders **Sovereign Aurélio Vance (`hero_solar • SOLO`)** with 54+13 bone
  /// Hover Kinematics (`60–144 FPS`), grounded shadow, 15°/s gyro crown glint,
  /// solar embers, and exact `Hand.L`/`Hand.R` socket synchronization.
  bool renderHeroSolar(
    Canvas canvas, {
    required GameObjectSpec spec,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    double stridePhase = 0.0,
    double locomotionBlend = 0.0,
    double turnBank = 0.0,
    bool isFiring = false,
    double recoilProgress = 0.0,
    bool isConstructing = false,
    double constructPhase = 0.0,
    double castProgress = 0.0,
    bool heroHasUltimate = false,
    bool abilityReady = false,
    double shieldRatio = 0.0,
    double hpRatio = 1.0,
    int seedSlot = 0,
    bool drawGroundShadow = true,
    bool highQualityPreview = false,
  }) {
    if (spec.id != specId || _locoImage == null || _actionImage == null) {
      return false;
    }

    final dirRow = SovereignHeroBlenderRenderer.directionRowForYaw(yaw);
    final clampedBlend = locomotionBlend.clamp(0.0, 1.0);

    // Select exact sheet & column matching action priority:
    // Cast [Q] -> Dual-Arm Build -> Primary Attack -> Hover Glide -> Hover Idle
    bool useActionSheet = false;
    int col = 0;
    if (castProgress > 0.001) {
      useActionSheet = true;
      if (castProgress < 0.22) {
        col = castStartCol;
      } else if (castProgress < 0.50) {
        col = castStartCol + 1;
      } else if (castProgress < 0.80) {
        col = castStartCol + 2;
      } else {
        col = castStartCol + 3;
      }
    } else if (isConstructing) {
      useActionSheet = true;
      final norm = ((constructPhase / (2.0 * math.pi)) % 1.0 + 1.0) % 1.0;
      col = buildStartCol + ((norm * buildCols).floor() % buildCols);
    } else if (isFiring || recoilProgress > 0.08) {
      useActionSheet = true;
      col = (isFiring && recoilProgress < 0.45) ? attackStartCol + 1 : attackStartCol;
    } else if (clampedBlend > 0.14) {
      final norm = ((stridePhase / (2.0 * math.pi)) % 1.0 + 1.0) % 1.0;
      col = glideStartCol + ((norm * glideCols).floor() % glideCols);
    } else {
      final idlePhase = ((visualTime * 0.85 + seedSlot * 0.25) % 1.0 + 1.0) % 1.0;
      col = (idlePhase * idleCols).floor() % idleCols;
    }

    final image = useActionSheet ? _actionImage! : _locoImage!;
    final poseSlot = useActionSheet ? (cols + col) : col;
    final cellIdx = dirRow * totalPosesPerDir + poseSlot;

    // Continuous 60-144 FPS Hover Physics synced smoothly to Idle wave (no anchor pop!)
    final hoverOsc = math.sin(visualTime * 2.6 + seedSlot * 1.13);
    double liftPx = 2.4 + hoverOsc * 1.45;
    double scalePulse = 1.0;
    double bankTiltRad = 0.0;

    if (castProgress > 0.001) {
      final ascend = math.sin(castProgress * math.pi);
      liftPx += ascend * math.max(9.5, radius * 0.48);
      scalePulse = 1.0 + ascend * 0.075;
      bankTiltRad = math.sin(castProgress * math.pi * 2.0) * 0.032;
    } else {
      // Blender Glide frames already hold true 3D 20° pitch -> apply ONLY subtle banking!
      bankTiltRad = (turnBank.clamp(-0.14, 0.14) * 0.27);
    }

    // Calibrate scale factor cleanly from Blender ortho_scale relative to canonical v590 framing
    final scaleComp = _orthoScale / 2.58;
    final spriteHeight = radius * 3.88 * scaleComp * scalePulse;
    final spriteWidth = spriteHeight;

    // 1. Anchored Ground Shadow + Discreet Levitation Ring at bone_root_ground (Z = 0.0)
    if (drawGroundShadow) {
      final shadowScale = (1.0 - (liftPx / 42.0)).clamp(0.74, 1.05);
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy + 1.0,
        width: radius * 1.82 * shadowScale,
        depth: radius * 1.52 * shadowScale,
        altitudeZ: math.max(0.0, liftPx * 0.45),
        alpha: 0.40,
      );
    }

    if (abilityReady || castProgress > 0.001) {
      final pulse = 0.5 + 0.5 * math.sin(visualTime * 4.0 + seedSlot);
      final ringW = radius * (castProgress > 0.001 ? (2.1 + castProgress * 2.4) : 1.88);
      final ringH = ringW * Iso3D.tiltY;
      final ringAlpha = castProgress > 0.001
          ? (0.62 * (1.0 - castProgress * 0.55)).clamp(0.16, 0.65)
          : (0.14 + pulse * 0.06);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy + 1.0), width: ringW, height: ringH),
        Iso3D.withAlpha(accent, ringAlpha),
        castProgress > 0.001 ? 1.9 : 1.0,
      );
      if (castProgress > 0.28 && castProgress < 0.88) {
        final waveT = ((castProgress - 0.28) / 0.60).clamp(0.0, 1.0);
        final waveW = radius * (1.8 + waveT * 4.2);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy + 1.0),
            width: waveW,
            height: waveW * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(primary, (1.0 - waveT) * 0.68),
          2.2 * (1.0 - waveT * 0.5),
        );
      }
    }

    // 2. Supreme Weapon Ω radiant back-halo when forged
    if (heroHasUltimate) {
      final haloCenter = Offset(cx, cy - spriteHeight * 0.44 - liftPx);
      final haloR = radius * 1.42;
      Iso3D.strokeArc(
        canvas,
        Rect.fromCircle(center: haloCenter, radius: haloR),
        visualTime * 2.1,
        math.pi * 1.35,
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.72),
        2.0,
      );
      Iso3D.strokeArc(
        canvas,
        Rect.fromCircle(center: haloCenter, radius: haloR * 0.84),
        -visualTime * 2.8,
        math.pi * 1.15,
        Iso3D.withAlpha(accent, 0.62),
        1.45,
      );
    }

    // 3. Draw Blender 3.6.23 256x256 SSAA Sprite Frame (O(1) Rect crop, Zero-GC!)
    final srcRect = Rect.fromLTWH(
      (col * frameSize).toDouble(),
      (dirRow * frameSize).toDouble(),
      frameSize.toDouble(),
      frameSize.toDouble(),
    );
    final pivotX = cx;
    final pivotY = cy - liftPx;
    final dstLeft = -spriteWidth * _anchorX;
    final dstTop = -spriteHeight * _anchorY;
    final dstRect = Rect.fromLTWH(dstLeft, dstTop, spriteWidth, spriteHeight);

    canvas.save();
    canvas.translate(pivotX, pivotY);
    if (bankTiltRad.abs() > 0.002) {
      canvas.rotate(bankTiltRad);
    }
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      highQualityPreview ? _spriteHighPaint : _spriteMedPaint,
    );
    canvas.restore();

    final cosT = math.cos(bankTiltRad);
    final sinT = math.sin(bankTiltRad);

    double xformX(double u, double v) {
      final lx = dstLeft + u * spriteWidth;
      final ly = dstTop + v * spriteHeight;
      return pivotX + (lx * cosT - ly * sinT);
    }

    double xformY(double u, double v) {
      final lx = dstLeft + u * spriteWidth;
      final ly = dstTop + v * spriteHeight;
      return pivotY + (lx * sinT + ly * cosT);
    }

    // 4. Sync exact 3D Hand.L & Hand.R sockets for dual-arm build beams & channeling VFX
    final hasMeta = _hasPoseMeta[cellIdx] != 0;
    final hb = cellIdx * 4;
    final lx = hasMeta ? xformX(_handUvs[hb], _handUvs[hb + 1]) : pivotX - radius * 0.35;
    final ly = hasMeta ? xformY(_handUvs[hb], _handUvs[hb + 1]) : pivotY - spriteHeight * 0.44;
    final rx = hasMeta ? xformX(_handUvs[hb + 2], _handUvs[hb + 3]) : pivotX + radius * 0.35;
    final ry = hasMeta ? xformY(_handUvs[hb + 2], _handUvs[hb + 3]) : pivotY - spriteHeight * 0.44;
    SovereignHeroBlenderRenderer.lastHandScreenCoords[0] = lx;
    SovereignHeroBlenderRenderer.lastHandScreenCoords[1] = ly;
    SovereignHeroBlenderRenderer.lastHandScreenCoords[2] = rx;
    SovereignHeroBlenderRenderer.lastHandScreenCoords[3] = ry;
    SovereignHeroBlenderRenderer.lastHandScreenCoordsValid = true;

    // 5. Continuous 15 deg/s gyroscopic glint halo around projected Floating Crown
    final crIdx = cellIdx * 2;
    final crownX = hasMeta ? xformX(_crownUvs[crIdx], _crownUvs[crIdx + 1]) : pivotX;
    final crownY = hasMeta ? xformY(_crownUvs[crIdx], _crownUvs[crIdx + 1]) : pivotY - spriteHeight * 0.72;
    final crownGyroAngle =
        visualTime * crownSpinRadPerSec * (castProgress > 0.001 ? 3.2 : 1.0) +
            seedSlot * 0.9;
    final crownGlowR = radius * (castProgress > 0.001 ? 0.62 : 0.48);
    Iso3D.strokeArc(
      canvas,
      Rect.fromCenter(
        center: Offset(crownX, crownY - radius * 0.14),
        width: crownGlowR * 2.0,
        height: crownGlowR * 2.0 * Iso3D.tiltY,
      ),
      crownGyroAngle,
      math.pi * (castProgress > 0.001 ? 1.35 : 0.82),
      Iso3D.withAlpha(
        const Color(0xFFFDE047),
        castProgress > 0.001 ? 0.72 : 0.24,
      ),
      castProgress > 0.001 ? 1.65 : 1.15,
    );
    if (castProgress > 0.001) {
      Iso3D.strokeArc(
        canvas,
        Rect.fromCenter(
          center: Offset(crownX, crownY - radius * 0.14),
          width: crownGlowR * 1.55,
          height: crownGlowR * 1.55 * Iso3D.tiltY,
        ),
        -crownGyroAngle * 1.4,
        math.pi * 1.15,
        Iso3D.withAlpha(const Color(0xFF00F0FF), 0.58),
        1.25,
      );
    }

    // 6. Photonic Core flare during Attack / [Q] Cast
    if (isFiring || castProgress > 0.001) {
      final coreX = hasMeta ? xformX(_coreUvs[crIdx], _coreUvs[crIdx + 1]) : pivotX;
      final coreY = hasMeta ? xformY(_coreUvs[crIdx], _coreUvs[crIdx + 1]) : pivotY - spriteHeight * 0.46;
      final corePt = Offset(coreX, coreY);
      final flareAlpha = castProgress > 0.001
          ? (0.45 * math.sin(castProgress * math.pi)).clamp(0.08, 0.48)
          : 0.34;
      Iso3D.fillCircle(canvas, corePt, radius * 0.26, Iso3D.withAlpha(accent, flareAlpha));
      Iso3D.fillCircle(canvas, corePt, radius * 0.10, Iso3D.withAlpha(Colors.white, flareAlpha));
    }

    // 7. Zero-GC Photonic Cape Solar Embers spawned cleanly at tail sockets (mirror-match safe)
    final slotKey = seedSlot & 7;
    final emitInterval = (castProgress > 0.001 || clampedBlend > 0.20) ? 0.065 : 0.14;
    if (!highQualityPreview &&
        (visualTime - _lastEmberEmitBySlot[slotKey]).abs() > emitInterval) {
      _lastEmberEmitBySlot[slotKey] = visualTime;
      final cpIdx = cellIdx * 6;
      final tailSel = (_emberHead % 3) * 2;
      final eu = hasMeta ? _capeTailUvs[cpIdx + tailSel] : 0.50;
      final ev = hasMeta ? _capeTailUvs[cpIdx + tailSel + 1] : 0.72;
      final driftU = (math.sin(visualTime * 7.3 + _emberHead) * 0.06) - math.cos(yaw) * 0.10 * clampedBlend;
      final driftV = -0.14 - math.sin(yaw) * 0.06 * clampedBlend;
      _spawnEmber(
        seedSlot: seedSlot,
        u: eu,
        v: ev,
        vu: driftU,
        vv: driftV,
        dur: castProgress > 0.001 ? 0.65 : 0.48,
        size: castProgress > 0.001 ? 2.1 : 1.45,
        isGold: (_emberHead & 1) == 0,
      );
    }

    if (_activeEmberCount > 0) {
      for (var i = 0; i < maxEmbers; i++) {
        if (_emberActive[i] == 0 || _emberSlotSeed[i] != seedSlot) continue;
        final tNorm = (_emberAge[i] / _emberDur[i]).clamp(0.0, 1.0);
        final ex = xformX(_emberDu[i], _emberDv[i]);
        final ey = xformY(_emberDu[i], _emberDv[i]);
        final colEmber = _emberIsGold[i] != 0
            ? const Color(0xFFFFF3BF)
            : const Color(0xFF38F2FF);
        Iso3D.fillCircle(
          canvas,
          Offset(ex, ey),
          _emberSize[i] * (1.0 - tNorm * 0.45),
          Iso3D.withAlpha(colEmber, (1.0 - tNorm) * 0.80),
        );
      }
    }

    // 8. Animated Hand Energy Orbs during Construction, Primary Attack or [Q] Cast
    if (isConstructing || castProgress > 0.001 || isFiring) {
      final orbR = castProgress > 0.001
          ? (3.0 + math.sin(castProgress * math.pi) * 4.2)
          : isConstructing
              ? (2.2 + 0.85 * math.sin(constructPhase * 3.0).abs())
              : 2.3;
      final leftPt = Offset(lx, ly);
      final rightPt = Offset(rx, ry);
      if (isConstructing || castProgress > 0.001) {
        Iso3D.fillCircle(canvas, leftPt, orbR * 1.7, Iso3D.withAlpha(primary, 0.34));
        Iso3D.fillCircle(canvas, leftPt, orbR, Iso3D.withAlpha(accent, 0.86));
        Iso3D.fillCircle(canvas, leftPt, orbR * 0.44, Colors.white);
      }
      Iso3D.fillCircle(canvas, rightPt, orbR * 1.7, Iso3D.withAlpha(primary, 0.34));
      Iso3D.fillCircle(canvas, rightPt, orbR, Iso3D.withAlpha(accent, 0.86));
      Iso3D.fillCircle(canvas, rightPt, orbR * 0.44, Colors.white);

      if (castProgress > 0.08 && castProgress < 0.62) {
        Iso3D.drawLineRound(canvas, leftPt, rightPt, Iso3D.withAlpha(accent, 0.68), 1.9);
        Iso3D.drawLineButt(canvas, leftPt, rightPt, Colors.white, 0.85);
      }
    }

    // 9. Discreet ground-plane shield resonance ring & Battle Damage
    if (shieldRatio > 0.05) {
      final sRingW = radius * 2.08;
      final sRingH = sRingW * Iso3D.tiltY;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy + 1.0), width: sRingW, height: sRingH),
        Iso3D.withAlpha(const Color(0xFF38BDF8), (0.15 + 0.18 * shieldRatio).clamp(0.10, 0.34)),
        1.05,
      );
    }
    if (hpRatio < 0.65) {
      Iso3D.drawBattleDamage3D(
        canvas,
        cx: cx,
        cy: cy,
        zRoof: spriteHeight * 0.46 + liftPx,
        radius: radius * 0.90,
        hpRatio: hpRatio,
        visualTime: visualTime,
        seedSlot: seedSlot,
      );
    }

    return true;
  }
}
