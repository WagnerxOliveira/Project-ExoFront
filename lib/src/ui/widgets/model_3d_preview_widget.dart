import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../game/render3d/render3d.dart';

/// Renders an interactive / turntable 3D isometric preview of any [GameObjectSpec]
/// (inspired by the pre-rendered 3D console portraits of `"Chaos"`, `"Gatherer"`,
/// and `"Information Center"` in `REFERENCIAS/`).
class Model3DPreviewWidget extends StatelessWidget {
  final GameObjectSpec spec;
  final double size;
  final double phase;
  final bool heroMounted;
  final bool heroHasUltimate;
  final double hpRatio;
  final double shieldRatio;

  const Model3DPreviewWidget({
    super.key,
    required this.spec,
    this.size = 64.0,
    this.phase = 0.65,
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
        gradient: const RadialGradient(
          center: Alignment(0, -0.2),
          radius: 0.95,
          colors: <Color>[
            Color(0xFF132D3E),
            Color(0xFF060E18),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: primary.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        size: Size.square(size),
        painter: _Model3DPreviewPainter(
          spec: spec,
          phase: phase,
          heroMounted: heroMounted,
          heroHasUltimate: heroHasUltimate,
          hpRatio: hpRatio,
          shieldRatio: shieldRatio,
        ),
      ),
    );
  }
}

class _Model3DPreviewPainter extends CustomPainter {
  final GameObjectSpec spec;
  final double phase;
  final bool heroMounted;
  final bool heroHasUltimate;
  final double hpRatio;
  final double shieldRatio;

  const _Model3DPreviewPainter({
    required this.spec,
    required this.phase,
    required this.heroMounted,
    required this.heroHasUltimate,
    required this.hpRatio,
    required this.shieldRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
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
    final cy = isAir ? size.height * 0.80 : size.height * 0.64;

    // Subtle holographic turntable platform ring
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.74),
        width: size.width * 0.74,
        height: size.width * 0.74 * Iso3D.tiltY * 0.68,
      ),
      Paint()
        ..color = primary.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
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
        visualTime: phase,
      );
      return;
    }

    final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.35;

    if (spec.isStructure) {
      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: size.height * 0.68,
        radius: size.width * (spec.isMainBase ? 0.27 : 0.25),
        turretYaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: phase,
        hpRatio: hpRatio,
      );
      return;
    }

    Units3DModels.renderUnitOrWeapon3D(
      canvas,
      spec: spec,
      faction: spec.faction,
      cx: cx,
      cy: cy,
      radius: size.width * (spec.isMachine ? 0.23 : 0.22),
      yaw: yaw,
      primary: primary,
      accent: accent,
      visualTime: phase,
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
        (oldDelegate.phase - phase).abs() > 0.02 ||
        oldDelegate.heroMounted != heroMounted ||
        oldDelegate.heroHasUltimate != heroHasUltimate ||
        (oldDelegate.hpRatio - hpRatio).abs() > 0.02 ||
        (oldDelegate.shieldRatio - shieldRatio).abs() > 0.02;
  }
}
