import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

enum VolumetricVfxKind {
  empSparkRing,
  photonicShieldDome,
  bioPandemicCloud,
  mushroomExplosion,
  quasarBeamStorm,
}

class VolumetricVfxInstance {
  final VolumetricVfxKind kind;
  final Offset worldCell;
  final double maxRadiusCells;
  final Color primary;
  final Color accent;
  final double totalTtl;
  double ttl;

  VolumetricVfxInstance({
    required this.kind,
    required this.worldCell,
    required this.maxRadiusCells,
    required this.primary,
    required this.accent,
    required this.totalTtl,
  }) : ttl = totalTtl;
}

/// Renders 3D Volumetric Powers, EMP Spark Rings, Bio-Chemical Clouds,
/// Multi-Stage Mushroom Explosions, Twin Continuous Laser Beams & Smoke Trails.
/// Strictly Zero-GC per frame via shared `Iso3D` paints & cached unit-space shaders.
class Vfx3DModels {
  static const Rect _unitRect = Rect.fromLTRB(-1.0, -1.0, 1.0, 1.0);
  static final Map<int, Shader> _cloudPuffShaders = <int, Shader>{};
  static final Map<int, Shader> _mushroomCapShaders = <int, Shader>{};

  static Shader _unitCloudShader(Color col, double cloudAlpha) {
    final qAlpha = (cloudAlpha.clamp(0.0, 1.0) * 16).round();
    final key = ((col.toARGB32() & 0x00FFFFFF) << 5) | qAlpha;
    final existing = _cloudPuffShaders[key];
    if (existing != null) return existing;
    if (_cloudPuffShaders.length >= 128) _cloudPuffShaders.clear();
    final eff = qAlpha / 16.0;
    final created = RadialGradient(
      colors: <Color>[
        Iso3D.withAlpha(col, 0.42 * eff),
        Iso3D.withAlpha(const Color(0xFF22C55E), 0.20 * eff),
        const Color(0x0010B981),
      ],
    ).createShader(_unitRect);
    _cloudPuffShaders[key] = created;
    return created;
  }

  static Shader _unitMushroomCapShader(double fade) {
    final qFade = (fade.clamp(0.0, 1.0) * 16).round();
    final existing = _mushroomCapShaders[qFade];
    if (existing != null) return existing;
    final eff = qFade / 16.0;
    final created = RadialGradient(
      center: const Alignment(-0.2, -0.3),
      colors: <Color>[
        Iso3D.withAlpha(const Color(0xFFFEF08A), 0.92 * eff),
        Iso3D.withAlpha(const Color(0xFFF97316), 0.78 * eff),
        Iso3D.withAlpha(const Color(0xFF7C2D12), 0.35 * eff),
      ],
    ).createShader(_unitRect);
    _mushroomCapShaders[qFade] = created;
    return created;
  }

  static VolumetricVfxInstance fromAbilityPulse({
    required String abilityId,
    required FactionId faction,
    required Offset worldCell,
    required double radiusCells,
    required Color primary,
    required Color accent,
  }) {
    final kind = switch (abilityId) {
      'axiom_singularity_emp' => VolumetricVfxKind.empSparkRing,
      'solar_helioprism_dome' => VolumetricVfxKind.photonicShieldDome,
      'virus_omega_outbreak' || 'gaia_bio_eruption' =>
        VolumetricVfxKind.bioPandemicCloud,
      'alien_quasar_tempest' => VolumetricVfxKind.quasarBeamStorm,
      _ => VolumetricVfxKind.mushroomExplosion,
    };
    final ttl = kind == VolumetricVfxKind.bioPandemicCloud ? 2.2 : 1.35;
    return VolumetricVfxInstance(
      kind: kind,
      worldCell: worldCell,
      maxRadiusCells: radiusCells,
      primary: primary,
      accent: accent,
      totalTtl: ttl,
    );
  }

  static void renderVolumetricVfx3D(
    Canvas canvas, {
    required VolumetricVfxInstance vfx,
    required double cellSize,
    required double visualTime,
  }) {
    if (vfx.totalTtl <= 1e-6 || vfx.maxRadiusCells <= 1e-6 || cellSize <= 0.1) {
      return;
    }
    final rawProgress = (1.0 - vfx.ttl / vfx.totalTtl).clamp(0.0, 1.0);
    if (rawProgress >= 0.99) return;
    final progQ = (rawProgress * 16.0).floor().clamp(0, 15);
    final progress = (progQ + 0.5) / 16.0;
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final cx = vfx.worldCell.dx * cellSize;
    final cy = vfx.worldCell.dy * cellSize;
    final maxRPx = (vfx.maxRadiusCells * cellSize).round().clamp(2, 511);
    final cellPx = cellSize.round().clamp(4, 127);

    final packedKey = Iso3D.packModelKey(
      specCode: 900 + vfx.kind.index,
      radiusPx: maxRPx,
      yawQ: cellPx & 31,
      turretQ: (cellPx >> 5) & 31,
      animQ: progQ,
      paletteCode: Iso3D.internPalette(vfx.kind.index, vfx.primary, vfx.accent),
    );
    if (Iso3D.drawCachedVfxHit3D(canvas, packedKey, cx, cy)) return;

    Iso3D.recordAndDrawVfx3D(
      canvas,
      cx: cx,
      cy: cy,
      packedKey: packedKey,
      recordVfxAtOrigin: (mc) => _recordVolumetricVfxAtOrigin(
        mc,
        vfx: vfx,
        cellSize: cellPx.toDouble(),
        progress: progress,
        fade: fade,
        maxR: maxRPx.toDouble(),
      ),
    );
  }

  static void _recordVolumetricVfxAtOrigin(
    Canvas canvas, {
    required VolumetricVfxInstance vfx,
    required double cellSize,
    required double progress,
    required double fade,
    required double maxR,
  }) {
    const cx = 0.0;
    const cy = 0.0;
    final visualTime = progress * 2.5;

    switch (vfx.kind) {
      case VolumetricVfxKind.empSparkRing:
        // Expanding concentric rings of discrete white-cyan electric spark bursts (`images (1).jpg`)!
        final haloColor = Iso3D.withAlpha(const Color(0xFF38BDF8), 0.42 * fade);
        final sparkColor = Iso3D.withAlpha(Colors.white, 0.92 * fade);
        final haloR = 5.4 * fade;
        Iso3D.scratchPath.reset();
        for (var ring = 0; ring < 2; ring++) {
          final rp = (progress * 1.15 - ring * 0.22).clamp(0.05, 1.0);
          final rx = maxR * rp;
          final ry = rx * Iso3D.tiltY;
          const sparkCount = 26;
          for (var k = 0; k < sparkCount; k++) {
            final a = (2 * math.pi * k) / sparkCount + ring * 0.14;
            final sx = cx + math.cos(a) * rx;
            final sy = cy + math.sin(a) * ry;
            final jitter = math.sin(visualTime * 32.0 + k * 3.1) * 3.2;

            Iso3D.fillCircle(canvas, Offset(sx, sy), haloR, haloColor);
            Iso3D.scratchPath
              ..moveTo(sx - 3.5, sy + jitter * 0.5)
              ..lineTo(sx + 3.5, sy - jitter * 0.5)
              ..moveTo(sx + jitter * 0.4, sy - 3.8)
              ..lineTo(sx - jitter * 0.4, sy + 3.8);
          }
        }
        Iso3D.strokePath(canvas, Iso3D.scratchPath, sparkColor, 1.6, round: true);

      case VolumetricVfxKind.photonicShieldDome:
        // 3D Translucent Photonic Dome + Orbital Solar Pillar (`7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`)
        final domeR =
            maxR * (0.45 + 0.55 * math.sin(progress * math.pi * 0.65));
        Iso3D.drawEnergyShieldSphere3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: domeR * 0.25,
          radius: domeR * 0.78,
          shieldColor: vfx.primary,
          intensity: fade,
        );
        // Vertical orbital beam from Zenith
        final beamW = (18.0 * fade).clamp(2.0, 22.0);
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, cy - 160),
          Offset(cx, cy),
          Iso3D.withAlpha(vfx.accent, 0.50 * fade),
          beamW,
        );
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, cy - 160),
          Offset(cx, cy),
          Iso3D.withAlpha(Colors.white, 0.78 * fade),
          beamW * 0.38,
        );

      case VolumetricVfxKind.bioPandemicCloud:
        // Billowing volumetric emerald-green & magenta toxic/nanoviral cloud (`outlive-25-4`)!
        final cloudAlpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
        if (cloudAlpha <= 0.01) return;
        final shaderPrimary = _unitCloudShader(vfx.primary, cloudAlpha);
        final shaderEmerald =
            _unitCloudShader(const Color(0xFF4ADE80), cloudAlpha);
        const puffCount = 16;
        for (var k = 0; k < puffCount; k++) {
          final angle = k * 2.39996 + progress * 0.9; // Golden-angle spiral!
          final dist = maxR * 0.78 * math.sqrt((k + 0.5) / puffCount);
          final px = cx + math.cos(angle) * dist;
          final py = cy +
              math.sin(angle) * dist * Iso3D.tiltY -
              (6.0 + progress * 18.0 + (k % 3) * 4.0) * Iso3D.zScale;
          final puffR =
              cellSize * (0.85 + (k % 4) * 0.26) * (0.75 + 0.35 * progress);
          if (puffR <= 0.1) continue;

          canvas.save();
          canvas.translate(px, py);
          canvas.scale(puffR, puffR);
          Iso3D.shaderPaint.shader =
              (k % 3 == 0) ? shaderPrimary : shaderEmerald;
          canvas.drawCircle(Offset.zero, 1.0, Iso3D.shaderPaint);
          canvas.restore();
        }

      case VolumetricVfxKind.quasarBeamStorm:
        // Twin Orbital Quasar Beams + Astral Warp Ring (`outlive2.jpg`)
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: maxR * 1.6 * progress,
            height: maxR * 1.6 * progress * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.accent, 0.75 * fade),
          2.8,
        );
        final beamOuter = Iso3D.withAlpha(vfx.primary, 0.65 * fade);
        final beamCore = Iso3D.withAlpha(Colors.white, 0.85 * fade);
        final flareCol = Iso3D.withAlpha(const Color(0xFFFACC15), fade);
        for (var b = 0; b < 5; b++) {
          final a = b * (2 * math.pi / 5) + progress * 1.4;
          final bx = cx + math.cos(a) * maxR * 0.48;
          final by = cy + math.sin(a) * maxR * 0.48 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(bx - 16, by - 130),
            Offset(bx, by),
            beamOuter,
            5.5,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(bx - 16, by - 130),
            Offset(bx, by),
            beamCore,
            2.0,
          );
          Iso3D.fillCircle(canvas, Offset(bx, by), 6.5 * fade, flareCol);
        }

      case VolumetricVfxKind.mushroomExplosion:
        // Multi-stage Nuclear / Thermo-Kinetic Mushroom Cloud (`gameon_nota-outlive25`)!
        final shockR = maxR * (0.28 + 0.72 * progress);
        // 1. Ground shockwave ring
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: shockR * 1.9,
            height: shockR * 1.9 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(const Color(0xFFFB923C), 0.70 * fade),
          4.0 * fade + 1.2,
        );
        // 2. Rising fiery mushroom stem
        final liftZ = (10.0 + progress * 38.0) * Iso3D.zScale;
        final stemW = (10.0 + maxR * 0.14) * fade;
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, cy),
          Offset(cx, cy - liftZ),
          Iso3D.withAlpha(const Color(0xFFEA580C), 0.82 * fade),
          stemW,
        );
        // 3. Billowing multi-sphere mushroom cap
        final capY = cy - liftZ;
        final capR = (14.0 + maxR * 0.34) * (0.55 + 0.45 * progress);
        final capShader = _unitMushroomCapShader(fade);
        for (final off in const <(double, double, double)>[
          (-0.55, 0.12, 0.72),
          (0.55, 0.12, 0.72),
          (0.0, -0.22, 0.95),
        ]) {
          final px = cx + off.$1 * capR;
          final py = capY + off.$2 * capR;
          final pr = capR * off.$3;
          if (pr <= 0.1) continue;
          canvas.save();
          canvas.translate(px, py);
          canvas.scale(pr, pr);
          Iso3D.shaderPaint.shader = capShader;
          canvas.drawCircle(Offset.zero, 1.0, Iso3D.shaderPaint);
          canvas.restore();
        }
    }
  }

  /// Renders 3D Projectiles, Twin Continuous Laser Beams (`outlive2.jpg`),
  /// and White-Smoke-Trail Missiles (`gameon_nota-outlive25`).
  static void renderProjectile3D(
    Canvas canvas, {
    required FactionId faction,
    required bool isUltimate,
    required bool isSplash,
    required Offset startPx,
    required Offset currentPx,
    required Color primary,
    required Color accent,
  }) {
    const zLift = Offset(0, -10.0);
    final sPt = startPx + zLift;
    final cPt = currentPx + zLift;
    final delta = cPt - sPt;
    final dist = delta.distance;
    final perp = dist > 0.5
        ? Offset(-delta.dy / dist, delta.dx / dist)
        : const Offset(0, 1);

    if (isUltimate ||
        (isSplash &&
            (faction == FactionId.astralAlien ||
                faction == FactionId.solarHuman))) {
      // Iconic Twin Continuous Laser Beams (`outlive2.jpg` orange-gold / faction beams!)
      final beamColor = faction == FactionId.astralAlien
          ? const Color(0xFFFB923C)
          : accent;
      final outerCol = Iso3D.withAlpha(beamColor, isUltimate ? 0.85 : 0.68);
      final outerW = isUltimate ? 3.4 : 2.2;
      for (final side in const <double>[-3.2, 3.2]) {
        final off = perp * side;
        Iso3D.drawLineRound(canvas, sPt + off, cPt + off, outerCol, outerW);
        Iso3D.drawLineButt(
          canvas,
          sPt + off,
          cPt + off,
          const Color(0xD9FFFFFF),
          1.0,
        );
      }
      // Fiery twin-beam ignition point on target
      Iso3D.fillCircle(
        canvas,
        cPt,
        isUltimate ? 7.5 : 5.2,
        const Color(0xD9FB923C),
      );
      Iso3D.fillCircle(
        canvas,
        cPt,
        isUltimate ? 3.8 : 2.5,
        const Color(0xFFFEF08A),
      );
      return;
    }

    if (isSplash) {
      // 3D Missile / Bio-Shell with white/emerald smoke trail (`gameon_nota-outlive25`)!
      final smokeBase =
          (faction == FactionId.phageVirus || faction == FactionId.gaiaMonster)
              ? const Color(0xFF4ADE80)
              : const Color(0xFFE2E8F0);
      for (var k = 1; k <= 4; k++) {
        final t = k * 0.16;
        final tx = cPt.dx + (sPt.dx - cPt.dx) * t;
        final ty = cPt.dy + (sPt.dy - cPt.dy) * t;
        Iso3D.fillCircle(
          canvas,
          Offset(tx, ty),
          (4.2 - k * 0.65).clamp(1.2, 4.5),
          Iso3D.withAlpha(smokeBase, 0.48 - k * 0.08),
        );
      }
      Iso3D.fillCircle(canvas, cPt, 4.8, primary);
      Iso3D.fillCircle(canvas, cPt, 2.4, Colors.white);
      return;
    }

    // Crisp directed plasma bolt with tail streak
    final tail = dist > 10.0 ? cPt - (delta / dist) * 9.0 : sPt;
    Iso3D.drawLineRound(
      canvas,
      tail,
      cPt,
      Iso3D.withAlpha(primary, 0.88),
      2.8,
    );
    Iso3D.fillCircle(canvas, cPt, 2.2, Colors.white);
  }
}
