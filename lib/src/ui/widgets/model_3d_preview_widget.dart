import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../game/render3d/render3d.dart';

/// Renders an interactive / turntable 3D isometric preview of any [GameObjectSpec]
/// (inspired by the pre-rendered 3D console portraits of `"Chaos"`, `"Gatherer"`,
/// and `"Information Center"` in `REFERENCIAS/`).
///
/// When [phaseListenable] is provided, the 3D model rotates at 60–144 FPS directly inside
/// the [CustomPainter] (`super(repaint: phaseListenable)`) with zero widget rebuilds.
class Model3DPreviewWidget extends StatelessWidget {
  final GameObjectSpec spec;
  final double size;
  final double phase;
  final ValueListenable<double>? phaseListenable;
  final bool heroMounted;
  final bool heroHasUltimate;
  final double hpRatio;
  final double shieldRatio;

  const Model3DPreviewWidget({
    super.key,
    required this.spec,
    this.size = 64.0,
    this.phase = 0.65,
    this.phaseListenable,
    this.heroMounted = false,
    this.heroHasUltimate = false,
    this.hpRatio = 1.0,
    this.shieldRatio = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.95,
          colors: <Color>[
            Color.lerp(const Color(0xFF132D3E), primary, 0.16)!,
            const Color(0xFF060E18),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: primary.withValues(alpha: 0.52),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _Model3DPreviewPainter(
            spec: spec,
            phase: phase,
            phaseListenable: phaseListenable,
            heroMounted: heroMounted,
            heroHasUltimate: heroHasUltimate,
            hpRatio: hpRatio,
            shieldRatio: shieldRatio,
          ),
        ),
      ),
    );
  }
}

class _Model3DPreviewPainter extends CustomPainter {
  final GameObjectSpec spec;
  final double phase;
  final ValueListenable<double>? phaseListenable;
  final bool heroMounted;
  final bool heroHasUltimate;
  final double hpRatio;
  final double shieldRatio;

  _Model3DPreviewPainter({
    required this.spec,
    required this.phase,
    this.phaseListenable,
    required this.heroMounted,
    required this.heroHasUltimate,
    required this.hpRatio,
    required this.shieldRatio,
  }) : super(repaint: phaseListenable);

  @override
  void paint(Canvas canvas, Size size) {
    final effectivePhase = phaseListenable?.value ?? phase;
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    final accent = AppConfig.factionAccentColor(spec.faction);
    final cx = size.width * 0.5;
    final isAir = spec.isFlying ||
        (spec.isCommander &&
            heroMounted &&
            (spec.faction == FactionId.solarHuman ||
                spec.faction == FactionId.axiomMachine ||
                spec.faction == FactionId.astralAlien ||
                spec.faction == FactionId.phageVirus));
    final levitatesLow = spec.isUltimateWeapon ||
        (spec.isMonster &&
            (spec.faction == FactionId.solarHuman ||
                spec.faction == FactionId.astralAlien));
    final cy = isAir
        ? (spec.isCommander ? size.height * 0.82 : size.height * 0.80)
        : (levitatesLow
            ? size.height * 0.74
            : (spec.isCommander ? size.height * 0.70 : size.height * 0.65));

    // Subtle holographic turntable platform ring
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.74),
        width: size.width * 0.74,
        height: size.width * 0.74 * Iso3D.tiltY * 0.68,
      ),
      Iso3D.withAlpha(primary, 0.30),
      1.2,
    );

    if (spec.category == ObjectCategory.projectile) {
      Vfx3DModels.renderProjectile3D(
        canvas,
        faction: spec.faction,
        isUltimate: spec.id.startsWith('prj_ult_'),
        isSplash: spec.id.startsWith('prj_ult_'),
        startPx: Offset(size.width * 0.16, size.height * 0.72),
        currentPx: Offset(size.width * 0.78, size.height * 0.36),
        primary: primary,
        accent: accent,
      );
      return;
    }

    if (spec.isObstacle || spec.isResource) {
      Structures3DModels.renderNeutralObject3D(
        canvas,
        specId: spec.id,
        cx: cx,
        cy: cy,
        radius: size.width * 0.26,
        visualTime: effectivePhase,
      );
      return;
    }

    final yaw = math.pi * 0.22 + math.sin(effectivePhase * 0.9) * 0.42;

    if (spec.isStructure) {
      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: size.height * 0.72,
        radius: size.width * (spec.isMainBase ? 0.25 : 0.23),
        turretYaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: effectivePhase,
        hpRatio: hpRatio,
      );
      return;
    }

    final unitScale = (isAir && spec.isCommander)
        ? 0.195
        : (spec.isMachine ? 0.225 : 0.215);
    Units3DModels.renderUnitOrWeapon3D(
      canvas,
      spec: spec,
      faction: spec.faction,
      cx: cx,
      cy: cy,
      radius: size.width * unitScale,
      yaw: yaw,
      primary: primary,
      accent: accent,
      visualTime: effectivePhase,
      isMoving: true,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
      abilityReady: true,
      hpRatio: hpRatio,
      shieldRatio: shieldRatio,
    );
  }

  @override
  bool shouldRepaint(covariant _Model3DPreviewPainter oldDelegate) {
    return oldDelegate.spec.id != spec.id ||
        oldDelegate.phaseListenable != phaseListenable ||
        (oldDelegate.phase - phase).abs() > 0.02 ||
        oldDelegate.heroMounted != heroMounted ||
        oldDelegate.heroHasUltimate != heroHasUltimate ||
        (oldDelegate.hpRatio - hpRatio).abs() > 0.02 ||
        (oldDelegate.shieldRatio - shieldRatio).abs() > 0.02;
  }
}
