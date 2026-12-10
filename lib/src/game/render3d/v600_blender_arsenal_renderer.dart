import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'iso_volumetric_primitives.dart';

class V600WeaponSheetEntry {
  final String specId;
  final int row;
  final int cols;
  final int frameSize;
  final double anchorX;
  final double anchorY;

  const V600WeaponSheetEntry({
    required this.specId,
    required this.row,
    required this.cols,
    required this.frameSize,
    required this.anchorX,
    required this.anchorY,
  });
}

class V600DragonSheetEntry {
  final String specId;
  final ui.Image image;
  final int row;
  final int dirs;
  final int posesPerDir;
  final int frameSize;
  final double anchorX;
  final double anchorY;

  const V600DragonSheetEntry({
    required this.specId,
    required this.image,
    required this.row,
    required this.dirs,
    required this.posesPerDir,
    required this.frameSize,
    required this.anchorX,
    required this.anchorY,
  });
}

/// `O(1)` Zero-GC Blender `3.6.23` EEVEE PBR Renderer for the **24 New `v6.0.0+38` Entities**:
/// - **6 Giant Automated Dual-Mode Siege Artilleries** (`wep_solar_siege_colossus` & 5 counterparts)
/// - **6 Subterranean Emerging `ULTIMATE-Ω` Nuclear Superweapons** (`ult_solar_vance_helionova` & 5 counterparts)
///   with **5-Stage Horizon Clip-Plane Ground-Hole Emergence (`0% → 100%`)**
/// - **12 Special Apex Flying Dragons** (`spc_solar_draco_eclipse` Crimson Red Laser,
///   `spc_solar_draco_solaris` Black & Purple Fire Quasar Meteors, & 10 faction counterparts)
class V600BlenderArsenalRenderer {
  V600BlenderArsenalRenderer._();

  static final V600BlenderArsenalRenderer instance =
      V600BlenderArsenalRenderer._();

  static const String manifestAssetPath =
      'assets/atlases/v600_arsenal_manifest.json';

  static final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  static final Paint _holeDarkPaint = Paint()
    ..color = const Color(0xFF040911)
    ..isAntiAlias = true;

  static final Paint _holeRimRockPaint = Paint()
    ..color = const Color(0xFF3E3A33)
    ..isAntiAlias = true;

  static final Paint _holeRimLightPaint = Paint()
    ..color = const Color(0xFF6B6254)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0
    ..isAntiAlias = true;

  ui.Image? _weaponsImage;
  final Map<String, V600WeaponSheetEntry> _weapons =
      <String, V600WeaponSheetEntry>{};
  final Map<String, V600DragonSheetEntry> _dragons =
      <String, V600DragonSheetEntry>{};

  bool _loaded = false;
  Future<void>? _loadingFuture;

  bool get isLoaded =>
      _loaded && _weaponsImage != null && _weapons.isNotEmpty && _dragons.isNotEmpty;

  bool hasWeapon(String specId) =>
      _weaponsImage != null && _weapons.containsKey(specId);

  bool hasDragon(String specId) => _dragons.containsKey(specId);

  bool hasAny(String specId) => hasWeapon(specId) || hasDragon(specId);

  int get weaponCount => _weapons.length;
  int get dragonCount => _dragons.length;

  /// Preloads all `v6.0.0` Blender 3D PBR weapon & dragon sprite sheets in parallel at boot.
  Future<void> preloadFromBundle() {
    if (_loaded) return Future<void>.value();
    return _loadingFuture ??= _loadWithLoader(
      readText: (p) => rootBundle.loadString(p),
      readBytes: (p) async {
        final bd = await rootBundle.load(p);
        return bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
      },
    );
  }

  /// Headless test loader using custom text/byte callbacks (100% WebAssembly-safe).
  Future<void> preloadWithCustomLoader({
    required Future<String> Function(String path) readText,
    required Future<Uint8List> Function(String path) readBytes,
    bool forceReload = false,
  }) async {
    if (_loaded && !forceReload) return;
    _loaded = false;
    _loadingFuture = null;
    await _loadWithLoader(readText: readText, readBytes: readBytes);
  }

  Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  Future<void> _loadWithLoader({
    required Future<String> Function(String path) readText,
    required Future<Uint8List> Function(String path) readBytes,
  }) async {
    try {
      final raw = await readText(manifestAssetPath);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final weaponsAsset = map['weaponsAsset'] as String;
      final dragonsJson =
          (map['dragons'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

      final uniqueDragonAssets = <String>{};
      for (final v in dragonsJson.values) {
        uniqueDragonAssets.add((v as Map<String, dynamic>)['asset'] as String);
      }

      final decodedByAsset = <String, ui.Image>{};
      final allAssets = <String>[weaponsAsset, ...uniqueDragonAssets];
      final images = await Future.wait<ui.Image>(
        allAssets.map((a) async => _decodeImage(await readBytes(a))),
      );
      for (var i = 0; i < allAssets.length; i++) {
        decodedByAsset[allAssets[i]] = images[i];
      }

      _weaponsImage = decodedByAsset[weaponsAsset];
      _weapons.clear();
      final weaponsJson =
          (map['weapons'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
      for (final e in weaponsJson.entries) {
        final m = e.value as Map<String, dynamic>;
        _weapons[e.key] = V600WeaponSheetEntry(
          specId: e.key,
          row: (m['row'] as num).toInt(),
          cols: (m['cols'] as num?)?.toInt() ?? 4,
          frameSize: (m['frameSize'] as num?)?.toInt() ?? 144,
          anchorX: (m['anchorX'] as num?)?.toDouble() ?? 0.50,
          anchorY: (m['anchorY'] as num?)?.toDouble() ?? 0.78,
        );
      }

      _dragons.clear();
      for (final e in dragonsJson.entries) {
        final m = e.value as Map<String, dynamic>;
        final img = decodedByAsset[m['asset'] as String];
        if (img == null) continue;
        _dragons[e.key] = V600DragonSheetEntry(
          specId: e.key,
          image: img,
          row: (m['row'] as num).toInt(),
          dirs: (m['dirs'] as num?)?.toInt() ?? 8,
          posesPerDir: (m['posesPerDir'] as num?)?.toInt() ?? 3,
          frameSize: (m['frameSize'] as num?)?.toInt() ?? 112,
          anchorX: (m['anchorX'] as num?)?.toDouble() ?? 0.50,
          anchorY: (m['anchorY'] as num?)?.toDouble() ?? 0.62,
        );
      }
      _loaded = _weaponsImage != null && _weapons.isNotEmpty;
    } catch (_) {
      _loaded = false;
    }
  }

  /// Renders a `v6.0.0` Super-Weapon (Bimodal Siege Artillery OR Subterranean `ULTIMATE-Ω` Reactor).
  ///
  /// For `ULTIMATE-Ω` reactors (`spec.isSubterraneanEmergence`), executes the full **5-Stage
  /// Subterranean Ground-Hole Emergence (`0% → 100%`)** via Zero-GC **Horizon Clip-Plane**!
  ///
  /// [weaponStateCol]: `0=Idle/Ready`, `1=Locking`, `2=Firing/Launch`, `3=BombBarrage/Reloading`.
  bool renderSuperWeapon(
    Canvas canvas, {
    required GameObjectSpec spec,
    required double cx,
    required double cy,
    required double radius,
    required Color primary,
    required Color accent,
    required double visualTime,
    bool underConstruction = false,
    double constructionProgress = 1.0,
    int weaponStateCol = 0,
    double hpRatio = 1.0,
    int seedSlot = 0,
  }) {
    final img = _weaponsImage;
    final entry = _weapons[spec.id];
    if (img == null || entry == null) return false;

    final p = underConstruction ? constructionProgress.clamp(0.0, 1.0) : 1.0;
    final drawSize = radius * (spec.isUltimateReactor ? 3.25 : 3.05);
    final holeW = radius * 2.48;
    final holeH = holeW * Iso3D.tiltY * 0.96;

    // 1. Subterranean Ground-Hole Chasm for ULTIMATE-Ω reactors (always sits inside open breach!)
    if (spec.isSubterraneanEmergence) {
      if (p < 0.20) {
        // STAGE 1 (0%–20%): Sub-crustal ground fissure & blinding Cherenkov cyan/faction glow!
        final ft = (p / 0.20).clamp(0.12, 1.0);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: Offset(cx, cy), width: holeW * 0.85 * ft, height: holeH * 0.85 * ft),
          Iso3D.withAlpha(accent, 0.32 + 0.28 * math.sin(visualTime * 9.0).abs()),
        );
        for (var k = 0; k < 6; k++) {
          final a = k * (math.pi / 3.0) + seedSlot * 0.4;
          final len = radius * (0.65 + 0.65 * ft);
          final tip = Offset(cx + math.cos(a) * len, cy + math.sin(a) * len * Iso3D.tiltY);
          Iso3D.drawLineRound(canvas, Offset(cx, cy), tip, Iso3D.withAlpha(accent, 0.85), 2.8 * ft);
          Iso3D.drawLineButt(canvas, Offset(cx, cy), tip, Colors.white, 1.1 * ft);
        }
        return true;
      }

      // STAGE 2–5 (20%–100%): Fractured circular/octagonal dark ground borehole!
      final openT = ((p - 0.18) / 0.24).clamp(0.28, 1.0);
      final curW = holeW * openT;
      final curH = holeH * openT;
      final holeRect = Rect.fromCenter(center: Offset(cx, cy + 2.0), width: curW, height: curH);
      // Outer fractured rock collar
      canvas.drawOval(holeRect.inflate(radius * 0.22), _holeRimRockPaint);
      // Deep dark borehole pit (Z < 0)
      canvas.drawOval(holeRect, _holeDarkPaint);
      // Inner Cherenkov subterranean reactor pit glow
      Iso3D.strokeOval(
        canvas,
        holeRect.deflate(curW * 0.14),
        Iso3D.withAlpha(accent, 0.48 + 0.18 * math.sin(visualTime * 5.0)),
        1.8,
      );
      // Radial fractures around rim
      for (var k = 0; k < 8; k++) {
        final a = k * (math.pi * 0.25) + 0.22;
        final p0 = Offset(cx + math.cos(a) * curW * 0.50, cy + 2.0 + math.sin(a) * curH * 0.50);
        final p1 = Offset(cx + math.cos(a) * curW * 0.66, cy + 2.0 + math.sin(a) * curH * 0.66);
        Iso3D.drawLineButt(canvas, p0, p1, const Color(0xFF1F1D1A), 1.7);
      }

      if (p < 0.38) {
        // Sliding octagonal blast doors parting sideways!
        final doorGap = ((p - 0.20) / 0.18).clamp(0.0, 1.0) * (curW * 0.42);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: Offset(cx - doorGap, cy + 2.0), width: curW * 0.46, height: curH * 0.46),
          const Color(0xFF475569),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: Offset(cx + doorGap, cy + 2.0), width: curW * 0.46, height: curH * 0.46),
          const Color(0xFF475569),
        );
        canvas.drawOval(holeRect, _holeRimLightPaint);
        return true;
      }

      // STAGE 3–5 (38%–100%): HORIZON CLIP-PLANE ZERO-GC VERTICAL EMERGENCE!
      final emergeT = ((p - 0.36) / 0.64).clamp(0.0, 1.0);
      final eased = 1.0 - math.pow(1.0 - emergeT, 2.2).toDouble();
      final col = weaponStateCol.clamp(0, entry.cols - 1);
      final src = Rect.fromLTWH(
        (col * entry.frameSize).toDouble(),
        (entry.row * entry.frameSize).toDouble(),
        entry.frameSize.toDouble(),
        entry.frameSize.toDouble(),
      );
      final dropPx = (1.0 - eased) * (drawSize * 0.72);
      final dst = Rect.fromLTWH(
        cx - drawSize * entry.anchorX,
        cy - drawSize * entry.anchorY + dropPx,
        drawSize,
        drawSize,
      );

      if (underConstruction && p < 0.99) {
        canvas.save();
        // Clip strictly above the front/south rim of the borehole so mesh rises cleanly out of the pit!
        canvas.clipRect(
          Rect.fromLTRB(
            cx - drawSize,
            cy - drawSize * 1.4,
            cx + drawSize,
            cy + curH * 0.44,
          ),
        );
        canvas.drawImageRect(img, src, dst, _spritePaint);
        canvas.restore();

        // Front lip stroke + billowing ionized emergence steam!
        canvas.drawArc(holeRect, 0.08, math.pi - 0.16, false, _holeRimLightPaint);
        for (var s = 0; s < 5; s++) {
          final sp = (visualTime * 0.85 + s * 0.2) % 1.0;
          final sx = cx + math.sin(s * 2.1 + visualTime) * curW * 0.34;
          final sy = cy + 2.0 - sp * radius * 1.35;
          Iso3D.fillCircle(
            canvas,
            Offset(sx, sy),
            radius * (0.20 + sp * 0.28),
            Iso3D.withAlpha(accent, (1.0 - sp) * 0.26),
          );
        }
      } else {
        canvas.drawImageRect(img, src, dst, _spritePaint);
      }

      if (weaponStateCol == 1) {
        // Pulsing optical target-lock charging ring around reactor
        final pulse = 0.5 + 0.5 * math.sin(visualTime * 16.0);
        Iso3D.strokeOval(
          canvas,
          holeRect.inflate(6.0 + pulse * 8.0),
          Iso3D.withAlpha(accent, 0.78),
          2.6,
        );
      }
      if (!underConstruction && hpRatio < 0.65) {
        Iso3D.drawBattleDamage3D(
          canvas,
          cx: cx,
          cy: cy,
          zRoof: radius * 1.1,
          radius: radius * 0.95,
          hpRatio: hpRatio,
          visualTime: visualTime,
          seedSlot: seedSlot,
        );
      }
      return true;
    }

    // 2. Giant Automated Dual-Mode Siege Artillery (`wep_solar_siege_colossus` & 5 counterparts)
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy + 2.0,
      width: radius * 2.35,
      depth: radius * 2.05,
      altitudeZ: 0.0,
      alpha: 0.42,
    );
    final col = weaponStateCol.clamp(0, entry.cols - 1);
    final src = Rect.fromLTWH(
      (col * entry.frameSize).toDouble(),
      (entry.row * entry.frameSize).toDouble(),
      entry.frameSize.toDouble(),
      entry.frameSize.toDouble(),
    );
    final dst = Rect.fromLTWH(
      cx - drawSize * entry.anchorX,
      cy - drawSize * entry.anchorY,
      drawSize,
      drawSize,
    );
    if (underConstruction && p < 0.99) {
      final clipTop = dst.bottom - dst.height * (0.12 + 0.88 * p);
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(dst.left - 8, clipTop, dst.right + 8, dst.bottom + 8));
      canvas.drawImageRect(img, src, dst, _spritePaint);
      canvas.restore();
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy), width: radius * 2.3, height: radius * 2.3 * Iso3D.tiltY),
        Iso3D.withAlpha(accent, 0.55),
        1.6,
      );
    } else {
      canvas.drawImageRect(img, src, dst, _spritePaint);
    }

    // Active charging telegraph ring (`1=Long Orbital Laser 1.5s`, `3=Close Radial Bombs 0.6s`)
    if (!underConstruction && weaponStateCol == 1) {
      final pulse = 0.5 + 0.5 * math.sin(visualTime * 14.0);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy), width: radius * (2.2 + pulse * 0.5), height: radius * (2.2 + pulse * 0.5) * Iso3D.tiltY),
        Iso3D.withAlpha(primary, 0.75),
        2.2,
      );
    } else if (!underConstruction && weaponStateCol == 3) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cx, cy), width: radius * 3.1, height: radius * 3.1 * Iso3D.tiltY),
        const Color(0xCCFF9800),
        2.4,
      );
    }
    if (!underConstruction && hpRatio < 0.65) {
      Iso3D.drawBattleDamage3D(
        canvas,
        cx: cx,
        cy: cy,
        zRoof: radius * 1.15,
        radius: radius * 0.90,
        hpRatio: hpRatio,
        visualTime: visualTime,
        seedSlot: seedSlot,
      );
    }
    return true;
  }

  /// Renders any of the **12 Special Apex Flying Dragons** (`spc_*`) across 8 canonical
  /// directions × continuous `60–144 FPS` wing-flap & roaring breath-attack states!
  bool renderApexDragon(
    Canvas canvas, {
    required GameObjectSpec spec,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    bool isFiring = false,
    double shieldRatio = 0.0,
    double hpRatio = 1.0,
    int seedSlot = 0,
    bool drawGroundShadow = true,
  }) {
    final entry = _dragons[spec.id];
    if (entry == null) return false;

    final normYaw = ((yaw % (2.0 * math.pi)) + (2.0 * math.pi)) % (2.0 * math.pi);
    final dirRow = ((normYaw / (2.0 * math.pi)) * 8.0).round() & 7;

    // Smooth flapping cycle (WingsUp <-> WingsDown) or RoarAttack when firing!
    final flapCycle = math.sin(visualTime * 6.8 + seedSlot * 1.37);
    final pose = isFiring ? 2 : (flapCycle >= 0.0 ? 0 : 1);
    final col = dirRow * entry.posesPerDir + pose;

    final altLift = 18.0 + flapCycle * 3.8;
    final drawSize = radius * 4.45;

    if (drawGroundShadow) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy + 2.0,
        width: radius * 2.55,
        depth: radius * 2.05,
        altitudeZ: altLift * 0.65,
        alpha: 0.40,
      );
    }

    final src = Rect.fromLTWH(
      (col * entry.frameSize).toDouble(),
      (entry.row * entry.frameSize).toDouble(),
      entry.frameSize.toDouble(),
      entry.frameSize.toDouble(),
    );
    final dst = Rect.fromLTWH(
      cx - drawSize * entry.anchorX,
      cy - altLift - drawSize * entry.anchorY,
      drawSize,
      drawSize,
    );
    canvas.drawImageRect(entry.image, src, dst, _spritePaint);

    // Subtle energy aura matching dragon attack identity (Red Laser vs Black-Purple Quasar Fire!)
    if (isFiring) {
      final auraCol = spec.isRedLaserDragon
          ? const Color(0x88FF1744)
          : const Color(0x88A855F7);
      final fx = cx + math.cos(yaw) * radius * 1.15;
      final fy = cy - altLift + math.sin(yaw) * radius * 0.55;
      Iso3D.fillCircle(canvas, Offset(fx, fy), radius * 0.42, auraCol);
      Iso3D.fillCircle(
        canvas,
        Offset(fx, fy),
        radius * 0.20,
        spec.isQuasarMeteorDragon ? const Color(0xFF090414) : Colors.white,
      );
    }

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: altLift + radius * 0.5,
        radius: radius * 1.55,
        shieldColor: spec.isRedLaserDragon ? const Color(0xFFFF3D71) : accent,
        intensity: (0.45 + 0.55 * shieldRatio).clamp(0.25, 1.0),
      );
    }
    if (hpRatio < 0.65) {
      Iso3D.drawBattleDamage3D(
        canvas,
        cx: cx,
        cy: cy,
        zRoof: altLift + radius * 0.65,
        radius: radius * 0.90,
        hpRatio: hpRatio,
        visualTime: visualTime,
        seedSlot: seedSlot,
      );
    }
    return true;
  }

  /// Renders a progressive bottom-to-top laser-sintered slice (`armorCoverage ∈ [0..1]`) of any
  /// sculpted Blender `3.6.23` 3D PBR Apex Dragon aligned to [altLift], returning the active
  /// screen-space `scanlineY` so the osteogenesis renderer can draw glowing laser sparks along
  /// the exact bone-to-scale materialization wavefront (`O(1)` Zero-GC).
  double? renderApexDragonFormationSlice(
    Canvas canvas, {
    required GameObjectSpec spec,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required double altLift,
    required double armorCoverage,
    required double flapCycle,
  }) {
    final entry = _dragons[spec.id];
    if (entry == null) return null;
    final cov = armorCoverage.clamp(0.0, 1.0);
    if (cov <= 0.005) return null;

    final normYaw = ((yaw % (2.0 * math.pi)) + (2.0 * math.pi)) % (2.0 * math.pi);
    final dirRow = ((normYaw / (2.0 * math.pi)) * 8.0).round() & 7;
    final pose = flapCycle >= 0.0 ? 0 : 1;
    final col = dirRow * entry.posesPerDir + pose;
    final drawSize = radius * 4.45;

    final src = Rect.fromLTWH(
      (col * entry.frameSize).toDouble(),
      (entry.row * entry.frameSize).toDouble(),
      entry.frameSize.toDouble(),
      entry.frameSize.toDouble(),
    );
    final dst = Rect.fromLTWH(
      cx - drawSize * entry.anchorX,
      cy - altLift - drawSize * entry.anchorY,
      drawSize,
      drawSize,
    );

    if (cov >= 0.995) {
      canvas.drawImageRect(entry.image, src, dst, _spritePaint);
      return cy - altLift;
    }

    final activeTop = dst.top + dst.height * 0.10;
    final activeBottom = dst.bottom - dst.height * 0.08;
    final scanY = activeBottom - (activeBottom - activeTop) * cov;

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(dst.left - 4.0, scanY, dst.right + 4.0, dst.bottom + 6.0));
    canvas.drawImageRect(entry.image, src, dst, _spritePaint);
    canvas.restore();
    return scanY;
  }

  /// Draws a crisp standalone icon preview of any `v6.0.0` Weapon or Dragon inside a UI card!
  bool drawArsenalIcon(Canvas canvas, String specId, Rect bounds) {
    final wImg = _weaponsImage;
    final wEntry = _weapons[specId];
    if (wImg != null && wEntry != null) {
      final src = Rect.fromLTWH(
        0.0,
        (wEntry.row * wEntry.frameSize).toDouble(),
        wEntry.frameSize.toDouble(),
        wEntry.frameSize.toDouble(),
      );
      canvas.drawImageRect(wImg, src, bounds, _spritePaint);
      return true;
    }
    final dEntry = _dragons[specId];
    if (dEntry != null) {
      // Showcase dramatic SE diagonal (dir 1) WingsUp pose!
      final src = Rect.fromLTWH(
        (1 * dEntry.posesPerDir * dEntry.frameSize).toDouble(),
        (dEntry.row * dEntry.frameSize).toDouble(),
        dEntry.frameSize.toDouble(),
        dEntry.frameSize.toDouble(),
      );
      canvas.drawImageRect(dEntry.image, src, bounds, _spritePaint);
      return true;
    }
    return false;
  }
}
