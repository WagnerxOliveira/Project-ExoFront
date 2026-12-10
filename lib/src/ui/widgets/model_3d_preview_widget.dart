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
  final bool? isMoving;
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
    this.isMoving,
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
            isMoving: isMoving,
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
  final bool? isMoving;
  final double hpRatio;
  final double shieldRatio;

  _Model3DPreviewPainter({
    required this.spec,
    required this.phase,
    this.phaseListenable,
    required this.heroMounted,
    required this.heroHasUltimate,
    this.isMoving,
    required this.hpRatio,
    required this.shieldRatio,
  }) : super(repaint: phaseListenable);

  @override
  void paint(Canvas canvas, Size size) {
    final effectivePhase = phaseListenable?.value ?? phase;
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    final accent = AppConfig.factionAccentColor(spec.faction);
    final isAir = spec.isFlying ||
        (spec.isCommander &&
            heroMounted &&
            (spec.faction == FactionId.solarHuman ||
                spec.faction == FactionId.axiomMachine ||
                spec.faction == FactionId.astralAlien ||
                spec.faction == FactionId.phageVirus));
    final levitatesLow = spec.isUltimateWeapon ||
        (spec.isHarvester &&
            (spec.faction == FactionId.axiomMachine ||
                spec.faction == FactionId.astralAlien)) ||
        (spec.isMonster &&
            (spec.faction == FactionId.solarHuman ||
                spec.faction == FactionId.astralAlien));
    final isAstral = spec.faction == FactionId.astralAlien;
    final isCyborg = spec.faction == FactionId.chromeCyborg;
    final isGaia = spec.faction == FactionId.gaiaMonster;
    final isGroundMountedCommander =
        spec.isCommander && heroMounted && !isAir;
    final cx = size.width *
        (spec.isCommander && heroHasUltimate
            ? (isCyborg ? 0.50 : (isAstral ? 0.445 : 0.455))
            : 0.50);
    final double unitScale;
    if (spec.isCommander && heroHasUltimate) {
      unitScale = isAir
          ? (isAstral ? 0.168 : 0.176)
          : (isGroundMountedCommander
              ? (isCyborg ? 0.168 : 0.178)
              : (isCyborg ? 0.172 : (isAstral ? 0.174 : 0.182)));
    } else if (isAir && spec.isCommander) {
      unitScale = isAstral ? 0.182 : 0.190;
    } else if (isGroundMountedCommander) {
      unitScale = isCyborg ? 0.178 : 0.186;
    } else if ((isAstral || isCyborg || isGaia) && spec.isUltimateWeapon) {
      unitScale = isCyborg ? 0.182 : (isGaia ? 0.186 : 0.172);
    } else if ((isAstral || isGaia) && (spec.isMount || spec.isAircraft)) {
      unitScale = isGaia ? 0.188 : 0.192;
    } else if (isCyborg && spec.isAircraft) {
      unitScale = 0.192;
    } else if ((isAstral || isCyborg || isGaia) && spec.isMachine) {
      unitScale = isCyborg ? 0.198 : (isGaia ? 0.204 : 0.202);
    } else if ((isCyborg || isGaia) && (spec.isCommander || spec.isMonster)) {
      unitScale = isGaia ? 0.198 : 0.196;
    } else {
      unitScale = spec.isMachine ? 0.220 : 0.212;
    }
    final estRadius = size.width * unitScale;
    final double cy;
    if (isAir) {
      if (spec.isCommander) {
        cy = (size.height * (isAstral ? 0.53 : 0.50) + 11.4 + estRadius * 0.64)
            .clamp(size.height * 0.62, size.height * 0.88);
      } else if (spec.isAircraft) {
        cy = (size.height * 0.49 + 15.8 + estRadius * 0.28)
            .clamp(size.height * 0.60, size.height * 0.87);
      } else {
        cy = (size.height * 0.49 + 12.3 + estRadius * 0.42)
            .clamp(size.height * 0.60, size.height * 0.87);
      }
    } else if (levitatesLow) {
      cy = (size.height * (isAstral && spec.isUltimateWeapon ? 0.56 : 0.52) +
              7.0 +
              estRadius * 0.48)
          .clamp(size.height * 0.62, size.height * 0.85);
    } else if (isGroundMountedCommander) {
      cy = size.height * (isCyborg ? 0.72 : 0.74);
    } else if (spec.isCommander) {
      cy = size.height * (isAstral ? 0.75 : 0.72);
    } else if ((isAstral || isCyborg) && spec.isMachine) {
      cy = size.height * 0.69;
    } else {
      cy = size.height * 0.65;
    }

    // AAA Luminous Holographic Turntable Pedestal (dual counter-rotating rings + soft floor glow + motes)
    final pedCenter = Offset(size.width * 0.5, size.height * 0.75);
    final pedW = size.width * 0.80;
    final pedH = pedW * Iso3D.tiltY * 0.68;
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: pedCenter, width: pedW * 1.05, height: pedH * 1.12),
      Iso3D.withAlpha(primary, 0.14),
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(center: pedCenter, width: pedW, height: pedH),
      Iso3D.withAlpha(primary, 0.45),
      1.35,
    );
    Iso3D.strokeArc(
      canvas,
      Rect.fromCenter(center: pedCenter, width: pedW * 0.86, height: pedH * 0.86),
      effectivePhase * 1.1,
      math.pi * 1.15,
      Iso3D.withAlpha(accent, 0.62),
      1.6,
    );
    Iso3D.strokeArc(
      canvas,
      Rect.fromCenter(center: pedCenter, width: pedW * 0.64, height: pedH * 0.64),
      -effectivePhase * 1.5,
      math.pi * 0.9,
      Iso3D.withAlpha(primary, 0.42),
      1.1,
    );
    // Subtle ascending holographic light motes
    for (var m = 0; m < 4; m++) {
      final mp = (effectivePhase * 0.28 + m * 0.25) % 1.0;
      final mx = size.width * (0.24 + ((m * 37) % 52) / 100.0);
      final my = size.height * (0.82 - mp * 0.66);
      Iso3D.fillCircle(
        canvas,
        Offset(mx, my),
        1.25,
        Iso3D.withAlpha(m.isEven ? primary : accent, (1.0 - mp) * 0.45),
      );
    }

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

    // Smooth cinematic turntable sweep (`60–144 FPS`) + live turret tracking & rolling wheel phase!
    final yaw = math.pi * 0.18 + math.sin(effectivePhase * 0.75) * 0.65;
    final turretYaw = spec.isMachine
        ? yaw + math.sin(effectivePhase * 1.55) * 0.58
        : yaw;
    final wheelPhase = effectivePhase * 4.2;

    if (spec.isStructure) {
      final structCy = spec.isDefensiveWall
          ? size.height * 0.68
          : (isAstral && (spec.isMainBase || spec.canAttack)
              ? size.height * 0.76
              : (isCyborg && spec.isMainBase
                  ? size.height * 0.70
                  : size.height * 0.72));
      final structScale = spec.isDefensiveWall
          ? 0.27
          : (isAstral && spec.isMainBase
              ? 0.232
              : (isCyborg && spec.isMainBase
                  ? 0.224
                  : ((isAstral || isCyborg) && spec.canAttack
                      ? 0.215
                      : (spec.isMainBase ? 0.25 : 0.23))));
      // v6.0.0+38: Showcase sculpted Blender 3.6.23 Super-Weapons (Bimodal Artillery & ULTIMATE-Ω Reactors!)
      if ((spec.isBimodalArtillery || spec.isUltimateReactor) &&
          V600BlenderArsenalRenderer.instance.hasWeapon(spec.id)) {
        final previewState = phaseListenable == null
            ? 0
            : (((effectivePhase * 0.55).floor()) % 4);
        final ok = V600BlenderArsenalRenderer.instance.renderSuperWeapon(
          canvas,
          spec: spec,
          cx: cx,
          cy: size.height * 0.72,
          radius: size.width * 0.24,
          primary: primary,
          accent: accent,
          visualTime: effectivePhase,
          weaponStateCol: previewState,
          hpRatio: hpRatio,
        );
        if (ok) return;
      }
      // v6.5.0+43: Exclusive Filmic PBR Cidadela Noosférica Lumina (`bas_solar`) showcase!
      if (V650SolarCitadelRenderer.instance.isLoaded &&
          V650SolarCitadelRenderer.instance.hasStructure(spec.id)) {
        final activePulse = phaseListenable != null && ((effectivePhase % 3.4) > 1.8);
        final overloadAmt = activePulse
            ? (0.5 + 0.5 * math.sin((effectivePhase - 1.8) * 3.9)).clamp(0.0, 0.75)
            : 0.0;
        final ok = V650SolarCitadelRenderer.instance.renderCitadel(
          canvas,
          cx: cx,
          cy: size.height * 0.70,
          radius: size.width * 0.245,
          visualTime: effectivePhase,
          hpRatio: hpRatio,
          isProducing: activePulse,
          seedSlot: 0,
          previewOverload: overloadAmt,
        );
        if (ok) return;
      }
      // v6.4.0+42: Showcase sculpted Blender 3.6.23 Defense Crystals, Citadels & Tall Rotating Towers!
      if (V640BlenderWorldRenderer.instance.isLoaded &&
          V640BlenderWorldRenderer.instance.hasStructure(spec.id)) {
        final activePulse = phaseListenable != null && ((effectivePhase % 3.2) > 1.6);
        final ok = V640BlenderWorldRenderer.instance.renderStructure(
          canvas,
          spec: spec,
          faction: spec.faction,
          cx: cx,
          cy: size.height * 0.70,
          radius: size.width * (spec.isMainBase ? 0.25 : 0.24),
          turretYaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: effectivePhase,
          isProducing: spec.producesIds.isNotEmpty && activePulse,
          seedSlot: 0,
        );
        if (ok) return;
      }
      // v6.1.0+39: Showcase sculpted Blender 3.6.23 Producer Structures (Barracks, Factories & Hangars!)
      if (V610BlenderProducersRenderer.instance.hasProducer(spec.id)) {
        final activePulse = phaseListenable != null && ((effectivePhase % 3.2) > 1.6);
        final ok = V610BlenderProducersRenderer.instance.renderProducer(
          canvas,
          specId: spec.id,
          cx: cx,
          cy: size.height * 0.67,
          radius: size.width * 0.255,
          primary: primary,
          visualTime: effectivePhase,
          isProducing: activePulse,
        );
        if (ok) return;
      }
      final hdStruct = HdIsometricAtlasRenderer.instance.renderStructure(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: structCy,
        radius: size.width * structScale,
        turretYaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: effectivePhase,
        isProducing: spec.producesIds.isNotEmpty,
        hpRatio: hpRatio,
        seedSlot: 0,
        isFiring: false,
        recoilProgress: 0.0,
        wallConnectMask: spec.isDefensiveWall ? 3 : 0,
      );
      if (!hdStruct) {
        Structures3DModels.renderFactionStructure3D(
          canvas,
          spec: spec,
          faction: spec.faction,
          cx: cx,
          cy: structCy,
          radius: size.width * structScale,
          turretYaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: effectivePhase,
          hpRatio: hpRatio,
          wallConnectMask: spec.isDefensiveWall ? 3 : 0,
        );
      }
      return;
    }

    final effectiveMoving = isMoving ??
        (phaseListenable == null
            ? false
            : ((effectivePhase % (4.0 * math.pi)) < (3.0 * math.pi)));

    // v6.0.0+38: Showcase sculpted Blender 3.6.23 Special Apex Flying Dragons rotating 360°!
    if (spec.isApexDragon &&
        V600BlenderArsenalRenderer.instance.hasDragon(spec.id)) {
      final dragonYaw = phaseListenable != null
          ? ((math.pi * 0.25 + effectivePhase * 0.72) % (2.0 * math.pi))
          : (math.pi * 0.25);
      final dragonFiring = phaseListenable != null &&
          ((effectivePhase % 4.0) > 2.9);
      final ok = V600BlenderArsenalRenderer.instance.renderApexDragon(
        canvas,
        spec: spec,
        cx: size.width * 0.50,
        cy: size.height * 0.68,
        radius: size.width * 0.185,
        yaw: dragonYaw,
        primary: primary,
        accent: accent,
        visualTime: effectivePhase,
        isFiring: dragonFiring,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        drawGroundShadow: true,
      );
      if (ok) return;
    }

    // v6.7.0+45: Showcase AAA Blender 3.6.23 Aurélio Vance (SOLO • hero_solar) in full smooth 360° turntable!
    if (spec.id == V670HeroSolarRenderer.specId &&
        !heroMounted &&
        V670HeroSolarRenderer.instance.isLoaded) {
      final heroTurntableYaw = phaseListenable != null
          ? ((math.pi * 0.5 + effectivePhase * 0.68) % (2.0 * math.pi))
          : (math.pi * 0.5);
      final v670Ok = V670HeroSolarRenderer.instance.renderHeroSolar(
        canvas,
        spec: spec,
        cx: size.width * 0.50,
        cy: size.height * 0.78,
        radius: size.width * 0.165,
        yaw: heroTurntableYaw,
        primary: primary,
        accent: accent,
        visualTime: effectivePhase,
        stridePhase: effectivePhase * 3.4,
        locomotionBlend: effectiveMoving ? 0.92 : 0.0,
        heroHasUltimate: heroHasUltimate,
        abilityReady: true,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: 0,
        drawGroundShadow: true,
        highQualityPreview: true,
      );
      if (v670Ok) return;
    }

    // v5.9.0+37: Showcase sculpted Blender 3.6.23 3D Sovereign in full smooth 360° turntable on the pedestal!
    if (spec.isCommander &&
        !heroMounted &&
        SovereignHeroBlenderRenderer.instance.hasHero(spec.id)) {
      final heroTurntableYaw = phaseListenable != null
          ? ((math.pi * 0.5 + effectivePhase * 0.68) % (2.0 * math.pi))
          : (math.pi * 0.5);
      final blenderOk = SovereignHeroBlenderRenderer.instance.renderSovereignHero(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: size.width * 0.50,
        cy: size.height * 0.78,
        radius: size.width * 0.175,
        yaw: heroTurntableYaw,
        primary: primary,
        accent: accent,
        visualTime: effectivePhase,
        stridePhase: effectivePhase * 3.4,
        locomotionBlend: effectiveMoving ? 0.92 : 0.0,
        heroHasUltimate: heroHasUltimate,
        abilityReady: true,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: 0,
        drawGroundShadow: true,
      );
      if (blenderOk) return;
    }

    final hdUnit = HdIsometricAtlasRenderer.instance.renderUnitOrWeapon(
      canvas,
      spec: spec,
      faction: spec.faction,
      cx: cx,
      cy: cy,
      radius: estRadius * 1.12,
      yaw: yaw,
      turretYaw: turretYaw,
      primary: primary,
      accent: accent,
      visualTime: effectivePhase,
      isMoving: effectiveMoving,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
      abilityReady: true,
      shieldRatio: shieldRatio,
      hpRatio: hpRatio,
      seedSlot: 0,
      drawGroundShadow: !isAir,
      isFiring: false,
      recoilProgress: 0.0,
      wheelPhase: wheelPhase,
    );
    if (!hdUnit) {
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: cy,
        radius: estRadius,
        yaw: yaw,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: effectivePhase,
        isMoving: effectiveMoving,
        heroMounted: heroMounted,
        heroHasUltimate: heroHasUltimate,
        abilityReady: true,
        hpRatio: hpRatio,
        shieldRatio: shieldRatio,
        drawGroundShadow: !isAir,
        wheelPhase: wheelPhase,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Model3DPreviewPainter oldDelegate) {
    return oldDelegate.spec.id != spec.id ||
        oldDelegate.phaseListenable != phaseListenable ||
        (oldDelegate.phase - phase).abs() > 0.02 ||
        oldDelegate.heroMounted != heroMounted ||
        oldDelegate.heroHasUltimate != heroHasUltimate ||
        oldDelegate.isMoving != isMoving ||
        (oldDelegate.hpRatio - hpRatio).abs() > 0.02 ||
        (oldDelegate.shieldRatio - shieldRatio).abs() > 0.02;
  }
}
