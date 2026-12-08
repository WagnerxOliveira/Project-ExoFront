import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'astral_skeletal_kinematics_dp.dart';
import 'axiom_skeletal_kinematics.dart';
import 'cyborg_skeletal_rig_3d.dart';
import 'gaia_feral_skeleton_rig.dart';
import 'iso_volumetric_primitives.dart';
import 'phage_omega_skeleton_rig.dart';
import 'solar_skeletal_rig.dart';

/// Immutable typed sprite metadata entry parsed from `assets/atlases/hd_atlas_manifest.json`.
class HdAtlasSpriteEntry {
  final String key;
  final String atlasName;
  final String faction;
  final int x;
  final int y;
  final int w;
  final int h;
  final double u0;
  final double v0;
  final double u1;
  final double v1;
  final double anchorX;
  final double anchorY;
  final double cellScale;
  final bool facesLeftByDefault;
  final double muzzleX;
  final double muzzleY;
  final double pivotX;
  final double pivotY;

  const HdAtlasSpriteEntry({
    required this.key,
    required this.atlasName,
    required this.faction,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.u0,
    required this.v0,
    required this.u1,
    required this.v1,
    required this.anchorX,
    required this.anchorY,
    required this.cellScale,
    required this.facesLeftByDefault,
    required this.muzzleX,
    required this.muzzleY,
    required this.pivotX,
    required this.pivotY,
  });

  factory HdAtlasSpriteEntry.fromJson(String key, Map<String, dynamic> json) {
    final muzzle = (json['muzzleOffset'] as List<dynamic>?) ?? const [0.75, 0.42];
    final pivot = (json['rigPivot'] as List<dynamic>?) ?? const [0.50, 0.45];
    return HdAtlasSpriteEntry(
      key: key,
      atlasName: json['atlas'] as String,
      faction: (json['faction'] as String?) ?? 'neutral',
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      w: (json['w'] as num).toInt(),
      h: (json['h'] as num).toInt(),
      u0: (json['u0'] as num).toDouble(),
      v0: (json['v0'] as num).toDouble(),
      u1: (json['u1'] as num).toDouble(),
      v1: (json['v1'] as num).toDouble(),
      anchorX: (json['anchorX'] as num?)?.toDouble() ?? 0.50,
      anchorY: (json['anchorY'] as num?)?.toDouble() ?? 0.86,
      cellScale: (json['cellScale'] as num?)?.toDouble() ?? 2.40,
      facesLeftByDefault: ((json['baseFacing'] as String?) ?? 'right') == 'left',
      muzzleX: (muzzle[0] as num).toDouble(),
      muzzleY: (muzzle[1] as num).toDouble(),
      pivotX: (pivot[0] as num).toDouble(),
      pivotY: (pivot[1] as num).toDouble(),
    );
  }
}

/// Hybrid 2.5D PBR Skinned-Atlas + Skeletal DP `O(1)` Runtime Renderer.
///
/// Combines 1:1 sculpted HD official arts packed in `assets/atlases/` with real-time
/// Zero-GC 4×4 articulated mesh deformation (`Canvas.drawVertices` over pre-allocated
/// `Float32List` / `Uint16List` buffers driven by the 6 Sovereign DP rigs), 360° directional
/// orientation, contact shadows, muzzle flashes, rotating 3D volumetric accents (Tesseract 4D,
/// gyroscopic rings, energy shields), and progressive battle damage fire/smoke.
class HdIsometricAtlasRenderer {
  HdIsometricAtlasRenderer._();

  static final HdIsometricAtlasRenderer instance = HdIsometricAtlasRenderer._();

  static const String manifestAssetPath = 'assets/atlases/hd_atlas_manifest.json';
  static const String atlasAssetDir = 'assets/atlases/';

  // Zero-GC 4×4 articulated mesh grid (16 vertices = 32 floats, 18 triangles = 54 indices)
  static const int _gridCols = 4;
  static const int _gridRows = 4;
  static final Float32List _posVerts = Float32List(_gridCols * _gridRows * 2);
  static final Float32List _uvVerts = Float32List(_gridCols * _gridRows * 2);
  static final Uint16List _triIndices = _buildTriIndices();
  static final Float64List _identityMatrix4 = Float64List.fromList(
    const <double>[
      1, 0, 0, 0,
      0, 1, 0, 0,
      0, 0, 1, 0,
      0, 0, 0, 1,
    ],
  );
  static final Paint _meshPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  static Uint16List _buildTriIndices() {
    final out = Uint16List((_gridCols - 1) * (_gridRows - 1) * 6);
    var k = 0;
    for (var r = 0; r < _gridRows - 1; r++) {
      for (var c = 0; c < _gridCols - 1; c++) {
        final i00 = r * _gridCols + c;
        final i10 = i00 + 1;
        final i01 = i00 + _gridCols;
        final i11 = i01 + 1;
        out[k++] = i00;
        out[k++] = i10;
        out[k++] = i11;
        out[k++] = i00;
        out[k++] = i11;
        out[k++] = i01;
      }
    }
    return out;
  }

  final Map<String, HdAtlasSpriteEntry> _sprites = <String, HdAtlasSpriteEntry>{};
  final Map<String, ui.Image> _atlasImages = <String, ui.Image>{};
  final Map<String, ui.ImageShader> _atlasShaders = <String, ui.ImageShader>{};
  bool _isLoaded = false;

  /// Allows tests to temporarily toggle HD atlas rendering to inspect procedural fallback parity.
  bool enabled = true;
  Future<void>? _pendingLoad;

  /// True once `hd_atlas_manifest.json` and all referenced PNG atlases are decoded into GPU images.
  bool get isLoaded => _isLoaded && enabled;

  int get loadedSpriteCount => _sprites.length;
  int get loadedAtlasCount => _atlasImages.length;

  /// Direct `O(1)` sprite lookup by manifest key.
  HdAtlasSpriteEntry? lookup(String key) => _sprites[key];

  /// Direct `O(1)` GPU image lookup by atlas filename (e.g. `atlas_valley_env.png`).
  ui.Image? atlasImage(String atlasName) => _atlasImages[atlasName];

  /// Resolves the canonical manifest key for any [GameObjectSpec] + hero morph state (`O(1)`).
  static String resolveManifestKey(
    GameObjectSpec spec, {
    bool heroMounted = false,
    bool heroHasUltimate = false,
  }) {
    if (spec.isCommander) {
      if (heroHasUltimate) return '${spec.id}:supreme';
      if (heroMounted) return '${spec.id}:mounted';
      return '${spec.id}:solo';
    }
    return spec.id;
  }

  /// Asynchronous `O(1)` preload at application boot from Flutter's [rootBundle].
  /// Safe to call multiple times; subsequent calls return immediately.
  Future<void> preloadFromBundle({AssetBundle? bundle}) {
    if (_isLoaded) return Future<void>.value();
    return _pendingLoad ??= _loadFromBundleImpl(bundle ?? rootBundle);
  }

  Future<void> _loadFromBundleImpl(AssetBundle bundle) async {
    try {
      final rawManifest = await bundle.loadString(manifestAssetPath);
      final manifestJson = jsonDecode(rawManifest) as Map<String, dynamic>;
      final atlasesMap =
          (manifestJson['atlases'] as Map<String, dynamic>?) ?? const {};
      final spritesMap =
          (manifestJson['sprites'] as Map<String, dynamic>?) ?? const {};

      final byteMap = <String, Uint8List>{};
      for (final atlasName in atlasesMap.keys) {
        final data = await bundle.load('$atlasAssetDir$atlasName');
        byteMap[atlasName] = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
      }

      await _installDecoded(spritesMap, byteMap);
    } catch (_) {
      // Graceful fallback to Iso3D procedural models if running without bundled atlases
      _isLoaded = false;
    } finally {
      _pendingLoad = null;
    }
  }

  /// Headless / test loader directly from raw JSON string + PNG byte buffers.
  Future<void> preloadFromRawData({
    required String manifestJsonString,
    required Map<String, Uint8List> atlasPngBytes,
  }) async {
    final manifestJson = jsonDecode(manifestJsonString) as Map<String, dynamic>;
    final spritesMap =
        (manifestJson['sprites'] as Map<String, dynamic>?) ?? const {};
    await _installDecoded(spritesMap, atlasPngBytes);
  }

  Future<void> _installDecoded(
    Map<String, dynamic> spritesMap,
    Map<String, Uint8List> atlasPngBytes,
  ) async {
    dispose();
    CyborgKinematicDpTable.ensureInitialized();

    for (final entry in atlasPngBytes.entries) {
      final codec = await ui.instantiateImageCodec(entry.value);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      _atlasImages[entry.key] = img;
      _atlasShaders[entry.key] = ui.ImageShader(
        img,
        ui.TileMode.clamp,
        ui.TileMode.clamp,
        _identityMatrix4,
      );
      codec.dispose();
    }

    for (final e in spritesMap.entries) {
      final sprite =
          HdAtlasSpriteEntry.fromJson(e.key, e.value as Map<String, dynamic>);
      if (_atlasShaders.containsKey(sprite.atlasName)) {
        _sprites[e.key] = sprite;
      }
    }
    _isLoaded = _sprites.isNotEmpty && _atlasShaders.isNotEmpty;
  }

  void dispose() {
    for (final img in _atlasImages.values) {
      img.dispose();
    }
    _atlasImages.clear();
    _atlasShaders.clear();
    _sprites.clear();
    _isLoaded = false;
  }

  /// Renders any Sovereign Hero, Builder, Mount, Monster, Siege Machine, Aircraft, or Ultimate Weapon
  /// using the HD Skinned Atlas + 4×4 Skeletal DP `Canvas.drawVertices` deformation.
  /// Returns `true` if rendered via HD atlas, or `false` to fall back gracefully to `Iso3D`.
  bool renderUnitOrWeapon(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required bool isMoving,
    required bool heroMounted,
    required bool heroHasUltimate,
    required bool abilityReady,
    required double shieldRatio,
    required double hpRatio,
    required int seedSlot,
    required bool drawGroundShadow,
    required bool isFiring,
    required double recoilProgress,
    double wheelPhase = 0.0,
  }) {
    if (!isLoaded) return false;
    final key = resolveManifestKey(
      spec,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
    );
    final entry = _sprites[key];
    if (entry == null) return false;
    final shader = _atlasShaders[entry.atlasName];
    if (shader == null) return false;

    final isFlyingHero = spec.isCommander &&
        heroMounted &&
        (faction == FactionId.solarHuman ||
            faction == FactionId.axiomMachine ||
            faction == FactionId.astralAlien ||
            faction == FactionId.phageVirus);
    final isAir = spec.isFlying || isFlyingHero;
    final levitatesLow = !isAir &&
        (spec.isUltimateWeapon ||
            (spec.isHarvester &&
                (faction == FactionId.axiomMachine ||
                    faction == FactionId.astralAlien)) ||
            (spec.isMonster &&
                (faction == FactionId.solarHuman ||
                    faction == FactionId.astralAlien)));

    final slotPhase = (seedSlot & 15) * 0.41;
    final t = visualTime + slotPhase;

    // 1. Sample true archetype-specific DP kinematic tables across all 6 Sovereigns (`O(1)`, Zero-GC)
    final double dpWalkCycle = SolarDpKinematics.lookupPeriodicLerpO1(
      SolarDpKinematics.chStrideFootX,
      t * (isMoving ? 4.8 : 1.5),
    );
    final double dpSecondaryWave = SolarDpKinematics.lookupPeriodicLerpO1(
      SolarDpKinematics.chCapeMidWave,
      t * (isMoving ? 4.2 : 2.0),
    );
    final double dpRecoil = recoilProgress > 0.01
        ? SolarDpKinematics.lookupRecoilO1(recoilProgress)
        : (isFiring ? 0.85 : 0.0);
    final int dpPhaseQ = AxiomSkeletalRig.lookupPhaseIndex(t * 2.2) & 63;
    final double factionPulse = _sampleFactionArchetypeDpPulse(
      spec: spec,
      faction: faction,
      t: t,
      dpPhaseQ: dpPhaseQ,
      isMoving: isMoving,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
    );

    // Vertical screen-space altitude lift matching `Iso3D` and `ExoFrontFlameGame` hit-picking
    double liftPx = 0.0;
    if (spec.isAircraft) {
      liftPx = Iso3D.airUnitBaseAltitude * Iso3D.zScale +
          math.sin(t * 2.8) * (radius * 0.10);
    } else if (spec.isMount && spec.isFlying) {
      liftPx = Iso3D.flyingMountBaseAltitude * Iso3D.zScale +
          math.sin(t * 3.1) * (radius * 0.12);
    } else if (isFlyingHero) {
      liftPx = Iso3D.flyingHeroBaseAltitude * Iso3D.zScale +
          math.sin(t * 2.9) * (radius * 0.12);
    } else if (levitatesLow) {
      liftPx = 6.5 * Iso3D.zScale + math.sin(t * 3.2) * (radius * 0.10);
    } else if (spec.isCommander && heroMounted) {
      liftPx = 2.0 * Iso3D.zScale;
    }

    // 2. Ground Contact Shadow (`Z = 0`) & Sovereign Ground Aura Ring
    if (drawGroundShadow) {
      final shadowScale = isAir ? 0.72 : 1.0;
      final shadowShiftX = isAir ? 8.0 + liftPx * 0.25 : 2.5;
      final shadowShiftY = isAir ? 6.0 + liftPx * 0.16 : 1.5;
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx + shadowShiftX, cy + shadowShiftY),
          width: radius * 2.45 * shadowScale,
          height: radius * 2.45 * Iso3D.tiltY * shadowScale,
        ),
        isAir ? const Color(0x46020617) : const Color(0x6E020617),
      );
    }

    if (spec.isCommander) {
      final auraPulse = 0.22 + 0.12 * factionPulse;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: radius * 2.75,
          height: radius * 2.75 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(heroHasUltimate ? accent : primary, auraPulse + 0.22),
        heroHasUltimate ? 2.1 : 1.4,
      );
    }

    // 3. Compute proportional HD draw rectangle anchored cleanly at `(cx, cy - liftPx)`
    final aspect = entry.w / math.max(1, entry.h);
    final targetMaxDim = radius * entry.cellScale * 1.18;
    final double drawW;
    final double drawH;
    if (aspect >= 1.0) {
      drawW = targetMaxDim;
      drawH = targetMaxDim / aspect;
    } else {
      drawH = targetMaxDim;
      drawW = targetMaxDim * aspect;
    }

    // 360° directional facing flip based on `cos(yaw)` vs sprite art's native facing
    final cosYaw = math.cos(yaw);
    final sinYaw = math.sin(yaw);
    final wantFacingLeft = cosYaw < -0.08;
    final flipHorizontal = wantFacingLeft != entry.facesLeftByDefault;
    final facingDir = wantFacingLeft ? -1.0 : 1.0;

    final left = cx - drawW * (flipHorizontal ? (1.0 - entry.anchorX) : entry.anchorX);
    final top = (cy - liftPx) - drawH * entry.anchorY;

    // 4. Populate Zero-GC 4×4 Skeletal Deformation Mesh (`Float32List` positions + pixel UVs)
    final hasWings = spec.id == 'mnt_solar' ||
        spec.id == 'mon_solar' ||
        spec.id == 'air_gaia' ||
        (spec.id == 'hero_solar' && (heroMounted || heroHasUltimate)) ||
        (spec.id == 'hero_cyborg' && !heroMounted);
    final hasFluidCapeOrTentacles = spec.id == 'hero_solar' ||
        spec.id == 'hero_alien' ||
        spec.id == 'mnt_alien' ||
        spec.id == 'mon_alien' ||
        spec.id == 'hero_virus' ||
        spec.id == 'mnt_virus' ||
        spec.id == 'mon_virus';
    final isAircraft = spec.isAircraft;
    final isWalkerOrInfantry = !isAir && !spec.isUltimateWeapon;

    final breathScale = 0.018 * factionPulse;
    final strideAmp = isMoving && isWalkerOrInfantry ? drawW * 0.045 : 0.0;
    final bounceAmp = isMoving && isWalkerOrInfantry ? drawH * 0.032 : 0.0;
    final leanX = isMoving ? facingDir * drawW * 0.035 : 0.0;
    final bankRoll = isAircraft ? sinYaw * drawH * 0.075 : 0.0;
    final recoilKickX = -facingDir * dpRecoil * drawW * 0.075;
    final recoilKickY = -dpRecoil * drawH * 0.025;

    final uStart = flipHorizontal ? (entry.x + entry.w).toDouble() : entry.x.toDouble();
    final uEnd = flipHorizontal ? entry.x.toDouble() : (entry.x + entry.w).toDouble();
    final vStart = entry.y.toDouble();
    final vEnd = (entry.y + entry.h).toDouble();

    var vi = 0;
    for (var r = 0; r < _gridRows; r++) {
      final fy = r / (_gridRows - 1); // 0.0 (top/head) .. 1.0 (bottom/feet)
      final upperWeight = 1.0 - fy;
      final midWeight = math.sin(fy * math.pi);

      for (var c = 0; c < _gridCols; c++) {
        final fx = c / (_gridCols - 1); // 0.0 (left) .. 1.0 (right)
        final edgeDist = (fx - 0.5).abs() * 2.0; // 0 center .. 1 outer wing/cape edge

        var px = left + fx * drawW;
        var py = top + fy * drawH;

        // Breathing chest expansion (middle rows expand subtly outward)
        px += (fx - 0.5) * drawW * breathScale * midWeight;
        py -= drawH * breathScale * 0.55 * upperWeight;

        // Forward lean & rhythmic stride bounce during movement
        px += leanX * upperWeight;
        py -= bounceAmp * dpWalkCycle.abs() * (0.4 + 0.6 * upperWeight);

        // Alternating leg gait articulation on lower row (c=0,1 vs c=2,3)
        if (strideAmp > 0.0 && r >= 2) {
          final legSign = c < 2 ? 1.0 : -1.0;
          final footWeight = r == 3 ? 1.0 : 0.42;
          px += dpWalkCycle * strideAmp * legSign * footWeight;
          py -= math.max(0.0, dpWalkCycle * legSign) * (drawH * 0.024) * footWeight;
        }

        // Articulated wingbeat on outer columns (upper/mid rows)
        if (hasWings && edgeDist > 0.3 && r <= 2) {
          final flapRate = isMoving ? 5.6 : 3.1;
          final flapWave = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chWingShoulder,
            t * flapRate,
          );
          final wingWeight = edgeDist * (1.0 - fy * 0.55);
          py += flapWave * drawH * 0.075 * wingWeight;
          px -= (fx - 0.5) * flapWave.abs() * drawW * 0.045 * wingWeight;
        }

        // Fluid cloak / tentacle / tail undulation on trailing edges
        if (hasFluidCapeOrTentacles && (edgeDist > 0.25 || r >= 2)) {
          final wavePhase = t * 2.1 + fx * 2.4 + fy * 1.9;
          final wave = math.sin(wavePhase) * drawW * 0.032;
          px += wave * (0.35 + 0.65 * fy);
          py += dpSecondaryWave * drawH * 0.018 * edgeDist;
        }

        // Aerodynamic banking roll/pitch for flying ships
        if (isAircraft) {
          py += (fx - 0.5) * bankRoll;
          px += cosYaw * math.sin(t * 2.2) * drawW * 0.015;
        }

        // Ballistic firing recoil kickback
        if (dpRecoil > 0.01) {
          px += recoilKickX * (0.35 + 0.65 * upperWeight);
          py += recoilKickY * upperWeight;
        }

        _posVerts[vi] = px;
        _posVerts[vi + 1] = py;
        _uvVerts[vi] = uStart + (uEnd - uStart) * fx;
        _uvVerts[vi + 1] = vStart + (vEnd - vStart) * fy;
        vi += 2;
      }
    }

    _meshPaint.shader = shader;
    _meshPaint.color = const Color(0xFFFFFFFF);
    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _posVerts,
      textureCoordinates: _uvVerts,
      indices: _triIndices,
    );
    canvas.drawVertices(verts, BlendMode.srcOver, _meshPaint);
    verts.dispose();

    // 5. Synchronized 3D Volumetric Accents (Gyro Halo / 4D Tesseract / 360° Turret Aim / Muzzle Flash / Shield / Damage)
    final pivotScreenX = left + drawW * (flipHorizontal ? (1.0 - entry.pivotX) : entry.pivotX);
    final pivotScreenY = top + drawH * entry.pivotY;

    if (spec.isCommander && (heroHasUltimate || abilityReady)) {
      final haloR = radius * (heroHasUltimate ? 1.18 : 0.92);
      final spinAngle = t * 1.65;
      Iso3D.strokeArc(
        canvas,
        Rect.fromCenter(
          center: Offset(pivotScreenX, pivotScreenY - drawH * 0.10),
          width: haloR * 2.0,
          height: haloR * 2.0 * Iso3D.tiltY * 0.65,
        ),
        spinAngle,
        math.pi * 1.25,
        Iso3D.withAlpha(heroHasUltimate ? accent : primary, heroHasUltimate ? 0.65 : 0.35),
        heroHasUltimate ? 2.0 : 1.3,
      );
      if (faction == FactionId.axiomMachine) {
        _drawMiniTesseract4D(
          canvas,
          cx: pivotScreenX,
          cy: top + drawH * 0.14,
          halfSize: radius * 0.28,
          spinYaw: t * 1.45,
          color: accent,
        );
      }
    }

    // 360° Independent Turret Targeting Sight Accent for Heavy Siege Machines (`spec.isMachine`)
    if (spec.isMachine) {
      final aimCos = math.cos(turretYaw);
      final aimSin = math.sin(turretYaw);
      final aimStart = Offset(pivotScreenX, pivotScreenY - drawH * 0.08);
      final aimTip = Offset(
        aimStart.dx + aimCos * radius * 0.95,
        aimStart.dy + aimSin * radius * 0.95 * Iso3D.tiltY,
      );
      Iso3D.drawLineRound(
        canvas,
        aimStart,
        aimTip,
        Iso3D.withAlpha(accent, isFiring ? 0.72 : 0.28),
        isFiring ? 1.9 : 1.15,
      );
      Iso3D.fillCircle(
        canvas,
        aimTip,
        isFiring ? 2.6 : 1.6,
        Iso3D.withAlpha(accent, isFiring ? 0.85 : 0.45),
      );
    }

    if (isFiring || dpRecoil > 0.25) {
      final mx = left + drawW * (flipHorizontal ? (1.0 - entry.muzzleX) : entry.muzzleX);
      final my = top + drawH * entry.muzzleY;
      final flashR = radius * (0.28 + dpRecoil * 0.36);
      Iso3D.fillCircle(canvas, Offset(mx, my), flashR * 1.45, Iso3D.withAlpha(accent, 0.45));
      Iso3D.fillCircle(canvas, Offset(mx, my), flashR * 0.72, Colors.white);
    }

    if (shieldRatio > 0.05) {
      final sAlpha = (0.14 + shieldRatio * 0.22).clamp(0.0, 0.42);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy - liftPx - drawH * 0.34),
          width: drawW * 0.96,
          height: drawH * 0.94,
        ),
        Iso3D.withAlpha(primary, sAlpha),
        1.45,
      );
    }

    if (spec.leavesGroundWheelTrail && !isAir) {
      _renderSpinningWheelsOrTreadsOverlay(
        canvas,
        cx: cx,
        cy: cy,
        radius: radius,
        yaw: yaw,
        wheelPhase: wheelPhase,
        isTracked: spec.hasTankTreads,
        accent: accent,
      );
    }

    if (hpRatio < 0.75) {
      _renderProgressiveDamageSmokeAndFire(
        canvas,
        cx: cx,
        cy: cy - liftPx - drawH * 0.30,
        radius: radius,
        hpRatio: hpRatio,
        visualTime: t,
        faction: faction,
        seedSlot: seedSlot,
      );
    }

    return true;
  }

  /// Dedicated `60–144 FPS` Zero-GC HUD Portrait renderer for the 6 Sovereigns across all 3
  /// morphological states (`Solo`, `Montado`, `Montado + Supremo Ω`).
  ///
  /// Fits both tall solo figures (`0.51:1`) and wide mounted/supreme figures (`1.44:1–2.04:1`)
  /// cleanly inside `[boxWidth × boxHeight]` without map-space ground rings, duplicate shield ovals,
  /// or unscaled world `liftPx` offsets, while driving continuous `O(1)` DP 4×4 skeletal deformation.
  /// Returns the exact head-crown `Y` coordinate in portrait pixels (`> 0`), or `-1.0` if unloaded.
  double renderSovereignPortraitDeformed(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double boxWidth,
    required double boxHeight,
    required double visualTime,
    required bool heroMounted,
    required bool heroHasUltimate,
    required double hpRatio,
  }) {
    if (!isLoaded) return -1.0;
    final key = resolveManifestKey(
      spec,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
    );
    final entry = _sprites[key];
    if (entry == null) return -1.0;
    final shader = _atlasShaders[entry.atlasName];
    if (shader == null) return -1.0;

    final t = visualTime;
    final dpWalkCycle = SolarDpKinematics.lookupPeriodicLerpO1(
      SolarDpKinematics.chStrideFootX,
      t * 2.2,
    );
    final dpSecondaryWave = SolarDpKinematics.lookupPeriodicLerpO1(
      SolarDpKinematics.chCapeMidWave,
      t * 2.4,
    );
    final dpPhaseQ = AxiomSkeletalRig.lookupPhaseIndex(t * 2.2) & 63;
    final factionPulse = _sampleFactionArchetypeDpPulse(
      spec: spec,
      faction: faction,
      t: t,
      dpPhaseQ: dpPhaseQ,
      isMoving: true,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
    );

    final aspect = entry.w / math.max(1, entry.h);
    final maxW = boxWidth * (aspect > 1.35 ? 1.08 : 0.94);
    final maxH = boxHeight * 0.78;
    final scale = math.min(
      maxW / math.max(1, entry.w),
      maxH / math.max(1, entry.h),
    );
    final drawW = entry.w * scale;
    final drawH = entry.h * scale;

    final breathBob = math.sin(t * 2.35) * (boxHeight * 0.015);
    final swayX = math.sin(t * 1.55) * (boxWidth * 0.018);
    final cx = boxWidth * 0.50 + swayX;
    final cy = boxHeight * 0.57 + breathBob;
    final left = cx - drawW * 0.50;
    final top = cy - drawH * 0.50;

    final hasWings = (spec.id == 'hero_solar' && (heroMounted || heroHasUltimate)) ||
        (spec.id == 'hero_cyborg' && !heroMounted);
    final hasFluidCapeOrTentacles = spec.id == 'hero_solar' ||
        spec.id == 'hero_alien' ||
        spec.id == 'hero_virus';
    final breathScale = 0.022 * factionPulse;
    final torsoSway = dpWalkCycle * drawW * 0.022;

    final uStart = entry.x.toDouble();
    final uEnd = (entry.x + entry.w).toDouble();
    final vStart = entry.y.toDouble();
    final vEnd = (entry.y + entry.h).toDouble();

    var vi = 0;
    for (var r = 0; r < _gridRows; r++) {
      final fy = r / (_gridRows - 1);
      final upperWeight = 1.0 - fy;
      final midWeight = math.sin(fy * math.pi);

      for (var c = 0; c < _gridCols; c++) {
        final fx = c / (_gridCols - 1);
        final edgeDist = (fx - 0.5).abs() * 2.0;

        var px = left + fx * drawW;
        var py = top + fy * drawH;

        // Rhythmic DP chest breathing & shoulder poise
        px += (fx - 0.5) * drawW * breathScale * midWeight + torsoSway * upperWeight;
        py -= drawH * breathScale * 0.65 * upperWeight;

        // Subtle lower-stance / mount hover articulation
        if (r >= 2) {
          final legSign = c < 2 ? 1.0 : -1.0;
          final footWeight = r == 3 ? 1.0 : 0.45;
          px += dpWalkCycle * (drawW * 0.022) * legSign * footWeight;
          py -= dpWalkCycle.abs() * (drawH * 0.014) * footWeight;
        }

        // Articulated wingbeat on winged Sovereigns / Grifo mount
        if (hasWings && edgeDist > 0.28 && r <= 2) {
          final flapWave = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chWingShoulder,
            t * 3.4,
          );
          final wingWeight = edgeDist * (1.0 - fy * 0.50);
          py += flapWave * drawH * 0.068 * wingWeight;
          px -= (fx - 0.5) * flapWave.abs() * drawW * 0.036 * wingWeight;
        }

        // Fluid cloak / dimensional veil / bio-helix undulation
        if (hasFluidCapeOrTentacles && (edgeDist > 0.24 || r >= 2)) {
          final wave = math.sin(t * 2.2 + fx * 2.4 + fy * 1.9) * drawW * 0.028;
          px += wave * (0.35 + 0.65 * fy);
          py += dpSecondaryWave * drawH * 0.016 * edgeDist;
        }

        _posVerts[vi] = px;
        _posVerts[vi + 1] = py;
        _uvVerts[vi] = uStart + (uEnd - uStart) * fx;
        _uvVerts[vi + 1] = vStart + (vEnd - vStart) * fy;
        vi += 2;
      }
    }

    _meshPaint.shader = shader;
    _meshPaint.color = const Color(0xFFFFFFFF);
    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _posVerts,
      textureCoordinates: _uvVerts,
      indices: _triIndices,
    );
    canvas.drawVertices(verts, BlendMode.srcOver, _meshPaint);
    verts.dispose();

    if (hpRatio < 0.65) {
      _renderProgressiveDamageSmokeAndFire(
        canvas,
        cx: cx,
        cy: cy - drawH * 0.08,
        radius: boxWidth * 0.28,
        hpRatio: hpRatio,
        visualTime: t,
      );
    }

    // Return exact crown orbit Y right above the Sovereign's head for all aspect ratios
    final headOffset = aspect < 0.72
        ? drawH * 0.05
        : (aspect > 1.35 ? -boxHeight * 0.025 : drawH * 0.02);
    return (top + headOffset).clamp(boxHeight * 0.11, boxHeight * 0.40);
  }

  /// Dedicated `60–144 FPS` Zero-GC HUD Portrait & Mini-Square renderer for ALL 6 Factions'
  /// Troops, Mounts, Builders, Monsters, Siege Tanks, Aircraft, Ultimate Weapons, and Structures.
  ///
  /// Frames the sculpted HD sprite from `atlas_{solar,axiom,cyborg,alien,gaia,virus}.png` with
  /// strict `fit-contain` margins (zero clipping!) and drives continuous `O(1)` 4×4 DP skeletal
  /// mesh deformation (turret barrel sweep & engine suspension on tanks, wingbeat/banking on
  /// aircraft & seraphs, alternating leg gait on walkers/monsters, crystal levitation on structures).
  /// Returns `true` when rendered from the HD atlas, or `false` if atlases are unloaded in headless unit tests.
  bool renderTroopPortraitDeformed(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double boxWidth,
    required double boxHeight,
    required double visualTime,
    double hpRatio = 1.0,
    bool underConstruction = false,
    double constructionProgress = 1.0,
    bool miniCard = false,
  }) {
    if (!isLoaded) return false;
    final key = resolveManifestKey(spec);
    final entry = _sprites[key];
    if (entry == null) return false;
    final shader = _atlasShaders[entry.atlasName];
    if (shader == null) return false;

    final t = visualTime;
    final dpWalkCycle = SolarDpKinematics.lookupPeriodicLerpO1(
      SolarDpKinematics.chStrideFootX,
      t * 2.55,
    );
    final dpSecondaryWave = SolarDpKinematics.lookupPeriodicLerpO1(
      SolarDpKinematics.chCapeMidWave,
      t * 2.35,
    );
    final dpPhaseQ = AxiomSkeletalRig.lookupPhaseIndex(t * 2.4) & 63;
    final factionPulse = _sampleFactionArchetypeDpPulse(
      spec: spec,
      faction: faction,
      t: t,
      dpPhaseQ: dpPhaseQ,
      isMoving: true,
      heroMounted: false,
      heroHasUltimate: false,
    );

    final padW = miniCard ? 0.88 : 0.84;
    final padH = miniCard ? 0.84 : 0.72;
    final maxW = boxWidth * padW;
    final maxH = boxHeight * padH;
    final scale = math.min(
      maxW / math.max(1, entry.w),
      maxH / math.max(1, entry.h),
    );
    final drawW = entry.w * scale;
    final drawH = entry.h * scale;

    final isAir = spec.isFlying || spec.isAircraft;
    final isStructure = spec.isStructure;
    final isTurretStructure = isStructure &&
        !spec.isMainBase &&
        !spec.isEnergyCrystal &&
        !spec.id.startsWith('rea_');
    final hasWings = spec.id == 'mnt_solar' ||
        spec.id == 'mon_solar' ||
        spec.id == 'air_gaia' ||
        isAir;
    final hasFluidTendrils = spec.id == 'mnt_alien' ||
        spec.id == 'mon_alien' ||
        spec.id == 'mnt_virus' ||
        spec.id == 'mon_virus' ||
        spec.isUltimateWeapon;

    final hoverBob = isAir
        ? math.sin(t * 2.85) * (boxHeight * 0.030)
        : (spec.isMachine
            ? math.sin(t * 5.2) * (boxHeight * 0.010)
            : math.sin(t * 2.4) * (boxHeight * 0.014));
    final turntableSwayX =
        isStructure ? 0.0 : math.sin(t * 1.45) * (boxWidth * 0.024);

    final cx = boxWidth * 0.50 + turntableSwayX;
    final cy =
        boxHeight * (miniCard ? 0.50 : (isAir ? 0.46 : 0.54)) + hoverBob;
    final left = cx - drawW * 0.50;
    final top = cy - drawH * 0.50;

    final breathScale = 0.022 * factionPulse;
    final turretSweepX = (spec.isMachine || isTurretStructure)
        ? math.sin(t * 2.05) * drawW * 0.048
        : 0.0;
    final bankRoll = isAir ? math.cos(t * 1.95) * drawH * 0.058 : 0.0;
    final crystalHover =
        spec.isEnergyCrystal ? math.sin(t * 3.1) * drawH * 0.050 : 0.0;
    final walkerStride =
        (!isAir && !isStructure && !spec.isMachine && !spec.isUltimateWeapon)
            ? drawW * 0.038
            : 0.0;

    // Face right in portrait cards (matching reference tank canon facing right-downward!)
    final flipHorizontal = entry.facesLeftByDefault;
    final uStart =
        flipHorizontal ? (entry.x + entry.w).toDouble() : entry.x.toDouble();
    final uEnd =
        flipHorizontal ? entry.x.toDouble() : (entry.x + entry.w).toDouble();
    final vStart = entry.y.toDouble();
    final vEnd = (entry.y + entry.h).toDouble();

    var vi = 0;
    for (var r = 0; r < _gridRows; r++) {
      final fy = r / (_gridRows - 1);
      final upperWeight = 1.0 - fy;
      final midWeight = math.sin(fy * math.pi);

      for (var c = 0; c < _gridCols; c++) {
        final fx = c / (_gridCols - 1);
        final edgeDist = (fx - 0.5).abs() * 2.0;

        var px = left + fx * drawW;
        var py = top + fy * drawH;

        // 1. Archetype DP breathing / engine hum
        px += (fx - 0.5) * drawW * breathScale * midWeight;
        py -= drawH * breathScale * 0.58 * upperWeight;

        // 2. Independent Tank / Defense Turret Head & Barrel Sweep (`r = 0, 1`)
        if (turretSweepX != 0.0 && r <= 1) {
          px += turretSweepX * (r == 0 ? 1.0 : 0.55);
          py -= turretSweepX.abs() * 0.14 * upperWeight;
        }

        // 3. Tank Track Suspension Wave (`r >= 2`)
        if (spec.isMachine && r >= 2) {
          final trackWave = math.sin(t * 4.8 + fx * 3.1) * (drawH * 0.016);
          py += trackWave;
        }

        // 4. Walker / Monster / Builder Alternating Leg Gait (`r >= 2`)
        if (walkerStride > 0.0 && r >= 2) {
          final legSign = c < 2 ? 1.0 : -1.0;
          final footWeight = r == 3 ? 1.0 : 0.45;
          px += dpWalkCycle * walkerStride * legSign * footWeight;
          py -= math.max(0.0, dpWalkCycle * legSign) *
              (drawH * 0.022) *
              footWeight;
        }

        // 5. Aircraft Banking & Articulated Wingbeat
        if (isAir) {
          py += (fx - 0.5) * bankRoll;
        }
        if (hasWings && edgeDist > 0.28 && r <= 2) {
          final flapWave = SolarDpKinematics.lookupPeriodicLerpO1(
            SolarDpKinematics.chWingShoulder,
            t * 3.8,
          );
          final wingWeight = edgeDist * (1.0 - fy * 0.48);
          py += flapWave * drawH * 0.058 * wingWeight;
        }

        // 6. Tendril / Bio-Helix / Ultimate Weapon Energy Undulation
        if (hasFluidTendrils && (edgeDist > 0.24 || r >= 2)) {
          final wave = math.sin(t * 2.5 + fx * 2.3 + fy * 1.8) * drawW * 0.030;
          px += wave * (0.35 + 0.65 * fy);
          py += dpSecondaryWave * drawH * 0.018 * edgeDist;
        }

        // 7. Energy Crystal Floating Crown Levitation (`r <= 1`)
        if (crystalHover != 0.0 && r <= 1) {
          py -= crystalHover * (1.0 - fy * 0.5);
        }

        _posVerts[vi] = px;
        _posVerts[vi + 1] = py;
        _uvVerts[vi] = uStart + (uEnd - uStart) * fx;
        _uvVerts[vi + 1] = vStart + (vEnd - vStart) * fy;
        vi += 2;
      }
    }

    if (underConstruction && constructionProgress < 0.99) {
      final revealFrac = constructionProgress.clamp(0.18, 1.0);
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(
          0,
          boxHeight * (1.0 - revealFrac),
          boxWidth,
          boxHeight * revealFrac,
        ),
      );
    }

    _meshPaint.shader = shader;
    _meshPaint.color = const Color(0xFFFFFFFF);
    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _posVerts,
      textureCoordinates: _uvVerts,
      indices: _triIndices,
    );
    canvas.drawVertices(verts, BlendMode.srcOver, _meshPaint);
    verts.dispose();

    if (underConstruction && constructionProgress < 0.99) {
      canvas.restore();
    }

    if (!miniCard && hpRatio < 0.65) {
      _renderProgressiveDamageSmokeAndFire(
        canvas,
        cx: cx,
        cy: cy - drawH * 0.10,
        radius: boxWidth * 0.24,
        hpRatio: hpRatio,
        visualTime: t,
      );
    }

    return true;
  }

  /// Renders any Faction Citadel (`bas_*`), Usina-Hangar (`rea_*`), Energy Crystal (`str_crystal_*`),
  /// or Stationary Defense Turret (`wep_*`) using the HD Skinned Atlas + 3D volumetric accents.
  bool renderStructure(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required bool isProducing,
    required double hpRatio,
    required int seedSlot,
    required bool isFiring,
    required double recoilProgress,
  }) {
    if (!isLoaded) return false;
    final entry = _sprites[spec.id];
    if (entry == null) return false;
    final shader = _atlasShaders[entry.atlasName];
    if (shader == null) return false;

    final slotPhase = (seedSlot & 15) * 0.37;
    final t = visualTime + slotPhase;
    final isTurret =
        !spec.isMainBase && !spec.isEnergyCrystal && !spec.id.startsWith('rea_');
    final cosYaw = math.cos(turretYaw);
    final flipHorizontal = isTurret && ((cosYaw < -0.08) != entry.facesLeftByDefault);
    final facingDir = (isTurret && cosYaw < -0.08) ? -1.0 : 1.0;

    // 1. Isometric Ground Foundation Shadow & Production/Crystal Aura
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx + 3.0, cy + 2.5),
        width: radius * 2.55,
        height: radius * 2.55 * Iso3D.tiltY,
      ),
      const Color(0x70020617),
    );
    if (spec.isEnergyCrystal || isProducing) {
      final pulse = 0.25 + 0.16 * math.sin(t * 4.2);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: radius * 2.70,
          height: radius * 2.70 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(isProducing ? accent : primary, pulse + 0.28),
        2.0,
      );
    }

    // 2. Proportional HD draw rectangle anchored cleanly to `Z = 0` footprint
    final aspect = entry.w / math.max(1, entry.h);
    final targetMaxDim = radius * entry.cellScale * 1.12;
    final double drawW;
    final double drawH;
    if (aspect >= 1.0) {
      drawW = targetMaxDim;
      drawH = targetMaxDim / aspect;
    } else {
      drawH = targetMaxDim;
      drawW = targetMaxDim * aspect;
    }

    final left = cx - drawW * (flipHorizontal ? (1.0 - entry.anchorX) : entry.anchorX);
    final top = cy - drawH * entry.anchorY;

    final dpRecoil = recoilProgress > 0.01
        ? SolarDpKinematics.lookupRecoilO1(recoilProgress)
        : (isFiring ? 0.80 : 0.0);
    final crystalHover = spec.isEnergyCrystal ? math.sin(t * 3.1) * drawH * 0.042 : 0.0;
    final turretRecoilX = isTurret ? -facingDir * dpRecoil * drawW * 0.085 : 0.0;
    final bioPulse = (faction == FactionId.gaiaMonster || faction == FactionId.phageVirus)
        ? math.sin(t * 2.2) * 0.022
        : (isProducing ? math.sin(t * 5.0) * 0.016 : 0.0);

    final uStart = flipHorizontal ? (entry.x + entry.w).toDouble() : entry.x.toDouble();
    final uEnd = flipHorizontal ? entry.x.toDouble() : (entry.x + entry.w).toDouble();
    final vStart = entry.y.toDouble();
    final vEnd = (entry.y + entry.h).toDouble();

    var vi = 0;
    for (var r = 0; r < _gridRows; r++) {
      final fy = r / (_gridRows - 1);
      final upperWeight = 1.0 - fy;
      final crystalFloatWeight = (spec.isEnergyCrystal && r <= 1) ? (1.0 - fy * 0.5) : 0.0;

      for (var c = 0; c < _gridCols; c++) {
        final fx = c / (_gridCols - 1);
        var px = left + fx * drawW;
        var py = top + fy * drawH;

        // Bio-breathing / production pulse on upper tiers (base stays locked to ground!)
        px += (fx - 0.5) * drawW * bioPulse * upperWeight;
        py -= drawH * bioPulse * 0.6 * upperWeight;

        // Floating energy crystal crown levitation (`r = 0, 1`) while tripod pedestal stays anchored
        py -= crystalHover * crystalFloatWeight;

        // Defense turret barrel recoil on upper turret head (`r = 0, 1`)
        if (isTurret && dpRecoil > 0.01 && r <= 1) {
          px += turretRecoilX * upperWeight;
        }

        _posVerts[vi] = px;
        _posVerts[vi + 1] = py;
        _uvVerts[vi] = uStart + (uEnd - uStart) * fx;
        _uvVerts[vi + 1] = vStart + (vEnd - vStart) * fy;
        vi += 2;
      }
    }

    _meshPaint.shader = shader;
    _meshPaint.color = const Color(0xFFFFFFFF);
    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _posVerts,
      textureCoordinates: _uvVerts,
      indices: _triIndices,
    );
    canvas.drawVertices(verts, BlendMode.srcOver, _meshPaint);
    verts.dispose();

    // 3. Synchronized 3D Volumetric Accents on Structures
    if (spec.isEnergyCrystal) {
      final orbY = top + drawH * 0.30 - crystalHover;
      final spin = t * 2.1;
      Iso3D.strokeArc(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, orbY),
          width: drawW * 0.72,
          height: drawW * 0.72 * Iso3D.tiltY * 0.7,
        ),
        spin,
        math.pi * 1.15,
        Iso3D.withAlpha(accent, 0.72),
        1.8,
      );
    }

    if (faction == FactionId.axiomMachine && (spec.isMainBase || spec.isEnergyCrystal)) {
      _drawMiniTesseract4D(
        canvas,
        cx: cx,
        cy: top + drawH * (spec.isEnergyCrystal ? 0.24 : 0.20) - crystalHover,
        halfSize: radius * (spec.isMainBase ? 0.32 : 0.28),
        spinYaw: t * 1.35,
        color: accent,
      );
    }

    if (isTurret) {
      final aimStart = Offset(
        left + drawW * (flipHorizontal ? (1.0 - entry.pivotX) : entry.pivotX),
        top + drawH * entry.pivotY,
      );
      final aimTip = Offset(
        aimStart.dx + math.cos(turretYaw) * radius * 0.92,
        aimStart.dy + math.sin(turretYaw) * radius * 0.92 * Iso3D.tiltY,
      );
      Iso3D.drawLineRound(
        canvas,
        aimStart,
        aimTip,
        Iso3D.withAlpha(accent, isFiring ? 0.75 : 0.30),
        isFiring ? 2.0 : 1.15,
      );
    }

    if (isTurret && (isFiring || dpRecoil > 0.20)) {
      final mx = left + drawW * (flipHorizontal ? (1.0 - entry.muzzleX) : entry.muzzleX);
      final my = top + drawH * entry.muzzleY;
      final flashR = radius * (0.26 + dpRecoil * 0.34);
      Iso3D.fillCircle(canvas, Offset(mx, my), flashR * 1.4, Iso3D.withAlpha(accent, 0.48));
      Iso3D.fillCircle(canvas, Offset(mx, my), flashR * 0.7, Colors.white);
    }

    if (hpRatio < 0.65) {
      _renderProgressiveDamageSmokeAndFire(
        canvas,
        cx: cx,
        cy: cy - drawH * 0.42,
        radius: radius * 1.15,
        hpRatio: hpRatio,
        visualTime: t,
      );
    }

    return true;
  }

  static double _sampleFactionArchetypeDpPulse({
    required GameObjectSpec spec,
    required FactionId faction,
    required double t,
    required int dpPhaseQ,
    required bool isMoving,
    required bool heroMounted,
    required bool heroHasUltimate,
  }) {
    switch (faction) {
      case FactionId.solarHuman:
        final ch = spec.isFlying || (spec.isCommander && heroMounted)
            ? SolarDpKinematics.chWingShoulder
            : (spec.isHarvester
                ? SolarDpKinematics.chCraneBoom
                : (spec.isMachine
                    ? SolarDpKinematics.chSuspensionMid
                    : (spec.isCommander
                        ? SolarDpKinematics.chCapeMidWave
                        : SolarDpKinematics.chStrideFootX)));
        return SolarDpKinematics.lookupPeriodicLerpO1(ch, t * 2.4).clamp(-1.0, 1.0);
      case FactionId.axiomMachine:
        final table = spec.isHarvester
            ? AxiomSkeletalRig.dpDroneHoverZ
            : (spec.isMount || (spec.isCommander && heroMounted)
                ? AxiomSkeletalRig.dpMagLevHoverZ
                : (spec.isMonster || spec.isMachine
                    ? AxiomSkeletalRig.dpChaosFootStrideX
                    : AxiomSkeletalRig.dpHeroRadiatorBreath));
        return AxiomSkeletalRig.sampleContinuous(table, t * 2.2).clamp(-1.0, 1.0);
      case FactionId.chromeCyborg:
        final rigId = spec.isCommander
            ? (heroHasUltimate
                ? CyborgRigId.heroSupreme
                : (heroMounted ? CyborgRigId.heroMounted : CyborgRigId.heroSolo))
            : (spec.isHarvester
                ? CyborgRigId.vulcanoBuilder
                : (spec.isMount
                    ? CyborgRigId.fenrirMount
                    : (spec.isMonster
                        ? CyborgRigId.chimeraMonster
                        : (spec.isMachine
                            ? CyborgRigId.centurionMech
                            : (spec.isAircraft
                                ? CyborgRigId.valkyrieGunship
                                : CyborgRigId.ragnarokPolearm)))));
        return CyborgKinematicDpTable.boneGz(rigId, dpPhaseQ, 0).clamp(-1.0, 1.0);
      case FactionId.astralAlien:
        final arch = spec.isCommander
            ? (heroMounted
                ? AstralRigArchetype.hierarchMounted
                : AstralRigArchetype.hierarchSolo)
            : (spec.isHarvester
                ? AstralRigArchetype.weaverAcolyte
                : (spec.isMount
                    ? AstralRigArchetype.celestialManta
                    : (spec.isMonster
                        ? AstralRigArchetype.voidLeviathan
                        : (spec.isMachine
                            ? AstralRigArchetype.archonTripod
                            : (spec.isAircraft
                                ? AstralRigArchetype.aurigaCruiser
                                : AstralRigArchetype.quasarScepter)))));
        return AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, dpPhaseQ, 0, 2)
            .clamp(-1.0, 1.0);
      case FactionId.gaiaMonster:
        final arch = spec.isCommander
            ? (heroMounted
                ? GaiaRigArchetype.kragMoraMounted
                : GaiaRigArchetype.kragMoraBiped)
            : (spec.isHarvester
                ? GaiaRigArchetype.larvaHexapod
                : (spec.isMount
                    ? GaiaRigArchetype.behemothQuadruped
                    : (spec.isMonster
                        ? GaiaRigArchetype.carnifexTheropod
                        : (spec.isMachine
                            ? GaiaRigArchetype.carapaceMortarQuad
                            : (spec.isAircraft
                                ? GaiaRigArchetype.wyvernWinged
                                : GaiaRigArchetype.symbioticHeartOrgan)))));
        return GaiaFeralSkeletonRig.sample(
          arch,
          channel: 0,
          isMoving: isMoving,
          phase: dpPhaseQ,
        ).clamp(-1.0, 1.0);
      case FactionId.phageVirus:
        final seg = spec.isCommander
            ? 0
            : (spec.isMount ? 1 : (spec.isMonster ? 2 : 0));
        return PhageOmegaSkeletonRig.sampleWhipWave(seg, t * 2.6).clamp(-1.0, 1.0);
      case FactionId.neutral:
        return math.sin(t * 2.2);
    }
  }

  static void _drawMiniTesseract4D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double halfSize,
    required double spinYaw,
    required Color color,
  }) {
    final c = math.cos(spinYaw);
    final s = math.sin(spinYaw);
    final inner = halfSize * 0.52;
    final colOuter = Iso3D.withAlpha(color, 0.72);
    final colStrut = Iso3D.withAlpha(Colors.white, 0.65);

    for (final sz in const <double>[-1.0, 1.0]) {
      final p0 = Iso3D.project(cx, cy, -halfSize, -halfSize, sz * halfSize, c, s);
      final p1 = Iso3D.project(cx, cy, halfSize, -halfSize, sz * halfSize, c, s);
      final p2 = Iso3D.project(cx, cy, halfSize, halfSize, sz * halfSize, c, s);
      final p3 = Iso3D.project(cx, cy, -halfSize, halfSize, sz * halfSize, c, s);
      Iso3D.drawLineRound(canvas, p0, p1, colOuter, 1.15);
      Iso3D.drawLineRound(canvas, p1, p2, colOuter, 1.15);
      Iso3D.drawLineRound(canvas, p2, p3, colOuter, 1.15);
      Iso3D.drawLineRound(canvas, p3, p0, colOuter, 1.15);
    }
    for (final sx in const <double>[-1.0, 1.0]) {
      for (final sy in const <double>[-1.0, 1.0]) {
        final pTop = Iso3D.project(cx, cy, sx * halfSize, sy * halfSize, halfSize, c, s);
        final pBot = Iso3D.project(cx, cy, sx * halfSize, sy * halfSize, -halfSize, c, s);
        final pIn = Iso3D.project(cx, cy, sx * inner, sy * inner, inner, c, s);
        Iso3D.drawLineRound(canvas, pTop, pBot, colOuter, 1.0);
        Iso3D.drawLineRound(canvas, pTop, pIn, colStrut, 0.9);
      }
    }
  }

  /// Synchronized cinematic rotating wheels & advancing caterpillar cleats overlay
  /// driven strictly by cumulative travel `wheelPhase = distance / wheelRadius` (`O(1)`, Zero-GC).
  static void _renderSpinningWheelsOrTreadsOverlay(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required double wheelPhase,
    required bool isTracked,
    required Color accent,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final count = isTracked ? 4 : 3;
    final wRad = (radius * (isTracked ? 0.16 : 0.21)).clamp(2.2, 7.5);
    final baseY = cy + radius * 0.06;

    for (var k = 0; k < count; k++) {
      final frac = count == 1 ? 0.0 : (k / (count - 1)) * 2.0 - 1.0;
      final bx = frac * radius * 0.56;
      final by = radius * 0.44;
      final pt = Iso3D.project(cx, baseY, bx, by, wRad * 0.5, c, s);
      // Tire / roadwheel casing
      Iso3D.fillCircle(canvas, pt, wRad, const Color(0xD8090D14));
      Iso3D.strokeOval(
        canvas,
        Rect.fromCircle(center: pt, radius: wRad * 0.92),
        const Color(0xBB475569),
        1.0,
      );
      // Rotating metallic spokes driven by `wheelPhase`!
      final spokeCol = isTracked ? const Color(0xFFE2E8F0) : accent;
      for (var sp = 0; sp < 2; sp++) {
        final a = wheelPhase + sp * (math.pi * 0.5);
        final sx = math.cos(a) * wRad * 0.76;
        final sy = math.sin(a) * wRad * 0.76;
        Iso3D.drawLineRound(
          canvas,
          Offset(pt.dx - sx, pt.dy - sy),
          Offset(pt.dx + sx, pt.dy + sy),
          spokeCol,
          1.15,
        );
      }
      Iso3D.fillCircle(canvas, pt, wRad * 0.28, const Color(0xFF94A3B8));
    }
  }

  /// 4-Stage Progressive Troop Battle Damage Renderer (`100..75%` Intact, `75..50%` Scorch & Sparks,
  /// `50..25%` Missing/Sheared Part + Smoke Plume, `<25%` Active Flames + Severe Structural Breach).
  static void renderProgressiveDamage3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double hpRatio,
    required double visualTime,
    FactionId faction = FactionId.solarHuman,
    int seedSlot = 0,
  }) =>
      _renderProgressiveDamageSmokeAndFire(
        canvas,
        cx: cx,
        cy: cy,
        radius: radius,
        hpRatio: hpRatio,
        visualTime: visualTime,
        faction: faction,
        seedSlot: seedSlot,
      );

  static void _renderProgressiveDamageSmokeAndFire(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double hpRatio,
    required double visualTime,
    FactionId faction = FactionId.solarHuman,
    int seedSlot = 0,
  }) {
    if (hpRatio >= 0.75) return;
    final severity = ((0.75 - hpRatio) / 0.75).clamp(0.0, 1.0);
    final seed = (seedSlot & 7) * 0.73;

    // Stage 2 (<75% HP): Charred scorch impact decal + jagged crack + intermittent sparks
    final scorchX = cx + math.cos(seed + 0.9) * radius * 0.28;
    final scorchY = cy + radius * 0.08;
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(scorchX, scorchY),
        width: radius * (0.42 + severity * 0.28),
        height: radius * (0.28 + severity * 0.20),
      ),
      Iso3D.withAlpha(const Color(0xFF0A0D14), 0.44 + severity * 0.28),
    );

    // Stage 3 (<50% HP): Visibly missing/sheared armor or wing/limb breach + exposed internal ribs + smoke!
    if (hpRatio < 0.50) {
      final breachX = cx - radius * 0.34;
      final breachY = cy - radius * 0.04;
      final br = radius * (hpRatio < 0.25 ? 0.36 : 0.26);
      // Dark sheared missing-piece cutout polygon with bright torn metal/chitin jagged rim
      Iso3D.scratchPath
        ..reset()
        ..moveTo(breachX - br, breachY - br * 0.4)
        ..lineTo(breachX - br * 0.2, breachY - br * 0.9)
        ..lineTo(breachX + br * 0.7, breachY - br * 0.2)
        ..lineTo(breachX + br * 0.3, breachY + br * 0.75)
        ..lineTo(breachX - br * 0.7, breachY + br * 0.55)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xE8070B12));
      final rimCol = faction == FactionId.gaiaMonster
          ? const Color(0xFF4ADE80)
          : (faction == FactionId.phageVirus
              ? const Color(0xFFF0ABFC)
              : (faction == FactionId.chromeCyborg
                  ? const Color(0xFF7DD3FC)
                  : const Color(0xFFCBD5E1)));
      Iso3D.strokePath(canvas, Iso3D.scratchPath, rimCol, 1.15);
      // Exposed severed internal strut / rib inside missing section
      Iso3D.drawLineRound(
        canvas,
        Offset(breachX - br * 0.55, breachY - br * 0.15),
        Offset(breachX + br * 0.38, breachY + br * 0.25),
        const Color(0xFF64748B),
        1.1,
      );
      if (hpRatio < 0.25) {
        // Secondary missing piece on opposite flank at critical HP (<25%)
        final b2x = cx + radius * 0.32;
        final b2y = cy + radius * 0.14;
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: Offset(b2x, b2y), width: br * 1.15, height: br * 0.85),
          const Color(0xE0050810),
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset(b2x, b2y), width: br * 1.15, height: br * 0.85),
          const Color(0xFFFB923C),
          1.0,
        );
      }
    }

    // Sparks at <75% HP
    final sparkPhase = (visualTime * 3.2 + seed) % 1.0;
    if (sparkPhase < 0.38) {
      final sa = visualTime * 5.0 + seed;
      final sx = scorchX + math.cos(sa) * radius * (0.20 + sparkPhase * 0.55);
      final sy = scorchY - sparkPhase * radius * 0.45;
      Iso3D.fillCircle(canvas, Offset(sx, sy), 1.6, const Color(0xFFFEF08A));
    }

    // Rising Volumetric Smoke (<50% HP) & Active Flickering Flames (<25% HP)
    if (hpRatio < 0.50) {
      final puffCount = hpRatio < 0.25 ? 4 : 3;
      for (var k = 0; k < puffCount; k++) {
        final phase = (visualTime * 0.88 + k * (1.0 / puffCount)) % 1.0;
        final ox = cx + math.sin(visualTime * 2.5 + k * 2.0 + seed) * radius * 0.30;
        final oy = cy - phase * radius * 1.12;
        final pr = radius * (0.15 + phase * 0.28) * (0.78 + severity * 0.45);
        Iso3D.fillCircle(
          canvas,
          Offset(ox, oy),
          pr,
          Iso3D.withAlpha(const Color(0xFF111827), (1.0 - phase) * 0.58),
        );
        if (hpRatio < 0.25 && phase < 0.52) {
          final flameFade = (1.0 - phase / 0.52).clamp(0.0, 1.0);
          Iso3D.fillCircle(
            canvas,
            Offset(ox, oy + 2.2),
            pr * 0.72,
            Iso3D.withAlpha(const Color(0xFFEA580C), 0.86 * flameFade),
          );
          Iso3D.fillCircle(
            canvas,
            Offset(ox, oy + 3.0),
            pr * 0.44,
            Iso3D.withAlpha(const Color(0xFFFEF08A), 0.94 * flameFade),
          );
        }
      }
    }
  }
}
