import 'dart:math' as math;
import 'dart:typed_data';

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'biome_terrain_renderer.dart';
import 'iso_volumetric_primitives.dart';
import 'phage_omega_skeleton_rig.dart';
import 'wind_field_dp.dart';

enum GroundScarKind {
  ballisticCrater,
  quantumVeinCrater,
  treeStumpRuin,
  domeRubbleRuin,
  archPylonRuin,
  crystalSocketDischarge,
  structureFoundationRuin,
  waterImpactRipple,
}

/// Fixed-capacity `O(1)` Zero-GC Ring Buffer for persistent 3D ground craters,
/// vitrified *TerraVein* fissures, hydro-impact ripples, and environmental ruins.
class GroundCraterRingBuffer {
  final int capacity;
  final Float32List worldX;
  final Float32List worldY;
  final Float32List radiusCells;
  final Float32List heatLevel;
  final Uint8List kindIndex;
  final Uint8List factionIndex;
  final Uint8List variantIndex;
  final Uint8List surfaceBiomeIndex;
  final Uint8List active;

  int _head = 0;
  int _count = 0;
  int _insertSeq = 0;

  GroundCraterRingBuffer({this.capacity = 192})
      : assert(capacity >= 8),
        worldX = Float32List(capacity),
        worldY = Float32List(capacity),
        radiusCells = Float32List(capacity),
        heatLevel = Float32List(capacity),
        kindIndex = Uint8List(capacity),
        factionIndex = Uint8List(capacity),
        variantIndex = Uint8List(capacity),
        surfaceBiomeIndex = Uint8List(capacity),
        active = Uint8List(capacity);

  int get count => _count;
  int get head => _head;
  int get totalInserted => _insertSeq;

  void clear() {
    _head = 0;
    _count = 0;
    _insertSeq = 0;
    active.fillRange(0, capacity, 0);
  }

  /// Inserts or intensifies a ground scar in strict `O(1)` time with zero heap allocations.
  int recordImpact({
    required GroundScarKind kind,
    required double wx,
    required double wy,
    required double radius,
    FactionId faction = FactionId.neutral,
    CraterBiomeSurface surfaceBiome = CraterBiomeSurface.grass,
    double initialHeat = 1.0,
    bool coalesceNearby = true,
  }) {
    if (radius <= 0.05) return -1;
    final clampedR = radius.clamp(0.45, 4.8);

    // Optional O(1) recent-slot coalescing (last 4 entries) for rapid multi-projectile salvos
    if (coalesceNearby && _count > 0) {
      final checkLimit = _count < 4 ? _count : 4;
      for (var step = 1; step <= checkLimit; step++) {
        final idx = (_head - step + capacity) % capacity;
        if (active[idx] == 0) continue;
        final existingKind = GroundScarKind.values[kindIndex[idx]];
        if (existingKind != kind) continue;
        final dx = worldX[idx] - wx;
        final dy = worldY[idx] - wy;
        if (dx * dx + dy * dy <= 0.30) {
          if (clampedR > radiusCells[idx]) {
            radiusCells[idx] = clampedR;
          }
          heatLevel[idx] = initialHeat.clamp(0.0, 1.0);
          factionIndex[idx] = faction.index;
          surfaceBiomeIndex[idx] = surfaceBiome.index;
          return idx;
        }
      }
    }

    final slot = _head;
    _head = (_head + 1) % capacity;
    if (_count < capacity) {
      _count++;
    }
    final seq = _insertSeq++;
    active[slot] = 1;
    worldX[slot] = wx;
    worldY[slot] = wy;
    radiusCells[slot] = clampedR;
    heatLevel[slot] = initialHeat.clamp(0.0, 1.0);
    kindIndex[slot] = kind.index;
    factionIndex[slot] = faction.index;
    variantIndex[slot] = ((wx.round() * 7 + wy.round() * 13 + seq) & 3);
    surfaceBiomeIndex[slot] = surfaceBiome.index;
    return slot;
  }

  /// `O(1)` bounded check returning `true` if `(wx, wy)` lies inside any active crater depression,
  /// enabling blood & broken wreckage to conform visually inside craters permanently.
  bool isInsideAnyCrater(double wx, double wy) {
    if (_count == 0) return false;
    final limit = _count < capacity ? _count : capacity;
    for (var i = 0; i < limit; i++) {
      if (active[i] == 0) continue;
      final k = kindIndex[i];
      if (k != GroundScarKind.ballisticCrater.index &&
          k != GroundScarKind.quantumVeinCrater.index) {
        continue;
      }
      final dx = worldX[i] - wx;
      final dy = worldY[i] - wy;
      final rr = radiusCells[i] * 1.05;
      if (dx * dx + dy * dy <= rr * rr) return true;
    }
    return false;
  }

  /// Temporal Dynamic Programming thermal cooling pass (`heat[t] = decay * heat[t-1]`) in `O(1)`.
  void stepThermalCoolingDP(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.25);
    if (dt <= 0.0 || _count == 0) return;
    final emberDecay = 1.0 / (1.0 + dt * 0.24);
    final waterDecay = 1.0 / (1.0 + dt * 0.62);

    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final h = heatLevel[i];
      if (h <= 0.0) continue;
      if (kindIndex[i] == GroundScarKind.waterImpactRipple.index) {
        final nextW = h * waterDecay;
        if (nextW < 0.06) {
          active[i] = 0;
          heatLevel[i] = 0.0;
        } else {
          heatLevel[i] = nextW;
        }
      } else {
        final nextH = h * emberDecay;
        heatLevel[i] = nextH < 0.03 ? 0.0 : nextH;
      }
    }
  }
}

enum VolumetricVfxKind {
  empSparkRing,
  photonicShieldDome,
  thermoAdrenalShockwave,
  bioPandemicCloud,
  bioTectonicEruption,
  mushroomExplosion,
  quasarBeamStorm,
  tacticalBurstAura,
  tacticalOverdriveAura,
  tacticalRepairSpiral,
  celestialSolarConverge,
  celestialAxiomJudgment,
  celestialCyborgMeteors,
  celestialAstralTempest,
  celestialGaiaAcidShower,
  celestialVirusVortex,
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
      'axiom_singularity_emp' => VolumetricVfxKind.celestialAxiomJudgment,
      'solar_helioprism_dome' => VolumetricVfxKind.celestialSolarConverge,
      'cyborg_adrenal_impact' => VolumetricVfxKind.celestialCyborgMeteors,
      'virus_omega_outbreak' => VolumetricVfxKind.celestialVirusVortex,
      'gaia_bio_eruption' => VolumetricVfxKind.celestialGaiaAcidShower,
      'alien_quasar_tempest' => VolumetricVfxKind.celestialAstralTempest,
      _ => VolumetricVfxKind.mushroomExplosion,
    };
    final ttl = kind.index >= VolumetricVfxKind.celestialSolarConverge.index
        ? 2.4
        : 1.55;
    return VolumetricVfxInstance(
      kind: kind,
      worldCell: worldCell,
      maxRadiusCells: radiusCells,
      primary: primary,
      accent: accent,
      totalTtl: ttl,
    );
  }

  /// Instantiates a creative faction-bespoke 3D volumetric power animation for keyboard troop
  /// and structure abilities (`[W]`, `[E]`, `[R]`) across all 6 Sovereigns (`O(1)`).
  static VolumetricVfxInstance fromTroopAbilityTag({
    required String vfxTag,
    required Offset worldCell,
    double radiusCells = 1.75,
  }) {
    final lower = vfxTag.toLowerCase();
    final isRepair = lower.endsWith('repair');
    final isOverdrive = lower.endsWith('overdrive');
    final isBurst = lower.endsWith('burst');

    if (lower.startsWith('solar_')) {
      return VolumetricVfxInstance(
        kind: isOverdrive
            ? VolumetricVfxKind.photonicShieldDome
            : (isRepair
                ? VolumetricVfxKind.tacticalRepairSpiral
                : VolumetricVfxKind.tacticalBurstAura),
        worldCell: worldCell,
        maxRadiusCells: radiusCells * 1.15,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
        totalTtl: 0.84,
      );
    }
    if (lower.startsWith('axiom_')) {
      return VolumetricVfxInstance(
        kind: isBurst
            ? VolumetricVfxKind.empSparkRing
            : (isOverdrive
                ? VolumetricVfxKind.tacticalOverdriveAura
                : VolumetricVfxKind.tacticalRepairSpiral),
        worldCell: worldCell,
        maxRadiusCells: radiusCells * 1.15,
        primary: const Color(0xFF38BDF8),
        accent: const Color(0xFFE2E8F0),
        totalTtl: 0.86,
      );
    }
    if (lower.startsWith('cyborg_')) {
      return VolumetricVfxInstance(
        kind: isBurst
            ? VolumetricVfxKind.thermoAdrenalShockwave
            : (isOverdrive
                ? VolumetricVfxKind.tacticalBurstAura
                : VolumetricVfxKind.tacticalRepairSpiral),
        worldCell: worldCell,
        maxRadiusCells: radiusCells * 1.18,
        primary: const Color(0xFFFF3D71),
        accent: const Color(0xFFFB923C),
        totalTtl: 0.86,
      );
    }
    if (lower.startsWith('alien_')) {
      return VolumetricVfxInstance(
        kind: isBurst
            ? VolumetricVfxKind.quasarBeamStorm
            : (isOverdrive
                ? VolumetricVfxKind.tacticalOverdriveAura
                : VolumetricVfxKind.tacticalRepairSpiral),
        worldCell: worldCell,
        maxRadiusCells: radiusCells * 1.18,
        primary: const Color(0xFFA855F7),
        accent: const Color(0xFF22D3EE),
        totalTtl: 0.88,
      );
    }
    if (lower.startsWith('gaia_')) {
      return VolumetricVfxInstance(
        kind: isBurst
            ? VolumetricVfxKind.bioTectonicEruption
            : (isRepair
                ? VolumetricVfxKind.tacticalRepairSpiral
                : VolumetricVfxKind.tacticalOverdriveAura),
        worldCell: worldCell,
        maxRadiusCells: radiusCells * 1.16,
        primary: const Color(0xFF10B981),
        accent: const Color(0xFF84CC16),
        totalTtl: 0.88,
      );
    }
    if (lower.startsWith('virus_')) {
      return VolumetricVfxInstance(
        kind: isBurst
            ? VolumetricVfxKind.bioPandemicCloud
            : (isOverdrive
                ? VolumetricVfxKind.tacticalOverdriveAura
                : VolumetricVfxKind.tacticalRepairSpiral),
        worldCell: worldCell,
        maxRadiusCells: radiusCells * 1.20,
        primary: const Color(0xFFEC4899),
        accent: const Color(0xFF14B8A6),
        totalTtl: 0.92,
      );
    }

    switch (vfxTag) {
      case 'troop_burst':
        return VolumetricVfxInstance(
          kind: VolumetricVfxKind.tacticalBurstAura,
          worldCell: worldCell,
          maxRadiusCells: radiusCells,
          primary: const Color(0xFFFACC15),
          accent: const Color(0xFFFB923C),
          totalTtl: 0.72,
        );
      case 'troop_repair':
        return VolumetricVfxInstance(
          kind: VolumetricVfxKind.tacticalRepairSpiral,
          worldCell: worldCell,
          maxRadiusCells: radiusCells,
          primary: const Color(0xFF10B981),
          accent: const Color(0xFF6EE7B7),
          totalTtl: 0.85,
        );
      case 'troop_overdrive':
      default:
        return VolumetricVfxInstance(
          kind: VolumetricVfxKind.tacticalOverdriveAura,
          worldCell: worldCell,
          maxRadiusCells: radiusCells,
          primary: const Color(0xFF00E5FF),
          accent: const Color(0xFF38BDF8),
          totalTtl: 0.76,
        );
    }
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
    final steps = vfx.totalTtl >= 2.0 ? 16 : 10;
    final progQ = (rawProgress * steps).floor().clamp(0, steps - 1);
    final progress = (progQ + 0.5) / steps;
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

        // 3. Ascending quantum double-helix filaments, DNA `|||` rungs & Holographic Omega (`Ω`) crest
        final colPrim = Iso3D.withAlpha(vfx.primary, 0.84 * fade);
        final colAcc = Iso3D.withAlpha(vfx.accent, 0.88 * fade);
        final colTurq = Iso3D.withAlpha(const Color(0xFF2DD4BF), 0.88 * fade);
        final colSpore = Iso3D.withAlpha(const Color(0xFF4ADE80), 0.90 * fade);
        for (var h = 0; h < 6; h++) {
          final ha = h * (math.pi / 3.0) + progress * 1.8;
          final hx = cx +
              PhageOmegaSkeletonRig.sampleLut(PhageOmegaSkeletonRig.helixCos, ha) *
                  maxR *
                  0.52;
          final hy = cy +
              PhageOmegaSkeletonRig.sampleLut(PhageOmegaSkeletonRig.helixSin, ha) *
                  maxR *
                  0.52 *
                  Iso3D.tiltY;
          final rise = (12.0 + progress * 36.0 + (h % 2) * 8.0) * Iso3D.zScale;
          final sway = PhageOmegaSkeletonRig.sampleLut(
                PhageOmegaSkeletonRig.helixSin,
                progress * 6.0 + h,
              ) *
              5.4;
          final pBotA = Offset(hx - sway * 0.55, hy - 4.0);
          final pMidA = Offset(hx + sway, hy - rise * 0.55);
          final pTopA = Offset(hx - sway * 0.75, hy - rise);
          final pMidB = Offset(hx - sway, hy - rise * 0.55);
          Iso3D.drawLineRound(canvas, pBotA, pMidA, colPrim, 2.1);
          Iso3D.drawLineRound(canvas, pMidA, pTopA, colAcc, 1.8);
          Iso3D.drawLineButt(canvas, pMidA, pMidB, colTurq, 1.2);
          Iso3D.fillCircle(canvas, pTopA, 2.2 * fade + 0.6, colSpore);
        }
        final omegaY = cy - (18.0 + progress * 26.0) * Iso3D.zScale;
        final omegaR = maxR * (0.20 + 0.14 * progress);
        Iso3D.scratchPath
          ..reset()
          ..addArc(
            Rect.fromCenter(
              center: Offset(cx, omegaY),
              width: omegaR * 2.0,
              height: omegaR * 1.65,
            ),
            0.78,
            math.pi * 1.50,
          );
        Iso3D.strokePath(canvas, Iso3D.scratchPath, colTurq, 2.2 * fade + 0.8, round: true);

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

      case VolumetricVfxKind.tacticalBurstAura:
        // Amber/Gold Burst Fire Aura (`[E]` Rajada / Surto / Salva / Sobrecarga Defensiva)
        final rOuter = maxR * (0.38 + 0.62 * progress);
        final rInner = rOuter * 0.64;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: rOuter * 2.0,
            height: rOuter * 2.0 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.primary, 0.90 * fade),
          2.6,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy - 6.0 * Iso3D.zScale),
            width: rInner * 2.0,
            height: rInner * 2.0 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.accent, 0.78 * fade),
          1.8,
        );
        Iso3D.scratchPath.reset();
        for (var k = 0; k < 8; k++) {
          final a = progress * 2.2 + k * (math.pi / 4.0);
          final x0 = cx + math.cos(a) * rInner * 0.72;
          final y0 = cy + math.sin(a) * rInner * 0.72 * Iso3D.tiltY;
          final x1 = cx + math.cos(a) * rOuter * 1.08;
          final y1 = cy + math.sin(a) * rOuter * 1.08 * Iso3D.tiltY;
          Iso3D.scratchPath
            ..moveTo(x0, y0)
            ..lineTo(x1, y1);
        }
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(vfx.accent, 0.88 * fade),
          1.5,
          round: true,
        );

      case VolumetricVfxKind.tacticalOverdriveAura:
        // Faction-tinted Supersonic Trail & Shield Ring (`[E]`)
        for (var layer = 0; layer < 2; layer++) {
          final rRing = maxR * (0.42 + 0.56 * progress - layer * 0.16).clamp(0.18, 1.0);
          final lift = (layer * 8.0 + progress * 10.0) * Iso3D.zScale;
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset(cx, cy - lift),
              width: rRing * 2.0,
              height: rRing * 2.0 * Iso3D.tiltY,
            ),
            Iso3D.withAlpha(
              layer == 0 ? vfx.primary : vfx.accent,
              (0.88 - layer * 0.18) * fade,
            ),
            layer == 0 ? 2.4 : 1.6,
          );
        }
        for (var k = 0; k < 6; k++) {
          final a = progress * 3.1 + k * (math.pi / 3.0);
          final px = cx + math.cos(a) * maxR * 0.76;
          final py = cy + math.sin(a) * maxR * 0.76 * Iso3D.tiltY -
              (4.0 + progress * 14.0) * Iso3D.zScale;
          Iso3D.fillCircle(
            canvas,
            Offset(px, py),
            2.2 * fade + 0.6,
            Iso3D.withAlpha(Colors.white, 0.90 * fade),
          );
        }

      case VolumetricVfxKind.tacticalRepairSpiral:
        // Faction-tinted Nano-Repair / Bio-Regen Ascending Helix (`[R]`)
        final baseR = maxR * 0.68;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: baseR * 2.0,
            height: baseR * 2.0 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(vfx.primary, 0.76 * fade),
          2.0,
        );
        for (var s = 0; s < 10; s++) {
          final frac = s / 10.0;
          final ang = progress * 4.2 + s * 0.95;
          final rad = baseR * (0.85 - frac * 0.35);
          final lift = (4.0 + frac * 28.0 + progress * 14.0) * Iso3D.zScale;
          final sx = cx + math.cos(ang) * rad;
          final sy = cy + math.sin(ang) * rad * Iso3D.tiltY - lift;
          Iso3D.fillCircle(
            canvas,
            Offset(sx, sy),
            2.3 * fade + 0.7,
            Iso3D.withAlpha(
              s.isEven ? vfx.primary : vfx.accent,
              0.92 * fade,
            ),
          );
        }

      case VolumetricVfxKind.celestialSolarConverge:
        // Aurélio Vance [Q] — Convergência Helioprisma: 3 celestial golden-cyan sun pillars
        // descending from the stratosphere + prism shock halos at ground contact!
        final dropT = (progress / 0.42).clamp(0.0, 1.0);
        final skyH = 195.0;
        for (var p = 0; p < 3; p++) {
          final a = progress * 1.4 + p * (2.0 * math.pi / 3.0);
          final px = cx + math.cos(a) * maxR * (p == 0 ? 0.0 : 0.44);
          final py = cy + math.sin(a) * maxR * (p == 0 ? 0.0 : 0.44) * Iso3D.tiltY;
          final curBottomY = py - (1.0 - dropT) * skyH;
          final pillarW = (p == 0 ? 18.0 : 10.5) * (0.45 + 0.55 * fade);
          Iso3D.drawLineRound(
            canvas,
            Offset(px, curBottomY - skyH),
            Offset(px, curBottomY),
            Iso3D.withAlpha(const Color(0xFFFACC15), 0.34 * fade),
            pillarW * 1.75,
          );
          Iso3D.drawLineRound(
            canvas,
            Offset(px, curBottomY - skyH),
            Offset(px, curBottomY),
            Iso3D.withAlpha(const Color(0xFF00E5FF), 0.78 * fade),
            pillarW * 0.72,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(px, curBottomY - skyH),
            Offset(px, curBottomY),
            Iso3D.withAlpha(Colors.white, 0.92 * fade),
            pillarW * 0.30,
          );
          if (dropT > 0.72) {
            final burstR = maxR * (0.28 + 0.68 * ((progress - 0.30) / 0.70).clamp(0.0, 1.0));
            Iso3D.strokeOval(
              canvas,
              Rect.fromCenter(center: Offset(px, py), width: burstR * 1.8, height: burstR * 1.8 * Iso3D.tiltY),
              Iso3D.withAlpha(const Color(0xFFFDE047), 0.75 * fade),
              2.6,
            );
            Iso3D.fillCircle(canvas, Offset(px, py), 6.5 * fade + 1.5, Iso3D.withAlpha(Colors.white, 0.90 * fade));
          }
        }

      case VolumetricVfxKind.celestialAxiomJudgment:
        // AXIOM-0 [Q] — Pulso de Singularidade Zero: floating holographic sky Tesseract lattice
        // hurling jagged judgment lightning bolts straight down + concentric EMP ground arcs!
        const axCyan = Color(0xFF38BDF8);
        const axGlow = Color(0xFFBAE6FD);
        final latticeY = cy - 135.0;
        final latW = maxR * 0.42;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset(cx, latticeY), width: latW * 2.1, height: latW * 0.85),
          Iso3D.withAlpha(axCyan, 0.82 * fade),
          2.2,
        );
        for (var b = 0; b < 5; b++) {
          final ang = progress * 2.1 + b * (2.0 * math.pi / 5.0);
          final gx = cx + math.cos(ang) * maxR * 0.68;
          final gy = cy + math.sin(ang) * maxR * 0.68 * Iso3D.tiltY;
          final topPt = Offset(cx + math.cos(ang + 0.5) * latW * 0.7, latticeY);
          Iso3D.scratchPath.reset();
          Iso3D.scratchPath.moveTo(topPt.dx, topPt.dy);
          for (var s = 1; s < 5; s++) {
            final t = s / 5.0;
            final midX = topPt.dx +
                (gx - topPt.dx) * t +
                (((s + b) % 2 == 0) ? 11.0 : -11.0) * fade;
            final midY = topPt.dy + (gy - topPt.dy) * t;
            Iso3D.scratchPath.lineTo(midX, midY);
          }
          Iso3D.scratchPath.lineTo(gx, gy);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(axCyan, 0.55 * fade), 4.6, round: true);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(axGlow, 0.95 * fade), 1.8, round: true);
          Iso3D.fillCircle(canvas, Offset(gx, gy), 5.0 * fade + 1.0, Iso3D.withAlpha(Colors.white, 0.90 * fade));
        }
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: const Offset(cx, cy), width: maxR * (0.4 + 0.6 * progress) * 2.0, height: maxR * (0.4 + 0.6 * progress) * 2.0 * Iso3D.tiltY),
          Iso3D.withAlpha(axCyan, 0.85 * fade),
          2.8,
        );

      case VolumetricVfxKind.celestialCyborgMeteors:
        // Valéria Kross [Q] — Impacto Adrenal-Titânio: diagonal storm of flaming tungsten meteors
        // descending from the sky onto the target area with molten ember craters!
        for (var m = 0; m < 6; m++) {
          final phaseOff = (m * 0.11);
          final mt = ((progress * 1.45) - phaseOff).clamp(0.0, 1.0);
          if (mt <= 0.01) continue;
          final ang = m * 1.04 + 0.35;
          final dstX = cx + math.cos(ang) * maxR * (0.18 + 0.56 * ((m % 3) / 2.0));
          final dstY = cy + math.sin(ang) * maxR * (0.18 + 0.56 * ((m % 3) / 2.0)) * Iso3D.tiltY;
          final srcX = dstX - 88.0;
          final srcY = dstY - 178.0;
          final curX = srcX + (dstX - srcX) * mt;
          final curY = srcY + (dstY - srcY) * mt;
          if (mt < 0.95) {
            Iso3D.drawLineRound(
              canvas,
              Offset(curX - 24.0, curY - 48.0),
              Offset(curX, curY),
              Iso3D.withAlpha(const Color(0xFFFF3D71), 0.78 * fade),
              7.5 * fade + 2.0,
            );
            Iso3D.drawLineRound(
              canvas,
              Offset(curX - 16.0, curY - 32.0),
              Offset(curX, curY),
              Iso3D.withAlpha(const Color(0xFFFB923C), 0.92 * fade),
              4.0 * fade + 1.0,
            );
            Iso3D.fillCircle(canvas, Offset(curX, curY), 5.2 * fade + 1.5, const Color(0xFFFEF08A));
          } else {
            final ring = maxR * 0.35 * (0.4 + 0.6 * fade);
            Iso3D.strokeOval(
              canvas,
              Rect.fromCenter(center: Offset(dstX, dstY), width: ring * 2.0, height: ring * 2.0 * Iso3D.tiltY),
              Iso3D.withAlpha(const Color(0xFFFB923C), 0.85 * fade),
              2.6,
            );
            Iso3D.fillCircle(canvas, Offset(dstX, dstY), 7.5 * fade + 1.0, Iso3D.withAlpha(const Color(0xFFFEF08A), 0.90 * fade));
          }
        }

      case VolumetricVfxKind.celestialAstralTempest:
        // Zha'Kael [Q] — Tempestade Astral de Áuriga: twin violet-cyan quasar beams descending from
        // zenith portal vortex with sweeping spiral starlight sweep!
        const alViolet = Color(0xFFA855F7);
        const alCyan = Color(0xFF22D3EE);
        final portalY = cy - 165.0;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset(cx, portalY), width: maxR * 1.15, height: maxR * 0.48),
          Iso3D.withAlpha(alViolet, 0.85 * fade),
          3.2,
        );
        for (final sign in const <double>[-1.0, 1.0]) {
          final sweep = progress * 4.5 + (sign < 0 ? 0.0 : math.pi);
          final gx = cx + math.cos(sweep) * maxR * 0.45 * (1.0 - progress * 0.55);
          final gy = cy + math.sin(sweep) * maxR * 0.45 * Iso3D.tiltY;
          final px = cx + sign * 24.0;
          Iso3D.drawLineRound(canvas, Offset(px, portalY), Offset(gx, gy), Iso3D.withAlpha(alViolet, 0.55 * fade), 10.5 * fade + 2.0);
          Iso3D.drawLineRound(canvas, Offset(px, portalY), Offset(gx, gy), Iso3D.withAlpha(alCyan, 0.92 * fade), 4.6 * fade + 1.0);
          Iso3D.drawLineButt(canvas, Offset(px, portalY), Offset(gx, gy), Iso3D.withAlpha(Colors.white, 0.95 * fade), 1.8);
          Iso3D.fillCircle(canvas, Offset(gx, gy), 7.0 * fade + 1.5, Iso3D.withAlpha(alCyan, 0.90 * fade));
        }

      case VolumetricVfxKind.celestialGaiaAcidShower:
        // Krag'Mora [Q] — Erupção Bio-Tectônica: virulent toxic green cloud ceiling raining
        // corrosive emerald-lime droplets down onto bubbling neuro-acid ground pools!
        const gaiaEm = Color(0xFF10B981);
        const gaiaLime = Color(0xFF84CC16);
        final cloudY = cy - 138.0;
        for (var c = 0; c < 4; c++) {
          final cxOff = cx + math.cos(c * 1.57 + progress * 0.8) * maxR * 0.36;
          final cyOff = cloudY + math.sin(c * 1.57) * 14.0;
          Iso3D.fillCircle(canvas, Offset(cxOff, cyOff), maxR * 0.28, Iso3D.withAlpha(gaiaEm, 0.34 * fade));
          Iso3D.fillCircle(canvas, Offset(cxOff - 6.0, cyOff - 4.0), maxR * 0.18, Iso3D.withAlpha(gaiaLime, 0.30 * fade));
        }
        for (var d = 0; d < 14; d++) {
          final rx = math.cos(d * 2.39) * maxR * 0.72;
          final ry = math.sin(d * 2.39) * maxR * 0.72 * Iso3D.tiltY;
          final dropFrac = (progress * 1.9 + (d % 5) * 0.18) % 1.0;
          final sx = cx + rx * 0.85;
          final dx = cx + rx;
          final dy = cy + ry;
          final cloudStartY = cloudY + 8.0;
          final sy = cloudStartY + (dy - cloudStartY) * dropFrac;
          final prevFrac = (dropFrac - 0.12).clamp(0.0, 1.0);
          Iso3D.drawLineRound(
            canvas,
            Offset(sx + (dx - sx) * prevFrac, sy - 18.0),
            Offset(dx, sy),
            Iso3D.withAlpha(d.isEven ? gaiaLime : gaiaEm, 0.88 * fade),
            2.8,
          );
          if (dropFrac > 0.85) {
            Iso3D.strokeOval(
              canvas,
              Rect.fromCenter(center: Offset(dx, dy), width: 16.0, height: 16.0 * Iso3D.tiltY),
              Iso3D.withAlpha(gaiaLime, 0.75 * fade),
              1.6,
            );
          }
        }

      case VolumetricVfxKind.celestialVirusVortex:
        // Nyx-Phage [Q] — Surto Pandêmico Ω: swirling hyper-dense neon-purple & bio-violet
        // nanoviral mist funnel descending from the sky (`"roxo brilhante"` cyclone)!
        const virPurple = Color(0xFFC026D3);
        const virBright = Color(0xFFE879F9);
        final layers = 14;
        for (var l = 0; l < layers; l++) {
          final hFrac = l / (layers - 1); // 0 = ground, 1 = sky
          final lift = hFrac * 155.0;
          final rad = maxR * (0.28 + 0.64 * hFrac) * (0.72 + 0.28 * math.sin(progress * math.pi));
          final spin = progress * 5.2 - hFrac * 2.4;
          final wobbleX = math.cos(spin) * rad * 0.18;
          final wobbleY = math.sin(spin) * rad * 0.10;
          Iso3D.fillCircle(
            canvas,
            Offset(cx + wobbleX, cy - lift + wobbleY),
            (rad * 0.34).clamp(6.0, 42.0),
            Iso3D.withAlpha(l.isEven ? virPurple : virBright, (0.24 + 0.18 * (1.0 - hFrac)) * fade),
          );
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset(cx + wobbleX, cy - lift + wobbleY),
              width: rad * 1.45,
              height: rad * 1.45 * Iso3D.tiltY,
            ),
            Iso3D.withAlpha(virBright, 0.62 * fade),
            1.8,
          );
        }
    }
  }

  /// Renders 3D Projectiles, Twin Continuous Laser Beams (`outlive2.jpg`),
  /// and Category-Unique Attack Animations (`commander`, `harvester`, `mount`, `monster`,
  /// `machine`, `aircraft`, `structure`) + all 6 Sovereign Ultimate Weapon super-shots!
  static void renderProjectile3D(
    Canvas canvas, {
    required FactionId faction,
    required bool isUltimate,
    required bool isSplash,
    required Offset startPx,
    required Offset currentPx,
    required Color primary,
    required Color accent,
    ObjectCategory? attackerCategory,
    double flightProgress = 0.5,
    String? attackerSpecId,
  }) {
    const zLift = Offset(0, -10.0);
    final sPt = startPx + zLift;
    final cPt = currentPx + zLift;
    final delta = cPt - sPt;
    final dist = delta.distance;
    final dir = dist > 0.5 ? (delta / dist) : const Offset(1.0, 0.0);
    final perp = dist > 0.5
        ? Offset(-delta.dy / dist, delta.dx / dist)
        : const Offset(0, 1);

    // Category-Unique Non-Ultimate Attack Visuals (7 distinct choreographies tinted by faction!)
    if (!isUltimate && attackerCategory != null) {
      switch (attackerCategory) {
        case ObjectCategory.commander:
          // 1. Sovereign Hero: Twin harmonic energy lance + spiraling photon wake + star flare
          final tail = dist > 32.0 ? cPt - dir * 32.0 : sPt;
          for (final side in const <double>[-2.8, 2.8]) {
            final off = perp * side;
            Iso3D.drawLineRound(canvas, tail + off, cPt + off * 0.3, Iso3D.withAlpha(primary, 0.72), 3.6);
            Iso3D.drawLineRound(canvas, tail + off * 0.5, cPt, Iso3D.withAlpha(accent, 0.92), 1.8);
          }
          Iso3D.drawLineRound(canvas, tail, cPt, Colors.white, 1.15);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(center: cPt, width: 15.0, height: 10.0),
            Iso3D.withAlpha(accent, 0.85),
            1.4,
          );
          Iso3D.fillCircle(canvas, cPt, 4.6, Iso3D.withAlpha(primary, 0.82));
          Iso3D.fillCircle(canvas, cPt, 2.3, Colors.white);
          return;

        case ObjectCategory.harvester:
          // 2. Constructor: Jagged industrial plasma-cutter electric welding arc
          final segs = 5;
          Iso3D.scratchPath
            ..reset()
            ..moveTo(sPt.dx, sPt.dy);
          for (var k = 1; k < segs; k++) {
            final t = k / segs;
            final zig = (k.isEven ? 1.0 : -1.0) * (3.2 + (flightProgress * 2.0));
            final p = Offset.lerp(sPt, cPt, t)! + perp * zig;
            Iso3D.scratchPath.lineTo(p.dx, p.dy);
          }
          Iso3D.scratchPath.lineTo(cPt.dx, cPt.dy);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(primary, 0.55), 3.8, round: true);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, accent, 1.8, round: true);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 0.85, round: true);
          Iso3D.fillCircle(canvas, cPt, 3.0, const Color(0xFFFEF08A));
          return;

        case ObjectCategory.mount:
          // 3. Sovereign Mount: Twin V-formation sonic predator bolts + shockwave rings
          final boltLen = math.min(dist, 18.0);
          for (final side in const <double>[-4.2, 4.2]) {
            final head = cPt + perp * side - dir * (side.abs() * 0.45);
            final tail = head - dir * boltLen;
            Iso3D.drawLineRound(canvas, tail, head, Iso3D.withAlpha(primary, 0.78), 3.6);
            Iso3D.drawLineRound(canvas, head - dir * (boltLen * 0.65), head, Colors.white, 1.5);
            Iso3D.fillCircle(canvas, head, 2.2, accent);
          }
          final ringPt = dist > 10.0 ? cPt - dir * 8.0 : cPt;
          Iso3D.drawLineRound(
            canvas,
            ringPt - perp * 7.5,
            ringPt + perp * 7.5,
            Iso3D.withAlpha(accent, 0.72),
            1.6,
          );
          return;

        case ObjectCategory.monster:
          // 4. Monster / Shock Trooper: Sweeping glowing crescent claw/blade slash wave!
          final ang = math.atan2(dir.dy, dir.dx);
          final tail = dist > 16.0 ? cPt - dir * 16.0 : sPt;
          Iso3D.drawLineRound(canvas, tail, cPt, Iso3D.withAlpha(primary, 0.48), 4.4);
          canvas.save();
          canvas.translate(cPt.dx, cPt.dy);
          canvas.rotate(ang);
          Iso3D.scratchPath
            ..reset()
            ..moveTo(-5.0, -9.5)
            ..quadraticBezierTo(9.0, 0.0, -5.0, 9.5)
            ..quadraticBezierTo(2.4, 0.0, -5.0, -9.5)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(primary, 0.88));
          Iso3D.strokePath(canvas, Iso3D.scratchPath, accent, 1.7, round: true);
          Iso3D.scratchPathB
            ..reset()
            ..moveTo(-3.5, -7.2)
            ..quadraticBezierTo(7.4, 0.0, -3.5, 7.2);
          Iso3D.strokePath(canvas, Iso3D.scratchPathB, Colors.white, 1.0, round: true);
          canvas.restore();
          return;

        case ObjectCategory.machine:
          // 5. Heavy Siege Machine: High-arcing 3D parabolic artillery shell + corkscrew smoke rings!
          final arcZ = math.sin(flightProgress.clamp(0.0, 1.0) * math.pi) * 28.0;
          final shellPt = Offset(cPt.dx, cPt.dy - arcZ);
          final smokeCol =
              (faction == FactionId.phageVirus || faction == FactionId.gaiaMonster)
                  ? const Color(0xFF4ADE80)
                  : const Color(0xFFE2E8F0);
          for (var k = 1; k <= 5; k++) {
            final tp = (flightProgress - k * 0.09).clamp(0.0, 1.0);
            final base = Offset.lerp(sPt, cPt, flightProgress > 0.01 ? (tp / flightProgress).clamp(0.0, 1.0) : 0.0)!;
            final zP = math.sin(tp * math.pi) * 28.0;
            final spiral = math.sin(k * 1.9 + flightProgress * 12.0) * 2.4;
            final puff = Offset(base.dx + perp.dx * spiral, base.dy + perp.dy * spiral - zP);
            Iso3D.fillCircle(
              canvas,
              puff,
              (4.6 - k * 0.65).clamp(1.4, 4.6),
              Iso3D.withAlpha(smokeCol, (0.50 - k * 0.08).clamp(0.10, 0.50)),
            );
          }
          // Ground shadow under arcing artillery shell
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: currentPx, width: 8.0, height: 4.5),
            const Color(0x42020617),
          );
          Iso3D.fillCircle(canvas, shellPt, 5.8, Iso3D.withAlpha(accent, 0.72));
          Iso3D.fillCircle(canvas, shellPt, 4.0, primary);
          Iso3D.fillCircle(canvas, shellPt, 2.0, Colors.white);
          return;

        case ObjectCategory.aircraft:
          // 6. Air Supremacy Craft: Twin under-wing diving missiles with crisp contrail ribbons
          final seg = math.min(dist, 28.0);
          for (final side in const <double>[-5.2, 5.2]) {
            final off = perp * side;
            final head = cPt + off * 0.65;
            final tail = head - dir * seg + off * 0.35;
            Iso3D.drawLineRound(canvas, tail, head, const Color(0x66E2E8F0), 2.4);
            Iso3D.drawLineRound(canvas, head - dir * math.min(seg, 12.0), head, Iso3D.withAlpha(primary, 0.90), 3.0);
            Iso3D.fillCircle(canvas, head, 2.6, accent);
            Iso3D.fillCircle(canvas, head, 1.3, Colors.white);
          }
          return;

        case ObjectCategory.structure:
          // 6 Unique Defensive Crystal Shot VFXs (`str_crystal_solar..virus`)
          if (attackerSpecId != null && attackerSpecId.startsWith('str_crystal_')) {
            switch (attackerSpecId) {
              case 'str_crystal_solar':
                // Golden-cyan refracting prism beam + diamond sparkle nodes
                Iso3D.drawLineRound(canvas, sPt, cPt, const Color(0x88FACC15), 5.8);
                Iso3D.drawLineRound(canvas, sPt, cPt, const Color(0xF000E5FF), 2.5);
                Iso3D.drawLineButt(canvas, sPt, cPt, Colors.white, 1.1);
                for (final frac in const <double>[0.35, 0.70]) {
                  final node = Offset.lerp(sPt, cPt, frac)!;
                  Iso3D.fillCircle(canvas, node, 4.2, const Color(0xCCFACC15));
                  Iso3D.fillCircle(canvas, node, 2.0, Colors.white);
                }
                Iso3D.fillCircle(canvas, cPt, 5.0, const Color(0xFFFEF08A));
                return;

              case 'str_crystal_axiom':
                // Jagged cyan-blue Tesseract phase arc + square lock glyph
                Iso3D.scratchPath
                  ..reset()
                  ..moveTo(sPt.dx, sPt.dy);
                for (var s = 1; s < 5; s++) {
                  final p = Offset.lerp(sPt, cPt, s / 5.0)! +
                      perp * (s.isEven ? 5.5 : -5.5);
                  Iso3D.scratchPath.lineTo(p.dx, p.dy);
                }
                Iso3D.scratchPath.lineTo(cPt.dx, cPt.dy);
                Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0x8838BDF8), 5.0, round: true);
                Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0xFFE0F2FE), 2.0, round: true);
                final midAx = Offset.lerp(sPt, cPt, 0.5)!;
                Iso3D.strokeOval(
                  canvas,
                  Rect.fromCenter(center: midAx, width: 10.0, height: 10.0),
                  const Color(0xFF38BDF8),
                  1.5,
                );
                Iso3D.fillCircle(canvas, cPt, 4.4, const Color(0xFF38BDF8));
                return;

              case 'str_crystal_cyborg':
                // Superheated crimson-orange thermo-plasma jet + ember wake
                final tail = dist > 26.0 ? cPt - dir * 26.0 : sPt;
                Iso3D.drawLineRound(canvas, tail, cPt, const Color(0x99FF3D71), 6.2);
                Iso3D.drawLineRound(canvas, tail + dir * 6.0, cPt, const Color(0xFFFB923C), 3.2);
                Iso3D.fillCircle(canvas, cPt - dir * 10.0, 2.6, const Color(0xFFFB923C));
                Iso3D.fillCircle(canvas, cPt, 4.6, const Color(0xFFFF3D71));
                Iso3D.fillCircle(canvas, cPt, 2.2, Colors.white);
                return;

              case 'str_crystal_alien':
                // Twisting violet-cyan gravity-quasar sinusoidal wave beam
                Iso3D.scratchPath
                  ..reset()
                  ..moveTo(sPt.dx, sPt.dy);
                for (var s = 1; s <= 6; s++) {
                  final f = s / 6.0;
                  final wave = math.sin(f * math.pi * 3.0 + flightProgress * 6.0) * 6.0;
                  final p = Offset.lerp(sPt, cPt, f)! + perp * wave;
                  Iso3D.scratchPath.lineTo(p.dx, p.dy);
                }
                Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0x99A855F7), 4.8, round: true);
                Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0xFF22D3EE), 1.9, round: true);
                Iso3D.fillCircle(canvas, cPt, 5.2, const Color(0xFFA855F7));
                Iso3D.fillCircle(canvas, cPt, 2.3, Colors.white);
                return;

              case 'str_crystal_gaia':
                // Corrosive emerald-lime spore bolt + bioluminescent tendrils
                final tail = dist > 24.0 ? cPt - dir * 24.0 : sPt;
                for (final side in const <double>[-3.2, 3.2]) {
                  Iso3D.drawLineRound(
                    canvas,
                    tail + perp * side,
                    cPt,
                    const Color(0xAA10B981),
                    2.6,
                  );
                }
                Iso3D.drawLineRound(canvas, sPt, cPt, const Color(0x6684CC16), 3.2);
                Iso3D.fillCircle(canvas, cPt, 5.0, const Color(0xFF10B981));
                Iso3D.fillCircle(canvas, cPt, 2.6, const Color(0xFFD9F99D));
                return;

              case 'str_crystal_virus':
                // Helical purple-magenta nanoviral needle lance + toxic capsid orb
                for (final side in const <double>[-3.6, 3.6]) {
                  final off = perp * side;
                  Iso3D.drawLineRound(
                    canvas,
                    sPt + off,
                    cPt - off * 0.4,
                    side < 0 ? const Color(0xCC9333EA) : const Color(0xCCF43F5E),
                    2.6,
                  );
                }
                Iso3D.drawLineButt(canvas, sPt, cPt, const Color(0xFFE879F9), 1.4);
                Iso3D.fillCircle(canvas, cPt, 4.8, const Color(0xFFE879F9));
                Iso3D.fillCircle(canvas, cPt, 2.2, Colors.white);
                return;
            }
          }
          // 7. Defense Turret / Citadel: Continuous high-velocity point-defense rail/laser pulse
          Iso3D.drawLineRound(canvas, sPt, cPt, Iso3D.withAlpha(primary, 0.52), 4.8);
          Iso3D.drawLineRound(canvas, sPt, cPt, Iso3D.withAlpha(accent, 0.90), 2.4);
          Iso3D.drawLineButt(canvas, sPt, cPt, Colors.white, 1.1);
          final capRing = Offset.lerp(sPt, cPt, 0.55)!;
          Iso3D.drawLineRound(
            canvas,
            capRing - perp * 5.0,
            capRing + perp * 5.0,
            Iso3D.withAlpha(accent, 0.85),
            1.6,
          );
          Iso3D.fillCircle(canvas, cPt, 4.0, accent);
          Iso3D.fillCircle(canvas, cPt, 2.0, Colors.white);
          return;

        default:
          break;
      }
    }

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
      // `prj_ult_cyborg` — Disparo Supremo "Ragnarok-Prime" (`14_prj_cyborg_projeteis_termo_cineticos.png`):
      // Elongated Solar-Orange (`#FB923C` / `#FEF08A`) thermo-kinetic lance with white-hot core
      // + directional fan of burning sparks & embers cached in `_vfxPictureCache` Zero-GC!
      const cyborgCrimson = Color(0xFFFF3D71);
      const cyborgAmber = Color(0xFFFB923C);
      const cyborgSolar = Color(0xFFFEF08A);
      final dir = dist > 0.5 ? delta / dist : const Offset(1, 0);
      final lanceStart = dist > 42.0 ? cPt - dir * 42.0 : sPt;

      // Outer crimson-amber thermal wake -> Solar-Orange lance -> white-hot core
      Iso3D.drawLineRound(
        canvas,
        lanceStart,
        cPt,
        Iso3D.withAlpha(cyborgCrimson, 0.42),
        6.8,
      );
      Iso3D.drawLineRound(
        canvas,
        lanceStart,
        cPt,
        Iso3D.withAlpha(cyborgAmber, 0.94),
        3.8,
      );
      Iso3D.drawLineRound(
        canvas,
        lanceStart,
        cPt,
        cyborgSolar,
        2.0,
      );
      Iso3D.drawLineButt(
        canvas,
        lanceStart,
        cPt,
        Colors.white,
        1.0,
      );

      // Quantize flight angle into 32 bins so the directional ember/spark fan is 100% Zero-GC cached!
      final flightAng = math.atan2(dir.dy, dir.dx);
      final yawQ = ((flightAng / (2.0 * math.pi)) * 32.0).round() & 31;
      final ragnarokSparkFanKey = Iso3D.packModelKey(
        specCode: 922,
        radiusPx: 16,
        yawQ: yawQ,
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (!Iso3D.drawCachedVfxHit3D(canvas, ragnarokSparkFanKey, cPt.dx, cPt.dy)) {
        final qAng = yawQ * 2.0 * math.pi / 32.0;
        final qDir = Offset(math.cos(qAng), math.sin(qAng));
        final qPerp = Offset(-qDir.dy, qDir.dx);
        Iso3D.recordAndDrawVfx3D(
          canvas,
          cx: cPt.dx,
          cy: cPt.dy,
          packedKey: ragnarokSparkFanKey,
          recordVfxAtOrigin: (mc) {
            // Directional fan of burning sparks & incandescent embers (`leque de fagulhas/brasas`)
            const sparkSpecs = <(double, double, double)>[
              (-9.5, 6.2, 2.2),
              (-8.0, -5.8, 2.1),
              (-12.0, 3.4, 2.6),
              (-11.5, -3.2, 2.5),
              (-6.5, 8.2, 1.8),
              (-6.2, -8.0, 1.8),
              (5.2, 3.0, 1.8),
              (5.0, -3.0, 1.8),
              (8.5, 0.0, 2.4),
            ];
            for (var i = 0; i < sparkSpecs.length; i++) {
              final sp = sparkSpecs[i];
              final s0 = qDir * (sp.$1 * 0.35) + qPerp * (sp.$2 * 0.25);
              final s1 = qDir * sp.$1 + qPerp * sp.$2;
              Iso3D.drawLineRound(
                mc,
                s0,
                s1,
                i.isEven ? cyborgAmber : cyborgSolar,
                1.25,
              );
              Iso3D.fillCircle(
                mc,
                s1,
                0.85,
                i % 3 == 0 ? Colors.white : cyborgSolar,
              );
            }
            Iso3D.fillCircle(
              mc,
              Offset.zero,
              5.4,
              Iso3D.withAlpha(cyborgAmber, 0.86),
            );
            Iso3D.fillCircle(mc, Offset.zero, 3.2, cyborgSolar);
            Iso3D.fillCircle(mc, Offset.zero, 1.8, Colors.white);
          },
        );
      }
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `prj_std_cyborg` — Pulso Termo-Cinético Cromo (`14_prj_cyborg_projeteis_termo_cineticos.png`):
      // Elongated Crimson (`#FF3D71`) plasma/laser bolt with luminous rose-crimson corona & pure white core!
      const cyborgCrimson = Color(0xFFFF3D71);
      const cyborgRose = Color(0xFFFB7185);
      final dir = dist > 0.5 ? delta / dist : const Offset(1, 0);
      final tailOuter = dist > 22.0 ? cPt - dir * 22.0 : sPt;
      final tailCore = dist > 14.0 ? cPt - dir * 14.0 : sPt;
      if (isSplash) {
        for (var k = 1; k <= 2; k++) {
          final puffPt = cPt - dir * (16.0 + k * 5.5);
          Iso3D.fillCircle(
            canvas,
            puffPt,
            2.4 - k * 0.5,
            Iso3D.withAlpha(const Color(0xFFE2E8F0), 0.30 - k * 0.08),
          );
        }
      }
      Iso3D.drawLineRound(
        canvas,
        tailOuter,
        cPt,
        Iso3D.withAlpha(cyborgCrimson, 0.58),
        5.4,
      );
      Iso3D.drawLineRound(
        canvas,
        tailOuter,
        cPt,
        Iso3D.withAlpha(cyborgRose, 0.92),
        3.0,
      );
      Iso3D.drawLineRound(
        canvas,
        tailCore,
        cPt,
        Colors.white,
        1.5,
      );
      Iso3D.fillCircle(
        canvas,
        cPt,
        3.1,
        Iso3D.withAlpha(const Color(0xFFFEF08A), 0.90),
      );
      Iso3D.fillCircle(canvas, cPt, 1.7, Colors.white);
      return;
    }

    if (faction == FactionId.gaiaMonster && isUltimate) {
      // `prj_ult_gaia` — Meteoro Bio-Vulcânico "Coração de Gaia" (`prj_ult_gaia_meteoro.png`):
      // Jagged volcanic basalt-magma meteor bolide with blazing amber-gold flame wake & TerraVein sparks!
      final dir = dist > 1.0 ? (delta / dist) : const Offset(1.0, 0.0);
      final segLen = math.min(dist, 56.0);
      final tailStart = dist > 1.0 ? cPt - dir * segLen : sPt;
      // Outer fiery smoke & amber flame plume (`prj_ult_gaia_meteoro.png`)
      Iso3D.drawLineRound(
        canvas,
        tailStart,
        cPt,
        Iso3D.withAlpha(const Color(0xFF9A3412), 0.52),
        9.2,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset.lerp(tailStart, cPt, 0.25)!,
        cPt,
        Iso3D.withAlpha(const Color(0xFFFB923C), 0.84),
        6.2,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset.lerp(tailStart, cPt, 0.45)!,
        cPt,
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.92),
        3.4,
      );
      Offset? prevA;
      for (var step = 0; step <= 4; step++) {
        final t = step / 4.0;
        final basePt = Offset.lerp(tailStart, cPt, t)!;
        final wave = math.sin(t * math.pi * 2.2) * 3.6 * (1.0 - t * 0.4);
        final ptA = basePt + perp * wave;
        if (prevA != null) {
          Iso3D.drawLineRound(
            canvas,
            prevA,
            ptA,
            Iso3D.withAlpha(const Color(0xFF84CC16), 0.65),
            1.5,
          );
        }
        prevA = ptA;
      }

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
            // Incandescent golden corona + molten magma core + jagged dark-volcanic crust shards!
            Iso3D.fillCircle(mc, Offset.zero, 9.6, const Color(0x66FB923C));
            Iso3D.fillCircle(mc, Offset.zero, 7.2, const Color(0xFFF97316));
            Iso3D.fillCircle(
              mc,
              const Offset(-1.4, 1.0),
              4.8,
              const Color(0xFFFACC15),
            );
            Iso3D.fillCircle(
              mc,
              const Offset(-2.2, 1.4),
              2.4,
              const Color(0xFFFEF08A),
            );
            for (final shard in const <Offset>[
              Offset(2.2, -2.4),
              Offset(3.6, 0.4),
              Offset(0.8, 2.8),
              Offset(-0.6, -3.2),
            ]) {
              Iso3D.fillCircle(mc, shard, 2.2, const Color(0xFF451A03));
            }
          },
        );
      }
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `prj_std_gaia` — Espinho Bio-Elétrico Neuro-Ácido (`prj_std_gaia_espinho.png`):
      // Faceted crystalline emerald barbed dart with fossil-ivory bone base!
      final dir = dist > 0.5 ? (delta / dist) : const Offset(1.0, 0.0);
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
      final boneTail = dist > 14.0 ? cPt - dir * 13.5 : sPt;
      final crystalBase = cPt - dir * math.min(dist * 0.72, 9.8);
      // Fossil-ivory bone base (`prj_std_gaia_espinho.png`)
      Iso3D.drawLineRound(
        canvas,
        boneTail,
        crystalBase,
        const Color(0xFFD6CEBA),
        2.6,
      );
      // Lateral emerald crystal barbs
      for (final side in const <double>[-2.4, 2.4]) {
        final barbBase = crystalBase + dir * 2.2;
        final barbTip = crystalBase - dir * 1.4 + perp * side;
        Iso3D.drawLineRound(
          canvas,
          barbBase,
          barbTip,
          const Color(0xFF10B981),
          1.6,
        );
      }
      // Faceted emerald-mint crystalline spearhead
      Iso3D.drawLineRound(
        canvas,
        crystalBase,
        cPt,
        const Color(0xFF10B981),
        3.8,
      );
      Iso3D.drawLineRound(
        canvas,
        crystalBase + dir * 1.6,
        cPt,
        const Color(0xFF6EE7B7),
        1.8,
      );
      Iso3D.fillCircle(canvas, cPt, 1.3, const Color(0xFFECFDF5));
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

  static Color _factionVeinGlow(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => const Color(0xFFFACC15),
      FactionId.axiomMachine => const Color(0xFF00E5FF),
      FactionId.chromeCyborg => const Color(0xFFFF3D71),
      FactionId.astralAlien => const Color(0xFFA855F7),
      FactionId.gaiaMonster => const Color(0xFF10B981),
      FactionId.phageVirus => const Color(0xFFEC4899),
      FactionId.neutral => const Color(0xFF00E5FF),
    };
  }

  /// Renders all visible persistent ground craters, vitrified *TerraVein* scars,
  /// hydro-impact ripples, and collapsed environmental ruins from [buffer] in `O(1)`
  /// (`<= capacity` slots) with viewport frustum culling and `Iso3D` `ui.Picture` caching.
  static void renderGroundCraterBuffer3D(
    Canvas canvas, {
    required GroundCraterRingBuffer buffer,
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    required double visualTime,
    WindFieldDP? windField,
    SimulationWorld? fogWorld,
    int viewerTeam = 0,
    bool revealAllFog = true,
  }) {
    if (buffer.count == 0 || cellSize <= 0.5) return;
    final cap = buffer.capacity;
    final oldestSlot = buffer.count < cap ? 0 : buffer.head;
    final total = buffer.count;

    for (var step = 0; step < total; step++) {
      final slot = (oldestSlot + step) % cap;
      if (buffer.active[slot] == 0) continue;

      final wx = buffer.worldX[slot];
      final wy = buffer.worldY[slot];
      final rCells = buffer.radiusCells[slot];
      final px = wx * cellSize;
      final py = wy * cellSize;
      final cullPad = rCells * cellSize + 24.0;
      if (px + cullPad < cullLeft ||
          px - cullPad > cullRight ||
          py + cullPad < cullTop ||
          py - cullPad > cullBottom) {
        continue;
      }
      if (!revealAllFog && fogWorld != null) {
        if (fogWorld.cellFogState(viewerTeam, wx.floor(), wy.floor()) ==
            SimulationWorld.fogUnexplored) {
          continue;
        }
      }

      final kind = GroundScarKind.values[buffer.kindIndex[slot]];
      final faction = FactionId.values[buffer.factionIndex[slot]];
      final heat = buffer.heatLevel[slot];
      final variant = buffer.variantIndex[slot];
      final surface = CraterBiomeSurface.values[buffer.surfaceBiomeIndex[slot]];
      final windQ =
          windField != null ? windField.quantizedGustStateAtWorld(wx, wy) : 1;

      renderSingleGroundScar3D(
        canvas,
        kind: kind,
        cx: px,
        cy: py,
        radiusCells: rCells,
        cellSize: cellSize,
        faction: faction,
        surfaceBiome: surface,
        heatLevel: heat,
        variant: variant,
        windQ: windQ,
        visualTime: visualTime,
      );
    }
  }

  /// Renders a single persistent 3D ground scar or environmental ruin at `(cx, cy)`
  /// using canonical `28.0` `ui.Picture` display-list caching (`specCode: 960..967`).
  static void renderSingleGroundScar3D(
    Canvas canvas, {
    required GroundScarKind kind,
    required double cx,
    required double cy,
    required double radiusCells,
    required double cellSize,
    FactionId faction = FactionId.neutral,
    CraterBiomeSurface surfaceBiome = CraterBiomeSurface.grass,
    double heatLevel = 0.85,
    int variant = 0,
    int windQ = 1,
    double visualTime = 0.0,
  }) {
    if (radiusCells <= 0.05 || cellSize <= 0.5) return;
    const refCell = 28.0;
    final canonicalRPx = (radiusCells * refCell).round().clamp(8, 160);
    final scale = (radiusCells * cellSize) / canonicalRPx;
    final heatQ = (heatLevel.clamp(0.0, 1.0) * 3.0).round().clamp(0, 3);
    final animQ =
        (kind == GroundScarKind.waterImpactRipple)
            ? (((visualTime * 5.0 + variant * 3.0).floor()) & 7)
            : 0;

    final packedKey = Iso3D.packModelKey(
      specCode: 960 + kind.index,
      radiusPx: canonicalRPx,
      yawQ: (windQ & 3) | ((surfaceBiome.index & 3) << 2),
      animQ: animQ,
      dmgQ: heatQ,
      slotPhase: variant & 3,
      paletteCode: faction.index + 1,
    );
    if (Iso3D.drawCachedScaledHit3D(canvas, packedKey, cx, cy, scale, scale)) {
      return;
    }

    final cycleRad = (animQ / 8.0) * (2.0 * math.pi);
    Iso3D.recordAndDrawScaledModel3D(
      canvas,
      cx: cx,
      cy: cy,
      sx: scale,
      sy: scale,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) => _recordGroundScarAtOrigin(
        mc,
        kind: kind,
        r: canonicalRPx.toDouble(),
        faction: faction,
        surfaceBiome: surfaceBiome,
        heatQ: heatQ,
        variant: variant & 3,
        windDx: WindFieldDP.windOffsetPxForState(windQ),
        cycleRad: cycleRad,
      ),
    );
  }

  static void _recordGroundScarAtOrigin(
    Canvas canvas, {
    required GroundScarKind kind,
    required double r,
    required FactionId faction,
    required CraterBiomeSurface surfaceBiome,
    required int heatQ,
    required int variant,
    required double windDx,
    required double cycleRad,
  }) {
    final rotBase = variant * 0.785398;
    final heatFrac = heatQ / 3.0;
    final veinGlow = _factionVeinGlow(faction);
    final pulse = 0.72 + 0.28 * math.sin(cycleRad);

    switch (kind) {
      case GroundScarKind.waterImpactRipple:
        // Hydro-impact concentric turquoise refraction rings & white foam crest (`obs_crystal_water`)
        final fade = (0.28 + heatFrac * 0.72).clamp(0.0, 1.0);
        final expand = 1.0 + (1.0 - heatFrac) * 0.36;
        for (var ring = 0; ring < 3; ring++) {
          final rr = r * (0.48 + ring * 0.34) * expand;
          final col = ring == 0
              ? Iso3D.withAlpha(Colors.white, 0.78 * fade)
              : Iso3D.withAlpha(
                  ring == 1 ? const Color(0xFF67E8F9) : const Color(0xFF0284C7),
                  (0.66 - ring * 0.16) * fade,
                );
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset.zero,
              width: rr * 2.0,
              height: rr * 2.0 * Iso3D.tiltY,
            ),
            col,
            (2.4 - ring * 0.55).clamp(0.9, 2.6),
          );
        }
        // Foam spray droplets
        for (var d = 0; d < 6; d++) {
          final a = rotBase + d * (math.pi / 3.0) + cycleRad * 0.15;
          final dist = r * (0.42 + (d & 1) * 0.28) * expand;
          final dx = math.cos(a) * dist + windDx * 0.35;
          final dy = math.sin(a) * dist * Iso3D.tiltY - 2.0 * fade;
          Iso3D.fillCircle(
            canvas,
            Offset(dx, dy),
            1.6 * fade + 0.4,
            Iso3D.withAlpha(const Color(0xFFE0F2FE), 0.82 * fade),
          );
        }
        return;

      case GroundScarKind.ballisticCrater:
      case GroundScarKind.quantumVeinCrater:
        // Realistic 2.5D PBR Terrain-Aware Crater (`grass`, `dirt`, `stone`):
        // Zero flat black ovals, zero white central dot, zero neon spokes!
        final isStone = surfaceBiome == CraterBiomeSurface.stone;
        final isGrass = surfaceBiome == CraterBiomeSurface.grass;
        final isHeavy = kind == GroundScarKind.quantumVeinCrater;
        final outerScale = isHeavy ? 1.12 : 1.0;
        final cr = r * outerScale;

        // 1. Soft organic ejecta transition into surrounding biome
        final outerDust = isStone
            ? const Color(0x52334155)
            : (isGrass ? const Color(0x582E3A1C) : const Color(0x56593C21));
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(0.5, 0.8),
            width: cr * 2.18,
            height: cr * 2.18 * Iso3D.tiltY,
          ),
          outerDust,
        );

        // 2. Irregular organic raised earthen / fractured-stone crater rim (subtle 3D relief!)
        final rimLit = isStone
            ? const Color(0xFF7B8794)
            : (isGrass ? const Color(0xFF7C5A38) : const Color(0xFF9A6F45));
        final rimMid = isStone
            ? const Color(0xFF4B5563)
            : (isGrass ? const Color(0xFF5A3F26) : const Color(0xFF704D2B));
        final rimShadow = isStone
            ? const Color(0xFF2B323C)
            : (isGrass ? const Color(0xFF3A2716) : const Color(0xFF47301A));

        Iso3D.scratchPath.reset();
        const segs = 14;
        for (var i = 0; i < segs; i++) {
          final a = rotBase + i * (2.0 * math.pi / segs);
          final wobble = 0.88 + 0.14 * math.sin(a * 3.0 + variant * 1.7) + 0.06 * math.cos(a * 5.0);
          final px = math.cos(a) * cr * 0.96 * wobble;
          final py = math.sin(a) * cr * 0.96 * wobble * Iso3D.tiltY;
          if (i == 0) {
            Iso3D.scratchPath.moveTo(px, py);
          } else {
            Iso3D.scratchPath.lineTo(px, py);
          }
        }
        Iso3D.scratchPath.close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(rimMid, 0.92));

        // Torn grass turf tufts hugging the outer soil lip when impacted on grass
        if (isGrass) {
          for (var g = 0; g < 8; g++) {
            final a = rotBase + g * (2.0 * math.pi / 8.0) + 0.25;
            final gx = math.cos(a) * cr * 0.95;
            final gy = math.sin(a) * cr * 0.95 * Iso3D.tiltY;
            Iso3D.fillOval(
              canvas,
              Rect.fromCenter(center: Offset(gx, gy), width: cr * 0.34, height: cr * 0.22),
              const Color(0x88365314),
            );
          }
        }

        // Raised outer lip lighting (zenith-NW lit outer slope, subtle SE drop shadow)
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: const Offset(-0.4, -0.4),
            width: cr * 1.82,
            height: cr * 1.82 * Iso3D.tiltY,
          ),
          math.pi * 0.90,
          math.pi * 0.88,
          Iso3D.withAlpha(rimLit, 0.72),
          (cr * 0.10).clamp(1.2, 2.8),
        );
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: const Offset(0.6, 0.8),
            width: cr * 1.86,
            height: cr * 1.86 * Iso3D.tiltY,
          ),
          -math.pi * 0.10,
          math.pi * 0.88,
          Iso3D.withAlpha(rimShadow, 0.74),
          (cr * 0.10).clamp(1.2, 2.8),
        );

        // 3. Concave inner earthen (or fractured stone-and-earth) depression with inverted Lambert shading
        final pitFloor = isStone
            ? const Color(0xFF332D28) // Stone + exposed sub-soil earth
            : (isGrass ? const Color(0xFF3B2818) : const Color(0xFF47301C));
        final pitDeep = isStone
            ? const Color(0xFF231F1D)
            : const Color(0xFF2A1C10);
        final pitLitWall = isStone
            ? const Color(0xFF64748B)
            : (isGrass ? const Color(0xFF6B4C30) : const Color(0xFF825B38));

        final pitRect = Rect.fromCenter(
          center: const Offset(0.0, 1.0),
          width: cr * 1.36,
          height: cr * 1.36 * Iso3D.tiltY,
        );
        Iso3D.fillOval(canvas, pitRect, Iso3D.withAlpha(pitFloor, 0.94));
        // Deeper off-center concave shadow pocket (NW wall shaded)
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(-cr * 0.10, -cr * 0.04 + 1.0),
            width: cr * 0.96,
            height: cr * 0.94 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(pitDeep, 0.72),
        );
        // Sunlit SE concave inner slope
        Iso3D.strokeArc(
          canvas,
          pitRect.deflate(1.6),
          -math.pi * 0.12,
          math.pi * 0.84,
          Iso3D.withAlpha(pitLitWall, 0.76),
          (cr * 0.11).clamp(1.2, 2.6),
        );

        // 4. Discreet natural branching cracks & subtle soil/stone pebbles
        final crackCol = isStone
            ? const Color(0xAA171B22)
            : const Color(0x9A1F140B);
        final crackCount = isStone ? 6 : 5;
        for (var k = 0; k < crackCount; k++) {
          final a = rotBase + k * (2.0 * math.pi / crackCount) + (k.isEven ? 0.18 : -0.14);
          final p0 = Offset(
            math.cos(a) * cr * 0.22,
            math.sin(a) * cr * 0.22 * Iso3D.tiltY + 0.8,
          );
          final pMid = Offset(
            math.cos(a + 0.14) * cr * 0.64,
            math.sin(a + 0.14) * cr * 0.64 * Iso3D.tiltY + 0.4,
          );
          final pTip = Offset(
            math.cos(a - 0.05) * cr * (1.02 + (k % 2) * 0.14),
            math.sin(a - 0.05) * cr * (1.02 + (k % 2) * 0.14) * Iso3D.tiltY,
          );
          Iso3D.drawLineRound(canvas, p0, pMid, crackCol, 1.15);
          Iso3D.drawLineRound(canvas, pMid, pTip, Iso3D.withAlpha(crackCol, 0.62), 0.85);
          // Micro-branch crack for organic realism
          if (k % 2 == 0) {
            final pBranch = Offset(
              pMid.dx + math.cos(a + 0.72) * cr * 0.24,
              pMid.dy + math.sin(a + 0.72) * cr * 0.24 * Iso3D.tiltY,
            );
            Iso3D.drawLineRound(canvas, pMid, pBranch, Iso3D.withAlpha(crackCol, 0.50), 0.72);
          }
        }

        // Small realistic clods / chipped stone fragments around the rim
        for (var p = 0; p < (isStone ? 7 : 5); p++) {
          final a = rotBase + p * 0.93 + 0.4;
          final dist = cr * (0.72 + (p % 3) * 0.16);
          final px = math.cos(a) * dist;
          final py = math.sin(a) * dist * Iso3D.tiltY;
          final sz = (cr * (isStone ? 0.10 : 0.075)).clamp(1.1, 3.8);
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: Offset(px, py), width: sz * 1.4, height: sz * 0.9),
            p.isEven ? rimLit : rimShadow,
          );
        }

        // Very subtle warm scorch ember glow only immediately after heavy blast (fades out completely!)
        if (heatQ >= 2) {
          final emberAlpha = (0.16 * heatFrac * pulse).clamp(0.0, 0.22);
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: const Offset(0.0, 1.0),
              width: cr * 0.56,
              height: cr * 0.56 * Iso3D.tiltY,
            ),
            Iso3D.withAlpha(
              isHeavy ? Color.lerp(const Color(0xFFEA580C), veinGlow, 0.25)! : const Color(0xFFD97706),
              emberAlpha,
            ),
          );
        }

      case GroundScarKind.treeStumpRuin:
        // Charred bio-mineral stump with severed glowing emerald/cyan xylem roots (`obs_techno_tree`)
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: 0,
          cy: 0,
          width: r * 1.9,
          depth: r * 1.7,
          alpha: 0.34,
        );
        for (var rt = 0; rt < 5; rt++) {
          final a = rotBase + rt * (2.0 * math.pi / 5.0);
          final p0 = Offset(math.cos(a) * r * 0.32, math.sin(a) * r * 0.32 * Iso3D.tiltY);
          final p1 = Offset(math.cos(a) * r * 0.96, math.sin(a) * r * 0.96 * Iso3D.tiltY);
          Iso3D.drawLineRound(canvas, p0, p1, const Color(0xFF292524), 3.0);
          Iso3D.drawLineRound(
            canvas,
            p0,
            p1,
            Iso3D.withAlpha(
              rt.isEven ? const Color(0xFF10B981) : const Color(0xFF00E5FF),
              0.30 + 0.42 * heatFrac,
            ),
            1.1,
          );
        }
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: 0,
          cy: 1.0,
          radiusBottom: r * 0.44,
          radiusTop: r * 0.34,
          zBottom: 0,
          zTop: r * 0.32,
          waistScale: 0.90,
          bodyColor: const Color(0xFF292524),
          bandColor: const Color(0xFF065F46),
          innerCoreColor: heatQ > 0 ? const Color(0xFF34D399) : const Color(0xFF1E293B),
        );

      case GroundScarKind.domeRubbleRuin:
        // Fractured octagonal pearl-titanium foundation ring & shattered geodesic ribs (`obs_habitat_dome_3021`)
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 2.25,
            height: r * 2.25 * Iso3D.tiltY,
          ),
          const Color(0x72090D16),
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: 0,
          cy: 0,
          sides: 8,
          radiusBottom: r * 1.06,
          radiusTop: r * 0.94,
          zBottom: 0,
          zTop: r * 0.14,
          yaw: 0.39,
          wallColor: const Color(0xFF1E293B),
          roofColor: const Color(0xFF0F172A),
          rimColor: const Color(0xFF475569),
        );
        // Broken geodesic ribs curving partway up and snapped open
        for (var rb = 0; rb < 5; rb++) {
          final a = rotBase + rb * (2.0 * math.pi / 5.0);
          final bx = math.cos(a) * r * 0.84;
          final by = math.sin(a) * r * 0.84 * Iso3D.tiltY - r * 0.14 * Iso3D.zScale;
          final tx = math.cos(a) * r * 0.46;
          final ty = by - r * (0.22 + (rb & 1) * 0.10) * Iso3D.zScale;
          Iso3D.drawLineRound(canvas, Offset(bx, by), Offset(tx, ty), const Color(0xFF94A3B8), 2.0);
        }
        // Scattered pearl-glass & flickering amber shards
        for (var s = 0; s < 4; s++) {
          final sa = rotBase + s * 1.57 + 0.4;
          final sp = Offset(math.cos(sa) * r * 0.52, math.sin(sa) * r * 0.52 * Iso3D.tiltY);
          Iso3D.fillCircle(
            canvas,
            sp,
            1.7,
            s.isEven ? const Color(0xFFCBD5E1) : Iso3D.withAlpha(const Color(0xFFFACC15), 0.35 + 0.5 * heatFrac),
          );
        }

      case GroundScarKind.archPylonRuin:
        // Twin snapped sloped quantum pylon bases & fallen crystal shards (`obs_tech_arch_3021`)
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 2.2,
            height: r * 1.8 * Iso3D.tiltY,
          ),
          const Color(0x6E070B14),
        );
        for (final side in const <double>[-0.58, 0.58]) {
          Iso3D.drawBox3D(
            canvas,
            cx: 0,
            cy: 0,
            yaw: 0.32,
            bx: side * r,
            by: 0,
            zBottom: 0,
            zTop: r * (side < 0 ? 0.34 : 0.26),
            halfLenX: r * 0.24,
            halfWidY: r * 0.26,
            topTaper: 0.84,
            baseColor: const Color(0xFF1E293B),
            topColor: const Color(0xFF475569),
            rimColor: const Color(0xFF38BDF8),
          );
        }
        // Fallen fractured quantum crystal shards at center
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: r * 0.08,
          cy: r * 0.10,
          zCenter: r * 0.12,
          radius: r * 0.18,
          halfHeight: r * 0.14,
          spinAngle: rotBase,
          primary: const Color(0xFF00E5FF),
          accent: const Color(0xFFFACC15),
        );

      case GroundScarKind.crystalSocketDischarge:
        // Scorched ring & crackling residual arcs around an intact `res_terravein_node` after `str_crystal_*` explodes!
        final ringR = r * 1.18;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: ringR * 2.0,
            height: ringR * 2.0 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(veinGlow, 0.34 + 0.48 * heatFrac * pulse),
          2.0,
        );
        for (var k = 0; k < 4; k++) {
          final a = rotBase + k * (math.pi * 0.5) + cycleRad * 0.25;
          final p0 = Offset(math.cos(a) * r * 0.62, math.sin(a) * r * 0.62 * Iso3D.tiltY);
          final p1 = Offset(math.cos(a + 0.22) * r * 1.24, math.sin(a + 0.22) * r * 1.24 * Iso3D.tiltY);
          Iso3D.drawLineRound(canvas, p0, p1, const Color(0xAA0F172A), 2.8);
          if (heatQ > 0) {
            Iso3D.drawLineRound(
              canvas,
              p0,
              p1,
              Iso3D.withAlpha(veinGlow, 0.45 + 0.45 * heatFrac),
              1.3,
            );
          }
        }

      case GroundScarKind.structureFoundationRuin:
        // Scorched octagonal foundation slab + twisted skeletal girders (`bas_*`, `rea_*`, `wep_*`)
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 2.38,
            height: r * 2.38 * Iso3D.tiltY,
          ),
          const Color(0x7A050811),
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: 0,
          cy: 0,
          sides: 8,
          radiusBottom: r * 1.04,
          radiusTop: r * 0.92,
          zBottom: 0,
          zTop: r * 0.14,
          yaw: 0.39,
          wallColor: const Color(0xFF18181B),
          roofColor: const Color(0xFF090D16),
          rimColor: Iso3D.withAlpha(veinGlow, 0.38 + 0.32 * heatFrac),
        );
        if (heatQ > 0) {
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: Offset(0, -r * 0.14 * Iso3D.zScale),
              width: r * 0.88,
              height: r * 0.88 * Iso3D.tiltY,
            ),
            Iso3D.withAlpha(veinGlow, 0.28 + 0.38 * heatFrac * pulse),
          );
        }
        for (var g = 0; g < 4; g++) {
          final ga = rotBase + g * 1.57;
          final g0 = Offset(
            math.cos(ga) * r * 0.72,
            math.sin(ga) * r * 0.72 * Iso3D.tiltY - r * 0.14 * Iso3D.zScale,
          );
          final g1 = Offset(
            math.cos(ga + 0.3) * r * 0.35,
            g0.dy - r * (0.28 + (g & 1) * 0.12) * Iso3D.zScale,
          );
          Iso3D.drawLineRound(canvas, g0, g1, const Color(0xFF475569), 2.4);
        }
    }

    // Wind-curved residual smoke plume when scar is still thermally hot (`heatQ >= 2`)
    if (heatQ >= 2) {
      for (var sm = 0; sm < 2; sm++) {
        final phase = ((cycleRad / (2.0 * math.pi)) + sm * 0.5) % 1.0;
        final sx = windDx * (0.55 + phase * 1.45) + (sm == 0 ? -1.5 : 1.8);
        final sy = -(4.0 + phase * r * 0.85) * Iso3D.zScale;
        final alpha = ((1.0 - phase) * 0.38 * heatFrac * 255.0).round().clamp(0, 255);
        Iso3D.fillCircle(
          canvas,
          Offset(sx, sy),
          2.5 + phase * 4.6,
          Color.fromARGB(alpha, 24, 30, 38),
        );
      }
    }
  }
}
