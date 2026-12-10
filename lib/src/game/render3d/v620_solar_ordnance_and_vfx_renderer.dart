import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'iso_volumetric_primitives.dart';

/// Zero-GC `O(1)` Renderer for `v6.2.0+40` Blender `3.6.23` Solar Ordnance & 4-Stage Detonation VFX:
/// - **Helioprism Thermo-Photonic Guided Missile** (`solar_missile_v620_sheet.png`: `8×1` @ `160×192` RGBA):
///   - Frames `0..3`: Cannon emergence & vertical climb ignition burn (solar-gold rocket plume + axial roll)
///   - Frames `4..5`: Stratospheric apex turnover boost (hyper-luminous cyan ion drive)
///   - Frames `6..7`: Supersonic terminal reentry dive (Mach diamond glow + aerodynamic shock edge)
/// - **Helionova-Ω 4-Stage Volumetric Pyroclastic Explosion** (`helionova_explosion_v620_sheet.png`: `4×4` @ `320×256` RGBA):
///   - Faithful `1:1` to `explosao_da_ULTIMATE HELIONOVA-Ω.jpeg`:
///     `01. Ignição / Flash` → `02. Expansão / Fireball` → `03. Condensação / Twin Mach 3.4 Toroidal Wilson Rings`
///     → `04. Pluma Madura / Towering Mushroom Cloud` (+ wind-shear tilt & permanent vitrified crater sync).
class V620SolarOrdnanceAndVfxRenderer {
  static final V620SolarOrdnanceAndVfxRenderer instance =
      V620SolarOrdnanceAndVfxRenderer._();

  V620SolarOrdnanceAndVfxRenderer._();

  static const String missileSheetAsset =
      'assets/atlases/v620/solar_missile_v620_sheet.png';
  static const String explosionSheetAsset =
      'assets/atlases/v620/helionova_explosion_v620_sheet.png';
  static const String manifestAsset =
      'assets/atlases/v620_solar_ordnance_manifest.json';

  static const int missileCols = 8;
  static const double missileFrameW = 160.0;
  static const double missileFrameH = 192.0;

  static const int expCols = 4;
  static const int expRows = 4;
  static const int expFrameCount = 16;
  static const double expFrameW = 320.0;
  static const double expFrameH = 256.0;

  ui.Image? _missileSheet;
  ui.Image? _explosionSheet;
  Future<void>? _loadFuture;

  final Paint _spritePaintA = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  final Paint _spritePaintB = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  bool get isLoaded => _missileSheet != null && _explosionSheet != null;
  bool get hasMissileSheet => _missileSheet != null;
  bool get hasExplosionSheet => _explosionSheet != null;

  /// Installs pre-decoded [ui.Image] sheets inside headless widget/golden audit tests.
  void installForTest({ui.Image? missileSheet, ui.Image? explosionSheet}) {
    if (missileSheet != null) _missileSheet = missileSheet;
    if (explosionSheet != null) _explosionSheet = explosionSheet;
  }

  Future<void> ensureLoaded() {
    if (isLoaded) return Future<void>.value();
    return _loadFuture ??= _loadInternal();
  }

  Future<void> _loadInternal() async {
    Future<ui.Image?> decodeAsset(String path) async {
      try {
        final data = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final frame = await codec.getNextFrame();
        return frame.image;
      } on Object {
        return null;
      }
    }

    _missileSheet ??= await decodeAsset(missileSheetAsset);
    _explosionSheet ??= await decodeAsset(explosionSheetAsset);
    if (!isLoaded) _loadFuture = null;
  }

  /// Evaluates the dramatic smooth 2D world+altitude screen point for a vertical-launch guided missile
  /// emerging strictly vertically from the cannon/silo muzzle `(startX, startY - muzzleLiftPx)`,
  /// accelerating cleanly into the stratosphere, gracefully turning over at apex, and plunging onto `(targetX, targetY)`.
  static ({double x, double y, double altPx, double groundX, double groundY})
      evaluateBallisticPoint({
    required double startX,
    required double startY,
    required double targetX,
    required double targetY,
    required double progress,
    required double muzzleLiftPx,
    required double peakAltitudePx,
  }) {
    final t = progress.clamp(0.0, 1.0);
    // Horizontal tracking stays locked vertically over cannon barrel during ejection (`0.0 -> 0.24`),
    // then glides smoothly via cubic S-curve into exact live target coordinates at `t = 1.0`.
    final double hT;
    if (t <= 0.24) {
      hT = 0.0;
    } else {
      final u = ((t - 0.24) / 0.76).clamp(0.0, 1.0);
      hT = u * u * (3.0 - 2.0 * u);
    }
    final gx = startX + (targetX - startX) * hT;
    final gy = startY + (targetY - startY) * hT;

    // Asymmetric altitude profile: eased heavy emergence ignition -> soaring parabolic apex -> steep supersonic dive!
    final double alt;
    if (t <= 0.24) {
      final u = t / 0.24;
      // Accelerating rocket lift straight out of the barrel muzzle collar
      alt = muzzleLiftPx + (peakAltitudePx * 0.56 - muzzleLiftPx) * (u * u);
    } else if (t <= 0.62) {
      final u = (t - 0.24) / 0.38;
      alt = peakAltitudePx * (0.56 + 0.44 * math.sin(u * math.pi * 0.5));
    } else {
      final u = (t - 0.62) / 0.38;
      // Accelerating steep terminal dive (`u^1.62`) for punchy impact feel
      alt = peakAltitudePx * (1.0 - math.pow(u, 1.62).toDouble());
    }
    return (x: gx, y: gy - alt, altPx: alt, groundX: gx, groundY: gy);
  }

  /// Renders the sculpted 3D Blender Helioprism missile from cannon-muzzle emergence through apex turnover to impact.
  void renderGuidedMissile3D(
    Canvas canvas, {
    required double startX,
    required double startY,
    required double targetX,
    required double targetY,
    required double progress,
    required double cellSize,
    required double visualTime,
    required Color primary,
    required Color accent,
    bool isNuclearUltimate = false,
  }) {
    final t = progress.clamp(0.0, 1.0);
    final muzzleLiftPx = cellSize * (isNuclearUltimate ? 1.18 : 1.52);
    final peakAltPx = math.max(
      isNuclearUltimate ? 280.0 : 225.0,
      cellSize * (isNuclearUltimate ? 10.2 : 8.2),
    );
    final cur = evaluateBallisticPoint(
      startX: startX,
      startY: startY,
      targetX: targetX,
      targetY: targetY,
      progress: t,
      muzzleLiftPx: muzzleLiftPx,
      peakAltitudePx: peakAltPx,
    );
    final eps = 0.015;
    final prev = evaluateBallisticPoint(
      startX: startX,
      startY: startY,
      targetX: targetX,
      targetY: targetY,
      progress: math.max(0.0, t - eps),
      muzzleLiftPx: muzzleLiftPx,
      peakAltitudePx: peakAltPx,
    );
    final next = evaluateBallisticPoint(
      startX: startX,
      startY: startY,
      targetX: targetX,
      targetY: targetY,
      progress: math.min(1.0, t + eps),
      muzzleLiftPx: muzzleLiftPx,
      peakAltitudePx: peakAltPx,
    );
    final dx = next.x - prev.x;
    final dy = next.y - prev.y;
    final tangentAngle = (dx * dx + dy * dy) > 0.0001
        ? math.atan2(dy, dx)
        : -math.pi * 0.5;

    // 1. Live converging ground lock warning reticle over the moving target
    final warnR = cellSize * (isNuclearUltimate ? 3.8 : 2.15);
    final pulse = 0.5 + 0.5 * math.sin(visualTime * (isNuclearUltimate ? 18.0 : 14.0));
    final retColor = isNuclearUltimate
        ? const Color(0xFFFF1744)
        : const Color(0xFFFACC15);
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(targetX, targetY),
        width: warnR * 2.0,
        height: warnR * 2.0 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(retColor, 0.09 + 0.09 * pulse),
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(targetX, targetY),
        width: warnR * 2.0,
        height: warnR * 2.0 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(retColor, 0.78),
      isNuclearUltimate ? 2.4 : 1.75,
    );
    final innerR = warnR * (1.0 - t * 0.72).clamp(0.18, 1.0);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(targetX, targetY),
        width: innerR * 2.0,
        height: innerR * 2.0 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(accent, 0.88),
      1.6,
    );

    // 2. Projected altitude-attenuated ground shadow traveling beneath the missile
    final shadowScale = (1.0 - (cur.altPx / (peakAltPx * 1.45))).clamp(0.28, 0.95);
    final shadowR = cellSize * (isNuclearUltimate ? 0.65 : 0.46) * shadowScale;
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cur.groundX + cur.altPx * 0.14, cur.groundY + 4.0),
        width: shadowR * 2.2,
        height: shadowR * 1.25,
      ),
      Color.fromRGBO(4, 9, 16, 0.36 * shadowScale),
    );

    // 3. Cannon / Silo muzzle ignition flare & expanding launch vapor collar (`t < 0.34`)
    if (t < 0.34) {
      final lu = (t / 0.34).clamp(0.0, 1.0);
      final lFade = (1.0 - lu);
      final muzzlePt = Offset(startX, startY - muzzleLiftPx + 4.0);
      final ringR = cellSize * (0.45 + lu * (isNuclearUltimate ? 2.1 : 1.55));
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: muzzlePt,
          width: ringR * 2.0,
          height: ringR * 2.0 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFF00E5FF), 0.78 * lFade),
        2.8 * lFade + 0.8,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: muzzlePt,
          width: ringR * 1.38,
          height: ringR * 1.38 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.92 * lFade),
        3.4 * lFade + 0.8,
      );
      Iso3D.fillCircle(
        canvas,
        muzzlePt,
        cellSize * (0.68 - lu * 0.25) * lFade,
        Iso3D.withAlpha(const Color(0xFFFFF8D6), 0.88 * lFade),
      );
    }

    // 4. Silky continuous curling exhaust smoke ribbon & radiant plasma wake (`O(1)`, 32 overlapping wisps)
    final double trailSpan = isNuclearUltimate ? 0.34 : 0.30;
    const int trailSteps = 32;
    final baseW = cellSize * (isNuclearUltimate ? 0.52 : 0.38);
    for (var s = trailSteps; s >= 1; s--) {
      final frac = s / trailSteps;
      final st = t - frac * trailSpan;
      if (st <= 0.0) continue;
      final sp = evaluateBallisticPoint(
        startX: startX,
        startY: startY,
        targetX: targetX,
        targetY: targetY,
        progress: st,
        muzzleLiftPx: muzzleLiftPx,
        peakAltitudePx: peakAltPx,
      );
      final swirl = math.sin(st * 44.0 + visualTime * 11.0) * baseW * 0.24 * frac;
      final puffCenter = Offset(sp.x + swirl, sp.y);
      final puffFade = (1.0 - frac);
      final puffR = baseW * (0.28 + frac * 0.96);
      if (frac > 0.28) {
        final uSmoke = ((frac - 0.28) / 0.72).clamp(0.0, 1.0);
        final smokeCol = Color.lerp(
          const Color(0xFFFDE68A),
          const Color(0xFFCBD5E1),
          uSmoke,
        )!;
        Iso3D.fillCircle(
          canvas,
          puffCenter,
          puffR * 1.18,
          Iso3D.withAlpha(smokeCol, 0.14 * puffFade),
        );
        Iso3D.fillCircle(
          canvas,
          puffCenter,
          puffR * 0.76,
          Iso3D.withAlpha(smokeCol, 0.22 * puffFade),
        );
      } else {
        final hotCol = (t >= 0.30 && t <= 0.64)
            ? const Color(0xFF38BDF8)
            : const Color(0xFFFF8C1A);
        Iso3D.fillCircle(
          canvas,
          puffCenter,
          puffR * 1.18,
          Iso3D.withAlpha(hotCol, 0.42 * puffFade),
        );
        Iso3D.fillCircle(
          canvas,
          puffCenter,
          puffR * 0.56,
          Iso3D.withAlpha(const Color(0xFFFFFBEB), 0.72 * puffFade),
        );
      }
    }

    // 5. Render sculpted 3D Blender Helioprism Missile sprite aligned to flight tangent (+ muzzle exit clip)
    final double sizeScale = isNuclearUltimate ? 1.0 : 0.78;
    final drawW = math.max(46.0, cellSize * 2.55) * sizeScale;
    final drawH = drawW * (missileFrameH / missileFrameW);
    final muzzleClipY = startY - muzzleLiftPx + cellSize * 0.28;

    canvas.save();
    if (t < 0.14) {
      // Clip strictly above the physical barrel lip so the missile emerges out of the cannon shaft!
      canvas.clipRect(
        Rect.fromLTRB(
          startX - drawW * 1.6,
          cur.y - drawH * 1.4,
          startX + drawW * 1.6,
          muzzleClipY,
        ),
      );
    }
    canvas.translate(cur.x, cur.y);
    canvas.rotate(tangentAngle + math.pi * 0.5);

    final sheet = _missileSheet;
    if (sheet != null) {
      final int frameIdx;
      if (t < 0.32) {
        frameIdx = (visualTime * 16.0).floor() & 3; // frames 0..3: climb roll + fire burn
      } else if (t < 0.64) {
        frameIdx = 4 + ((visualTime * 12.0).floor() & 1); // frames 4..5: ion boost turnover
      } else {
        frameIdx = 6 + ((visualTime * 18.0).floor() & 1); // frames 6..7: supersonic terminal dive
      }
      final src = Rect.fromLTWH(
        frameIdx * missileFrameW,
        0.0,
        missileFrameW,
        missileFrameH,
      );
      final dst = Rect.fromLTWH(
        -drawW * 0.5,
        -drawH * 0.44,
        drawW,
        drawH,
      );
      _spritePaintA.color = const Color(0xFFFFFFFF);
      canvas.drawImageRect(sheet, src, dst, _spritePaintA);
    } else {
      // Clean stylized Helioprism fallback silhouette before async GPU decode finishes
      final h = drawH * 0.36;
      final w = drawW * 0.13;
      Iso3D.scratchPath
        ..reset()
        ..moveTo(0.0, -h)
        ..lineTo(w, -h * 0.42)
        ..lineTo(w, h * 0.46)
        ..lineTo(w * 2.1, h * 0.72)
        ..lineTo(w * 0.8, h * 0.64)
        ..lineTo(-w * 0.8, h * 0.64)
        ..lineTo(-w * 2.1, h * 0.72)
        ..lineTo(-w, h * 0.46)
        ..lineTo(-w, -h * 0.42)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFFF1F5F9));
      Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0xFFFACC15), 1.6);
      Iso3D.fillCircle(canvas, Offset(0.0, -h * 0.10), w * 0.62, accent);
      Iso3D.fillCircle(canvas, Offset(0.0, h * 0.78), w * 1.15, const Color(0xFFFF9800));
    }
    canvas.restore();
  }

  /// Renders the 4-stage Blender `Helionova-Ω` volumetric pyroclastic mushroom explosion faithful `1:1`
  /// to `explosao_da_ULTIMATE HELIONOVA-Ω.jpeg`, smoothly cross-fading across all 16 baked frames
  /// with layered ground shockwave rings, ballistic embers, thermal fallout rim & subtle wind shear.
  void renderHelionovaExplosion4Stage(
    Canvas canvas, {
    required double impactX,
    required double impactY,
    required double progress,
    required double radiusCells,
    required double cellSize,
    required Color primary,
    required Color accent,
    double windShearRad = 0.0,
    bool isNuclearUltimate = true,
  }) {
    final p = progress.clamp(0.0, 1.0);
    final fade = (1.0 - math.max(0.0, (p - 0.80) / 0.20)).clamp(0.0, 1.0);
    final blastR = radiusCells * cellSize;
    final groundPt = Offset(impactX, impactY);

    // 1. Top-down tactical ground blast rings (`Thermal Fallout Ring`, `Mach 3.4 Shockwave Front`, `Inner Epicenter`)
    if (p < 0.78) {
      final su = (p / 0.78).clamp(0.0, 1.0);
      final easeShock = 1.0 - math.pow(1.0 - su, 2.4).toDouble();
      final shockFade = (1.0 - su) * (1.0 - su * 0.35);
      final outerR = blastR * (0.20 + easeShock * 1.18);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: groundPt,
          width: outerR * 2.0,
          height: outerR * 2.0 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFFF1F5F9), 0.74 * shockFade),
        (isNuclearUltimate ? 5.2 : 3.2) * shockFade + 1.0,
      );
      final thermalR = blastR * (0.14 + easeShock * 0.84);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: groundPt,
          width: thermalR * 2.0,
          height: thermalR * 2.0 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.82 * shockFade),
        (isNuclearUltimate ? 3.8 : 2.4) * shockFade + 0.8,
      );
    }

    // 2. Incandescent ground epicenter glow (bright white-cyan core fading into molten amber thermal ring)
    final epiFade = (1.0 - p * 0.92).clamp(0.0, 1.0);
    final epiR = blastR * (isNuclearUltimate ? 0.42 : 0.48) * (0.7 + 0.45 * math.sin(math.min(1.0, p * 3.0) * math.pi * 0.5));
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: groundPt,
        width: epiR * 2.2,
        height: epiR * 2.2 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(const Color(0xFFFF8C1A), 0.48 * epiFade),
    );
    if (p < 0.32) {
      final coreFade = (1.0 - p / 0.32).clamp(0.0, 1.0);
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: groundPt,
          width: epiR * 1.35,
          height: epiR * 1.35 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFFB2F5FF), 0.84 * coreFade),
      );
    }

    // 3. Smooth dual-frame cross-faded 16-frame Blender volumetric mushroom cloud sequence
    final sheet = _explosionSheet;
    final double spriteW = math.max(
      isNuclearUltimate ? 220.0 : 148.0,
      blastR * (isNuclearUltimate ? 2.55 : 2.95),
    );
    final double spriteH = spriteW * (expFrameH / expFrameW);

    // Non-linear dramatic timeline matching the reference metadata:
    //   0.00..0.09 -> Flash (frames 0..1)
    //   0.09..0.24 -> Fireball dome (frames 2..4)
    //   0.24..0.58 -> Twin Mach 3.4 Toroidal Wilson Cloud Rings (frames 5..9)
    //   0.58..1.00 -> Towering Mature Volcanic Mushroom Cloud (frames 10..15)
    final double timelineF;
    if (p < 0.09) {
      timelineF = (p / 0.09) * 1.5;
    } else if (p < 0.24) {
      timelineF = 1.5 + ((p - 0.09) / 0.15) * 3.0;
    } else if (p < 0.58) {
      timelineF = 4.5 + ((p - 0.24) / 0.34) * 5.2;
    } else {
      timelineF = 9.7 + ((p - 0.58) / 0.42) * 5.3;
    }
    final clampedF = timelineF.clamp(0.0, (expFrameCount - 1).toDouble());
    final f0 = clampedF.floor();
    final f1 = math.min(expFrameCount - 1, f0 + 1);
    final blend = clampedF - f0;

    if (sheet != null) {
      canvas.save();
      canvas.translate(impactX, impactY);
      final clampedShear = (windShearRad * p * 0.45).clamp(-0.11, 0.11);
      if (clampedShear.abs() > 0.001) {
        canvas.skew(clampedShear, 0.0);
      }
      final grow = 0.88 + 0.18 * math.sin(math.min(1.0, p * 1.4) * math.pi * 0.5);
      final dw = spriteW * grow;
      final dh = spriteH * grow;
      final dst = Rect.fromLTWH(-dw * 0.50, -dh * 0.84, dw, dh);

      Rect frameRect(int idx) => Rect.fromLTWH(
            (idx % expCols) * expFrameW,
            (idx ~/ expCols) * expFrameH,
            expFrameW,
            expFrameH,
          );

      final a0 = ((1.0 - blend * 0.65) * fade).clamp(0.0, 1.0);
      _spritePaintA.color = Color.fromRGBO(255, 255, 255, a0);
      canvas.drawImageRect(sheet, frameRect(f0), dst, _spritePaintA);
      if (f1 != f0 && blend > 0.02) {
        final a1 = (blend * fade).clamp(0.0, 1.0);
        _spritePaintB.color = Color.fromRGBO(255, 255, 255, a1);
        canvas.drawImageRect(sheet, frameRect(f1), dst, _spritePaintB);
      }
      canvas.restore();
    } else {
      // Fallback volumetric mushroom cap if sheet hasn't finished decoding
      final stemH = blastR * (0.28 + p * 0.72);
      final capC = Offset(impactX, impactY - stemH);
      final capR = blastR * (0.28 + 0.34 * math.sin(math.min(1.0, p * 1.6) * math.pi * 0.5));
      Iso3D.drawLineRound(canvas, groundPt, capC, Iso3D.withAlpha(const Color(0xFFFF8C1A), 0.78 * fade), blastR * 0.22);
      Iso3D.fillOval(canvas, Rect.fromCenter(center: capC, width: capR * 2.2, height: capR * 1.35), Iso3D.withAlpha(const Color(0xFFF59E0B), 0.88 * fade));
      Iso3D.fillOval(canvas, Rect.fromCenter(center: capC.translate(0, capR * 0.1), width: capR * 2.9, height: capR * 0.52), Iso3D.withAlpha(const Color(0xFFE2E8F0), 0.48 * fade));
    }

    // 4. Crisp ballistic ejection spark streaks during Fireball Expansion (`0.06 <= p <= 0.34`)
    if (p >= 0.06 && p <= 0.34) {
      final sp = ((p - 0.06) / 0.28).clamp(0.0, 1.0);
      final sFade = 1.0 - sp;
      const int sparkCount = 12;
      for (var k = 0; k < sparkCount; k++) {
        final ang = -math.pi * 0.08 - (k / (sparkCount - 1)) * math.pi * 0.84;
        final speed = 0.55 + ((k * 37) % 10) * 0.065;
        final dist0 = blastR * speed * sp * 0.72;
        final dist1 = blastR * speed * (sp + 0.14) * 0.86;
        final grav = blastR * 0.26 * sp * sp;
        final p0 = Offset(impactX + math.cos(ang) * dist0, impactY + math.sin(ang) * dist0 * 0.78 + grav - 8.0);
        final p1 = Offset(impactX + math.cos(ang) * dist1, impactY + math.sin(ang) * dist1 * 0.78 + grav - 8.0);
        Iso3D.drawLineRound(
          canvas,
          p0,
          p1,
          Iso3D.withAlpha(k.isEven ? const Color(0xFFFEF08A) : accent, 0.90 * sFade),
          isNuclearUltimate ? 2.2 : 1.5,
        );
      }
    }

    // 5. Crisp upper translucent white atmospheric refraction ring highlighting Stage 03 Mach 3.4 condensation
    if (p >= 0.24 && p <= 0.62) {
      final wu = ((p - 0.24) / 0.38).clamp(0.0, 1.0);
      final wAlpha = math.sin(wu * math.pi) * 0.42 * fade;
      final ringY = impactY - spriteH * (0.48 + wu * 0.10);
      final ringW = spriteW * (0.64 + wu * 0.28);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(impactX, ringY), width: ringW, height: ringW * 0.16),
        Color.fromRGBO(244, 248, 255, wAlpha),
        isNuclearUltimate ? 3.2 : 2.1,
      );
    }
  }
}
