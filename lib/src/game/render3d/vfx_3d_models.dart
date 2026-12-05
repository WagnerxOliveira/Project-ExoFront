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
class Vfx3DModels {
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
    final cx = vfx.worldCell.dx * cellSize;
    final cy = vfx.worldCell.dy * cellSize;
    final progress = (1.0 - vfx.ttl / vfx.totalTtl).clamp(0.0, 1.0);
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final maxR = vfx.maxRadiusCells * cellSize;

    switch (vfx.kind) {
      case VolumetricVfxKind.empSparkRing:
        // Expanding concentric rings of discrete white-cyan electric spark bursts (`images (1).jpg`)!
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

            // Outer cyan spark halo
            canvas.drawCircle(
              Offset(sx, sy),
              5.4 * fade,
              Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.42 * fade),
            );
            // Jagged white-cyan electric cross-spark
            final sparkPaint = Paint()
              ..color = Colors.white.withValues(alpha: 0.92 * fade)
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(
              Offset(sx - 3.5, sy + jitter * 0.5),
              Offset(sx + 3.5, sy - jitter * 0.5),
              sparkPaint,
            );
            canvas.drawLine(
              Offset(sx + jitter * 0.4, sy - 3.8),
              Offset(sx - jitter * 0.4, sy + 3.8),
              sparkPaint,
            );
          }
        }

      case VolumetricVfxKind.photonicShieldDome:
        // 3D Translucent Photonic Dome + Orbital Solar Pillar (`7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`)
        final domeR = maxR * (0.45 + 0.55 * math.sin(progress * math.pi * 0.65));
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
        canvas.drawLine(
          Offset(cx, cy - 160),
          Offset(cx, cy),
          Paint()
            ..color = vfx.accent.withValues(alpha: 0.50 * fade)
            ..strokeWidth = beamW
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          Offset(cx, cy - 160),
          Offset(cx, cy),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.78 * fade)
            ..strokeWidth = beamW * 0.38
            ..strokeCap = StrokeCap.round,
        );

      case VolumetricVfxKind.bioPandemicCloud:
        // Billowing volumetric emerald-green & magenta toxic/nanoviral cloud (`outlive-25-4`)!
        final cloudAlpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
        const puffCount = 16;
        for (var k = 0; k < puffCount; k++) {
          final angle = k * 2.39996 + progress * 0.9; // Golden-angle spiral distribution!
          final dist = maxR * 0.78 * math.sqrt((k + 0.5) / puffCount);
          final px = cx + math.cos(angle) * dist;
          final py = cy +
              math.sin(angle) * dist * Iso3D.tiltY -
              (6.0 + progress * 18.0 + (k % 3) * 4.0) * Iso3D.zScale;
          final puffR = cellSize * (0.85 + (k % 4) * 0.26) * (0.75 + 0.35 * progress);
          final col = k % 3 == 0
              ? vfx.primary
              : const Color(0xFF4ADE80); // Vivid Outlive-25 radioactive emerald!

          final rect = Rect.fromCircle(center: Offset(px, py), radius: puffR);
          final grad = RadialGradient(
            colors: <Color>[
              col.withValues(alpha: 0.42 * cloudAlpha),
              const Color(0xFF22C55E).withValues(alpha: 0.20 * cloudAlpha),
              const Color(0x0010B981),
            ],
          ).createShader(rect);
          canvas.drawCircle(Offset(px, py), puffR, Paint()..shader = grad);
        }

      case VolumetricVfxKind.quasarBeamStorm:
        // Twin Orbital Quasar Beams + Astral Warp Ring (`outlive2.jpg`)
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: maxR * 1.6 * progress,
            height: maxR * 1.6 * progress * Iso3D.tiltY,
          ),
          Paint()
            ..color = vfx.accent.withValues(alpha: 0.75 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        for (var b = 0; b < 5; b++) {
          final a = b * (2 * math.pi / 5) + progress * 1.4;
          final bx = cx + math.cos(a) * maxR * 0.48;
          final by = cy + math.sin(a) * maxR * 0.48 * Iso3D.tiltY;
          canvas.drawLine(
            Offset(bx - 16, by - 130),
            Offset(bx, by),
            Paint()
              ..color = vfx.primary.withValues(alpha: 0.65 * fade)
              ..strokeWidth = 5.5
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(bx - 16, by - 130),
            Offset(bx, by),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.85 * fade)
              ..strokeWidth = 2.0,
          );
          canvas.drawCircle(
            Offset(bx, by),
            6.5 * fade,
            Paint()..color = const Color(0xFFFACC15).withValues(alpha: fade),
          );
        }

      case VolumetricVfxKind.mushroomExplosion:
        // Multi-stage Nuclear / Thermo-Kinetic Mushroom Cloud (`gameon_nota-outlive25`)!
        final shockR = maxR * (0.28 + 0.72 * progress);
        // 1. Ground shockwave ring (emerald/amber blast wave)
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: shockR * 1.9,
            height: shockR * 1.9 * Iso3D.tiltY,
          ),
          Paint()
            ..color = const Color(0xFFFB923C).withValues(alpha: 0.70 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.0 * fade + 1.2,
        );
        // 2. Rising fiery mushroom stem
        final liftZ = (10.0 + progress * 38.0) * Iso3D.zScale;
        final stemW = (10.0 + maxR * 0.14) * fade;
        canvas.drawLine(
          Offset(cx, cy),
          Offset(cx, cy - liftZ),
          Paint()
            ..color = const Color(0xFFEA580C).withValues(alpha: 0.82 * fade)
            ..strokeWidth = stemW
            ..strokeCap = StrokeCap.round,
        );
        // 3. Billowing multi-sphere mushroom cap
        final capY = cy - liftZ;
        final capR = (14.0 + maxR * 0.34) * (0.55 + 0.45 * progress);
        for (final off in const <(double, double, double)>[
          (-0.55, 0.12, 0.72),
          (0.55, 0.12, 0.72),
          (0.0, -0.22, 0.95),
        ]) {
          final px = cx + off.$1 * capR;
          final py = capY + off.$2 * capR;
          final pr = capR * off.$3;
          final grad = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            colors: <Color>[
              const Color(0xFFFEF08A).withValues(alpha: 0.92 * fade),
              const Color(0xFFF97316).withValues(alpha: 0.78 * fade),
              const Color(0xFF7C2D12).withValues(alpha: 0.35 * fade),
            ],
          ).createShader(Rect.fromCircle(center: Offset(px, py), radius: pr));
          canvas.drawCircle(Offset(px, py), pr, Paint()..shader = grad);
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
    final zLift = const Offset(0, -10.0);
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
      for (final side in const <double>[-3.2, 3.2]) {
        final off = perp * side;
        canvas.drawLine(
          sPt + off,
          cPt + off,
          Paint()
            ..color = beamColor.withValues(alpha: isUltimate ? 0.85 : 0.68)
            ..strokeWidth = isUltimate ? 3.4 : 2.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          sPt + off,
          cPt + off,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..strokeWidth = 1.0,
        );
      }
      // Fiery twin-beam ignition point on target
      canvas.drawCircle(
        cPt,
        isUltimate ? 7.5 : 5.2,
        Paint()..color = const Color(0xFFFB923C).withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        cPt,
        isUltimate ? 3.8 : 2.5,
        Paint()..color = const Color(0xFFFEF08A),
      );
      return;
    }

    if (isSplash) {
      // 3D Missile / Bio-Shell with white/emerald smoke trail (`gameon_nota-outlive25`)!
      for (var k = 1; k <= 4; k++) {
        final trailPt = Offset.lerp(cPt, sPt, k * 0.16)!;
        canvas.drawCircle(
          trailPt,
          (4.2 - k * 0.65).clamp(1.2, 4.5),
          Paint()
            ..color = (faction == FactionId.phageVirus ||
                        faction == FactionId.gaiaMonster
                    ? const Color(0xFF4ADE80)
                    : const Color(0xFFE2E8F0))
                .withValues(alpha: 0.48 - k * 0.08),
        );
      }
      canvas.drawCircle(cPt, 4.8, Paint()..color = primary);
      canvas.drawCircle(cPt, 2.4, Paint()..color = Colors.white);
      return;
    }

    // Crisp directed plasma bolt with tail streak
    final tail = dist > 10.0 ? cPt - (delta / dist) * 9.0 : sPt;
    canvas.drawLine(
      tail,
      cPt,
      Paint()
        ..color = primary.withValues(alpha: 0.88)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(cPt, 2.2, Paint()..color = Colors.white);
  }
}
