import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

enum VolumetricVfxKind {
  empSparkRing,
  photonicShieldDome,
  thermoAdrenalShockwave,
  bioPandemicCloud,
  bioTectonicEruption,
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
      'cyborg_adrenal_impact' => VolumetricVfxKind.thermoAdrenalShockwave,
      'virus_omega_outbreak' => VolumetricVfxKind.bioPandemicCloud,
      'gaia_bio_eruption' => VolumetricVfxKind.bioTectonicEruption,
      'alien_quasar_tempest' => VolumetricVfxKind.quasarBeamStorm,
      _ => VolumetricVfxKind.mushroomExplosion,
    };
    final ttl = switch (kind) {
      VolumetricVfxKind.bioPandemicCloud => 2.2,
      VolumetricVfxKind.bioTectonicEruption => 1.65,
      VolumetricVfxKind.thermoAdrenalShockwave => 1.45,
      _ => 1.35,
    };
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
    final progQ = (rawProgress * 10.0).floor().clamp(0, 9);
    final progress = (progQ + 0.5) / 10.0;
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
        // `axiom_singularity_emp` — Pulso de Singularidade Zero: tessellated hexagonal ground
        // computation grid, dual concentric EMP spark burst waves (`images (1).jpg`) & central
        // Zero-Singularity Event-Horizon Vortex (dark core + cyan-white gravitational lensing ring),
        // 100% cached in `_vfxPictureCache`!
        const axiomAbyss = Color(0xFF0F172A);
        const axiomCyan = Color(0xFF38BDF8);
        const axiomGlow = Color(0xFF67E8F9);
        const axiomChrome = Color(0xFFE2E8F0);

        // 1. Tessellated hexagonal Matrioshka ground computation grid
        final hexR = maxR * (0.42 + 0.56 * progress);
        Iso3D.scratchPath.reset();
        for (final scale in const <double>[1.0, 0.58]) {
          final rCur = hexR * scale;
          for (var v = 0; v < 6; v++) {
            final ha = progress * 0.8 + v * (math.pi / 3.0);
            final hx = cx + math.cos(ha) * rCur;
            final hy = cy + math.sin(ha) * rCur * Iso3D.tiltY;
            if (v == 0) {
              Iso3D.scratchPath.moveTo(hx, hy);
            } else {
              Iso3D.scratchPath.lineTo(hx, hy);
            }
          }
          Iso3D.scratchPath.close();
        }
        for (var v = 0; v < 6; v++) {
          final ha = progress * 0.8 + v * (math.pi / 3.0);
          final hx0 = cx + math.cos(ha) * hexR * 0.24;
          final hy0 = cy + math.sin(ha) * hexR * 0.24 * Iso3D.tiltY;
          final hx1 = cx + math.cos(ha) * hexR;
          final hy1 = cy + math.sin(ha) * hexR * Iso3D.tiltY;
          Iso3D.scratchPath
            ..moveTo(hx0, hy0)
            ..lineTo(hx1, hy1);
          Iso3D.fillCircle(
            canvas,
            Offset(hx1, hy1),
            2.6 * fade + 0.8,
            Iso3D.withAlpha(v.isEven ? axiomGlow : axiomChrome, 0.88 * fade),
          );
        }
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(axiomCyan, 0.62 * fade),
          1.4,
          round: true,
        );

        // 2. Dual concentric EMP spark burst waves (`images (1).jpg`)
        final haloColor = Iso3D.withAlpha(axiomCyan, 0.44 * fade);
        final sparkColor = Iso3D.withAlpha(Colors.white, 0.94 * fade);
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

        // 3. Central Zero-Singularity Event-Horizon Vortex + gravitational lensing rings!
        final vortexY = cy - (10.0 + 12.0 * (1.0 - progress)) * Iso3D.zScale;
        final vortexCenter = Offset(cx, vortexY);
        final lensR = (maxR * 0.28).clamp(9.0, 26.0) * (0.65 + 0.35 * fade);
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, vortexY - 54.0 * fade),
          const Offset(cx, cy),
          Iso3D.withAlpha(axiomCyan, 0.40 * fade),
          (10.0 * fade).clamp(2.4, 11.0),
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: vortexCenter,
            width: lensR * 2.5,
            height: lensR * 2.5 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(axiomCyan, 0.88 * fade),
          2.2,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: vortexCenter,
            width: lensR * 1.85,
            height: lensR * 1.85 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(Colors.white, 0.92 * fade),
          1.4,
        );
        Iso3D.fillCircle(
          canvas,
          vortexCenter,
          lensR * 0.88,
          Iso3D.withAlpha(axiomGlow, 0.42 * fade),
        );
        Iso3D.fillCircle(
          canvas,
          vortexCenter,
          lensR * 0.64,
          Iso3D.withAlpha(axiomAbyss, 0.94 * fade),
        );
        Iso3D.strokeCircle(
          canvas,
          vortexCenter,
          lensR * 0.66,
          Iso3D.withAlpha(Colors.white, 0.92 * fade),
          1.3,
        );

      case VolumetricVfxKind.photonicShieldDome:
        // `solar_helioprism_dome` — Convergência Helioprisma: concentric ground tuning rings,
        // 3D refractive spherical photonic dome & multi-layered zenithal orbital pillar!
        final domeR =
            maxR * (0.45 + 0.55 * math.sin(progress * math.pi * 0.65));
        // 1. Concentric ground tuning rings + 6 harmonic Noospheric nodes
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: domeR * 1.92,
            height: domeR * 1.92 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.primary, 0.72 * fade),
          2.2,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: domeR * 1.40,
            height: domeR * 1.40 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.accent, 0.78 * fade),
          1.6,
        );
        for (var k = 0; k < 6; k++) {
          final na = progress * 2.2 + k * (math.pi / 3.0);
          final nx = cx + math.cos(na) * domeR * 0.96;
          final ny = cy + math.sin(na) * domeR * 0.96 * Iso3D.tiltY;
          Iso3D.fillCircle(
            canvas,
            Offset(nx, ny),
            3.2 * fade + 1.0,
            Iso3D.withAlpha(
              k.isEven ? const Color(0xFFFEF08A) : vfx.primary,
              0.88 * fade,
            ),
          );
        }

        // 2. 3D refractive spherical photonic dome + golden equatorial refraction arc
        final domeCenterY = cy - domeR * 0.26 * Iso3D.zScale;
        Iso3D.drawEnergyShieldSphere3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: domeR * 0.26,
          radius: domeR * 0.80,
          shieldColor: vfx.primary,
          intensity: fade,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, domeCenterY),
            width: domeR * 1.54,
            height: domeR * 0.58,
          ),
          Iso3D.withAlpha(vfx.accent, 0.52 * fade),
          1.2,
        );

        // 3. Multi-layered zenithal orbital pillar (cyan halo + gold mantle + white solar core)
        final beamW = (22.0 * fade).clamp(3.0, 26.0);
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy - 178),
          const Offset(cx, cy),
          Iso3D.withAlpha(vfx.primary, 0.36 * fade),
          beamW * 1.38,
        );
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy - 178),
          const Offset(cx, cy),
          Iso3D.withAlpha(vfx.accent, 0.62 * fade),
          beamW * 0.82,
        );
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy - 178),
          const Offset(cx, cy),
          Iso3D.withAlpha(Colors.white, 0.90 * fade),
          beamW * 0.34,
        );
        Iso3D.fillCircle(
          canvas,
          const Offset(cx, cy),
          (12.0 * fade).clamp(2.5, 13.0),
          Iso3D.withAlpha(const Color(0xFFFEF08A), 0.86 * fade),
        );

      case VolumetricVfxKind.thermoAdrenalShockwave:
        // `cyborg_adrenal_impact` — Impacto Adrenal-Titânio: concentric crimson-amber
        // seismic shockwaves, 8 radial incandescent blade fissures, crimson bio-drainage
        // siphon filaments & central thermobaric forge column (cached in `_vfxPictureCache`)!
        const cyborgCrimson = Color(0xFFFF3D71);
        const cyborgAmber = Color(0xFFFB923C);
        const cyborgSolar = Color(0xFFFEF08A);
        const cyborgChrome = Color(0xFFE2E8F0);

        final waveR =
            maxR * (0.34 + 0.66 * math.sin(progress * math.pi * 0.68));
        final innerR = maxR * (0.20 + 0.56 * progress);

        // 1. Concentric crimson & forge-amber seismic shockwaves
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: waveR * 1.94,
            height: waveR * 1.94 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(cyborgCrimson, 0.84 * fade),
          3.0 * fade + 1.1,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: innerR * 1.52,
            height: innerR * 1.52 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(cyborgAmber, 0.86 * fade),
          2.1 * fade + 0.8,
        );

        void drawRadialBladeFissures(bool frontPass) {
          const bladeCount = 8;
          final bladeLift = (11.0 + cellSize * 0.56) *
              math.sin(progress * math.pi).clamp(0.18, 1.0) *
              Iso3D.zScale;
          for (var k = 0; k < bladeCount; k++) {
            final a = 0.18 + k * (2.0 * math.pi / bladeCount);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final r0 = waveR * 0.24;
            final r1 = waveR * (k.isEven ? 0.96 : 0.78);
            final p0 = Offset(
              cx + math.cos(a) * r0,
              cy + math.sin(a) * r0 * Iso3D.tiltY,
            );
            final p1 = Offset(
              cx + math.cos(a) * r1,
              cy + math.sin(a) * r1 * Iso3D.tiltY,
            );
            final crest = Offset(
              cx + math.cos(a) * (r1 * 0.74),
              cy + math.sin(a) * (r1 * 0.74) * Iso3D.tiltY - bladeLift,
            );

            // Ground molten fissure slash
            Iso3D.drawLineRound(
              canvas,
              p0,
              p1,
              Iso3D.withAlpha(cyborgCrimson, 0.82 * fade),
              3.4 * fade + 0.9,
            );
            Iso3D.drawLineRound(
              canvas,
              p0,
              p1,
              Iso3D.withAlpha(cyborgSolar, 0.90 * fade),
              1.4 * fade + 0.5,
            );

            // Erupting thermo-chrome shockwave blade fin
            Iso3D.scratchPath
              ..reset()
              ..moveTo(p0.dx, p0.dy)
              ..lineTo(crest.dx, crest.dy)
              ..lineTo(p1.dx, p1.dy)
              ..close();
            Iso3D.fillPath(
              canvas,
              Iso3D.scratchPath,
              Iso3D.withAlpha(
                k.isEven ? cyborgCrimson : cyborgAmber,
                0.64 * fade,
              ),
            );
            Iso3D.drawLineRound(
              canvas,
              crest,
              p1,
              Iso3D.withAlpha(cyborgChrome, 0.88 * fade),
              1.3,
            );
            Iso3D.fillCircle(
              canvas,
              p1,
              2.4 * fade + 0.7,
              Iso3D.withAlpha(cyborgAmber, 0.92 * fade),
            );
          }
        }

        // 2. Northern radial fissures/blades (behind central thermobaric column)
        drawRadialBladeFissures(false);

        // 3. Visceral crimson bio-drainage siphon filaments converging inward toward Sovereign
        for (var f = 0; f < 6; f++) {
          final fa = f * (math.pi / 3.0) - progress * 2.6;
          final siphonT = (1.0 - progress * 0.72).clamp(0.18, 1.0);
          final fx0 = cx + math.cos(fa) * waveR * 0.88 * siphonT;
          final fy0 = cy +
              math.sin(fa) * waveR * 0.88 * siphonT * Iso3D.tiltY -
              (6.0 + (f % 2) * 5.0) * Iso3D.zScale;
          final fxMid = cx + math.cos(fa + 0.45) * waveR * 0.42 * siphonT;
          final fyMid = cy +
              math.sin(fa + 0.45) * waveR * 0.42 * siphonT * Iso3D.tiltY -
              14.0 * fade * Iso3D.zScale;
          Iso3D.scratchPath
            ..reset()
            ..moveTo(fx0, fy0)
            ..quadraticBezierTo(fxMid, fyMid, cx, cy - 10.0 * Iso3D.zScale);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(cyborgCrimson, 0.82 * fade),
            2.0,
            round: true,
          );
          Iso3D.fillCircle(
            canvas,
            Offset(fx0, fy0),
            2.5 * fade + 0.6,
            Iso3D.withAlpha(const Color(0xFFFECDD3), 0.90 * fade),
          );
        }

        // 4. Central thermobaric forge column + volcanic ignition crater
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: (maxR * 0.50).clamp(10.0, 58.0),
            height: (maxR * 0.50).clamp(10.0, 58.0) * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(cyborgCrimson, 0.72 * fade),
        );
        final colH =
            (32.0 + maxR * 0.68) * (0.42 + 0.58 * progress) * Iso3D.zScale;
        final colW = (18.0 * fade).clamp(3.2, 22.0);
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy),
          Offset(cx, cy - colH),
          Iso3D.withAlpha(cyborgCrimson, 0.56 * fade),
          colW * 1.38,
        );
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy),
          Offset(cx, cy - colH),
          Iso3D.withAlpha(cyborgAmber, 0.82 * fade),
          colW * 0.80,
        );
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy),
          Offset(cx, cy - colH),
          Iso3D.withAlpha(Colors.white, 0.94 * fade),
          colW * 0.34,
        );
        Iso3D.fillCircle(
          canvas,
          const Offset(cx, cy),
          (10.5 * fade).clamp(2.5, 12.0),
          Iso3D.withAlpha(cyborgSolar, 0.92 * fade),
        );

        // 5. Southern radial fissures/blades (in front of central column)
        drawRadialBladeFissures(true);

      case VolumetricVfxKind.bioPandemicCloud:
        // `virus_omega_outbreak` / `gaia_bio_eruption`: billowing volumetric emerald & magenta
        // pandemic cloud (`outlive-25-4`) enriched with Transdução Ômega shockwave ring &
        // ascending quantum double-helix filaments cached in `_vfxPictureCache`!
        final cloudAlpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
        if (cloudAlpha <= 0.01) return;

        // 1. Expanding ground Transdução Ômega shockwave ring + harmonic viral nodes
        final shockR = maxR * (0.34 + 0.66 * progress);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: shockR * 1.94,
            height: shockR * 1.94 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.primary, 0.72 * fade),
          2.2,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: shockR * 1.38,
            height: shockR * 1.38 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.accent, 0.76 * fade),
          1.5,
        );
        for (var n = 0; n < 6; n++) {
          final na = progress * 2.4 + n * (math.pi / 3.0);
          final nx = cx + math.cos(na) * shockR * 0.97;
          final ny = cy + math.sin(na) * shockR * 0.97 * Iso3D.tiltY;
          Iso3D.fillCircle(
            canvas,
            Offset(nx, ny),
            2.6 * fade + 0.9,
            Iso3D.withAlpha(
              n.isEven ? const Color(0xFF4ADE80) : vfx.primary,
              0.88 * fade,
            ),
          );
        }

        // 2. Golden-angle spiral volumetric nanoviral cloud puffs
        final shaderPrimary = _unitCloudShader(vfx.primary, cloudAlpha);
        final shaderAccent = _unitCloudShader(vfx.accent, cloudAlpha);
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
          Iso3D.shaderPaint.shader = switch (k % 3) {
            0 => shaderPrimary,
            1 => shaderAccent,
            _ => shaderEmerald,
          };
          canvas.drawCircle(Offset.zero, 1.0, Iso3D.shaderPaint);
          canvas.restore();
        }

        // 3. Ascending quantum double-helix filaments & spore sparks
        final colPrim = Iso3D.withAlpha(vfx.primary, 0.80 * fade);
        final colAcc = Iso3D.withAlpha(vfx.accent, 0.84 * fade);
        final colSpore = Iso3D.withAlpha(const Color(0xFF4ADE80), 0.90 * fade);
        for (var h = 0; h < 6; h++) {
          final ha = h * (math.pi / 3.0) + progress * 1.8;
          final hx = cx + math.cos(ha) * maxR * 0.52;
          final hy = cy + math.sin(ha) * maxR * 0.52 * Iso3D.tiltY;
          final rise = (12.0 + progress * 36.0 + (h % 2) * 8.0) * Iso3D.zScale;
          final sway = math.sin(progress * 6.0 + h) * 5.0;
          final pBot = Offset(hx - sway * 0.5, hy - 4.0);
          final pMid = Offset(hx + sway, hy - rise * 0.55);
          final pTop = Offset(hx - sway * 0.7, hy - rise);
          Iso3D.drawLineRound(canvas, pBot, pMid, colPrim, 2.0);
          Iso3D.drawLineRound(canvas, pMid, pTop, colAcc, 1.8);
          Iso3D.fillCircle(canvas, pTop, 2.2 * fade + 0.6, colSpore);
        }

      case VolumetricVfxKind.bioTectonicEruption:
        // `gaia_bio_eruption` — Erupção Bio-Tectônica: concentric emerald-amber seismic rings,
        // 3D ring of erupting chitinous-crystalline roots/thorns, central volcanic bio-acid geyser
        // & ascending healing spore spiral (100% cached in `_vfxPictureCache` Zero-GC)!
        const gaiaEmerald = Color(0xFF10B981);
        const gaiaLime = Color(0xFF84CC16);
        const gaiaCarapace = Color(0xFF065F46);
        const gaiaIvory = Color(0xFFECFDF5);
        const gaiaAmber = Color(0xFFFACC15);
        const gaiaMagma = Color(0xFFFB923C);
        const gaiaCyan = Color(0xFF00E5FF);

        final surge = math.sin(progress * math.pi * 0.72).clamp(0.0, 1.0);
        final fissureR = maxR * (0.38 + 0.62 * surge);

        // 1. Concentric emerald-amber seismic shockwave & magma fissure rings
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: fissureR * 1.94,
            height: fissureR * 1.94 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(gaiaEmerald, 0.80 * fade),
          2.6,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: fissureR * 1.38,
            height: fissureR * 1.38 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(gaiaAmber, 0.76 * fade),
          1.9,
        );

        void drawEruptingThorns(bool frontPass) {
          const thornCount = 8;
          final spikeLift = (14.0 + cellSize * 0.78) *
              math.sin(progress * math.pi).clamp(0.15, 1.0) *
              Iso3D.zScale;
          for (var k = 0; k < thornCount; k++) {
            final a = 0.22 + k * (2.0 * math.pi / thornCount);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final dist = fissureR * (k.isEven ? 0.82 : 0.60);
            final bx = cx + math.cos(a) * dist;
            final by = cy + math.sin(a) * dist * Iso3D.tiltY;
            final tx = bx + math.cos(a) * 4.5;
            final ty = by - spikeLift * (k.isEven ? 1.0 : 0.78);
            Iso3D.fillOval(
              canvas,
              Rect.fromCenter(
                center: Offset(bx, by),
                width: 9.0 * fade + 2.0,
                height: (9.0 * fade + 2.0) * Iso3D.tiltY,
              ),
              Iso3D.withAlpha(gaiaCarapace, 0.75 * fade),
            );
            Iso3D.drawLineRound(
              canvas,
              Offset(bx, by),
              Offset(tx, ty),
              Iso3D.withAlpha(gaiaCarapace, 0.92 * fade),
              4.2 * fade + 1.2,
            );
            Iso3D.drawLineRound(
              canvas,
              Offset(bx, by),
              Offset(tx, ty),
              Iso3D.withAlpha(k.isEven ? gaiaEmerald : gaiaLime, 0.90 * fade),
              2.0 * fade + 0.6,
            );
            Iso3D.fillCircle(
              canvas,
              Offset(tx, ty),
              1.9 * fade + 0.5,
              Iso3D.withAlpha(gaiaIvory, 0.92 * fade),
            );
          }
        }

        // 2. Northern erupting thorns behind central volcanic geyser
        drawEruptingThorns(false);

        // 3. Central bio-acid magma crater & volcanic geyser column
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: (maxR * 0.52).clamp(10.0, 64.0),
            height: (maxR * 0.52).clamp(10.0, 64.0) * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(gaiaMagma, 0.74 * fade),
        );
        final geyserH =
            (28.0 + maxR * 0.62) * (0.45 + 0.55 * progress) * Iso3D.zScale;
        final geyserW = (16.0 * fade).clamp(3.0, 20.0);
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy),
          Offset(cx, cy - geyserH),
          Iso3D.withAlpha(gaiaMagma, 0.62 * fade),
          geyserW * 1.35,
        );
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy),
          Offset(cx, cy - geyserH),
          Iso3D.withAlpha(gaiaLime, 0.80 * fade),
          geyserW * 0.76,
        );
        Iso3D.drawLineRound(
          canvas,
          const Offset(cx, cy),
          Offset(cx, cy - geyserH),
          Iso3D.withAlpha(const Color(0xFFFEF08A), 0.92 * fade),
          geyserW * 0.34,
        );

        // 4. Southern erupting thorns in front of central geyser
        drawEruptingThorns(true);

        // 5. Ascending spiral of healing wild-bloom spores
        for (var sIdx = 0; sIdx < 10; sIdx++) {
          final sa = sIdx * 2.39996 + progress * 3.4;
          final sr = fissureR * (0.24 + (sIdx / 10.0) * 0.66);
          final lift = (8.0 + progress * 42.0 + sIdx * 3.4) * Iso3D.zScale;
          final sx = cx + math.cos(sa) * sr;
          final sy = cy + math.sin(sa) * sr * Iso3D.tiltY - lift;
          final sporeCol = switch (sIdx % 3) {
            0 => gaiaEmerald,
            1 => gaiaLime,
            _ => gaiaCyan,
          };
          Iso3D.fillCircle(
            canvas,
            Offset(sx, sy),
            2.4 * fade + 0.8,
            Iso3D.withAlpha(sporeCol, 0.88 * fade),
          );
        }

      case VolumetricVfxKind.quasarBeamStorm:
        // `alien_quasar_tempest` — Tempestade Astral de Áuriga: Mandala do Grande Portal de Áuriga
        // on the ground, translucent Dimensional Veil 3D dome & rain of orbital quasar beams/shards!
        final portalR =
            maxR * (0.46 + 0.54 * math.sin(progress * math.pi * 0.65));
        const magentaCol = Color(0xFFD946EF);
        const amberQuasar = Color(0xFFFB923C);
        const quasarCore = Color(0xFFFEF08A);

        // 1. Mandala of the Great Portal of Auriga (concentric rings + stellar hexagram + 6 nodal runes)
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: portalR * 1.92,
            height: portalR * 1.92 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.primary, 0.76 * fade),
          2.4,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: portalR * 1.38,
            height: portalR * 1.38 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.accent, 0.82 * fade),
          1.8,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: portalR * 0.82,
            height: portalR * 0.82 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(magentaCol, 0.72 * fade),
          1.3,
        );

        Iso3D.scratchPath.reset();
        for (var tri = 0; tri < 2; tri++) {
          for (var v = 0; v < 3; v++) {
            final ang = progress * 1.8 +
                tri * (math.pi / 3.0) +
                v * (2.0 * math.pi / 3.0);
            final rx = cx + math.cos(ang) * portalR * 0.94;
            final ry = cy + math.sin(ang) * portalR * 0.94 * Iso3D.tiltY;
            if (v == 0) {
              Iso3D.scratchPath.moveTo(rx, ry);
            } else {
              Iso3D.scratchPath.lineTo(rx, ry);
            }
          }
          Iso3D.scratchPath.close();
        }
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(vfx.accent, 0.56 * fade),
          1.2,
          round: true,
        );
        for (var k = 0; k < 6; k++) {
          final na = progress * 1.8 + k * (math.pi / 3.0);
          final nx = cx + math.cos(na) * portalR * 0.94;
          final ny = cy + math.sin(na) * portalR * 0.94 * Iso3D.tiltY;
          Iso3D.fillCircle(
            canvas,
            Offset(nx, ny),
            3.4 * fade + 1.0,
            Iso3D.withAlpha(k.isEven ? vfx.accent : magentaCol, 0.90 * fade),
          );
          Iso3D.fillCircle(
            canvas,
            Offset(nx, ny),
            1.5 * fade + 0.5,
            Iso3D.withAlpha(Colors.white, 0.92 * fade),
          );
        }

        // 2. Translucent 3D Dimensional Veil Dome (`Véu Dimensional`)
        Iso3D.drawEnergyShieldSphere3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: portalR * 0.24,
          radius: portalR * 0.76,
          shieldColor: vfx.primary,
          intensity: (fade * 0.88).clamp(0.0, 1.0),
        );

        // 3. Rain of 6 orbital Quasar beams, falling crystal shards & neutron-star ignition flares!
        final beamHalo = Iso3D.withAlpha(vfx.primary, 0.58 * fade);
        final beamMantle = Iso3D.withAlpha(vfx.accent, 0.82 * fade);
        final beamFilament = Iso3D.withAlpha(Colors.white, 0.94 * fade);
        final flareAmber = Iso3D.withAlpha(amberQuasar, 0.84 * fade);
        final flareCore = Iso3D.withAlpha(quasarCore, 0.94 * fade);
        for (var b = 0; b < 6; b++) {
          final a = b * (math.pi / 3.0) + progress * 1.5;
          final rScale = b.isEven ? 0.54 : 0.34;
          final bx = cx + math.cos(a) * maxR * rScale;
          final by = cy + math.sin(a) * maxR * rScale * Iso3D.tiltY;
          final topPt = Offset(bx - 12.0, by - 152.0);
          final hitPt = Offset(bx, by);
          Iso3D.drawLineRound(canvas, topPt, hitPt, beamHalo, 6.4);
          Iso3D.drawLineRound(canvas, topPt, hitPt, beamMantle, 3.4);
          Iso3D.drawLineButt(canvas, topPt, hitPt, beamFilament, 1.5);

          // Falling orbital quasar shard descending along the beam vector
          final shardT = ((progress * 2.2 + b * 0.27) % 1.0);
          final shardPt = Offset.lerp(topPt, hitPt, shardT)!;
          Iso3D.fillCircle(
            canvas,
            shardPt,
            3.6 * fade + 1.0,
            Iso3D.withAlpha(magentaCol, 0.90 * fade),
          );
          Iso3D.fillCircle(
            canvas,
            shardPt,
            1.7 * fade + 0.5,
            Iso3D.withAlpha(Colors.white, 0.95 * fade),
          );

          // Impact ignition flare
          Iso3D.fillCircle(canvas, hitPt, 7.6 * fade + 1.2, flareAmber);
          Iso3D.fillCircle(canvas, hitPt, 4.2 * fade + 0.8, flareCore);
          Iso3D.fillCircle(
            canvas,
            hitPt,
            2.1 * fade + 0.5,
            Iso3D.withAlpha(Colors.white, 0.95 * fade),
          );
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

    if (faction == FactionId.solarHuman && isUltimate) {
      // `prj_ult_solar` — Disparo Supremo Orbital "Alvorada-Ω": high-energy continuous
      // twin orbital beams + incandescent solar ignition point cached in `_vfxPictureCache`!
      for (final side in const <double>[-3.6, 3.6]) {
        final off = perp * side;
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(primary, 0.55),
          5.2,
        );
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(accent, 0.90),
          3.1,
        );
        Iso3D.drawLineButt(
          canvas,
          sPt + off,
          cPt + off,
          const Color(0xF2FFFFFF),
          1.3,
        );
      }
      final solarFlareKey = Iso3D.packModelKey(
        specCode: 920,
        radiusPx: 14,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, solarFlareKey, cPt.dx, cPt.dy)) {
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: solarFlareKey,
          recordVfxAtOrigin: (mc) {
            // Zenith orbital strike convergence ray + multi-layer incandescent solar ignition point
            Iso3D.drawLineRound(
              mc,
              const Offset(0, -44),
              Offset.zero,
              Iso3D.withAlpha(primary, 0.48),
              5.4,
            );
            Iso3D.drawLineRound(
              mc,
              const Offset(0, -44),
              Offset.zero,
              const Color(0xCCFFFFFF),
              2.0,
            );
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 22.0, height: 14.0),
              Iso3D.withAlpha(primary, 0.85),
              1.6,
            );
            Iso3D.fillCircle(mc, Offset.zero, 8.6, Iso3D.withAlpha(accent, 0.86));
            Iso3D.fillCircle(mc, Offset.zero, 5.2, const Color(0xFFFEF08A));
            Iso3D.fillCircle(mc, Offset.zero, 2.8, Colors.white);
          },
        );
      }
      return;
    }

    if (faction == FactionId.phageVirus && isUltimate) {
      // `prj_ult_virus` — Rasgo Molecular "Paciente Zero-Ω": double-helix molecular
      // filaments + sweeping crescent cleavage wave & capsid rupture point cached in `_vfxPictureCache`!
      const acidCol = Color(0xFF4ADE80);
      for (final side in const <double>[-3.4, 3.4]) {
        final off = perp * side;
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt - off * 0.5,
          Iso3D.withAlpha(side < 0 ? primary : accent, 0.86),
          3.4,
        );
        Iso3D.drawLineButt(
          canvas,
          sPt + off,
          cPt - off * 0.5,
          const Color(0xD9FFFFFF),
          1.1,
        );
      }
      Iso3D.drawLineRound(
        canvas,
        sPt,
        cPt,
        Iso3D.withAlpha(acidCol, 0.72),
        2.0,
      );

      final dirAng = dist > 0.5 ? math.atan2(delta.dy, delta.dx) : 0.0;
      final yawQ = (((dirAng / (2.0 * math.pi)) * 32.0).round() & 31);
      final phageWaveKey = Iso3D.packModelKey(
        specCode: 925,
        radiusPx: 16,
        yawQ: yawQ,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, phageWaveKey, cPt.dx, cPt.dy)) {
        final qAng = yawQ * 2.0 * math.pi / 32.0;
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: phageWaveKey,
          recordVfxAtOrigin: (mc) {
            mc.save();
            mc.rotate(qAng);
            // Crescent molecular cleavage wave (`Paciente Zero-Ω`)
            Iso3D.scratchPath
              ..reset()
              ..moveTo(-6.0, -13.5)
              ..quadraticBezierTo(11.5, 0.0, -6.0, 13.5)
              ..quadraticBezierTo(3.5, 0.0, -6.0, -13.5)
              ..close();
            Iso3D.fillPath(
              mc,
              Iso3D.scratchPath,
              Iso3D.withAlpha(primary, 0.90),
            );
            Iso3D.strokePath(mc, Iso3D.scratchPath, accent, 1.8, round: true);
            Iso3D.scratchPath
              ..reset()
              ..moveTo(-5.0, -12.0)
              ..quadraticBezierTo(10.0, 0.0, -5.0, 12.0);
            Iso3D.strokePath(mc, Iso3D.scratchPath, acidCol, 2.0, round: true);
            Iso3D.strokePath(mc, Iso3D.scratchPath, Colors.white, 0.9, round: true);
            mc.restore();

            // Hexagonal capsid rupture ring & white-acid cleavage core
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 20.0, height: 13.0),
              Iso3D.withAlpha(accent, 0.85),
              1.5,
            );
            Iso3D.fillCircle(mc, Offset.zero, 5.2, acidCol);
            Iso3D.fillCircle(mc, Offset.zero, 2.6, Colors.white);
          },
        );
      }
      return;
    }

    if (faction == FactionId.axiomMachine && isUltimate) {
      // `prj_ult_axiom` — Disparo Supremo Orbital/Horizonte "Kronos-Null":
      // twin continuous Event-Horizon beams (electric cyan `#38BDF8` halo + dark abyssal filament
      // + white photon core) converging into a cached `"Kronos-Null"` gravitational implosion vortex!
      const axiomAbyss = Color(0xFF0F172A);
      const axiomCyan = Color(0xFF38BDF8);
      const axiomGlow = Color(0xFF67E8F9);
      for (final side in const <double>[-3.6, 3.6]) {
        final off = perp * side;
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(axiomCyan, 0.68),
          5.6,
        );
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(axiomAbyss, 0.92),
          3.1,
        );
        Iso3D.drawLineButt(
          canvas,
          sPt + off,
          cPt + off,
          const Color(0xF5FFFFFF),
          1.2,
        );
      }

      final kronosVortexKey = Iso3D.packModelKey(
        specCode: 923,
        radiusPx: 15,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, kronosVortexKey, cPt.dx, cPt.dy)) {
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: kronosVortexKey,
          recordVfxAtOrigin: (mc) {
            mc.save();
            mc.rotate(0.36);
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 26.0, height: 12.0),
              Iso3D.withAlpha(axiomCyan, 0.90),
              1.8,
            );
            mc.rotate(-0.72);
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 22.0, height: 10.5),
              Iso3D.withAlpha(axiomGlow, 0.88),
              1.4,
            );
            mc.restore();
            Iso3D.fillCircle(
              mc,
              Offset.zero,
              8.8,
              Iso3D.withAlpha(axiomCyan, 0.45),
            );
            Iso3D.fillCircle(mc, Offset.zero, 5.6, axiomAbyss);
            Iso3D.strokeCircle(mc, Offset.zero, 5.8, Colors.white, 1.3);
          },
        );
      }
      return;
    }

    if (faction == FactionId.chromeCyborg && isUltimate) {
      // `prj_ult_cyborg` — Disparo Supremo "Ragnarok-Prime": twin incandescent
      // crimson-solar thermo-kinetic beams + swept double plasma crescents + volcanic
      // forge ignition point cached in `_vfxPictureCache`!
      const cyborgCrimson = Color(0xFFFF3D71);
      const cyborgAmber = Color(0xFFFB923C);
      const cyborgSolar = Color(0xFFFEF08A);
      final dir = dist > 0.5 ? delta / dist : const Offset(1, 0);

      for (final side in const <double>[-3.6, 3.6]) {
        final off = perp * side;
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(cyborgCrimson, 0.64),
          5.4,
        );
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(cyborgAmber, 0.92),
          3.1,
        );
        Iso3D.drawLineButt(
          canvas,
          sPt + off,
          cPt + off,
          const Color(0xF5FFFFFF),
          1.3,
        );
      }

      // Swept twin thermo-kinetic crescent blades hurtling along flight vector
      for (var cr = 0; cr < 2; cr++) {
        final backShift = cr == 0 ? 0.0 : 10.5;
        final apex = cPt - dir * backShift + dir * 5.5;
        final wingSpan = cr == 0 ? 11.5 : 8.5;
        final sweepBack = cr == 0 ? 9.5 : 7.0;
        final hornL = cPt - dir * (backShift + sweepBack) + perp * wingSpan;
        final hornR = cPt - dir * (backShift + sweepBack) - perp * wingSpan;
        final innerApex = cPt - dir * (backShift + 1.5);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(hornL.dx, hornL.dy)
          ..quadraticBezierTo(apex.dx, apex.dy, hornR.dx, hornR.dy)
          ..quadraticBezierTo(
            innerApex.dx,
            innerApex.dy,
            hornL.dx,
            hornL.dy,
          )
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(cr == 0 ? cyborgAmber : cyborgCrimson, 0.90),
        );
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          cyborgSolar,
          cr == 0 ? 1.5 : 1.1,
          round: true,
        );
      }

      final ragnarokFlareKey = Iso3D.packModelKey(
        specCode: 922,
        radiusPx: 15,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, ragnarokFlareKey, cPt.dx, cPt.dy)) {
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: ragnarokFlareKey,
          recordVfxAtOrigin: (mc) {
            // Volcanic thermo-kinetic ignition shock rings + molten white-solar core
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 24.0, height: 15.0),
              Iso3D.withAlpha(cyborgCrimson, 0.88),
              1.8,
            );
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 17.0, height: 10.5),
              Iso3D.withAlpha(cyborgAmber, 0.92),
              1.4,
            );
            Iso3D.fillCircle(
              mc,
              Offset.zero,
              8.8,
              Iso3D.withAlpha(cyborgCrimson, 0.78),
            );
            Iso3D.fillCircle(
              mc,
              Offset.zero,
              6.0,
              Iso3D.withAlpha(cyborgAmber, 0.92),
            );
            Iso3D.fillCircle(mc, Offset.zero, 3.8, cyborgSolar);
            Iso3D.fillCircle(mc, Offset.zero, 2.1, Colors.white);
          },
        );
      }
      return;
    }

    if (faction == FactionId.chromeCyborg && !isSplash) {
      // `prj_std_cyborg` — Pulso Termo-Cinético Cromo: high-pressure crimson-amber bolt!
      final tailOuter = dist > 13.0 ? cPt - (delta / dist) * 13.0 : sPt;
      final tailInner = dist > 8.5 ? cPt - (delta / dist) * 8.5 : sPt;
      Iso3D.drawLineRound(
        canvas,
        tailOuter,
        cPt,
        Iso3D.withAlpha(primary, 0.62),
        4.6,
      );
      Iso3D.drawLineRound(
        canvas,
        tailInner,
        cPt,
        Iso3D.withAlpha(accent, 0.94),
        2.6,
      );
      Iso3D.fillCircle(canvas, cPt, 2.9, const Color(0xFFFEF08A));
      Iso3D.fillCircle(canvas, cPt, 1.5, Colors.white);
      return;
    }

    if (faction == FactionId.gaiaMonster && isUltimate) {
      // `prj_ult_gaia` — Meteoro Bio-Vulcânico "Coração de Gaia": incandescent amber-lime
      // bio-magma core wrapped in a double bioelectric helix + cached volcanic impact flare!
      final segLen = math.min(dist, 56.0);
      final tailStart = dist > 1.0 ? cPt - (delta / dist) * segLen : sPt;
      Offset? prevA;
      Offset? prevB;
      for (var step = 0; step <= 5; step++) {
        final t = step / 5.0;
        final basePt = Offset(
          tailStart.dx + (cPt.dx - tailStart.dx) * t,
          tailStart.dy + (cPt.dy - tailStart.dy) * t,
        );
        final wave = math.sin(t * math.pi * 2.5) * 4.4 * (1.0 - t * 0.35);
        final ptA = basePt + perp * wave;
        final ptB = basePt - perp * wave;
        if (prevA != null && prevB != null) {
          Iso3D.drawLineRound(
            canvas,
            prevA,
            ptA,
            Iso3D.withAlpha(const Color(0xFF10B981), 0.88),
            2.6,
          );
          Iso3D.drawLineRound(
            canvas,
            prevB,
            ptB,
            Iso3D.withAlpha(const Color(0xFF00E5FF), 0.80),
            1.8,
          );
        }
        prevA = ptA;
        prevB = ptB;
      }
      Iso3D.drawLineRound(
        canvas,
        tailStart,
        cPt,
        Iso3D.withAlpha(const Color(0xFFFB923C), 0.76),
        4.2,
      );

      final gaiaMeteorKey = Iso3D.packModelKey(
        specCode: 921,
        radiusPx: 14,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, gaiaMeteorKey, cPt.dx, cPt.dy)) {
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: gaiaMeteorKey,
          recordVfxAtOrigin: (mc) {
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 22.0, height: 14.0),
              const Color(0xD984CC16),
              1.7,
            );
            Iso3D.fillCircle(mc, Offset.zero, 8.8, const Color(0xDEFB923C));
            Iso3D.fillCircle(mc, Offset.zero, 6.0, const Color(0xEE84CC16));
            Iso3D.fillCircle(mc, Offset.zero, 3.8, const Color(0xFFFACC15));
            Iso3D.fillCircle(mc, Offset.zero, 1.9, Colors.white);
          },
        );
      }
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `prj_std_gaia` — Espinho Bio-Elétrico Neuro-Ácido: organic ivory-emerald thorn
      // with neuro-acid plasma wake and bioelectric cyan tip!
      if (isSplash && dist > 2.0) {
        for (var k = 1; k <= 3; k++) {
          final t = k * 0.16;
          final tx = cPt.dx + (sPt.dx - cPt.dx) * t;
          final ty = cPt.dy + (sPt.dy - cPt.dy) * t;
          Iso3D.fillCircle(
            canvas,
            Offset(tx, ty),
            (3.8 - k * 0.7).clamp(1.2, 4.0),
            Iso3D.withAlpha(const Color(0xFF84CC16), 0.46 - k * 0.10),
          );
        }
      }
      final thornTail = dist > 11.0 ? cPt - (delta / dist) * 10.5 : sPt;
      Iso3D.drawLineRound(
        canvas,
        thornTail,
        cPt,
        Iso3D.withAlpha(const Color(0xFF10B981), 0.90),
        3.6,
      );
      Iso3D.drawLineRound(
        canvas,
        thornTail,
        cPt,
        const Color(0xFFECFDF5),
        1.7,
      );
      Iso3D.fillCircle(canvas, cPt, 2.8, const Color(0xFF84CC16));
      Iso3D.fillCircle(canvas, cPt, 1.4, const Color(0xFF00E5FF));
      return;
    }

    if (faction == FactionId.astralAlien && isUltimate) {
      // `prj_ult_alien` — Disparo Supremo do Cetro de Quasar "Estrela de Veyr":
      // continuous twin quasar beams (violet halo + cyan/amber mantle + white filament)
      // & neutron-star gravitational collapse point cached in `_vfxPictureCache`!
      const amberIgnite = Color(0xFFFB923C);
      const magentaCol = Color(0xFFD946EF);
      for (final side in const <double>[-3.8, 3.8]) {
        final off = perp * side;
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(primary, 0.62),
          5.4,
        );
        Iso3D.drawLineRound(
          canvas,
          sPt + off,
          cPt + off,
          Iso3D.withAlpha(side < 0 ? accent : amberIgnite, 0.90),
          3.1,
        );
        Iso3D.drawLineButt(
          canvas,
          sPt + off,
          cPt + off,
          const Color(0xF5FFFFFF),
          1.3,
        );
      }
      final quasarCollapseKey = Iso3D.packModelKey(
        specCode: 924,
        radiusPx: 15,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, quasarCollapseKey, cPt.dx, cPt.dy)) {
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: quasarCollapseKey,
          recordVfxAtOrigin: (mc) {
            // Zenithal quasar collapse column + crossed accretion horizon rings + neutron-star core
            Iso3D.drawLineRound(
              mc,
              const Offset(0, -42),
              Offset.zero,
              Iso3D.withAlpha(primary, 0.52),
              5.6,
            );
            Iso3D.drawLineRound(
              mc,
              const Offset(0, -42),
              Offset.zero,
              Iso3D.withAlpha(accent, 0.85),
              2.4,
            );
            mc.save();
            mc.rotate(0.32);
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 25.0, height: 11.0),
              Iso3D.withAlpha(accent, 0.90),
              1.7,
            );
            mc.rotate(-0.68);
            Iso3D.strokeOval(
              mc,
              Rect.fromCenter(center: Offset.zero, width: 21.0, height: 10.0),
              Iso3D.withAlpha(magentaCol, 0.85),
              1.4,
            );
            mc.restore();
            Iso3D.fillCircle(
              mc,
              Offset.zero,
              8.8,
              Iso3D.withAlpha(primary, 0.78),
            );
            Iso3D.fillCircle(
              mc,
              Offset.zero,
              5.8,
              Iso3D.withAlpha(amberIgnite, 0.90),
            );
            Iso3D.fillCircle(mc, Offset.zero, 3.8, const Color(0xFFFEF08A));
            Iso3D.fillCircle(mc, Offset.zero, 2.2, Colors.white);
          },
        );
      }
      return;
    }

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

    if (faction == FactionId.astralAlien) {
      // `prj_std_alien` — Pulso de Antimatéria de Veyr: violet-cyan plasma pulse
      // with luminous warp tail, magenta-cyan corona & stellar-white neutron core!
      final tailLong = dist > 14.0 ? cPt - (delta / dist) * 14.0 : sPt;
      final tailCore = dist > 9.0 ? cPt - (delta / dist) * 9.0 : sPt;
      Iso3D.drawLineRound(
        canvas,
        tailLong,
        cPt,
        Iso3D.withAlpha(primary, 0.56),
        5.2,
      );
      Iso3D.drawLineRound(
        canvas,
        tailCore,
        cPt,
        Iso3D.withAlpha(accent, 0.92),
        2.9,
      );
      Iso3D.fillCircle(
        canvas,
        cPt,
        4.6,
        Iso3D.withAlpha(const Color(0xFFD946EF), 0.78),
      );
      Iso3D.fillCircle(canvas, cPt, 3.1, accent);
      Iso3D.fillCircle(canvas, cPt, 1.8, Colors.white);
      return;
    }

    if (faction == FactionId.axiomMachine) {
      // `prj_std_axiom` — Pulso Gauss-Quântico Axiom: hyper-velocity cyan-silver Gauss rail slug
      // with electromagnetic shock ring!
      final dir = dist > 0.5 ? delta / dist : const Offset(1, 0);
      final tailLong = dist > 15.0 ? cPt - dir * 15.0 : sPt;
      final tailCore = dist > 9.5 ? cPt - dir * 9.5 : sPt;
      final shockCenter = dist > 5.0 ? cPt - dir * 4.2 : cPt;
      Iso3D.drawLineRound(
        canvas,
        tailLong,
        cPt,
        Iso3D.withAlpha(const Color(0xFF38BDF8), 0.62),
        4.8,
      );
      Iso3D.drawLineRound(
        canvas,
        tailCore,
        cPt,
        const Color(0xFFE2E8F0),
        2.4,
      );
      // Electromagnetic shock ring around Gauss rail slug
      Iso3D.drawLineRound(
        canvas,
        shockCenter - perp * 4.2,
        shockCenter + perp * 4.2,
        Iso3D.withAlpha(const Color(0xFF67E8F9), 0.88),
        1.5,
      );
      Iso3D.fillCircle(canvas, cPt, 2.8, const Color(0xFF67E8F9));
      Iso3D.fillCircle(canvas, cPt, 1.5, Colors.white);
      return;
    }

    // Crisp directed plasma bolt / nanoviral quantum spore with tail streak
    final tail = dist > 10.0 ? cPt - (delta / dist) * 9.0 : sPt;
    if (faction == FactionId.phageVirus) {
      Iso3D.drawLineRound(
        canvas,
        tail,
        cPt,
        Iso3D.withAlpha(accent, 0.86),
        3.2,
      );
      Iso3D.drawLineRound(
        canvas,
        tail,
        cPt,
        Iso3D.withAlpha(primary, 0.92),
        1.8,
      );
      Iso3D.fillCircle(canvas, cPt, 3.0, const Color(0xFF4ADE80));
      Iso3D.fillCircle(canvas, cPt, 1.5, Colors.white);
      return;
    }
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
