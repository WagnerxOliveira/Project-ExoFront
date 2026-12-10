import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'iso_volumetric_primitives.dart';

/// Typed per-hero sheet descriptor loaded from
/// `assets/atlases/sovereign_heroes_v590_manifest.json`.
class SovereignHeroSheetData {
  final String heroId;
  final String assetPath;
  final ui.Image image;
  final int frameWidth;
  final int frameHeight;
  final int cols;
  final int rows;
  final double anchorX;
  final double anchorY;

  /// Flattened `rows * cols * 4` UV hand-socket lookup table (`O(1)` Zero-GC):
  /// index `((dir * cols) + col) * 4 + [0: lx, 1: ly, 2: rx, 3: ry]`.
  final Float32List handSocketUvs;

  /// Bitmask (`1` = valid baked 3D socket for `dir * cols + col`).
  final Uint8List hasHandSocket;

  const SovereignHeroSheetData({
    required this.heroId,
    required this.assetPath,
    required this.image,
    required this.frameWidth,
    required this.frameHeight,
    required this.cols,
    required this.rows,
    required this.anchorX,
    required this.anchorY,
    required this.handSocketUvs,
    required this.hasHandSocket,
  });
}

/// High-precision `O(1)` Zero-GC 3D Blender PBR Sprite-Sheet Renderer for all 6
/// Playable Sovereigns (`hero_solar`, `hero_axiom`, `hero_cyborg`, `hero_gaia`,
/// `hero_virus`, `hero_alien`).
///
/// Combines pre-baked Blender `3.6.23` EEVEE 8-direction × 15-pose PBR frames
/// (`Idle`, `6-Frame Contrapposto Walk`, `4-Frame Dual-Arm Build`, `4-Frame [Q] Cast`)
/// with continuous `60–144 FPS` sub-frame physics:
/// - Distance-integrated stride phase (zero ice-skating / zero `5 FPS` stutter)
/// - Smooth `Walk ↔ Idle` blending (`locomotionBlend`)
/// - Velocity forward lean, turn banking, and hover/ascension micro-bob
/// - Exact 3D camera-projected `Hand.L` & `Hand.R` screen sockets for dual-arm
///   construction beams and `[Q]` power channeling!
class SovereignHeroBlenderRenderer {
  SovereignHeroBlenderRenderer._();

  static final SovereignHeroBlenderRenderer instance =
      SovereignHeroBlenderRenderer._();

  static const String manifestAssetPath =
      'assets/atlases/sovereign_heroes_v590_manifest.json';

  static const int idleCol = 0;
  static const int walkStartCol = 1;
  static const int walkFrames = 6;
  static const int buildStartCol = 7;
  static const int buildFrames = 4;
  static const int castStartCol = 11;
  static const int castFrames = 4;
  static const int totalCols = 15;
  static const int totalRows = 8;

  static const List<String> allHeroIds = <String>[
    'hero_solar',
    'hero_axiom',
    'hero_cyborg',
    'hero_gaia',
    'hero_virus',
    'hero_alien',
  ];

  // Zero-GC cached Paint and output hand-socket screen coordinates: [lx, ly, rx, ry]
  static final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  /// Screen-space `(lx, ly, rx, ry)` of the last rendered Sovereign's animated
  /// 3D `Hand.L` and `Hand.R` sockets (Zero-GC static buffer).
  static final Float64List lastHandScreenCoords = Float64List(4);
  static bool lastHandScreenCoordsValid = false;

  final Map<String, SovereignHeroSheetData> _sheets =
      <String, SovereignHeroSheetData>{};
  bool _loaded = false;
  Future<void>? _loadingFuture;

  bool get isLoaded => _loaded && _sheets.isNotEmpty;

  bool hasHero(String heroId) => _sheets.containsKey(heroId);

  SovereignHeroSheetData? sheetFor(String heroId) => _sheets[heroId];

  /// Loads all 6 Sovereign Blender 3D sprite-sheets in parallel from Flutter's
  /// asset bundle (safe on WebAssembly, Android ARM64, iOS, and Desktop).
  Future<void> preloadFromBundle() {
    if (_loaded) return Future<void>.value();
    return _loadingFuture ??= _loadWithLoader(
      readText: (path) => rootBundle.loadString(path),
      readBytes: (path) async {
        final data = await rootBundle.load(path);
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      },
    );
  }

  /// Loads all 6 sheets using custom text/byte readers (for headless tests).
  Future<void> preloadWithCustomLoader({
    required Future<String> Function(String assetPath) readText,
    required Future<Uint8List> Function(String assetPath) readBytes,
    bool forceReload = false,
  }) async {
    if (_loaded && !forceReload) return;
    _loaded = false;
    _loadingFuture = null;
    await _loadWithLoader(readText: readText, readBytes: readBytes);
  }

  Future<void> _loadWithLoader({
    required Future<String> Function(String assetPath) readText,
    required Future<Uint8List> Function(String assetPath) readBytes,
  }) async {
    try {
      final rawJson = await readText(manifestAssetPath);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final heroesMap =
          (decoded['heroes'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

      final futures = <Future<void>>[];
      for (final entry in heroesMap.entries) {
        final heroId = entry.key;
        final meta = entry.value as Map<String, dynamic>;
        futures.add(_decodeHeroSheet(heroId, meta, readBytes));
      }
      await Future.wait<void>(futures);
      _loaded = _sheets.isNotEmpty;
    } catch (_) {
      // Graceful fallback to volumetric procedural rig if sheets are unavailable
      _loaded = false;
    }
  }

  Future<void> _decodeHeroSheet(
    String heroId,
    Map<String, dynamic> meta,
    Future<Uint8List> Function(String assetPath) readBytes,
  ) async {
    final assetPath = meta['asset'] as String;
    final bytes = await readBytes(assetPath);
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();

    final cols = (meta['cols'] as num?)?.toInt() ?? totalCols;
    final rows = (meta['rows'] as num?)?.toInt() ?? totalRows;
    final fw = (meta['frameWidth'] as num?)?.toInt() ?? 128;
    final fh = (meta['frameHeight'] as num?)?.toInt() ?? 128;
    final anchorX = (meta['anchorX'] as num?)?.toDouble() ?? 0.50;
    final anchorY = (meta['anchorY'] as num?)?.toDouble() ?? 0.84;

    final uvTable = Float32List(rows * cols * 4);
    final hasMask = Uint8List(rows * cols);
    final socketsJson =
        (meta['handSockets'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    for (final sEntry in socketsJson.entries) {
      final parts = sEntry.key.split('_');
      if (parts.length != 2) continue;
      final dir = int.tryParse(parts[0]);
      final col = int.tryParse(parts[1]);
      if (dir == null || col == null) continue;
      if (dir < 0 || dir >= rows || col < 0 || col >= cols) continue;
      final coords = sEntry.value as List<dynamic>;
      if (coords.length < 4) continue;
      final cellIdx = dir * cols + col;
      final base = cellIdx * 4;
      uvTable[base] = (coords[0] as num).toDouble();
      uvTable[base + 1] = (coords[1] as num).toDouble();
      uvTable[base + 2] = (coords[2] as num).toDouble();
      uvTable[base + 3] = (coords[3] as num).toDouble();
      hasMask[cellIdx] = 1;
    }

    _sheets[heroId] = SovereignHeroSheetData(
      heroId: heroId,
      assetPath: assetPath,
      image: frame.image,
      frameWidth: fw,
      frameHeight: fh,
      cols: cols,
      rows: rows,
      anchorX: anchorX,
      anchorY: anchorY,
      handSocketUvs: uvTable,
      hasHandSocket: hasMask,
    );
  }

  /// Resolves the canonical 8-direction row (`0..7`) matching Blender's turntable
  /// (`0=E, 1=SE, 2=S, 3=SW, 4=W, 5=NW, 6=N, 7=NE`).
  static int directionRowForYaw(double yawRad) {
    final norm = ((yawRad % (2.0 * math.pi)) + (2.0 * math.pi)) % (2.0 * math.pi);
    return ((norm / (2.0 * math.pi)) * 8.0).round() & 7;
  }

  /// Resolves the exact animation column (`0..14`) from current Sovereign action state.
  static int animationColForState({
    required double stridePhase,
    required double locomotionBlend,
    required bool isConstructing,
    required double constructPhase,
    required double castProgress,
  }) {
    if (castProgress > 0.001) {
      if (castProgress < 0.22) return castStartCol; // 11: Anticipation
      if (castProgress < 0.48) return castStartCol + 1; // 12: Rising Surge
      if (castProgress < 0.78) return castStartCol + 2; // 13: Apex Release
      return castStartCol + 3; // 14: Follow-Through
    }
    if (isConstructing) {
      final norm = ((constructPhase / (2.0 * math.pi)) % 1.0 + 1.0) % 1.0;
      return buildStartCol + ((norm * buildFrames).floor() % buildFrames);
    }
    if (locomotionBlend > 0.08) {
      final norm = ((stridePhase / (2.0 * math.pi)) % 1.0 + 1.0) % 1.0;
      return walkStartCol + ((norm * walkFrames).floor() % walkFrames);
    }
    return idleCol;
  }

  /// Renders a Solo Playable Sovereign in `O(1)` Zero-GC using its sculpted
  /// Blender `3.6.23` 3D PBR sprite-sheet + continuous `60–144 FPS` kinematics,
  /// updating [lastHandScreenCoords] with the exact projected 3D hand positions!
  ///
  /// Returns `true` if rendered via Blender sheet, `false` to fall back cleanly.
  bool renderSovereignHero(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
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
    bool isConstructing = false,
    double constructPhase = 0.0,
    double castProgress = 0.0,
    bool heroHasUltimate = false,
    bool abilityReady = false,
    double shieldRatio = 0.0,
    double hpRatio = 1.0,
    int seedSlot = 0,
    bool drawGroundShadow = true,
  }) {
    final sheet = _sheets[spec.id];
    if (sheet == null) {
      lastHandScreenCoordsValid = false;
      return false;
    }

    final isHover = faction == FactionId.solarHuman ||
        faction == FactionId.axiomMachine ||
        faction == FactionId.chromeCyborg ||
        faction == FactionId.astralAlien;
    final isTitan = faction == FactionId.gaiaMonster;

    final dirRow = directionRowForYaw(yaw);
    final poseCol = animationColForState(
      stridePhase: stridePhase,
      locomotionBlend: locomotionBlend,
      isConstructing: isConstructing,
      constructPhase: constructPhase,
      castProgress: castProgress,
    );

    // Continuous 60-144 FPS micro-physics (eliminates discrete frame stepping!)
    final clampedBlend = locomotionBlend.clamp(0.0, 1.0);
    final idleBreath = math.sin(visualTime * 2.5 + seedSlot * 1.13);
    final walkBob = math.sin(stridePhase * 2.0).abs() * (isHover ? 1.4 : 2.3) * clampedBlend;

    double liftPx = isHover ? (2.8 + idleBreath * 1.65) : (idleBreath * 0.45);
    double castTilt = 0.0;
    double scalePulse = 1.0;

    if (castProgress > 0.001) {
      if (isTitan) {
        // Krag'Mora: heavy crouch-slam on apex (castProgress ~ 0.55..0.75)
        final slamCurve = math.sin(castProgress * math.pi);
        liftPx = castProgress < 0.48
            ? slamCurve * 4.5
            : -math.sin((castProgress - 0.48) * math.pi * 1.9).clamp(0.0, 1.0) * 3.8;
        scalePulse = 1.0 + slamCurve * 0.07;
      } else {
        // Sovereign Ascension lift during [Q] Power Cast
        final ascend = math.sin(castProgress * math.pi);
        liftPx += ascend * 8.5;
        scalePulse = 1.0 + ascend * 0.055;
      }
      castTilt = math.sin(castProgress * math.pi * 2.0) * 0.035;
    } else if (isConstructing) {
      liftPx += math.sin(constructPhase * 2.0) * 1.1;
    } else {
      liftPx += walkBob;
    }

    // Subtle velocity forward lean + banking when turning!
    final facingX = math.cos(yaw);
    final forwardLeanRad = facingX * 0.055 * clampedBlend;
    final bankRad = turnBank.clamp(-0.14, 0.14) * 0.55;
    final totalTiltRad = forwardLeanRad + bankRad + castTilt;

    // Heroic RTS screen footprint (slightly larger for Krag'Mora titan stature!)
    final spriteHeight = radius * (isTitan ? 4.35 : 4.05) * scalePulse;
    final spriteWidth = spriteHeight * (sheet.frameWidth / sheet.frameHeight);

    // 1. Ground contact shadow + faction hover ring + [Q] Power Cast shockwave aura
    if (drawGroundShadow) {
      final shadowScale = (1.0 - (liftPx / 38.0)).clamp(0.70, 1.08);
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy + 1.0,
        width: radius * (isTitan ? 2.20 : 1.85) * shadowScale,
        depth: radius * (isTitan ? 1.85 : 1.55) * shadowScale,
        altitudeZ: math.max(0.0, liftPx * 0.45),
        alpha: 0.42,
      );
    }

    // Subtle hover propulsion / ability-ready ground halo
    if (isHover || abilityReady || castProgress > 0.001) {
      final pulse = 0.5 + 0.5 * math.sin(visualTime * 4.2 + seedSlot);
      final ringW = radius * (castProgress > 0.001 ? (2.2 + castProgress * 2.6) : 1.95);
      final ringH = ringW * Iso3D.tiltY;
      final ringAlpha = castProgress > 0.001
          ? (0.72 * (1.0 - castProgress * 0.55)).clamp(0.18, 0.78)
          : (abilityReady ? 0.24 + pulse * 0.14 : 0.14 + pulse * 0.06);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy + 1.0), width: ringW, height: ringH),
        Iso3D.withAlpha(accent, ringAlpha),
        castProgress > 0.001 ? 2.4 : 1.25,
      );
      if (castProgress > 0.28 && castProgress < 0.88) {
        final waveT = ((castProgress - 0.28) / 0.60).clamp(0.0, 1.0);
        final waveW = radius * (1.8 + waveT * 4.4);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy + 1.0),
            width: waveW,
            height: waveW * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(primary, (1.0 - waveT) * 0.75),
          2.6 * (1.0 - waveT * 0.5),
        );
      }
    }

    // 2. Supreme Weapon Ω radiant back-halo (when hero has forged their Ultimate!)
    if (heroHasUltimate) {
      final haloCenter = Offset(cx, cy - spriteHeight * 0.44 - liftPx);
      final haloR = radius * 1.48;
      Iso3D.strokeArc(
        canvas,
        Rect.fromCircle(center: haloCenter, radius: haloR),
        visualTime * 2.1,
        math.pi * 1.35,
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.76),
        2.2,
      );
      Iso3D.strokeArc(
        canvas,
        Rect.fromCircle(center: haloCenter, radius: haloR * 0.84),
        -visualTime * 2.8,
        math.pi * 1.15,
        Iso3D.withAlpha(accent, 0.68),
        1.6,
      );
    }

    // 3. Draw exact Blender 3D PBR Sprite Frame (`O(1)` Rect crop, zero allocation!)
    final srcRect = Rect.fromLTWH(
      (poseCol * sheet.frameWidth).toDouble(),
      (dirRow * sheet.frameHeight).toDouble(),
      sheet.frameWidth.toDouble(),
      sheet.frameHeight.toDouble(),
    );
    final pivotX = cx;
    final pivotY = cy - liftPx;
    final dstLeft = -spriteWidth * sheet.anchorX;
    final dstTop = -spriteHeight * sheet.anchorY;
    final dstRect = Rect.fromLTWH(dstLeft, dstTop, spriteWidth, spriteHeight);

    canvas.save();
    canvas.translate(pivotX, pivotY);
    if (totalTiltRad.abs() > 0.002) {
      canvas.rotate(totalTiltRad);
    }
    canvas.drawImageRect(sheet.image, srcRect, dstRect, _spritePaint);
    canvas.restore();

    // 4. Compute exact animated 3D Hand.L & Hand.R screen coordinates for Build & Cast VFX!
    final cellIdx = dirRow * sheet.cols + poseCol;
    double lx, ly, rx, ry;
    if (sheet.hasHandSocket[cellIdx] != 0) {
      final base = cellIdx * 4;
      final uL = sheet.handSocketUvs[base];
      final vL = sheet.handSocketUvs[base + 1];
      final uR = sheet.handSocketUvs[base + 2];
      final vR = sheet.handSocketUvs[base + 3];
      final locLx = dstLeft + uL * spriteWidth;
      final locLy = dstTop + vL * spriteHeight;
      final locRx = dstLeft + uR * spriteWidth;
      final locRy = dstTop + vR * spriteHeight;
      final cosT = math.cos(totalTiltRad);
      final sinT = math.sin(totalTiltRad);
      lx = pivotX + (locLx * cosT - locLy * sinT);
      ly = pivotY + (locLx * sinT + locLy * cosT);
      rx = pivotX + (locRx * cosT - locRy * sinT);
      ry = pivotY + (locRx * sinT + locRy * cosT);
    } else {
      // Fallback approximate forward gauntlets for Idle/Walk frames
      final fx = math.cos(yaw) * radius * 0.65;
      final fy = math.sin(yaw) * radius * 0.35;
      lx = pivotX + fx - 4.0;
      ly = pivotY - spriteHeight * 0.42 + fy;
      rx = pivotX + fx + 4.0;
      ry = pivotY - spriteHeight * 0.42 + fy;
    }
    lastHandScreenCoords[0] = lx;
    lastHandScreenCoords[1] = ly;
    lastHandScreenCoords[2] = rx;
    lastHandScreenCoords[3] = ry;
    lastHandScreenCoordsValid = true;

    // 5. Animated Hand Energy Orbs during Construction or [Q] Power Cast!
    if (isConstructing || castProgress > 0.001) {
      final orbR = castProgress > 0.001
          ? (3.2 + math.sin(castProgress * math.pi) * 4.5)
          : (2.4 + 0.9 * math.sin(constructPhase * 3.0).abs());
      final leftPt = Offset(lx, ly);
      final rightPt = Offset(rx, ry);
      Iso3D.fillCircle(canvas, leftPt, orbR * 1.75, Iso3D.withAlpha(primary, 0.38));
      Iso3D.fillCircle(canvas, leftPt, orbR, Iso3D.withAlpha(accent, 0.88));
      Iso3D.fillCircle(canvas, leftPt, orbR * 0.46, Colors.white);
      Iso3D.fillCircle(canvas, rightPt, orbR * 1.75, Iso3D.withAlpha(primary, 0.38));
      Iso3D.fillCircle(canvas, rightPt, orbR, Iso3D.withAlpha(accent, 0.88));
      Iso3D.fillCircle(canvas, rightPt, orbR * 0.46, Colors.white);
      // Channeling energy arc between hands during [Q] Anticipation/Surge!
      if (castProgress > 0.08 && castProgress < 0.62) {
        Iso3D.drawLineRound(
          canvas,
          leftPt,
          rightPt,
          Iso3D.withAlpha(accent, 0.72),
          2.1,
        );
        Iso3D.drawLineButt(canvas, leftPt, rightPt, Colors.white, 0.9);
      }
    }

    // 6. Subtle ground-plane shield resonance ring (no torso-clipping yellow bubble!) & Battle Damage
    if (shieldRatio > 0.05) {
      final sRingW = radius * 2.18;
      final sRingH = sRingW * Iso3D.tiltY;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy + 1.0), width: sRingW, height: sRingH),
        Iso3D.withAlpha(const Color(0xFF38BDF8), (0.18 + 0.22 * shieldRatio).clamp(0.12, 0.40)),
        1.15,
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
