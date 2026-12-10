import 'dart:math' as math;
import 'dart:typed_data';

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'astral_skeletal_kinematics_dp.dart';
import 'axiom_skeletal_kinematics.dart';
import 'cyborg_skeletal_rig_3d.dart';
import 'gaia_feral_skeleton_rig.dart';
import 'hd_isometric_atlas_renderer.dart';
import 'iso_volumetric_primitives.dart';
import 'phage_omega_skeleton_rig.dart';
import 'solar_skeletal_rig.dart';
import 'sovereign_hero_blender_renderer.dart';
import 'v600_blender_arsenal_renderer.dart';
import 'v670_hero_solar_renderer.dart';
import 'vehicle_wheel_system_3d.dart';

/// Procedural Isometric/Dimetric 3D Modeler for all Sovereign Heroes, Constructors,
/// Unique Mounts, Monsters/Viruses, Heavy Siege Tanks/Mechs, Air Supremacy Ships,
/// and Ultimate Weapons in TERRAVEIN: SOVEREIGNS OF 3021.
/// Strictly Zero-GC per frame via `Iso3D` pre-allocated paints, paths & cached shaders.
class Units3DModels {
  // Zero-GC pre-allocated scratch arrays for 3-axle (6x6) & 4-axle (8x8) suspension coordinates
  static final Float64List _axleXScratch3 = Float64List(3);
  static final Float64List _axleZScratch3 = Float64List(3);
  static final Float64List _axleXScratch4 = Float64List(4);
  static final Float64List _axleZScratch4 = Float64List(4);

  static const Color _solarPearl = Color(0xFFF8FAFC);
  static const Color _solarPlatinum = Color(0xFFE2E8F0);
  static const Color _solarPlatinumShade = Color(0xFFCBD5E1);
  static const Color _solarGold = Color(0xFFFACC15);
  static const Color _solarCyan = Color(0xFF00E5FF);
  static const Color _solarCore = Color(0xFFFEF08A);
  static const Color _solarAmberBurner = Color(0xFFFB923C);
  static const Color _solarUndersuit = Color(0xFF334155);

  static const Color _axiomAbyss = Color(0xFF0F172A);
  static const Color _axiomTitanium = Color(0xFF1E293B);
  static const Color _axiomSlate = Color(0xFF334155);
  static const Color _axiomChrome = Color(0xFFCBD5E1);
  static const Color _axiomMirror = Color(0xFFF8FAFC);
  static const Color _axiomCyan = Color(0xFF38BDF8);
  static const Color _axiomGlow = Color(0xFF67E8F9);
  static const Color _axiomQuantumCyan = Color(0xFF00E5FF);
  static bool _activeAxiomIsMoving = false;

  static const Color _gaiaEmerald = Color(0xFF10B981);
  static const Color _gaiaLime = Color(0xFF84CC16);
  static const Color _gaiaCarapaceDark = Color(0xFF064E3B);
  static const Color _gaiaCarapaceMid = Color(0xFF065F46);
  static const Color _gaiaIvory = Color(0xFFECFDF5);
  static const Color _gaiaBoneTan = Color(0xFFD6CEBA);
  static const Color _gaiaAmber = Color(0xFFFACC15);
  static const Color _gaiaMagma = Color(0xFFFB923C);
  static const Color _gaiaSynapseCyan = Color(0xFF00E5FF);
  static bool _activeGaiaIsMoving = false;

  static const Color _veyrObsidian = Color(0xFF1E1B4B);
  static const Color _veyrIndigo = Color(0xFF312E81);
  static const Color _veyrChromeShade = Color(0xFFCBD5E1);
  static const Color _veyrChrome = Color(0xFFE2E8F0);
  static const Color _veyrQuasarViolet = Color(0xFFA855F7);
  static const Color _veyrMagenta = Color(0xFFD946EF);
  static const Color _veyrWarpCyan = Color(0xFF22D3EE);
  static const Color _veyrNeutronWhite = Color(0xFFF8FAFC);
  static const Color _veyrAmberIgnite = Color(0xFFFB923C);
  static const Color _veyrQuasarCore = Color(0xFFFEF08A);

  static const Color _cyborgCrimson = Color(0xFFFF3D71);
  static const Color _cyborgAmber = Color(0xFFFB923C);
  static const Color _cyborgTitaniumDark = Color(0xFF27272A);
  static const Color _cyborgTitaniumMid = Color(0xFF3F3F46);
  static const Color _cyborgChromeShade = Color(0xFFCBD5E1);
  static const Color _cyborgChrome = Color(0xFFE2E8F0);
  static const Color _cyborgSolarCore = Color(0xFFFEF08A);

  // Canonical Phage-Omega (`phageVirus` — Nyx-Phage) Bio-Quantum Capsid & Helix Palette
  static const Color _phageObsidian = Color(0xFF1A0D22);
  static const Color _phageAbyss = Color(0xFF281433);
  static const Color _phageChitin = Color(0xFF422252);
  static const Color _phageArmorLit = Color(0xFF5D3470);
  static const Color _phageGunmetalDark = Color(0xFF1E252D);
  static const Color _phageGunmetalMid = Color(0xFF2E3743);
  static const Color _phageGunmetalLit = Color(0xFF475569);
  static const Color _phageMagenta = Color(0xFFEC4899);
  static const Color _phageNeonPink = Color(0xFFF472B6);
  static const Color _phageRoseCore = Color(0xFFFBCFE8);
  static const Color _phageTeal = Color(0xFF14B8A6);
  static const Color _phageTurquoise = Color(0xFF2DD4BF);
  static const Color _phageCyanCore = Color(0xFF67E8F9);
  static const Color _phageAcid = Color(0xFF4ADE80);

  // Pre-allocated Zero-GC O(1) Painter depth-sorting buffers for multi-limb 360° ordering
  static final Int32List _depthIdx = Int32List(8);
  static final Float64List _depthVal = Float64List(8);

  static void _sortDepthIndicesAsc(int count) {
    for (var i = 1; i < count; i++) {
      final idx = _depthIdx[i];
      final d = _depthVal[i];
      var j = i - 1;
      while (j >= 0 && _depthVal[j] > d) {
        _depthIdx[j + 1] = _depthIdx[j];
        _depthVal[j + 1] = _depthVal[j];
        j--;
      }
      _depthIdx[j + 1] = idx;
      _depthVal[j + 1] = d;
    }
  }
  /// Zero-GC volumetric tapered limb: filled capsule-trapezoid between two projected
  /// joints with rounded joint caps and an optional NW-lit specular highlight strip.
  /// Widths are in pixels (callers pass fractions of the model radius `r`).
  static void _taperLimb(
    Canvas canvas,
    Offset a,
    Offset b,
    double wA,
    double wB,
    Color base, {
    Color? hi,
  }) {
    final wa = math.max(1.4, wA);
    final wb = math.max(1.2, wB);
    Iso3D.fillCircle(canvas, a, wa * 0.5, base);
    Iso3D.fillCircle(canvas, b, wb * 0.5, base);
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.5) return;
    final nx = -dy / len;
    final ny = dx / len;
    Iso3D.scratchPath
      ..reset()
      ..moveTo(a.dx + nx * wa * 0.5, a.dy + ny * wa * 0.5)
      ..lineTo(b.dx + nx * wb * 0.5, b.dy + ny * wb * 0.5)
      ..lineTo(b.dx - nx * wb * 0.5, b.dy - ny * wb * 0.5)
      ..lineTo(a.dx - nx * wa * 0.5, a.dy - ny * wa * 0.5)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, base);
    if (hi != null) {
      final off = Offset(-wb * 0.20, -wb * 0.20);
      Iso3D.drawLineRound(canvas, a + off, b + off, hi, math.max(0.9, wb * 0.30));
    }
  }

  /// Renders only the displaced `Z = 0` ground shadow of an airborne unit, mount,
  /// or flying-mounted Hero so ground structures/units can occlude the ground shadow
  /// naturally before the aviation pass draws aircraft hulls above roofs!
  static void renderAirborneGroundShadow3D(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double visualTime,
    bool heroMounted = false,
    int seedSlot = 0,
  }) {
    final slotPhase = seedSlot & 3;
    final animQ = ((visualTime * 5.0 + slotPhase * 4.25).floor()) & 15;
    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    final bob = math.sin(cycleRad);

    if (spec.isCommander) {
      final alt = Iso3D.flyingHeroBaseAltitude + bob * 2.2;
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: radius * 2.1,
        depth: radius * 1.9,
        altitudeZ: alt,
        alpha: 0.44,
      );
    } else if (spec.isMount && spec.isFlying) {
      final alt = Iso3D.flyingMountBaseAltitude + bob * 2.0;
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: radius * 2.1,
        depth: radius * 1.6,
        altitudeZ: alt,
        alpha: 0.44,
      );
    } else if (spec.isAircraft) {
      final alt = Iso3D.airUnitBaseAltitude + bob * 2.4;
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: radius * 2.1,
        depth: radius * 1.7,
        altitudeZ: alt,
        alpha: 0.48,
      );
    }
  }

  static void renderUnitOrWeapon3D(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    double? turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    bool isMoving = false,
    bool heroMounted = false,
    bool heroHasUltimate = false,
    bool abilityReady = false,
    double shieldRatio = 0.0,
    double hpRatio = 1.0,
    int seedSlot = 0,
    bool drawGroundShadow = true,
    bool isFiring = false,
    double recoilProgress = 0.0,
    double wheelPhase = 0.0,
    double stridePhase = 0.0,
    double locomotionBlend = 0.0,
    double turnBank = 0.0,
    bool isConstructing = false,
    double constructPhase = 0.0,
    double castProgress = 0.0,
  }) {
    if (radius <= 0.05) return;

    // v6.0.0+38: Sculpted Blender 3.6.23 3D PBR Pipeline for all 12 Special Apex Flying Dragons!
    if (spec.isApexDragon &&
        V600BlenderArsenalRenderer.instance.hasDragon(spec.id)) {
      final rendered = V600BlenderArsenalRenderer.instance.renderApexDragon(
        canvas,
        spec: spec,
        cx: cx,
        cy: cy,
        radius: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        isFiring: isFiring,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: seedSlot,
        drawGroundShadow: drawGroundShadow,
      );
      if (rendered) return;
    }

    // v6.7.0+45: Dedicated Blender 3.6.23 AAA 54+13 bone rig & Hover Kinematics strictly for SOLO • hero_solar!
    if (spec.id == V670HeroSolarRenderer.specId &&
        !heroMounted &&
        V670HeroSolarRenderer.instance.isLoaded) {
      final effBlend =
          locomotionBlend > 0.001 ? locomotionBlend : (isMoving ? 1.0 : 0.0);
      final effStride = stridePhase != 0.0 ? stridePhase : (visualTime * 5.2);
      final effConstruct =
          constructPhase != 0.0 ? constructPhase : (visualTime * 5.6);
      final renderedV670 = V670HeroSolarRenderer.instance.renderHeroSolar(
        canvas,
        spec: spec,
        cx: cx,
        cy: cy,
        radius: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        stridePhase: effStride,
        locomotionBlend: effBlend,
        turnBank: turnBank,
        isFiring: isFiring,
        recoilProgress: recoilProgress,
        isConstructing: isConstructing,
        constructPhase: effConstruct,
        castProgress: castProgress,
        heroHasUltimate: heroHasUltimate,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: seedSlot,
        drawGroundShadow: drawGroundShadow,
      );
      if (renderedV670) return;
    }

    // v5.9.0+37: Sculpted Blender 3.6.23 3D PBR Sprite-Sheet Pipeline for all 6 Solo Sovereigns!
    // Renders at continuous 60–144 FPS with distance-integrated stride, dual-arm construction & [Q] cast choreography.
    if (spec.isCommander &&
        !heroMounted &&
        SovereignHeroBlenderRenderer.instance.hasHero(spec.id)) {
      final effBlend =
          locomotionBlend > 0.001 ? locomotionBlend : (isMoving ? 1.0 : 0.0);
      final effStride = stridePhase != 0.0 ? stridePhase : (visualTime * 5.2);
      final effConstruct =
          constructPhase != 0.0 ? constructPhase : (visualTime * 5.6);
      final rendered = SovereignHeroBlenderRenderer.instance.renderSovereignHero(
        canvas,
        spec: spec,
        faction: faction,
        cx: cx,
        cy: cy,
        radius: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        stridePhase: effStride,
        locomotionBlend: effBlend,
        turnBank: turnBank,
        isConstructing: isConstructing,
        constructPhase: effConstruct,
        castProgress: castProgress,
        heroHasUltimate: heroHasUltimate,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: seedSlot,
        drawGroundShadow: drawGroundShadow,
      );
      if (rendered) return;
    }
    // Canonical 360° 32-angle Volumetric & Skeletal 3D Renderer (`Iso3D._modelPictureCache` O(1) Zero-GC):
    // guarantees true physical 3D rotation in all 360° directions (North dorsal, South ventral,
    // East/West profile, and diagonals) for all 6 Sovereigns and all troop categories!
    final radiusPx = radius.round().clamp(4, 511);
    final yawQ = ((yaw / (2.0 * math.pi)) * 32.0).round() & 31;
    final hasTurret = spec.isMachine;
    final effTurret = turretYaw ?? yaw;
    final turretQ = hasTurret
        ? (((effTurret / (2.0 * math.pi)) * 32.0).round() & 31)
        : 0;

    final animatesIdle = spec.isFlying ||
        heroMounted ||
        spec.isUltimateWeapon ||
        (spec.isCommander &&
            (faction == FactionId.solarHuman ||
                faction == FactionId.axiomMachine ||
                faction == FactionId.chromeCyborg ||
                faction == FactionId.astralAlien ||
                faction == FactionId.gaiaMonster ||
                faction == FactionId.phageVirus)) ||
        (spec.isHarvester &&
            (faction == FactionId.solarHuman ||
                faction == FactionId.axiomMachine ||
                faction == FactionId.chromeCyborg ||
                faction == FactionId.astralAlien ||
                faction == FactionId.gaiaMonster ||
                faction == FactionId.phageVirus)) ||
        (spec.isMonster &&
            (faction == FactionId.solarHuman ||
                faction == FactionId.axiomMachine ||
                faction == FactionId.chromeCyborg ||
                faction == FactionId.astralAlien ||
                faction == FactionId.gaiaMonster ||
                faction == FactionId.phageVirus)) ||
        (spec.isMachine && faction == FactionId.phageVirus) ||
        ((spec.isMount || spec.isMachine) &&
            faction == FactionId.gaiaMonster);
    final slotPhase = seedSlot & 3;
    final hasLiveRollingWheels = spec.leavesGroundWheelTrail && !spec.isFlying;
    // For wheeled/tracked units, drive `animQ` (0..15) directly from `wheelPhase` so Pass 1 (farSide),
    // Pass 2 (hull/wheel-wells) and Pass 3 (nearSide) rotate atomically inside the O(1) cached `ui.Picture`
    // with ZERO duplicated overlay layers and ZERO heap allocations!
    final int animQ;
    if (hasLiveRollingWheels) {
      final normWheel = ((wheelPhase / (2.0 * math.pi)) % 1.0 + 1.0) % 1.0;
      animQ = (normWheel * 16.0).floor() & 15;
    } else if (isMoving || animatesIdle || hpRatio < 0.75) {
      animQ = ((visualTime * 5.0 + slotPhase * 4.25).floor()) & 15;
    } else {
      animQ = slotPhase;
    }

    final flags = (isMoving ? 1 : 0) |
        (heroMounted ? 2 : 0) |
        (heroHasUltimate ? 4 : 0) |
        ((abilityReady && spec.isCommander) ? 8 : 0) |
        (drawGroundShadow ? 16 : 0);
    final baseShieldQ = shieldRatio <= 0.05
        ? 0
        : (shieldRatio < 0.50 ? 1 : 2);
    final effRecoil = recoilProgress > 0.02
        ? recoilProgress.clamp(0.0, 0.99)
        : (isFiring ? 0.16 : 0.0);
    final recoilQ = effRecoil <= 0.02
        ? 0
        : ((effRecoil * 3.0).ceil().clamp(1, 3));
    final packedShieldAndRecoil = (baseShieldQ & 3) | ((recoilQ & 3) << 2);
    final dmgQ = hpRatio >= 0.75
        ? 0
        : (hpRatio >= 0.50 ? 1 : (hpRatio >= 0.25 ? 2 : 3));

    final packedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(spec.id),
      radiusPx: radiusPx,
      yawQ: yawQ,
      turretQ: turretQ,
      animQ: animQ,
      flags: flags,
      shieldQ: packedShieldAndRecoil,
      dmgQ: dmgQ,
      slotPhase: slotPhase,
      paletteCode: Iso3D.internPalette(faction.index, primary, accent),
    );
    if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) {
      return;
    }

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    final qYaw = yawQ * 2.0 * math.pi / 32.0;
    final qTurretYaw = hasTurret ? (turretQ * 2.0 * math.pi / 32.0) : qYaw;
    final qHpRatio = dmgQ == 0
        ? 1.0
        : (dmgQ == 1 ? 0.62 : (dmgQ == 2 ? 0.38 : 0.16));
    final qShieldRatio =
        baseShieldQ == 0 ? 0.0 : (baseShieldQ == 1 ? 0.38 : 0.88);
    final qRecoilProgress =
        recoilQ == 0 ? 0.0 : (recoilQ == 1 ? 0.12 : (recoilQ == 2 ? 0.38 : 0.72));

    Iso3D.recordAndDrawModel3D(
      canvas,
      cx: cx,
      cy: cy,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) => _recordUnitOrWeapon3DAtOrigin(
        mc,
        spec: spec,
        faction: faction,
        radius: radiusPx.toDouble(),
        yaw: qYaw,
        turretYaw: qTurretYaw,
        primary: primary,
        accent: accent,
        visualTime: cycleRad,
        isMoving: isMoving,
        heroMounted: heroMounted,
        heroHasUltimate: heroHasUltimate,
        abilityReady: abilityReady,
        shieldRatio: qShieldRatio,
        hpRatio: qHpRatio,
        seedSlot: slotPhase,
        drawGroundShadow: drawGroundShadow,
        recoilProgress: qRecoilProgress,
        wheelPhase: hasLiveRollingWheels ? cycleRad : 0.0,
      ),
    );
  }

  static void _recordUnitOrWeapon3DAtOrigin(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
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
    double recoilProgress = 0.0,
    double wheelPhase = 0.0,
  }) {
    const cx = 0.0;
    const cy = 0.0;
    _activeGaiaIsMoving = isMoving;
    _activeAxiomIsMoving = isMoving;
    final walkPhase = isMoving ? visualTime * 2.0 + seedSlot : seedSlot * 0.7;

    if (spec.isUltimateWeapon) {
      _renderStandaloneUltimateWeapon3D(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        r: radius * 1.35,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
      );
      return;
    }

    // Category-specific physical attack body impulse (lunge / hydraulic kickback / dive pitch)
    final double attackPulse = recoilProgress > 0.02
        ? math.sin(recoilProgress.clamp(0.0, 1.0) * math.pi)
        : 0.0;
    final double aimYaw = spec.isMachine ? turretYaw : yaw;
    final double cAim = math.cos(aimYaw);
    final double sAim = math.sin(aimYaw);
    double bodyOffX = 0.0;
    double bodyOffY = 0.0;
    if (attackPulse > 0.01) {
      if (spec.isMonster || spec.isMount) {
        // Predatory forward lunge toward target
        final lunge = radius * (spec.isMount ? 0.24 : 0.20) * attackPulse;
        bodyOffX = cAim * lunge;
        bodyOffY = sAim * lunge * Iso3D.tiltY;
      } else if (spec.isMachine) {
        // Heavy hydraulic cannon recoil kickback
        final kick = radius * 0.14 * attackPulse;
        bodyOffX = -cAim * kick;
        bodyOffY = -sAim * kick * Iso3D.tiltY + radius * 0.05 * attackPulse;
      } else if (spec.isAircraft) {
        // Tactical attack dive pitch
        bodyOffX = cAim * radius * 0.10 * attackPulse;
        bodyOffY = radius * 0.08 * attackPulse;
      }
    }

    final effCx = cx + bodyOffX;
    final effCy = cy + bodyOffY;

    if (spec.isCommander) {
      _renderSovereignHero3D(
        canvas,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: heroMounted,
        hasUlt: heroHasUltimate,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
        recoilProgress: recoilProgress,
      );
    } else if (spec.isHarvester) {
      _renderConstructor3D(
        canvas,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        wheelPhase: wheelPhase,
      );
    } else if (spec.isMount) {
      _renderMount3D(
        canvas,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        isFlying: spec.isFlying,
        drawGroundShadow: drawGroundShadow,
      );
    } else if (spec.isMonster) {
      _renderMonster3D(
        canvas,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
      );
    } else if (spec.isAircraft) {
      _renderAircraft3D(
        canvas,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        drawGroundShadow: drawGroundShadow,
      );
    } else if (spec.id.startsWith('veh_')) {
      _renderSpecializedVehicle3D(
        canvas,
        specId: spec.id,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        wheelPhase: wheelPhase,
        recoilProgress: recoilProgress,
      );
    } else {
      _renderHeavyTankOrMech3D(
        canvas,
        faction: faction,
        cx: effCx,
        cy: effCy,
        r: radius,
        yaw: yaw,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        recoilProgress: recoilProgress,
        wheelPhase: wheelPhase,
      );
    }

    // Unique 3D Category Attack Signature VFX anchored at the unit's true 3D muzzle/weapon/wings
    if (attackPulse > 0.05) {
      _renderCategoryAttackSignature3D(
        canvas,
        spec: spec,
        cx: effCx,
        cy: effCy,
        radius: radius,
        aimYaw: aimYaw,
        cAim: cAim,
        sAim: sAim,
        primary: primary,
        accent: accent,
        attackPulse: attackPulse,
        heroMounted: heroMounted,
        heroHasUltimate: heroHasUltimate,
        faction: faction,
      );
    }

    // Translucent 3D Spherical Energy Shield Dome on all shielded non-Hero units
    // (`7AY3QUFDZVPHZKCJSAODGQ5PJQ.png` & Master Prompt §1.1: `shield > 0`)!
    if (!spec.isCommander && shieldRatio > 0.05) {
      final double shieldZ;
      if (spec.isAircraft) {
        shieldZ =
            Iso3D.airUnitBaseAltitude + math.sin(visualTime) * 2.4 + radius * 0.28;
      } else if (spec.isMount && spec.isFlying) {
        shieldZ = Iso3D.flyingMountBaseAltitude +
            math.sin(visualTime) * 2.0 +
            radius * 0.25;
      } else if (spec.isMonster &&
          (faction == FactionId.solarHuman ||
              faction == FactionId.astralAlien)) {
        shieldZ = 8.0 + math.sin(visualTime) * 1.8 + radius * 0.55;
      } else {
        shieldZ = radius * 0.58;
      }
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: shieldZ,
        radius: radius * (spec.isMachine || spec.isAircraft ? 1.40 : 1.28),
        shieldColor: primary,
        intensity: (0.28 + shieldRatio * 0.42).clamp(0.24, 0.72),
      );
    }

    final double damageZRoof;
    if (spec.isAircraft) {
      damageZRoof = Iso3D.airUnitBaseAltitude + radius * 0.42;
    } else if (spec.isMount && spec.isFlying) {
      damageZRoof = Iso3D.flyingMountBaseAltitude + radius * 0.45;
    } else if (spec.isCommander &&
        heroMounted &&
        (faction == FactionId.solarHuman ||
            faction == FactionId.axiomMachine ||
            faction == FactionId.astralAlien ||
            faction == FactionId.phageVirus)) {
      damageZRoof = Iso3D.flyingHeroBaseAltitude + radius * 0.72;
    } else if (spec.isCommander && heroMounted) {
      damageZRoof = radius * 1.25;
    } else if (spec.isMonster &&
        (faction == FactionId.solarHuman || faction == FactionId.astralAlien)) {
      damageZRoof = 8.0 + radius * 0.75;
    } else {
      damageZRoof = radius * 0.85;
    }

    Iso3D.drawBattleDamage3D(
      canvas,
      cx: cx,
      cy: cy,
      zRoof: damageZRoof,
      radius: radius * 0.85,
      hpRatio: hpRatio,
      visualTime: visualTime,
      seedSlot: seedSlot,
    );
    if (hpRatio < 0.75) {
      HdIsometricAtlasRenderer.renderProgressiveDamage3D(
        canvas,
        cx: cx,
        cy: cy - damageZRoof * 0.52 * Iso3D.zScale,
        radius: radius,
        hpRatio: hpRatio,
        visualTime: visualTime,
        faction: faction,
        seedSlot: seedSlot,
      );
    }
  }

  /// Renders distinct 3D muzzle/slash/wing-pod/welding-arc attack choreography
  /// tailored to each combat [ObjectCategory] in strict Zero-GC `O(1)`.
  static void _renderCategoryAttackSignature3D(
    Canvas canvas, {
    required GameObjectSpec spec,
    required double cx,
    required double cy,
    required double radius,
    required double aimYaw,
    required double cAim,
    required double sAim,
    required Color primary,
    required Color accent,
    required double attackPulse,
    required bool heroMounted,
    required bool heroHasUltimate,
    required FactionId faction,
  }) {
    final double baseZ;
    if (spec.isAircraft) {
      baseZ = Iso3D.airUnitBaseAltitude + radius * 0.16;
    } else if (spec.isMount && spec.isFlying) {
      baseZ = Iso3D.flyingMountBaseAltitude + radius * 0.20;
    } else if (spec.isCommander && heroMounted) {
      baseZ = (faction == FactionId.solarHuman ||
              faction == FactionId.axiomMachine ||
              faction == FactionId.astralAlien ||
              faction == FactionId.phageVirus)
          ? Iso3D.flyingHeroBaseAltitude + radius * 0.55
          : radius * 0.92;
    } else {
      baseZ = radius * 0.58;
    }

    switch (spec.category) {
      case ObjectCategory.commander:
        // Sweeping Sovereign weapon flare + concentric harmonic charge ring at weapon tip
        final tip = Iso3D.project(
          cx,
          cy,
          radius * (heroHasUltimate ? 1.48 : 1.18),
          radius * 0.24,
          baseZ + radius * 0.18,
          cAim,
          sAim,
        );
        final flareR = radius * (heroHasUltimate ? 0.56 : 0.38) * attackPulse;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: tip, width: flareR * 2.4, height: flareR * 1.4),
          Iso3D.withAlpha(accent, 0.85 * attackPulse),
          2.0,
        );
        Iso3D.fillCircle(canvas, tip, flareR, Iso3D.withAlpha(primary, 0.58 * attackPulse));
        Iso3D.fillCircle(canvas, tip, flareR * 0.48, Colors.white);

      case ObjectCategory.harvester:
        // Twin industrial plasma-cutter electric prongs sparking forward
        final origin = Iso3D.project(cx, cy, radius * 0.55, 0, baseZ, cAim, sAim);
        for (final side in const <double>[-0.24, 0.24]) {
          final mid = Iso3D.project(
            cx,
            cy,
            radius * 0.92,
            radius * side,
            baseZ + radius * 0.08,
            cAim,
            sAim,
          );
          final tip = Iso3D.project(
            cx,
            cy,
            radius * 1.25,
            radius * side * 0.35,
            baseZ,
            cAim,
            sAim,
          );
          Iso3D.drawLineRound(canvas, origin, mid, Iso3D.withAlpha(accent, 0.88 * attackPulse), 2.1);
          Iso3D.drawLineRound(canvas, mid, tip, Colors.white, 1.3);
        }

      case ObjectCategory.mount:
        // Predator double-wing / jaw sonic burst ring + twin muzzle points
        final muzzle = Iso3D.project(cx, cy, radius * 1.16, 0, baseZ, cAim, sAim);
        Iso3D.strokeCircle(
          canvas,
          muzzle,
          radius * (0.28 + 0.36 * attackPulse),
          Iso3D.withAlpha(accent, 0.78 * attackPulse),
          1.7,
        );
        for (final side in const <double>[-0.26, 0.26]) {
          final pt = Iso3D.project(cx, cy, radius * 1.05, radius * side, baseZ, cAim, sAim);
          Iso3D.fillCircle(canvas, pt, radius * 0.16 * attackPulse, primary);
          Iso3D.fillCircle(canvas, pt, radius * 0.08 * attackPulse, Colors.white);
        }

      case ObjectCategory.monster:
        // Visceral sweeping double-claw / energy-blade crescent cleave ahead of unit!
        final slashCenter = Iso3D.project(cx, cy, radius * 0.58, 0, baseZ, cAim, sAim);
        final arcR = radius * (0.95 + 0.25 * attackPulse);
        final slashRect = Rect.fromCenter(
          center: slashCenter,
          width: arcR * 2.0,
          height: arcR * 2.0 * Iso3D.tiltY,
        );
        Iso3D.strokeArc(
          canvas,
          slashRect,
          aimYaw - 0.82,
          1.64,
          Iso3D.withAlpha(primary, 0.88 * attackPulse),
          3.4 * attackPulse + 1.0,
        );
        Iso3D.strokeArc(
          canvas,
          slashRect.deflate(2.2),
          aimYaw - 0.68,
          1.36,
          Iso3D.withAlpha(accent, 0.92 * attackPulse),
          1.8 * attackPulse + 0.6,
        );

      case ObjectCategory.machine:
        // Heavy siege cannon shock-ring & thermal smoke burst at turret barrel muzzle
        final muzzle = Iso3D.project(cx, cy, radius * 1.42, 0, baseZ + radius * 0.15, cAim, sAim);
        final blastR = radius * 0.44 * attackPulse;
        Iso3D.fillCircle(canvas, muzzle, blastR * 1.35, Iso3D.withAlpha(const Color(0xFFE2E8F0), 0.36 * attackPulse));
        Iso3D.strokeCircle(canvas, muzzle, blastR * 1.65, Iso3D.withAlpha(accent, 0.85 * attackPulse), 2.1);
        Iso3D.fillCircle(canvas, muzzle, blastR * 0.82, Iso3D.withAlpha(const Color(0xFFFB923C), 0.86 * attackPulse));
        Iso3D.fillCircle(canvas, muzzle, blastR * 0.40, Colors.white);

      case ObjectCategory.aircraft:
        // Twin under-wing missile/plasma pod flashes
        for (final side in const <double>[-0.58, 0.58]) {
          final pod = Iso3D.project(cx, cy, radius * 0.88, radius * side, baseZ - radius * 0.10, cAim, sAim);
          final podEnd = Iso3D.project(cx, cy, radius * 1.55, radius * side, baseZ - radius * 0.22, cAim, sAim);
          Iso3D.drawLineRound(canvas, pod, podEnd, Iso3D.withAlpha(primary, 0.78 * attackPulse), 2.8);
          Iso3D.drawLineRound(canvas, pod, podEnd, Colors.white, 1.1);
          Iso3D.fillCircle(canvas, pod, radius * 0.18 * attackPulse, accent);
        }

      default:
        break;
    }
  }

  static void _drawSolarGriffinTail3D(
    Canvas canvas, {
    required SolarGriffinRig rig,
    required double r,
    required Color accent,
  }) {
    final tBase = rig.screenPt(SolarGriffinRig.bTailBase);
    final tMid = rig.screenPt(SolarGriffinRig.bTailMid);
    final tPlume = rig.screenPt(SolarGriffinRig.bTailPlume);
    // Long segmented pearl-gold cybernetic tail ending in blazing cyan flame plume (`02` & `05`)
    Iso3D.drawLineRound(canvas, tBase, tMid, _solarGold, 2.8);
    Iso3D.drawLineRound(canvas, tBase, tMid, _solarPearl, 1.3);
    Iso3D.drawLineRound(canvas, tMid, tPlume, accent, 2.2);
    final dx = tPlume.dx - tMid.dx;
    final dy = tPlume.dy - tMid.dy;
    final len = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
    final nx = -dy / len;
    final ny = dx / len;
    final tipOut = Offset(
      tPlume.dx + (dx / len) * r * 0.28,
      tPlume.dy + (dy / len) * r * 0.28 - r * 0.06,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(tMid.dx, tMid.dy)
      ..lineTo(tPlume.dx + nx * r * 0.18, tPlume.dy + ny * r * 0.18)
      ..lineTo(tipOut.dx, tipOut.dy)
      ..lineTo(tPlume.dx - nx * r * 0.18, tPlume.dy - ny * r * 0.18)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_solarCyan, 0.84),
    );
    Iso3D.drawLineRound(canvas, tMid, tipOut, Colors.white, 1.5);
  }

  static void _drawSolarGriffinHeadNeck3D(
    Canvas canvas, {
    required SolarGriffinRig rig,
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double c,
    required double s,
  }) {
    final neckBase = rig.screenPt(SolarGriffinRig.bNeckBase);
    final headPt = rig.screenPt(SolarGriffinRig.bEagleHeadBeak);
    // Feathered white aquiline ruff + golden gorget collar
    Iso3D.drawLineRound(canvas, neckBase, headPt, _solarGold, 5.2);
    Iso3D.drawLineRound(canvas, neckBase, headPt, _solarPearl, 3.8);
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.27,
      fullSphere: true,
      domeColor: Colors.white,
      collarColor: _solarGold,
    );
    // Twin swept-back golden eagle ear-crests (`02` & `05`)
    for (final side in const <double>[-0.18, 0.18]) {
      final crestTip = Iso3D.project(
        cx,
        cy,
        r * 0.74,
        side * r,
        alt + r * 0.88,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, headPt, crestTip, _solarGold, 1.9);
      Iso3D.drawLineRound(canvas, headPt, crestTip, _solarCore, 0.9);
    }
    // Curved golden aquiline raptor beak
    final beakMid = Iso3D.project(cx, cy, r * 1.34, 0, alt + r * 0.60, c, s);
    final beakTip = Iso3D.project(cx, cy, r * 1.48, 0, alt + r * 0.44, c, s);
    Iso3D.drawLineRound(canvas, headPt, beakMid, _solarGold, 3.0);
    Iso3D.drawLineRound(canvas, beakMid, beakTip, _solarGold, 2.0);
    Iso3D.fillCircle(canvas, beakMid, 1.3, _solarCore);
    if (s >= -0.25) {
      for (final side in const <double>[-0.15, 0.15]) {
        final eye = Iso3D.project(
          cx,
          cy,
          r * 1.15,
          side * r,
          alt + r * 0.65,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eye, 1.35, _solarCyan);
      }
    }
  }

  static void _drawSolarGriffinFlank3D(
    Canvas canvas, {
    required SolarGriffinRig rig,
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double side,
    required Color secWingCol,
    required Color priWingCol,
    required double c,
    required double s,
  }) {
    final isLeft = side < 0.0;
    // 1. Differentiated 4 limbs (`05`):
    //    - Rear armored leonine haunch with glowing cyan roundel + silver-white paw
    final hHip = rig.screenPt(
      isLeft ? SolarGriffinRig.bHindLegHipL : SolarGriffinRig.bHindLegHipR,
    );
    final hPaw = rig.screenPt(
      isLeft ? SolarGriffinRig.bHindLegPawL : SolarGriffinRig.bHindLegPawR,
    );
    Iso3D.drawLineRound(canvas, hHip, hPaw, _solarGold, 3.2);
    Iso3D.drawLineRound(canvas, hHip, hPaw, _solarPlatinum, 2.0);
    Iso3D.fillCircle(canvas, hHip, 2.1, _solarGold);
    Iso3D.fillCircle(canvas, hHip, 1.3, _solarCyan);
    Iso3D.fillCircle(canvas, hPaw, 1.8, _solarPearl);

    //    - Front feathered aquiline foreleg + golden raptor talons
    final fHip = rig.screenPt(
      isLeft ? SolarGriffinRig.bForeTalonHipL : SolarGriffinRig.bForeTalonHipR,
    );
    final fClaw = rig.screenPt(
      isLeft
          ? SolarGriffinRig.bForeTalonClawL
          : SolarGriffinRig.bForeTalonClawR,
    );
    Iso3D.drawLineRound(canvas, fHip, fClaw, _solarPearl, 2.9);
    Iso3D.fillCircle(canvas, fClaw, 2.1, _solarGold);
    final toeTip = Iso3D.project(
      cx,
      cy,
      r * 0.66,
      side * r * 0.42,
      alt - r * 0.18,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, fClaw, toeTip, _solarGold, 1.5);

    // 2. Secondary inner stabilizer feathered wing (cyan-white photonic feathers)
    final sRoot = rig.screenPt(
      isLeft ? SolarGriffinRig.bSecWingRootL : SolarGriffinRig.bSecWingRootR,
    );
    final sTip = rig.screenPt(
      isLeft ? SolarGriffinRig.bSecWingTipL : SolarGriffinRig.bSecWingTipR,
    );
    final sTrail = Iso3D.project(
      cx,
      cy,
      -r * 1.00,
      side * r * 0.48,
      alt + r * 0.22,
      c,
      s,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(sRoot.dx, sRoot.dy)
      ..lineTo(sTip.dx, sTip.dy)
      ..lineTo(sTrail.dx, sTrail.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, secWingCol);
    Iso3D.drawLineRound(canvas, sRoot, sTip, _solarGold, 1.5);

    // 3. Primary wide-span feathered photonic wing driven by DP 3-joint aeroelastic chain!
    final wRoot = rig.screenPt(
      isLeft ? SolarGriffinRig.bWingShoulderL : SolarGriffinRig.bWingShoulderR,
    );
    final wElbow = rig.screenPt(
      isLeft ? SolarGriffinRig.bWingCarpalL : SolarGriffinRig.bWingCarpalR,
    );
    final wTip = rig.screenPt(
      isLeft
          ? SolarGriffinRig.bWingPrimariesL
          : SolarGriffinRig.bWingPrimariesR,
    );
    final wFeather = Offset(
      (wTip.dx * 0.62 + wRoot.dx * 0.38),
      (wTip.dy * 0.58 + wRoot.dy * 0.42) + r * 0.14,
    );
    final wTrail = Iso3D.project(
      cx,
      cy,
      -r * 0.40,
      side * r * 0.40,
      alt + r * 0.28,
      c,
      s,
    );
    // Outer luminous cyan-white primary flight feathers
    Iso3D.scratchPath
      ..reset()
      ..moveTo(wRoot.dx, wRoot.dy)
      ..lineTo(wElbow.dx, wElbow.dy)
      ..lineTo(wTip.dx, wTip.dy)
      ..lineTo(wFeather.dx, wFeather.dy)
      ..lineTo(wTrail.dx, wTrail.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, priWingCol);
    // Inner white covert feather fan
    Iso3D.scratchPath
      ..reset()
      ..moveTo(wRoot.dx, wRoot.dy)
      ..lineTo(wElbow.dx, wElbow.dy)
      ..lineTo(
        (wElbow.dx + wTip.dx) * 0.5,
        (wElbow.dy + wTip.dy) * 0.5 + r * 0.06,
      )
      ..lineTo(wTrail.dx, wTrail.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(Colors.white, 0.88),
    );
    // Individual cyan-white feather shafts + golden leading-edge spar (`#FACC15`)
    for (var f = 1; f <= 3; f++) {
      final t = f / 4.0;
      final fBase = Offset(
        wRoot.dx + (wElbow.dx - wRoot.dx) * t,
        wRoot.dy + (wElbow.dy - wRoot.dy) * t,
      );
      final fEnd = Offset(
        wFeather.dx + (wTip.dx - wFeather.dx) * t,
        wFeather.dy + (wTip.dy - wFeather.dy) * t,
      );
      Iso3D.drawLineRound(canvas, fBase, fEnd, Colors.white, 1.1);
    }
    Iso3D.drawLineRound(canvas, wRoot, wElbow, _solarGold, 2.8);
    Iso3D.drawLineRound(canvas, wElbow, wTip, _solarGold, 2.0);
    Iso3D.drawLineRound(canvas, wElbow, wTip, _solarCore, 0.9);
  }

  static void _drawSolarLightWovenThrone3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double c,
    required double s,
  }) {
    // High-backed Throne/Saddle woven of golden light with pearl frame & cyan inner trim (`02`)
    final bL = Iso3D.project(cx, cy, -r * 0.42, -r * 0.34, alt + r * 0.36, c, s);
    final bR = Iso3D.project(cx, cy, -r * 0.42, r * 0.34, alt + r * 0.36, c, s);
    final tR = Iso3D.project(cx, cy, -r * 0.52, r * 0.32, alt + r * 1.16, c, s);
    final tApex =
        Iso3D.project(cx, cy, -r * 0.54, 0.0, alt + r * 1.24, c, s);
    final tL = Iso3D.project(cx, cy, -r * 0.52, -r * 0.32, alt + r * 1.16, c, s);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(bL.dx, bL.dy)
      ..lineTo(bR.dx, bR.dy)
      ..lineTo(tR.dx, tR.dy)
      ..quadraticBezierTo(tApex.dx, tApex.dy, tL.dx, tL.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarGold);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarPearl, 2.4, round: true);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarCyan, 1.0, round: true);
    // Golden lattice weave lines inside backrest
    for (final frac in const <double>[0.33, 0.66]) {
      final p0 = Offset(
        bL.dx + (tL.dx - bL.dx) * frac,
        bL.dy + (tL.dy - bL.dy) * frac,
      );
      final p1 = Offset(
        bR.dx + (tR.dx - bR.dx) * frac,
        bR.dy + (tR.dy - bR.dy) * frac,
      );
      Iso3D.drawLineRound(
        canvas,
        p0,
        p1,
        Iso3D.withAlpha(_solarCore, 0.80),
        0.9,
      );
    }
  }

  /// Shared bespoke 3D sculpture of `mnt_solar` (*Grifo Fotônico Aether-IX*),
  /// driven by `SolarSkeletalRig.griffin` DP kinematics and depth-sorted across 360° yaw!
  static void _drawSolarGriffinBody3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required Color primary,
    required Color accent,
    required double visualTime,
    required bool ridden,
    bool drawHeadNeck = true,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final rig = SolarSkeletalRig.griffin;
    rig.solveGriffinPose(
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      cosYaw: c,
      sinYaw: s,
      visualTime: visualTime,
    );

    final secWingCol = Iso3D.withAlpha(_solarCyan, 0.80);
    final priWingCol = Iso3D.withAlpha(_solarCyan, 0.86);

    // Back-to-front longitudinal ordering (`s >= 0` => tail is far, head is near)
    if (s >= 0.0) {
      _drawSolarGriffinTail3D(canvas, rig: rig, r: r, accent: accent);
    } else if (drawHeadNeck) {
      _drawSolarGriffinHeadNeck3D(
        canvas,
        rig: rig,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        c: c,
        s: s,
      );
    }

    // Far-side talons & dual-layer feathered photonic wings (behind Griffin torso)
    _drawSolarGriffinFlank3D(
      canvas,
      rig: rig,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: farSide,
      secWingCol: secWingCol,
      priWingCol: priWingCol,
      c: c,
      s: s,
    );

    // Sculpted pearl-platinum & gold leonine-aquiline torso + ornate breastplate collar
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.16,
      zBottom: alt,
      zTop: alt + r * 0.44,
      halfLenX: r * 0.78,
      halfWidY: r * 0.42,
      topTaper: 0.80,
      baseColor: _solarPlatinum,
      topColor: _solarPearl,
      rimColor: _solarGold,
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.52,
      radiusTop: r * 0.38,
      zBottom: alt + r * 0.06,
      zTop: alt + r * 0.52,
      yaw: yaw,
      stretchX: 1.44,
      stretchY: 0.88,
      wallColor: _solarPearl,
      roofColor: Colors.white,
      rimColor: _solarGold,
    );
    if (s >= -0.15) {
      final collarGem = Iso3D.project(cx, cy, r * 0.68, 0, alt + r * 0.24, c, s);
      Iso3D.fillCircle(canvas, collarGem, r * 0.12, _solarGold);
      Iso3D.fillCircle(canvas, collarGem, r * 0.07, _solarCyan);
    }

    if (ridden && s >= 0.0) {
      _drawSolarLightWovenThrone3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        c: c,
        s: s,
      );
    } else if (!ridden) {
      // Sculpted dorsal photonic harness crest when flying standalone
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.66,
        radius: r * 0.20,
        halfHeight: r * 0.26,
        spinAngle: yaw + visualTime,
        primary: _solarCyan,
        accent: _solarGold,
      );
    }

    // Near-side talons & dual-layer feathered photonic wings (in front of Griffin torso)
    _drawSolarGriffinFlank3D(
      canvas,
      rig: rig,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: nearSide,
      secWingCol: secWingCol,
      priWingCol: priWingCol,
      c: c,
      s: s,
    );

    if (s < 0.0) {
      _drawSolarGriffinTail3D(canvas, rig: rig, r: r, accent: accent);
    } else if (drawHeadNeck) {
      _drawSolarGriffinHeadNeck3D(
        canvas,
        rig: rig,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        c: c,
        s: s,
      );
    }
  }

  static void _drawSolarArchonCape3D(
    Canvas canvas, {
    required SolarArchonRig rig,
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double c,
    required double s,
  }) {
    // 2-Link Pendular Translucent Cyan Photonic Cloak with Golden Borders (`01` & `03`)
    final capeFill = Iso3D.withAlpha(_solarCyan, 0.50);
    final capeInnerGlow = Iso3D.withAlpha(Colors.white, 0.24);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final isLeft = side < 0.0;
      final cTopIn = Iso3D.project(
        cx,
        cy,
        -r * 0.26,
        side * r * 0.12,
        torsoZ1 - r * 0.06,
        c,
        s,
      );
      final cTopOut = Iso3D.project(
        cx,
        cy,
        -r * 0.30,
        side * r * 0.52,
        torsoZ1 - r * 0.10,
        c,
        s,
      );
      final cMidOut = rig.screenPt(
        isLeft ? SolarArchonRig.bCapeMidL : SolarArchonRig.bCapeMidR,
      );
      final cBotOut = rig.screenPt(
        isLeft ? SolarArchonRig.bCapeHemL : SolarArchonRig.bCapeHemR,
      );
      final cBotIn = Iso3D.project(
        cx,
        cy,
        -r * 0.90,
        side * r * 0.15,
        torsoZ0 - r * 0.16,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(cTopIn.dx, cTopIn.dy)
        ..lineTo(cTopOut.dx, cTopOut.dy)
        ..quadraticBezierTo(cMidOut.dx, cMidOut.dy, cBotOut.dx, cBotOut.dy)
        ..lineTo(cBotIn.dx, cBotIn.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, capeFill);
      Iso3D.drawLineRound(canvas, cTopIn, cBotIn, capeInnerGlow, 1.0);
      // Crisp helioprism-gold outer cloak trim (`#FACC15`)
      Iso3D.scratchPathB
        ..reset()
        ..moveTo(cTopOut.dx, cTopOut.dy)
        ..quadraticBezierTo(cMidOut.dx, cMidOut.dy, cBotOut.dx, cBotOut.dy)
        ..lineTo(cBotIn.dx, cBotIn.dy);
      Iso3D.strokePath(canvas, Iso3D.scratchPathB, _solarGold, 1.35, round: true);
    }
  }

  static void _drawSolarArchonLimbSide3D(
    Canvas canvas, {
    required SolarArchonRig rig,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double torsoZ0,
    required double torsoZ1,
    required double side,
    required bool hasUlt,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final isLeft = side < 0.0;
    // Layered Pearl-Platinum & Helioprism-Gold Shoulder Pauldron + glowing cyan emitter node (`01`)
    final pSide = side * 0.42;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: 0,
      by: pSide * r,
      zBottom: torsoZ1 - r * 0.20,
      zTop: torsoZ1 + r * 0.08,
      halfLenX: r * 0.21,
      halfWidY: r * 0.15,
      topTaper: 0.82,
      baseColor: _solarPlatinum,
      topColor: _solarPearl,
      rimColor: _solarGold,
    );
    final pauldronNode = Iso3D.project(
      cx,
      cy,
      r * 0.10,
      pSide * r * 1.12,
      torsoZ1 - r * 0.08,
      c,
      s,
    );
    Iso3D.fillCircle(canvas, pauldronNode, 1.8, _solarGold);
    Iso3D.fillCircle(canvas, pauldronNode, 1.1, _solarCyan);

    final shoulderPt = rig.screenPt(
      isLeft ? SolarArchonRig.bShoulderL : SolarArchonRig.bShoulderR,
    );
    final elbowPt = rig.screenPt(
      isLeft ? SolarArchonRig.bElbowL : SolarArchonRig.bElbowR,
    );
    final gauntletPt = rig.screenPt(
      isLeft ? SolarArchonRig.bGauntletL : SolarArchonRig.bGauntletR,
    );

    // Ribbed dark-titanium upper arm + pearl-gold forearm gauntlet with cyan cyber filament
    _taperLimb(canvas, shoulderPt, elbowPt, r * 0.17, r * 0.13, _solarUndersuit,
        hi: _solarCyan);
    _taperLimb(canvas, elbowPt, gauntletPt, r * 0.14, r * 0.10, _solarPearl,
        hi: Colors.white);
    Iso3D.drawLineRound(canvas, elbowPt, gauntletPt, _solarGold, math.max(1.0, r * 0.03));
    Iso3D.fillCircle(canvas, gauntletPt, math.max(2.2, r * 0.085), _solarGold);
    Iso3D.fillCircle(canvas, gauntletPt, math.max(1.2, r * 0.045), _solarCyan);

    if (isLeft) return;

    // Right hand: Wielded Colossal Orbital Lance "Alvorada-Ω" (`03`) when `hasUlt == true`!
    if (hasUlt) {
      final omegaCenter = rig.screenPt(SolarArchonRig.bOmegaHalo);
      final guardPt = rig.screenPt(SolarArchonRig.bAlvoradaLanceRig);
      final crystalPt = rig.screenPt(SolarArchonRig.bGyroCore);
      final bladeTip = rig.screenPt(SolarArchonRig.bPlasmaTip);
      final rearButt = Iso3D.project(
        cx,
        cy,
        -r * 1.18,
        r * 0.90,
        torsoZ0 + r * 0.96,
        c,
        s,
      );

      void drawExpansiveOmegaHaloAndButt() {
        // Rear counter-cone & rear twin gyroscopic rings behind Omega Halo (`03`)
        Iso3D.drawLineRound(canvas, rearButt, omegaCenter, _solarGold, 3.0);
        Iso3D.drawLineRound(canvas, rearButt, omegaCenter, _solarPearl, 1.5);
        final rearGyro = Offset(
          (rearButt.dx + omegaCenter.dx) * 0.52,
          (rearButt.dy + omegaCenter.dy) * 0.52,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: rearGyro,
            width: r * 0.42,
            height: r * 0.28,
          ),
          _solarGold,
          1.5,
        );

        // Expansive Circular `Ω` Singularity Halo behind right shoulder (`03`)
        final haloTilt = -0.35 + 0.08 * math.sin(visualTime);
        canvas.save();
        canvas.translate(omegaCenter.dx, omegaCenter.dy);
        canvas.rotate(haloTilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.34,
            height: r * 1.06,
          ),
          Iso3D.withAlpha(_solarCyan, 0.82),
          2.6,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.24,
            height: r * 0.98,
          ),
          _solarGold,
          1.7,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.74,
            height: r * 0.58,
          ),
          _solarGold,
          1.5,
        );
        // Tall zenith golden `Ω` star-crest
        Iso3D.scratchPath
          ..reset()
          ..moveTo(-r * 0.12, -r * 0.48)
          ..lineTo(0.0, -r * 0.76)
          ..lineTo(r * 0.12, -r * 0.48)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarCore);
        canvas.restore();

        // Blazing cyan-white micro-singularity inside the `Ω` Halo
        Iso3D.fillCircle(
          canvas,
          omegaCenter,
          r * 0.22,
          Iso3D.withAlpha(_solarCyan, 0.55),
        );
        Iso3D.fillCircle(canvas, omegaCenter, r * 0.11, Colors.white);
      }

      void drawBarbedSolarSpearhead() {
        final dx = bladeTip.dx - crystalPt.dx;
        final dy = bladeTip.dy - crystalPt.dy;
        final len = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
        final nx = -dy / len;
        final ny = dx / len;
        final barbMid = Offset(
          crystalPt.dx + dx * 0.28,
          crystalPt.dy + dy * 0.28,
        );
        // Ornate barbed platinum-gold spearhead (`03`)
        Iso3D.scratchPath
          ..reset()
          ..moveTo(crystalPt.dx, crystalPt.dy)
          ..lineTo(barbMid.dx + nx * r * 0.26, barbMid.dy + ny * r * 0.26)
          ..lineTo(bladeTip.dx, bladeTip.dy)
          ..lineTo(barbMid.dx - nx * r * 0.26, barbMid.dy - ny * r * 0.26)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarGold);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarPearl, 1.5, round: true);
        // Twin embedded glowing cyan diamond crystals along spearhead axis
        Iso3D.drawLineRound(canvas, crystalPt, bladeTip, _solarCyan, 2.2);
        Iso3D.fillCircle(canvas, barbMid, r * 0.11, _solarCyan);
        Iso3D.fillCircle(canvas, barbMid, r * 0.05, Colors.white);
        Iso3D.fillCircle(canvas, bladeTip, 2.4, _solarCore);
        Iso3D.fillCircle(canvas, bladeTip, 1.3, Colors.white);
      }

      if (s >= 0.0) drawExpansiveOmegaHaloAndButt();
      if (s < 0.0) drawBarbedSolarSpearhead();

      // Segmented platinum-gold axial shaft + front twin gyroscopic ring guard
      Iso3D.drawLineRound(canvas, omegaCenter, crystalPt, _solarGold, 3.6);
      Iso3D.drawLineRound(canvas, omegaCenter, crystalPt, _solarPearl, 1.6);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: guardPt, width: r * 0.56, height: r * 0.40),
        _solarGold,
        1.9,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: guardPt, width: r * 0.38, height: r * 0.26),
        _solarCyan,
        1.2,
      );

      if (s >= 0.0) drawBarbedSolarSpearhead();
      if (s < 0.0) drawExpansiveOmegaHaloAndButt();
    } else {
      final focusTip = Iso3D.project(
        cx,
        cy,
        r * 0.84,
        r * 0.72,
        torsoZ0 + r * 0.44,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, gauntletPt, focusTip, _solarCyan, 2.2);
      Iso3D.fillCircle(canvas, focusTip, 1.8, Colors.white);
    }
  }

  /// Bespoke 3D volumetric model for **Character 1 — Aurélio Vance** (`hero_solar`),
  /// driven by `SolarSkeletalRig.archon` + Bottom-Up DP (`O(1)` / Zero-GC) across all 3 canonical states:
  /// 1) `1. Estado Solo`: Slender illuminated Archon in pearl-platinum & helioprism-gold armor,
  ///    glowing cyan cybernetic filaments, 2-link pendular translucent cyan-gold cloak & Noospheric Crown;
  /// 2) `2. Estado Montado`: Seated anatomically in a Light-Woven Throne atop *Grifo Fotônico Aether-IX*;
  /// 3) `3. Estado Supremo`: Wielding *Lança Orbital "Alvorada-Ω"* with expansive circular `Ω` Singularity Halo!
  static void _renderSolarArchonHero3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    required bool drawGroundShadow,
    double recoilProgress = 0.0,
  }) {
    final baseAlt = mounted
        ? Iso3D.flyingHeroBaseAltitude + math.sin(visualTime) * 2.2
        : 0.0;

    if (drawGroundShadow || !mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.25 : 2.05),
        depth: r * (mounted ? 1.95 : 1.85),
        altitudeZ: baseAlt,
      );
    }

    if (abilityReady) {
      final auraY = cy - baseAlt * Iso3D.zScale;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.52,
          height: r * 2.52 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_solarGold, 0.62),
        1.9,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.08,
          height: r * 2.08 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_solarCyan, 0.50),
        1.2,
      );
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    final rig = SolarSkeletalRig.archon;
    rig.solveArchonPose(
      cx: cx,
      cy: cy,
      r: r,
      baseAlt: baseAlt,
      cosYaw: c,
      sinYaw: s,
      visualTime: visualTime,
      walkPhase: walkPhase,
      mounted: mounted,
      hasUlt: hasUlt,
      recoilProgress: recoilProgress,
    );

    if (mounted) {
      final griffinR = r * 1.05;
      final griffinAlt = baseAlt - r * 0.16;
      _drawSolarGriffinBody3D(
        canvas,
        cx: cx,
        cy: cy,
        r: griffinR,
        yaw: yaw,
        alt: griffinAlt,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        ridden: true,
        drawHeadNeck: s < 0.0,
      );
      // Anatomical seated thighs/greaves coupled to the Light-Woven Throne & Griffin saddle (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final isLeft = side < 0.0;
        final hipPt = rig.screenPt(
          isLeft ? SolarArchonRig.bHipL : SolarArchonRig.bHipR,
        );
        final kneePt = rig.screenPt(
          isLeft ? SolarArchonRig.bKneeL : SolarArchonRig.bKneeR,
        );
        final anklePt = rig.screenPt(
          isLeft ? SolarArchonRig.bAnkleGreaveL : SolarArchonRig.bAnkleGreaveR,
        );
        _taperLimb(canvas, hipPt, kneePt, r * 0.21, r * 0.15, _solarPlatinum,
            hi: _solarCyan);
        _taperLimb(canvas, kneePt, anklePt, r * 0.15, r * 0.10, _solarGold,
            hi: _solarCore);
        Iso3D.fillCircle(canvas, kneePt, math.max(1.6, r * 0.075), _solarPearl);
        Iso3D.fillCircle(canvas, anklePt, math.max(1.5, r * 0.06), _solarCyan);
      }
      if (s >= 0.0) {
        _drawSolarGriffinHeadNeck3D(
          canvas,
          rig: SolarSkeletalRig.griffin,
          cx: cx,
          cy: cy,
          r: griffinR,
          alt: griffinAlt,
          c: c,
          s: s,
        );
      }
    } else {
      // State 1 & 3 (Grounded/Hovering): DP-articulated tapered pearl-gold legs + gold greaves + cyan thigh filaments (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final isLeft = side < 0.0;
        final hipPt = rig.screenPt(isLeft ? SolarArchonRig.bHipL : SolarArchonRig.bHipR);
        final kneePt = rig.screenPt(isLeft ? SolarArchonRig.bKneeL : SolarArchonRig.bKneeR);
        final anklePt = rig.screenPt(
          isLeft ? SolarArchonRig.bAnkleGreaveL : SolarArchonRig.bAnkleGreaveR,
        );
        _taperLimb(canvas, hipPt, kneePt, r * 0.21, r * 0.15, _solarPlatinum,
            hi: _solarCyan);
        _taperLimb(canvas, kneePt, anklePt, r * 0.15, r * 0.10, _solarGold,
            hi: _solarCore);
        Iso3D.fillCircle(canvas, kneePt, math.max(1.6, r * 0.075), _solarPearl);
        // Armored foot wedge
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(anklePt.dx + c * r * 0.07, anklePt.dy + r * 0.03),
            width: r * 0.26,
            height: r * 0.11,
          ),
          _solarGold,
        );
      }
    }

    final torsoZ0 = rig.worldLz(SolarArchonRig.bRootPelvis);
    final torsoZ1 = torsoZ0 + r * 0.66;

    if (s >= 0.0) {
      _drawSolarArchonCape3D(
        canvas,
        rig: rig,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron, arm & weapon (occluded behind chest/back!)
    _drawSolarArchonLimbSide3D(
      canvas,
      rig: rig,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      torsoZ0: torsoZ0,
      torsoZ1: torsoZ1,
      side: farSide,
      hasUlt: hasUlt,
      visualTime: visualTime,
      c: c,
      s: s,
    );

    // Segmented Pearl-Platinum & Gold Neuro-Solar Cuirass + Shield-Shaped Cyan Sternum Prism (`01`)
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 8,
      radiusBottom: r * 0.25,
      radiusTop: r * 0.34,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.78,
      stretchY: 1.40,
      wallColor: _solarPlatinum,
      roofColor: _solarPearl,
      rimColor: _solarGold,
    );
    // Dark undersuit waist band + golden belt
    Iso3D.drawLineRound(
      canvas,
      Iso3D.project(cx, cy, 0, -r * 0.26, torsoZ0 + r * 0.06, c, s),
      Iso3D.project(cx, cy, 0, r * 0.26, torsoZ0 + r * 0.06, c, s),
      _solarGold,
      math.max(1.4, r * 0.05),
    );
    if (s >= -0.05) {
      final sternumTop = Iso3D.project(
        cx,
        cy,
        r * 0.27,
        0,
        torsoZ0 + r * 0.48,
        c,
        s,
      );
      final sternumBot = Iso3D.project(
        cx,
        cy,
        r * 0.26,
        0,
        torsoZ0 + r * 0.26,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, sternumTop, sternumBot, _solarGold, 4.4);
      Iso3D.drawLineRound(canvas, sternumTop, sternumBot, _solarCyan, 2.8);
      Iso3D.fillCircle(canvas, sternumTop, r * 0.11, Colors.white);
      // Glowing cyan cybernetic rib filaments (`#00E5FF`)
      for (final ribSide in const <double>[-0.28, 0.28]) {
        final r0 = Iso3D.project(
          cx,
          cy,
          r * 0.24,
          ribSide * r * 0.8,
          torsoZ0 + r * 0.50,
          c,
          s,
        );
        final r1 = Iso3D.project(
          cx,
          cy,
          r * 0.22,
          ribSide * r * 0.45,
          torsoZ0 + r * 0.14,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, r0, r1, _solarCyan, 1.2);
      }
    }

    if (s < 0.0) {
      if (mounted) {
        _drawSolarLightWovenThrone3D(
          canvas,
          cx: cx,
          cy: cy - (baseAlt - r * 0.16) * 0.0,
          r: r * 1.05,
          alt: baseAlt - r * 0.16,
          c: c,
          s: s,
        );
      }
      _drawSolarArchonCape3D(
        canvas,
        rig: rig,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        c: c,
        s: s,
      );
    }

    // Sculpted Golden-Platinum Archon Visage + Pointed Cyber-Auricular Fins + Luminous Cyan Eyes (`01`)
    final headZ = torsoZ1 + r * 0.18;
    final headPt = Iso3D.project(cx, cy, r * 0.04, 0, headZ, c, s);
    // Slender neck column
    Iso3D.drawLineRound(
      canvas,
      Iso3D.project(cx, cy, 0, 0, torsoZ1 - r * 0.02, c, s),
      headPt,
      _solarUndersuit,
      math.max(1.6, r * 0.09),
    );
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.17,
      fullSphere: true,
      domeColor: _solarPearl,
      collarColor: _solarGold,
    );
    // Pointed cyber-auricular ear fins
    for (final earSide in const <double>[-0.17, 0.17]) {
      final earBase = Iso3D.project(
        cx,
        cy,
        r * 0.0,
        earSide * r,
        headZ + r * 0.04,
        c,
        s,
      );
      final earTip = Iso3D.project(
        cx,
        cy,
        -r * 0.14,
        earSide * r * 1.55,
        headZ + r * 0.18,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, earBase, earTip, _solarGold, math.max(1.2, r * 0.035));
    }
    if (s >= -0.08) {
      for (final eyeSide in const <double>[-0.07, 0.07]) {
        final eyePt = Iso3D.project(
          cx,
          cy,
          r * 0.19,
          eyeSide * r,
          headZ + r * 0.03,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eyePt, math.max(1.3, r * 0.035), _solarCyan);
        Iso3D.fillCircle(canvas, eyePt, math.max(0.6, r * 0.016), Colors.white);
      }
    }

    // Near-side pauldron, arm & weapon (in front of torso!)
    _drawSolarArchonLimbSide3D(
      canvas,
      rig: rig,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      torsoZ0: torsoZ0,
      torsoZ1: torsoZ1,
      side: nearSide,
      hasUlt: hasUlt,
      visualTime: visualTime,
      c: c,
      s: s,
    );

    // Levitating 3D Noospheric Crown (`01`: double cyan-gold halo + golden spires + central cyan gem!)
    final crownCenter = rig.screenPt(SolarArchonRig.bNoosphericCrown);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(crownCenter.dx, crownCenter.dy + 1.4),
        width: r * 0.94,
        height: r * 0.94 * Iso3D.tiltY,
      ),
      _solarCyan,
      1.5,
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * 0.90,
        height: r * 0.90 * Iso3D.tiltY,
      ),
      _solarGold,
      1.7,
    );
    for (var k = 0; k < 5; k++) {
      final ka = yaw + k * (2.0 * math.pi / 5.0);
      final px = crownCenter.dx + math.cos(ka) * r * 0.44;
      final py = crownCenter.dy + math.sin(ka) * r * 0.44 * Iso3D.tiltY;
      final spireH = k == 0 ? r * 0.24 : r * 0.15;
      Iso3D.drawLineRound(
        canvas,
        Offset(px, py),
        Offset(px, py - spireH),
        _solarGold,
        k == 0 ? 2.0 : 1.4,
      );
      if (k == 0) {
        Iso3D.fillCircle(
          canvas,
          Offset(px, py - spireH * 0.45),
          1.9,
          _solarCyan,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(px, py - spireH * 0.45),
          0.9,
          Colors.white,
        );
      }
    }

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.38,
        radius: r * 1.50,
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
      );
    }
  }
  static void _drawGaiaBehemothLegSingle3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double hipLx,
    required double side,
    required double strideX,
    required double liftZ,
    required double kneeFlexZ,
    required double pelvisZ,
    required double c,
    required double s,
  }) {
    final hipLz = r * (0.46 + pelvisZ);
    final footLx = hipLx + strideX * r;
    final footLy = side * r * 0.78;
    final footLz = liftZ * r;
    final hip = Iso3D.project(cx, cy, hipLx, side * r * 0.46, hipLz, c, s);
    final knee = Iso3D.project(
      cx,
      cy,
      (hipLx + footLx) * 0.52 + r * 0.04,
      side * r * 0.66,
      hipLz + kneeFlexZ * r * 0.65,
      c,
      s,
    );
    final ankle = Iso3D.project(
      cx,
      cy,
      footLx - r * 0.03,
      footLy * 0.96,
      footLz + r * 0.10,
      c,
      s,
    );
    final foot = Iso3D.project(cx, cy, footLx, footLy, footLz, c, s);

    // Columnar paw pad + 3 blunt ivory-beige claws (`mnt_gaia_behemoth_escama_trovao.png`)
    Iso3D.fillCircle(canvas, foot, 3.0, Iso3D.shade(_gaiaBoneTan, 0.56));
    final clawOrder = c >= 0.0
        ? const <double>[-0.09, 0.0, 0.09]
        : const <double>[0.09, 0.0, -0.09];
    for (final cOff in clawOrder) {
      final toeTip = Iso3D.project(
        cx,
        cy,
        footLx + r * 0.15,
        footLy + side * cOff * r,
        footLz,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, foot, toeTip, _gaiaIvory, 1.5);
    }

    // Robust columnar femur -> knee -> tibia with lateral emerald osteoderm spur
    Iso3D.drawLineRound(canvas, hip, knee, Iso3D.shade(_gaiaBoneTan, 0.88), 3.8);
    Iso3D.drawLineRound(canvas, knee, ankle, _gaiaBoneTan, 3.4);
    Iso3D.drawLineRound(canvas, ankle, foot, _gaiaIvory, 2.9);
    final spurTip = Iso3D.project(
      cx,
      cy,
      (hipLx + footLx) * 0.44 - r * 0.06,
      side * r * 0.74,
      hipLz + kneeFlexZ * r * 0.72 + r * 0.08,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, knee, spurTip, _gaiaEmerald, 1.6);
  }

  static void _drawGaiaBehemothTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required int dpBase,
    required double c,
    required double s,
  }) {
    final pelvisZ =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ);
    final y0 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Y) * r;
    final z0 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Z) * r;
    final y1 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Y) * r;
    final z1 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Z) * r;
    final y2 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Y) * r;
    final z2 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Z) * r;
    final y3 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Y) * r;
    final z3 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Z) * r;

    final baseZ = r * (0.54 + pelvisZ);
    final t0 = Iso3D.project(cx, cy, -r * 0.84, y0 * 0.35, baseZ + z0, c, s);
    final t1 =
        Iso3D.project(cx, cy, -r * 1.08, y1 * 0.65, baseZ - r * 0.05 + z1, c, s);
    final t2 =
        Iso3D.project(cx, cy, -r * 1.32, y2 * 0.88, baseZ - r * 0.08 + z2, c, s);
    final tClub =
        Iso3D.project(cx, cy, -r * 1.54, y3, baseZ + r * 0.02 + z3, c, s);

    // Scaled armored caudal segments + beige-ivory distal shaft
    Iso3D.drawLineRound(canvas, t0, t1, _gaiaCarapaceDark, 4.2);
    Iso3D.drawLineRound(canvas, t0, t1, const Color(0xFF0F766E), 2.4);
    Iso3D.drawLineRound(canvas, t1, t2, _gaiaCarapaceMid, 3.4);
    Iso3D.drawLineRound(canvas, t2, tClub, _gaiaBoneTan, 2.7);

    // Spiked osteoderm thunder-mace club with electric cyan crystal spikes
    Iso3D.fillCircle(canvas, tClub, r * 0.20, _gaiaCarapaceDark);
    Iso3D.fillCircle(canvas, tClub, r * 0.14, const Color(0xFF0F766E));
    Iso3D.fillCircle(canvas, tClub, r * 0.07, _gaiaSynapseCyan);
    for (final spike in const <(double, double, double)>[
      (-0.06, -0.17, 0.08),
      (-0.06, 0.17, 0.08),
      (-0.11, 0.0, 0.16),
      (0.02, 0.0, -0.13),
    ]) {
      final sp = Iso3D.project(
        cx,
        cy,
        -r * 1.54 + spike.$1 * r,
        y3 + spike.$2 * r,
        baseZ + r * 0.02 + z3 + spike.$3 * r,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, tClub, sp, _gaiaIvory, 1.6);
      Iso3D.fillCircle(canvas, sp, 0.9, _gaiaSynapseCyan);
    }
  }

  static void _drawGaiaBehemothHead3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required int dpBase,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final headDz =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chHeadPitchZ) * r;
    final headDy =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chHeadYawY) * r;

    void drawCheekHorn(double side) {
      final jBase = Iso3D.project(
        cx,
        cy,
        r * 0.90,
        headDy + side * r * 0.34,
        r * 0.44 + headDz,
        c,
        s,
      );
      final jTip = Iso3D.project(
        cx,
        cy,
        r * 1.18,
        headDy + side * r * 0.44,
        r * 0.52 + headDz,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, jBase, jTip, _gaiaBoneTan, 2.2);
      Iso3D.drawLineRound(canvas, jBase, jTip, _gaiaIvory, 1.1);
    }

    void drawCranialCrestPlates() {
      final jawPt =
          Iso3D.project(cx, cy, r * 1.24, headDy, r * 0.36 + headDz, c, s);
      final browPt =
          Iso3D.project(cx, cy, r * 1.02, headDy, r * 0.42 + headDz, c, s);
      Iso3D.drawLineRound(canvas, browPt, jawPt, _gaiaBoneTan, 3.6);
      final hBase =
          Iso3D.project(cx, cy, r * 1.10, headDy, r * 0.58 + headDz, c, s);
      final hTip =
          Iso3D.project(cx, cy, r * 1.36, headDy, r * 0.80 + headDz, c, s);
      Iso3D.drawLineRound(canvas, hBase, hTip, const Color(0xFF0F766E), 2.8);
      Iso3D.drawLineRound(canvas, hBase, hTip, _gaiaSynapseCyan, 1.2);
    }

    drawCheekHorn(farSide);
    if (s < 0.0) drawCranialCrestPlates();

    // Low armored teal-emerald cranial shield plate + beige-tan lower jaw
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: r * 0.96,
      by: headDy,
      zBottom: r * 0.36 + headDz,
      zTop: r * 0.72 + headDz,
      halfLenX: r * 0.26,
      halfWidY: r * 0.34,
      topTaper: 0.74,
      baseColor: _gaiaCarapaceDark,
      topColor: const Color(0xFF0F766E),
      rimColor: _gaiaSynapseCyan,
    );
    if (s >= -0.25) {
      final eyePt = Iso3D.project(
        cx,
        cy,
        r * 1.12,
        headDy + nearSide * r * 0.24,
        r * 0.56 + headDz,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, eyePt, 1.6, _gaiaLime);
      Iso3D.fillCircle(canvas, eyePt, 0.8, _gaiaSynapseCyan);
    }

    if (s >= 0.0) drawCranialCrestPlates();
    drawCheekHorn(nearSide);
  }

  /// Bespoke 360° quadruped terrestrial colossus (`mnt_gaia` — *Behemoth Escama-Trovão*),
  /// animated via `GaiaFeralSkeletonRig` (`behemothQuadruped` DP) and shared between standalone
  /// mount (`ridden: false`) and Krag'Mora's mounted morphology (`ridden: true`).
  static void _drawGaiaBehemothBody3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double walkPhase,
    required double visualTime,
    required bool ridden,
    bool drawNearFlankAndFront = true,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final firstIsRear = s >= 0.0;

    final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
    final dpBase = GaiaFeralSkeletonRig.poseBase(
      GaiaRigArchetype.behemothQuadruped,
      isMoving: _activeGaiaIsMoving,
      phase: phase,
    );
    final pelvisZ =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ);
    final voltaic =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chCrystalVoltaic);

    void drawBehemothLegBySlot(double side, bool isFront) {
      final int strideCh;
      final int liftCh;
      final int kneeCh;
      if (side < 0.0) {
        strideCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFLStrideX
            : GaiaFeralSkeletonRig.chQuadRLStrideX;
        liftCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFLLiftZ
            : GaiaFeralSkeletonRig.chQuadRLLiftZ;
        kneeCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFLKneeZ
            : GaiaFeralSkeletonRig.chQuadRLKneeZ;
      } else {
        strideCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFRStrideX
            : GaiaFeralSkeletonRig.chQuadRRStrideX;
        liftCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFRLiftZ
            : GaiaFeralSkeletonRig.chQuadRRLiftZ;
        kneeCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFRKneeZ
            : GaiaFeralSkeletonRig.chQuadRRKneeZ;
      }
      _drawGaiaBehemothLegSingle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        hipLx: isFront ? r * 0.54 : -r * 0.54,
        side: side,
        strideX: GaiaFeralSkeletonRig.at(dpBase, strideCh),
        liftZ: GaiaFeralSkeletonRig.at(dpBase, liftCh),
        kneeFlexZ: GaiaFeralSkeletonRig.at(dpBase, kneeCh),
        pelvisZ: pelvisZ,
        c: c,
        s: s,
      );
    }

    void drawBehemothLegPair(double side) {
      drawBehemothLegBySlot(side, !firstIsRear);
      drawBehemothLegBySlot(side, firstIsRear);
    }

    if (s >= 0.0) {
      _drawGaiaBehemothTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        dpBase: dpBase,
        c: c,
        s: s,
      );
    }

    // 1. Far-side titanic quadruped legs
    drawBehemothLegPair(farSide);

    // 2. Head behind hull when facing north (`s < 0`)
    if (s < 0.0) {
      _drawGaiaBehemothHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        dpBase: dpBase,
        c: c,
        s: s,
      );
    }

    // 3. Overlapping teal-emerald dorsal scale-plates + pointed electric cyan crystal conductors!
    final bodyZ0 = r * (0.26 + pelvisZ);
    final bodyZ1 = r * (0.74 + pelvisZ);
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      zBottom: bodyZ0,
      zTop: bodyZ1,
      halfLenX: r * 0.92,
      halfWidY: r * 0.54,
      topTaper: 0.84,
      baseColor: _gaiaCarapaceDark,
      topColor: const Color(0xFF0F766E),
      rimColor: _gaiaEmerald,
    );

    final plateOrder = s >= 0.0
        ? const <double>[-0.54, -0.18, 0.18, 0.54]
        : const <double>[0.54, 0.18, -0.18, -0.54];
    for (final pxOff in plateOrder) {
      if (ridden && pxOff.abs() < 0.25) {
        if (pxOff > 0.0) {
          // Symbiotic dorsal neural-saddle cradle synchronized to Krag'Mora
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: 0,
            zBottom: bodyZ1 - r * 0.02,
            zTop: bodyZ1 + r * 0.12,
            halfLenX: r * 0.30,
            halfWidY: r * 0.46,
            baseColor: _gaiaCarapaceMid,
            topColor: const Color(0xFF0F766E),
            rimColor: _gaiaSynapseCyan,
          );
        }
        continue;
      }
      final tierH = (0.20 - pxOff.abs() * 0.06) * r;
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        bx: pxOff * r,
        zBottom: bodyZ1 - r * 0.02,
        zTop: bodyZ1 + tierH,
        halfLenX: r * 0.20,
        halfWidY: r * 0.43,
        topTaper: 0.70,
        baseColor: _gaiaCarapaceMid,
        topColor: const Color(0xFF0F766E),
        rimColor: _gaiaSynapseCyan,
      );
      // Pointed electric blue-cyan dorsal crystal spire (`mnt_gaia_behemoth_escama_trovao.png`)
      final crystalH = (0.36 - pxOff.abs() * 0.14) * r;
      final nodeBase =
          Iso3D.project(cx, cy, pxOff * r, 0, bodyZ1 + tierH * 0.85, c, s);
      final nodeTip = Iso3D.project(
        cx,
        cy,
        (pxOff - 0.14) * r,
        0,
        bodyZ1 + tierH + crystalH,
        c,
        s,
      );
      Iso3D.drawLineRound(
        canvas,
        nodeBase,
        nodeTip,
        Iso3D.withAlpha(_gaiaSynapseCyan, 0.72 + 0.28 * voltaic),
        3.0,
      );
      Iso3D.drawLineRound(canvas, nodeBase, nodeTip, Colors.white, 1.2);
      Iso3D.fillCircle(canvas, nodeTip, 1.4, _gaiaSynapseCyan);
    }

    if (!drawNearFlankAndFront) return;

    // 4. Near-side titanic quadruped legs
    drawBehemothLegPair(nearSide);

    // 5. Head in front of hull when facing south (`s >= 0`), or tail in front when `s < 0`
    if (s >= 0.0) {
      _drawGaiaBehemothHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        dpBase: dpBase,
        c: c,
        s: s,
      );
    } else {
      _drawGaiaBehemothTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        dpBase: dpBase,
        c: c,
        s: s,
      );
    }
  }

  static void _drawGaiaBehemothNearFlank3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required int behDpBase,
    required double c,
    required double s,
  }) {
    final nearSide = c >= 0.0 ? 1.0 : -1.0;
    final firstIsRear = s >= 0.0;
    final pelvisZ =
        GaiaFeralSkeletonRig.at(behDpBase, GaiaFeralSkeletonRig.chPelvisBobZ);

    for (final isFront in <bool>[!firstIsRear, firstIsRear]) {
      final int strideCh;
      final int liftCh;
      final int kneeCh;
      if (nearSide < 0.0) {
        strideCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFLStrideX
            : GaiaFeralSkeletonRig.chQuadRLStrideX;
        liftCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFLLiftZ
            : GaiaFeralSkeletonRig.chQuadRLLiftZ;
        kneeCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFLKneeZ
            : GaiaFeralSkeletonRig.chQuadRLKneeZ;
      } else {
        strideCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFRStrideX
            : GaiaFeralSkeletonRig.chQuadRRStrideX;
        liftCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFRLiftZ
            : GaiaFeralSkeletonRig.chQuadRRLiftZ;
        kneeCh = isFront
            ? GaiaFeralSkeletonRig.chQuadFRKneeZ
            : GaiaFeralSkeletonRig.chQuadRRKneeZ;
      }
      _drawGaiaBehemothLegSingle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        hipLx: isFront ? r * 0.54 : -r * 0.54,
        side: nearSide,
        strideX: GaiaFeralSkeletonRig.at(behDpBase, strideCh),
        liftZ: GaiaFeralSkeletonRig.at(behDpBase, liftCh),
        kneeFlexZ: GaiaFeralSkeletonRig.at(behDpBase, kneeCh),
        pelvisZ: pelvisZ,
        c: c,
        s: s,
      );
    }
    if (s < 0.0) {
      _drawGaiaBehemothTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        dpBase: behDpBase,
        c: c,
        s: s,
      );
    }
  }

  static void _drawGaiaTitanTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required int dpBase,
    required double c,
    required double s,
  }) {
    final y0 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Y) * r;
    final z0 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Z) * r;
    final y1 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Y) * r;
    final z1 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Z) * r;
    final y2 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Y) * r;
    final z2 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Z) * r;
    final y3 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Y) * r;
    final z3 =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Z) * r;

    // 4-vertebra DP reptilian tail (`hero_gaia_solo.png` & `hero_gaia_supremo.png`)
    final v0 =
        Iso3D.project(cx, cy, -r * 0.34, y0 * 0.30, torsoZ0 + r * 0.06 + z0, c, s);
    final v1 =
        Iso3D.project(cx, cy, -r * 0.68, y1 * 0.58, torsoZ0 - r * 0.10 + z1, c, s);
    final v2 =
        Iso3D.project(cx, cy, -r * 1.04, y2 * 0.85, torsoZ0 - r * 0.16 + z2, c, s);
    final v3 =
        Iso3D.project(cx, cy, -r * 1.38, y3, torsoZ0 - r * 0.04 + z3, c, s);

    // Warm dark reptilian underbelly + beige-olive osteoderm dorsal scales
    Iso3D.drawLineRound(canvas, v0, v1, const Color(0xFF4B3A26), 4.6);
    Iso3D.drawLineRound(canvas, v1, v2, const Color(0xFF4B3A26), 3.7);
    Iso3D.drawLineRound(canvas, v2, v3, const Color(0xFF4B3A26), 2.6);
    Iso3D.drawLineRound(canvas, v0, v1, _gaiaBoneTan, 3.3);
    Iso3D.drawLineRound(canvas, v1, v2, _gaiaBoneTan, 2.5);
    Iso3D.drawLineRound(canvas, v2, v3, _gaiaIvory, 1.8);

    // Serrated dorsal osteoderm crests along the 4-vertebra tail
    for (final seg in const <(double, double, double)>[
      (-0.56, 0.45, -0.02),
      (-0.88, 0.72, -0.08),
      (-1.18, 0.92, -0.06),
    ]) {
      final crestBase = Iso3D.project(
        cx,
        cy,
        seg.$1 * r,
        y2 * seg.$2,
        torsoZ0 + seg.$3 * r + z2 * 0.6,
        c,
        s,
      );
      final crestTip = Iso3D.project(
        cx,
        cy,
        (seg.$1 - 0.09) * r,
        y2 * seg.$2,
        torsoZ0 + (seg.$3 + 0.17) * r + z2 * 0.6,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, crestBase, crestTip, _gaiaIvory, 1.7);
    }
  }

  static void _drawGaiaTitanLimbSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double torsoZ0,
    required double torsoZ1,
    required double side,
    required bool hasUlt,
    required int dpBase,
    required double c,
    required double s,
  }) {
    final pSide = side < 0.0 ? -1.0 : 1.0;
    final armSwing = GaiaFeralSkeletonRig.at(
      dpBase,
      side < 0.0
          ? GaiaFeralSkeletonRig.chLeftArmSwingX
          : GaiaFeralSkeletonRig.chRightArmSwingX,
    );
    final elbowLift = GaiaFeralSkeletonRig.at(
      dpBase,
      side < 0.0
          ? GaiaFeralSkeletonRig.chLeftElbowZ
          : GaiaFeralSkeletonRig.chRightElbowZ,
    );

    // Layered ancestral bone-ivory & emerald chitinous pauldron (`hero_gaia_solo.png`)
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.03,
      by: pSide * r * 0.72,
      zBottom: torsoZ1 - r * 0.24,
      zTop: torsoZ1 + r * 0.14,
      halfLenX: r * 0.31,
      halfWidY: r * 0.24,
      topTaper: 0.76,
      baseColor: _gaiaCarapaceMid,
      topColor: _gaiaBoneTan,
      rimColor: _gaiaIvory,
    );
    // Twin curved ancestral ivory shoulder spines
    for (final hCfg in const <(double, double, double)>[
      (-0.14, 1.10, 0.40),
      (0.06, 1.04, 0.24),
    ]) {
      final hornBase = Iso3D.project(
        cx,
        cy,
        hCfg.$1 * r * 0.5,
        pSide * r * 0.82,
        torsoZ1 + r * 0.10,
        c,
        s,
      );
      final hornTip = Iso3D.project(
        cx,
        cy,
        hCfg.$1 * r,
        pSide * r * hCfg.$2,
        torsoZ1 + r * hCfg.$3,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hornBase, hornTip, _gaiaIvory, 2.2);
    }

    // Articulated 3-segment arm: Shoulder -> Muscular Osteoderm Elbow -> Emerald Gauntlet -> 3 Claws
    final shoulderPt = Iso3D.project(
      cx,
      cy,
      r * 0.05,
      pSide * r * 0.72,
      torsoZ1 - r * 0.18,
      c,
      s,
    );
    final elbowLx = r * (0.20 + armSwing * 0.45);
    final elbowPt = Iso3D.project(
      cx,
      cy,
      elbowLx,
      pSide * r * 0.84,
      torsoZ0 + r * (0.50 + elbowLift),
      c,
      s,
    );
    final wristLx = r * (0.48 + armSwing * (hasUlt && side > 0.0 ? 0.20 : 0.85));
    final wristPt = Iso3D.project(
      cx,
      cy,
      wristLx,
      pSide * r * 0.76,
      torsoZ0 + r * ((hasUlt && side > 0.0) ? 0.42 : 0.32),
      c,
      s,
    );
    // Elbow osteoderm bone spur + emerald forearm carapace plate
    final elbowSpur = Iso3D.project(
      cx,
      cy,
      elbowLx - r * 0.16,
      pSide * r * 0.94,
      torsoZ0 + r * (0.60 + elbowLift),
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, shoulderPt, elbowPt, _gaiaBoneTan, 3.6);
    Iso3D.drawLineRound(canvas, elbowPt, elbowSpur, _gaiaIvory, 2.0);
    Iso3D.drawLineRound(canvas, elbowPt, wristPt, _gaiaIvory, 3.5);
    Iso3D.drawLineRound(
      canvas,
      Offset.lerp(elbowPt, wristPt, 0.25)!,
      wristPt,
      _gaiaEmerald,
      2.4,
    );
    Iso3D.fillCircle(canvas, wristPt, 2.4, _gaiaBoneTan);

    if (side < 0.0 || !hasUlt) {
      // 3 curved emerald-lime claws (`hero_gaia_solo.png`)
      final clawOrder = c >= 0.0
          ? const <double>[-0.11, 0.0, 0.11]
          : const <double>[0.11, 0.0, -0.11];
      for (final cOff in clawOrder) {
        final clawTip = Iso3D.project(
          cx,
          cy,
          wristLx + r * 0.34,
          pSide * r * 0.73 + cOff * r,
          torsoZ0 + r * (0.24 - cOff.abs() * 0.20),
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, wristPt, clawTip, _gaiaEmerald, 1.8);
        Iso3D.fillCircle(canvas, clawTip, 1.1, _gaiaLime);
      }
    }
  }

  /// State 3 — Fused Living Volcanic Symbiote Cannon (*Canhão Simbiótico "Coração de Gaia"*),
  /// with parallel twin bone-chitin barrels, pulsing amber-magma cardiac chamber & ivory ribs,
  /// ordered by true projected isometric depth (`wy = lx * s + ly * c`) across all 360°!
  static void _drawGaiaTitanSymbioticCannon3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double torsoZ0,
    required double visualTime,
    required int dpBase,
    required double c,
    required double s,
  }) {
    final recoil =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chWeaponRecoil) *
            0.08;
    final breath =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chChestBreath);
    final graftWrist = Iso3D.project(
      cx,
      cy,
      r * 0.36,
      r * 0.74,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    final heartPt = Iso3D.project(
      cx,
      cy,
      r * (0.80 - recoil),
      r * 0.66,
      torsoZ0 + r * 0.54,
      c,
      s,
    );

    // Parallel twin cylindrical bone-chitin barrels (`hero_gaia_supremo.png` & `ult_gaia_coracao_de_gaia.png`)
    void drawVolcanicTwinMuzzles() {
      final zOrder = const <double>[0.48, 0.65];
      for (final bz in zOrder) {
        final bStart = Iso3D.project(
          cx,
          cy,
          r * (0.86 - recoil),
          r * 0.64,
          torsoZ0 + r * bz,
          c,
          s,
        );
        final bMuz = Iso3D.project(
          cx,
          cy,
          r * (1.60 - recoil),
          r * 0.58,
          torsoZ0 + r * (bz + 0.06),
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, bStart, bMuz, _gaiaBoneTan, 3.8);
        Iso3D.drawLineRound(canvas, bStart, bMuz, _gaiaMagma, 1.5);
        Iso3D.fillCircle(canvas, bMuz, 2.4, _gaiaCarapaceDark);
        Iso3D.fillCircle(canvas, bMuz, 1.7, _gaiaLime);
        Iso3D.fillCircle(canvas, bMuz, 0.8, _gaiaAmber);
      }
    }

    if (s < 0.0) drawVolcanicTwinMuzzles();

    // Symbiotic root-tendons + pulsing amber-magma cardiac chamber + 3 curved bone-ivory rib arches
    Iso3D.drawLineRound(canvas, graftWrist, heartPt, _gaiaMagma, 4.8);
    Iso3D.drawLineRound(canvas, graftWrist, heartPt, _gaiaAmber, 2.2);
    Iso3D.drawDome3D(
      canvas,
      cx: heartPt.dx,
      cy: heartPt.dy,
      zBase: 0,
      radius: r * (0.24 + breath.abs() * 0.45),
      fullSphere: true,
      domeColor: _gaiaMagma,
      collarColor: _gaiaLime,
    );
    final ribOrder = s >= 0.0
        ? const <double>[0.52, 0.78, 1.04]
        : const <double>[1.04, 0.78, 0.52];
    for (final ribLx in ribOrder) {
      final ribIn = Iso3D.project(
        cx,
        cy,
        (ribLx - recoil) * r,
        r * 0.46,
        torsoZ0 + r * 0.74,
        c,
        s,
      );
      final ribCtrl = Iso3D.project(
        cx,
        cy,
        (ribLx + 0.06 - recoil) * r,
        r * 0.72,
        torsoZ0 + r * 0.82,
        c,
        s,
      );
      final ribOut = Iso3D.project(
        cx,
        cy,
        (ribLx - recoil) * r,
        r * 0.84,
        torsoZ0 + r * 0.34,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(ribIn.dx, ribIn.dy)
        ..quadraticBezierTo(ribCtrl.dx, ribCtrl.dy, ribOut.dx, ribOut.dy);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, _gaiaIvory, 1.9, round: true);
    }

    if (s >= 0.0) drawVolcanicTwinMuzzles();
  }

  /// Bespoke 3D volumetric sculpture for **Character 5 — Krag'Mora** (`hero_gaia`):
  /// 1) Grounded Bio-Sentient Titan driven by `GaiaFeralSkeletonRig` (`kragMoraBiped` DP)
  ///    with 3-segment osteoderm legs + 3 emerald claws, 4-vertebra reptilian tail, amber abdominal
  ///    plates, emerald chestplate with golden filaments & 3-TerraVein core, horned pauldrons & skull;
  /// 2) Anatomically coupled via 2-bone IK + DP (`kragMoraMounted`) onto *Behemoth Escama-Trovão*;
  /// 3) Fused with the twin-barrel *Canhão Simbiótico "Coração de Gaia"* (`hasUlt == true`), 360° Painter-sorted!
  static void _renderGaiaTitanHero3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    required bool drawGroundShadow,
  }) {
    final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
    final dpBase = GaiaFeralSkeletonRig.poseBase(
      mounted
          ? GaiaRigArchetype.kragMoraMounted
          : GaiaRigArchetype.kragMoraBiped,
      isMoving: _activeGaiaIsMoving,
      phase: phase,
    );
    final behDpBase = GaiaFeralSkeletonRig.poseBase(
      GaiaRigArchetype.behemothQuadruped,
      isMoving: _activeGaiaIsMoving,
      phase: phase,
    );

    final pelvisBobZ =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ) * r;
    final breath =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chChestBreath);
    final mountedGroundAlt = mounted ? r * 0.42 : 0.0;

    if (drawGroundShadow || !mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.38 : 2.12),
        depth: r * (mounted ? 2.02 : 1.88),
        altitudeZ: 0.0,
      );
    }

    if (abilityReady) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2.54,
          height: r * 2.54 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_gaiaEmerald, 0.65),
        2.0,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2.10,
          height: r * 2.10 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_gaiaLime, 0.54),
        1.3,
      );
      for (var k = 0; k < 4; k++) {
        final sa = visualTime + k * (math.pi * 0.5);
        final sx = cx + math.cos(sa) * r * 1.24;
        final sy = cy + math.sin(sa) * r * 1.24 * Iso3D.tiltY;
        Iso3D.fillCircle(
          canvas,
          Offset(sx, sy),
          1.7,
          k.isEven ? _gaiaLime : _gaiaSynapseCyan,
        );
      }
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final torsoZ0 =
        (mounted ? (mountedGroundAlt + r * 0.34) : (r * 0.42)) + pelvisBobZ;
    final torsoZ1 = torsoZ0 + r * 0.76;
    final behemothR = r * 1.02;
    // True camera-space depth (`wy`) of the right-arm forward Symbiote Cannon centroid (`lx = 1.10, ly = 0.62`):
    final cannonWy = 1.10 * s + 0.62 * c;

    void drawSoloOsteodermLeg(double side) {
      final isLeft = side < 0.0;
      final strideX = GaiaFeralSkeletonRig.at(
            dpBase,
            isLeft
                ? GaiaFeralSkeletonRig.chLeftLegStrideX
                : GaiaFeralSkeletonRig.chRightLegStrideX,
          ) *
          r;
      final liftZ = GaiaFeralSkeletonRig.at(
            dpBase,
            isLeft
                ? GaiaFeralSkeletonRig.chLeftLegLiftZ
                : GaiaFeralSkeletonRig.chRightLegLiftZ,
          ) *
          r;
      final kneeFlex = GaiaFeralSkeletonRig.at(
            dpBase,
            isLeft
                ? GaiaFeralSkeletonRig.chLeftKneeFlexZ
                : GaiaFeralSkeletonRig.chRightKneeFlexZ,
          ) *
          r;
      final clawSplay = GaiaFeralSkeletonRig.at(
        dpBase,
        isLeft
            ? GaiaFeralSkeletonRig.chLeftClawSplay
            : GaiaFeralSkeletonRig.chRightClawSplay,
      );

      final hipLz = torsoZ0 + r * 0.02;
      final footLx = strideX;
      final footLy = side * r * 0.38;
      final hip = Iso3D.project(cx, cy, 0, side * r * 0.30, hipLz, c, s);
      final knee = Iso3D.project(
        cx,
        cy,
        footLx * 0.55 + r * 0.14,
        side * r * 0.40,
        hipLz * 0.62 + kneeFlex * 0.55,
        c,
        s,
      );
      final ankle = Iso3D.project(
        cx,
        cy,
        footLx - r * 0.06,
        footLy * 0.96,
        liftZ + r * 0.12,
        c,
        s,
      );
      final foot = Iso3D.project(cx, cy, footLx + r * 0.04, footLy, liftZ, c, s);

      // Footpad + 3 emerald talons (`hero_gaia_solo.png`)
      Iso3D.fillCircle(canvas, foot, 2.7, Iso3D.shade(_gaiaBoneTan, 0.62));
      final toeOrder = c >= 0.0
          ? const <double>[-0.09, 0.0, 0.09]
          : const <double>[0.09, 0.0, -0.09];
      for (final tOff in toeOrder) {
        final clawTip = Iso3D.project(
          cx,
          cy,
          footLx + r * (0.20 + 0.04 * clawSplay),
          footLy + tOff * r * clawSplay,
          liftZ,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, foot, clawTip, _gaiaEmerald, 1.6);
        Iso3D.fillCircle(canvas, clawTip, 0.9, _gaiaLime);
      }

      // Sculpted ivory-beige osteoderm thigh plate -> knee horn -> shin plate
      Iso3D.drawLineRound(canvas, hip, knee, _gaiaBoneTan, 3.8);
      Iso3D.drawLineRound(canvas, hip, knee, _gaiaIvory, 1.9);
      Iso3D.drawLineRound(canvas, knee, ankle, _gaiaBoneTan, 3.2);
      Iso3D.drawLineRound(canvas, ankle, foot, _gaiaIvory, 2.8);
    }

    void drawMountedRiderLeg(double side) {
      final kneeOut =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chIkKneeOutY);
      final hip = Iso3D.project(
        cx,
        cy,
        -r * 0.04,
        side * r * 0.34,
        torsoZ0 + r * 0.02,
        c,
        s,
      );
      final knee = Iso3D.project(
        cx,
        cy,
        r * 0.14,
        side * r * (0.48 + kneeOut * 0.35),
        torsoZ0 - r * 0.12,
        c,
        s,
      );
      final stirrup = Iso3D.project(
        cx,
        cy,
        r * 0.12,
        side * r * 0.58,
        mountedGroundAlt + pelvisBobZ + r * 0.10,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hip, knee, _gaiaBoneTan, 3.4);
      Iso3D.drawLineRound(canvas, knee, stirrup, _gaiaIvory, 2.9);
      for (final cOff in const <double>[-0.06, 0.0, 0.06]) {
        final toe = Iso3D.project(
          cx,
          cy,
          r * 0.24,
          side * r * 0.60 + cOff * r,
          mountedGroundAlt + pelvisBobZ + r * 0.05,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, stirrup, toe, _gaiaEmerald, 1.3);
      }
    }

    if (mounted) {
      // 1. Behemoth tail (`s >= 0`), far flank, north-facing head (`s < 0`) & dorsal thunder-plates
      _drawGaiaBehemothBody3D(
        canvas,
        cx: cx,
        cy: cy,
        r: behemothR,
        yaw: yaw,
        walkPhase: walkPhase,
        visualTime: visualTime,
        ridden: true,
        drawNearFlankAndFront: false,
      );
      drawMountedRiderLeg(farSide);
      if (s >= 0.0) {
        // Coiled Krag'Mora tail resting atop the rear saddle (`hero_gaia_montado.png`)
        _drawGaiaTitanTail3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r * 0.72,
          torsoZ0: torsoZ0 + r * 0.08,
          dpBase: dpBase,
          c: c,
          s: s,
        );
      }
    } else {
      if (s >= 0.0) {
        _drawGaiaTitanTail3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          torsoZ0: torsoZ0,
          dpBase: dpBase,
          c: c,
          s: s,
        );
      }
      // Far-side osteoderm leg behind torso
      drawSoloOsteodermLeg(farSide);
    }

    // Receding Symbiote Cannon (`cannonWy < 0`) occluded behind Krag'Mora's torso/back!
    if (hasUlt && cannonWy < 0.0) {
      _drawGaiaTitanSymbioticCannon3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        torsoZ0: torsoZ0,
        visualTime: visualTime,
        dpBase: dpBase,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron & arm (occluded behind chest/back!)
    _drawGaiaTitanLimbSide3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      torsoZ0: torsoZ0,
      torsoZ1: torsoZ1,
      side: farSide,
      hasUlt: hasUlt,
      dpBase: dpBase,
      c: c,
      s: s,
    );

    // Beveled emerald-obsidian chitinous chestplate + golden filaments & 3-TerraVein core!
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.50,
      radiusTop: r * (0.65 + breath * 0.16),
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.94,
      stretchY: 1.10,
      wallColor: _gaiaCarapaceDark,
      roofColor: _gaiaCarapaceMid,
      rimColor: _gaiaEmerald,
    );
    if (s <= 0.12) {
      // Dorsal osteoderm bio-spines visible from back/side angles
      for (final dz in const <double>[0.30, 0.62]) {
        final spB = Iso3D.project(
          cx,
          cy,
          -r * 0.46,
          0,
          torsoZ0 + r * dz,
          c,
          s,
        );
        final spT = Iso3D.project(
          cx,
          cy,
          -r * 0.72,
          0,
          torsoZ0 + r * (dz + 0.16),
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, spB, spT, _gaiaLime, 2.1);
      }
    }
    if (s > 0.06) {
      // Segmented amber-orange abdominal plates + golden pectoral filaments + 3-TerraVein Heart!
      final frontScale = s.clamp(0.36, 1.0);
      for (var seg = 0; seg < 3; seg++) {
        final abdPt = Iso3D.project(
          cx,
          cy,
          r * 0.45,
          0,
          torsoZ0 + r * (0.10 + seg * 0.11),
          c,
          s,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: abdPt,
            width: r * (0.34 - seg * 0.03) * frontScale,
            height: r * 0.12,
          ),
          seg.isEven ? _gaiaMagma : _gaiaAmber,
        );
      }
      final corePt = Iso3D.project(
        cx,
        cy,
        r * 0.49,
        0,
        (torsoZ0 + torsoZ1) * 0.58,
        c,
        s,
      );
      // Lateral golden bio-filaments flanking the pectoral core (`hero_gaia_solo.png`)
      for (final side in const <double>[-0.24, 0.24]) {
        final filPt = Iso3D.project(
          cx,
          cy,
          r * 0.44,
          side * r,
          (torsoZ0 + torsoZ1) * 0.62,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, corePt, filPt, _gaiaAmber, 1.5);
      }
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: corePt,
          width: r * 0.36 * frontScale,
          height: r * 0.38,
        ),
        _gaiaAmber,
      );
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: corePt,
          width: r * 0.22 * frontScale,
          height: r * 0.24,
        ),
        _gaiaEmerald,
      );
      Iso3D.fillCircle(canvas, corePt, r * 0.07, _gaiaSynapseCyan);
    }

    if (!mounted) {
      // Near-side osteoderm leg overlaps lower waist cleanly
      drawSoloOsteodermLeg(nearSide);
      if (s < 0.0) {
        _drawGaiaTitanTail3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          torsoZ0: torsoZ0,
          dpBase: dpBase,
          c: c,
          s: s,
        );
      }
    }

    // Sculpted Fossil-Ivory Draconic Skull + emerald-tipped swept horns (`hero_gaia_solo.png`)
    final headPitchZ =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chHeadPitchZ) * r;
    final jawOpen =
        GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chJawOpen);
    final headZ = torsoZ1 + r * 0.02 + headPitchZ;
    final headPt = Iso3D.project(cx, cy, r * 0.12, 0, headZ, c, s);

    void drawSkullSnoutAndEyes() {
      final upperSnout =
          Iso3D.project(cx, cy, r * 0.52, 0, headZ + r * 0.10, c, s);
      final lowerJaw = Iso3D.project(
        cx,
        cy,
        r * 0.46,
        0,
        headZ - r * (0.04 + jawOpen * 0.08),
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, headPt, lowerJaw, _gaiaBoneTan, 2.5);
      Iso3D.drawLineRound(canvas, headPt, upperSnout, _gaiaIvory, 3.5);
      for (final side in <double>[farSide, nearSide]) {
        final cheekSpike = Iso3D.project(
          cx,
          cy,
          -r * 0.04,
          side * r * 0.28,
          headZ + r * 0.12,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, headPt, cheekSpike, _gaiaIvory, 1.7);
      }
      if (s >= -0.10) {
        for (final side in const <double>[-0.18, 0.18]) {
          final eye = Iso3D.project(
            cx,
            cy,
            r * 0.36,
            side * r,
            headZ + r * 0.22,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, eye, 1.5, _gaiaLime);
          Iso3D.fillCircle(canvas, eye, 0.8, _gaiaSynapseCyan);
        }
      }
    }

    void drawCrownHorns(double side) {
      final hBase = Iso3D.project(
        cx,
        cy,
        0,
        side * r * 0.24,
        headZ + r * 0.26,
        c,
        s,
      );
      final hMid = Iso3D.project(
        cx,
        cy,
        -r * 0.14,
        side * r * 0.50,
        headZ + r * 0.46,
        c,
        s,
      );
      final hTip = Iso3D.project(
        cx,
        cy,
        -r * 0.18,
        side * r * 0.58,
        headZ + r * 0.70,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hBase, hMid, _gaiaIvory, 2.8);
      Iso3D.drawLineRound(canvas, hMid, hTip, _gaiaEmerald, 2.3);
      Iso3D.fillCircle(canvas, hTip, 1.3, _gaiaLime);
    }

    drawCrownHorns(farSide);
    if (s < 0.0) drawSkullSnoutAndEyes();
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.34,
      fullSphere: true,
      domeColor: _gaiaIvory,
    );
    if (s >= 0.0) drawSkullSnoutAndEyes();
    drawCrownHorns(nearSide);

    if (mounted) {
      // Near-side Behemoth flank + Krag'Mora near leg in exact DP synchronization
      _drawGaiaBehemothNearFlank3D(
        canvas,
        cx: cx,
        cy: cy,
        r: behemothR,
        yaw: yaw,
        behDpBase: behDpBase,
        c: c,
        s: s,
      );
      drawMountedRiderLeg(nearSide);
      if (s >= 0.0) {
        _drawGaiaBehemothHead3D(
          canvas,
          cx: cx,
          cy: cy,
          r: behemothR,
          yaw: yaw,
          dpBase: behDpBase,
          c: c,
          s: s,
        );
      }
    }

    // Near-side pauldron & upper arm (strictly in front of torso!)
    _drawGaiaTitanLimbSide3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      torsoZ0: torsoZ0,
      torsoZ1: torsoZ1,
      side: nearSide,
      hasUlt: hasUlt,
      dpBase: dpBase,
      c: c,
      s: s,
    );

    // Forward-facing Symbiote Cannon (`cannonWy >= 0`) strictly in front of torso & Behemoth!
    if (hasUlt && cannonWy >= 0.0) {
      _drawGaiaTitanSymbioticCannon3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        torsoZ0: torsoZ0,
        visualTime: visualTime,
        dpBase: dpBase,
        c: c,
        s: s,
      );
    }

    // Levitating Bioelectric Telepathic Halo above Krag'Mora's horns
    final crownZ = headZ + r * 0.62 + math.sin(visualTime) * 0.8;
    final crownCenter = Iso3D.project(cx, cy, r * 0.02, 0, crownZ, c, s);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * 0.88,
        height: r * 0.88 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(_gaiaSynapseCyan, 0.86),
      1.5,
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * 0.62,
        height: r * 0.62 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(_gaiaLime, 0.82),
      1.1,
    );
    for (var k = 0; k < 3; k++) {
      final ka = yaw + visualTime + k * (2.0 * math.pi / 3.0);
      final px = crownCenter.dx + math.cos(ka) * r * 0.43;
      final py = crownCenter.dy + math.sin(ka) * r * 0.43 * Iso3D.tiltY;
      Iso3D.fillCircle(
        canvas,
        Offset(px, py),
        1.6,
        k == 0 ? _gaiaAmber : _gaiaEmerald,
      );
    }

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.36,
        radius: r * (mounted ? 1.48 : 1.46),
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
      );
    }
  }

  /// Draws a true 4D Tesseract Hypercube (outer 3D cube + inner 3D cube + 8 diagonal
  /// 4D projection struts) faithful to `01_axiom_0_estado_solo.png` & `14_str_crystal_axiom`.
  static void _drawAxiomTesseract4D3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zCenter,
    required double outerHalf,
    required double spinYaw,
  }) {
    final c = math.cos(spinYaw);
    final s = math.sin(spinYaw);
    final innerHalf = outerHalf * 0.52;

    // Inner incandescent cyan core cube
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: spinYaw,
      zBottom: zCenter - innerHalf,
      zTop: zCenter + innerHalf,
      halfLenX: innerHalf,
      halfWidY: innerHalf,
      baseColor: Iso3D.withAlpha(_axiomQuantumCyan, 0.76),
      topColor: Colors.white,
      rimColor: _axiomMirror,
      strokeWidth: 0.9,
    );

    // Outer translucent cyan-chrome frame + 8 4D vertex struts
    for (final sx in const <double>[-1.0, 1.0]) {
      for (final sy in const <double>[-1.0, 1.0]) {
        for (final sz in const <double>[-1.0, 1.0]) {
          final pIn = Iso3D.project(
            cx,
            cy,
            sx * innerHalf,
            sy * innerHalf,
            zCenter + sz * innerHalf,
            c,
            s,
          );
          final pOut = Iso3D.project(
            cx,
            cy,
            sx * outerHalf,
            sy * outerHalf,
            zCenter + sz * outerHalf,
            c,
            s,
          );
          Iso3D.drawLineRound(
            canvas,
            pIn,
            pOut,
            Iso3D.withAlpha(_axiomGlow, 0.92),
            1.1,
          );
        }
      }
    }

    // 12 outer cube wireframe edges
    for (final sz in const <double>[-1.0, 1.0]) {
      final p0 = Iso3D.project(
        cx,
        cy,
        -outerHalf,
        -outerHalf,
        zCenter + sz * outerHalf,
        c,
        s,
      );
      final p1 = Iso3D.project(
        cx,
        cy,
        outerHalf,
        -outerHalf,
        zCenter + sz * outerHalf,
        c,
        s,
      );
      final p2 = Iso3D.project(
        cx,
        cy,
        outerHalf,
        outerHalf,
        zCenter + sz * outerHalf,
        c,
        s,
      );
      final p3 = Iso3D.project(
        cx,
        cy,
        -outerHalf,
        outerHalf,
        zCenter + sz * outerHalf,
        c,
        s,
      );
      final edgeCol = sz > 0 ? _axiomMirror : _axiomCyan;
      Iso3D.drawLineRound(canvas, p0, p1, edgeCol, 1.3);
      Iso3D.drawLineRound(canvas, p1, p2, edgeCol, 1.3);
      Iso3D.drawLineRound(canvas, p2, p3, edgeCol, 1.3);
      Iso3D.drawLineRound(canvas, p3, p0, edgeCol, 1.3);
    }
    for (final sx in const <double>[-1.0, 1.0]) {
      for (final sy in const <double>[-1.0, 1.0]) {
        final bPt = Iso3D.project(
          cx,
          cy,
          sx * outerHalf,
          sy * outerHalf,
          zCenter - outerHalf,
          c,
          s,
        );
        final tPt = Iso3D.project(
          cx,
          cy,
          sx * outerHalf,
          sy * outerHalf,
          zCenter + outerHalf,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, bPt, tPt, _axiomCyan, 1.25);
      }
    }
  }

  static void _drawAxiomSteedRearVectorFins3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    // Swept horizontal stabilizers + upturned winglets (`05_mnt_axiom_corcel_mag_lev_tesseract.png`)
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final finRoot = Iso3D.project(
        cx,
        cy,
        -r * 0.56,
        side * r * 0.22,
        alt + r * 0.30,
        c,
        s,
      );
      final finMid = Iso3D.project(
        cx,
        cy,
        -r * 0.94,
        side * r * 0.86,
        alt + r * 0.28,
        c,
        s,
      );
      final finTrail = Iso3D.project(
        cx,
        cy,
        -r * 1.04,
        side * r * 0.24,
        alt + r * 0.24,
        c,
        s,
      );
      final wingletTip = Iso3D.project(
        cx,
        cy,
        -r * 1.12,
        side * r * 0.98,
        alt + r * 0.58,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(finRoot.dx, finRoot.dy)
        ..lineTo(finMid.dx, finMid.dy)
        ..lineTo(finTrail.dx, finTrail.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomChrome);
      Iso3D.drawLineRound(canvas, finRoot, finMid, _axiomQuantumCyan, 1.4);
      Iso3D.drawLineRound(canvas, finMid, wingletTip, _axiomSlate, 2.4);
      Iso3D.drawLineRound(canvas, finMid, wingletTip, _axiomMirror, 1.2);
    }

    // Central dorsal vertical tail fin + rear cyan laser telemetry antenna
    final vRootF = Iso3D.project(cx, cy, -r * 0.58, 0, alt + r * 0.42, c, s);
    final vRootR = Iso3D.project(cx, cy, -r * 1.02, 0, alt + r * 0.36, c, s);
    final vTip = Iso3D.project(cx, cy, -r * 0.96, 0, alt + r * 0.78, c, s);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(vRootF.dx, vRootF.dy)
      ..lineTo(vRootR.dx, vRootR.dy)
      ..lineTo(vTip.dx, vTip.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomSlate);
    Iso3D.drawLineRound(canvas, vRootF, vTip, _axiomMirror, 1.4);
    final antTip = Iso3D.project(cx, cy, -r * 1.38, 0, alt + r * 0.92, c, s);
    Iso3D.drawLineRound(canvas, vTip, antTip, _axiomQuantumCyan, 1.5);
    Iso3D.fillCircle(canvas, antTip, 1.6, Colors.white);
  }

  static void _drawAxiomSteedHeadNeck3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double c,
    required double s,
  }) {
    // Handlebar / neural steering yoke behind armored aerospace equine prow
    for (final side in const <double>[-0.24, 0.24]) {
      final yokeBase =
          Iso3D.project(cx, cy, r * 0.34, side * r * 0.55, alt + r * 0.46, c, s);
      final yokeGrip =
          Iso3D.project(cx, cy, r * 0.30, side * r, alt + r * 0.54, c, s);
      Iso3D.drawLineRound(canvas, yokeBase, yokeGrip, _axiomAbyss, 2.6);
      Iso3D.fillCircle(canvas, yokeGrip, 1.5, _axiomCyan);
    }

    // Arched chrome-silver aerospace equine prow (`05_mnt_axiom_corcel_mag_lev_tesseract.png`)
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: r * 0.68,
      zBottom: alt + r * 0.22,
      zTop: alt + r * 0.64,
      halfLenX: r * 0.34,
      halfWidY: r * 0.26,
      topTaper: 0.76,
      baseColor: _axiomSlate,
      topColor: _axiomMirror,
      rimColor: _axiomChrome,
    );
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: r * 1.06,
      zBottom: alt + r * 0.08,
      zTop: alt + r * 0.48,
      halfLenX: r * 0.26,
      halfWidY: r * 0.20,
      topTaper: 0.70,
      baseColor: _axiomTitanium,
      topColor: _axiomChrome,
      rimColor: _axiomCyan,
    );

    // Lateral cyan cheek seams & lower front optical slit
    for (final side in const <double>[-0.22, 0.22]) {
      final seam0 =
          Iso3D.project(cx, cy, r * 0.66, side * r, alt + r * 0.52, c, s);
      final seam1 =
          Iso3D.project(cx, cy, r * 1.12, side * r * 0.85, alt + r * 0.28, c, s);
      Iso3D.drawLineRound(canvas, seam0, seam1, _axiomQuantumCyan, 1.4);
    }
    if (s >= -0.25) {
      final visorPt =
          Iso3D.project(cx, cy, r * 1.31, 0, alt + r * 0.18, c, s);
      Iso3D.fillCircle(canvas, visorPt, 2.3, _axiomQuantumCyan);
      Iso3D.fillCircle(canvas, visorPt, 1.1, Colors.white);
    }
  }

  /// Draws one lateral pylon + large external cylindrical Mag-Lev Nacelle
  /// (with front cyan intake ring, side quantum runes & rear ionic jet plume).
  static void _drawAxiomSteedFlank3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double side,
    required double thrustPulse,
    required double c,
    required double s,
  }) {
    // Swept lateral structural pylon connecting fuselage to external nacelle
    final pylIn = Iso3D.project(
      cx,
      cy,
      r * 0.14,
      side * r * 0.36,
      alt + r * 0.24,
      c,
      s,
    );
    final pylOut = Iso3D.project(
      cx,
      cy,
      r * 0.10,
      side * r * 0.84,
      alt + r * 0.14,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, pylIn, pylOut, _axiomTitanium, 6.2);
    Iso3D.drawLineRound(canvas, pylIn, pylOut, _axiomChrome, 3.4);

    final nacRear = Iso3D.project(
      cx,
      cy,
      -r * 0.58,
      side * r * 0.90,
      alt + r * 0.12,
      c,
      s,
    );
    final nacFront = Iso3D.project(
      cx,
      cy,
      r * 0.72,
      side * r * 0.90,
      alt + r * 0.12,
      c,
      s,
    );
    final plumeEnd = Iso3D.project(
      cx,
      cy,
      -r * (1.10 + 0.28 * thrustPulse),
      side * r * 0.90,
      alt + r * 0.12,
      c,
      s,
    );

    void drawPlume() {
      Iso3D.drawLineRound(
        canvas,
        nacRear,
        plumeEnd,
        Iso3D.withAlpha(_axiomQuantumCyan, 0.45),
        5.6,
      );
      Iso3D.drawLineRound(canvas, nacRear, plumeEnd, _axiomGlow, 2.8);
      Iso3D.fillCircle(canvas, nacRear, 2.0, Colors.white);
    }

    if (s >= 0.0) drawPlume();

    // Cylindrical chrome-titanium nacelle body + cyan telemetry strip + front intake glow
    Iso3D.drawLineRound(canvas, nacRear, nacFront, _axiomAbyss, 7.6);
    Iso3D.drawLineRound(canvas, nacRear, nacFront, _axiomChrome, 5.2);
    Iso3D.drawLineRound(
      canvas,
      Offset(
        nacRear.dx * 0.72 + nacFront.dx * 0.28,
        nacRear.dy * 0.72 + nacFront.dy * 0.28 - 1.2,
      ),
      Offset(
        nacRear.dx * 0.28 + nacFront.dx * 0.72,
        nacRear.dy * 0.28 + nacFront.dy * 0.72 - 1.2,
      ),
      _axiomMirror,
      1.8,
    );
    final runeA = Iso3D.project(
      cx,
      cy,
      -r * 0.26,
      side * r * 0.98,
      alt + r * 0.12,
      c,
      s,
    );
    final runeB = Iso3D.project(
      cx,
      cy,
      r * 0.34,
      side * r * 0.98,
      alt + r * 0.12,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, runeA, runeB, _axiomQuantumCyan, 1.35);

    // Front circular cyan intake turbine
    Iso3D.fillCircle(canvas, nacFront, 3.2, _axiomChrome);
    Iso3D.fillCircle(canvas, nacFront, 2.1, _axiomQuantumCyan);
    Iso3D.fillCircle(canvas, nacFront, 0.95, Colors.white);

    if (s < 0.0) drawPlume();
  }

  /// Shared bespoke 3D sculpture of `mnt_axiom` (*Corcel Mag-Lev Tesseract* —
  /// `05_mnt_axiom_corcel_mag_lev_tesseract.png`), driven by `AxiomSkeletalRig` (`O(1)` DP)
  /// and 360° Painter-sorted (`sin(yaw)` & `cos(yaw)`) both standalone and beneath AXIOM-0!
  static void _drawAxiomTesseractSteedBody3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double visualTime,
    required bool ridden,
    bool drawHeadNeck = true,
  }) {
    final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
    final thrustPulse = AxiomSkeletalRig.dpNacelleThrustPulse[pIdx];
    final effAlt = alt + AxiomSkeletalRig.dpMagLevHoverZ[pIdx] * r * 0.22;

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    if (s >= 0.0) {
      _drawAxiomSteedRearVectorFins3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: effAlt,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawAxiomSteedHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        alt: effAlt,
        c: c,
        s: s,
      );
    }

    // Far-side external cylindrical mag-lev nacelle + pylon (behind central fuselage)
    _drawAxiomSteedFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      alt: effAlt,
      side: farSide,
      thrustPulse: thrustPulse,
      c: c,
      s: s,
    );

    // Sculpted aerospace keel + rear chrome fairing + anatomical dark saddle with cyan trim
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.14,
      zBottom: effAlt + r * 0.04,
      zTop: effAlt + r * 0.30,
      halfLenX: r * 0.90,
      halfWidY: r * 0.32,
      topTaper: 0.92,
      baseColor: _axiomAbyss,
      topColor: _axiomTitanium,
      rimColor: _axiomQuantumCyan,
    );
    // Rear elevated silver spine behind saddle
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.56,
      zBottom: effAlt + r * 0.28,
      zTop: effAlt + r * 0.50,
      halfLenX: r * 0.44,
      halfWidY: r * 0.24,
      topTaper: 0.82,
      baseColor: _axiomSlate,
      topColor: _axiomMirror,
      rimColor: _axiomChrome,
    );
    // Anatomical recessed dark-titanium cockpit saddle + glowing cyan side conduits
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: r * 0.02,
      zBottom: effAlt + r * 0.24,
      zTop: effAlt + r * 0.38,
      halfLenX: r * 0.32,
      halfWidY: r * 0.24,
      topTaper: 0.88,
      baseColor: _axiomAbyss,
      topColor: _axiomTitanium,
      rimColor: _axiomCyan,
    );
    for (final side in const <double>[-0.31, 0.31]) {
      final c0 =
          Iso3D.project(cx, cy, -r * 0.62, side * r, effAlt + r * 0.20, c, s);
      final c1 =
          Iso3D.project(cx, cy, r * 0.22, side * r, effAlt + r * 0.12, c, s);
      Iso3D.drawLineRound(canvas, c0, c1, _axiomQuantumCyan, 1.5);
    }

    // Near-side external cylindrical mag-lev nacelle + pylon (in front of central fuselage)
    _drawAxiomSteedFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      alt: effAlt,
      side: nearSide,
      thrustPulse: thrustPulse,
      c: c,
      s: s,
    );

    if (s < 0.0) {
      _drawAxiomSteedRearVectorFins3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: effAlt,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawAxiomSteedHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        alt: effAlt,
        c: c,
        s: s,
      );
    }
  }

  /// Draws the 4 long diagonal dorsal quantum radiator fins (`01_axiom_0_estado_solo.png`):
  /// 2 blades per side, mirrored-chrome frame, dark abyssal core & continuous cyan quantum channel!
  static void _drawAxiomDemiurgeRadiatorMantle3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required AxiomPoseBuffer pose,
    required double baseAlt,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      for (var fin = 0; fin < 2; fin++) {
        final bIdx = side < 0
            ? (fin == 0
                ? AxiomSkeletalRig.bHeroFinUpperL
                : AxiomSkeletalRig.bHeroFinLowerL)
            : (fin == 0
                ? AxiomSkeletalRig.bHeroFinUpperR
                : AxiomSkeletalRig.bHeroFinLowerR);
        final rootX = pose.worldX[bIdx] * r;
        final rootY = pose.worldY[bIdx] * r;
        final rootZ = baseAlt + pose.worldZ[bIdx] * r;
        final lenBack = r * (fin == 0 ? 0.92 : 0.78);
        final outSpan = side * r * (fin == 0 ? 0.42 : 0.34);
        final dropZ = r * (fin == 0 ? 0.72 : 0.64);

        final topIn = Iso3D.project(cx, cy, rootX, rootY, rootZ + r * 0.08, c, s);
        final topOut = Iso3D.project(
          cx,
          cy,
          rootX - r * 0.14,
          rootY + side * r * 0.16,
          rootZ - r * 0.02,
          c,
          s,
        );
        final botOut = Iso3D.project(
          cx,
          cy,
          rootX - lenBack,
          rootY + outSpan,
          rootZ - dropZ,
          c,
          s,
        );
        final botIn = Iso3D.project(
          cx,
          cy,
          rootX - lenBack * 0.86,
          rootY + outSpan * 0.62,
          rootZ - dropZ - r * 0.08,
          c,
          s,
        );

        Iso3D.scratchPath
          ..reset()
          ..moveTo(topIn.dx, topIn.dy)
          ..lineTo(topOut.dx, topOut.dy)
          ..lineTo(botOut.dx, botOut.dy)
          ..lineTo(botIn.dx, botIn.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomSlate);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _axiomChrome, 1.2);

        // Continuous glowing cyan quantum channel down the middle of each radiator blade
        final chStart = Offset(
          (topIn.dx + topOut.dx) * 0.5,
          (topIn.dy + topOut.dy) * 0.5,
        );
        final chEnd = Offset(
          (botIn.dx + botOut.dx) * 0.5,
          (botIn.dy + botOut.dy) * 0.5,
        );
        Iso3D.drawLineRound(canvas, chStart, chEnd, _axiomAbyss, 2.4);
        Iso3D.drawLineRound(canvas, chStart, chEnd, _axiomQuantumCyan, 1.35);
      }
    }
  }

  /// Draws one sculpted silver pauldron + 3-joint robotic arm (`Shoulder -> Elbow -> Forearm -> Hand`)
  /// using FK Tree-DP solved coordinates from [pose].
  static void _drawAxiomDemiurgeArmSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double baseAlt,
    required AxiomPoseBuffer pose,
    required double side,
    required double c,
    required double s,
  }) {
    final isLeft = side < 0.0;
    final bSh = isLeft
        ? AxiomSkeletalRig.bHeroShoulderL
        : AxiomSkeletalRig.bHeroShoulderR;
    final bEl =
        isLeft ? AxiomSkeletalRig.bHeroElbowL : AxiomSkeletalRig.bHeroElbowR;
    final bWr =
        isLeft ? AxiomSkeletalRig.bHeroWristL : AxiomSkeletalRig.bHeroWristR;

    final shX = pose.worldX[bSh] * r;
    final shY = pose.worldY[bSh] * r;
    final shZ = baseAlt + pose.worldZ[bSh] * r;

    // Smooth sculpted beveled chrome-silver pauldron (`01_axiom_0_estado_solo.png`)
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: shX,
      by: shY,
      zBottom: shZ - r * 0.14,
      zTop: shZ + r * 0.16,
      halfLenX: r * 0.25,
      halfWidY: r * 0.20,
      topTaper: 0.78,
      baseColor: _axiomSlate,
      topColor: _axiomMirror,
      rimColor: _axiomChrome,
    );

    final shPt = Iso3D.project(cx, cy, shX, shY, shZ - r * 0.06, c, s);
    final elPt = Iso3D.project(
      cx,
      cy,
      pose.worldX[bEl] * r,
      pose.worldY[bEl] * r,
      baseAlt + pose.worldZ[bEl] * r,
      c,
      s,
    );
    final wrPt = Iso3D.project(
      cx,
      cy,
      pose.worldX[bWr] * r,
      pose.worldY[bWr] * r,
      baseAlt + pose.worldZ[bWr] * r,
      c,
      s,
    );

    // Upper bicep + dark titanium elbow servo + flared chrome forearm with cyan strip + robotic fist
    Iso3D.drawLineRound(canvas, shPt, elPt, _axiomAbyss, 3.6);
    Iso3D.drawLineRound(canvas, shPt, elPt, _axiomChrome, 2.1);
    Iso3D.fillCircle(canvas, elPt, 2.0, _axiomAbyss);
    Iso3D.drawLineRound(canvas, elPt, wrPt, _axiomSlate, 4.0);
    Iso3D.drawLineRound(canvas, elPt, wrPt, _axiomMirror, 2.3);
    Iso3D.drawLineRound(
      canvas,
      Offset(elPt.dx * 0.65 + wrPt.dx * 0.35, elPt.dy * 0.65 + wrPt.dy * 0.35),
      Offset(elPt.dx * 0.22 + wrPt.dx * 0.78, elPt.dy * 0.22 + wrPt.dy * 0.78),
      _axiomQuantumCyan,
      1.15,
    );
    Iso3D.fillCircle(canvas, wrPt, 2.3, _axiomAbyss);
    Iso3D.fillCircle(canvas, wrPt, 1.2, _axiomChrome);
  }

  /// Draws the colossal two-handed Event-Horizon Cannon *"Kronos-Null"* (`03_axiom_0_estado_supremo_kronos_null.png`):
  /// cylindrical rear breech drum, large luminous cyan collar ring, 4 parallel chrome-titanium
  /// accelerator rails around a central incandescent cyan energy rod, front collimator ring &
  /// spinning cyan Event-Horizon plasma vortex at the muzzle!
  static void _drawAxiomSupremoKronosCannon3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required AxiomPoseBuffer pose,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final breechLx = pose.worldX[AxiomSkeletalRig.bHeroAuxA] * r;
    final breechLy = pose.worldY[AxiomSkeletalRig.bHeroAuxA] * r;
    final breechLz = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroAuxA] * r;

    final collarLx = pose.worldX[AxiomSkeletalRig.bHeroAuxB] * r;
    final collarLy = pose.worldY[AxiomSkeletalRig.bHeroAuxB] * r;
    final collarLz = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroAuxB] * r;

    final muzLx = pose.worldX[AxiomSkeletalRig.bHeroAuxC] * r;
    final muzLy = pose.worldY[AxiomSkeletalRig.bHeroAuxC] * r;
    final muzLz = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroAuxC] * r;

    final breechPt = Iso3D.project(cx, cy, breechLx, breechLy, breechLz, c, s);
    final collarPt = Iso3D.project(cx, cy, collarLx, collarLy, collarLz, c, s);
    final muzPt = Iso3D.project(cx, cy, muzLx, muzLy, muzLz, c, s);
    final frontRingPt = Offset(
      collarPt.dx * 0.24 + muzPt.dx * 0.76,
      collarPt.dy * 0.24 + muzPt.dy * 0.76,
    );

    void drawMuzzleVortex() {
      // Spinning Event-Horizon plasma vortex ring (`03_axiom_0_estado_supremo_kronos_null.png`)
      canvas.save();
      canvas.translate(muzPt.dx, muzPt.dy);
      canvas.rotate(math.sin(visualTime) * 0.35);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 0.74,
          height: r * 0.56,
        ),
        Iso3D.withAlpha(_axiomQuantumCyan, 0.42),
        3.6,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 0.66,
          height: r * 0.50,
        ),
        _axiomGlow,
        1.7,
      );
      canvas.restore();
      Iso3D.fillCircle(canvas, muzPt, 3.0, _axiomQuantumCyan);
      Iso3D.fillCircle(canvas, muzPt, 1.5, Colors.white);
    }

    void drawFourRailsAndCore() {
      // Rear receiver / cylindrical breech drum
      Iso3D.drawLineRound(canvas, breechPt, collarPt, _axiomAbyss, 6.4);
      Iso3D.drawLineRound(canvas, breechPt, collarPt, _axiomSlate, 4.4);
      Iso3D.drawLineRound(
        canvas,
        Offset(breechPt.dx, breechPt.dy - 1.4),
        Offset(collarPt.dx, collarPt.dy - 1.4),
        _axiomChrome,
        1.8,
      );

      // Central incandescent cyan singularity beam rod
      Iso3D.drawLineRound(
        canvas,
        collarPt,
        muzPt,
        Iso3D.withAlpha(_axiomQuantumCyan, 0.55),
        4.2,
      );
      Iso3D.drawLineRound(canvas, collarPt, muzPt, Colors.white, 1.5);

      // 4 parallel titanium-chrome accelerator rails (`2x2` quad-rail cage)
      for (final dyOff in const <double>[-0.14, 0.14]) {
        for (final dzOff in const <double>[-0.13, 0.13]) {
          final r0 = Iso3D.project(
            cx,
            cy,
            collarLx,
            collarLy + dyOff * r,
            collarLz + dzOff * r,
            c,
            s,
          );
          final r1 = Iso3D.project(
            cx,
            cy,
            muzLx,
            muzLy + dyOff * r * 0.88,
            muzLz + dzOff * r * 0.88,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, r0, r1, _axiomAbyss, 2.5);
          Iso3D.drawLineRound(
            canvas,
            r0,
            r1,
            dzOff > 0 ? _axiomMirror : _axiomChrome,
            1.25,
          );
        }
      }

      // Front metallic muzzle collar ring + large glowing cyan chamber collar ring
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: frontRingPt,
          width: r * 0.44,
          height: r * 0.34,
        ),
        _axiomChrome,
        2.0,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: collarPt,
          width: r * 0.58,
          height: r * 0.44,
        ),
        _axiomQuantumCyan,
        2.3,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: collarPt,
          width: r * 0.48,
          height: r * 0.36,
        ),
        Colors.white,
        1.0,
      );
    }

    if (s < 0.0) {
      drawMuzzleVortex();
      drawFourRailsAndCore();
    } else {
      drawFourRailsAndCore();
      drawMuzzleVortex();
    }
  }

  /// Bespoke 3D volumetric model for **Character 2 — AXIOM-0** (`hero_axiom`, *O Demiurgo de Silício*),
  /// faithful to `01_axiom_0_estado_solo.png`, `02_axiom_0_estado_montado.png` &
  /// `03_axiom_0_estado_supremo_kronos_null.png`, solved in `O(1)` via `AxiomSkeletalRig.solvePoseDP`!
  static void _renderAxiomDemiurgeHero3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    required bool drawGroundShadow,
  }) {
    final baseAlt = mounted
        ? Iso3D.flyingHeroBaseAltitude + math.sin(visualTime) * 2.2
        : 0.0;

    if (drawGroundShadow || !mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.25 : 2.08),
        depth: r * (mounted ? 1.95 : 1.86),
        altitudeZ: baseAlt,
      );
    }

    if (abilityReady) {
      final auraY = cy - baseAlt * Iso3D.zScale;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.52,
          height: r * 2.52 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_axiomCyan, 0.66),
        1.9,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.06,
          height: r * 2.06 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_axiomChrome, 0.52),
        1.2,
      );
    }

    // Solve Level-2 Forward Kinematics Tree DP (`O(1)`, Zero-GC)
    final rigArch = hasUlt
        ? AxiomRigArchetype.heroSupremo
        : (mounted ? AxiomRigArchetype.heroMounted : AxiomRigArchetype.heroSolo);
    final pose = AxiomSkeletalRig.solvePoseDP(
      archetype: rigArch,
      visualTime: visualTime,
      walkPhase: walkPhase,
      isMoving: _activeAxiomIsMoving,
    );

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    // 1. Mount / Lower Body (360° Painter-sorted: far leg -> steed -> near leg)
    if (mounted) {
      final steedR = r * 1.04;
      final steedAlt = baseAlt - r * 0.16;
      _drawAxiomTesseractSteedBody3D(
        canvas,
        cx: cx,
        cy: cy,
        r: steedR,
        yaw: yaw,
        alt: steedAlt,
        visualTime: visualTime,
        ridden: true,
        drawHeadNeck: s < 0.0,
      );
      // Flexed rider legs resting on lateral mag-lev stirrups
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hipPt = Iso3D.project(
          cx,
          cy,
          -r * 0.04,
          side * r * 0.30,
          baseAlt + r * 0.42,
          c,
          s,
        );
        final kneePt = Iso3D.project(
          cx,
          cy,
          r * 0.24,
          side * r * 0.46,
          baseAlt + r * 0.30,
          c,
          s,
        );
        final bootPt = Iso3D.project(
          cx,
          cy,
          r * 0.14,
          side * r * 0.52,
          baseAlt + r * 0.08,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _axiomSlate, 3.8);
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _axiomChrome, 2.2);
        Iso3D.fillCircle(canvas, kneePt, 2.1, _axiomAbyss);
        Iso3D.drawLineRound(canvas, kneePt, bootPt, _axiomAbyss, 3.6);
        Iso3D.drawLineRound(canvas, kneePt, bootPt, _axiomMirror, 2.0);
        Iso3D.fillCircle(canvas, bootPt, 2.0, _axiomCyan);
      }
      if (s >= 0.0) {
        _drawAxiomSteedHeadNeck3D(
          canvas,
          cx: cx,
          cy: cy,
          r: steedR,
          yaw: yaw,
          alt: steedAlt,
          c: c,
          s: s,
        );
      }
    } else {
      // Grounded 3-segment robotic legs (`Thigh -> Dark Knee -> Flared Greave -> Bipartite Foot`)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final isLeft = side < 0.0;
        final bHip =
            isLeft ? AxiomSkeletalRig.bHeroHipL : AxiomSkeletalRig.bHeroHipR;
        final bKnee =
            isLeft ? AxiomSkeletalRig.bHeroKneeL : AxiomSkeletalRig.bHeroKneeR;
        final bAnk = isLeft
            ? AxiomSkeletalRig.bHeroAnkleL
            : AxiomSkeletalRig.bHeroAnkleR;

        final hipPt = Iso3D.project(
          cx,
          cy,
          pose.worldX[bHip] * r,
          pose.worldY[bHip] * r,
          baseAlt + pose.worldZ[bHip] * r,
          c,
          s,
        );
        final kneePt = Iso3D.project(
          cx,
          cy,
          pose.worldX[bKnee] * r,
          pose.worldY[bKnee] * r,
          baseAlt + pose.worldZ[bKnee] * r,
          c,
          s,
        );
        final ankX = pose.worldX[bAnk] * r;
        final ankY = pose.worldY[bAnk] * r;
        final ankZ = baseAlt + pose.worldZ[bAnk] * r;
        final ankPt = Iso3D.project(cx, cy, ankX, ankY, ankZ, c, s);
        final toeL = Iso3D.project(
          cx,
          cy,
          ankX + r * 0.16,
          ankY - r * 0.06,
          ankZ,
          c,
          s,
        );
        final toeR = Iso3D.project(
          cx,
          cy,
          ankX + r * 0.16,
          ankY + r * 0.06,
          ankZ,
          c,
          s,
        );
        final heelSpur = Iso3D.project(
          cx,
          cy,
          ankX - r * 0.12,
          ankY,
          ankZ + r * 0.02,
          c,
          s,
        );

        // Bipartite mechanical foot + heel stabilizer
        Iso3D.drawLineRound(canvas, ankPt, heelSpur, _axiomAbyss, 2.6);
        Iso3D.drawLineRound(canvas, ankPt, toeL, _axiomChrome, 2.2);
        Iso3D.drawLineRound(canvas, ankPt, toeR, _axiomChrome, 2.2);

        // Beveled thigh + dark knee joint + flared silver greave
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _axiomAbyss, 4.4);
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _axiomChrome, 2.6);
        Iso3D.fillCircle(canvas, kneePt, 2.3, _axiomAbyss);
        Iso3D.fillCircle(canvas, kneePt, 1.0, _axiomCyan);
        Iso3D.drawLineRound(canvas, kneePt, ankPt, _axiomSlate, 4.2);
        Iso3D.drawLineRound(canvas, kneePt, ankPt, _axiomMirror, 2.3);
      }
    }

    final pelZ = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroPelvis] * r;
    final thorZ = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroThorax] * r;
    final torsoZ0 = pelZ - r * 0.06;
    final torsoZ1 = thorZ + r * 0.24;

    if (s >= 0.0) {
      _drawAxiomDemiurgeRadiatorMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        pose: pose,
        baseAlt: baseAlt,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron & arm (occluded behind torso)
    _drawAxiomDemiurgeArmSide3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      baseAlt: baseAlt,
      pose: pose,
      side: farSide,
      c: c,
      s: s,
    );
    if (hasUlt && farSide > 0.0) {
      _drawAxiomSupremoKronosCannon3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        pose: pose,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Segmented abyssal-titanium pelvis & abdomen + beveled chrome-silver chestplate
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.38,
      radiusTop: r * 0.44,
      zBottom: torsoZ0,
      zTop: (torsoZ0 + torsoZ1) * 0.52,
      yaw: yaw,
      wallColor: _axiomAbyss,
      roofColor: _axiomTitanium,
      rimColor: _axiomSlate,
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 8,
      radiusBottom: r * 0.46,
      radiusTop: r * 0.58,
      zBottom: (torsoZ0 + torsoZ1) * 0.48,
      zTop: torsoZ1,
      yaw: yaw + math.pi * 0.125,
      stretchX: 0.90,
      stretchY: 1.08,
      wallColor: _axiomChrome,
      roofColor: _axiomMirror,
      rimColor: _axiomSlate,
    );

    // Incandescent Circular Singularity Core on sternum (`01_axiom_0_estado_solo.png`)
    if (s >= -0.08) {
      final corePt = Iso3D.project(
        cx,
        cy,
        pose.worldX[AxiomSkeletalRig.bHeroSingularityCore] * r,
        pose.worldY[AxiomSkeletalRig.bHeroSingularityCore] * r,
        baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroSingularityCore] * r,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, corePt, r * 0.23, _axiomAbyss);
      Iso3D.strokeCircle(canvas, corePt, r * 0.22, _axiomChrome, 1.3);
      Iso3D.fillCircle(canvas, corePt, r * 0.17, _axiomQuantumCyan);
      Iso3D.fillCircle(canvas, corePt, r * 0.10, Colors.white);
    }

    if (s < 0.0) {
      _drawAxiomDemiurgeRadiatorMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        pose: pose,
        baseAlt: baseAlt,
        c: c,
        s: s,
      );
    }

    // Faceted-rounded silver Demiurge helmet + dark chin/neck + sharp horizontal cyan visor
    final headX = pose.worldX[AxiomSkeletalRig.bHeroHead] * r;
    final headY = pose.worldY[AxiomSkeletalRig.bHeroHead] * r;
    final headZ = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroHead] * r - r * 0.14;
    final headScreen = Iso3D.project(cx, cy, headX, headY, 0, c, s);
    Iso3D.drawPrism3D(
      canvas,
      cx: headScreen.dx,
      cy: headScreen.dy,
      sides: 8,
      radiusBottom: r * 0.30,
      radiusTop: r * 0.28,
      zBottom: headZ,
      zTop: headZ + r * 0.38,
      yaw: yaw + math.pi / 8,
      wallColor: _axiomChrome,
      roofColor: _axiomMirror,
      rimColor: _axiomSlate,
    );
    Iso3D.drawDome3D(
      canvas,
      cx: headScreen.dx,
      cy: headScreen.dy,
      zBase: headZ + r * 0.34,
      radius: r * 0.25,
      domeColor: _axiomMirror,
    );
    if (s >= -0.10) {
      final visorL = Iso3D.project(
        cx,
        cy,
        headX + r * 0.28,
        headY - r * 0.17,
        headZ + r * 0.24,
        c,
        s,
      );
      final visorR = Iso3D.project(
        cx,
        cy,
        headX + r * 0.28,
        headY + r * 0.17,
        headZ + r * 0.24,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, visorL, visorR, _axiomAbyss, 3.0);
      Iso3D.drawLineRound(canvas, visorL, visorR, _axiomQuantumCyan, 1.9);
      Iso3D.drawLineRound(
        canvas,
        Offset(visorL.dx * 0.7 + visorR.dx * 0.3, visorL.dy * 0.7 + visorR.dy * 0.3),
        Offset(visorL.dx * 0.3 + visorR.dx * 0.7, visorL.dy * 0.3 + visorR.dy * 0.7),
        Colors.white,
        0.9,
      );
    }

    // Near-side pauldron, arm & two-handed Kronos-Null Supreme Cannon (in front of torso)
    _drawAxiomDemiurgeArmSide3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      baseAlt: baseAlt,
      pose: pose,
      side: nearSide,
      c: c,
      s: s,
    );
    if (hasUlt && nearSide > 0.0) {
      _drawAxiomSupremoKronosCannon3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        pose: pose,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Levitating 4D Tesseract Hypercube Halo (`01_axiom_0_estado_solo.png`):
    // Horizontal glowing cyan ring + vertical gyroscopic ring enclosing a true 4D Tesseract!
    final haloZ = baseAlt + pose.worldZ[AxiomSkeletalRig.bHeroHaloOuter] * r;
    final haloAnchor = Iso3D.project(
      cx,
      cy,
      pose.worldX[AxiomSkeletalRig.bHeroHaloOuter] * r,
      pose.worldY[AxiomSkeletalRig.bHeroHaloOuter] * r,
      0,
      c,
      s,
    );
    final haloScreen = Offset(haloAnchor.dx, haloAnchor.dy - haloZ * Iso3D.zScale);
    // Horizontal ring
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: haloScreen,
        width: r * 0.96,
        height: r * 0.96 * Iso3D.tiltY * 0.56,
      ),
      _axiomQuantumCyan,
      2.2,
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: haloScreen,
        width: r * 0.92,
        height: r * 0.92 * Iso3D.tiltY * 0.52,
      ),
      Colors.white,
      0.85,
    );
    // Vertical arched ring
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(haloScreen.dx, haloScreen.dy - r * 0.05),
        width: r * 0.58,
        height: r * 0.68,
      ),
      _axiomGlow,
      1.8,
    );
    // Inner 4D Tesseract Hypercube
    _drawAxiomTesseract4D3D(
      canvas,
      cx: haloAnchor.dx,
      cy: haloAnchor.dy,
      zCenter: haloZ + r * 0.04,
      outerHalf: r * 0.145,
      spinYaw: yaw + pose.localYaw[AxiomSkeletalRig.bHeroHaloTesseract],
    );

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.38,
        radius: r * 1.48,
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
      );
    }
  }

  static Offset _projectAstralDpJoint(
    double cx,
    double cy,
    double r,
    double baseAlt,
    AstralRigArchetype arch,
    int phaseQ,
    int boneIndex,
    double c,
    double s,
  ) {
    final lx =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, boneIndex, 0) *
            r;
    final ly =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, boneIndex, 1) *
            r;
    final lz = baseAlt +
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, boneIndex, 2) *
            r;
    return Iso3D.project(cx, cy, lx, ly, lz, c, s);
  }

  static void _drawAstralMantaWhipTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    const arch = AstralRigArchetype.celestialManta;
    final tRoot = Iso3D.project(cx, cy, -r * 0.56, 0, alt + r * 0.24, c, s);
    final t1 = _projectAstralDpJoint(
      cx,
      cy,
      r,
      alt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.mntTailNode1,
      c,
      s,
    );
    final t2 = _projectAstralDpJoint(
      cx,
      cy,
      r,
      alt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.mntTailNode2,
      c,
      s,
    );
    final t3 = _projectAstralDpJoint(
      cx,
      cy,
      r,
      alt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.mntTailNode3,
      c,
      s,
    );
    final tTip = _projectAstralDpJoint(
      cx,
      cy,
      r,
      alt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.mntTailTip,
      c,
      s,
    );

    // Paired bioluminescent cyan trailing tendrils at tail base (`05_mnt_alien`)
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (final side in <double>[farSide, -farSide]) {
      final f0 = Iso3D.project(
        cx,
        cy,
        -r * 0.58,
        side * r * 0.18,
        alt + r * 0.22,
        c,
        s,
      );
      final f1 = Iso3D.project(
        cx,
        cy,
        -r * 1.12,
        side * r * 0.48,
        alt + r * 0.28,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, f0, f1, _veyrWarpCyan, 1.3);
    }

    Iso3D.drawLineRound(canvas, tRoot, t1, _veyrIndigo, 3.6);
    Iso3D.drawLineRound(canvas, t1, t2, _veyrQuasarViolet, 2.9);
    Iso3D.drawLineRound(canvas, t2, t3, _veyrChromeShade, 2.2);
    Iso3D.drawLineRound(canvas, t3, tTip, _veyrWarpCyan, 2.4);
    Iso3D.drawLineRound(canvas, t3, tTip, Colors.white, 1.0);
    Iso3D.fillCircle(canvas, tTip, 2.0, _veyrWarpCyan);
    Iso3D.fillCircle(canvas, tTip, 0.95, Colors.white);
  }

  static void _drawAstralMantaCephalicHead3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final spineMid = Iso3D.project(cx, cy, r * 0.28, 0, alt + r * 0.34, c, s);
    final browPt = Iso3D.project(cx, cy, r * 0.92, 0, alt + r * 0.24, c, s);
    Iso3D.drawLineRound(canvas, spineMid, browPt, _veyrWarpCyan, 2.0);
    Iso3D.drawLineRound(canvas, spineMid, browPt, Colors.white, 0.85);

    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      // Silver-lavender cephalic horn lobes (`05_mnt_alien`)
      final hornBase = Iso3D.project(
        cx,
        cy,
        r * 0.78,
        side * r * 0.30,
        alt + r * 0.22,
        c,
        s,
      );
      final hornMid = Iso3D.project(
        cx,
        cy,
        r * 1.12,
        side * r * 0.38,
        alt + r * 0.19,
        c,
        s,
      );
      final hornTip = Iso3D.project(
        cx,
        cy,
        r * 1.28,
        side * r * 0.24,
        alt + r * 0.15,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hornBase, hornMid, _veyrChrome, 2.6);
      Iso3D.drawLineRound(canvas, hornMid, hornTip, _veyrQuasarViolet, 2.0);
      if (s >= -0.25) {
        // Double glowing cyan optic eyes per side (`05_mnt_alien`)
        final eyeOuter = Iso3D.project(
          cx,
          cy,
          r * 0.86,
          side * r * 0.34,
          alt + r * 0.26,
          c,
          s,
        );
        final eyeInner = Iso3D.project(
          cx,
          cy,
          r * 0.98,
          side * r * 0.24,
          alt + r * 0.24,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eyeOuter, 2.0, _veyrWarpCyan);
        Iso3D.fillCircle(canvas, eyeOuter, 0.95, Colors.white);
        Iso3D.fillCircle(canvas, eyeInner, 1.35, _veyrWarpCyan);
      }
    }
  }

  static void _drawAstralMantaWingFlank3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double side,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    const arch = AstralRigArchetype.celestialManta;
    final innerIdx = side < 0
        ? AstralSkeletalKinematicsDp.mntWingInnerL
        : AstralSkeletalKinematicsDp.mntWingInnerR;
    final midIdx = innerIdx + 1;
    final tipIdx = innerIdx + 2;

    final zInner =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, innerIdx, 2) * r;
    final zMid =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, midIdx, 2) * r;
    final zTip =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, tipIdx, 2) * r;

    final wFront = Iso3D.project(
      cx,
      cy,
      r * 0.72,
      side * r * 0.26,
      alt + r * 0.22,
      c,
      s,
    );
    final wLeadMid = Iso3D.project(
      cx,
      cy,
      r * 0.28,
      side * r * 1.02,
      alt + zMid,
      c,
      s,
    );
    final wTip = Iso3D.project(
      cx,
      cy,
      -r * 0.32,
      side * r * 1.68,
      alt + zTip,
      c,
      s,
    );
    final wTrailCurve = Iso3D.project(
      cx,
      cy,
      -r * 0.76,
      side * r * 1.06,
      alt + (zInner + zMid) * 0.46,
      c,
      s,
    );
    final wRear = Iso3D.project(
      cx,
      cy,
      -r * 0.62,
      side * r * 0.22,
      alt + r * 0.20,
      c,
      s,
    );

    // Nebula purple-magenta bio-astral membrane (`05_mnt_alien`)
    Iso3D.scratchPath
      ..reset()
      ..moveTo(wFront.dx, wFront.dy)
      ..quadraticBezierTo(wLeadMid.dx, wLeadMid.dy, wTip.dx, wTip.dy)
      ..quadraticBezierTo(wTrailCurve.dx, wTrailCurve.dy, wRear.dx, wRear.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_veyrIndigo, 0.92),
    );

    // Inner magenta nebula sheen patch
    final wMidIn = Iso3D.project(
      cx,
      cy,
      r * 0.06,
      side * r * 0.84,
      alt + zInner,
      c,
      s,
    );
    Iso3D.scratchPathB
      ..reset()
      ..moveTo(wFront.dx, wFront.dy)
      ..lineTo(wMidIn.dx, wMidIn.dy)
      ..lineTo(wTip.dx, wTip.dy)
      ..lineTo(wTrailCurve.dx, wTrailCurve.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPathB,
      Iso3D.withAlpha(_veyrQuasarViolet, 0.44),
    );

    // Leading edge chrome-lavender margin + cyan ventral gill-slits
    Iso3D.drawLineRound(canvas, wFront, wLeadMid, _veyrChromeShade, 2.2);
    Iso3D.drawLineRound(canvas, wLeadMid, wTip, _veyrMagenta, 1.8);
    for (var g = 1; g <= 4; g++) {
      final gt = g * 0.18;
      final gx = wFront.dx + (wLeadMid.dx - wFront.dx) * gt;
      final gy = wFront.dy + (wLeadMid.dy - wFront.dy) * gt + 1.4;
      Iso3D.fillCircle(canvas, Offset(gx, gy), 1.05, _veyrWarpCyan);
    }

    // 4 parallel curved bioluminescent cyan rib filaments sweeping across the wing (`05_mnt_alien`)
    for (var rib = 0; rib < 4; rib++) {
      final frac = 0.16 + rib * 0.22;
      final rStart = Iso3D.project(
        cx,
        cy,
        r * (0.52 - frac * 0.96),
        side * r * 0.24,
        alt + r * 0.26,
        c,
        s,
      );
      final rCtrl = Iso3D.project(
        cx,
        cy,
        r * (0.28 - frac * 0.82),
        side * r * (0.78 + rib * 0.08),
        alt + zMid,
        c,
        s,
      );
      final rEnd = Iso3D.project(
        cx,
        cy,
        -r * (0.14 + frac * 0.56),
        side * r * (1.48 - rib * 0.16),
        alt + (rib <= 1 ? zTip : zMid),
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(rStart.dx, rStart.dy)
        ..quadraticBezierTo(rCtrl.dx, rCtrl.dy, rEnd.dx, rEnd.dy);
      Iso3D.strokePath(
        canvas,
        Iso3D.scratchPath,
        _veyrWarpCyan,
        rib == 0 ? 1.55 : 1.2,
        round: true,
      );
      // Starlight speckle along nebula membrane
      Iso3D.fillCircle(
        canvas,
        Offset((rCtrl.dx + rEnd.dx) * 0.5, (rCtrl.dy + rEnd.dy) * 0.5 - 1.0),
        0.75,
        Colors.white70,
      );
    }
  }

  /// Shared bespoke 3D sculpture of `mnt_alien` (*Arraia Celeste Nebulosa-X*),
  /// 360° Painter-sorted (`sin(yaw)` & `cos(yaw)`) via `AstralSkeletalKinematicsDp`!
  static void _drawAstralMantaBody3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double visualTime,
    required bool ridden,
    bool drawCephalicHead = true,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);

    if (s >= 0.0) {
      _drawAstralMantaWhipTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    } else if (drawCephalicHead) {
      _drawAstralMantaCephalicHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    }

    // Far-side bio-astral crescent wing fin (behind dorsal spine)
    _drawAstralMantaWingFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: farSide,
      phaseQ: phaseQ,
      c: c,
      s: s,
    );

    // Sculpted dorsal spine carapace in indigo-lavender & cyan bio-nerve ridge
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.54,
      radiusTop: r * 0.36,
      zBottom: alt + r * 0.08,
      zTop: alt + r * 0.38,
      yaw: yaw,
      stretchX: 1.52,
      stretchY: 0.74,
      wallColor: _veyrObsidian,
      roofColor: _veyrIndigo,
      rimColor: _veyrWarpCyan,
    );

    if (ridden) {
      // Dorsal Neural Throne base & far-side chrome armrest (`02_zhakael_estado_montado`)
      Iso3D.drawPrism3D(
        canvas,
        cx: cx - r * 0.08 * c,
        cy: cy - r * 0.08 * s * Iso3D.tiltY,
        sides: 6,
        radiusBottom: r * 0.42,
        radiusTop: r * 0.36,
        zBottom: alt + r * 0.36,
        zTop: alt + r * 0.56,
        yaw: yaw,
        wallColor: _veyrObsidian,
        roofColor: _veyrChromeShade,
        rimColor: _veyrWarpCyan,
      );
    } else {
      // Dorsal bioluminescent spine crest along standalone Nebula-X (`05_mnt_alien`)
      for (var sp = 0; sp < 4; sp++) {
        final lx = r * (0.24 - sp * 0.22);
        final p0 = Iso3D.project(cx, cy, lx, 0, alt + r * 0.36, c, s);
        final p1 =
            Iso3D.project(cx, cy, lx - r * 0.08, 0, alt + r * 0.50, c, s);
        Iso3D.drawLineRound(canvas, p0, p1, _veyrWarpCyan, 1.9);
      }
    }

    // Near-side bio-astral crescent wing fin (in front of dorsal spine)
    _drawAstralMantaWingFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: nearSide,
      phaseQ: phaseQ,
      c: c,
      s: s,
    );

    if (s < 0.0) {
      _drawAstralMantaWhipTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    } else if (drawCephalicHead) {
      _drawAstralMantaCephalicHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    }
  }

  static void _drawAstralThroneBackrest3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required double c,
    required double s,
  }) {
    final bBotL =
        Iso3D.project(cx, cy, -r * 0.32, -r * 0.34, baseAlt + r * 0.32, c, s);
    final bBotR =
        Iso3D.project(cx, cy, -r * 0.32, r * 0.34, baseAlt + r * 0.32, c, s);
    final bTopR =
        Iso3D.project(cx, cy, -r * 0.42, r * 0.26, baseAlt + r * 1.32, c, s);
    final bApex =
        Iso3D.project(cx, cy, -r * 0.46, 0.0, baseAlt + r * 1.48, c, s);
    final bTopL =
        Iso3D.project(cx, cy, -r * 0.42, -r * 0.26, baseAlt + r * 1.32, c, s);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(bBotL.dx, bBotL.dy)
      ..lineTo(bBotR.dx, bBotR.dy)
      ..lineTo(bTopR.dx, bTopR.dy)
      ..quadraticBezierTo(bApex.dx, bApex.dy, bTopL.dx, bTopL.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrObsidian);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrChrome, 2.0, round: true);
  }

  static void _drawAstralThroneArmrest3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required double side,
    required double c,
    required double s,
  }) {
    final rearTop = Iso3D.project(
      cx,
      cy,
      -r * 0.30,
      side * r * 0.50,
      baseAlt + r * 0.88,
      c,
      s,
    );
    final midRest = Iso3D.project(
      cx,
      cy,
      r * 0.14,
      side * r * 0.54,
      baseAlt + r * 0.64,
      c,
      s,
    );
    final frontBase = Iso3D.project(
      cx,
      cy,
      r * 0.30,
      side * r * 0.48,
      baseAlt + r * 0.26,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rearTop, midRest, _veyrChrome, 3.3);
    Iso3D.drawLineRound(canvas, midRest, frontBase, _veyrChromeShade, 3.1);
    Iso3D.drawLineRound(canvas, rearTop, midRest, _veyrWarpCyan, 1.0);
  }

  static void _drawAstralHierarchMantle3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required AstralRigArchetype arch,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final mantleBone = side < 0
          ? AstralSkeletalKinematicsDp.heroMantleLeft
          : AstralSkeletalKinematicsDp.heroMantleRight;
      final clothNode = _projectAstralDpJoint(
        cx,
        cy,
        r,
        baseAlt,
        arch,
        phaseQ,
        mantleBone,
        c,
        s,
      );
      final mTopIn = Iso3D.project(
        cx,
        cy,
        -r * 0.20,
        side * r * 0.14,
        baseAlt + r * 1.04,
        c,
        s,
      );
      final mTopOut = Iso3D.project(
        cx,
        cy,
        -r * 0.26,
        side * r * 0.54,
        baseAlt + r * 0.96,
        c,
        s,
      );
      final mBotOut = Offset(
        clothNode.dx + (side * c) * r * 0.24,
        clothNode.dy + r * 0.62 * Iso3D.zScale,
      );
      final mBotIn = Iso3D.project(
        cx,
        cy,
        -r * 0.46,
        side * r * 0.14,
        baseAlt + r * 0.22,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(mTopIn.dx, mTopIn.dy)
        ..lineTo(mTopOut.dx, mTopOut.dy)
        ..lineTo(mBotOut.dx, mBotOut.dy)
        ..lineTo(mBotIn.dx, mBotIn.dy)
        ..close();
      Iso3D.fillPath(
        canvas,
        Iso3D.scratchPath,
        Iso3D.withAlpha(_veyrObsidian, 0.90),
      );
      Iso3D.drawLineRound(canvas, mTopOut, mBotOut, _veyrWarpCyan, 1.35);
      Iso3D.drawLineRound(canvas, mBotOut, mBotIn, _veyrQuasarViolet, 1.15);
    }
  }

  static void _drawAstralHierarchFrontStole3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double c,
    required double s,
  }) {
    // Central pointed loin-tabard + twin vertical cyan-trimmed ceremonial stole panels (`01`, `02`, `03`)
    final tabTopL =
        Iso3D.project(cx, cy, r * 0.36, -r * 0.16, torsoZ0 + r * 0.08, c, s);
    final tabTopR =
        Iso3D.project(cx, cy, r * 0.36, r * 0.16, torsoZ0 + r * 0.08, c, s);
    final tabTip =
        Iso3D.project(cx, cy, r * 0.40, 0.0, torsoZ0 - r * 0.32, c, s);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(tabTopL.dx, tabTopL.dy)
      ..lineTo(tabTopR.dx, tabTopR.dy)
      ..lineTo(tabTip.dx, tabTip.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrObsidian);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrWarpCyan, 1.15, round: true);

    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (final side in <double>[farSide, -farSide]) {
      final sTopIn = Iso3D.project(
        cx,
        cy,
        r * 0.34,
        side * r * 0.18,
        torsoZ1 - r * 0.08,
        c,
        s,
      );
      final sTopOut = Iso3D.project(
        cx,
        cy,
        r * 0.28,
        side * r * 0.42,
        torsoZ1 - r * 0.04,
        c,
        s,
      );
      final sBotOut = Iso3D.project(
        cx,
        cy,
        r * 0.32,
        side * r * 0.44,
        torsoZ0 - r * 0.20,
        c,
        s,
      );
      final sBotTip = Iso3D.project(
        cx,
        cy,
        r * 0.38,
        side * r * 0.26,
        torsoZ0 - r * 0.30,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(sTopIn.dx, sTopIn.dy)
        ..lineTo(sTopOut.dx, sTopOut.dy)
        ..lineTo(sBotOut.dx, sBotOut.dy)
        ..lineTo(sBotTip.dx, sBotTip.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrIndigo);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrWarpCyan, 1.2, round: true);
    }
  }

  static void _drawAstralDigitigradeLeg3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required AstralRigArchetype arch,
    required int phaseQ,
    required bool isLeft,
    required double c,
    required double s,
  }) {
    final hipBone = isLeft
        ? AstralSkeletalKinematicsDp.heroHipLeft
        : AstralSkeletalKinematicsDp.heroHipRight;
    final hip = _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, hipBone, c, s);
    final knee =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, hipBone + 1, c, s);
    final hock =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, hipBone + 2, c, s);
    final foot =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, hipBone + 3, c, s);

    // Thigh (`Coxa`) -> Reverse Shin (`Canela Reversa`) -> Tarsus (`Tarso`)
    Iso3D.drawLineRound(canvas, hip, knee, _veyrIndigo, 3.2);
    Iso3D.drawLineRound(canvas, knee, hock, _veyrChromeShade, 2.7);
    Iso3D.drawLineRound(canvas, hock, foot, _veyrIndigo, 2.5);
    Iso3D.fillCircle(canvas, knee, 1.35, _veyrWarpCyan);

    // 3 sharp silver-chrome digitigrade claws (`01_zhakael_estado_solo`)
    final footLx =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, hipBone + 3, 0);
    final footLy =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, hipBone + 3, 1);
    final footLz =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, hipBone + 3, 2);
    for (final clawIdx in const <int>[-1, 0, 1]) {
      final clawTip = Iso3D.project(
        cx,
        cy,
        (footLx + 0.14) * r,
        (footLy + clawIdx * 0.08) * r,
        baseAlt + (footLz - 0.08) * r,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, foot, clawTip, _veyrChrome, 1.45);
    }
  }

  static void _drawAstralHierarchLimbSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double baseAlt,
    required double torsoZ1,
    required double side,
    required AstralRigArchetype arch,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    // 1. Magnetically floating star-speckled Crescent Pauldron (`01`, `02`, `03`)
    final pauldronBone = side < 0
        ? AstralSkeletalKinematicsDp.heroPauldronLeft
        : AstralSkeletalKinematicsDp.heroPauldronRight;
    final pCenter =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, pauldronBone, c, s);
    final pLz =
        AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, pauldronBone, 2) *
            r;

    // Flared regal shoulder collar wing with bright cyan rim
    final collarIn = Iso3D.project(
      cx,
      cy,
      r * 0.10,
      side * r * 0.28,
      torsoZ1 + r * 0.06,
      c,
      s,
    );
    final collarOut = Iso3D.project(
      cx,
      cy,
      r * 0.04,
      side * r * 0.78,
      torsoZ1 + r * 0.16,
      c,
      s,
    );
    final collarBack = Iso3D.project(
      cx,
      cy,
      -r * 0.22,
      side * r * 0.56,
      torsoZ1 - r * 0.04,
      c,
      s,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(collarIn.dx, collarIn.dy)
      ..lineTo(collarOut.dx, collarOut.dy)
      ..lineTo(collarBack.dx, collarBack.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrIndigo);
    Iso3D.drawLineRound(canvas, collarIn, collarOut, _veyrWarpCyan, 1.7);

    // Upward-sweeping Crescent Blade hovering outside the shoulder
    final cresLow = Iso3D.project(
      cx,
      cy,
      r * 0.08,
      side * r * 0.72,
      baseAlt + pLz - r * 0.18,
      c,
      s,
    );
    final cresMidOut = Offset(
      pCenter.dx + (c * side) * r * 0.26,
      pCenter.dy + r * 0.04 * Iso3D.zScale,
    );
    final cresTip = Iso3D.project(
      cx,
      cy,
      -r * 0.08,
      side * r * 1.16,
      baseAlt + pLz + r * 0.36,
      c,
      s,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(cresLow.dx, cresLow.dy)
      ..quadraticBezierTo(
        cresMidOut.dx,
        cresMidOut.dy + 2.5,
        cresTip.dx,
        cresTip.dy,
      )
      ..quadraticBezierTo(
        pCenter.dx,
        pCenter.dy + 1.0,
        cresLow.dx,
        cresLow.dy,
      )
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrQuasarViolet);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrChrome, 1.5, round: true);
    Iso3D.fillCircle(canvas, cresTip, 1.25, Colors.white);

    // 2. Articulated 3-joint Psionic Arm (`Shoulder -> Elbow -> Cuff -> 4-Clawed Hand`)
    final shBone = side < 0
        ? AstralSkeletalKinematicsDp.heroShoulderLeft
        : AstralSkeletalKinematicsDp.heroShoulderRight;
    final shoulder =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, shBone, c, s);
    final elbow =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, shBone + 1, c, s);
    final hand =
        _projectAstralDpJoint(cx, cy, r, baseAlt, arch, phaseQ, shBone + 2, c, s);

    Iso3D.drawLineRound(canvas, shoulder, elbow, _veyrIndigo, 2.8);
    Iso3D.drawLineRound(canvas, elbow, hand, _veyrChromeShade, 2.5);
    // Cyan bracer cuff line along forearm
    final cuffMid = Offset(
      (elbow.dx + hand.dx) * 0.5,
      (elbow.dy + hand.dy) * 0.5,
    );
    Iso3D.drawLineRound(canvas, cuffMid, hand, _veyrWarpCyan, 1.35);

    // 4-clawed psionic hand
    for (var f = 0; f < 4; f++) {
      final fOff = (f - 1.5) * 1.4;
      Iso3D.drawLineRound(
        canvas,
        hand,
        Offset(hand.dx + fOff * 0.7, hand.dy + 2.6 + (f == 1 || f == 2 ? 0.8 : 0.0)),
        _veyrChrome,
        1.1,
      );
    }
  }

  static void _drawHeroSupremeQuasarScepter3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double baseAlt,
    required AstralRigArchetype arch,
    required int phaseQ,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final handPt = _projectAstralDpJoint(
      cx,
      cy,
      r,
      baseAlt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.heroHandRight,
      c,
      s,
    );
    final collarPt = _projectAstralDpJoint(
      cx,
      cy,
      r,
      baseAlt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.heroScepterCollar,
      c,
      s,
    );
    final crownPt = _projectAstralDpJoint(
      cx,
      cy,
      r,
      baseAlt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.heroScepterCrown,
      c,
      s,
    );

    // Extend shaft downward through right hand to conical pommel spike (`03_zhakael_estado_supremo`)
    final dxUp = crownPt.dx - handPt.dx;
    final dyUp = crownPt.dy - handPt.dy;
    final pommelButt = Offset(handPt.dx - dxUp * 0.66, handPt.dy - dyUp * 0.66);
    final buttSpike = Offset(handPt.dx - dxUp * 0.82, handPt.dy - dyUp * 0.82);
    final crownApex = Offset(crownPt.dx + dxUp * 0.34, crownPt.dy + dyUp * 0.34);

    // Segmented chrome-violet shaft + conical pommel spike
    Iso3D.drawLineRound(canvas, pommelButt, collarPt, _veyrIndigo, 3.6);
    Iso3D.drawLineRound(canvas, pommelButt, collarPt, _veyrChrome, 1.7);
    Iso3D.drawLineRound(canvas, pommelButt, buttSpike, _veyrChrome, 2.5);
    Iso3D.fillCircle(canvas, pommelButt, 2.2, _veyrChromeShade);

    // Median nodal ring above the grip (`03` & `09_ult_alien`)
    canvas.save();
    canvas.translate(collarPt.dx, collarPt.dy);
    canvas.rotate(math.atan2(dyUp, dxUp) + math.pi * 0.5);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.16),
      _veyrChrome,
      1.6,
    );
    canvas.restore();

    // 3 nested rotating gyroscopic rings surrounding the blazing Quasar Singularity!
    final ringR = r * 0.48;
    for (var k = 0; k < 3; k++) {
      final gBone = AstralSkeletalKinematicsDp.ultGyroOuter + k;
      final tilt = AstralSkeletalKinematicsDp.jointAtPhaseQ(
        AstralRigArchetype.quasarScepter,
        phaseQ,
        gBone,
        AstralSkeletalKinematicsDp.fRx,
      );
      final w = ringR * (2.0 - k * 0.32);
      final h = w * (k == 0 ? 0.82 : 0.48);
      canvas.save();
      canvas.translate(crownPt.dx, crownPt.dy);
      canvas.rotate(tilt + k * 0.65);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        k == 0
            ? _veyrChrome
            : (k == 1 ? _veyrWarpCyan : _veyrQuasarViolet),
        k == 0 ? 2.1 : 1.4,
      );
      canvas.restore();
    }

    // Focused apex emitter spike + glowing stellar singularity core
    Iso3D.drawLineRound(
      canvas,
      Offset(crownPt.dx + dxUp * 0.18, crownPt.dy + dyUp * 0.18),
      crownApex,
      _veyrChrome,
      2.6,
    );
    Iso3D.fillCircle(
      canvas,
      crownPt,
      r * 0.22,
      Iso3D.withAlpha(_veyrQuasarViolet, 0.72),
    );
    Iso3D.fillCircle(canvas, crownPt, r * 0.13, _veyrMagenta);
    Iso3D.fillCircle(canvas, crownPt, r * 0.075, Colors.white);
  }

  /// Bespoke 3D volumetric model for **Character 4 — Zha'Kael** (`hero_alien`, *Hierarca Estelar de Veyr*),
  /// powered by `AstralSkeletalKinematicsDp` (`O(1)` Tree-DP) and faithful to `Zha_Kael_personagem_e_tropas.jpg`:
  /// 1) **Estado Solo:** Psionic levitation above dimensional runic ring, 4-segment digitigrade legs with 3 claws,
  ///    obsidian-violet bipartite mantle & cyan-trimmed front ceremonial stole, Neutron-Star chest core,
  ///    floating crescent pauldrons, 4-clawed psionic hands, elongated Hierarch head & Triple Stellar Halo (`11h, 12h, 1h`);
  /// 2) **Estado Montado:** Seated imperially on the Dorsal Neural Throne (with high backrest & chrome armrests)
  ///    atop *Arraia Celeste Nebulosa-X* at `Iso3D.flyingHeroBaseAltitude`;
  /// 3) **Estado Supremo:** Wielding the monumental *Cetro de Quasar "Estrela de Veyr"* with 3 nested gyroscopic
  ///    rings and 360° Painter occlusion across all 32 `yawQ` angles!
  static void _renderAstralHierarchHero3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    required bool drawGroundShadow,
  }) {
    final arch = mounted
        ? AstralRigArchetype.hierarchMounted
        : AstralRigArchetype.hierarchSolo;
    final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(
      mounted ? visualTime : (walkPhase * 0.5 + visualTime * 0.5),
    );

    final psionicHover = mounted ? 0.0 : (1.6 + math.sin(visualTime) * 0.85);
    final baseAlt = mounted
        ? Iso3D.flyingHeroBaseAltitude + math.sin(visualTime) * 2.2
        : psionicHover;

    if (drawGroundShadow || !mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.25 : 2.02),
        depth: r * (mounted ? 1.92 : 1.80),
        altitudeZ: mounted ? baseAlt : 0.0,
      );
    }

    if (!mounted) {
      // Dimensional runic levitation ring on ground plane (`Z = 0`)
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 1.88,
          height: r * 1.88 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_veyrQuasarViolet, 0.56),
        1.4,
      );
      for (var k = 0; k < 4; k++) {
        final ra = visualTime * 0.5 + k * (math.pi * 0.5);
        Iso3D.fillCircle(
          canvas,
          Offset(
            cx + math.cos(ra) * r * 0.94,
            cy + math.sin(ra) * r * 0.94 * Iso3D.tiltY,
          ),
          1.4,
          k.isEven ? _veyrWarpCyan : _veyrMagenta,
        );
      }
    }

    if (abilityReady) {
      final auraY = cy - (mounted ? baseAlt : 0.0) * Iso3D.zScale;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.48,
          height: r * 2.48 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_veyrWarpCyan, 0.62),
        1.7,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.08,
          height: r * 2.08 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_veyrMagenta, 0.50),
        1.2,
      );
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    if (mounted) {
      final mantaR = r * 1.04;
      final mantaAlt = baseAlt - r * 0.16;
      _drawAstralMantaBody3D(
        canvas,
        cx: cx,
        cy: cy,
        r: mantaR,
        yaw: yaw,
        alt: mantaAlt,
        visualTime: visualTime,
        ridden: true,
        drawCephalicHead: s < 0.0,
      );
      if (s >= 0.0) {
        _drawAstralThroneBackrest3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          baseAlt: baseAlt,
          c: c,
          s: s,
        );
      }
      _drawAstralThroneArmrest3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        side: farSide,
        c: c,
        s: s,
      );
    }

    // 4-segment DP digitigrade legs (`farSide -> nearSide`)
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : nearSide;
      _drawAstralDigitigradeLeg3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        arch: arch,
        phaseQ: phaseQ,
        isLeft: side < 0.0,
        c: c,
        s: s,
      );
    }

    if (mounted && s >= 0.0) {
      _drawAstralMantaCephalicHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r * 1.04,
        alt: baseAlt - r * 0.16,
        phaseQ: AstralSkeletalKinematicsDp.quantizePhase(visualTime),
        c: c,
        s: s,
      );
    }

    final pelvisZ = baseAlt +
        AstralSkeletalKinematicsDp.jointAtPhaseQ(
              arch,
              phaseQ,
              AstralSkeletalKinematicsDp.heroPelvisRoot,
              2,
            ) *
            r;
    final torsoZ0 = pelvisZ - r * 0.04;
    final torsoZ1 = torsoZ0 + r * 0.74;

    // Exact 360° Painter depth of the right-hand Quasar Scepter (`wy = lx*s + ly*c`)
    final crownLx = AstralSkeletalKinematicsDp.jointAtPhaseQ(
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.heroScepterCrown,
      0,
    );
    final crownLy = AstralSkeletalKinematicsDp.jointAtPhaseQ(
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.heroScepterCrown,
      1,
    );
    final scepterBehindTorso = (crownLx * s + crownLy * c) < 0.0;

    if (hasUlt && scepterBehindTorso) {
      _drawHeroSupremeQuasarScepter3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        arch: arch,
        phaseQ: phaseQ,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    if (s >= 0.0) {
      _drawAstralHierarchMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        arch: arch,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    }

    // Far-side floating crescent pauldron & 4-clawed psionic arm (behind torso)
    _drawAstralHierarchLimbSide3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      baseAlt: baseAlt,
      torsoZ1: torsoZ1,
      side: farSide,
      arch: arch,
      phaseQ: phaseQ,
      c: c,
      s: s,
    );

    // Sculpted Hierarch cuirass + front cyan-trimmed ceremonial stole + Neutron-Star chest core
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.44,
      radiusTop: r * 0.58,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.88,
      stretchY: 1.06,
      wallColor: _veyrObsidian,
      roofColor: _veyrIndigo,
      rimColor: _veyrWarpCyan,
    );
    if (s >= -0.15) {
      _drawAstralHierarchFrontStole3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        c: c,
        s: s,
      );
      final corePulse = 0.88 + 0.12 * math.sin(visualTime * 2.0);
      final neutronPt = Iso3D.project(
        cx,
        cy,
        r * 0.44,
        0,
        (torsoZ0 + torsoZ1) * 0.56,
        c,
        s,
      );
      Iso3D.fillCircle(
        canvas,
        neutronPt,
        r * 0.25 * corePulse,
        Iso3D.withAlpha(_veyrQuasarViolet, 0.55),
      );
      Iso3D.fillCircle(canvas, neutronPt, r * 0.18 * corePulse, _veyrMagenta);
      Iso3D.fillCircle(
        canvas,
        neutronPt,
        r * 0.13 * corePulse,
        Iso3D.withAlpha(_veyrAmberIgnite, 0.52),
      );
      Iso3D.fillCircle(canvas, neutronPt, r * 0.10, _veyrQuasarCore);
      Iso3D.fillCircle(canvas, neutronPt, r * 0.065, _veyrNeutronWhite);
    }

    if (s < 0.0) {
      _drawAstralHierarchMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        arch: arch,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
      if (mounted) {
        _drawAstralThroneBackrest3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          baseAlt: baseAlt,
          c: c,
          s: s,
        );
      }
    }

    // Triple Concentric Stellar Halo with 3 upper radial star spikes (`11h`, `12h`, `1h`)!
    final headPt = _projectAstralDpJoint(
      cx,
      cy,
      r,
      baseAlt,
      arch,
      phaseQ,
      AstralSkeletalKinematicsDp.heroCraniumHead,
      c,
      s,
    );
    final haloCenter = Offset(headPt.dx, headPt.dy - r * 0.26 * Iso3D.zScale);

    void drawTripleStellarHalo() {
      // Soft violet-cyan cosmic corona behind rings
      Iso3D.fillCircle(
        canvas,
        haloCenter,
        r * 0.64,
        Iso3D.withAlpha(_veyrQuasarViolet, 0.22),
      );
      // Outer, middle, and inner concentric stellar halo rings (`01`, `02`, `03`)
      Iso3D.strokeCircle(canvas, haloCenter, r * 0.58, _veyrWarpCyan, 2.2);
      Iso3D.strokeCircle(canvas, haloCenter, r * 0.43, _veyrWarpCyan, 1.6);
      Iso3D.strokeCircle(
        canvas,
        haloCenter,
        r * 0.32,
        Iso3D.withAlpha(_veyrMagenta, 0.72),
        1.0,
      );
      // 3 iconic upper radial pointers (`11h`, `12h`, `1h`) + lateral star glints (`9h`, `3h`)
      for (final angDeg in const <double>[-180.0, -125.0, -90.0, -55.0, 0.0]) {
        final rad = angDeg * (math.pi / 180.0);
        final isTopThree = angDeg > -150.0 && angDeg < -30.0;
        final isNoon = angDeg == -90.0;
        final rIn = r * (isTopThree ? 0.43 : 0.56);
        final rOut = r * (isNoon ? 0.78 : (isTopThree ? 0.69 : 0.68));
        Iso3D.drawLineRound(
          canvas,
          Offset(
            haloCenter.dx + math.cos(rad) * rIn,
            haloCenter.dy + math.sin(rad) * rIn,
          ),
          Offset(
            haloCenter.dx + math.cos(rad) * rOut,
            haloCenter.dy + math.sin(rad) * rOut,
          ),
          isNoon ? Colors.white : _veyrWarpCyan,
          isNoon ? 2.0 : 1.4,
        );
      }
    }

    // Draw halo behind head when facing forward (`s >= 0`), in front when viewed from rear (`s < 0`)
    if (s >= 0.0) drawTripleStellarHalo();

    // Elongated lavender-chrome Hierarch cranium + swept lateral horn-crests + cyan eyes!
    final headZ = baseAlt +
        AstralSkeletalKinematicsDp.jointAtPhaseQ(
              arch,
              phaseQ,
              AstralSkeletalKinematicsDp.heroCraniumHead,
              2,
            ) *
            r;
    // Far horn-crest
    final hornFarBase = Iso3D.project(
      cx,
      cy,
      r * 0.02,
      farSide * r * 0.24,
      headZ + r * 0.04,
      c,
      s,
    );
    final hornFarTip = Iso3D.project(
      cx,
      cy,
      -r * 0.14,
      farSide * r * 0.28,
      headZ + r * 0.36,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, hornFarBase, hornFarTip, _veyrChromeShade, 2.0);

    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy + r * 0.08,
      zBase: 0,
      radius: r * 0.31,
      fullSphere: true,
      domeColor: _veyrChrome,
      collarColor: _veyrQuasarViolet,
    );

    // Near horn-crest
    final hornNearBase = Iso3D.project(
      cx,
      cy,
      r * 0.02,
      nearSide * r * 0.24,
      headZ + r * 0.04,
      c,
      s,
    );
    final hornNearTip = Iso3D.project(
      cx,
      cy,
      -r * 0.14,
      nearSide * r * 0.28,
      headZ + r * 0.36,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, hornNearBase, hornNearTip, _veyrChrome, 2.1);

    if (s >= -0.08) {
      for (final eyeSide in const <double>[-0.14, 0.14]) {
        final eyePt = Iso3D.project(
          cx,
          cy,
          r * 0.32,
          eyeSide * r,
          headZ - r * 0.02,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eyePt, 1.65, _veyrWarpCyan);
        Iso3D.fillCircle(canvas, eyePt, 0.80, Colors.white);
      }
    }

    if (s < 0.0) drawTripleStellarHalo();

    if (mounted) {
      _drawAstralThroneArmrest3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        side: nearSide,
        c: c,
        s: s,
      );
    }

    // Near-side floating crescent pauldron & 4-clawed psionic arm (in front of torso)
    _drawAstralHierarchLimbSide3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      baseAlt: baseAlt,
      torsoZ1: torsoZ1,
      side: nearSide,
      arch: arch,
      phaseQ: phaseQ,
      c: c,
      s: s,
    );

    if (hasUlt && !scepterBehindTorso) {
      _drawHeroSupremeQuasarScepter3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        baseAlt: baseAlt,
        arch: arch,
        phaseQ: phaseQ,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.38,
        radius: r * 1.48,
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
      );
    }
  }

  static void _drawFenrirTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    final t0 = CyborgKinematicDpTable.projectBone3D(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirTail0,
      cx: cx,
      cy: cy,
      r: r,
      cosYaw: c,
      sinYaw: s,
    );
    final t1 = CyborgKinematicDpTable.projectBone3D(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirTail1,
      cx: cx,
      cy: cy,
      r: r,
      cosYaw: c,
      sinYaw: s,
    );
    final t2 = CyborgKinematicDpTable.projectBone3D(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirTail2,
      cx: cx,
      cy: cy,
      r: r,
      cosYaw: c,
      sinYaw: s,
    );
    final tUnder = Iso3D.project(
      cx,
      cy,
      CyborgKinematicDpTable.boneGx(
            CyborgRigId.fenrirMount,
            phaseQ,
            CyborgKinematicDpTable.bFenrirTail1,
          ) *
          r,
      CyborgKinematicDpTable.boneGy(
            CyborgRigId.fenrirMount,
            phaseQ,
            CyborgKinematicDpTable.bFenrirTail1,
          ) *
          r,
      (CyborgKinematicDpTable.boneGz(
                CyborgRigId.fenrirMount,
                phaseQ,
                CyborgKinematicDpTable.bFenrirTail1,
              ) -
              0.14) *
          r,
      c,
      s,
    );
    // Curved segmented chrome-lupine tail plates
    Iso3D.scratchPath
      ..reset()
      ..moveTo(t0.dx, t0.dy)
      ..quadraticBezierTo(t1.dx, t1.dy, t2.dx, t2.dy)
      ..lineTo(tUnder.dx, tUnder.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgTitaniumMid);
    Iso3D.drawLineRound(canvas, t0, t1, _cyborgChromeShade, 3.2);
    Iso3D.drawLineRound(canvas, t1, t2, _cyborgChrome, 2.3);
    Iso3D.fillCircle(canvas, t1, 1.4, _cyborgTitaniumDark);
  }

  static void _drawFenrirHeadNeck3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required int phaseQ,
    required double c,
    required double s,
  }) {
    final neckPt = CyborgKinematicDpTable.projectBone3D(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirNeck,
      cx: cx,
      cy: cy,
      r: r,
      cosYaw: c,
      sinYaw: s,
    );
    final skullPt = CyborgKinematicDpTable.projectBone3D(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirSkull,
      cx: cx,
      cy: cy,
      r: r,
      cosYaw: c,
      sinYaw: s,
    );
    final jawPt = CyborgKinematicDpTable.projectBone3D(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirMandible,
      cx: cx,
      cy: cy,
      r: r,
      cosYaw: c,
      sinYaw: s,
    );
    final snoutTip = Iso3D.project(cx, cy, r * 1.46, 0, r * 0.66, c, s);
    final throatGlow = Iso3D.project(cx, cy, r * 1.24, 0, r * 0.54, c, s);

    // Segmented armored lupine neck plates
    Iso3D.drawLineRound(canvas, neckPt, skullPt, _cyborgTitaniumDark, 5.4);
    Iso3D.drawLineRound(canvas, neckPt, skullPt, _cyborgChromeShade, 3.2);

    // Open articulated mandible + glowing orange furnace throat + metallic fangs!
    Iso3D.scratchPath
      ..reset()
      ..moveTo(skullPt.dx, skullPt.dy)
      ..lineTo(snoutTip.dx, snoutTip.dy)
      ..lineTo(jawPt.dx, jawPt.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgCrimson);
    Iso3D.fillCircle(canvas, throatGlow, r * 0.12, _cyborgAmber);
    Iso3D.fillCircle(canvas, throatGlow, r * 0.06, _cyborgSolarCore);
    Iso3D.drawLineRound(canvas, neckPt, jawPt, _cyborgChromeShade, 2.6);

    // Sharp metallic upper & lower fangs
    final fangUp = Iso3D.project(cx, cy, r * 1.38, 0, r * 0.56, c, s);
    final fangLow = Iso3D.project(cx, cy, r * 1.34, 0, r * 0.50, c, s);
    Iso3D.drawLineRound(canvas, snoutTip, fangUp, Colors.white, 1.3);
    Iso3D.drawLineRound(canvas, jawPt, fangLow, Colors.white, 1.2);

    // Beveled chrome lupine skull & snout bridge
    Iso3D.drawDome3D(
      canvas,
      cx: skullPt.dx,
      cy: skullPt.dy,
      zBase: 0,
      radius: r * 0.28,
      fullSphere: true,
      domeColor: _cyborgChromeShade,
      collarColor: _cyborgTitaniumDark,
    );
    Iso3D.drawLineRound(canvas, skullPt, snoutTip, _cyborgChrome, 3.4);
    Iso3D.fillCircle(canvas, snoutTip, 1.4, _cyborgTitaniumDark);

    // Pointed cyber-lupine chrome ears (far -> near)
    final farEar = c >= 0.0 ? -0.22 : 0.22;
    for (final side in <double>[farEar, -farEar]) {
      final eBase = Iso3D.project(cx, cy, r * 0.96, side * r, r * 0.88, c, s);
      final eTip =
          Iso3D.project(cx, cy, r * 0.80, side * r * 1.18, r * 1.16, c, s);
      final eBack =
          Iso3D.project(cx, cy, r * 0.84, side * r * 0.94, r * 0.86, c, s);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(eBase.dx, eBase.dy)
        ..lineTo(eTip.dx, eTip.dy)
        ..lineTo(eBack.dx, eBack.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgChrome);
      Iso3D.drawLineRound(canvas, eBase, eTip, _cyborgTitaniumDark, 1.1);
    }

    if (s >= -0.25) {
      for (final side in <double>[farEar * 0.78, -farEar * 0.78]) {
        final optic = Iso3D.project(cx, cy, r * 1.18, side * r, r * 0.78, c, s);
        Iso3D.fillCircle(canvas, optic, 1.6, _cyborgCrimson);
        Iso3D.fillCircle(canvas, optic, 0.8, _cyborgAmber);
      }
    }
  }

  /// Shared bespoke 3D sculpture of `mnt_cyborg` (*Lobo Blindado Fenrir-V8*, `isFlying: false`),
  /// driven by `CyborgKinematicDpTable` (`O(1)`) and depth-sorted across 360° yaw!
  static void _drawFenrirCyberWolf3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double walkPhase,
    required double visualTime,
    required bool ridden,
    bool drawHeadNeck = true,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final phaseQ = CyborgKinematicDpTable.quantizePhase(walkPhase);

    void drawWolfLegsAndExhaustSide(double side) {
      final isLeft = side < 0.0;
      final legRoots = isLeft
          ? const <int>[
              CyborgKinematicDpTable.bFenrirHipHL,
              CyborgKinematicDpTable.bFenrirShoulderFL,
            ]
          : const <int>[
              CyborgKinematicDpTable.bFenrirHipHR,
              CyborgKinematicDpTable.bFenrirShoulderFR,
            ];

      for (final rootBone in legRoots) {
        final hipPt = CyborgKinematicDpTable.projectBone3D(
          CyborgRigId.fenrirMount,
          phaseQ,
          rootBone,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final kneePt = CyborgKinematicDpTable.projectBone3D(
          CyborgRigId.fenrirMount,
          phaseQ,
          rootBone + 1,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final pawGx = CyborgKinematicDpTable.boneGx(
          CyborgRigId.fenrirMount,
          phaseQ,
          rootBone + 2,
        );
        final pawGy = CyborgKinematicDpTable.boneGy(
          CyborgRigId.fenrirMount,
          phaseQ,
          rootBone + 2,
        );
        final pawGz = CyborgKinematicDpTable.boneGz(
          CyborgRigId.fenrirMount,
          phaseQ,
          rootBone + 2,
        ).clamp(0.0, 0.25);
        final pawPt = Iso3D.project(
          cx,
          cy,
          pawGx * r,
          pawGy * r,
          pawGz * r,
          c,
          s,
        );

        // 3-segment mechanical leg + circular chrome shoulder/hip drum + 3 sharp claws!
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _cyborgChromeShade, 3.4);
        Iso3D.drawLineRound(canvas, kneePt, pawPt, _cyborgTitaniumMid, 2.8);
        Iso3D.fillCircle(canvas, kneePt, 1.9, _cyborgChrome);
        Iso3D.fillCircle(canvas, kneePt, 0.9, _cyborgCrimson);

        // Iconic circular chrome shoulder/hip drum from concept sheet
        Iso3D.fillCircle(canvas, hipPt, r * 0.20, _cyborgChromeShade);
        Iso3D.strokeCircle(canvas, hipPt, r * 0.20, _cyborgTitaniumDark, 1.0);
        Iso3D.strokeCircle(canvas, hipPt, r * 0.11, _cyborgCrimson, 1.1);

        // 3 sharp metallic claws per paw
        Iso3D.fillCircle(canvas, pawPt, 2.2, _cyborgTitaniumMid);
        for (final cOff in const <double>[-0.08, 0.0, 0.08]) {
          final clawTip = Iso3D.project(
            cx,
            cy,
            (pawGx + 0.19) * r,
            (pawGy + cOff) * r,
            pawGz * r * 0.5,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, pawPt, clawTip, _cyborgChrome, 1.3);
        }
      }

      // 4 angled chrome V8 exhaust pipes on this bank (total 8 pipes!)
      final exShift = ridden ? -0.22 : 0.0;
      for (var cyl = 0; cyl < 4; cyl++) {
        final exLx = (-0.38 + exShift + cyl * 0.18) * r;
        final headerBase = Iso3D.project(
          cx,
          cy,
          exLx,
          side * r * 0.24,
          r * 0.80,
          c,
          s,
        );
        final headerTip = Iso3D.project(
          cx,
          cy,
          exLx - r * 0.15,
          side * r * 0.56,
          r * 1.02,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, headerBase, headerTip, _cyborgTitaniumDark, 2.7);
        Iso3D.drawLineRound(canvas, headerBase, headerTip, _cyborgChrome, 1.8);
        Iso3D.fillCircle(canvas, headerTip, 1.2, _cyborgAmber);
      }
    }

    if (s >= 0.0) {
      _drawFenrirTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawFenrirHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    }

    // 1. Far-side cyber-lupine 3-segment legs & 4-pipe V8 bank
    drawWolfLegsAndExhaustSide(farSide);

    // 2. Armored lupine ribcage/thorax + glowing orange-red rectangular V8 dorsal block!
    final spineBob = CyborgKinematicDpTable.boneGz(
          CyborgRigId.fenrirMount,
          phaseQ,
          CyborgKinematicDpTable.bFenrirSpine,
        ) -
        0.52;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.06,
      zBottom: r * (0.34 + spineBob),
      zTop: r * (0.78 + spineBob),
      halfLenX: r * 0.86,
      halfWidY: r * 0.44,
      topTaper: 0.84,
      baseColor: _cyborgTitaniumDark,
      topColor: _cyborgChromeShade,
      rimColor: _cyborgChrome,
    );

    final v8Bx = ridden ? -r * 0.36 : -r * 0.10;
    final v8Pulse = CyborgKinematicDpTable.boneAux(
      CyborgRigId.fenrirMount,
      phaseQ,
      CyborgKinematicDpTable.bFenrirV8Block,
    );
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: v8Bx,
      zBottom: r * (0.78 + spineBob),
      zTop: r * (0.98 + spineBob),
      halfLenX: r * (ridden ? 0.28 : 0.34),
      halfWidY: r * 0.24,
      topTaper: 0.90,
      baseColor: _cyborgTitaniumMid,
      topColor: _cyborgAmber,
      rimColor: _cyborgCrimson,
    );
    // Glowing incandescent V8 intake grate bars on dorsal block
    final grateCenter = Iso3D.project(
      cx,
      cy,
      v8Bx,
      0,
      r * (0.99 + spineBob),
      c,
      s,
    );
    Iso3D.fillCircle(canvas, grateCenter, r * 0.13 * v8Pulse, _cyborgSolarCore);

    // 3. Near-side cyber-lupine 3-segment legs & 4-pipe V8 bank
    drawWolfLegsAndExhaustSide(nearSide);

    if (s < 0.0) {
      _drawFenrirTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawFenrirHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        phaseQ: phaseQ,
        c: c,
        s: s,
      );
    }
  }

  /// Renders Valéria Kross's **6 staggered War-Chrome & Crimson Dorsal Wing Blades (3 per wing)**
  /// + **2 Lower Hip Thrusters shooting conical Solar-Orange flames** via `CyborgKinematicDpTable` (`O(1)`).
  static void _drawChromeValkyrieWingsAndThrusters3D(
    Canvas canvas, {
    required CyborgRigId rigMode,
    required int phaseQ,
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final jetPulse = CyborgKinematicDpTable.boneAux(
      rigMode,
      phaseQ,
      CyborgKinematicDpTable.bHeroHipThrusterL,
    );
    final w0 = CyborgKinematicDpTable.boneAux(
      rigMode,
      phaseQ,
      CyborgKinematicDpTable.bHeroWingBladeL0,
    );
    final w1 = CyborgKinematicDpTable.boneAux(
      rigMode,
      phaseQ,
      CyborgKinematicDpTable.bHeroWingBladeL1,
    );
    final w2 = CyborgKinematicDpTable.boneAux(
      rigMode,
      phaseQ,
      CyborgKinematicDpTable.bHeroWingBladeL2,
    );

    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;

      // 1. Lower Hip Thruster Pod + Conical Solar-Orange / Yellow Flame Jet!
      final jetNozzle = Iso3D.project(
        cx,
        cy,
        -r * 0.24,
        side * r * 0.34,
        torsoZ0 + r * 0.14,
        c,
        s,
      );
      final jetFlameOuter = Iso3D.project(
        cx,
        cy,
        -r * 0.44,
        side * r * (0.64 + 0.06 * jetPulse),
        torsoZ0 - r * (0.34 * jetPulse),
        c,
        s,
      );
      final jetDir = jetFlameOuter - jetNozzle;
      final jetDist = jetDir.distance;
      final jPerp = jetDist > 0.5
          ? Offset(-jetDir.dy / jetDist, jetDir.dx / jetDist)
          : const Offset(1.0, 0.0);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(jetNozzle.dx + jPerp.dx * 2.3, jetNozzle.dy + jPerp.dy * 2.3)
        ..lineTo(jetFlameOuter.dx, jetFlameOuter.dy)
        ..lineTo(jetNozzle.dx - jPerp.dx * 2.3, jetNozzle.dy - jPerp.dy * 2.3)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgAmber);
      Iso3D.drawLineRound(
        canvas,
        jetNozzle,
        Offset(
          jetNozzle.dx * 0.35 + jetFlameOuter.dx * 0.65,
          jetNozzle.dy * 0.35 + jetFlameOuter.dy * 0.65,
        ),
        _cyborgSolarCore,
        1.7,
      );
      Iso3D.fillCircle(canvas, jetNozzle, 2.1, _cyborgTitaniumMid);
      Iso3D.fillCircle(canvas, jetNozzle, 1.0, _cyborgAmber);

      // 2. Mechanical Dorsal Wing Hinge Hub + 3 Staggered War-Chrome / Crimson Blades!
      final hubPt = Iso3D.project(
        cx,
        cy,
        -r * 0.22,
        side * r * 0.24,
        torsoZ1 - r * 0.10,
        c,
        s,
      );

      // Blade 0 (Upper Longest War-Chrome Pinion)
      final b0Tip = Iso3D.project(
        cx,
        cy,
        -r * 0.54,
        side * r * (1.36 + w0 * 0.4),
        torsoZ1 + r * (0.62 + w0),
        c,
        s,
      );
      final b0Trail = Iso3D.project(
        cx,
        cy,
        -r * 0.46,
        side * r * 0.84,
        torsoZ1 + r * 0.22,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(hubPt.dx, hubPt.dy)
        ..lineTo(b0Tip.dx, b0Tip.dy)
        ..lineTo(b0Trail.dx, b0Trail.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgChrome);
      Iso3D.drawLineRound(canvas, hubPt, b0Tip, Colors.white, 1.5);
      Iso3D.drawLineRound(canvas, b0Tip, b0Trail, _cyborgCrimson, 1.2);

      // Blade 1 (Middle Crimson-Edged Blade)
      final b1Tip = Iso3D.project(
        cx,
        cy,
        -r * 0.62,
        side * r * (1.42 + w1 * 0.4),
        torsoZ1 + r * (0.28 + w1),
        c,
        s,
      );
      final b1Trail = Iso3D.project(
        cx,
        cy,
        -r * 0.48,
        side * r * 0.78,
        torsoZ1 - r * 0.04,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(hubPt.dx, hubPt.dy)
        ..lineTo(b1Tip.dx, b1Tip.dy)
        ..lineTo(b1Trail.dx, b1Trail.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgChromeShade);
      Iso3D.drawLineRound(canvas, hubPt, b1Tip, _cyborgCrimson, 1.9);
      Iso3D.fillCircle(canvas, b1Tip, 1.3, _cyborgCrimson);

      // Blade 2 (Lower Swept Feather-Blade)
      final b2Tip = Iso3D.project(
        cx,
        cy,
        -r * 0.58,
        side * r * (1.06 + w2 * 0.3),
        torsoZ1 - r * (0.24 - w2 * 0.8),
        c,
        s,
      );
      final b2Trail = Iso3D.project(
        cx,
        cy,
        -r * 0.36,
        side * r * 0.52,
        torsoZ0 + r * 0.18,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(hubPt.dx, hubPt.dy)
        ..lineTo(b2Tip.dx, b2Tip.dy)
        ..lineTo(b2Trail.dx, b2Trail.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgChromeShade);
      Iso3D.drawLineRound(canvas, b2Trail, b2Tip, _cyborgCrimson, 1.5);

      // Mechanical wing hinge pivot ring
      Iso3D.fillCircle(canvas, hubPt, 2.6, _cyborgTitaniumDark);
      Iso3D.fillCircle(canvas, hubPt, 1.2, _cyborgAmber);
    }
  }

  /// Draws one articulated shoulder pauldron (with crimson shoulder node), elbow,
  /// and **Symmetrical Twin Forearm Cannon** (or Polearm hand grip when `hasUlt == true`).
  static void _drawChromeValkyrieLimbSide3D(
    Canvas canvas, {
    required CyborgRigId rigMode,
    required int phaseQ,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double torsoZ0,
    required double torsoZ1,
    required double side,
    required bool hasUlt,
    required double c,
    required double s,
  }) {
    final pSide = side * 0.62;
    final shoulderPt = Iso3D.project(
      cx,
      cy,
      r * 0.04,
      pSide * r,
      torsoZ1 - r * 0.10,
      c,
      s,
    );
    // Contoured chrome pauldron + glowing Crimson Shoulder Node (`01_hero_cyborg_valeria_estado_solo.png`)
    Iso3D.drawDome3D(
      canvas,
      cx: shoulderPt.dx,
      cy: shoulderPt.dy,
      zBase: 0,
      radius: r * 0.24,
      fullSphere: true,
      domeColor: _cyborgChrome,
      collarColor: _cyborgTitaniumDark,
    );
    final nodePt = Iso3D.project(
      cx,
      cy,
      r * 0.14,
      pSide * r * 1.12,
      torsoZ1 - r * 0.06,
      c,
      s,
    );
    Iso3D.fillCircle(canvas, nodePt, 1.6, _cyborgCrimson);
    Iso3D.fillCircle(canvas, nodePt, 0.7, _cyborgAmber);

    if (hasUlt) {
      // Two-handed diagonal grip on Alabarda "Ragnarok-Prime" shaft!
      final isLeft = side < 0.0;
      final elbowPt = Iso3D.project(
        cx,
        cy,
        r * (isLeft ? 0.22 : 0.10),
        side * r * 0.64,
        torsoZ0 + r * (isLeft ? 0.36 : 0.28),
        c,
        s,
      );
      final gripPt = Iso3D.project(
        cx,
        cy,
        r * (isLeft ? 0.42 : 0.16),
        side * r * (isLeft ? 0.16 : 0.50),
        torsoZ0 + r * (isLeft ? 0.38 : 0.14),
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, shoulderPt, elbowPt, _cyborgChromeShade, 3.0);
      Iso3D.fillCircle(canvas, elbowPt, 1.6, _cyborgTitaniumDark);
      Iso3D.drawLineRound(canvas, elbowPt, gripPt, _cyborgChrome, 2.8);
      Iso3D.fillCircle(canvas, gripPt, 2.0, _cyborgTitaniumDark);
      return;
    }

    // Symmetrical Twin Forearm Cannons on BOTH Left and Right Arms (`1 Estado Solo` & `2 Estado Montado`)!
    final armSwing = CyborgKinematicDpTable.bonePitch(
      rigMode,
      phaseQ,
      side < 0.0
          ? CyborgKinematicDpTable.bHeroShoulderL
          : CyborgKinematicDpTable.bHeroShoulderR,
    );
    final elbowPt = Iso3D.project(
      cx,
      cy,
      r * (0.16 + armSwing * 0.4),
      side * r * 0.74,
      torsoZ0 + r * 0.36,
      c,
      s,
    );
    final wristPt = Iso3D.project(
      cx,
      cy,
      r * (0.44 + armSwing * 0.8),
      side * r * 0.84,
      torsoZ0 + r * 0.18,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, shoulderPt, elbowPt, _cyborgChromeShade, 3.0);
    Iso3D.fillCircle(canvas, elbowPt, 1.7, _cyborgTitaniumDark);
    Iso3D.drawLineRound(canvas, elbowPt, wristPt, _cyborgChrome, 2.8);

    // Armored dark-titanium twin-barrel housing mounted along outer forearm
    final housingRear = Iso3D.project(
      cx,
      cy,
      r * (0.20 + armSwing * 0.5),
      side * r * 0.90,
      torsoZ0 + r * 0.34,
      c,
      s,
    );
    for (final bZ in const <double>[-0.06, 0.06]) {
      final muzzlePt = Iso3D.project(
        cx,
        cy,
        r * (0.86 + armSwing * 0.9),
        side * r * 0.94,
        torsoZ0 + r * (0.06 + bZ),
        c,
        s,
      );
      Iso3D.drawLineRound(
        canvas,
        housingRear,
        muzzlePt,
        _cyborgTitaniumDark,
        2.5,
      );
      Iso3D.drawLineRound(
        canvas,
        housingRear,
        Offset(
          housingRear.dx * 0.55 + muzzlePt.dx * 0.45,
          housingRear.dy * 0.55 + muzzlePt.dy * 0.45,
        ),
        _cyborgChromeShade,
        1.8,
      );
      Iso3D.fillCircle(canvas, muzzlePt, 1.35, _cyborgAmber);
      Iso3D.fillCircle(canvas, muzzlePt, 0.65, _cyborgSolarCore);
    }
  }

  /// Draws the diagonal Two-Handed **Alabarda Termo-Cinética "Ragnarok-Prime"**
  /// held across Valéria Kross in `3 Estado Supremo` (`hasUlt == true`).
  static void _drawValeriaTwoHandedRagnarok3D(
    Canvas canvas, {
    required int phaseQ,
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double c,
    required double s,
  }) {
    final sway = 0.03 *
        math.sin((phaseQ / CyborgKinematicDpTable.kPhaseSteps) * 2.0 * math.pi);
    final buttPt = Iso3D.project(
      cx,
      cy,
      -r * 0.44,
      r * 0.96,
      torsoZ0 - r * 0.06,
      c,
      s,
    );
    final rearRingPt = Iso3D.project(
      cx,
      cy,
      -r * 0.16,
      r * 0.68,
      torsoZ0 + r * 0.08,
      c,
      s,
    );
    final frontRingPt = Iso3D.project(
      cx,
      cy,
      r * 0.72,
      -r * 0.24,
      torsoZ0 + r * (0.54 + sway),
      c,
      s,
    );
    final bladeBasePt = Iso3D.project(
      cx,
      cy,
      r * 0.88,
      -r * 0.40,
      torsoZ0 + r * (0.62 + sway),
      c,
      s,
    );
    final spearTipPt = Iso3D.project(
      cx,
      cy,
      r * 1.54,
      -r * 0.92,
      torsoZ0 + r * (0.98 + sway),
      c,
      s,
    );
    final crescentApexPt = Iso3D.project(
      cx,
      cy,
      r * 1.48,
      -r * 1.06,
      torsoZ0 + r * (1.16 + sway),
      c,
      s,
    );
    final crescentBellyPt = Iso3D.project(
      cx,
      cy,
      r * 1.42,
      -r * 0.72,
      torsoZ0 + r * (0.36 + sway),
      c,
      s,
    );
    final crescentHeelPt = Iso3D.project(
      cx,
      cy,
      r * 0.88,
      -r * 0.34,
      torsoZ0 + r * (0.20 + sway),
      c,
      s,
    );
    final backFlukePt = Iso3D.project(
      cx,
      cy,
      r * 0.82,
      -r * 0.56,
      torsoZ0 + r * (0.98 + sway),
      c,
      s,
    );

    CyborgSkeletalRig3D.drawRagnarokPrimePolearm3D(
      canvas,
      buttPt: buttPt,
      rearRingPt: rearRingPt,
      frontRingPt: frontRingPt,
      bladeBasePt: bladeBasePt,
      spearTipPt: spearTipPt,
      crescentApexPt: crescentApexPt,
      crescentBellyPt: crescentBellyPt,
      crescentHeelPt: crescentHeelPt,
      backFlukePt: backFlukePt,
      headInFront: (s - c * 0.55) >= 0.0,
      scale: (r / 13.5).clamp(0.75, 1.35),
    );
  }

  /// Bespoke 1:1 3D volumetric model for **Valéria Kross** (`hero_cyborg` — `Cromo_Valquíria_e_tropas.jpg`):
  /// 1) `1 Estado Solo`: 6 staggered chrome-crimson dorsal wing blades + 2 hip flame thrusters,
  ///    symmetrical Twin Forearm Cannons on BOTH arms, contoured chrome breastplate + Living Forge
  ///    Cardiac Core, crimson shoulder nodes, chrome kneecaps & winged V-visor helm;
  /// 2) `2 Estado Montado`: coupled astride *Lobo Blindado Fenrir-V8* (`mounted == true`, `Z = 0` shadow);
  /// 3) `3 Estado Supremo`: two-handed diagonal grip on *Alabarda Termo-Cinética "Ragnarok-Prime"* (`hasUlt == true`).
  static void _renderChromeValkyrieHero3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    required bool drawGroundShadow,
  }) {
    if (drawGroundShadow || mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.28 : 2.02),
        depth: r * (mounted ? 1.92 : 1.78),
        altitudeZ: 0.0,
      );
    }

    if (abilityReady) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2.44,
          height: r * 2.44 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_cyborgCrimson, 0.64),
        1.9,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2.02,
          height: r * 2.02 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_cyborgAmber, 0.54),
        1.2,
      );
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final rigMode = mounted
        ? CyborgRigId.heroMounted
        : (hasUlt ? CyborgRigId.heroSupreme : CyborgRigId.heroSolo);
    final phaseQ = CyborgKinematicDpTable.quantizePhase(
      mounted || !hasUlt ? walkPhase : visualTime,
    );

    if (mounted) {
      final wolfR = r * 1.02;
      _drawFenrirCyberWolf3D(
        canvas,
        cx: cx,
        cy: cy,
        r: wolfR,
        yaw: yaw,
        walkPhase: walkPhase,
        visualTime: visualTime,
        ridden: true,
        drawHeadNeck: s < 0.0,
      );
      // Chrome armored thighs, knee guards & ankle boots gripping Fenrir-V8's flanks (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hipPt = Iso3D.project(
          cx,
          cy,
          r * 0.04,
          side * r * 0.32,
          r * 0.74,
          c,
          s,
        );
        final kneePt = Iso3D.project(
          cx,
          cy,
          r * 0.28,
          side * r * 0.52,
          r * 0.56,
          c,
          s,
        );
        final bootPt = Iso3D.project(
          cx,
          cy,
          r * 0.14,
          side * r * 0.50,
          r * 0.36,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _cyborgChrome, 3.2);
        Iso3D.fillCircle(canvas, kneePt, 1.9, _cyborgChrome);
        Iso3D.drawLineRound(canvas, kneePt, bootPt, _cyborgChromeShade, 2.6);
      }
      if (s >= 0.0) {
        _drawFenrirHeadNeck3D(
          canvas,
          cx: cx,
          cy: cy,
          r: wolfR,
          phaseQ: CyborgKinematicDpTable.quantizePhase(walkPhase),
          c: c,
          s: s,
        );
      }
    } else {
      // Articulated chrome thigh armor, knee caps & armored boots via DP (`Hip -> KneeCap -> AnkleBoot`)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final rootBone = side < 0.0
            ? CyborgKinematicDpTable.bHeroHipL
            : CyborgKinematicDpTable.bHeroHipR;
        final hipPt = CyborgKinematicDpTable.projectBone3D(
          rigMode,
          phaseQ,
          rootBone,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final kneePt = CyborgKinematicDpTable.projectBone3D(
          rigMode,
          phaseQ,
          rootBone + 1,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final bootGx = CyborgKinematicDpTable.boneGx(rigMode, phaseQ, rootBone + 2);
        final bootGy = CyborgKinematicDpTable.boneGy(rigMode, phaseQ, rootBone + 2);
        final bootGz = CyborgKinematicDpTable.boneGz(rigMode, phaseQ, rootBone + 2)
            .clamp(0.0, 0.22);
        final bootPt = Iso3D.project(
          cx,
          cy,
          bootGx * r,
          bootGy * r,
          bootGz * r,
          c,
          s,
        );
        final toePt = Iso3D.project(
          cx,
          cy,
          (bootGx + 0.14) * r,
          bootGy * r,
          bootGz * r * 0.4,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hipPt, kneePt, _cyborgChromeShade, 3.5);
        Iso3D.drawLineRound(canvas, kneePt, bootPt, _cyborgChrome, 3.0);
        // Beveled chrome knee guard
        Iso3D.fillCircle(canvas, kneePt, 2.0, _cyborgChrome);
        Iso3D.strokeCircle(canvas, kneePt, 2.0, _cyborgTitaniumDark, 0.9);
        // Armored chrome boot
        Iso3D.drawLineRound(canvas, bootPt, toePt, _cyborgChrome, 2.8);
      }
    }

    final pelvisBob = CyborgKinematicDpTable.boneGz(
          rigMode,
          phaseQ,
          CyborgKinematicDpTable.bHeroPelvisRoot,
        ) -
        0.44;
    final torsoZ0 = (mounted ? r * 0.72 : r * 0.44) + pelvisBob * r * 0.35;
    final torsoZ1 = torsoZ0 + r * 0.72;

    if (hasUlt && s < 0.0) {
      _drawValeriaTwoHandedRagnarok3D(
        canvas,
        phaseQ: phaseQ,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        c: c,
        s: s,
      );
    }

    // 6-Blade Wings + 2 Hip Thrusters behind torso when facing forward (`s >= 0`)
    if (s >= 0.0) {
      _drawChromeValkyrieWingsAndThrusters3D(
        canvas,
        rigMode: rigMode,
        phaseQ: phaseQ,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron, elbow & Twin Forearm Cannon / Polearm grip
    _drawChromeValkyrieLimbSide3D(
      canvas,
      rigMode: rigMode,
      phaseQ: phaseQ,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      torsoZ0: torsoZ0,
      torsoZ1: torsoZ1,
      side: farSide,
      hasUlt: hasUlt,
      c: c,
      s: s,
    );

    // Sleek dark-titanium waist with crimson intercostal ribs + sculpted chrome breastplate!
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.34,
      radiusTop: r * 0.44,
      zBottom: torsoZ0,
      zTop: torsoZ0 + r * 0.34,
      yaw: yaw,
      stretchX: 0.88,
      stretchY: 0.96,
      wallColor: _cyborgTitaniumDark,
      roofColor: _cyborgTitaniumMid,
      rimColor: _cyborgCrimson,
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.44,
      radiusTop: r * 0.54,
      zBottom: torsoZ0 + r * 0.30,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.92,
      stretchY: 1.06,
      wallColor: _cyborgChromeShade,
      roofColor: _cyborgChrome,
      rimColor: _cyborgTitaniumDark,
    );

    // Circular Orange-Crimson Living Forge Cardiac Core on sternum (`s >= -0.05`)
    if (s >= -0.05) {
      final heartPulse = CyborgKinematicDpTable.boneAux(
        rigMode,
        phaseQ,
        CyborgKinematicDpTable.bHeroChestForgeCore,
      );
      final sternumPt = Iso3D.project(
        cx,
        cy,
        r * 0.44,
        0,
        torsoZ0 + r * 0.48,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, sternumPt, r * 0.22 * heartPulse, _cyborgCrimson);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.15 * heartPulse, _cyborgAmber);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.08 * heartPulse, _cyborgSolarCore);
    }

    // 6-Blade Wings + 2 Hip Thrusters in front of back armor when facing away (`s < 0`)
    if (s < 0.0) {
      _drawChromeValkyrieWingsAndThrusters3D(
        canvas,
        rigMode: rigMode,
        phaseQ: phaseQ,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        c: c,
        s: s,
      );
    }

    // Closed Chrome Valkyrie Helmet + Crimson Forehead Node + Glowing Crimson V-Visor + Lateral Fins!
    final headZ = torsoZ1 + r * 0.04;
    final headPt = Iso3D.project(cx, cy, r * 0.06, 0, headZ, c, s);
    void drawCranialEarFin(double wSide) {
      final wBase = Iso3D.project(
        cx,
        cy,
        r * 0.02,
        wSide * r * 0.28,
        headZ + r * 0.14,
        c,
        s,
      );
      final wTip = Iso3D.project(
        cx,
        cy,
        -r * 0.16,
        wSide * r * 0.48,
        headZ + r * 0.56,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, wBase, wTip, _cyborgChrome, 2.2);
      Iso3D.drawLineRound(canvas, wBase, wTip, _cyborgTitaniumDark, 0.8);
    }

    drawCranialEarFin(farSide);
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.34,
      fullSphere: true,
      domeColor: _cyborgChrome,
      collarColor: _cyborgTitaniumDark,
    );
    if (s >= -0.08) {
      final vLeft = Iso3D.project(
        cx,
        cy,
        r * 0.33,
        -r * 0.21,
        headZ + r * 0.24,
        c,
        s,
      );
      final vMid = Iso3D.project(
        cx,
        cy,
        r * 0.38,
        0,
        headZ + r * 0.15,
        c,
        s,
      );
      final vRight = Iso3D.project(
        cx,
        cy,
        r * 0.33,
        r * 0.21,
        headZ + r * 0.24,
        c,
        s,
      );
      final browGem = Iso3D.project(
        cx,
        cy,
        r * 0.31,
        0,
        headZ + r * 0.32,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, vLeft, vMid, _cyborgCrimson, 2.6);
      Iso3D.drawLineRound(canvas, vMid, vRight, _cyborgCrimson, 2.6);
      Iso3D.drawLineRound(canvas, vLeft, vMid, _cyborgAmber, 1.0);
      Iso3D.drawLineRound(canvas, vMid, vRight, _cyborgAmber, 1.0);
      Iso3D.fillCircle(canvas, browGem, 1.3, _cyborgCrimson);
    }
    drawCranialEarFin(nearSide);

    // Near-side pauldron, elbow & Twin Forearm Cannon / Polearm grip
    _drawChromeValkyrieLimbSide3D(
      canvas,
      rigMode: rigMode,
      phaseQ: phaseQ,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      torsoZ0: torsoZ0,
      torsoZ1: torsoZ1,
      side: nearSide,
      hasUlt: hasUlt,
      c: c,
      s: s,
    );

    if (hasUlt && s >= 0.0) {
      _drawValeriaTwoHandedRagnarok3D(
        canvas,
        phaseQ: phaseQ,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        c: c,
        s: s,
      );
    }

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.34,
        radius: r * 1.44,
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
      );
    }
  }

  static void _drawPhageSerpentStinger3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final whip =
        PhageOmegaSkeletonRig.sampleWhipWave(3, visualTime * 2.0 + 1.8) *
            r *
            0.16;
    final tailRoot =
        Iso3D.project(cx, cy, -r * 1.08, whip * 0.35, alt + r * 0.16, c, s);
    final finUpper = Iso3D.project(
      cx,
      cy,
      -r * 1.38,
      whip * 0.7 - r * 0.22,
      alt + r * 0.38,
      c,
      s,
    );
    final finLower = Iso3D.project(
      cx,
      cy,
      -r * 1.34,
      whip * 0.7 + r * 0.20,
      alt - r * 0.02,
      c,
      s,
    );
    final tipPt =
        Iso3D.project(cx, cy, -r * 1.54, whip, alt + r * 0.12, c, s);

    // Caudal membranous bio-fin (`04_mnt_virus_serpente_quantica_helicoide.png`)
    Iso3D.scratchPath
      ..reset()
      ..moveTo(tailRoot.dx, tailRoot.dy)
      ..lineTo(finUpper.dx, finUpper.dy)
      ..lineTo(tipPt.dx, tipPt.dy)
      ..lineTo(finLower.dx, finLower.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_phageTurquoise, 0.42),
    );
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageNeonPink, 1.0, round: true);

    // Helical cyber-stinger spine
    Iso3D.drawLineRound(canvas, tailRoot, tipPt, _phageChitin, 3.0);
    Iso3D.drawLineRound(canvas, tailRoot, tipPt, _phageTurquoise, 1.4);
    Iso3D.fillCircle(canvas, tipPt, 2.0, _phageCyanCore);
    Iso3D.fillCircle(canvas, tipPt, 0.95, Colors.white);
  }

  static void _drawPhageSerpentHead3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;
    final flutter =
        PhageOmegaSkeletonRig.sampleLut(PhageOmegaSkeletonRig.finFlutter, visualTime * 2.0) *
            r *
            0.09;

    // Large rayed pectoral wing-fins sweeping from behind the viper jaws (`04_mnt_virus`)
    void drawPectoralFin(double side) {
      final fRoot = Iso3D.project(
        cx,
        cy,
        r * 0.68,
        side * r * 0.24,
        alt + r * 0.18,
        c,
        s,
      );
      final fLead = Iso3D.project(
        cx,
        cy,
        r * 0.24,
        side * r * 1.08,
        alt + r * 0.10 + flutter,
        c,
        s,
      );
      final fMid = Iso3D.project(
        cx,
        cy,
        -r * 0.08,
        side * r * 0.86,
        alt + r * 0.02 + flutter * 0.6,
        c,
        s,
      );
      final fTrail = Iso3D.project(
        cx,
        cy,
        r * 0.26,
        side * r * 0.28,
        alt + r * 0.08,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(fRoot.dx, fRoot.dy)
        ..lineTo(fLead.dx, fLead.dy)
        ..lineTo(fMid.dx, fMid.dy)
        ..lineTo(fTrail.dx, fTrail.dy)
        ..close();
      Iso3D.fillPath(
        canvas,
        Iso3D.scratchPath,
        Iso3D.withAlpha(_phageTurquoise, 0.50),
      );
      Iso3D.drawLineRound(canvas, fRoot, fLead, _phageNeonPink, 1.6);
      Iso3D.drawLineRound(canvas, fRoot, fMid, _phageCyanCore, 1.0);
    }

    drawPectoralFin(farSide);

    // Dorsal neck crest fin rising behind skull
    final crestRoot = Iso3D.project(cx, cy, r * 0.58, 0, alt + r * 0.34, c, s);
    final crestTip = Iso3D.project(cx, cy, r * 0.32, 0, alt + r * 0.72, c, s);
    final crestBack = Iso3D.project(cx, cy, r * 0.36, 0, alt + r * 0.28, c, s);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(crestRoot.dx, crestRoot.dy)
      ..lineTo(crestTip.dx, crestTip.dy)
      ..lineTo(crestBack.dx, crestBack.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_phageTurquoise, 0.58),
    );
    Iso3D.drawLineRound(canvas, crestRoot, crestTip, _phageCyanCore, 1.3);

    // Open articulated lower jaw + glowing cyan oral maw + curved viper fang-tongue
    final jawHinge = Iso3D.project(cx, cy, r * 0.78, 0, alt + r * 0.10, c, s);
    final lowerJawTip =
        Iso3D.project(cx, cy, r * 1.24, 0, alt - r * 0.04, c, s);
    final upperSnout =
        Iso3D.project(cx, cy, r * 1.34, 0, alt + r * 0.18, c, s);
    final tongueMid =
        Iso3D.project(cx, cy, r * 1.38, nearSide * r * 0.06, alt + r * 0.04, c, s);
    final tongueTip =
        Iso3D.project(cx, cy, r * 1.54, nearSide * r * 0.10, alt - r * 0.12, c, s);

    // Bioluminescent cyan throat glow
    Iso3D.scratchPath
      ..reset()
      ..moveTo(jawHinge.dx, jawHinge.dy)
      ..lineTo(upperSnout.dx, upperSnout.dy)
      ..lineTo(lowerJawTip.dx, lowerJawTip.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_phageTurquoise, 0.72),
    );
    Iso3D.drawLineRound(canvas, jawHinge, lowerJawTip, _phageGunmetalDark, 2.8);
    Iso3D.drawLineRound(canvas, jawHinge, lowerJawTip, _phageMagenta, 1.1);

    // Curved glowing cyan viper tongue/stinger
    Iso3D.scratchPath
      ..reset()
      ..moveTo(jawHinge.dx, jawHinge.dy)
      ..quadraticBezierTo(tongueMid.dx, tongueMid.dy, tongueTip.dx, tongueTip.dy);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageTurquoise, 2.1, round: true);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageCyanCore, 1.0, round: true);

    // Sleek tapered armored cyber-viper cranium + beveled magenta dorsal plates
    final skullRear = Iso3D.project(cx, cy, r * 0.66, 0, alt + r * 0.28, c, s);
    final skullBrowL =
        Iso3D.project(cx, cy, r * 0.96, -r * 0.30, alt + r * 0.26, c, s);
    final skullBrowR =
        Iso3D.project(cx, cy, r * 0.96, r * 0.30, alt + r * 0.26, c, s);
    final skullCrown =
        Iso3D.project(cx, cy, r * 0.92, 0, alt + r * 0.42, c, s);

    Iso3D.scratchPath
      ..reset()
      ..moveTo(skullRear.dx, skullRear.dy)
      ..lineTo(skullBrowL.dx, skullBrowL.dy)
      ..lineTo(upperSnout.dx, upperSnout.dy)
      ..lineTo(skullBrowR.dx, skullBrowR.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageGunmetalMid);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageMagenta, 1.3, round: true);

    // Magenta dorsal armor crest plate along the viper snout
    Iso3D.drawLineRound(canvas, skullCrown, upperSnout, _phageNeonPink, 2.6);
    Iso3D.drawLineRound(canvas, skullRear, skullCrown, _phageMagenta, 3.0);

    // Crisp white viper fangs hanging from upper jaw
    for (final fSide in const <double>[-0.14, 0.14]) {
      final f0 =
          Iso3D.project(cx, cy, r * 1.24, fSide * r, alt + r * 0.16, c, s);
      final f1 =
          Iso3D.project(cx, cy, r * 1.26, fSide * r, alt + r * 0.06, c, s);
      Iso3D.drawLineRound(canvas, f0, f1, Colors.white, 1.2);
    }

    // Slanted glowing cyan-turquoise viper eyes (`04_mnt_virus`)
    for (final eSide in <double>[farSide * 0.24, nearSide * 0.24]) {
      if ((eSide * c) < -0.18 * r) continue;
      final eRear =
          Iso3D.project(cx, cy, r * 1.00, eSide * r, alt + r * 0.27, c, s);
      final eFwd =
          Iso3D.project(cx, cy, r * 1.15, eSide * r * 0.85, alt + r * 0.23, c, s);
      Iso3D.drawLineRound(canvas, eRear, eFwd, _phageCyanCore, 2.0);
      Iso3D.fillCircle(canvas, eFwd, 0.9, Colors.white);
    }

    drawPectoralFin(nearSide);
  }

  /// Shared bespoke 3D sculpture of `mnt_virus` (*Serpente Quântica Helicoide*):
  /// Intertwined double-helix armored ribbons (`Strand A` magenta-violet + `Strand B` cyan-obsidian)
  /// bridged by glowing DNA base-pair rungs (`|||`), undulating rayed dorsal bio-fins,
  /// caudal cyber-stinger & armored Capsid-Viper head — strictly ordered `back-to-front` across `360°`!
  static void _drawPhageHelixSerpentBody3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required Color primary,
    required Color accent,
    required double visualTime,
    required bool ridden,
    bool drawHead = true,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);

    if (s >= 0.0) {
      _drawPhageSerpentStinger3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    } else if (drawHead) {
      _drawPhageSerpentHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        alt: alt,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    const bodySegs = 6;
    for (var step = 0; step < bodySegs; step++) {
      final seg = s >= 0.0 ? (bodySegs - 1 - step) : step; // 0 = front neck, 5 = tail
      final t = seg / (bodySegs - 1);
      final lx = r * (0.68 - t * 1.72);
      final nextSeg = s >= 0.0 ? (seg - 1) : (seg + 1);
      final phase = visualTime * 2.0 + seg * 1.12;
      final ampY = r * (0.42 - t * 0.12);
      final ampZ = r * (0.24 - t * 0.06);

      final sinP =
          PhageOmegaSkeletonRig.sampleLut(PhageOmegaSkeletonRig.helixSin, phase);
      final cosP =
          PhageOmegaSkeletonRig.sampleLut(PhageOmegaSkeletonRig.helixCos, phase);
      final lyA = sinP * ampY;
      final lzOffA = cosP * ampZ;
      final zMid = alt + r * (0.26 - t * 0.07);

      // Undulating translucent cyan dorsal/ventral membranous fins on coil crests
      if (seg >= 1 && seg <= 4) {
        final finWave = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.finFlutter,
              visualTime * 2.0 + seg * 0.85,
            ) *
            r *
            0.12;
        final isUpperFin = seg.isOdd;
        final fRoot = Iso3D.project(
          cx,
          cy,
          lx + r * 0.14,
          lyA * 0.45,
          zMid + (isUpperFin ? ampZ * 0.8 : -ampZ * 0.7),
          c,
          s,
        );
        final fApex = Iso3D.project(
          cx,
          cy,
          lx - r * 0.10,
          lyA * 0.75 + finWave,
          zMid + (isUpperFin ? r * 0.50 : -r * 0.34),
          c,
          s,
        );
        final fTrail = Iso3D.project(
          cx,
          cy,
          lx - r * 0.32,
          lyA * 0.30,
          zMid + (isUpperFin ? ampZ * 0.5 : -ampZ * 0.4),
          c,
          s,
        );
        Iso3D.scratchPath
          ..reset()
          ..moveTo(fRoot.dx, fRoot.dy)
          ..lineTo(fApex.dx, fApex.dy)
          ..lineTo(fTrail.dx, fTrail.dy)
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(_phageTurquoise, 0.40),
        );
        Iso3D.drawLineRound(canvas, fRoot, fApex, _phageCyanCore, 1.0);
      }

      final ptA = Iso3D.project(cx, cy, lx, lyA, zMid + lzOffA, c, s);
      final ptB = Iso3D.project(cx, cy, lx, -lyA, zMid - lzOffA, c, s);

      if (nextSeg >= 0 && nextSeg < bodySegs) {
        final nt = nextSeg / (bodySegs - 1);
        final nlx = r * (0.68 - nt * 1.72);
        final nPhase = visualTime * 2.0 + nextSeg * 1.12;
        final nAmpY = r * (0.42 - nt * 0.12);
        final nAmpZ = r * (0.24 - nt * 0.06);
        final nSin = PhageOmegaSkeletonRig.sampleLut(
          PhageOmegaSkeletonRig.helixSin,
          nPhase,
        );
        final nCos = PhageOmegaSkeletonRig.sampleLut(
          PhageOmegaSkeletonRig.helixCos,
          nPhase,
        );
        final nlyA = nSin * nAmpY;
        final nlzOffA = nCos * nAmpZ;
        final nzMid = alt + r * (0.26 - nt * 0.07);
        final nPtA = Iso3D.project(cx, cy, nlx, nlyA, nzMid + nlzOffA, c, s);
        final nPtB = Iso3D.project(cx, cy, nlx, -nlyA, nzMid - nlzOffA, c, s);

        // Glowing DNA nucleotide base-pair rungs (`|||`) bridging the two open helix ribbons!
        for (final sub in const <double>[0.28, 0.68]) {
          final rxA = ptA.dx + (nPtA.dx - ptA.dx) * sub;
          final ryA = ptA.dy + (nPtA.dy - ptA.dy) * sub;
          final rxB = ptB.dx + (nPtB.dx - ptB.dx) * sub;
          final ryB = ptB.dy + (nPtB.dy - ptB.dy) * sub;
          final rMid = Offset((rxA + rxB) * 0.5, (ryA + ryB) * 0.5);
          Iso3D.drawLineRound(
            canvas,
            Offset(rxA, ryA),
            rMid,
            Iso3D.withAlpha(_phageNeonPink, 0.88),
            1.6,
          );
          Iso3D.drawLineRound(
            canvas,
            rMid,
            Offset(rxB, ryB),
            Iso3D.withAlpha(_phageCyanCore, 0.90),
            1.6,
          );
        }

        // Depth-ordered intertwined armored ribbons (farther strand first, nearer strand on top!)
        final wyA = ((lyA + nlyA) * 0.5) * c;
        final ribW = (3.4 - t * 0.9).clamp(1.8, 3.6);
        void drawStrandA() {
          Iso3D.drawLineRound(canvas, ptA, nPtA, _phageChitin, ribW + 1.2);
          Iso3D.drawLineRound(canvas, ptA, nPtA, _phageMagenta, ribW * 0.65);
        }

        void drawStrandB() {
          Iso3D.drawLineRound(canvas, ptB, nPtB, _phageGunmetalMid, ribW + 1.1);
          Iso3D.drawLineRound(canvas, ptB, nPtB, _phageTurquoise, ribW * 0.62);
        }

        if (wyA <= 0.0) {
          drawStrandA();
          drawStrandB();
        } else {
          drawStrandB();
          drawStrandA();
        }
      }

      // Base-pair rung at node
      Iso3D.drawLineRound(
        canvas,
        ptA,
        ptB,
        Iso3D.withAlpha(_phageCyanCore, 0.82),
        1.5,
      );
    }

    if (s < 0.0) {
      _drawPhageSerpentStinger3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    } else if (drawHead) {
      _drawPhageSerpentHead3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        alt: alt,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }
  }

  /// Renders one of Nyx-Phage's 4 multi-bone S-curved dorsal tentacles from the
  /// DP memoized `PhageOmegaSkeletonRig` bone table (`b0 .. b0 + 3`):
  /// dark obsidian-violet at the root transitioning into neon-magenta bioluminescence at the curled tip!
  static void _drawNyxDpDorsalTentacle3D(Canvas canvas, int tentacleIdx) {
    final b0 = 18 + tentacleIdx * 4;
    final sx = PhageOmegaSkeletonRig.screenX;
    final sy = PhageOmegaSkeletonRig.screenY;

    final pRoot = Offset(sx[2], sy[2]); // Thorax anchor
    final p0 = Offset(sx[b0], sy[b0]);
    final p1 = Offset(sx[b0 + 1], sy[b0 + 1]);
    final p2 = Offset(sx[b0 + 2], sy[b0 + 2]);
    final p3 = Offset(sx[b0 + 3], sy[b0 + 3]);

    // Root-to-mid S-curve: dark bio-capsid sheath with subtle cyan underside dots
    Iso3D.scratchPath
      ..reset()
      ..moveTo(pRoot.dx, pRoot.dy)
      ..quadraticBezierTo(p0.dx, p0.dy, p1.dx, p1.dy);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageAbyss, 3.2, round: true);
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      _phageArmorLit,
      1.4,
      round: true,
    );
    Iso3D.fillCircle(canvas, p1, 1.0, _phageTurquoise);

    // Mid-to-distal whip: glowing neon-magenta transition
    Iso3D.scratchPath
      ..reset()
      ..moveTo(p1.dx, p1.dy)
      ..quadraticBezierTo(p2.dx, p2.dy, p3.dx, p3.dy);
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_phageMagenta, 0.52),
      4.2,
      round: true,
    );
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      _phageMagenta,
      2.3,
      round: true,
    );
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      _phageNeonPink,
      1.1,
      round: true,
    );
    Iso3D.fillCircle(canvas, p3, 1.9, _phageNeonPink);
    Iso3D.fillCircle(canvas, p3, 0.95, _phageRoseCore);
  }

  /// Renders the radiant cyan-turquoise Holographic Omega (`Ω`) Halo behind
  /// Nyx-Phage's head & shoulders in `Estado Supremo` (`03_nyx_phage_supremo.png`).
  static void _drawNyxOmegaHoloHalo3D(
    Canvas canvas, {
    required double r,
    required double c,
    required double s,
  }) {
    final haloX = PhageOmegaSkeletonRig.screenX[5];
    final haloY = PhageOmegaSkeletonRig.screenY[5];
    final haloR = r * 0.68;
    // Foreshorten horizontal width slightly when viewed from pure side (`|s|` small)
    final rx = haloR * (0.55 + 0.45 * s.abs());
    final ry = haloR;

    final oval = Rect.fromCenter(
      center: Offset(haloX, haloY),
      width: rx * 2.0,
      height: ry * 2.0,
    );

    // Outer turquoise bloom + crisp cyan-white Omega horseshoe arc (`130° -> 410°`, open at bottom!)
    const startAng = 0.72 * math.pi;
    const sweepAng = 1.56 * math.pi;
    Iso3D.strokeArc(
      canvas,
      oval,
      startAng,
      sweepAng,
      Iso3D.withAlpha(_phageTurquoise, 0.42),
      5.4,
    );
    Iso3D.strokeArc(
      canvas,
      oval,
      startAng,
      sweepAng,
      _phageTurquoise,
      2.6,
    );
    Iso3D.strokeArc(
      canvas,
      oval,
      startAng,
      sweepAng,
      _phageCyanCore,
      1.2,
    );

    // Horizontal Omega (`Ω`) base feet/serifs on left & right lower ends
    final footY = haloY + math.sin(startAng) * ry;
    final footInnerX = math.cos(startAng).abs() * rx;
    final footOuterX = rx * 1.24;
    for (final dir in const <double>[-1.0, 1.0]) {
      final pIn = Offset(haloX + dir * footInnerX, footY);
      final pOut = Offset(haloX + dir * footOuterX, footY);
      Iso3D.drawLineRound(
        canvas,
        pIn,
        pOut,
        Iso3D.withAlpha(_phageTurquoise, 0.48),
        4.4,
      );
      Iso3D.drawLineRound(canvas, pIn, pOut, _phageCyanCore, 2.0);
    }

    // Cardinal geometric holographic compass spikes (zenith, left, right)
    final topIn = Offset(haloX, haloY - ry * 0.86);
    final topOut = Offset(haloX, haloY - ry * 1.28);
    Iso3D.drawLineRound(canvas, topIn, topOut, _phageCyanCore, 1.7);
    for (final dir in const <double>[-1.0, 1.0]) {
      final sIn = Offset(haloX + dir * rx * 0.88, haloY);
      final sOut = Offset(haloX + dir * rx * 1.32, haloY);
      Iso3D.drawLineRound(canvas, sIn, sOut, _phageCyanCore, 1.5);
    }
  }

  /// Renders the two-handed diagonally wielded **Foice Molecular "Paciente Zero-Ω"**
  /// from the DP-solved bone chain (`34: ScytheButt`, `35: ScytheHub`, `36: ScytheApex`),
  /// strictly matching `03_nyx_phage_supremo.png`!
  static void _drawNyxWieldedMolecularScythe3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final mx = PhageOmegaSkeletonRig.modelX;
    final my = PhageOmegaSkeletonRig.modelY;
    final mz = PhageOmegaSkeletonRig.modelZ;
    final sx = PhageOmegaSkeletonRig.screenX;
    final sy = PhageOmegaSkeletonRig.screenY;

    final buttPt = Offset(sx[34], sy[34]);
    final hubPt = Offset(sx[35], sy[35]);
    final apexPt = Offset(sx[36], sy[36]);

    // Forked cyan-turquoise crystalline butt prongs (`03_nyx_phage_supremo.png` upper-left!)
    final prongA = Iso3D.project(
      cx,
      cy,
      mx[34] - 0.18 * r,
      my[34] + 0.16 * r,
      mz[34] + 0.12 * r,
      c,
      s,
    );
    final prongB = Iso3D.project(
      cx,
      cy,
      mx[34] - 0.12 * r,
      my[34] + 0.24 * r,
      mz[34] - 0.02 * r,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, buttPt, prongA, _phageCyanCore, 2.0);
    Iso3D.drawLineRound(canvas, buttPt, prongB, _phageTurquoise, 1.8);

    // Curved crescent plasma blade (`upperHorn -> outerApex -> lowerBeak`)
    final upperHorn = Iso3D.project(
      cx,
      cy,
      mx[35] + 0.16 * r,
      my[35] - 0.36 * r,
      mz[35] + 0.78 * r,
      c,
      s,
    );
    final lowerBeak = Iso3D.project(
      cx,
      cy,
      mx[35] + 0.04 * r,
      my[35] + 0.22 * r,
      mz[35] - 0.34 * r,
      c,
      s,
    );
    final innerBelly = Iso3D.project(
      cx,
      cy,
      mx[35] + 0.20 * r,
      my[35] - 0.08 * r,
      mz[35] + 0.14 * r,
      c,
      s,
    );

    void drawCrescentBlade() {
      // Translucent magenta-cyan plasma body
      Iso3D.scratchPath
        ..reset()
        ..moveTo(upperHorn.dx, upperHorn.dy)
        ..quadraticBezierTo(apexPt.dx, apexPt.dy, lowerBeak.dx, lowerBeak.dy)
        ..quadraticBezierTo(innerBelly.dx, innerBelly.dy, upperHorn.dx, upperHorn.dy)
        ..close();
      Iso3D.fillPath(
        canvas,
        Iso3D.scratchPath,
        Iso3D.withAlpha(_phageMagenta, 0.76),
      );
      Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageTurquoise, 1.8, round: true);

      // Internal DNA base-pair rungs inside the crescent blade (`03_nyx_phage_supremo.png`!)
      for (final bt in const <double>[0.28, 0.50, 0.72]) {
        final inv = 1.0 - bt;
        final ox = inv * inv * upperHorn.dx +
            2.0 * inv * bt * apexPt.dx +
            bt * bt * lowerBeak.dx;
        final oy = inv * inv * upperHorn.dy +
            2.0 * inv * bt * apexPt.dy +
            bt * bt * lowerBeak.dy;
        final ix = hubPt.dx + (ox - hubPt.dx) * 0.56;
        final iy = hubPt.dy + (oy - hubPt.dy) * 0.56;
        Iso3D.drawLineRound(
          canvas,
          Offset(ix, iy),
          Offset(ox, oy),
          Iso3D.withAlpha(_phageCyanCore, 0.85),
          1.1,
        );
      }

      // Incandescent cyan-white atomic cleavage edge + crackling bio-electric arc
      Iso3D.scratchPath
        ..reset()
        ..moveTo(upperHorn.dx, upperHorn.dy)
        ..quadraticBezierTo(apexPt.dx, apexPt.dy, lowerBeak.dx, lowerBeak.dy);
      Iso3D.strokePath(
        canvas,
        Iso3D.scratchPath,
        _phageTurquoise,
        2.8,
        round: true,
      );
      Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 1.1, round: true);
      Iso3D.fillCircle(canvas, upperHorn, 1.4, _phageCyanCore);
      Iso3D.fillCircle(canvas, lowerBeak, 1.6, Colors.white);
    }

    if (s < 0.0) drawCrescentBlade();

    // Diagonal intertwined DNA double-helix shaft (`buttPt -> hubPt`)
    final dxS = hubPt.dx - buttPt.dx;
    final dyS = hubPt.dy - buttPt.dy;
    final lenS = math.sqrt(dxS * dxS + dyS * dyS);
    final nxS = lenS > 0.5 ? -dyS / lenS : 0.0;
    final nyS = lenS > 0.5 ? dxS / lenS : 1.0;

    Iso3D.drawLineRound(
      canvas,
      buttPt,
      hubPt,
      Iso3D.withAlpha(_phageTurquoise, 0.45),
      3.8,
    );
    const helixSteps = 6;
    for (var k = 0; k < helixSteps; k++) {
      final t0 = k / helixSteps;
      final t1 = (k + 1) / helixSteps;
      final w0 = PhageOmegaSkeletonRig.sampleLut(
            PhageOmegaSkeletonRig.helixSin,
            visualTime * 2.0 + t0 * math.pi * 3.0,
          ) *
          2.2;
      final w1 = PhageOmegaSkeletonRig.sampleLut(
            PhageOmegaSkeletonRig.helixSin,
            visualTime * 2.0 + t1 * math.pi * 3.0,
          ) *
          2.2;
      final b0x = buttPt.dx + dxS * t0;
      final b0y = buttPt.dy + dyS * t0;
      final b1x = buttPt.dx + dxS * t1;
      final b1y = buttPt.dy + dyS * t1;

      Iso3D.drawLineRound(
        canvas,
        Offset(b0x + nxS * w0, b0y + nyS * w0),
        Offset(b1x + nxS * w1, b1y + nyS * w1),
        _phageNeonPink,
        1.5,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset(b0x - nxS * w0, b0y - nyS * w0),
        Offset(b1x - nxS * w1, b1y - nyS * w1),
        _phageCyanCore,
        1.4,
      );
    }

    if (s >= 0.0) drawCrescentBlade();
  }

  /// Renders one articulated shoulder pauldron + arm (`Shoulder -> Elbow -> Gauntlet`)
  /// of **Nyx-Phage** from the DP memoization table (`side < 0` => Left `12..14`, `side > 0` => Right `15..17`).
  static void _drawNyxDpArmAndPauldron3D(
    Canvas canvas, {
    required double r,
    required double yaw,
    required double side,
    required bool hasUlt,
    required double c,
    required double s,
  }) {
    final sx = PhageOmegaSkeletonRig.screenX;
    final sy = PhageOmegaSkeletonRig.screenY;
    final bShoulder = side < 0 ? 12 : 15;
    final bElbow = bShoulder + 1;
    final bHand = bShoulder + 2;

    final pShoulder = Offset(sx[bShoulder], sy[bShoulder]);
    final pElbow = Offset(sx[bElbow], sy[bElbow]);
    final pHand = Offset(sx[bHand], sy[bHand]);

    // Faceted bio-capsid shoulder pauldron with glowing neon-magenta upper plate (`01_nyx_phage_solo.png`)
    Iso3D.drawPrism3D(
      canvas,
      cx: pShoulder.dx,
      cy: pShoulder.dy + r * 0.08 * Iso3D.zScale,
      sides: 6,
      radiusBottom: r * 0.25,
      radiusTop: r * 0.19,
      zBottom: 0,
      zTop: r * 0.22,
      yaw: yaw,
      wallColor: _phageAbyss,
      roofColor: _phageMagenta,
      rimColor: _phageNeonPink,
    );

    // Sculpted upper arm (`Shoulder -> Elbow`) + beveled forearm gauntlet (`Elbow -> Hand`)
    Iso3D.drawLineRound(canvas, pShoulder, pElbow, _phageAbyss, 3.3);
    Iso3D.drawLineRound(canvas, pShoulder, pElbow, _phageArmorLit, 1.6);
    Iso3D.fillCircle(canvas, pElbow, 1.5, _phageChitin);

    Iso3D.drawLineRound(canvas, pElbow, pHand, _phageChitin, 3.0);
    Iso3D.drawLineRound(canvas, pElbow, pHand, _phageTurquoise, 1.1);

    // Clawed gauntlet hand + viral energy spark (when unarmed) or grip highlight (when wielding Foice)
    Iso3D.fillCircle(canvas, pHand, 1.9, _phageAbyss);
    Iso3D.fillCircle(
      canvas,
      pHand,
      hasUlt ? 1.3 : 1.6,
      hasUlt ? _phageCyanCore : _phageNeonPink,
    );
  }

  /// Bespoke 3D skeletal-volumetric model for **Character 6 — Nyx-Phage** (`hero_virus`),
  /// 100% faithful to `Nyx_Phage_personagem_e_tropas.jpg` and solved in `O(B)` via
  /// `PhageOmegaSkeletonRig.solveNyxSovereignPoseDp` without recursion:
  /// - `Solo`: Grounded contrapposto bipedal stride (`Hip -> Knee -> Greave -> Boot`),
  ///   sculpted obsidian-violet bio-capsid armor with magenta vascular seams, translucent
  ///   thoracic DNA double-helix window, 4 S-curved 4-bone dorsal tentacles, faceted pauldrons,
  ///   crowned diamond/icosahedral helmet & cyan-turquoise `V`-visor;
  /// - `Montado`: Flexed knees anatomically astride *Serpente Quântica Helicoide* encircled
  ///   by a sweeping translucent cyan-turquoise orbital vortex halo;
  /// - `Supremo`: Radiant cyan-turquoise Holographic Omega (`Ω`) Halo behind head/shoulders +
  ///   two-handed diagonal grip on *Foice Molecular "Paciente Zero-Ω"*!
  static void _renderPhageOmegaHero3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    required bool drawGroundShadow,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    final baseAlt = mounted
        ? Iso3D.flyingHeroBaseAltitude +
            PhageOmegaSkeletonRig.sampleLut(
                  PhageOmegaSkeletonRig.helixSin,
                  visualTime,
                ) *
                2.0
        : 0.0;

    if (drawGroundShadow || !mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.16 : 1.88),
        depth: r * (mounted ? 1.82 : 1.68),
        altitudeZ: baseAlt,
      );
    }

    final auraY = cy - baseAlt * Iso3D.zScale;
    if (abilityReady || hasUlt) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * (hasUlt ? 2.32 : 2.18),
          height: r * (hasUlt ? 2.32 : 2.18) * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_phageMagenta, hasUlt ? 0.68 : 0.50),
        1.6,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 1.82,
          height: r * 1.82 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_phageTurquoise, 0.52),
        1.1,
      );
    }

    // Solve all 37 bones of Nyx-Phage once in `O(B)` bottom-up DP!
    PhageOmegaSkeletonRig.solveNyxSovereignPoseDp(
      cx: cx,
      cy: cy,
      r: r,
      baseAltitudeZ: baseAlt,
      cosYaw: c,
      sinYaw: s,
      visualTime: visualTime,
      walkPhase: walkPhase,
      isMoving: walkPhase != 0.0,
      mounted: mounted,
      hasUlt: hasUlt,
    );

    final sx = PhageOmegaSkeletonRig.screenX;
    final sy = PhageOmegaSkeletonRig.screenY;

    // Helper for articulated humanoid leg (`Hip -> Knee -> Boot`)
    void drawHumanoidLeg(int bHip) {
      final pHip = Offset(sx[bHip], sy[bHip]);
      final pKnee = Offset(sx[bHip + 1], sy[bHip + 1]);
      final pBoot = Offset(sx[bHip + 2], sy[bHip + 2]);

      // Sculpted obsidian-violet thigh + glowing magenta vertical seam
      Iso3D.drawLineRound(canvas, pHip, pKnee, _phageAbyss, 4.0);
      Iso3D.drawLineRound(canvas, pHip, pKnee, _phageArmorLit, 2.0);
      Iso3D.drawLineRound(canvas, pHip, pKnee, _phageMagenta, 0.85);

      // Tapered shin greave + combat boot
      Iso3D.drawLineRound(canvas, pKnee, pBoot, _phageObsidian, 3.5);
      Iso3D.drawLineRound(canvas, pKnee, pBoot, _phageChitin, 1.8);
      Iso3D.fillCircle(canvas, pBoot, 2.0, _phageAbyss);
      Iso3D.fillCircle(canvas, pBoot, 0.9, _phageMagenta);

      // Magenta-rimmed rounded knee armor (`01_nyx_phage_solo.png`)
      Iso3D.fillCircle(canvas, pKnee, 1.9, _phageMagenta);
      Iso3D.fillCircle(canvas, pKnee, 1.0, _phageNeonPink);
    }

    if (mounted) {
      final serpR = r * 0.98;
      final serpAlt = baseAlt - r * 0.14;

      // Rear arc of the sweeping cyan-turquoise orbital vortex halo (`02_nyx_phage_montado.png`)
      final vortexCenter = Offset(cx, cy - (baseAlt + r * 0.42) * Iso3D.zScale);
      final vortexRect = Rect.fromCenter(
        center: vortexCenter,
        width: r * 2.58,
        height: r * 2.16,
      );
      Iso3D.strokeArc(
        canvas,
        vortexRect,
        math.pi * 0.88,
        math.pi * 1.18,
        Iso3D.withAlpha(_phageTurquoise, 0.34),
        3.2,
      );
      Iso3D.strokeArc(
        canvas,
        vortexRect,
        math.pi * 0.92,
        math.pi * 1.10,
        Iso3D.withAlpha(_phageCyanCore, 0.62),
        1.2,
      );

      _drawPhageHelixSerpentBody3D(
        canvas,
        cx: cx,
        cy: cy,
        r: serpR,
        yaw: yaw,
        alt: serpAlt,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        ridden: true,
        drawHead: s < 0.0,
      );

      // Far-side flexed rider leg -> near-side flexed rider leg
      drawHumanoidLeg(farSide < 0 ? 6 : 9);
      drawHumanoidLeg(nearSide < 0 ? 6 : 9);

      if (s >= 0.0) {
        _drawPhageSerpentHead3D(
          canvas,
          cx: cx,
          cy: cy,
          r: serpR,
          yaw: yaw,
          alt: serpAlt,
          visualTime: visualTime,
          c: c,
          s: s,
        );
      }
    } else {
      // Grounded bipedal contrapposto legs (`farSide` leg behind `nearSide` leg!)
      drawHumanoidLeg(farSide < 0 ? 6 : 9);
      drawHumanoidLeg(nearSide < 0 ? 6 : 9);
    }

    // In Supreme State (`hasUlt`), draw the Holographic Omega (`Ω`) Halo behind Nyx-Phage when facing camera (`s >= 0`)!
    if (hasUlt && s >= 0.0) {
      _drawNyxOmegaHoloHalo3D(canvas, r: r, c: c, s: s);
    }

    // Sort all 4 DP dorsal tentacles by their midpoint camera depth `depthWy[b0 + 1]`
    for (var k = 0; k < 4; k++) {
      PhageOmegaSkeletonRig.sortIdx[k] = k;
      PhageOmegaSkeletonRig.sortDepth[k] =
          PhageOmegaSkeletonRig.depthWy[18 + k * 4 + 1];
    }
    PhageOmegaSkeletonRig.sortScratchByDepthAsc(4);

    // 1. Dorsal S-tentacles behind torso (`wy < 0`)
    for (var n = 0; n < 4; n++) {
      if (PhageOmegaSkeletonRig.sortDepth[n] < 0.0) {
        _drawNyxDpDorsalTentacle3D(canvas, PhageOmegaSkeletonRig.sortIdx[n]);
      }
    }

    // 2. Wielded Scythe behind torso when facing away (`s < 0`), plus far-side arm
    if (hasUlt && s < 0.0) {
      _drawNyxWieldedMolecularScythe3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }
    _drawNyxDpArmAndPauldron3D(
      canvas,
      r: r,
      yaw: yaw,
      side: farSide,
      hasUlt: hasUlt,
      c: c,
      s: s,
    );

    // 3. Sculpted Pelvis & Athletic Obsidian-Violet Bio-Capsid Torso + Translucent Chest DNA Double-Helix
    final pelvisZ = PhageOmegaSkeletonRig.modelZ[0];
    final thoraxZ = PhageOmegaSkeletonRig.modelZ[2];
    final torsoZ0 = pelvisZ - r * 0.06;
    final torsoZ1 = thoraxZ + r * 0.24;

    // Armored pelvic waist plate
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.32,
      radiusTop: r * 0.36,
      zBottom: torsoZ0 - r * 0.08,
      zTop: torsoZ0 + r * 0.12,
      yaw: yaw,
      wallColor: _phageObsidian,
      roofColor: _phageAbyss,
      rimColor: _phageMagenta,
    );

    // Sculpted hexagonal bio-capsid chest armor
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.36,
      radiusTop: r * 0.48,
      zBottom: torsoZ0 + r * 0.08,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.88,
      stretchY: 1.06,
      wallColor: _phageAbyss,
      roofColor: _phageChitin,
      rimColor: _phageMagenta,
    );

    // Curved cervical dorsal horn/fin behind right shoulder (`01_nyx_phage_solo.png`)
    final hornRoot =
        Iso3D.project(cx, cy, -r * 0.08, -r * 0.28, torsoZ1 - r * 0.04, c, s);
    final hornTip =
        Iso3D.project(cx, cy, -r * 0.22, -r * 0.42, torsoZ1 + r * 0.34, c, s);
    Iso3D.drawLineRound(canvas, hornRoot, hornTip, _phageArmorLit, 2.2);
    Iso3D.drawLineRound(canvas, hornRoot, hornTip, _phageNeonPink, 0.9);

    // Front Sternal Translucent Chamber housing the Cyan-Magenta DNA Double-Helix (`s >= -0.06`)!
    if (s >= -0.06) {
      final chestBot =
          Iso3D.project(cx, cy, r * 0.38, 0, torsoZ0 + r * 0.14, c, s);
      final chestTop =
          Iso3D.project(cx, cy, r * 0.42, 0, torsoZ1 - r * 0.10, c, s);
      final chestMid = Offset(
        (chestBot.dx + chestTop.dx) * 0.5,
        (chestBot.dy + chestTop.dy) * 0.5,
      );
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: chestMid,
          width: r * 0.36,
          height: r * 0.50,
        ),
        Iso3D.withAlpha(_phageMagenta, 0.36),
      );
      // 2-turn figure-8 DNA double helix inside the sternum!
      for (var turn = 0; turn < 2; turn++) {
        final zA = torsoZ0 + r * (0.16 + turn * 0.20);
        final zB = zA + r * 0.20;
        final l0 = Iso3D.project(cx, cy, r * 0.41, -r * 0.10, zA, c, s);
        final r1 = Iso3D.project(cx, cy, r * 0.42, r * 0.10, zB, c, s);
        final r0 = Iso3D.project(cx, cy, r * 0.41, r * 0.10, zA, c, s);
        final l1 = Iso3D.project(cx, cy, r * 0.42, -r * 0.10, zB, c, s);
        Iso3D.drawLineRound(canvas, l0, r1, _phageCyanCore, 1.3);
        Iso3D.drawLineRound(canvas, r0, l1, _phageNeonPink, 1.2);
      }
    }

    // 4. Dorsal S-tentacles in front of back armor (`wy >= 0`)
    for (var n = 0; n < 4; n++) {
      if (PhageOmegaSkeletonRig.sortDepth[n] >= 0.0) {
        _drawNyxDpDorsalTentacle3D(canvas, PhageOmegaSkeletonRig.sortIdx[n]);
      }
    }

    // 5. Prismatic Diamond/Icosahedral Helmet + Sagittal Crest + Cyan-Turquoise `V`-Visor!
    final headZ = torsoZ1 + r * 0.03;
    final headBase = Iso3D.project(cx, cy, r * 0.05, 0, headZ, c, s);
    Iso3D.drawPrism3D(
      canvas,
      cx: headBase.dx,
      cy: headBase.dy,
      sides: 6,
      radiusBottom: r * 0.31,
      radiusTop: r * 0.22,
      zBottom: 0,
      zTop: r * 0.38,
      yaw: yaw,
      wallColor: _phageChitin,
      roofColor: _phageArmorLit,
      rimColor: _phageNeonPink,
    );
    // Pointed diamond crown apex + lateral crown hornlets (`01_nyx_phage_solo.png`)
    final crownApex =
        Iso3D.project(cx, cy, r * 0.04, 0, headZ + r * 0.50, c, s);
    final browLeft =
        Iso3D.project(cx, cy, r * 0.14, -r * 0.28, headZ + r * 0.30, c, s);
    final browRight =
        Iso3D.project(cx, cy, r * 0.14, r * 0.28, headZ + r * 0.30, c, s);
    final browCenter =
        Iso3D.project(cx, cy, r * 0.31, 0, headZ + r * 0.27, c, s);
    Iso3D.drawLineRound(canvas, browLeft, crownApex, _phageNeonPink, 1.3);
    Iso3D.drawLineRound(canvas, browRight, crownApex, _phageNeonPink, 1.3);
    Iso3D.drawLineRound(canvas, browCenter, crownApex, _phageMagenta, 1.5);

    // Glowing Cyan-Turquoise `V`-Visor (`#2DD4BF` + `#67E8F9`) on front face!
    if (s >= -0.08) {
      final vL =
          Iso3D.project(cx, cy, r * 0.29, -r * 0.20, headZ + r * 0.26, c, s);
      final vR =
          Iso3D.project(cx, cy, r * 0.29, r * 0.20, headZ + r * 0.26, c, s);
      final vChin =
          Iso3D.project(cx, cy, r * 0.33, 0, headZ + r * 0.08, c, s);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(vL.dx, vL.dy)
        ..lineTo(vR.dx, vR.dy)
        ..lineTo(vChin.dx, vChin.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageTurquoise);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageCyanCore, 1.1, round: true);
      Iso3D.drawLineRound(canvas, browCenter, vChin, _phageMagenta, 0.9);
    }

    // 6. Near-side arm & two-handed Foice Molecular when facing camera (`s >= 0`)!
    _drawNyxDpArmAndPauldron3D(
      canvas,
      r: r,
      yaw: yaw,
      side: nearSide,
      hasUlt: hasUlt,
      c: c,
      s: s,
    );
    if (hasUlt && s >= 0.0) {
      _drawNyxWieldedMolecularScythe3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // When viewed from behind (`s < 0`), Holographic Omega (`Ω`) Halo is nearer than Nyx-Phage's back!
    if (hasUlt && s < 0.0) {
      _drawNyxOmegaHoloHalo3D(canvas, r: r, c: c, s: s);
    }

    // Front orbital vortex particles in Mounted state (`02_nyx_phage_montado.png`)
    if (mounted) {
      final vortexCenter = Offset(cx, cy - (baseAlt + r * 0.42) * Iso3D.zScale);
      for (var k = 0; k < 3; k++) {
        final ang = visualTime * 1.5 + k * 2.05;
        final px = vortexCenter.dx + math.cos(ang) * r * 1.24;
        final py = vortexCenter.dy + math.sin(ang) * r * 0.96;
        Iso3D.fillCircle(
          canvas,
          Offset(px, py),
          1.4,
          k.isEven ? _phageCyanCore : _phageNeonPink,
        );
      }
    }

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.36,
        radius: r * 1.44,
        shieldColor: primary,
        intensity: (0.42 + shieldRatio * 0.44).clamp(0.32, 0.88),
      );
    }
  }

  static void _renderSovereignHero3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool mounted,
    required bool hasUlt,
    required bool abilityReady,
    required double shieldRatio,
    bool drawGroundShadow = true,
    double recoilProgress = 0.0,
  }) {
    if (faction == FactionId.solarHuman) {
      _renderSolarArchonHero3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: mounted,
        hasUlt: hasUlt,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
        recoilProgress: recoilProgress,
      );
      return;
    }
    if (faction == FactionId.axiomMachine) {
      _renderAxiomDemiurgeHero3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: mounted,
        hasUlt: hasUlt,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
      );
      return;
    }
    if (faction == FactionId.chromeCyborg) {
      _renderChromeValkyrieHero3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: mounted,
        hasUlt: hasUlt,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
      );
      return;
    }
    if (faction == FactionId.astralAlien) {
      _renderAstralHierarchHero3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: mounted,
        hasUlt: hasUlt,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
      );
      return;
    }
    if (faction == FactionId.gaiaMonster) {
      _renderGaiaTitanHero3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: mounted,
        hasUlt: hasUlt,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
      );
      return;
    }

    if (faction == FactionId.phageVirus) {
      _renderPhageOmegaHero3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
        mounted: mounted,
        hasUlt: hasUlt,
        abilityReady: abilityReady,
        shieldRatio: shieldRatio,
        drawGroundShadow: drawGroundShadow,
      );
      return;
    }

    final flies = mounted &&
        (faction == FactionId.axiomMachine ||
            faction == FactionId.astralAlien ||
            faction == FactionId.phageVirus);
    final baseAlt = flies
        ? Iso3D.flyingHeroBaseAltitude + math.sin(visualTime) * 2.2
        : (mounted ? 5.5 : 0.0);

    if (drawGroundShadow || !flies) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * 2.1,
        depth: r * 1.9,
        altitudeZ: baseAlt,
      );
    }

    if (abilityReady) {
      final auraY = cy - baseAlt * Iso3D.zScale;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.45,
          height: r * 2.45 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(accent, 0.55),
        1.9,
      );
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);

    // If mounted, render the 3D Steed chassis/wings beneath the Sovereign!
    if (mounted) {
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        zBottom: baseAlt * 0.4,
        zTop: baseAlt + r * 0.25,
        halfLenX: r * 1.05,
        halfWidY: r * 0.52,
        topTaper: 0.78,
        baseColor: Iso3D.shade(accent, 0.75),
        topColor: accent,
        rimColor: primary,
      );
      if (flies) {
        final flap = math.sin(visualTime * 3.0) * r * 0.35;
        final wingCol = Iso3D.withAlpha(accent, 0.82);
        for (final side in const <double>[-1.0, 1.0]) {
          final root =
              Iso3D.project(cx, cy, 0, side * r * 0.3, baseAlt + 2, c, s);
          final tip = Iso3D.project(
            cx,
            cy,
            -r * 0.55,
            side * r * 1.65,
            baseAlt + 5 + flap,
            c,
            s,
          );
          final trail = Iso3D.project(
            cx,
            cy,
            -r * 0.95,
            side * r * 0.65,
            baseAlt + 1,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(root.dx, root.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(trail.dx, trail.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, wingCol);
        }
      }
    } else {
      // Articulated 3D Hero legs
      final femurCol = Iso3D.shade(primary, 0.72);
      for (final side in const <double>[-1.0, 1.0]) {
        final stride =
            math.sin(walkPhase + (side < 0 ? 0 : math.pi)) * r * 0.28;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: 0,
          hipLy: side * r * 0.28,
          hipLz: r * 0.42,
          footLx: stride,
          footLy: side * r * 0.32,
          kneeLiftZ: r * 0.14,
          femurColor: femurCol,
          tibiaColor: const Color(0xFF334155),
          thickness: 2.8,
        );
      }
    }

    // 3D Armored Torso + Shoulder Pauldrons + Sovereign Head Dome
    final torsoZ0 = baseAlt + r * 0.36;
    final torsoZ1 = torsoZ0 + r * 0.78;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      halfLenX: r * 0.52,
      halfWidY: r * 0.64,
      topTaper: 1.08,
      baseColor: primary,
      topColor: Iso3D.tint(primary, Colors.white, 0.35),
      rimColor: accent,
    );

    // Shoulder pauldrons
    for (final side in const <double>[-0.68, 0.68]) {
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        bx: 0,
        by: side * r,
        zBottom: torsoZ1 - r * 0.24,
        zTop: torsoZ1 + r * 0.12,
        halfLenX: r * 0.32,
        halfWidY: r * 0.24,
        baseColor: accent,
        rimColor: Colors.white,
      );
    }

    // Head / Helmet / Core Dome
    final headPt = Iso3D.project(cx, cy, r * 0.08, 0, torsoZ1, c, s);
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.36,
      fullSphere: true,
      domeColor: Colors.white,
      collarColor: accent,
    );

    // Wielded Legendary Ultimate Weapon in 3D!
    if (hasUlt) {
      final grip =
          Iso3D.project(cx, cy, r * 0.25, r * 0.68, torsoZ0 + r * 0.45, c, s);
      final tip =
          Iso3D.project(cx, cy, r * 2.15, r * 0.55, torsoZ0 + r * 0.72, c, s);
      Iso3D.drawLineRound(canvas, grip, tip, accent, 4.2);
      Iso3D.drawLineRound(canvas, grip, tip, Colors.white, 1.8);
      Iso3D.fillCircle(canvas, tip, 4.4, primary);
      Iso3D.fillCircle(canvas, tip, 2.2, Colors.white);
    }

    // 3D Translucent Spherical Shield Dome (`7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`)
    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.35,
        radius: r * 1.48,
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
      );
    }
  }

  /// 6 Faction-Exclusive 3D Constructors (`images.jpg` 8-wheel `"Gatherer"`, `ol4.jpg` hover-drone, etc.).
  static void _renderConstructor3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    double wheelPhase = 0.0,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.1,
      depth: r * 1.7,
    );
    final c = math.cos(yaw);
    final s = math.sin(yaw);

    switch (faction) {
      case FactionId.solarHuman:
        // `bld_solar` — Engenheiro Sináptico Lúmen-4 (`04_bld_solar_engenheiro_sinaptico_lumen_4.png`):
        // Heavy 6x6 pearl-gold synaptic engineering vehicle driven by `SolarSkeletalRig.engineer` (`O(1)` DP):
        // - 3 large treaded wheel pairs with golden rims & phase-staggered vertical bogie suspension;
        // - Angular beveled panoramic cyan-glass cab + white-platinum utility cabin + front bumper fog lights;
        // - Roof-left 3-DOF articulated robotic crane (`crane_turret_mount -> boom -> forearm -> dual gripper`);
        // - Dual rear horizontal glowing cyan capacitor cylinders in a golden dorsal cradle!
        final engRig = SolarSkeletalRig.engineer;
        engRig.solveEngineerPose(
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
          visualTime: visualTime,
          walkPhase: walkPhase,
        );
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawAxleWheelsSide(bool farSidePass) {
          _axleXScratch3[0] = engRig.worldLx(LumenEngineerRig.bAxleRearWheels);
          _axleXScratch3[1] = engRig.worldLx(LumenEngineerRig.bAxleMidWheels);
          _axleXScratch3[2] = engRig.worldLx(LumenEngineerRig.bAxleFrontWheels);
          final wRad = r * 0.205;
          _axleZScratch3[0] = math.max(wRad * 0.94, engRig.worldLz(LumenEngineerRig.bAxleRearWheels) + r * 0.04);
          _axleZScratch3[1] = math.max(wRad * 0.94, engRig.worldLz(LumenEngineerRig.bAxleMidWheels) + r * 0.04);
          _axleZScratch3[2] = math.max(wRad * 0.94, engRig.worldLz(LumenEngineerRig.bAxleFrontWheels) + r * 0.04);
          VehicleWheelSystem3D.renderWheeledAxleSide3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            wheelPhase: wheelPhase,
            farSide: farSidePass,
            axleHalfLength: r * 0.72,
            axleHalfWidth: r * 0.55,
            wheelRadius: wRad,
            tireWidth: r * 0.22,
            wheelCenterZ: wRad * 0.96,
            axleCount: 3,
            style: WheelVisualStyle.solarIndustrial,
            primary: primary,
            accent: accent,
            customAxleXs: _axleXScratch3,
            customAxleZs: _axleZScratch3,
          );
        }

        void drawDualRearCapacitors() {
          final zCh = engRig.worldLz(LumenEngineerRig.bChassis6x6);
          // Golden dorsal cargo cradle
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: -r * 0.44,
            by: 0,
            zBottom: zCh + r * 0.26,
            zTop: zCh + r * 0.62,
            halfLenX: r * 0.50,
            halfWidY: r * 0.54,
            topTaper: 0.90,
            baseColor: _solarGold,
            topColor: _solarCore,
            rimColor: _solarPearl,
          );
          // Twin horizontal glowing cyan cylindrical capacitor cores (`far -> near`)
          final capPulse = 0.84 + 0.16 * math.sin(visualTime * 2.0);
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farSide : nearSide;
            final cRear = Iso3D.project(
              cx,
              cy,
              -r * 0.82,
              side * r * 0.46,
              zCh + r * 0.44,
              c,
              s,
            );
            final cFront = Iso3D.project(
              cx,
              cy,
              -r * 0.14,
              side * r * 0.46,
              zCh + r * 0.44,
              c,
              s,
            );
            Iso3D.drawLineRound(
              canvas,
              cRear,
              cFront,
              _solarCyan,
              3.4 * capPulse,
            );
            Iso3D.drawLineRound(canvas, cRear, cFront, Colors.white, 1.3);
            Iso3D.fillCircle(canvas, cRear, 1.8, _solarGold);
            Iso3D.fillCircle(canvas, cFront, 1.8, _solarGold);
          }
        }

        void drawAngularPanoramicCab() {
          final zCh = engRig.worldLz(LumenEngineerRig.bChassis6x6);
          // White-platinum mid utility compartment behind windshield
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.18,
            by: 0,
            zBottom: zCh + r * 0.28,
            zTop: zCh + r * 0.68,
            halfLenX: r * 0.26,
            halfWidY: r * 0.52,
            topTaper: 0.92,
            baseColor: _solarPlatinum,
            topColor: _solarPearl,
            rimColor: _solarGold,
          );
          // Angular beveled forward panoramic cyan-glass cockpit (`04`)
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.62,
            by: 0,
            zBottom: zCh + r * 0.22,
            zTop: zCh + r * 0.62,
            halfLenX: r * 0.34,
            halfWidY: r * 0.50,
            topTaper: 0.74,
            baseColor: _solarGold,
            topColor: _solarCyan,
            rimColor: _solarPearl,
          );
          // Sloped front cyan panoramic windshield + silver bumper with cyan fog lights
          if (s >= -0.25) {
            final wsBL = Iso3D.project(
              cx,
              cy,
              r * 0.94,
              -r * 0.38,
              zCh + r * 0.28,
              c,
              s,
            );
            final wsBR = Iso3D.project(
              cx,
              cy,
              r * 0.94,
              r * 0.38,
              zCh + r * 0.28,
              c,
              s,
            );
            final wsTR = Iso3D.project(
              cx,
              cy,
              r * 0.56,
              r * 0.34,
              zCh + r * 0.60,
              c,
              s,
            );
            final wsTL = Iso3D.project(
              cx,
              cy,
              r * 0.56,
              -r * 0.34,
              zCh + r * 0.60,
              c,
              s,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(wsBL.dx, wsBL.dy)
              ..lineTo(wsBR.dx, wsBR.dy)
              ..lineTo(wsTR.dx, wsTR.dy)
              ..lineTo(wsTL.dx, wsTL.dy)
              ..close();
            Iso3D.fillPath(
              canvas,
              Iso3D.scratchPath,
              Iso3D.withAlpha(_solarCyan, 0.88),
            );
            Iso3D.drawLineRound(canvas, wsTL, wsBR, Colors.white, 1.0);
            for (final hlSide in const <double>[-0.34, 0.34]) {
              final hl = Iso3D.project(
                cx,
                cy,
                r * 1.02,
                hlSide * r,
                zCh + r * 0.12,
                c,
                s,
              );
              Iso3D.fillCircle(canvas, hl, 1.6, _solarCyan);
              Iso3D.fillCircle(canvas, hl, 0.8, Colors.white);
            }
          }
        }

        void drawRoofLeft3DofCrane() {
          final mountPt = engRig.screenPt(LumenEngineerRig.bCraneTurretMount);
          final boomPt = engRig.screenPt(LumenEngineerRig.bCraneBoom);
          final forearmPt = engRig.screenPt(LumenEngineerRig.bCraneForearm);
          final gripPt = engRig.screenPt(LumenEngineerRig.bSynapticGripper);

          Iso3D.fillCircle(canvas, mountPt, 2.4, _solarPlatinumShade);
          Iso3D.drawLineRound(canvas, mountPt, boomPt, _solarGold, 2.8);
          Iso3D.drawLineRound(canvas, mountPt, boomPt, _solarUndersuit, 1.1);
          Iso3D.fillCircle(canvas, boomPt, 2.0, _solarPearl);
          Iso3D.fillCircle(canvas, boomPt, 1.0, _solarCyan);
          Iso3D.drawLineRound(canvas, boomPt, forearmPt, _solarGold, 2.4);
          Iso3D.drawLineRound(canvas, forearmPt, gripPt, _solarPlatinum, 2.0);
          // Dual curved mechanical pincer claws (`garra dupla`)
          Iso3D.fillCircle(canvas, gripPt, 1.9, _solarPlatinumShade);
          for (final clawSign in const <double>[-1.0, 1.0]) {
            final clawTip = Offset(
              gripPt.dx + clawSign * r * 0.14,
              gripPt.dy + r * 0.16,
            );
            Iso3D.drawLineRound(canvas, gripPt, clawTip, _solarPearl, 1.5);
          }
          Iso3D.fillCircle(canvas, gripPt, 1.0, _solarCyan);
        }

        // PASS 1: Far-side 3 extruded cylindrical 3D wheels (`w_y < 0`, occluded by chassis!)
        drawAxleWheelsSide(true);
        // 2. Crane behind cab when left flank (`y < 0`) is on the far side (`c >= 0`)
        if (c >= 0.0) drawRoofLeft3DofCrane();

        // PASS 2: Lower pearl-gold 6x6 chassis bed & recessed wheel-well fenders
        final zChassis = engRig.worldLz(LumenEngineerRig.bChassis6x6);
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: 0.0,
          by: 0.0,
          zBottom: zChassis - r * 0.02,
          zTop: zChassis + r * 0.29,
          halfLenX: r * 1.02,
          halfWidY: r * 0.62,
          topTaper: 0.94,
          baseColor: _solarPlatinumShade,
          topColor: _solarGold,
          rimColor: _solarPearl,
        );

        // 4. Longitudinal back-to-front ordering of rear capacitors vs angular cab
        if (s >= 0.0) {
          drawDualRearCapacitors();
          drawAngularPanoramicCab();
        } else {
          drawAngularPanoramicCab();
          drawDualRearCapacitors();
        }

        // 5. Crane in front of cab when left flank (`y < 0`) is on the near side (`c < 0`)
        if (c < 0.0) drawRoofLeft3DofCrane();
        // PASS 3: Near-side 3 extruded cylindrical 3D wheels tucked flush into wheel wells!
        drawAxleWheelsSide(false);

      case FactionId.chromeCyborg:
        // `bld_cyborg` — Tecno-Forjador Vulcano-7 (`04_bld_cyborg_tecno_forjador_vulcano_7.png`):
        // 360° Painter-sorted 8x8 heavy truck driven by `CyborgKinematicDpTable` (`O(1)`):
        // 4 treaded wheel axles with suspension oscillation, beveled military cab with dual dark
        // windshields + front grille + amber headlights, open rear crucible bed with bubbling
        // yellow-orange molten magma + smoke, and 4-joint dorsal crane + dual pincer claw over magma!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final phaseQ = CyborgKinematicDpTable.quantizePhase(walkPhase);
        final magmaPulse = CyborgKinematicDpTable.boneAux(
          CyborgRigId.vulcanoBuilder,
          phaseQ,
          CyborgKinematicDpTable.bVulcanoCrucibleBed,
        );

        void drawSideWheels8x8(bool farSidePass) {
          final wRad = r * 0.195;
          for (var ax = 0; ax < 4; ax++) {
            _axleXScratch4[ax] = CyborgKinematicDpTable.boneGx(
                  CyborgRigId.vulcanoBuilder,
                  phaseQ,
                  CyborgKinematicDpTable.bVulcanoAxle0 + ax,
                ) *
                r;
            _axleZScratch4[ax] = math.max(
              wRad * 0.94,
              (0.19 +
                      CyborgKinematicDpTable.boneGz(
                        CyborgRigId.vulcanoBuilder,
                        phaseQ,
                        CyborgKinematicDpTable.bVulcanoAxle0 + ax,
                      ))
                  .clamp(0.14, 0.30) *
                  r,
            );
          }
          VehicleWheelSystem3D.renderWheeledAxleSide3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            wheelPhase: wheelPhase,
            farSide: farSidePass,
            axleHalfLength: r * 0.80,
            axleHalfWidth: r * 0.58,
            wheelRadius: wRad,
            tireWidth: r * 0.22,
            wheelCenterZ: wRad * 0.96,
            axleCount: 4,
            style: WheelVisualStyle.cyborgMilitary,
            primary: primary,
            accent: accent,
            customAxleXs: _axleXScratch4,
            customAxleZs: _axleZScratch4,
          );
          final side = farSidePass ? farSide : nearSide;
          // Glowing orange lower crucible thermal conduit on rear flank
          final pipe0 = Iso3D.project(
            cx,
            cy,
            -r * 0.18,
            side * r * 0.62,
            r * 0.34,
            c,
            s,
          );
          final pipe1 = Iso3D.project(
            cx,
            cy,
            -r * 0.92,
            side * r * 0.58,
            r * 0.42,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, pipe0, pipe1, _cyborgAmber, 1.7);
        }

        void drawRearMagmaCrucible() {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: -r * 0.38,
            by: 0,
            zBottom: r * 0.22,
            zTop: r * 0.84,
            halfLenX: r * 0.62,
            halfWidY: r * 0.62,
            topTaper: 1.06,
            baseColor: _cyborgTitaniumDark,
            topColor: _cyborgTitaniumMid,
            rimColor: _cyborgChromeShade,
          );
          // Open rectangular bubbling yellow-orange molten magma pool on crucible roof!
          final m0 = Iso3D.project(cx, cy, -r * 0.86, -r * 0.48, r * 0.85, c, s);
          final m1 = Iso3D.project(cx, cy, r * 0.10, -r * 0.48, r * 0.85, c, s);
          final m2 = Iso3D.project(cx, cy, r * 0.10, r * 0.48, r * 0.85, c, s);
          final m3 = Iso3D.project(cx, cy, -r * 0.86, r * 0.48, r * 0.85, c, s);
          Iso3D.scratchPath
            ..reset()
            ..moveTo(m0.dx, m0.dy)
            ..lineTo(m1.dx, m1.dy)
            ..lineTo(m2.dx, m2.dy)
            ..lineTo(m3.dx, m3.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgAmber);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _cyborgCrimson, 1.4);

          final poolCenter = Iso3D.project(cx, cy, -r * 0.38, 0, r * 0.86, c, s);
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: poolCenter,
              width: r * 0.72 * magmaPulse,
              height: r * 0.48 * Iso3D.tiltY * magmaPulse,
            ),
            _cyborgSolarCore,
          );
          // Rising dark foundry smoke puff above molten magma
          final smokeT = ((visualTime / (2.0 * math.pi)) * 2.0) % 1.0;
          final smokePt = Iso3D.project(
            cx,
            cy,
            -r * 0.48,
            0,
            r * (0.98 + smokeT * 0.56),
            c,
            s,
          );
          Iso3D.fillCircle(
            canvas,
            smokePt,
            2.0 + smokeT * 2.4,
            Iso3D.withAlpha(const Color(0xFF52525B), (1.0 - smokeT) * 0.42),
          );
        }

        void drawDorsalCrane4Joints() {
          final jBase = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.vulcanoBuilder,
            phaseQ,
            CyborgKinematicDpTable.bVulcanoCraneBase,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final jBoom = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.vulcanoBuilder,
            phaseQ,
            CyborgKinematicDpTable.bVulcanoCraneBoom,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final jFore = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.vulcanoBuilder,
            phaseQ,
            CyborgKinematicDpTable.bVulcanoCraneForearm,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final jClaw = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.vulcanoBuilder,
            phaseQ,
            CyborgKinematicDpTable.bVulcanoDualPincer,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final pincerOpen = CyborgKinematicDpTable.boneAux(
            CyborgRigId.vulcanoBuilder,
            phaseQ,
            CyborgKinematicDpTable.bVulcanoDualPincer,
          );

          Iso3D.drawLineRound(canvas, jBase, jBoom, _cyborgTitaniumMid, 3.4);
          Iso3D.drawLineRound(canvas, jBase, jBoom, _cyborgChromeShade, 1.8);
          Iso3D.fillCircle(canvas, jBoom, 2.0, _cyborgChrome);
          Iso3D.drawLineRound(canvas, jBoom, jFore, _cyborgChromeShade, 2.8);
          Iso3D.fillCircle(canvas, jFore, 1.7, _cyborgAmber);
          Iso3D.drawLineRound(canvas, jFore, jClaw, _cyborgTitaniumMid, 2.2);
          // Open dual chrome pincer claws hovering above magma pool
          final spread = 2.6 + pincerOpen * 1.4;
          Iso3D.drawLineRound(
            canvas,
            jClaw,
            Offset(jClaw.dx - spread, jClaw.dy + 3.6),
            _cyborgChrome,
            1.6,
          );
          Iso3D.drawLineRound(
            canvas,
            jClaw,
            Offset(jClaw.dx + spread, jClaw.dy + 3.6),
            _cyborgChrome,
            1.6,
          );
        }

        void drawForwardMilitaryCab() {
          // Main cab cabin
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.48,
            by: 0,
            zBottom: r * 0.24,
            zTop: r * 0.94,
            halfLenX: r * 0.34,
            halfWidY: r * 0.56,
            topTaper: 0.84,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChromeShade,
            rimColor: _cyborgChrome,
          );
          // Forward stepped armored engine hood & heavy bumper
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.88,
            by: 0,
            zBottom: r * 0.20,
            zTop: r * 0.62,
            halfLenX: r * 0.22,
            halfWidY: r * 0.54,
            topTaper: 0.92,
            baseColor: _cyborgTitaniumDark,
            topColor: _cyborgChromeShade,
            rimColor: _cyborgChrome,
          );
          if (s >= -0.14) {
            // Dual dark armored windshields + front radiator grille + amber headlights!
            for (final wSide in const <double>[-0.24, 0.24]) {
              final wL = Iso3D.project(
                cx,
                cy,
                r * 0.80,
                (wSide - 0.14) * r,
                r * 0.74,
                c,
                s,
              );
              final wR = Iso3D.project(
                cx,
                cy,
                r * 0.80,
                (wSide + 0.14) * r,
                r * 0.74,
                c,
                s,
              );
              Iso3D.drawLineRound(canvas, wL, wR, const Color(0xFF18181B), 2.8);
              Iso3D.drawLineRound(canvas, wL, wR, _cyborgCrimson, 0.9);
            }
            for (final hSide in const <double>[-0.38, 0.38]) {
              final lamp = Iso3D.project(
                cx,
                cy,
                r * 1.10,
                hSide * r,
                r * 0.42,
                c,
                s,
              );
              Iso3D.fillCircle(canvas, lamp, 1.6, _cyborgAmber);
              Iso3D.fillCircle(canvas, lamp, 0.8, _cyborgSolarCore);
            }
          }
        }

        // PASS 1: Far-side 4 extruded cylindrical 3D wheels (`8×8` occluded behind chassis)
        drawSideWheels8x8(true);
        // PASS 2: Lower armored 8x8 chassis bed + magma crucible + military cab + crane
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: 0.0,
          by: 0.0,
          zBottom: r * 0.12,
          zTop: r * 0.36,
          halfLenX: r * 1.04,
          halfWidY: r * 0.62,
          topTaper: 0.94,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgChromeShade,
        );
        if (s >= 0.0) {
          drawRearMagmaCrucible();
          drawDorsalCrane4Joints();
          drawForwardMilitaryCab();
        } else {
          drawForwardMilitaryCab();
          drawRearMagmaCrucible();
          drawDorsalCrane4Joints();
        }
        // PASS 3: Near-side 4 extruded cylindrical 3D wheels (`8×8` tucked flush under fenders)
        drawSideWheels8x8(false);

      case FactionId.axiomMachine:
        // `bld_axiom` — Drone Arquimedes-X (`04_bld_axiom_drone_arquimedes_x.png`):
        // Beveled octagonal chrome-silver & dark-titanium hull with top circular servo ring + vertical
        // antenna, large front circular cyan optical lens in beveled bezel, 2 rear cylindrical thrusters
        // with cyan jet plumes, 2 ventral laser emitters & 2 lower multi-articulated manipulator arms
        // (`Shoulder -> Elbow -> Wrist -> Dual Pincers`) solved via `AxiomSkeletalRig` (`O(1)` DP)!
        final pose = AxiomSkeletalRig.solvePoseDP(
          archetype: AxiomRigArchetype.droneBuilder,
          visualTime: visualTime,
          isMoving: _activeAxiomIsMoving,
        );
        final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
        final pincerOpen = AxiomSkeletalRig.dpDronePincerOpen[pIdx] * r;
        final plumePulse = AxiomSkeletalRig.dpNacelleThrustPulse[pIdx];
        final hover = 3.2 + pose.worldZ[AxiomSkeletalRig.bDroneHull] * r;
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawRearThrustersAndSidePods(double side) {
          // Lateral cylindrical auxiliary emitter pod (`04_bld_axiom_drone_arquimedes_x.png`)
          final podIn =
              Iso3D.project(cx, cy, -r * 0.06, side * r * 0.68, hover + r * 0.24, c, s);
          final podOut =
              Iso3D.project(cx, cy, -r * 0.02, side * r * 1.12, hover + r * 0.16, c, s);
          Iso3D.drawLineRound(canvas, podIn, podOut, _axiomTitanium, 4.4);
          Iso3D.drawLineRound(canvas, podIn, podOut, _axiomChrome, 2.5);
          Iso3D.fillCircle(canvas, podOut, 1.5, _axiomQuantumCyan);

          // Rear thruster nozzle + cyan ionic jet plume
          final bThr = side < 0
              ? AxiomSkeletalRig.bDroneThrusterL
              : AxiomSkeletalRig.bDroneThrusterR;
          final thrX = pose.worldX[bThr] * r;
          final thrY = pose.worldY[bThr] * r;
          final thrZ = 3.2 + pose.worldZ[bThr] * r;
          final nozIn = Iso3D.project(cx, cy, thrX + r * 0.22, thrY, thrZ, c, s);
          final nozOut = Iso3D.project(cx, cy, thrX, thrY, thrZ, c, s);
          final plumeTip = Iso3D.project(
            cx,
            cy,
            thrX - r * (0.48 + 0.22 * plumePulse),
            thrY,
            thrZ + r * 0.04,
            c,
            s,
          );
          Iso3D.drawLineRound(
            canvas,
            nozOut,
            plumeTip,
            Iso3D.withAlpha(_axiomQuantumCyan, 0.44),
            5.2,
          );
          Iso3D.drawLineRound(canvas, nozOut, plumeTip, _axiomGlow, 2.4);
          Iso3D.drawLineRound(canvas, nozIn, nozOut, _axiomAbyss, 5.2);
          Iso3D.drawLineRound(canvas, nozIn, nozOut, _axiomChrome, 3.1);
          Iso3D.fillCircle(canvas, nozOut, 1.6, Colors.white);
        }

        void drawManipulatorArmAndLaser(double side) {
          final isLeft = side < 0.0;
          // Ventral laser emitter barrel
          final bLas = isLeft
              ? AxiomSkeletalRig.bDroneLaserL
              : AxiomSkeletalRig.bDroneLaserR;
          final lRoot = Iso3D.project(
            cx,
            cy,
            r * 0.18,
            side * r * 0.28,
            hover + r * 0.04,
            c,
            s,
          );
          final lTip = Iso3D.project(
            cx,
            cy,
            pose.worldX[bLas] * r + r * 0.28,
            pose.worldY[bLas] * r,
            3.2 + pose.worldZ[bLas] * r - r * 0.08,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, lRoot, lTip, _axiomAbyss, 3.2);
          Iso3D.drawLineRound(canvas, lRoot, lTip, _axiomChrome, 1.7);
          Iso3D.fillCircle(canvas, lTip, 2.0, _axiomQuantumCyan);
          Iso3D.fillCircle(canvas, lTip, 0.9, Colors.white);

          // Multi-articulated 3-joint manipulator arm + dual glowing pincers
          final bSh = isLeft
              ? AxiomSkeletalRig.bDroneShoulderL
              : AxiomSkeletalRig.bDroneShoulderR;
          final bEl = isLeft
              ? AxiomSkeletalRig.bDroneElbowL
              : AxiomSkeletalRig.bDroneElbowR;
          final bWr = isLeft
              ? AxiomSkeletalRig.bDroneWristL
              : AxiomSkeletalRig.bDroneWristR;
          final bTip = isLeft
              ? AxiomSkeletalRig.bDronePincerTipL
              : AxiomSkeletalRig.bDronePincerTipR;

          final shPt = Iso3D.project(
            cx,
            cy,
            pose.worldX[bSh] * r,
            pose.worldY[bSh] * r,
            3.2 + pose.worldZ[bSh] * r,
            c,
            s,
          );
          final elPt = Iso3D.project(
            cx,
            cy,
            pose.worldX[bEl] * r,
            pose.worldY[bEl] * r,
            3.2 + pose.worldZ[bEl] * r,
            c,
            s,
          );
          final wrPt = Iso3D.project(
            cx,
            cy,
            pose.worldX[bWr] * r,
            pose.worldY[bWr] * r,
            3.2 + pose.worldZ[bWr] * r,
            c,
            s,
          );
          final tipX = pose.worldX[bTip] * r;
          final tipY = pose.worldY[bTip] * r;
          final tipZ = 3.2 + pose.worldZ[bTip] * r;
          final jawA =
              Iso3D.project(cx, cy, tipX, tipY - pincerOpen, tipZ + r * 0.05, c, s);
          final jawB =
              Iso3D.project(cx, cy, tipX, tipY + pincerOpen, tipZ - r * 0.05, c, s);

          Iso3D.drawLineRound(canvas, shPt, elPt, _axiomAbyss, 3.0);
          Iso3D.drawLineRound(canvas, shPt, elPt, _axiomChrome, 1.7);
          Iso3D.fillCircle(canvas, elPt, 1.8, _axiomSlate);
          Iso3D.drawLineRound(canvas, elPt, wrPt, _axiomAbyss, 2.8);
          Iso3D.drawLineRound(canvas, elPt, wrPt, _axiomMirror, 1.6);
          Iso3D.fillCircle(canvas, wrPt, 1.8, _axiomChrome);
          Iso3D.drawLineRound(canvas, wrPt, jawA, _axiomChrome, 1.7);
          Iso3D.drawLineRound(canvas, wrPt, jawB, _axiomChrome, 1.7);
          Iso3D.fillCircle(canvas, jawA, 1.35, _axiomQuantumCyan);
          Iso3D.fillCircle(canvas, jawB, 1.35, _axiomQuantumCyan);
        }

        if (s >= 0.0) {
          drawRearThrustersAndSidePods(farSide);
          drawRearThrustersAndSidePods(nearSide);
        }
        drawManipulatorArmAndLaser(farSide);

        // Beveled octagonal chrome-silver & dark-titanium main body (`04_bld_axiom_drone_arquimedes_x.png`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.80,
          radiusTop: r * 0.84,
          zBottom: hover,
          zTop: hover + r * 0.42,
          yaw: yaw + math.pi / 8,
          wallColor: _axiomSlate,
          roofColor: _axiomChrome,
          rimColor: _axiomMirror,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.84,
          radiusTop: r * 0.66,
          zBottom: hover + r * 0.42,
          zTop: hover + r * 0.62,
          yaw: yaw + math.pi / 8,
          wallColor: _axiomChrome,
          roofColor: _axiomMirror,
          rimColor: _axiomSlate,
        );

        // Top circular dark-titanium tech hatch + vertical telemetry mast
        final roofCenter = Offset(cx, cy - (hover + r * 0.62) * Iso3D.zScale);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: roofCenter,
            width: r * 0.66,
            height: r * 0.66 * Iso3D.tiltY,
          ),
          _axiomAbyss,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: roofCenter,
            width: r * 0.42,
            height: r * 0.42 * Iso3D.tiltY,
          ),
          _axiomChrome,
          1.3,
        );
        final antTop = Offset(roofCenter.dx, roofCenter.dy - r * 0.48 * Iso3D.zScale);
        Iso3D.drawLineRound(canvas, roofCenter, antTop, _axiomAbyss, 2.2);
        Iso3D.drawLineRound(canvas, roofCenter, antTop, _axiomMirror, 1.1);

        // Large front circular cyan optical lens in beveled housing (`s >= -0.22`)
        if (s >= -0.22) {
          final eyePt = Iso3D.project(
            cx,
            cy,
            pose.worldX[AxiomSkeletalRig.bDroneOpticEye] * r,
            0,
            hover + r * 0.30,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, eyePt, r * 0.30, _axiomChrome);
          Iso3D.fillCircle(canvas, eyePt, r * 0.23, _axiomAbyss);
          Iso3D.strokeCircle(canvas, eyePt, r * 0.17, _axiomQuantumCyan, 1.7);
          Iso3D.fillCircle(canvas, eyePt, r * 0.10, _axiomGlow);
          Iso3D.fillCircle(
            canvas,
            Offset(eyePt.dx - r * 0.04, eyePt.dy - r * 0.04),
            r * 0.045,
            Colors.white,
          );
        }

        drawManipulatorArmAndLaser(nearSide);
        if (s < 0.0) {
          drawRearThrustersAndSidePods(farSide);
          drawRearThrustersAndSidePods(nearSide);
        }

      case FactionId.astralAlien:
        // `bld_alien` — Tecelão Astral Acólito-9 (`04_bld_alien_tecelao_astral_acolito_9.png`):
        // Spherical brushed-chrome core with large glowing cyan front optic lens, top holo-hatch,
        // ventral thruster cone, flanked by 2 tall curved vertical crescent shields `( o )` &
        // 3 multi-articulated mechanical arms solved via `2-Bone IK` in `AstralSkeletalKinematicsDp`!
        const arch = AstralRigArchetype.weaverAcolyte;
        final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);
        final hover = 3.8 +
            AstralSkeletalKinematicsDp.jointAtPhaseQ(
                  arch,
                  phaseQ,
                  AstralSkeletalKinematicsDp.bldCoreSphere,
                  2,
                ) *
                r;
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawVerticalCrescentShield(double side) {
          final sMid =
              Iso3D.project(cx, cy, 0.0, side * r * 0.72, hover, c, s);
          final sTop = Iso3D.project(
            cx,
            cy,
            -r * 0.14,
            side * r * 0.44,
            hover + r * 0.86,
            c,
            s,
          );
          final sBot = Iso3D.project(
            cx,
            cy,
            r * 0.08,
            side * r * 0.48,
            hover - r * 0.56,
            c,
            s,
          );
          final sOuter = Offset(
            sMid.dx + (c * side) * r * 0.28,
            sMid.dy,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(sBot.dx, sBot.dy)
            ..quadraticBezierTo(sOuter.dx, sOuter.dy, sTop.dx, sTop.dy)
            ..quadraticBezierTo(sMid.dx, sMid.dy, sBot.dx, sBot.dy)
            ..close();
          Iso3D.fillPath(
            canvas,
            Iso3D.scratchPath,
            side == farSide ? _veyrChromeShade : _veyrChrome,
          );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _veyrWarpCyan,
            1.25,
            round: true,
          );
        }

        void drawIkWeaverArm(int shoulderBone) {
          final sh = _projectAstralDpJoint(
            cx,
            cy,
            r,
            3.8,
            arch,
            phaseQ,
            shoulderBone,
            c,
            s,
          );
          final el = _projectAstralDpJoint(
            cx,
            cy,
            r,
            3.8,
            arch,
            phaseQ,
            shoulderBone + 1,
            c,
            s,
          );
          final pi = _projectAstralDpJoint(
            cx,
            cy,
            r,
            3.8,
            arch,
            phaseQ,
            shoulderBone + 2,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, sh, el, _veyrChromeShade, 2.3);
          Iso3D.fillCircle(canvas, el, 1.45, _veyrWarpCyan);
          Iso3D.drawLineRound(canvas, el, pi, _veyrChrome, 2.0);
          // Crescent pincer claw tip (`04_bld_alien`)
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(center: pi, width: r * 0.36, height: r * 0.32),
            -0.8,
            3.8,
            _veyrChrome,
            1.7,
          );
          Iso3D.fillCircle(canvas, pi, 1.15, _veyrWarpCyan);
        }

        final farArmBone = farSide < 0
            ? AstralSkeletalKinematicsDp.bldShoulderLeft
            : AstralSkeletalKinematicsDp.bldShoulderRight;
        final nearArmBone = farSide < 0
            ? AstralSkeletalKinematicsDp.bldShoulderRight
            : AstralSkeletalKinematicsDp.bldShoulderLeft;

        // 1. Far arm + far tall crescent shield `( o )`
        drawIkWeaverArm(farArmBone);
        drawVerticalCrescentShield(farSide);
        if (s < 0.0) {
          drawIkWeaverArm(AstralSkeletalKinematicsDp.bldShoulderVentral);
        }

        // 2. Ventral thruster cone + spherical brushed-chrome core + top cyan holo-hatch + front cyan optic lens
        final ventTop = Iso3D.project(cx, cy, 0, 0, hover - r * 0.36, c, s);
        final ventTip = Iso3D.project(cx, cy, 0, 0, hover - r * 0.72, c, s);
        Iso3D.drawLineRound(canvas, ventTop, ventTip, _veyrIndigo, 3.4);
        Iso3D.drawLineRound(canvas, ventTop, ventTip, _veyrWarpCyan, 1.4);

        final sphereScreen = Offset(cx, cy - (hover - r * 0.26) * Iso3D.zScale);
        Iso3D.drawDome3D(
          canvas,
          cx: sphereScreen.dx,
          cy: sphereScreen.dy,
          zBase: 0,
          radius: r * 0.56,
          fullSphere: true,
          domeColor: _veyrChrome,
          collarColor: _veyrIndigo,
        );
        // Top circular cyan holo-hatch (`04_bld_alien`)
        final topHatch = Offset(cx, cy - (hover + r * 0.44) * Iso3D.zScale);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: topHatch,
            width: r * 0.44,
            height: r * 0.44 * Iso3D.tiltY,
          ),
          _veyrWarpCyan,
        );
        // Large circular front cyan optic lens (`04_bld_alien`)
        if (s >= -0.20) {
          final lensPt =
              Iso3D.project(cx, cy, r * 0.48, 0.0, hover + r * 0.02, c, s);
          Iso3D.fillCircle(canvas, lensPt, r * 0.30, _veyrObsidian);
          Iso3D.fillCircle(canvas, lensPt, r * 0.24, _veyrWarpCyan);
          Iso3D.fillCircle(canvas, lensPt, r * 0.11, Colors.white);
        }

        // 3. Ventral & near IK arms + near tall crescent shield
        if (s >= 0.0) {
          drawIkWeaverArm(AstralSkeletalKinematicsDp.bldShoulderVentral);
        }
        drawVerticalCrescentShield(nearSide);
        drawIkWeaverArm(nearArmBone);

      case FactionId.gaiaMonster:
        // `bld_gaia` — Simbionte Construtor Larva-Mestre (`bld_gaia_larva_mestre.png`):
        // 360° Painter-sorted hexapod driven by `GaiaFeralSkeletonRig` (`larvaHexapod` DP):
        // 6 grey-ivory segmented legs in alternating tripod gait (`{L0,R1,L2}` vs `{R0,L1,R2}`),
        // large globose translucent lime-green bioluminescent abdomen with pulsing ribs,
        // polished dark-emerald divided pronotum, luminous green eyes & curved bone-grey pincer mandibles!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final legOrder =
            s >= 0.0 ? const <int>[0, 1, 2] : const <int>[2, 1, 0];
        final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
        final dpBase = GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.larvaHexapod,
          isMoving: _activeGaiaIsMoving,
          phase: phase,
        );
        final pelvisZ =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ);
        final jawOpen =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chJawOpen);

        void drawSymbioteLegs(double side) {
          final isLeft = side < 0.0;
          for (final leg in legOrder) {
            // Alternating tripod membership: Tripod A = {L0, R1, L2}; Tripod B = {R0, L1, R2}
            final inTripodA = isLeft ? (leg != 1) : (leg == 1);
            final stride = GaiaFeralSkeletonRig.at(
              dpBase,
              inTripodA
                  ? GaiaFeralSkeletonRig.chTripodAStrideX
                  : GaiaFeralSkeletonRig.chTripodBStrideX,
            );
            final lift = GaiaFeralSkeletonRig.at(
              dpBase,
              inTripodA
                  ? GaiaFeralSkeletonRig.chTripodALiftZ
                  : GaiaFeralSkeletonRig.chTripodBLiftZ,
            );
            final knee = GaiaFeralSkeletonRig.at(
              dpBase,
              inTripodA
                  ? GaiaFeralSkeletonRig.chTripodAKneeZ
                  : GaiaFeralSkeletonRig.chTripodBKneeZ,
            );
            final microLag = GaiaFeralSkeletonRig.at(
              dpBase,
              GaiaFeralSkeletonRig.chHexFrontLag + leg,
            );

            final lx = (leg - 1) * r * 0.46;
            final footLx = lx + (stride + microLag) * r + (leg == 2 ? r * 0.10 : 0.0);
            final footLy = side * r * (leg == 2 ? 0.84 : 0.96);
            final hipPt = Iso3D.project(
              cx,
              cy,
              lx,
              side * r * 0.38,
              r * (0.32 + pelvisZ),
              c,
              s,
            );
            final kneePt = Iso3D.project(
              cx,
              cy,
              (lx + footLx) * 0.50,
              side * r * 0.68,
              r * (0.34 + pelvisZ + knee),
              c,
              s,
            );
            final footPt =
                Iso3D.project(cx, cy, footLx, footLy, lift * r, c, s);

            Iso3D.drawLineRound(
              canvas,
              hipPt,
              kneePt,
              const Color(0xFF8C8E89),
              2.3,
            );
            Iso3D.drawLineRound(canvas, kneePt, footPt, _gaiaBoneTan, 1.9);
            Iso3D.fillCircle(canvas, kneePt, 1.2, _gaiaEmerald);
            if (leg == 2) {
              // Hooked front掘/builder pincer-claw tip (`bld_gaia_larva_mestre.png`)
              final hookPt = Iso3D.project(
                cx,
                cy,
                footLx + r * 0.14,
                footLy * 0.90,
                lift * r,
                c,
                s,
              );
              Iso3D.drawLineRound(canvas, footPt, hookPt, _gaiaIvory, 1.4);
            }
          }
        }

        void drawManaSapAbdomen() {
          final abd0 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chAbdSeg0);
          final abd1 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chAbdSeg1);
          final abdPt = Iso3D.project(
            cx,
            cy,
            -r * 0.42,
            0,
            r * (0.50 + pelvisZ + abd0 * 0.35),
            c,
            s,
          );
          // Large globose translucent lime-green bioluminescent abdomen
          Iso3D.drawDome3D(
            canvas,
            cx: abdPt.dx,
            cy: abdPt.dy,
            zBase: 0,
            radius: r * (0.54 + abd1 * 0.32),
            fullSphere: true,
            domeColor: _gaiaLime,
            collarColor: _gaiaEmerald,
          );
          final sapCore = Iso3D.project(
            cx,
            cy,
            -r * 0.38,
            0,
            r * (0.60 + pelvisZ),
            c,
            s,
          );
          Iso3D.fillCircle(
            canvas,
            sapCore,
            r * 0.24,
            Iso3D.withAlpha(const Color(0xFFFEF08A), 0.85),
          );
          // 3 pulsing chitinous abdominal rib bands (`bld_gaia_larva_mestre.png`)
          for (final ribX in const <double>[-0.24, -0.44, -0.64]) {
            final rL = Iso3D.project(
              cx,
              cy,
              ribX * r,
              -r * 0.44,
              r * (0.44 + pelvisZ),
              c,
              s,
            );
            final rTop = Iso3D.project(
              cx,
              cy,
              ribX * r,
              0,
              r * (0.86 + pelvisZ + abd1 * 0.28),
              c,
              s,
            );
            final rR = Iso3D.project(
              cx,
              cy,
              ribX * r,
              r * 0.44,
              r * (0.44 + pelvisZ),
              c,
              s,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(rL.dx, rL.dy)
              ..quadraticBezierTo(rTop.dx, rTop.dy, rR.dx, rR.dy);
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              Iso3D.withAlpha(_gaiaEmerald, 0.72),
              1.3,
              round: true,
            );
          }
        }

        void drawWeavingMandiblesAndHead() {
          final headPt = Iso3D.project(
            cx,
            cy,
            r * 0.58,
            0,
            r * (0.36 + pelvisZ),
            c,
            s,
          );
          void drawSingleMandible(double side) {
            final spread = 0.14 + jawOpen * 0.14;
            final p0 = Iso3D.project(
              cx,
              cy,
              r * 0.68,
              side * r * 0.28,
              r * (0.32 + pelvisZ),
              c,
              s,
            );
            final pMid = Iso3D.project(
              cx,
              cy,
              r * 0.92,
              side * r * (0.24 + spread * 0.45),
              r * (0.28 + pelvisZ),
              c,
              s,
            );
            final p1 = Iso3D.project(
              cx,
              cy,
              r * 1.12,
              side * r * (spread * 0.55),
              r * (0.26 + pelvisZ),
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, p0, pMid, _gaiaBoneTan, 2.2);
            Iso3D.drawLineRound(canvas, pMid, p1, _gaiaIvory, 1.8);
          }

          drawSingleMandible(farSide);
          Iso3D.drawDome3D(
            canvas,
            cx: headPt.dx,
            cy: headPt.dy,
            zBase: 0,
            radius: r * 0.24,
            fullSphere: true,
            domeColor: const Color(0xFF3F5E56),
          );
          if (s >= -0.25) {
            for (final eSide in const <double>[-0.18, 0.18]) {
              final eyePt = Iso3D.project(
                cx,
                cy,
                r * 0.68,
                eSide * r,
                r * (0.40 + pelvisZ),
                c,
                s,
              );
              Iso3D.fillCircle(canvas, eyePt, 1.8, _gaiaLime);
              Iso3D.fillCircle(canvas, eyePt, 0.9, _gaiaEmerald);
            }
          }
          drawSingleMandible(nearSide);
        }

        drawSymbioteLegs(farSide);
        if (s >= 0.0) {
          drawManaSapAbdomen();
        } else {
          drawWeavingMandiblesAndHead();
        }
        // Polished dark-emerald divided scarab pronotum with glowing cyan-emerald suture!
        final pronotumPt = Iso3D.project(cx, cy, r * 0.22, 0, 0, c, s);
        Iso3D.drawPrism3D(
          canvas,
          cx: pronotumPt.dx,
          cy: pronotumPt.dy,
          sides: 8,
          radiusBottom: r * 0.50,
          radiusTop: r * 0.40,
          zBottom: r * (0.24 + pelvisZ),
          zTop: r * (0.68 + pelvisZ),
          yaw: yaw,
          stretchX: 1.10,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaEmerald,
        );
        final sutureRear = Iso3D.project(
          cx,
          cy,
          -r * 0.06,
          0,
          r * (0.69 + pelvisZ),
          c,
          s,
        );
        final sutureFront = Iso3D.project(
          cx,
          cy,
          r * 0.48,
          0,
          r * (0.66 + pelvisZ),
          c,
          s,
        );
        Iso3D.drawLineRound(
          canvas,
          sutureRear,
          sutureFront,
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.85),
          1.4,
        );
        if (s >= 0.0) {
          drawWeavingMandiblesAndHead();
        } else {
          drawManaSapAbdomen();
        }
        drawSymbioteLegs(nearSide);

      case FactionId.phageVirus:
        // `bld_virus` — Vetor Replicante Cápside-Alfa (`05_bld_virus_vetor_replicante_capside_alfa.png`):
        // Authentic T4 Bacteriophage constructor with 6 high-knee slender arachnid legs in DP tripod gait,
        // inclined translucent hypodermic syringe under the hexagonal baseplate (cyan-magenta serum + plunger),
        // ringed contractile metallic sheath with neck fibers & translucent icosahedral capsid head housing
        // a visible vertical cyan-magenta DNA double-helix!
        for (var k = 0; k < 6; k++) {
          final la = yaw + 0.30 + k * (math.pi / 3.0);
          PhageOmegaSkeletonRig.sortIdx[k] = k;
          PhageOmegaSkeletonRig.sortDepth[k] = math.sin(la);
        }
        PhageOmegaSkeletonRig.sortScratchByDepthAsc(6);

        void drawBacteriophageLeg(int idx) {
          final la = yaw + 0.30 + idx * (math.pi / 3.0);
          final cla = math.cos(la);
          final sla = math.sin(la);
          // Alternating hexapod tripod gait: legs {0, 2, 4} vs {1, 3, 5}
          final tripodPhase = walkPhase + ((idx & 1) == 0 ? 0.0 : math.pi);
          final reach = PhageOmegaSkeletonRig.sampleLut(
                PhageOmegaSkeletonRig.tripodReach,
                tripodPhase,
              ) *
              r *
              0.11;
          final lift = PhageOmegaSkeletonRig.sampleLut(
                PhageOmegaSkeletonRig.tripodLift,
                tripodPhase,
              ) *
              r *
              0.14;

          final coxa =
              Iso3D.project(cx, cy, r * 0.28, 0, r * 0.28, cla, sla);
          final highKnee = Iso3D.project(
            cx,
            cy,
            r * 0.64 + reach * 0.45,
            0,
            r * 0.62 + lift * 0.6,
            cla,
            sla,
          );
          final ankle = Iso3D.project(
            cx,
            cy,
            r * 0.98 + reach * 0.85,
            0,
            r * 0.20 + lift * 0.8,
            cla,
            sla,
          );
          final footTip = Iso3D.project(
            cx,
            cy,
            r * 1.12 + reach,
            0,
            lift,
            cla,
            sla,
          );

          // Ground contact shadow under grounded tripod feet
          if (lift < 0.4) {
            Iso3D.fillCircle(canvas, footTip, 1.5, const Color(0x55020617));
          }
          // Ascending femur -> high magenta-ringed knee -> slender tapered metallic tibia
          Iso3D.drawLineRound(canvas, coxa, highKnee, _phageGunmetalMid, 2.3);
          Iso3D.drawLineRound(canvas, coxa, highKnee, _phageArmorLit, 0.9);
          Iso3D.drawLineRound(canvas, highKnee, ankle, _phageGunmetalDark, 2.0);
          Iso3D.drawLineRound(canvas, ankle, footTip, _phageChitin, 1.4);
          Iso3D.fillCircle(canvas, coxa, 1.3, _phageMagenta);
          Iso3D.fillCircle(canvas, highKnee, 1.6, _phageMagenta);
          Iso3D.fillCircle(canvas, highKnee, 0.8, _phageNeonPink);
          Iso3D.fillCircle(canvas, ankle, 1.1, _phageNeonPink);
        }

        void drawVentralHypodermicSyringe() {
          final stroke = PhageOmegaSkeletonRig.sampleLut(
                PhageOmegaSkeletonRig.plungerStroke,
                visualTime * 2.0,
              ) *
              r *
              0.08;
          final plungerEnd =
              Iso3D.project(cx, cy, r * 0.10 - stroke, 0, r * 0.24, c, s);
          final barrelRear =
              Iso3D.project(cx, cy, r * 0.24, 0, r * 0.21, c, s);
          final barrelMid =
              Iso3D.project(cx, cy, r * 0.54, 0, r * 0.14, c, s);
          final barrelFront =
              Iso3D.project(cx, cy, r * 0.82, 0, r * 0.08, c, s);
          final nozzleTip =
              Iso3D.project(cx, cy, r * 0.96, 0, r * 0.05, c, s);
          final needleTip =
              Iso3D.project(cx, cy, r * 1.38, 0, -r * 0.04, c, s);

          // Plunger rod + translucent bicolor glass barrel (cyan-emerald rear -> neon-magenta front)
          Iso3D.drawLineRound(
            canvas,
            plungerEnd,
            barrelRear,
            _phageGunmetalLit,
            1.8,
          );
          Iso3D.drawLineRound(
            canvas,
            barrelRear,
            barrelFront,
            _phageGunmetalDark,
            4.8,
          );
          Iso3D.drawLineRound(
            canvas,
            barrelRear,
            barrelMid,
            _phageTurquoise,
            3.2,
          );
          Iso3D.drawLineRound(
            canvas,
            barrelMid,
            barrelFront,
            _phageNeonPink,
            3.2,
          );
          Iso3D.drawLineRound(
            canvas,
            barrelRear,
            barrelFront,
            const Color(0x88FFFFFF),
            0.9,
          );
          // Nozzle hub + sharp metallic hypodermic needle
          Iso3D.drawLineRound(
            canvas,
            barrelFront,
            nozzleTip,
            _phageTurquoise,
            2.2,
          );
          Iso3D.drawLineRound(
            canvas,
            nozzleTip,
            needleTip,
            const Color(0xFFE2E8F0),
            1.1,
          );
          Iso3D.fillCircle(canvas, barrelRear, 1.6, _phageMagenta);
        }

        // 1. Far bacteriophage legs (`wy < 0`) & syringe when facing away (`s < 0`)
        for (var n = 0; n < 6; n++) {
          if (PhageOmegaSkeletonRig.sortDepth[n] < 0.0) {
            drawBacteriophageLeg(PhageOmegaSkeletonRig.sortIdx[n]);
          }
        }
        if (s < 0.0) drawVentralHypodermicSyringe();

        // 2. Hexagonal basal plate + ringed contractile metallic sheath + lateral collar fibers
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.36,
          radiusTop: r * 0.30,
          zBottom: r * 0.18,
          zTop: r * 0.34,
          yaw: yaw,
          wallColor: _phageGunmetalDark,
          roofColor: _phageGunmetalMid,
          rimColor: _phageMagenta,
        );
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: cx,
          cy: cy,
          radiusBottom: r * 0.18,
          radiusTop: r * 0.16,
          zBottom: r * 0.32,
          zTop: r * 0.78,
          waistScale: 0.94,
          bodyColor: _phageGunmetalMid,
          bandColor: _phageTurquoise,
          innerCoreColor: _phageMagenta,
        );
        // Vertical magenta sheath core + 4 metallic contractile rings + 2 collar whiskers
        final sheathBot = Offset(cx, cy - r * 0.35 * Iso3D.zScale);
        final sheathTop = Offset(cx, cy - r * 0.76 * Iso3D.zScale);
        Iso3D.drawLineRound(canvas, sheathBot, sheathTop, _phageMagenta, 1.5);
        for (var ring = 1; ring <= 4; ring++) {
          final rz = r * (0.34 + ring * 0.09);
          final ry = cy - rz * Iso3D.zScale;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx - r * 0.16, ry),
            Offset(cx + r * 0.16, ry),
            _phageCyanCore,
            0.9,
          );
        }
        for (final wSide in const <double>[-1.0, 1.0]) {
          final w0 = Offset(cx + wSide * r * 0.18, cy - r * 0.76 * Iso3D.zScale);
          final w1 = Offset(cx + wSide * r * 0.34, cy - r * 0.54 * Iso3D.zScale);
          Iso3D.drawLineRound(canvas, w0, w1, _phageNeonPink, 1.2);
        }

        // 3. Large Translucent Icosahedral Capsid Head + Internal Vertical DNA Double-Helix!
        final capCenterZ = r * 1.12;
        final capMidY = cy - capCenterZ * Iso3D.zScale;
        final capTop = Offset(cx, cy - r * 1.50 * Iso3D.zScale);
        final capBot = Offset(cx, cy - r * 0.76 * Iso3D.zScale);
        final capUL = Offset(cx - r * 0.48, capMidY - r * 0.16);
        final capUR = Offset(cx + r * 0.48, capMidY - r * 0.16);
        final capLL = Offset(cx - r * 0.48, capMidY + r * 0.16);
        final capLR = Offset(cx + r * 0.48, capMidY + r * 0.16);
        final eqL = Offset(cx - r * 0.22, capMidY - r * 0.02);
        final eqR = Offset(cx + r * 0.22, capMidY - r * 0.02);

        // Translucent dark-cyan crystal capsid hull
        Iso3D.scratchPath
          ..reset()
          ..moveTo(capTop.dx, capTop.dy)
          ..lineTo(capUR.dx, capUR.dy)
          ..lineTo(capLR.dx, capLR.dy)
          ..lineTo(capBot.dx, capBot.dy)
          ..lineTo(capLL.dx, capLL.dy)
          ..lineTo(capUL.dx, capUL.dy)
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          const Color(0xD813222E),
        );
        // Inner cyan bioluminescent quantum cloud
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, capMidY),
            width: r * 0.62,
            height: r * 0.56,
          ),
          Iso3D.withAlpha(_phageTeal, 0.30),
        );

        // Visible vertical 2-turn DNA Double-Helix inside the translucent capsid (`05_bld_virus.png`)!
        const dnaSteps = 6;
        for (var d = 0; d < dnaSteps; d++) {
          final t0 = d / dnaSteps;
          final t1 = (d + 1) / dnaSteps;
          final y0 = capBot.dy - (capBot.dy - capTop.dy) * (0.16 + 0.68 * t0);
          final y1 = capBot.dy - (capBot.dy - capTop.dy) * (0.16 + 0.68 * t1);
          final xOff0 = PhageOmegaSkeletonRig.sampleLut(
                PhageOmegaSkeletonRig.helixSin,
                visualTime + t0 * math.pi * 2.0,
              ) *
              r *
              0.14;
          final xOff1 = PhageOmegaSkeletonRig.sampleLut(
                PhageOmegaSkeletonRig.helixSin,
                visualTime + t1 * math.pi * 2.0,
              ) *
              r *
              0.14;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx + xOff0, y0),
            Offset(cx - xOff0, y0),
            Iso3D.withAlpha(_phageCyanCore, 0.72),
            0.9,
          );
          Iso3D.drawLineRound(
            canvas,
            Offset(cx + xOff0, y0),
            Offset(cx + xOff1, y1),
            _phageCyanCore,
            1.4,
          );
          Iso3D.drawLineRound(
            canvas,
            Offset(cx - xOff0, y0),
            Offset(cx - xOff1, y1),
            _phageNeonPink,
            1.3,
          );
        }

        // Crisp neon-magenta icosahedral triangle facets (`05_bld_virus.png` signature!)
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _phageNeonPink,
          1.5,
          round: true,
        );
        Iso3D.scratchPath
          ..reset()
          ..moveTo(capTop.dx, capTop.dy)
          ..lineTo(eqL.dx, eqL.dy)
          ..lineTo(capBot.dx, capBot.dy)
          ..moveTo(capTop.dx, capTop.dy)
          ..lineTo(eqR.dx, eqR.dy)
          ..lineTo(capBot.dx, capBot.dy)
          ..moveTo(capUL.dx, capUL.dy)
          ..lineTo(eqL.dx, eqL.dy)
          ..lineTo(eqR.dx, eqR.dy)
          ..lineTo(capUR.dx, capUR.dy)
          ..moveTo(capLL.dx, capLL.dy)
          ..lineTo(eqL.dx, eqL.dy)
          ..moveTo(capLR.dx, capLR.dy)
          ..lineTo(eqR.dx, eqR.dy);
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(_phageMagenta, 0.88),
          1.15,
          round: true,
        );
        Iso3D.fillCircle(canvas, capTop, 1.3, Colors.white);

        // 4. Forward hypodermic syringe (`s >= 0`) & near bacteriophage legs (`wy >= 0`)
        if (s >= 0.0) drawVentralHypodermicSyringe();
        for (var n = 0; n < 6; n++) {
          if (PhageOmegaSkeletonRig.sortDepth[n] >= 0.0) {
            drawBacteriophageLeg(PhageOmegaSkeletonRig.sortIdx[n]);
          }
        }

      case FactionId.neutral:
        // Neutral fallback 6-legged constructor
        for (var leg = 0; leg < 3; leg++) {
          final lx = (leg - 1) * r * 0.52;
          for (final side in const <double>[-1.0, 1.0]) {
            final step = math.sin(walkPhase + leg * 1.2 + side) * r * 0.16;
            Iso3D.drawArticulatedLeg3D(
              canvas,
              cx: cx,
              cy: cy,
              yaw: yaw,
              hipLx: lx,
              hipLy: side * r * 0.42,
              hipLz: r * 0.35,
              footLx: lx + step,
              footLy: side * r * 0.98,
              kneeLiftZ: r * 0.22,
              femurColor: primary,
              tibiaColor: accent,
              thickness: 1.9,
            );
          }
        }
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.25,
          zTop: r * 0.78,
          halfLenX: r * 0.78,
          halfWidY: r * 0.54,
          topTaper: 0.75,
          baseColor: primary,
          topColor: Iso3D.tint(primary, accent, 0.45),
          rimColor: accent,
        );
    }
  }

  /// 6 Unique 3D Mounts (`mnt_*` — Griffin, Mag-Lev Tesseract Steed, Fenrir-V8,
  /// Celestial Manta Ray, Thunder-Scale Behemoth, Quantum Double-Helix Serpent).
  static void _renderMount3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    required bool isFlying,
    bool drawGroundShadow = true,
  }) {
    final alt = isFlying
        ? Iso3D.flyingMountBaseAltitude + math.sin(visualTime) * 2.0
        : 0.0;
    if (drawGroundShadow || !isFlying) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * 2.1,
        depth: r * 1.6,
        altitudeZ: alt,
      );
    }

    if (isFlying) {
      switch (faction) {
        case FactionId.axiomMachine:
          // `mnt_axiom` — Corcel Mag-Lev Tesseract: mirrored-chrome aerospace steed
          // with 4 mag-lev repulsor nacelles, vector fins, dorsal 4D Tesseract core & armored optic neck!
          _drawAxiomTesseractSteedBody3D(
            canvas,
            cx: cx,
            cy: cy,
            r: r,
            yaw: yaw,
            alt: alt,
            visualTime: visualTime,
            ridden: false,
          );

        case FactionId.astralAlien:
          // `mnt_alien` — Arraia Celeste Nebulosa-X: crescent bio-astral manta ray with
          // sinusoidal wing-fins, cyan-magenta bioluminescent ribs, chrome dorsal armor & articulated whip tail!
          _drawAstralMantaBody3D(
            canvas,
            cx: cx,
            cy: cy,
            r: r,
            yaw: yaw,
            alt: alt,
            visualTime: visualTime,
            ridden: false,
          );

        case FactionId.phageVirus:
          // `mnt_virus` — Serpente Quântica Helicoide: counter-rotating double-helix floating serpent
          // with nucleotide bridges, lateral holographic bio-fins, stinger & Capsid-Viper head!
          _drawPhageHelixSerpentBody3D(
            canvas,
            cx: cx,
            cy: cy,
            r: r,
            yaw: yaw,
            alt: alt,
            primary: primary,
            accent: accent,
            visualTime: visualTime,
            ridden: false,
          );


        case FactionId.solarHuman:
        default:
          // `mnt_solar` — Grifo Fotônico Aether-IX: noble leonine-aquiline solar griffin
          // with 4 dual-layer feathered photonic wings, golden talons, crowned eagle head & cyan fan-tail!
          _drawSolarGriffinBody3D(
            canvas,
            cx: cx,
            cy: cy,
            r: r,
            yaw: yaw,
            alt: alt,
            primary: primary,
            accent: accent,
            visualTime: visualTime,
            ridden: false,
          );
      }
    } else if (faction == FactionId.gaiaMonster) {
      // `mnt_gaia` — Behemoth Escama-Trovão: 360° quadruped terrestrial thunder-scale colossus!
      _drawGaiaBehemothBody3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        walkPhase: walkPhase,
        visualTime: visualTime,
        ridden: false,
      );
    } else {
      // `mnt_cyborg` — Lobo Blindado Fenrir-V8: 360° Painter-sorted terrestrial cyber-wolf (`isFlying: false`)!
      _drawFenrirCyberWolf3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        walkPhase: walkPhase,
        visualTime: visualTime,
        ridden: false,
      );
    }
  }

  /// 6 Unique 3D Monsters / Viruses (`mon_axiom` = 4-legged `"Chaos"` Spider-Mech from `7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`!).
  static void _renderMonster3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
  }) {
    final levitates =
        faction == FactionId.solarHuman || faction == FactionId.astralAlien;
    final alt = levitates ? 8.0 + math.sin(visualTime) * 1.8 : 0.0;

    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.0,
      depth: r * 1.8,
      altitudeZ: alt,
    );

    final c = math.cos(yaw);
    final s = math.sin(yaw);

    if (faction == FactionId.axiomMachine) {
      // `mon_axiom` — Aracno-Chaos Polimórfico (`06_mon_axiom_aracno_chaos_polimorfico.png`):
      // Angular multi-plate chrome-silver cephalothorax with sloped front visor bearing 4 glowing
      // cyan optical eyes + 2 sub-chin rotary blasters, 2 heavy shoulder-mounted Gauss/autocannon
      // weapon pods with cyan cooling slits, and 4 multi-segmented arachnid legs (`Coxa -> Femur ->
      // Knee -> Armored Silver Tibia -> Clawed Tarsus`) driven by `2+2` diagonal DP gait!
      final pose = AxiomSkeletalRig.solvePoseDP(
        archetype: AxiomRigArchetype.arachnoChaos,
        visualTime: visualTime,
        walkPhase: walkPhase,
        isMoving: _activeAxiomIsMoving,
      );
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final rowOrder = s >= 0.0 ? const <int>[1, 0] : const <int>[0, 1]; // Rear -> Front

      void drawChaosLeg(int leg) {
        final bCox = AxiomSkeletalRig.chaosLegCoxa(leg);
        final bKn = AxiomSkeletalRig.chaosLegKnee(leg);
        final bTib = AxiomSkeletalRig.chaosLegTibia(leg);
        final bTar = AxiomSkeletalRig.chaosLegTarsus(leg);

        final coxPt = Iso3D.project(
          cx,
          cy,
          pose.worldX[bCox] * r,
          pose.worldY[bCox] * r,
          pose.worldZ[bCox] * r,
          c,
          s,
        );
        final knPt = Iso3D.project(
          cx,
          cy,
          pose.worldX[bKn] * r,
          pose.worldY[bKn] * r,
          pose.worldZ[bKn] * r,
          c,
          s,
        );
        final tibPt = Iso3D.project(
          cx,
          cy,
          pose.worldX[bTib] * r,
          pose.worldY[bTib] * r,
          pose.worldZ[bTib] * r,
          c,
          s,
        );
        final tarPt = Iso3D.project(
          cx,
          cy,
          pose.worldX[bTar] * r,
          pose.worldY[bTar] * r,
          pose.worldZ[bTar] * r,
          c,
          s,
        );

        // Clawed tarsus pad + dark femur + circular servo knee + broad silver-armored tibia shield
        Iso3D.fillCircle(canvas, tarPt, 2.0, _axiomAbyss);
        Iso3D.drawLineRound(canvas, coxPt, knPt, _axiomAbyss, 3.8);
        Iso3D.drawLineRound(canvas, coxPt, knPt, _axiomSlate, 2.2);
        Iso3D.fillCircle(canvas, knPt, 2.2, _axiomAbyss);
        Iso3D.fillCircle(canvas, knPt, 0.95, _axiomChrome);
        Iso3D.drawLineRound(canvas, knPt, tibPt, _axiomAbyss, 4.6);
        Iso3D.drawLineRound(canvas, knPt, tibPt, _axiomMirror, 2.7);
        Iso3D.drawLineRound(canvas, tibPt, tarPt, _axiomAbyss, 3.2);
        Iso3D.drawLineRound(canvas, tibPt, tarPt, _axiomChrome, 1.6);
      }

      void drawChaosLegsSide(double side) {
        final sideBit = side < 0.0 ? 0 : 1; // 0=Left, 1=Right
        for (final row in rowOrder) {
          // row 0 = Front (legs 0, 1); row 1 = Rear (legs 2, 3)
          drawChaosLeg(row * 2 + sideBit);
        }
      }

      void drawShoulderWeaponPod(double side) {
        final podY = side * r * 0.64;
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: -r * 0.14,
          by: podY,
          zBottom: r * 0.56,
          zTop: r * 0.88,
          halfLenX: r * 0.46,
          halfWidY: r * 0.18,
          topTaper: 0.84,
          baseColor: _axiomSlate,
          topColor: _axiomChrome,
          rimColor: _axiomMirror,
        );
        final bStart = Iso3D.project(cx, cy, r * 0.28, podY, r * 0.70, c, s);
        final bEnd = Iso3D.project(cx, cy, r * 1.16, podY * 0.92, r * 0.64, c, s);
        Iso3D.drawLineRound(canvas, bStart, bEnd, _axiomAbyss, 3.8);
        Iso3D.drawLineRound(canvas, bStart, bEnd, _axiomChrome, 2.0);
        Iso3D.drawLineRound(
          canvas,
          Offset(bStart.dx * 0.5 + bEnd.dx * 0.5, bStart.dy * 0.5 + bEnd.dy * 0.5),
          bEnd,
          _axiomQuantumCyan,
          0.95,
        );
        Iso3D.fillCircle(canvas, bEnd, 1.5, _axiomAbyss);
      }

      // 1. Far-side legs & far shoulder Gauss pod
      drawChaosLegsSide(farSide);
      drawShoulderWeaponPod(farSide);

      // 2. Angular multi-plate chrome-silver & dark-titanium cephalothorax (`06_mon_axiom...`)
      final swayY = pose.worldY[AxiomSkeletalRig.bChaosPelvis] * r;
      final bodyAnchor = Iso3D.project(cx, cy, 0, swayY, 0, c, s);
      Iso3D.drawBox3D(
        canvas,
        cx: bodyAnchor.dx,
        cy: bodyAnchor.dy,
        yaw: yaw,
        bx: -r * 0.08,
        zBottom: r * 0.26,
        zTop: r * 0.56,
        halfLenX: r * 0.68,
        halfWidY: r * 0.50,
        topTaper: 0.94,
        baseColor: _axiomAbyss,
        topColor: _axiomSlate,
        rimColor: _axiomChrome,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: bodyAnchor.dx,
        cy: bodyAnchor.dy,
        sides: 8,
        radiusBottom: r * 0.68,
        radiusTop: r * 0.50,
        zBottom: r * 0.52,
        zTop: r * 0.90,
        yaw: yaw + math.pi / 8,
        stretchX: 1.16,
        stretchY: 0.88,
        wallColor: _axiomChrome,
        roofColor: _axiomMirror,
        rimColor: _axiomSlate,
      );

      // Sloped front visor with 4 circular glowing cyan optical lenses + 2 ventral chin blasters
      if (s >= -0.22) {
        for (final side in const <double>[-0.24, 0.24]) {
          final chin0 = Iso3D.project(
            bodyAnchor.dx,
            bodyAnchor.dy,
            r * 0.48,
            side * r,
            r * 0.30,
            c,
            s,
          );
          final chin1 = Iso3D.project(
            bodyAnchor.dx,
            bodyAnchor.dy,
            r * 0.84,
            side * r * 0.90,
            r * 0.22,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, chin0, chin1, _axiomAbyss, 2.8);
          Iso3D.drawLineRound(canvas, chin0, chin1, _axiomChrome, 1.3);
        }
        for (final eyeOff in const <(double, double, double)>[
          (0.64, -0.30, 0.64),
          (0.70, -0.13, 0.56),
          (0.70, 0.13, 0.56),
          (0.64, 0.30, 0.64),
        ]) {
          final ePt = Iso3D.project(
            bodyAnchor.dx,
            bodyAnchor.dy,
            eyeOff.$1 * r,
            eyeOff.$2 * r,
            eyeOff.$3 * r,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, ePt, 2.2, _axiomAbyss);
          Iso3D.fillCircle(canvas, ePt, 1.4, _axiomQuantumCyan);
          Iso3D.fillCircle(canvas, ePt, 0.65, Colors.white);
        }
      }

      // 3. Near shoulder Gauss pod & near-side legs
      drawShoulderWeaponPod(nearSide);
      drawChaosLegsSide(nearSide);
      return;
    }

    if (faction == FactionId.solarHuman) {
      // `mon_solar` — Serafim de Plasma Vivente (`06_mon_solar_serafim_de_plasma_vivente.png`):
      // Ethereal levitating silver-white luminous HUMANOID angel (sculpted head + halo, chest with
      // glowing cyan heart-core, open arms & sculpted hovering legs/feet — NOT a plain polyhedron!),
      // 6 radiant cyan-white plasma wings with golden root-pinions driven by `SolarSkeletalRig.seraphim` DP,
      // and 2 thin luminous cyan-white runic Ophanim rings wrapping 3D around the body!
      final sRig = SolarSkeletalRig.seraphim;
      sRig.solveSeraphimPose(
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        cosYaw: c,
        sinYaw: s,
        visualTime: visualTime,
      );
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final wingPlasmaOuter = Iso3D.withAlpha(_solarCyan, 0.84);
      final wingPlasmaCore = Iso3D.withAlpha(Colors.white, 0.92);

      void drawSeraphWingsSide(double side) {
        final isLeft = side < 0.0;
        final tipBones = isLeft
            ? const <int>[
                SeraphimRig.bWingPairLowerL,
                SeraphimRig.bWingPairMidL,
                SeraphimRig.bWingPairUpperL,
              ]
            : const <int>[
                SeraphimRig.bWingPairLowerR,
                SeraphimRig.bWingPairMidR,
                SeraphimRig.bWingPairUpperR,
              ];
        for (var tier = 0; tier < 3; tier++) {
          final zRoot = sRig.worldLz(SeraphimRig.bHumanoidTorso) +
              (tier - 1) * r * 0.14;
          final root = Iso3D.project(
            cx,
            cy,
            -r * 0.06,
            side * r * 0.20,
            zRoot,
            c,
            s,
          );
          final tip = sRig.screenPt(tipBones[tier]);
          final pinion = Offset(
            root.dx + (tip.dx - root.dx) * 0.36,
            root.dy + (tip.dy - root.dy) * 0.34 - r * 0.06,
          );
          final trail = Offset(
            root.dx + (tip.dx - root.dx) * 0.42,
            root.dy + (tip.dy - root.dy) * 0.46 + r * 0.16,
          );
          // Radiant cyan-white plasma feather blade
          Iso3D.scratchPath
            ..reset()
            ..moveTo(root.dx, root.dy)
            ..lineTo(pinion.dx, pinion.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(trail.dx, trail.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, wingPlasmaOuter);
          Iso3D.drawLineRound(canvas, pinion, tip, wingPlasmaCore, 1.8);
          // Golden root-pinion frame (`06`)
          Iso3D.drawLineRound(canvas, root, pinion, _solarGold, 2.4);
          Iso3D.drawLineRound(canvas, root, pinion, _solarCore, 1.0);
        }
      }

      void drawOphanimRingArc({required bool frontHalf}) {
        final ringACenter = sRig.screenPt(SeraphimRig.bOphanimRingA);
        final ringBCenter = sRig.screenPt(SeraphimRig.bOphanimRingB);
        final startAngle = frontHalf ? 0.0 : math.pi;
        for (var idx = 0; idx < 2; idx++) {
          final ctr = idx == 0 ? ringACenter : ringBCenter;
          final w = r * (idx == 0 ? 1.66 : 1.24);
          final h = w * Iso3D.tiltY * 0.56;
          final tilt = (idx == 0 ? 0.20 : -0.16) +
              0.10 * math.sin(visualTime + idx * 1.4);
          canvas.save();
          canvas.translate(ctr.dx, ctr.dy);
          canvas.rotate(tilt);
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            startAngle,
            math.pi,
            Iso3D.withAlpha(_solarCyan, frontHalf ? 0.88 : 0.48),
            frontHalf ? 2.1 : 1.4,
          );
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            startAngle,
            math.pi,
            Iso3D.withAlpha(Colors.white, frontHalf ? 0.90 : 0.44),
            0.9,
          );
          canvas.restore();
        }
      }

      void drawSeraphArm(double side) {
        final isLeft = side < 0.0;
        final sh = sRig.screenPt(
          isLeft ? SeraphimRig.bArmL : SeraphimRig.bArmR,
        );
        final hand = sRig.screenPt(
          isLeft ? SeraphimRig.bForearmHandL : SeraphimRig.bForearmHandR,
        );
        final elbow = Offset(
          (sh.dx + hand.dx) * 0.5,
          (sh.dy + hand.dy) * 0.5 - r * 0.03,
        );
        Iso3D.drawLineRound(canvas, sh, elbow, _solarPlatinum, 2.6);
        Iso3D.drawLineRound(canvas, elbow, hand, Colors.white, 2.2);
        Iso3D.fillCircle(canvas, sh, 1.8, _solarGold);
        Iso3D.fillCircle(canvas, hand, 1.4, _solarCyan);
      }

      // 1. Back half of the 2 inclined Ophanim rings + far-side 3 plasma wings + far arm
      drawOphanimRingArc(frontHalf: false);
      drawSeraphWingsSide(farSide);
      drawSeraphArm(farSide);

      // 2. Sculpted silver-white humanoid hovering legs & feet (`far -> near`)
      final pelvisPt = sRig.screenPt(SeraphimRig.bAstralPelvis);
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final isLeft = side < 0.0;
        final knee = sRig.screenPt(
          isLeft ? SeraphimRig.bLegL : SeraphimRig.bLegR,
        );
        final foot = sRig.screenPt(
          isLeft ? SeraphimRig.bShinFootL : SeraphimRig.bShinFootR,
        );
        final hip = Offset(
          pelvisPt.dx + side * r * 0.10 * c,
          pelvisPt.dy + side * r * 0.10 * s * Iso3D.tiltY,
        );
        Iso3D.drawLineRound(canvas, hip, knee, _solarPlatinum, 3.0);
        Iso3D.drawLineRound(canvas, hip, knee, Colors.white, 1.5);
        Iso3D.drawLineRound(canvas, knee, foot, _solarPearl, 2.4);
        Iso3D.fillCircle(canvas, foot, 1.4, Colors.white);
      }

      // 3. Sculpted luminous silver-white humanoid torso + cyan lattice + glowing cyan heart-core (`06`)
      final zPelvis = sRig.worldLz(SeraphimRig.bAstralPelvis);
      final zChestTop = zPelvis + r * 0.52;
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.28,
        radiusTop: r * 0.38,
        zBottom: zPelvis - r * 0.06,
        zTop: zChestTop,
        yaw: yaw,
        stretchX: 0.84,
        stretchY: 1.06,
        wallColor: _solarPlatinum,
        roofColor: Colors.white,
        rimColor: _solarCyan,
      );
      if (s >= -0.10) {
        final heartPt = Iso3D.project(
          cx,
          cy,
          r * 0.30,
          0,
          zPelvis + r * 0.30,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, heartPt, r * 0.14, _solarCyan);
        Iso3D.fillCircle(canvas, heartPt, r * 0.07, Colors.white);
      }

      // 4. Sculpted oval luminous angelic head + floating circular white-gold halo (`06`)
      final headPt = sRig.screenPt(SeraphimRig.bHeadHalo);
      Iso3D.drawDome3D(
        canvas,
        cx: headPt.dx,
        cy: headPt.dy,
        zBase: 0,
        radius: r * 0.23,
        fullSphere: true,
        domeColor: Colors.white,
        collarColor: _solarCyan,
      );
      if (s >= -0.12) {
        final faceGlow = Offset(headPt.dx + c * 1.2, headPt.dy + 0.5);
        Iso3D.fillCircle(
          canvas,
          faceGlow,
          r * 0.10,
          Iso3D.withAlpha(_solarCyan, 0.75),
        );
      }
      final haloCenter = Offset(headPt.dx, headPt.dy - r * 0.34);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: haloCenter,
          width: r * 0.62,
          height: r * 0.62 * Iso3D.tiltY * 0.72,
        ),
        Colors.white,
        1.8,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: haloCenter,
          width: r * 0.54,
          height: r * 0.54 * Iso3D.tiltY * 0.72,
        ),
        _solarCyan,
        0.9,
      );

      // 5. Near arm + near-side 3 plasma wings + front half of the 2 Ophanim rings!
      drawSeraphArm(nearSide);
      drawSeraphWingsSide(nearSide);
      drawOphanimRingArc(frontHalf: true);
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `mon_alien` — Leviatã do Vácuo Estelar (`06_mon_alien_leviata_do_vacuo_estelar.png`):
      // 7-segment cosmic serpent-arthropod in Tree-DP traveling wave (`AstralSkeletalKinematicsDp`),
      // overlapping star-speckled crystalline-chitinous dorsal plates, swept cyan dorsal fin-crests,
      // angular crystalline head with mandibles + 4 tendrils, metachronal ventral appendages & trifurcated tail!
      const arch = AstralRigArchetype.voidLeviathan;
      final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(
        walkPhase * 0.5 + visualTime * 0.5,
      );
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      void drawTrifurcatedTail() {
        final tailRoot = _projectAstralDpJoint(
          cx,
          cy,
          r,
          alt,
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.monSeg6TailBase,
          c,
          s,
        );
        for (var f = 0; f < 3; f++) {
          final tip = _projectAstralDpJoint(
            cx,
            cy,
            r,
            alt,
            arch,
            phaseQ,
            AstralSkeletalKinematicsDp.monTailCenter + f,
            c,
            s,
          );
          final mid = Offset(
            (tailRoot.dx + tip.dx) * 0.5,
            (tailRoot.dy + tip.dy) * 0.5 - (f - 1) * 2.2,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(tailRoot.dx, tailRoot.dy)
            ..quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            f == 0 ? _veyrQuasarViolet : _veyrIndigo,
            2.1,
            round: true,
          );
          Iso3D.fillCircle(canvas, tip, 1.3, _veyrWarpCyan);
        }
      }

      void drawHeadMandiblesAndTendrils() {
        final headLx = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.monHeadSeg0,
          0,
        );
        final headLy = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.monHeadSeg0,
          1,
        );
        final headLz = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.monHeadSeg0,
          2,
        );
        for (final side in <double>[farSide, nearSide]) {
          // Articulated crystalline mandible + curving prehensile tendril
          final jawBase = Iso3D.project(
            cx,
            cy,
            (headLx + 0.18) * r,
            (headLy + side * 0.24) * r,
            alt + (headLz - 0.06) * r,
            c,
            s,
          );
          final jawTip = Iso3D.project(
            cx,
            cy,
            (headLx + 0.58) * r,
            (headLy + side * 0.14) * r,
            alt + (headLz - 0.14) * r,
            c,
            s,
          );
          final tendrilTip = Iso3D.project(
            cx,
            cy,
            (headLx + 0.44) * r,
            (headLy + side * 0.48) * r,
            alt + (headLz - 0.26) * r,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, jawBase, jawTip, _veyrWarpCyan, 2.0);
          Iso3D.drawLineRound(canvas, jawBase, tendrilTip, _veyrQuasarViolet, 1.7);
          if (s >= -0.25) {
            final eyePt = Iso3D.project(
              cx,
              cy,
              (headLx + 0.26) * r,
              (headLy + side * 0.22) * r,
              alt + (headLz + 0.04) * r,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, eyePt, 1.65, _veyrWarpCyan);
            Iso3D.fillCircle(canvas, eyePt, 0.75, Colors.white);
          }
        }
      }

      if (s >= 0.0) {
        drawTrifurcatedTail();
      } else {
        drawHeadMandiblesAndTendrils();
      }

      // 7 crystalline-chitinous segments ordered strictly back-to-front (`6..0` or `0..6`)
      for (var stepIdx = 0; stepIdx < 7; stepIdx++) {
        final seg = s >= 0.0 ? (6 - stepIdx) : stepIdx;
        final t = seg / 6.0;
        final lx =
            AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, seg, 0) * r;
        final ly =
            AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, seg, 1) * r;
        final lz = alt +
            AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, seg, 2) * r;
        final segR = r * (seg == 0 ? 0.56 : (0.54 - t * 0.24));

        void drawVentralAppendage(double side) {
          if (seg == 0 || seg == 6) return;
          final beat =
              math.sin(visualTime * 2.0 - seg * 0.8 + (side < 0 ? 0.0 : 1.2)) *
                  r *
                  0.12;
          final a0 = Iso3D.project(
            cx,
            cy,
            lx,
            ly + side * segR * 0.70,
            lz - segR * 0.28,
            c,
            s,
          );
          final a1 = Iso3D.project(
            cx,
            cy,
            lx - r * (seg <= 2 ? 0.34 : 0.16),
            ly + side * (segR * (seg <= 2 ? 1.55 : 1.05)) + beat,
            lz - segR * (seg <= 2 ? 0.78 : 0.54),
            c,
            s,
          );
          Iso3D.drawLineRound(
            canvas,
            a0,
            a1,
            seg <= 2 ? _veyrQuasarViolet : _veyrWarpCyan,
            seg <= 2 ? 2.0 : 1.5,
          );
          Iso3D.fillCircle(canvas, a1, 1.0, _veyrWarpCyan);
        }

        drawVentralAppendage(farSide);

        final segGround = Iso3D.project(cx, cy, lx, ly, 0, c, s);
        Iso3D.drawPrism3D(
          canvas,
          cx: segGround.dx,
          cy: segGround.dy,
          sides: 6,
          radiusBottom: segR,
          radiusTop: segR * (seg == 0 ? 0.62 : 0.78),
          zBottom: lz - segR * 0.32,
          zTop: lz + segR * 0.48,
          yaw: yaw,
          stretchX: seg == 0 ? 1.36 : 1.05,
          wallColor: seg.isEven ? _veyrObsidian : _veyrIndigo,
          roofColor: seg == 0 ? _veyrQuasarViolet : _veyrIndigo,
          rimColor: _veyrWarpCyan,
        );

        // Swept-back cyan-tipped dorsal crystalline fin-crest (`06_mon_alien`)
        if (seg >= 1 && seg <= 5) {
          final finH = seg <= 2 ? 1.18 : 0.88;
          final fBase =
              Iso3D.project(cx, cy, lx + r * 0.06, ly, lz + segR * 0.44, c, s);
          final fTip = Iso3D.project(
            cx,
            cy,
            lx - r * 0.22,
            ly,
            lz + segR * finH,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, fBase, fTip, _veyrWarpCyan, 2.3);
          Iso3D.fillCircle(canvas, fTip, 1.0, Colors.white);
        }

        drawVentralAppendage(nearSide);
      }

      if (s >= 0.0) {
        drawHeadMandiblesAndTendrils();
      } else {
        drawTrifurcatedTail();
      }
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `mon_gaia` — Carnifex Dracônico Esmeralda (`mon_gaia_carnifex_draconico.png`):
      // 360° theropod-velociraptor apex predator driven by `GaiaFeralSkeletonRig` (`carnifexTheropod` DP):
      // forward-leaning scaled emerald torso + beige-green underbelly, 2 digitigrade 3-segment hind legs + 3 talons,
      // 2 raptorial hunter arms with 3 long curved scythe claws, continuous dorsal spine row,
      // S-curved 4-vertebra DP tail & draconic skull with toothed articulated jaws + glowing neuro-acid throat!
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
      final dpBase = GaiaFeralSkeletonRig.poseBase(
        GaiaRigArchetype.carnifexTheropod,
        isMoving: _activeGaiaIsMoving,
        phase: phase,
      );
      final pelvisZ =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ) * r;
      final jawOpen =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chJawOpen);

      void drawCarnifexTail() {
        final y0 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Y) * r;
        final z0 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Z) * r;
        final y1 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Y) * r;
        final z1 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Z) * r;
        final y2 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Y) * r;
        final z2 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Z) * r;
        final y3 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Y) * r;
        final z3 =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Z) * r;

        final baseZ = r * 0.56 + pelvisZ;
        final v0 = Iso3D.project(cx, cy, -r * 0.52, y0 * 0.35, baseZ + z0, c, s);
        final v1 = Iso3D.project(
          cx,
          cy,
          -r * 0.88,
          y1 * 0.72,
          baseZ + r * 0.10 + z1,
          c,
          s,
        );
        final v2 = Iso3D.project(
          cx,
          cy,
          -r * 1.24,
          y2 * 0.95,
          baseZ + r * 0.24 + z2,
          c,
          s,
        );
        final v3 = Iso3D.project(
          cx,
          cy,
          -r * 1.56,
          y3,
          baseZ + r * 0.20 + z3,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, v0, v1, _gaiaCarapaceDark, 4.0);
        Iso3D.drawLineRound(canvas, v0, v1, _gaiaCarapaceMid, 2.6);
        Iso3D.drawLineRound(canvas, v1, v2, _gaiaCarapaceMid, 3.0);
        Iso3D.drawLineRound(canvas, v2, v3, _gaiaEmerald, 2.0);
      }

      void drawCarnifexLimbs(double side) {
        final isLeft = side < 0.0;
        final strideX = GaiaFeralSkeletonRig.at(
              dpBase,
              isLeft
                  ? GaiaFeralSkeletonRig.chLeftLegStrideX
                  : GaiaFeralSkeletonRig.chRightLegStrideX,
            ) *
            r;
        final liftZ = GaiaFeralSkeletonRig.at(
              dpBase,
              isLeft
                  ? GaiaFeralSkeletonRig.chLeftLegLiftZ
                  : GaiaFeralSkeletonRig.chRightLegLiftZ,
            ) *
            r;
        final kneeFlex = GaiaFeralSkeletonRig.at(
              dpBase,
              isLeft
                  ? GaiaFeralSkeletonRig.chLeftKneeFlexZ
                  : GaiaFeralSkeletonRig.chRightKneeFlexZ,
            ) *
            r;
        final armSwing = GaiaFeralSkeletonRig.at(
              dpBase,
              isLeft
                  ? GaiaFeralSkeletonRig.chLeftArmSwingX
                  : GaiaFeralSkeletonRig.chRightArmSwingX,
            ) *
            r;

        // 3-segment digitigrade raptor hind leg (`femur -> knee -> tarsometatarsus -> 3 talons`)
        final hipPt = Iso3D.project(
          cx,
          cy,
          -r * 0.14,
          side * r * 0.38,
          r * 0.54 + pelvisZ,
          c,
          s,
        );
        final kneePt = Iso3D.project(
          cx,
          cy,
          r * 0.10 + strideX * 0.45,
          side * r * 0.52,
          r * 0.42 + pelvisZ + kneeFlex * 0.50,
          c,
          s,
        );
        final hockPt = Iso3D.project(
          cx,
          cy,
          -r * 0.24 + strideX * 0.72,
          side * r * 0.56,
          r * 0.22 + liftZ * 0.80,
          c,
          s,
        );
        final footLx = -r * 0.08 + strideX;
        final footLy = side * r * 0.58;
        final footPt = Iso3D.project(cx, cy, footLx, footLy, liftZ, c, s);

        Iso3D.drawLineRound(canvas, hipPt, kneePt, _gaiaCarapaceMid, 3.6);
        Iso3D.drawLineRound(canvas, kneePt, hockPt, _gaiaCarapaceDark, 2.8);
        Iso3D.drawLineRound(canvas, hockPt, footPt, _gaiaCarapaceMid, 2.5);
        for (final tOff in const <double>[-0.08, 0.0, 0.08]) {
          final talonTip = Iso3D.project(
            cx,
            cy,
            footLx + r * 0.18,
            footLy + tOff * r,
            liftZ,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, footPt, talonTip, _gaiaIvory, 1.4);
        }

        // Hunter forelimb with 3 long curved scythe claws (`mon_gaia_carnifex_draconico.png`)
        final shoulder = Iso3D.project(
          cx,
          cy,
          r * 0.42,
          side * r * 0.40,
          r * 0.60 + pelvisZ,
          c,
          s,
        );
        final elbow = Iso3D.project(
          cx,
          cy,
          r * 0.56 + armSwing * 0.5,
          side * r * 0.56,
          r * 0.44 + pelvisZ,
          c,
          s,
        );
        final wrist = Iso3D.project(
          cx,
          cy,
          r * 0.78 + armSwing,
          side * r * 0.50,
          r * 0.36 + pelvisZ,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, shoulder, elbow, _gaiaCarapaceMid, 2.6);
        Iso3D.drawLineRound(canvas, elbow, wrist, _gaiaEmerald, 2.2);

        final clawOrder = c >= 0.0
            ? const <double>[-0.10, 0.0, 0.10]
            : const <double>[0.10, 0.0, -0.10];
        for (final clawOff in clawOrder) {
          final midCurve = Iso3D.project(
            cx,
            cy,
            r * 1.00 + armSwing,
            side * r * (0.48 + clawOff),
            r * (0.30 + clawOff * 0.18) + pelvisZ,
            c,
            s,
          );
          final scytheTip = Iso3D.project(
            cx,
            cy,
            r * 1.08 + armSwing,
            side * r * (0.44 + clawOff),
            r * (0.08 + clawOff * 0.22) + pelvisZ,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(wrist.dx, wrist.dy)
            ..quadraticBezierTo(
              midCurve.dx,
              midCurve.dy,
              scytheTip.dx,
              scytheTip.dy,
            );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _gaiaLime,
            1.7,
            round: true,
          );
        }
      }

      void drawCarnifexHeadJaws() {
        final headDz =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chHeadPitchZ) *
                r;
        final headDy =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chHeadYawY) * r;
        final neck = Iso3D.project(
          cx,
          cy,
          r * 0.62,
          headDy * 0.5,
          r * 0.72 + pelvisZ,
          c,
          s,
        );
        final skull = Iso3D.project(
          cx,
          cy,
          r * 0.96,
          headDy,
          r * 0.86 + pelvisZ + headDz,
          c,
          s,
        );
        final snoutTip = Iso3D.project(
          cx,
          cy,
          r * 1.42,
          headDy,
          r * 0.82 + pelvisZ + headDz,
          c,
          s,
        );
        final lowerJawTip = Iso3D.project(
          cx,
          cy,
          r * 1.36,
          headDy,
          r * (0.68 - jawOpen * 0.14) + pelvisZ + headDz,
          c,
          s,
        );

        // Glowing lime-green neuro-acid throat + toothed upper & lower jaws
        Iso3D.drawLineRound(canvas, neck, skull, _gaiaCarapaceMid, 4.4);
        final acidMaw = Offset(
          (snoutTip.dx + lowerJawTip.dx) * 0.5,
          (snoutTip.dy + lowerJawTip.dy) * 0.5,
        );
        Iso3D.drawLineRound(canvas, skull, acidMaw, _gaiaLime, 2.4);
        Iso3D.drawLineRound(canvas, skull, lowerJawTip, _gaiaBoneTan, 2.3);
        Iso3D.drawLineRound(canvas, skull, snoutTip, _gaiaEmerald, 3.4);
        // Serrated ivory teeth along upper & lower jaw (`mon_gaia_carnifex_draconico.png`)
        for (final t in const <double>[0.45, 0.72, 0.94]) {
          final toothU = Offset.lerp(skull, snoutTip, t)!;
          final toothL = Offset.lerp(skull, lowerJawTip, t)!;
          Iso3D.fillCircle(canvas, Offset(toothU.dx, toothU.dy + 1.1), 0.9, _gaiaIvory);
          Iso3D.fillCircle(canvas, Offset(toothL.dx, toothL.dy - 0.9), 0.8, _gaiaIvory);
        }
        // Cranial crest spines + amber predator eye
        for (final cxOff in const <double>[0.82, 0.96]) {
          final cBase = Iso3D.project(
            cx,
            cy,
            cxOff * r,
            headDy,
            r * 0.90 + pelvisZ + headDz,
            c,
            s,
          );
          final cTip = Iso3D.project(
            cx,
            cy,
            (cxOff - 0.16) * r,
            headDy,
            r * 1.06 + pelvisZ + headDz,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, cBase, cTip, _gaiaEmerald, 1.8);
        }
        if (s >= -0.30) {
          final eyePt = Iso3D.project(
            cx,
            cy,
            r * 1.08,
            headDy + nearSide * r * 0.18,
            r * 0.86 + pelvisZ + headDz,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, eyePt, 1.5, _gaiaAmber);
        }
      }

      if (s >= 0.0) drawCarnifexTail();
      drawCarnifexLimbs(farSide);
      if (s < 0.0) drawCarnifexHeadJaws();

      // Warm beige-green underbelly + forward-leaning scaled emerald theropod torso
      final bellyRear =
          Iso3D.project(cx, cy, -r * 0.36, 0, r * 0.34 + pelvisZ, c, s);
      final bellyFront =
          Iso3D.project(cx, cy, r * 0.56, 0, r * 0.44 + pelvisZ, c, s);
      Iso3D.drawLineRound(canvas, bellyRear, bellyFront, _gaiaBoneTan, 4.2);

      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.72,
        radiusTop: r * 0.50,
        zBottom: r * 0.36 + pelvisZ,
        zTop: r * 0.86 + pelvisZ,
        yaw: yaw,
        stretchX: 1.26,
        stretchY: 0.80,
        wallColor: _gaiaCarapaceDark,
        roofColor: _gaiaCarapaceMid,
        rimColor: _gaiaEmerald,
      );
      // Continuous serrated dorsal spine row (`mon_gaia_carnifex_draconico.png`)
      final spineOrder = s >= 0.0
          ? const <double>[-0.50, -0.26, -0.02, 0.22, 0.46]
          : const <double>[0.46, 0.22, -0.02, -0.26, -0.50];
      for (final sx in spineOrder) {
        final spBase =
            Iso3D.project(cx, cy, sx * r, 0, r * 0.86 + pelvisZ, c, s);
        final spTip = Iso3D.project(
          cx,
          cy,
          (sx - 0.12) * r,
          0,
          r * 1.12 + pelvisZ,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, spBase, spTip, _gaiaEmerald, 2.2);
        Iso3D.fillCircle(canvas, spTip, 1.0, _gaiaLime);
      }

      if (s >= 0.0) drawCarnifexHeadJaws();
      drawCarnifexLimbs(nearSide);
      if (s < 0.0) drawCarnifexTail();
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `mon_cyborg` — Quimera Cromo-Carniceira (`06_mon_cyborg_quimera_cromo_carniceira.png`):
      // 360° Painter-sorted biomechanical predator driven by `CyborgKinematicDpTable` (`O(1)`):
      // striated hunchbacked thorax, long forelimbs with 3 long incandescent orange-fire claws,
      // digitigrade hind legs, dorsal cylindrical flamethrower cannon with fire jet, and
      // 6-segment biomechanical scorpion tail arching over the back with incandescent stinger!
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final phaseQ = CyborgKinematicDpTable.quantizePhase(walkPhase);
      final flamePulse = CyborgKinematicDpTable.boneAux(
        CyborgRigId.chimeraMonster,
        phaseQ,
        CyborgKinematicDpTable.bChimeraFlameCannon,
      );

      void drawChimeraFlank(double side) {
        final isLeft = side < 0.0;
        // 1. Digitigrade mechanical hind leg + circular hip drum + 3 orange claws
        final hindBone = isLeft
            ? CyborgKinematicDpTable.bChimeraHindLegL
            : CyborgKinematicDpTable.bChimeraHindLegR;
        final hipPt = CyborgKinematicDpTable.projectBone3D(
          CyborgRigId.chimeraMonster,
          phaseQ,
          hindBone,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final hockPt = Iso3D.project(
          cx,
          cy,
          -r * 0.68,
          side * r * 0.62,
          r * 0.28,
          c,
          s,
        );
        final footGx = CyborgKinematicDpTable.boneGx(
          CyborgRigId.chimeraMonster,
          phaseQ,
          hindBone + 1,
        );
        final footGy = CyborgKinematicDpTable.boneGy(
          CyborgRigId.chimeraMonster,
          phaseQ,
          hindBone + 1,
        );
        final footPt = Iso3D.project(
          cx,
          cy,
          footGx * r,
          footGy * r,
          0.0,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hipPt, hockPt, _cyborgChromeShade, 3.2);
        Iso3D.drawLineRound(canvas, hockPt, footPt, _cyborgTitaniumMid, 2.6);
        Iso3D.fillCircle(canvas, hipPt, r * 0.18, _cyborgChromeShade);
        Iso3D.strokeCircle(canvas, hipPt, r * 0.10, _cyborgAmber, 1.0);
        for (final cOff in const <double>[-0.08, 0.0, 0.08]) {
          final hClaw = Iso3D.project(
            cx,
            cy,
            (footGx + 0.18) * r,
            (footGy + cOff) * r,
            0.0,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, footPt, hClaw, _cyborgAmber, 1.3);
        }

        // 2. Long muscular forelimb + 3 Long Incandescent Orange-Fire Claws (`TripleFireClawsL/R`)!
        final foreBone = isLeft
            ? CyborgKinematicDpTable.bChimeraForeArmL
            : CyborgKinematicDpTable.bChimeraForeArmR;
        final shPt = Iso3D.project(
          cx,
          cy,
          r * 0.28,
          side * r * 0.44,
          r * 0.50,
          c,
          s,
        );
        final elbowPt = CyborgKinematicDpTable.projectBone3D(
          CyborgRigId.chimeraMonster,
          phaseQ,
          foreBone,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final wristGx = CyborgKinematicDpTable.boneGx(
          CyborgRigId.chimeraMonster,
          phaseQ,
          foreBone + 1,
        );
        final wristGy = CyborgKinematicDpTable.boneGy(
          CyborgRigId.chimeraMonster,
          phaseQ,
          foreBone + 1,
        );
        final wristGz = CyborgKinematicDpTable.boneGz(
          CyborgRigId.chimeraMonster,
          phaseQ,
          foreBone + 1,
        ).clamp(0.08, 0.40);
        final wristPt = Iso3D.project(
          cx,
          cy,
          wristGx * r,
          wristGy * r,
          wristGz * r,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, shPt, elbowPt, _cyborgChromeShade, 3.4);
        Iso3D.drawLineRound(canvas, elbowPt, wristPt, _cyborgChrome, 2.9);
        Iso3D.fillCircle(canvas, wristPt, 2.0, _cyborgTitaniumDark);

        // 3 long curved incandescent orange-fire claws
        for (var cl = -1; cl <= 1; cl++) {
          final clawTip = Iso3D.project(
            cx,
            cy,
            (wristGx + 0.42 - cl.abs() * 0.05) * r,
            (wristGy + cl * 0.14) * r,
            (wristGz - 0.14) * r,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, wristPt, clawTip, _cyborgAmber, 2.0);
          Iso3D.drawLineRound(
            canvas,
            Offset(
              wristPt.dx * 0.45 + clawTip.dx * 0.55,
              wristPt.dy * 0.45 + clawTip.dy * 0.55,
            ),
            clawTip,
            _cyborgSolarCore,
            1.0,
          );
        }
      }

      void drawChimeraHead() {
        final headPt = CyborgKinematicDpTable.projectBone3D(
          CyborgRigId.chimeraMonster,
          phaseQ,
          CyborgKinematicDpTable.bChimeraSkull,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final snoutPt = Iso3D.project(cx, cy, r * 1.28, 0, r * 0.50, c, s);
        final jawPt = Iso3D.project(cx, cy, r * 1.18, 0, r * 0.34, c, s);
        Iso3D.drawLineRound(canvas, headPt, jawPt, _cyborgCrimson, 2.8);
        Iso3D.drawDome3D(
          canvas,
          cx: headPt.dx,
          cy: headPt.dy,
          zBase: 0,
          radius: r * 0.27,
          fullSphere: true,
          domeColor: _cyborgChromeShade,
          collarColor: _cyborgTitaniumDark,
        );
        Iso3D.drawLineRound(canvas, headPt, snoutPt, _cyborgChrome, 3.0);
        if (s >= -0.20) {
          for (final ey in const <double>[-0.14, 0.14]) {
            final optic =
                Iso3D.project(cx, cy, r * 1.06, ey * r, r * 0.60, c, s);
            Iso3D.fillCircle(canvas, optic, 1.4, _cyborgCrimson);
          }
        }
      }

      void drawScorpionTail6Segs() {
        var prevPt = Iso3D.project(cx, cy, -r * 0.52, 0, r * 0.52, c, s);
        for (var seg = 0; seg < 6; seg++) {
          final curPt = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.chimeraMonster,
            phaseQ,
            CyborgKinematicDpTable.bChimeraTailSeg0 + seg,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final thick = (3.4 - seg * 0.26).clamp(1.8, 3.6);
          Iso3D.drawLineRound(canvas, prevPt, curPt, _cyborgTitaniumDark, thick + 0.9);
          Iso3D.drawLineRound(canvas, prevPt, curPt, _cyborgChromeShade, thick);
          Iso3D.fillCircle(canvas, curPt, thick * 0.45, _cyborgTitaniumMid);
          prevPt = curPt;
        }
        // Incandescent Orange-Fire Scorpion Stinger & Twin Flame Barbs!
        final stingerPt = CyborgKinematicDpTable.projectBone3D(
          CyborgRigId.chimeraMonster,
          phaseQ,
          CyborgKinematicDpTable.bChimeraStinger,
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
        );
        final flameTip = Iso3D.project(
          cx,
          cy,
          (CyborgKinematicDpTable.boneGx(
                    CyborgRigId.chimeraMonster,
                    phaseQ,
                    CyborgKinematicDpTable.bChimeraStinger,
                  ) +
                  0.42 * flamePulse) *
              r,
          CyborgKinematicDpTable.boneGy(
                CyborgRigId.chimeraMonster,
                phaseQ,
                CyborgKinematicDpTable.bChimeraStinger,
              ) *
              r,
          (CyborgKinematicDpTable.boneGz(
                    CyborgRigId.chimeraMonster,
                    phaseQ,
                    CyborgKinematicDpTable.bChimeraStinger,
                  ) +
                  0.10) *
              r,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, prevPt, stingerPt, _cyborgAmber, 2.8);
        Iso3D.drawLineRound(canvas, stingerPt, flameTip, _cyborgAmber, 3.0);
        Iso3D.drawLineRound(canvas, stingerPt, flameTip, _cyborgSolarCore, 1.5);
      }

      void drawDorsalFlamethrower() {
        final breech = Iso3D.project(cx, cy, -r * 0.22, -r * 0.10, r * 0.98, c, s);
        final muzzle = Iso3D.project(cx, cy, r * 0.72, -r * 0.10, r * 0.96, c, s);
        final jetTip = Iso3D.project(
          cx,
          cy,
          r * (1.28 + 0.24 * flamePulse),
          -r * 0.10,
          r * 0.88,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, breech, muzzle, _cyborgTitaniumDark, 4.6);
        Iso3D.drawLineRound(canvas, breech, muzzle, _cyborgChromeShade, 2.6);
        Iso3D.fillCircle(canvas, muzzle, 2.2, _cyborgAmber);
        // Blazing muzzle fire jet
        Iso3D.drawLineRound(canvas, muzzle, jetTip, _cyborgAmber, 3.6 * flamePulse);
        Iso3D.drawLineRound(
          canvas,
          muzzle,
          Offset(muzzle.dx * 0.35 + jetTip.dx * 0.65, muzzle.dy * 0.35 + jetTip.dy * 0.65),
          _cyborgSolarCore,
          1.8,
        );
      }

      if (s >= 0.0) drawScorpionTail6Segs();
      drawChimeraFlank(farSide);
      if (s < 0.0) drawChimeraHead();

      // Striated biomechanical predator carapace
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.68,
        radiusTop: r * 0.50,
        zBottom: r * 0.34,
        zTop: r * 0.86,
        yaw: yaw,
        stretchX: 1.24,
        stretchY: 0.82,
        wallColor: _cyborgTitaniumDark,
        roofColor: _cyborgChromeShade,
        rimColor: _cyborgTitaniumMid,
      );
      drawDorsalFlamethrower();

      if (s >= 0.0) drawChimeraHead();
      drawChimeraFlank(nearSide);
      if (s < 0.0) drawScorpionTail6Segs();
      return;
    }

    if (faction == FactionId.phageVirus) {
      // `mon_virus` — Aberração Polimórfica Phage-X (`06_mon_virus_aberracao_polimorfica_phage_x.png`):
      // Hunched bipedal xenomorphic predator on 2 reverse-jointed digitigrade hind legs with 3 talons,
      // ribbed chitinous thorax, elongated curved glossy xenomorphic skull with cyan eye slits & magenta oral tendrils,
      // 3 large glowing cyan-turquoise & magenta dorsal bio-sacs with curved horns, 6 whipping dorsal tentacles,
      // and 2 massive serrated mantis scythe-blade forearms with incandescent cyan-white edges — 100% sorted in 360°!
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final sacScale = PhageOmegaSkeletonRig.sampleLut(
        PhageOmegaSkeletonRig.sacPulse,
        visualTime * 2.0,
      );

      void drawDigitigradeHindLeg(double side) {
        final legPhase = walkPhase + (side < 0 ? 0.0 : math.pi);
        final stride = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.digitigradeStride,
              legPhase,
            ) *
            r *
            0.20;
        final hockLift = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.digitigradeHockLift,
              legPhase,
            ) *
            r *
            0.10;

        final hip = Iso3D.project(
          cx,
          cy,
          -r * 0.10,
          side * r * 0.36,
          r * 0.50,
          c,
          s,
        );
        final fwdKnee = Iso3D.project(
          cx,
          cy,
          r * 0.20 + stride * 0.55,
          side * r * 0.44,
          r * 0.34 + hockLift * 0.5,
          c,
          s,
        );
        final rearHock = Iso3D.project(
          cx,
          cy,
          -r * 0.22 + stride * 0.40,
          side * r * 0.42,
          r * 0.24 + hockLift,
          c,
          s,
        );
        final ankle = Iso3D.project(
          cx,
          cy,
          r * 0.14 + stride,
          side * r * 0.38,
          r * 0.03,
          c,
          s,
        );

        // Muscular striated thigh -> reverse-jointed hock -> metatarsus
        Iso3D.drawLineRound(canvas, hip, fwdKnee, _phageAbyss, 4.0);
        Iso3D.drawLineRound(canvas, hip, fwdKnee, _phageArmorLit, 1.8);
        Iso3D.drawLineRound(canvas, fwdKnee, rearHock, _phageChitin, 3.2);
        Iso3D.drawLineRound(canvas, rearHock, ankle, _phageAbyss, 2.7);
        // 3 raptor talons fanning forward
        for (final tOff in const <double>[-0.14, 0.0, 0.14]) {
          final clawTip = Iso3D.project(
            cx,
            cy,
            r * 0.36 + stride,
            (side * 0.38 + tOff) * r,
            0.0,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, ankle, clawTip, _phageArmorLit, 1.5);
        }
      }

      void drawMantisScytheArm(double side) {
        final slash = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.scytheSlash,
              visualTime * 2.0 + (side < 0 ? 0.0 : 2.1),
            ) *
            r *
            0.14;
        final shoulder = Iso3D.project(
          cx,
          cy,
          r * 0.26,
          side * r * 0.48,
          r * 0.68,
          c,
          s,
        );
        final elbow = Iso3D.project(
          cx,
          cy,
          r * 0.54 + slash * 0.4,
          side * r * 0.72,
          r * 0.52,
          c,
          s,
        );
        final elbowSpike = Iso3D.project(
          cx,
          cy,
          r * 0.38,
          side * r * 0.86,
          r * 0.78,
          c,
          s,
        );
        final wrist = Iso3D.project(
          cx,
          cy,
          r * 0.82 + slash * 0.7,
          side * r * 0.58,
          r * 0.36,
          c,
          s,
        );
        final thumbHook = Iso3D.project(
          cx,
          cy,
          r * 0.94 + slash * 0.7,
          side * r * 0.32,
          r * 0.38,
          c,
          s,
        );
        final bladeBelly = Iso3D.project(
          cx,
          cy,
          r * 1.18 + slash,
          side * r * 0.54,
          r * 0.18,
          c,
          s,
        );
        final bladeTip = Iso3D.project(
          cx,
          cy,
          r * 1.46 + slash,
          side * r * 0.24,
          r * 0.04,
          c,
          s,
        );

        // Muscular bicep + upward cyan-tipped elbow spur + inner mantis hook
        Iso3D.drawLineRound(canvas, shoulder, elbow, _phageChitin, 3.6);
        Iso3D.drawLineRound(canvas, shoulder, elbow, _phageArmorLit, 1.5);
        Iso3D.drawLineRound(canvas, elbow, elbowSpike, _phageTurquoise, 1.8);
        Iso3D.drawLineRound(canvas, elbow, wrist, _phageGunmetalMid, 3.2);
        Iso3D.drawLineRound(canvas, wrist, thumbHook, _phageArmorLit, 1.6);

        // Curved serrated mantis scythe-blade (`06_mon_virus` glowing cyan-white tip!)
        Iso3D.scratchPath
          ..reset()
          ..moveTo(wrist.dx, wrist.dy)
          ..quadraticBezierTo(
            bladeBelly.dx,
            bladeBelly.dy,
            bladeTip.dx,
            bladeTip.dy,
          )
          ..lineTo(
            (wrist.dx + bladeBelly.dx) * 0.5,
            (wrist.dy + bladeBelly.dy) * 0.5 - 2.2,
          )
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageGunmetalLit);
        Iso3D.drawLineRound(canvas, wrist, bladeBelly, _phageGunmetalDark, 2.4);
        Iso3D.drawLineRound(canvas, bladeBelly, bladeTip, _phageTurquoise, 2.8);
        Iso3D.drawLineRound(canvas, bladeBelly, bladeTip, _phageCyanCore, 1.4);
        Iso3D.fillCircle(canvas, bladeTip, 1.3, Colors.white);
      }

      // 6 Whipping Dorsal Tentacles sorted individually by camera depth `wy`
      const tentSides = <double>[-1.0, -1.0, -0.6, 0.6, 1.0, 1.0];
      const tentZ = <double>[0.82, 0.60, 0.92, 0.90, 0.80, 0.58];
      for (var k = 0; k < 6; k++) {
        final ly = tentSides[k] * r * 0.68;
        final lx = -r * 0.38;
        PhageOmegaSkeletonRig.sortIdx[k] = k;
        PhageOmegaSkeletonRig.sortDepth[k] = lx * s + ly * c;
      }
      PhageOmegaSkeletonRig.sortScratchByDepthAsc(6);

      void drawWhippingTentacle(int tIdx) {
        final tSide = tentSides[tIdx];
        final z0 = tentZ[tIdx] * r;
        final w1 = PhageOmegaSkeletonRig.sampleWhipWave(
              1,
              visualTime * 2.0 + tIdx * 1.05,
            ) *
            r *
            0.16;
        final w3 = PhageOmegaSkeletonRig.sampleWhipWave(
              3,
              visualTime * 2.0 + tIdx * 1.05,
            ) *
            r *
            0.20;
        final p0 =
            Iso3D.project(cx, cy, -r * 0.16, tSide * r * 0.28, z0, c, s);
        final p1 = Iso3D.project(
          cx,
          cy,
          -r * 0.58,
          tSide * r * 0.82 + w1,
          z0 + r * 0.22,
          c,
          s,
        );
        final p2 = Iso3D.project(
          cx,
          cy,
          -r * 0.88,
          tSide * r * 1.08 + w3,
          z0 - r * 0.04,
          c,
          s,
        );
        Iso3D.scratchPath
          ..reset()
          ..moveTo(p0.dx, p0.dy)
          ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageAbyss, 2.8, round: true);
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _phageMagenta,
          1.4,
          round: true,
        );
        Iso3D.fillCircle(canvas, p2, 1.5, _phageNeonPink);
      }

      // 3 Large Bioluminescent Dorsal Sacs (`06_mon_virus`: 2 upper shoulder sacs + 1 lower flank sac)
      const sacCoords = <(double, double, double, double)>[
        (-0.06, -0.44, 0.96, 0.30), // Upper-left shoulder sac
        (-0.06, 0.44, 0.96, 0.30), // Upper-right shoulder sac
        (-0.24, 0.62, 0.72, 0.22), // Lower lateral sac
      ];
      void drawBioSac(int sIdx) {
        final sc = sacCoords[sIdx];
        final sacCenter =
            Iso3D.project(cx, cy, sc.$1 * r, sc.$2 * r, sc.$3 * r, c, s);
        final hornTip = Iso3D.project(
          cx,
          cy,
          (sc.$1 - 0.16) * r,
          sc.$2 * 1.18 * r,
          (sc.$3 + 0.38) * r,
          c,
          s,
        );
        final sr = sc.$4 * r * sacScale;

        // Curved dorsal chitinous horn crowning the bio-sac
        Iso3D.drawLineRound(canvas, sacCenter, hornTip, _phageGunmetalMid, 2.6);
        Iso3D.drawLineRound(canvas, sacCenter, hornTip, _phageCyanCore, 1.0);

        // Dark chitinous calyx rim + glowing cyan-turquoise outer membrane + neon-magenta core!
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: sacCenter,
            width: sr * 1.85,
            height: sr * 2.25,
          ),
          _phageAbyss,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: sacCenter,
            width: sr * 1.42,
            height: sr * 1.78,
          ),
          _phageTurquoise,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(sacCenter.dx, sacCenter.dy + sr * 0.20),
            width: sr * 0.95,
            height: sr * 1.10,
          ),
          _phageNeonPink,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(sacCenter.dx - sr * 0.18, sacCenter.dy - sr * 0.24),
          sr * 0.24,
          Colors.white,
        );
      }

      void drawXenomorphSkull() {
        final neck = Iso3D.project(cx, cy, r * 0.24, 0, r * 0.72, c, s);
        final craniumBack =
            Iso3D.project(cx, cy, r * 0.04, 0, r * 0.94, c, s);
        final snoutTip =
            Iso3D.project(cx, cy, r * 0.84, 0, r * 0.54, c, s);
        final jawChin =
            Iso3D.project(cx, cy, r * 0.62, 0, r * 0.44, c, s);

        // Elongated curved glossy xenomorphic cranium
        Iso3D.scratchPath
          ..reset()
          ..moveTo(craniumBack.dx, craniumBack.dy)
          ..quadraticBezierTo(
            (neck.dx + snoutTip.dx) * 0.5,
            craniumBack.dy - r * 0.14,
            snoutTip.dx,
            snoutTip.dy,
          )
          ..lineTo(jawChin.dx, jawChin.dy)
          ..lineTo(neck.dx, neck.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageAbyss);
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _phageArmorLit,
          1.3,
          round: true,
        );
        // Glossy cranial ridge + slanted cyan eye slits
        Iso3D.drawLineRound(canvas, craniumBack, snoutTip, _phageRoseCore, 1.0);
        final eye0 = Iso3D.project(
          cx,
          cy,
          r * 0.58,
          nearSide * r * 0.14,
          r * 0.62,
          c,
          s,
        );
        final eye1 = Iso3D.project(
          cx,
          cy,
          r * 0.74,
          nearSide * r * 0.08,
          r * 0.56,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, eye0, eye1, _phageCyanCore, 1.6);

        // 2 writhing neon-magenta oral tendrils under the jaws (`06_mon_virus.png`)
        for (final mSide in const <double>[-0.18, 0.18]) {
          final mMid = Iso3D.project(
            cx,
            cy,
            r * 0.80,
            mSide * 1.6 * r,
            r * 0.36,
            c,
            s,
          );
          final mTip = Iso3D.project(
            cx,
            cy,
            r * 0.72,
            mSide * 1.2 * r,
            r * 0.22,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(jawChin.dx, jawChin.dy)
            ..quadraticBezierTo(mMid.dx, mMid.dy, mTip.dx, mTip.dy);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _phageNeonPink,
            1.6,
            round: true,
          );
        }
      }

      // --- Strict 360° Painter's Order Assembly ---
      // 1. Far-side tentacles, hind leg, scythe arm, and far dorsal sacs
      for (var n = 0; n < 6; n++) {
        if (PhageOmegaSkeletonRig.sortDepth[n] < 0.0) {
          drawWhippingTentacle(PhageOmegaSkeletonRig.sortIdx[n]);
        }
      }
      drawDigitigradeHindLeg(farSide);
      drawMantisScytheArm(farSide);
      for (var sIdx = 0; sIdx < 3; sIdx++) {
        final sc = sacCoords[sIdx];
        if ((sc.$1 * s + sc.$2 * c) < 0.0) drawBioSac(sIdx);
      }
      if (s < 0.0) drawXenomorphSkull();

      // 2. Hunched ribbed chitinous thorax + glowing magenta sternal muscle core
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.44,
        radiusTop: r * 0.54,
        zBottom: r * 0.40,
        zTop: r * 0.86,
        yaw: yaw,
        stretchX: 1.16,
        stretchY: 0.94,
        wallColor: _phageAbyss,
        roofColor: _phageChitin,
        rimColor: _phageArmorLit,
      );
      if (s >= -0.10) {
        final pectPt = Iso3D.project(cx, cy, r * 0.48, 0, r * 0.62, c, s);
        Iso3D.fillCircle(canvas, pectPt, r * 0.16, _phageMagenta);
        Iso3D.fillCircle(canvas, pectPt, r * 0.08, _phageNeonPink);
      }

      // 3. Front xenomorph skull, near dorsal sacs, near tentacles, near hind leg & near mantis scythe!
      if (s >= 0.0) drawXenomorphSkull();
      for (var sIdx = 0; sIdx < 3; sIdx++) {
        final sc = sacCoords[sIdx];
        if ((sc.$1 * s + sc.$2 * c) >= 0.0) drawBioSac(sIdx);
      }
      for (var n = 0; n < 6; n++) {
        if (PhageOmegaSkeletonRig.sortDepth[n] >= 0.0) {
          drawWhippingTentacle(PhageOmegaSkeletonRig.sortIdx[n]);
        }
      }
      drawDigitigradeHindLeg(nearSide);
      drawMantisScytheArm(nearSide);
      return;
    }

    // Articulated cyber/viral assault predators (`cyborg`, `virus`)
    for (final lx in <double>[-r * 0.45, r * 0.45]) {
      for (final side in const <double>[-1.0, 1.0]) {
        final step = math.sin(walkPhase + lx + side) * r * 0.22;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: lx,
          hipLy: side * r * 0.42,
          hipLz: r * 0.42,
          footLx: lx + step,
          footLy: side * r * 0.95,
          kneeLiftZ: r * 0.26,
          femurColor: primary,
          tibiaColor: accent,
          thickness: 2.4,
        );
      }
    }
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      zBottom: r * 0.30,
      zTop: r * 0.90,
      halfLenX: r * 0.92,
      halfWidY: r * 0.56,
      topTaper: 0.72,
      baseColor: primary,
      topColor: Iso3D.tint(primary, accent, 0.5),
      rimColor: Colors.white,
    );

    if (faction == FactionId.chromeCyborg) {
      // `mon_cyborg` — Quimera Cromo-Carniceira: dorsal flame cannon + thermal fore-claws!
      final m0 = Iso3D.project(cx, cy, -r * 0.1, 0, r * 1.05, c, s);
      final m1 = Iso3D.project(cx, cy, r * 1.15, 0, r * 1.08, c, s);
      Iso3D.drawLineRound(canvas, m0, m1, const Color(0xFFE2E8F0), 3.0);
      Iso3D.fillCircle(canvas, m1, 2.8, const Color(0xFFFB923C));
      for (final side in const <double>[-0.45, 0.45]) {
        final c0 = Iso3D.project(cx, cy, r * 0.85, side * r, r * 0.42, c, s);
        final c1 =
            Iso3D.project(cx, cy, r * 1.38, side * r * 0.55, r * 0.32, c, s);
        Iso3D.drawLineButt(canvas, c0, c1, accent, 2.2);
      }
    } else {
      // `mon_virus` — Aberração Polimórfica Phage-X: assimilated cyber-blades & viral tentacles!
      for (final side in const <double>[-1.0, 1.0]) {
        final lash = math.sin(visualTime * 3.0 + side) * r * 0.35;
        final t0 =
            Iso3D.project(cx, cy, -r * 0.2, side * r * 0.5, r * 0.78, c, s);
        final t1 = Iso3D.project(
          cx,
          cy,
          r * 1.25,
          side * r * 1.05 + lash,
          r * 0.95,
          c,
          s,
        );
        Iso3D.drawLineRound(
          canvas,
          t0,
          t1,
          side < 0 ? accent : Colors.white,
          2.2,
        );
      }
    }
  }

  /// 6 Heavy 3D Siege Tanks, Bipedal Missile Mechs, Hexa-Walkers & Gravitational Tripods (`mac_*`).
  /// Bespoke 3-Pass Painter-sorted 3D sculptures for all 6 v5.6.0 Specialized Ground Vehicles (`veh_*`):
  /// - `veh_solar`: Blindado Solar Helion 6×6 (3 axles / 6 extruded 3D wheels + dual prism laser turret)
  /// - `veh_axiom`: Destruidor Sobre Esteiras Gauss-VIII (armored caterpillar tracks + twin Gauss railgun turret)
  /// - `veh_cyborg`: Blindado Termobárico Fenrir 8×8 (4 axles / 8 extruded 3D wheels + 2×4 thermobaric rocket pod)
  /// - `veh_alien`: Carruagem Anelar de Antimatéria (4 large gyro-ring 3D wheels + antimatter orb projector)
  /// - `veh_gaia`: Tatu-Titã Couraçado Bio-Roda (6 serrated chitin bio-wheels + living acid salvo crest)
  /// - `veh_virus`: Transportador Peristáltico Bio-Roda (6 ribbed capsid bio-wheels + viral mortar launcher)
  static void _renderSpecializedVehicle3D(
    Canvas canvas, {
    required String specId,
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double wheelPhase,
    double recoilProgress = 0.0,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.25,
      depth: r * 1.85,
    );
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final tc = math.cos(turretYaw);
    final ts = math.sin(turretYaw);
    final rec = recoilProgress > 0.02 ? math.sin(recoilProgress * math.pi) * r * 0.24 : 0.0;

    switch (specId) {
      case 'veh_solar':
        // PASS 1: Far-side 3 axles (6x6)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          axleHalfLength: r * 0.72,
          axleHalfWidth: r * 0.56,
          wheelRadius: r * 0.21,
          tireWidth: r * 0.22,
          wheelCenterZ: r * 0.205,
          axleCount: 3,
          style: WheelVisualStyle.solarIndustrial,
          primary: primary,
          accent: accent,
        );
        // PASS 2: Sloped Helioprism 6x6 APC Hull with Recessed Wheel Wells + 360° Dual Prism Turret
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.14,
          zTop: r * 0.50,
          halfLenX: r * 1.04,
          halfWidY: r * 0.62,
          topTaper: 0.86,
          baseColor: _solarPlatinumShade,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );
        if (s >= -0.20) {
          final visorL = Iso3D.project(cx, cy, r * 0.96, -r * 0.34, r * 0.36, c, s);
          final visorR = Iso3D.project(cx, cy, r * 0.96, r * 0.34, r * 0.36, c, s);
          Iso3D.drawLineRound(canvas, visorL, visorR, _solarCyan, 2.8);
          Iso3D.drawLineRound(canvas, visorL, visorR, Colors.white, 1.0);
        }
        // 360° Dual Prism Laser Turret
        void drawHelionBarrels() {
          for (final bSide in const <double>[-0.22, 0.22]) {
            final b0 = Iso3D.project(cx, cy, r * (0.20 - rec), bSide * r, r * 0.64, tc, ts);
            final b1 = Iso3D.project(cx, cy, r * (1.28 - rec), bSide * r, r * 0.62, tc, ts);
            Iso3D.drawLineRound(canvas, b0, b1, _solarGold, 3.4);
            Iso3D.drawLineRound(canvas, b0, b1, _solarCyan, 1.5);
          }
        }
        if (ts < 0.0) drawHelionBarrels();
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.08,
          by: 0,
          zBottom: r * 0.48,
          zTop: r * 0.80,
          halfLenX: r * 0.52,
          halfWidY: r * 0.44,
          topTaper: 0.78,
          baseColor: _solarPlatinum,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );
        if (ts >= 0.0) drawHelionBarrels();
        // PASS 3: Near-side 3 axles (6x6) tucked flush into wheel wells
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          axleHalfLength: r * 0.72,
          axleHalfWidth: r * 0.56,
          wheelRadius: r * 0.21,
          tireWidth: r * 0.22,
          wheelCenterZ: r * 0.205,
          axleCount: 3,
          style: WheelVisualStyle.solarIndustrial,
          primary: primary,
          accent: accent,
        );

      case 'veh_axiom':
        // PASS 1: Far-side armored titanium caterpillar track
        VehicleWheelSystem3D.renderTrackedSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          halfLength: r * 1.12,
          trackCenterY: r * 0.72,
          trackHeight: r * 0.36,
          trackWidth: r * 0.36,
          roadWheelCount: 5,
          primary: primary,
          accent: accent,
          casingColor: _axiomTitanium,
          trimColor: _axiomChrome,
        );
        // PASS 2: Low-profile Faceted Axiom-Zero Gauss Destroyer Hull + Twin Railgun Turret
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.18,
          zTop: r * 0.56,
          halfLenX: r * 1.04,
          halfWidY: r * 0.60,
          topTaper: 0.82,
          baseColor: _axiomTitanium,
          topColor: _axiomSlate,
          rimColor: _axiomCyan,
        );
        void drawGaussRails() {
          for (final rSide in const <double>[-0.18, 0.18]) {
            final p0 = Iso3D.project(cx, cy, r * (0.24 - rec), rSide * r, r * 0.70, tc, ts);
            final p1 = Iso3D.project(cx, cy, r * (1.46 - rec), rSide * r, r * 0.68, tc, ts);
            Iso3D.drawLineRound(canvas, p0, p1, _axiomChrome, 3.4);
            Iso3D.drawLineRound(canvas, p0, p1, _axiomQuantumCyan, 1.4);
          }
          final core = Iso3D.project(cx, cy, r * (1.42 - rec), 0, r * 0.68, tc, ts);
          Iso3D.fillCircle(canvas, core, 2.2, _axiomQuantumCyan);
          Iso3D.fillCircle(canvas, core, 1.0, Colors.white);
        }
        if (ts < 0.0) drawGaussRails();
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.12,
          by: 0,
          zBottom: r * 0.54,
          zTop: r * 0.86,
          halfLenX: r * 0.58,
          halfWidY: r * 0.46,
          topTaper: 0.74,
          baseColor: _axiomSlate,
          topColor: _axiomChrome,
          rimColor: _axiomCyan,
        );
        if (ts >= 0.0) drawGaussRails();
        // PASS 3: Near-side armored titanium caterpillar track with 5 perspective roadwheels
        VehicleWheelSystem3D.renderTrackedSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          halfLength: r * 1.12,
          trackCenterY: r * 0.72,
          trackHeight: r * 0.36,
          trackWidth: r * 0.36,
          roadWheelCount: 5,
          primary: primary,
          accent: accent,
          casingColor: _axiomTitanium,
          trimColor: _axiomCyan,
        );

      case 'veh_cyborg':
        // PASS 1: Far-side 4 axles (8x8 heavy military wheels)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          axleHalfLength: r * 0.80,
          axleHalfWidth: r * 0.58,
          wheelRadius: r * 0.195,
          tireWidth: r * 0.22,
          wheelCenterZ: r * 0.19,
          axleCount: 4,
          style: WheelVisualStyle.cyborgMilitary,
          primary: primary,
          accent: accent,
        );
        // PASS 2: Armored 8x8 Thermobaric APC Hull + Dorsal 2x4 Rocket Battery
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.14,
          zTop: r * 0.52,
          halfLenX: r * 1.08,
          halfWidY: r * 0.64,
          topTaper: 0.88,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgCrimson,
        );
        if (s >= -0.20) {
          final slitL = Iso3D.project(cx, cy, r * 1.00, -r * 0.34, r * 0.38, c, s);
          final slitR = Iso3D.project(cx, cy, r * 1.00, r * 0.34, r * 0.38, c, s);
          Iso3D.drawLineRound(canvas, slitL, slitR, _cyborgAmber, 2.5);
        }
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.18,
          by: 0,
          zBottom: r * 0.50,
          zTop: r * 0.86,
          halfLenX: r * 0.50,
          halfWidY: r * 0.48,
          topTaper: 0.90,
          baseColor: const Color(0xFF7F1D1D),
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgAmber,
        );
        // 4 glowing thermobaric warhead tubes facing turretYaw
        for (var m = 0; m < 4; m++) {
          final my = (-0.27 + m * 0.18) * r;
          final wPt = Iso3D.project(cx, cy, r * (0.36 - rec), my, r * 0.72, tc, ts);
          Iso3D.fillCircle(canvas, wPt, 1.9, _cyborgCrimson);
          Iso3D.fillCircle(canvas, wPt, 0.9, _cyborgSolarCore);
        }
        // PASS 3: Near-side 4 axles (8x8) tucked flush under armored fenders
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          axleHalfLength: r * 0.80,
          axleHalfWidth: r * 0.58,
          wheelRadius: r * 0.195,
          tireWidth: r * 0.22,
          wheelCenterZ: r * 0.19,
          axleCount: 4,
          style: WheelVisualStyle.cyborgMilitary,
          primary: primary,
          accent: accent,
        );

      case 'veh_alien':
        // PASS 1: Far-side 2 tall gyroscopic antimatter ring-wheels (4x4)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          axleHalfLength: r * 0.64,
          axleHalfWidth: r * 0.58,
          wheelRadius: r * 0.27,
          tireWidth: r * 0.20,
          wheelCenterZ: r * 0.26,
          axleCount: 2,
          style: WheelVisualStyle.alienGyro,
          primary: primary,
          accent: accent,
        );
        // PASS 2: Swept Chrome-Violet Chariot Hull + Antimatter Singularity Projector
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.20,
          zTop: r * 0.54,
          halfLenX: r * 0.96,
          halfWidY: r * 0.54,
          topTaper: 0.72,
          baseColor: _veyrObsidian,
          topColor: _veyrChromeShade,
          rimColor: _veyrQuasarViolet,
        );
        final orbBase = Iso3D.project(cx, cy, r * (0.18 - rec), 0, r * 0.74, tc, ts);
        Iso3D.drawDome3D(
          canvas,
          cx: orbBase.dx,
          cy: orbBase.dy,
          zBase: 0,
          radius: r * 0.26,
          fullSphere: true,
          domeColor: _veyrMagenta,
          collarColor: _veyrWarpCyan,
        );
        for (final pSide in const <double>[-0.26, 0.26]) {
          final p0 = Iso3D.project(cx, cy, r * 0.10, pSide * r, r * 0.64, tc, ts);
          final p1 = Iso3D.project(cx, cy, r * (1.20 - rec), pSide * r * 0.55, r * 0.70, tc, ts);
          Iso3D.drawLineRound(canvas, p0, p1, _veyrChrome, 2.8);
          Iso3D.drawLineRound(canvas, p0, p1, _veyrWarpCyan, 1.1);
        }
        // PASS 3: Near-side 2 tall gyroscopic antimatter ring-wheels (4x4)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          axleHalfLength: r * 0.64,
          axleHalfWidth: r * 0.58,
          wheelRadius: r * 0.27,
          tireWidth: r * 0.20,
          wheelCenterZ: r * 0.26,
          axleCount: 2,
          style: WheelVisualStyle.alienGyro,
          primary: primary,
          accent: accent,
        );

      case 'veh_gaia':
        // PASS 1: Far-side 3 chitin bio-wheel drums (6x6)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          axleHalfLength: r * 0.72,
          axleHalfWidth: r * 0.58,
          wheelRadius: r * 0.225,
          tireWidth: r * 0.24,
          wheelCenterZ: r * 0.215,
          axleCount: 3,
          style: WheelVisualStyle.gaiaChitin,
          primary: primary,
          accent: accent,
        );
        // PASS 2: Domed Armored Armadillo Osteoderm Carapace + Bio-Acid Salvo Crest
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.16,
          zTop: r * 0.58,
          halfLenX: r * 1.02,
          halfWidY: r * 0.64,
          topTaper: 0.78,
          baseColor: _gaiaCarapaceDark,
          topColor: _gaiaEmerald,
          rimColor: _gaiaIvory,
        );
        // Segmented dorsal armadillo fossil ridges
        for (final rx in const <double>[-0.50, 0.0, 0.48]) {
          final rL = Iso3D.project(cx, cy, rx * r, -r * 0.48, r * 0.58, c, s);
          final rR = Iso3D.project(cx, cy, rx * r, r * 0.48, r * 0.58, c, s);
          Iso3D.drawLineRound(canvas, rL, rR, _gaiaBoneTan, 2.8);
          Iso3D.drawLineRound(canvas, rL, rR, _gaiaLime, 1.0);
        }
        final maw0 = Iso3D.project(cx, cy, r * (0.20 - rec), 0, r * 0.70, tc, ts);
        final maw1 = Iso3D.project(cx, cy, r * (1.16 - rec), 0, r * 0.66, tc, ts);
        Iso3D.drawLineRound(canvas, maw0, maw1, _gaiaBoneTan, 5.2);
        Iso3D.drawLineRound(canvas, maw0, maw1, _gaiaLime, 2.2);
        // PASS 3: Near-side 3 chitin bio-wheel drums (6x6)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          axleHalfLength: r * 0.72,
          axleHalfWidth: r * 0.58,
          wheelRadius: r * 0.225,
          tireWidth: r * 0.24,
          wheelCenterZ: r * 0.215,
          axleCount: 3,
          style: WheelVisualStyle.gaiaChitin,
          primary: primary,
          accent: accent,
        );

      case 'veh_virus':
      default:
        // PASS 1: Far-side 3 ribbed capsid bio-wheels (6x6)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          axleHalfLength: r * 0.74,
          axleHalfWidth: r * 0.57,
          wheelRadius: r * 0.215,
          tireWidth: r * 0.23,
          wheelCenterZ: r * 0.21,
          axleCount: 3,
          style: WheelVisualStyle.virusCapsid,
          primary: primary,
          accent: accent,
        );
        // PASS 2: Peristaltic Bio-Polymer Armored Hull + Translucent Viral Sac + Capsule Mortar
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.15,
          zTop: r * 0.52,
          halfLenX: r * 1.04,
          halfWidY: r * 0.62,
          topTaper: 0.84,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalMid,
          rimColor: _phageMagenta,
        );
        final sacPt = Iso3D.project(cx, cy, -r * 0.36, 0, r * 0.68, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: sacPt.dx,
          cy: sacPt.dy,
          zBase: 0,
          radius: r * 0.28,
          fullSphere: true,
          domeColor: _phageTurquoise,
          collarColor: _phageMagenta,
        );
        final m0 = Iso3D.project(cx, cy, r * (0.14 - rec), 0, r * 0.68, tc, ts);
        final m1 = Iso3D.project(cx, cy, r * (1.22 - rec), 0, r * 0.74, tc, ts);
        Iso3D.drawLineRound(canvas, m0, m1, _phageGunmetalLit, 4.4);
        Iso3D.drawLineRound(canvas, m0, m1, _phageNeonPink, 1.6);
        // PASS 3: Near-side 3 ribbed capsid bio-wheels (6x6)
        VehicleWheelSystem3D.renderWheeledAxleSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          axleHalfLength: r * 0.74,
          axleHalfWidth: r * 0.57,
          wheelRadius: r * 0.215,
          tireWidth: r * 0.23,
          wheelCenterZ: r * 0.21,
          axleCount: 3,
          style: WheelVisualStyle.virusCapsid,
          primary: primary,
          accent: accent,
        );
    }
  }

  /// 6 Heavy Siege Tanks & Walkers (360° independent `turretYaw`, armored tracks, hydraulic recoil).
  static void _renderHeavyTankOrMech3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    required double walkPhase,
    double recoilProgress = 0.0,
    double wheelPhase = 0.0,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.4,
      depth: r * 2.0,
    );
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final tc = math.cos(turretYaw);
    final ts = math.sin(turretYaw);

    switch (faction) {
      case FactionId.chromeCyborg:
        // `mac_cyborg` — Mecha Assaltante Centurião-Valkyr (`07_mac_cyborg_mecha_centuriao_valkyr.png`):
        // Driven by `CyborgKinematicDpTable` (`O(1)`):
        // - Reverse-knee digitigrade legs (`Hip -> ReverseKnee -> Ankle -> ThreeToeFoot`) oriented in `yaw`;
        // - 360° rotating upper torso (`turretYaw`, `tc`, `ts`) with forward-projecting angular dark-glass canopy;
        // - 2 rectangular shoulder missile pods with `2x3` (6) crimson warheads each + upper vertical micro-cells;
        // - 2 articulated arms equipped with twin multi-barrel Rotary Gatling Cannons on BOTH arms!
        final phaseQ = CyborgKinematicDpTable.quantizePhase(walkPhase);
        final farLegSide = c >= 0.0 ? -1.0 : 1.0;
        final nearLegSide = -farLegSide;

        for (final side in <double>[farLegSide, nearLegSide]) {
          final isLeft = side < 0.0;
          final baseBone = isLeft
              ? CyborgKinematicDpTable.bMechHipL
              : CyborgKinematicDpTable.bMechHipR;
          final hipPt = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.centurionMech,
            phaseQ,
            baseBone,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final kneePt = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.centurionMech,
            phaseQ,
            baseBone + 1,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final anklePt = CyborgKinematicDpTable.projectBone3D(
            CyborgRigId.centurionMech,
            phaseQ,
            baseBone + 2,
            cx: cx,
            cy: cy,
            r: r,
            cosYaw: c,
            sinYaw: s,
          );
          final footGx = CyborgKinematicDpTable.boneGx(
            CyborgRigId.centurionMech,
            phaseQ,
            baseBone + 3,
          );
          final footGy = CyborgKinematicDpTable.boneGy(
            CyborgRigId.centurionMech,
            phaseQ,
            baseBone + 3,
          );
          final footPt = Iso3D.project(
            cx,
            cy,
            footGx * r,
            footGy * r,
            0.0,
            c,
            s,
          );

          // 3 front mechanical claws + rear stabilizer heel pad at Z = 0
          final heelPt = Iso3D.project(
            cx,
            cy,
            (footGx - 0.16) * r,
            footGy * r,
            0.0,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, footPt, heelPt, _cyborgTitaniumMid, 2.4);
          for (final tOff in const <double>[-0.11, 0.0, 0.11]) {
            final toePt = Iso3D.project(
              cx,
              cy,
              (footGx + 0.22) * r,
              (footGy + tOff) * r,
              0.0,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, footPt, toePt, _cyborgChromeShade, 2.0);
          }

          // Reverse-knee digitigrade leg segments: Hip -> Forward Knee -> Rearward Hock/Ankle -> Foot
          Iso3D.drawLineRound(canvas, hipPt, kneePt, _cyborgChromeShade, 4.2);
          Iso3D.drawLineRound(canvas, kneePt, anklePt, _cyborgTitaniumMid, 3.6);
          Iso3D.drawLineRound(canvas, anklePt, footPt, _cyborgChromeShade, 3.4);
          Iso3D.fillCircle(canvas, kneePt, 2.3, _cyborgChrome);
          Iso3D.fillCircle(canvas, anklePt, 2.1, _cyborgTitaniumDark);
          Iso3D.strokeCircle(canvas, anklePt, 2.1, _cyborgChromeShade, 0.9);
        }

        final pelvisZ = CyborgKinematicDpTable.boneGz(
          CyborgRigId.centurionMech,
          phaseQ,
          CyborgKinematicDpTable.bMechPelvisGyro,
        );
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * (pelvisZ - 0.10),
          zTop: r * (pelvisZ + 0.08),
          halfLenX: r * 0.40,
          halfWidY: r * 0.46,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgChromeShade,
        );

        final farTurretSide = tc >= 0.0 ? -1.0 : 1.0;
        final nearTurretSide = -farTurretSide;

        void drawMechFlankWeapons(double side) {
          final isLeft = side < 0.0;
          final gatBone = isLeft
              ? CyborgKinematicDpTable.bMechGatlingArmL
              : CyborgKinematicDpTable.bMechGatlingArmR;
          final recoil = CyborgKinematicDpTable.boneGx(
                CyborgRigId.centurionMech,
                phaseQ,
                gatBone,
              ) -
              1.00;

          // Articulated upper arm -> ammo drum -> twin multi-barrel Rotary Gatling Cannons!
          final shoulderPt = Iso3D.project(
            cx,
            cy,
            r * 0.02,
            side * r * 0.76,
            r * 0.94,
            tc,
            ts,
          );
          final elbowDrum = Iso3D.project(
            cx,
            cy,
            -r * 0.10,
            side * r * 0.84,
            r * 0.76,
            tc,
            ts,
          );
          Iso3D.drawLineRound(
            canvas,
            shoulderPt,
            elbowDrum,
            _cyborgTitaniumMid,
            3.4,
          );
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: turretYaw,
            bx: r * (0.16 + recoil),
            by: side * r * 0.82,
            zBottom: r * 0.66,
            zTop: r * 0.90,
            halfLenX: r * 0.24,
            halfWidY: r * 0.16,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChromeShade,
            rimColor: _cyborgChrome,
          );

          for (final bZ in const <double>[0.84, 0.71]) {
            final bRoot = Iso3D.project(
              cx,
              cy,
              r * (0.36 + recoil),
              side * r * 0.82,
              r * bZ,
              tc,
              ts,
            );
            final bClamp = Iso3D.project(
              cx,
              cy,
              r * (0.78 + recoil),
              side * r * 0.82,
              r * (bZ - 0.02),
              tc,
              ts,
            );
            final bMuzzle = Iso3D.project(
              cx,
              cy,
              r * (1.16 + recoil),
              side * r * 0.82,
              r * (bZ - 0.04),
              tc,
              ts,
            );
            Iso3D.drawLineRound(canvas, bRoot, bMuzzle, _cyborgTitaniumDark, 3.0);
            Iso3D.drawLineRound(canvas, bRoot, bMuzzle, _cyborgChromeShade, 1.5);
            Iso3D.fillCircle(canvas, bClamp, 1.5, _cyborgChrome);
            Iso3D.fillCircle(canvas, bMuzzle, 1.6, _cyborgTitaniumDark);
            Iso3D.fillCircle(canvas, bMuzzle, 0.8, _cyborgAmber);
          }

          // Rectangular Shoulder Missile Pod with `2x3` grid of 6 red warheads!
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: turretYaw,
            bx: -r * 0.06,
            by: side * r * 0.72,
            zBottom: r * 1.06,
            zTop: r * 1.48,
            halfLenX: r * 0.42,
            halfWidY: r * 0.24,
            topTaper: 0.92,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChromeShade,
            rimColor: _cyborgChrome,
          );
          if (ts >= -0.15) {
            for (final wz in const <double>[1.15, 1.27, 1.39]) {
              for (final wy in const <double>[-0.08, 0.08]) {
                final wh = Iso3D.project(
                  cx,
                  cy,
                  r * 0.37,
                  (side * 0.72 + wy) * r,
                  r * wz,
                  tc,
                  ts,
                );
                Iso3D.fillCircle(canvas, wh, 1.25, _cyborgCrimson);
              }
            }
          }
        }

        drawMechFlankWeapons(farTurretSide);

        // 360° rotating armored mech torso + inner vertical missile cells + forward angular glass canopy!
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.04,
          zBottom: r * 0.58,
          zTop: r * 1.22,
          halfLenX: r * 0.52,
          halfWidY: r * 0.56,
          topTaper: 0.88,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgChromeShade,
          rimColor: _cyborgChrome,
        );
        // Forward-projecting angular armored dark-glass cockpit canopy (`07_mac_cyborg_mecha_centuriao_valkyr.png`)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: r * 0.44,
          zBottom: r * 0.68,
          zTop: r * 1.08,
          halfLenX: r * 0.24,
          halfWidY: r * 0.30,
          topTaper: 0.76,
          baseColor: _cyborgTitaniumMid,
          topColor: const Color(0xFF292524),
          rimColor: _cyborgChrome,
        );
        if (ts >= -0.12) {
          final noseBarL =
              Iso3D.project(cx, cy, r * 0.66, -r * 0.16, r * 0.76, tc, ts);
          final noseBarR =
              Iso3D.project(cx, cy, r * 0.66, r * 0.16, r * 0.76, tc, ts);
          Iso3D.drawLineRound(canvas, noseBarL, noseBarR, _cyborgAmber, 2.0);
        }

        drawMechFlankWeapons(nearTurretSide);

      case FactionId.astralAlien:
        // `mac_alien` — Trípode Gravitacional Arconte-Veyr (`07_mac_alien_tripode_gravitacional_arconte_veyr.png`):
        // 3 tall slender biomechanical legs (`Hip -> Femur -> Knee Shield -> Long Shin -> Cloven Tarsus`)
        // solved via `2-Bone IK` in `AstralSkeletalKinematicsDp` and strictly `O(1)` sorted by `wy`,
        // ventral biomechanical pod & 360° (`turretYaw`) wide horizontal crescent dome-head with
        // central Quasar Optic Eye & twin underslung antimatter cannons!
        const arch = AstralRigArchetype.archonTripod;
        final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(
          walkPhase * 0.5 + visualTime * 0.5,
        );
        final coreZ = AstralSkeletalKinematicsDp.jointAtPhaseQ(
              arch,
              phaseQ,
              AstralSkeletalKinematicsDp.macCorePod,
              2,
            ) *
            r;

        // Compute exact world `wy` depth of each of the 3 IK knees/legs in O(1)
        for (var leg = 0; leg < 3; leg++) {
          final kneeBone = AstralSkeletalKinematicsDp.macKnee0 + leg * 3;
          final klx =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, kneeBone, 0);
          final kly =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, kneeBone, 1);
          _depthIdx[leg] = leg;
          _depthVal[leg] = klx * s + kly * c;
        }
        _sortDepthIndicesAsc(3);

        void drawArchonTripodLeg(int legIdx) {
          final hipBone = AstralSkeletalKinematicsDp.macHip0 + legIdx * 3;
          final hip =
              _projectAstralDpJoint(cx, cy, r, 0.0, arch, phaseQ, hipBone, c, s);
          final knee = _projectAstralDpJoint(
            cx,
            cy,
            r,
            0.0,
            arch,
            phaseQ,
            hipBone + 1,
            c,
            s,
          );
          final foot = _projectAstralDpJoint(
            cx,
            cy,
            r,
            0.0,
            arch,
            phaseQ,
            hipBone + 2,
            c,
            s,
          );

          // Cloven biomechanical tarsus pad + long armored shin + femur + silver knee shield (`07_mac`)
          Iso3D.fillCircle(canvas, foot, 2.2, _veyrObsidian);
          Iso3D.drawLineRound(canvas, hip, knee, _veyrIndigo, 3.0);
          Iso3D.drawLineRound(canvas, knee, foot, _veyrChromeShade, 3.1);
          Iso3D.drawLineRound(canvas, knee, foot, _veyrIndigo, 1.3);
          Iso3D.drawLineRound(
            canvas,
            knee,
            Offset(knee.dx, knee.dy - 3.2),
            _veyrChrome,
            3.2,
          );
          Iso3D.fillCircle(canvas, knee, 1.4, _veyrWarpCyan);
        }

        // 1. Far tripod legs (`wy < 0` -> behind biomechanical ventral pod!)
        for (var n = 0; n < 3; n++) {
          if (_depthVal[n] < 0.0) drawArchonTripodLeg(_depthIdx[n]);
        }

        // 2. Ribbed dark biomechanical ventral pod / gravity-well core
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.28,
          radiusTop: r * 0.44,
          zBottom: coreZ - r * 0.28,
          zTop: coreZ + r * 0.06,
          yaw: yaw,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrChromeShade,
        );

        // 3. Near tripod legs (`wy >= 0` -> in front of ventral pod!)
        for (var n = 0; n < 3; n++) {
          if (_depthVal[n] >= 0.0) drawArchonTripodLeg(_depthIdx[n]);
        }

        // 4. Independent 360° (`turretYaw`) wide horizontal crescent dome-head, Quasar Eye & twin underslung cannons!
        final tFarSide = tc >= 0.0 ? -1.0 : 1.0;
        final tNearSide = -tFarSide;
        final headZ = coreZ + r * 0.18;

        void drawUnderslungCannon(double side) {
          final cMount = Iso3D.project(
            cx,
            cy,
            -r * 0.04,
            side * r * 0.48,
            headZ - r * 0.14,
            tc,
            ts,
          );
          final cMuzzle = Iso3D.project(
            cx,
            cy,
            r * 0.88,
            side * r * 0.42,
            headZ - r * 0.28,
            tc,
            ts,
          );
          Iso3D.drawLineRound(canvas, cMount, cMuzzle, _veyrObsidian, 3.8);
          Iso3D.drawLineRound(canvas, cMount, cMuzzle, _veyrChromeShade, 1.8);
          Iso3D.fillCircle(canvas, cMuzzle, 1.5, _veyrWarpCyan);
        }

        void drawCrescentHornWing(double side) {
          final frontRoot =
              Iso3D.project(cx, cy, r * 0.44, side * r * 0.18, headZ + r * 0.04, tc, ts);
          final midCurve = Iso3D.project(
            cx,
            cy,
            r * 0.10,
            side * r * 0.94,
            headZ + r * 0.12,
            tc,
            ts,
          );
          final hornTip = Iso3D.project(
            cx,
            cy,
            -r * 0.72,
            side * r * 0.88,
            headZ + r * 0.30,
            tc,
            ts,
          );
          final innerConcave = Iso3D.project(
            cx,
            cy,
            -r * 0.24,
            side * r * 0.36,
            headZ + r * 0.18,
            tc,
            ts,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(frontRoot.dx, frontRoot.dy)
            ..quadraticBezierTo(midCurve.dx, midCurve.dy, hornTip.dx, hornTip.dy)
            ..quadraticBezierTo(
              innerConcave.dx,
              innerConcave.dy,
              frontRoot.dx,
              frontRoot.dy,
            )
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrChrome);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrIndigo, 1.2, round: true);
          Iso3D.drawLineRound(canvas, frontRoot, midCurve, _veyrWarpCyan, 1.4);
        }

        void drawQuasarOpticEye() {
          final eyePt = Iso3D.project(cx, cy, r * 0.56, 0, headZ + r * 0.04, tc, ts);
          Iso3D.fillCircle(canvas, eyePt, r * 0.27, _veyrObsidian);
          Iso3D.strokeCircle(canvas, eyePt, r * 0.24, _veyrWarpCyan, 1.5);
          Iso3D.fillCircle(canvas, eyePt, r * 0.18, _veyrMagenta);
          Iso3D.fillCircle(canvas, eyePt, r * 0.08, Colors.white);
        }

        drawUnderslungCannon(tFarSide);
        drawCrescentHornWing(tFarSide);
        if (ts < 0.0) drawQuasarOpticEye();

        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.56,
          radiusTop: r * 0.42,
          zBottom: headZ - r * 0.08,
          zTop: headZ + r * 0.22,
          yaw: turretYaw,
          stretchX: 1.18,
          wallColor: _veyrIndigo,
          roofColor: _veyrChrome,
          rimColor: _veyrWarpCyan,
        );

        if (ts >= 0.0) drawQuasarOpticEye();
        drawCrescentHornWing(tNearSide);
        drawUnderslungCannon(tNearSide);

      case FactionId.gaiaMonster:
        // `mac_gaia` — Morteiro Vivo Carapaça-Titã (`mac_gaia_morteiro_carapaca_tita.png`):
        // 360° quadruped abyssal-chitin siege beast driven by `GaiaFeralSkeletonRig` (`carapaceMortarQuad` DP):
        // 4 stocky beige-bone legs with emerald kneepads + 3 toes, octagonal dark-green dome carapace studded with
        // bioluminescent emerald circular pustules, curved ivory tusks, incandescent orange-amber volcanic collar
        // & long ringed cylindrical bone-metallic mortar barrel (`360°` `turretYaw`) with peristaltic DP recoil!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final firstIsRear = s >= 0.0;
        final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
        final dpBase = GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.carapaceMortarQuad,
          isMoving: _activeGaiaIsMoving,
          phase: phase,
        );
        final pelvisZ =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ) *
                r;
        final sacPulse =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chChestBreath);
        final collarGlow = GaiaFeralSkeletonRig.at(
          dpBase,
          GaiaFeralSkeletonRig.chCrystalVoltaic,
        );
        final mortarRecoil = GaiaFeralSkeletonRig.at(
              dpBase,
              GaiaFeralSkeletonRig.chWeaponRecoil,
            ) *
            r;

        void drawTitanMortarLegs(double side) {
          for (final isFront in <bool>[!firstIsRear, firstIsRear]) {
            final int strideCh;
            final int liftCh;
            final int kneeCh;
            if (side < 0.0) {
              strideCh = isFront
                  ? GaiaFeralSkeletonRig.chQuadFLStrideX
                  : GaiaFeralSkeletonRig.chQuadRLStrideX;
              liftCh = isFront
                  ? GaiaFeralSkeletonRig.chQuadFLLiftZ
                  : GaiaFeralSkeletonRig.chQuadRLLiftZ;
              kneeCh = isFront
                  ? GaiaFeralSkeletonRig.chQuadFLKneeZ
                  : GaiaFeralSkeletonRig.chQuadRLKneeZ;
            } else {
              strideCh = isFront
                  ? GaiaFeralSkeletonRig.chQuadFRStrideX
                  : GaiaFeralSkeletonRig.chQuadRRStrideX;
              liftCh = isFront
                  ? GaiaFeralSkeletonRig.chQuadFRLiftZ
                  : GaiaFeralSkeletonRig.chQuadRRLiftZ;
              kneeCh = isFront
                  ? GaiaFeralSkeletonRig.chQuadFRKneeZ
                  : GaiaFeralSkeletonRig.chQuadRRKneeZ;
            }
            final lx = isFront ? r * 0.56 : -r * 0.56;
            final stride = GaiaFeralSkeletonRig.at(dpBase, strideCh) * r;
            final lift = GaiaFeralSkeletonRig.at(dpBase, liftCh) * r;
            final knee = GaiaFeralSkeletonRig.at(dpBase, kneeCh) * r;

            final hipPt = Iso3D.project(
              cx,
              cy,
              lx,
              side * r * 0.56,
              r * 0.36 + pelvisZ,
              c,
              s,
            );
            final kneePt = Iso3D.project(
              cx,
              cy,
              lx + stride * 0.55,
              side * r * 0.84,
              r * 0.30 + pelvisZ + knee * 0.65,
              c,
              s,
            );
            final footLx = lx + stride;
            final footLy = side * r * 0.96;
            final footPt = Iso3D.project(cx, cy, footLx, footLy, lift, c, s);

            // 3 blunt beige-ivory toes + beige-bone thigh + armored emerald shin/kneepad!
            for (final tOff in const <double>[-0.08, 0.0, 0.08]) {
              final toe = Iso3D.project(
                cx,
                cy,
                footLx + r * 0.13,
                footLy + tOff * r,
                lift,
                c,
                s,
              );
              Iso3D.drawLineRound(canvas, footPt, toe, _gaiaIvory, 1.5);
            }
            Iso3D.drawLineRound(canvas, hipPt, kneePt, _gaiaBoneTan, 3.8);
            Iso3D.drawLineRound(canvas, kneePt, footPt, _gaiaCarapaceMid, 3.8);
            Iso3D.fillCircle(canvas, kneePt, 2.2, _gaiaEmerald);
          }
        }

        void drawFlankSacs(double side) {
          final sacOrder = s >= 0.0
              ? const <double>[-0.44, 0.0, 0.40]
              : const <double>[0.40, 0.0, -0.44];
          for (var idx = 0; idx < sacOrder.length; idx++) {
            final lxOff = sacOrder[idx];
            final sacPt = Iso3D.project(
              cx,
              cy,
              lxOff * r,
              side * r * 0.72,
              r * 0.50 + pelvisZ,
              c,
              s,
            );
            Iso3D.drawDome3D(
              canvas,
              cx: sacPt.dx,
              cy: sacPt.dy,
              zBase: 0,
              radius: r * ((idx == 1 ? 0.22 : 0.17) + sacPulse * 0.35),
              fullSphere: true,
              domeColor: _gaiaEmerald,
              collarColor: _gaiaLime,
            );
          }
        }

        void drawFrontHeadAndTusks() {
          final headPt =
              Iso3D.project(cx, cy, r * 0.84, 0, r * 0.36 + pelvisZ, c, s);
          for (final side in <double>[farSide, nearSide]) {
            final t0 = Iso3D.project(
              cx,
              cy,
              r * 0.88,
              side * r * 0.34,
              r * 0.32 + pelvisZ,
              c,
              s,
            );
            final t1 = Iso3D.project(
              cx,
              cy,
              r * 1.18,
              side * r * 0.42,
              r * 0.46 + pelvisZ,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, t0, t1, _gaiaIvory, 2.3);
          }
          Iso3D.drawDome3D(
            canvas,
            cx: headPt.dx,
            cy: headPt.dy,
            zBase: 0,
            radius: r * 0.28,
            fullSphere: true,
            domeColor: _gaiaCarapaceMid,
            collarColor: _gaiaCarapaceDark,
          );
          if (s >= -0.25) {
            final eyePt = Iso3D.project(
              cx,
              cy,
              r * 0.98,
              nearSide * r * 0.20,
              r * 0.42 + pelvisZ,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, eyePt, 1.3, _gaiaAmber);
          }
        }

        drawTitanMortarLegs(farSide);
        drawFlankSacs(farSide);
        if (s < 0.0) drawFrontHeadAndTusks();

        // Heavy octagonal abyssal-green dome carapace (`mac_gaia_morteiro_carapaca_tita.png`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.98,
          radiusTop: r * 0.70,
          zBottom: r * 0.24 + pelvisZ,
          zTop: r * 0.86 + pelvisZ,
          yaw: yaw,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaEmerald,
        );

        if (s >= 0.0) drawFrontHeadAndTusks();
        drawFlankSacs(nearSide);
        drawTitanMortarLegs(nearSide);

        // Independent 360° high-elevation dorsal volcanic collar + ringed cylindrical mortar (`turretYaw`: `tc`, `ts`)
        final tFarSide = tc >= 0.0 ? -1.0 : 1.0;
        final tNearSide = -tFarSide;
        final breech = Iso3D.project(
          cx,
          cy,
          -r * 0.06 - mortarRecoil * 0.45,
          0,
          r * 1.00 + pelvisZ - mortarRecoil * 0.55,
          tc,
          ts,
        );
        final ringA = Offset.lerp(
          breech,
          Iso3D.project(
            cx,
            cy,
            r * 0.46 - mortarRecoil * 0.45,
            0,
            r * 1.74 + pelvisZ - mortarRecoil * 0.55,
            tc,
            ts,
          ),
          0.42,
        )!;
        final ringB = Offset.lerp(
          breech,
          Iso3D.project(
            cx,
            cy,
            r * 0.46 - mortarRecoil * 0.45,
            0,
            r * 1.74 + pelvisZ - mortarRecoil * 0.55,
            tc,
            ts,
          ),
          0.74,
        )!;
        final muzzle = Iso3D.project(
          cx,
          cy,
          r * 0.46 - mortarRecoil * 0.45,
          0,
          r * 1.74 + pelvisZ - mortarRecoil * 0.55,
          tc,
          ts,
        );

        void drawVolcanicCollar() {
          Iso3D.drawPrism3D(
            canvas,
            cx: cx,
            cy: cy,
            sides: 8,
            radiusBottom: r * 0.54,
            radiusTop: r * 0.44,
            zBottom: r * 0.86 + pelvisZ,
            zTop: r * 1.08 + pelvisZ,
            yaw: turretYaw,
            wallColor: _gaiaCarapaceMid,
            roofColor: Iso3D.tint(_gaiaMagma, _gaiaAmber, collarGlow * 0.65),
            rimColor: _gaiaBoneTan,
          );
          final lavaVent = Iso3D.project(
            cx,
            cy,
            -r * 0.16,
            0,
            r * 1.10 + pelvisZ,
            tc,
            ts,
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: lavaVent,
              width: r * 0.34,
              height: r * 0.22,
            ),
            _gaiaAmber,
          );
        }

        void drawStabilizerRib(double side) {
          final rBase = Iso3D.project(
            cx,
            cy,
            r * 0.06,
            side * r * 0.36,
            r * 0.96 + pelvisZ,
            tc,
            ts,
          );
          final rBrace = Iso3D.project(
            cx,
            cy,
            r * 0.26,
            side * r * 0.16,
            r * 1.40 + pelvisZ,
            tc,
            ts,
          );
          Iso3D.drawLineRound(canvas, rBase, rBrace, _gaiaBoneTan, 2.0);
        }

        void drawMortarBarrelAndMouth() {
          // Ringed cylindrical bone-metallic mortar tube with glowing lime bio-conduit groove
          Iso3D.drawLineRound(
            canvas,
            breech,
            muzzle,
            Iso3D.shade(_gaiaBoneTan, 0.74),
            6.8,
          );
          Iso3D.drawLineRound(canvas, breech, muzzle, _gaiaBoneTan, 4.4);
          Iso3D.drawLineRound(canvas, breech, ringB, _gaiaLime, 1.4);
          Iso3D.fillCircle(canvas, ringA, 3.3, _gaiaBoneTan);
          Iso3D.fillCircle(canvas, ringB, 3.0, _gaiaIvory);
          final mouthW = r * 0.42;
          final mouthH = mouthW * (0.48 + 0.26 * ts).clamp(0.24, 0.78);
          final mouthRect = Rect.fromCenter(
            center: muzzle,
            width: mouthW,
            height: mouthH,
          );
          Iso3D.fillOval(canvas, mouthRect, _gaiaCarapaceDark);
          Iso3D.strokeOval(canvas, mouthRect, _gaiaIvory, 1.6);
        }

        if (ts < 0.0) {
          drawStabilizerRib(tFarSide);
          drawMortarBarrelAndMouth();
          drawVolcanicCollar();
          drawStabilizerRib(tNearSide);
        } else {
          drawVolcanicCollar();
          drawStabilizerRib(tFarSide);
          drawMortarBarrelAndMouth();
          drawStabilizerRib(tNearSide);
        }

      case FactionId.axiomMachine:
        // `mac_axiom` — Aniquilador Hexa-Goliath (`07_mac_axiom_aniquilador_hexa_goliath.png`):
        // Hexapod pelvic chassis with front cyan headlamps + 6 colossal hydraulic legs with broad
        // rectangular silver-armored shins and wide footpads driven by `3+3` alternating tripod DP gait,
        // topped by an independent 360° (`turretYaw`) heavy twin-Railgun turret with circular side
        // trunnion rings, copper-cyan base coils, electromagnetic barrel slits & rear capacitor blocks!
        final pose = AxiomSkeletalRig.solvePoseDP(
          archetype: AxiomRigArchetype.hexaGoliath,
          visualTime: visualTime,
          walkPhase: walkPhase,
          isMoving: _activeAxiomIsMoving,
          relativeTurretYaw: turretYaw - yaw,
        );
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        // Row 0 = Front (+X), Row 1 = Mid (0), Row 2 = Rear (-X) -> draw Rear-to-Front when `s >= 0`
        final rowOrder =
            s >= 0.0 ? const <int>[2, 1, 0] : const <int>[0, 1, 2];

        void drawHexaGoliathLegs(double side) {
          final baseLeg = side < 0.0 ? 0 : 3;
          for (final row in rowOrder) {
            final leg6 = baseLeg + row;
            final bHip = AxiomSkeletalRig.goliathLegHip(leg6);
            final bKn = AxiomSkeletalRig.goliathLegKnee(leg6);
            final bFt = AxiomSkeletalRig.goliathLegFoot(leg6);

            final hipPt = Iso3D.project(
              cx,
              cy,
              pose.worldX[bHip] * r,
              pose.worldY[bHip] * r,
              pose.worldZ[bHip] * r,
              c,
              s,
            );
            final knPt = Iso3D.project(
              cx,
              cy,
              pose.worldX[bKn] * r,
              pose.worldY[bKn] * r,
              pose.worldZ[bKn] * r,
              c,
              s,
            );
            final ftPt = Iso3D.project(
              cx,
              cy,
              pose.worldX[bFt] * r,
              pose.worldY[bFt] * r,
              pose.worldZ[bFt] * r,
              c,
              s,
            );

            // Wide hydraulic footpad + dark femur + rectangular silver-chrome armored shin plate
            Iso3D.drawLineRound(
              canvas,
              Offset(ftPt.dx - 2.6, ftPt.dy + 0.6),
              Offset(ftPt.dx + 2.6, ftPt.dy + 0.6),
              _axiomAbyss,
              3.4,
            );
            Iso3D.drawLineRound(canvas, hipPt, knPt, _axiomAbyss, 4.4);
            Iso3D.drawLineRound(canvas, hipPt, knPt, _axiomSlate, 2.5);
            Iso3D.fillCircle(canvas, knPt, 2.4, _axiomAbyss);
            Iso3D.fillCircle(canvas, knPt, 1.1, _axiomChrome);
            Iso3D.drawLineSquare(canvas, knPt, ftPt, _axiomAbyss, 5.4);
            Iso3D.drawLineSquare(canvas, knPt, ftPt, _axiomChrome, 3.4);
            Iso3D.drawLineSquare(
              canvas,
              Offset(knPt.dx - 0.6, knPt.dy),
              Offset(ftPt.dx - 0.6, ftPt.dy),
              _axiomMirror,
              1.4,
            );
          }
        }

        void drawTwinGaussRailgunBarrels(Offset turScreen) {
          final tFarBarrel = tc >= 0.0 ? -0.26 : 0.26;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? tFarBarrel : -tFarBarrel;
            final bRear = Iso3D.project(
              turScreen.dx,
              turScreen.dy,
              -r * 0.68,
              side * r,
              r * 0.96,
              tc,
              ts,
            );
            final bCollar = Iso3D.project(
              turScreen.dx,
              turScreen.dy,
              r * 0.56,
              side * r,
              r * 0.96,
              tc,
              ts,
            );
            final bMuzzle = Iso3D.project(
              turScreen.dx,
              turScreen.dy,
              r * 1.66,
              side * r,
              r * 0.94,
              tc,
              ts,
            );

            // Rear cyan-grid capacitor block + copper-cyan inductor collar + heavy rectangular railgun barrel
            Iso3D.drawLineSquare(canvas, bRear, bCollar, _axiomAbyss, 4.8);
            Iso3D.drawLineSquare(canvas, bRear, bCollar, _axiomQuantumCyan, 2.2);
            Iso3D.drawLineSquare(canvas, bCollar, bMuzzle, _axiomAbyss, 5.0);
            Iso3D.drawLineSquare(canvas, bCollar, bMuzzle, _axiomMirror, 2.7);
            // Copper-gold & cyan electromagnetic induction sleeve (`07_mac_axiom...`)
            final coilA = Offset(
              bCollar.dx * 0.80 + bMuzzle.dx * 0.20,
              bCollar.dy * 0.80 + bMuzzle.dy * 0.20,
            );
            Iso3D.drawLineRound(
              canvas,
              bCollar,
              coilA,
              const Color(0xFFD97706),
              3.4,
            );
            // Continuous glowing cyan accelerator slit along barrel
            final slit0 = Offset(
              bCollar.dx * 0.52 + bMuzzle.dx * 0.48,
              bCollar.dy * 0.52 + bMuzzle.dy * 0.48,
            );
            Iso3D.drawLineRound(canvas, slit0, bMuzzle, _axiomQuantumCyan, 1.3);
            Iso3D.fillCircle(canvas, bMuzzle, 1.8, _axiomGlow);
          }
        }

        void drawIndependentGaussTurret(double pelvicZ) {
          final turScreen = Iso3D.project(cx, cy, r * 0.04, 0, 0, c, s);
          if (ts < 0.0) drawTwinGaussRailgunBarrels(turScreen);

          // Stepped circular turret ring + central armored gunhouse with side cyan trunnion hub
          Iso3D.drawPrism3D(
            canvas,
            cx: turScreen.dx,
            cy: turScreen.dy,
            sides: 12,
            radiusBottom: r * 0.62,
            radiusTop: r * 0.54,
            zBottom: pelvicZ + r * 0.16,
            zTop: pelvicZ + r * 0.30,
            yaw: turretYaw,
            wallColor: _axiomSlate,
            roofColor: _axiomChrome,
            rimColor: _axiomQuantumCyan,
          );
          Iso3D.drawBox3D(
            canvas,
            cx: turScreen.dx,
            cy: turScreen.dy,
            yaw: turretYaw,
            bx: -r * 0.06,
            zBottom: pelvicZ + r * 0.28,
            zTop: pelvicZ + r * 0.68,
            halfLenX: r * 0.44,
            halfWidY: r * 0.34,
            topTaper: 0.82,
            baseColor: _axiomSlate,
            topColor: _axiomMirror,
            rimColor: _axiomChrome,
          );
          final tNear = tc >= 0.0 ? 1.0 : -1.0;
          final hubPt = Iso3D.project(
            turScreen.dx,
            turScreen.dy,
            0,
            tNear * r * 0.38,
            pelvicZ + r * 0.48,
            tc,
            ts,
          );
          Iso3D.fillCircle(canvas, hubPt, r * 0.18, _axiomChrome);
          Iso3D.strokeCircle(canvas, hubPt, r * 0.13, _axiomQuantumCyan, 1.5);

          if (ts >= 0.0) drawTwinGaussRailgunBarrels(turScreen);
        }

        // 1. Far-side 3 hydraulic legs
        drawHexaGoliathLegs(farSide);

        // 2. Armored chrome-silver hexapod pelvic hull + twin rectangular cyan front headlamps
        final pelvicZ = pose.worldZ[AxiomSkeletalRig.bGoliathPelvicRing] * r;
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.78,
          radiusTop: r * 0.72,
          zBottom: pelvicZ - r * 0.18,
          zTop: pelvicZ + r * 0.18,
          yaw: yaw + math.pi / 8,
          stretchX: 1.18,
          wallColor: _axiomSlate,
          roofColor: _axiomChrome,
          rimColor: _axiomMirror,
        );
        if (s >= -0.20) {
          for (final side in const <double>[-0.36, 0.36]) {
            final lamp = Iso3D.project(
              cx,
              cy,
              r * 0.82,
              side * r,
              pelvicZ + r * 0.04,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, lamp, 2.1, _axiomQuantumCyan);
            Iso3D.fillCircle(canvas, lamp, 0.9, Colors.white);
          }
        }

        // 3. Independent 360° Twin-Railgun Turret (`turretYaw`)
        drawIndependentGaussTurret(pelvicZ);

        // 4. Near-side 3 hydraulic legs
        drawHexaGoliathLegs(nearSide);

      case FactionId.solarHuman:
        // `mac_solar` — Colosso Prisma-Titã MK-IX (`07_mac_solar_colosso_prisma_tita_mk_ix.png`):
        // Super-heavy double-tracked siege tank in pearl-platinum & gold driven by `SolarSkeletalRig.prismTitan` (`O(1)` DP):
        // - Armored caterpillar tracks with 5 visible roadwheel bogie rollers + front cyan fender headlights;
        // - Heavy angular turret (`turretYaw` 360°) housing in the CENTER a HUGE Translucent Cyan Crystal
        //   Refractor Cylinder/Barrel (in platinum/gold cage, with DP damped recoil!) flanked by twin siege cannons!
        final tRig = SolarSkeletalRig.prismTitan;
        tRig.solveTankPose(
          cx: cx,
          cy: cy,
          r: r,
          cosYaw: c,
          sinYaw: s,
          walkPhase: walkPhase,
          recoilProgress: recoilProgress,
        );
        // PASS 1: Far-side 3D extruded armored caterpillar track (occluded behind main hull!)
        VehicleWheelSystem3D.renderTrackedSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          halfLength: r * 1.14,
          trackCenterY: r * 0.78,
          trackHeight: r * 0.36,
          trackWidth: r * 0.36,
          roadWheelCount: 5,
          primary: primary,
          accent: accent,
          casingColor: const Color(0xFF1E2633),
          trimColor: _solarPlatinumShade,
        );
        final farSkirtSide = c >= 0.0 ? -0.82 : 0.82;
        final nearSkirtSide = -farSkirtSide;
        final zHull = tRig.worldLz(PrismTitanTankRig.bTrackedHull);

        void drawSideSkirtAndHeadlight(double side) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: 0,
            by: side * r,
            zBottom: zHull + r * 0.04,
            zTop: zHull + r * 0.26,
            halfLenX: r * 1.08,
            halfWidY: r * 0.16,
            topTaper: 0.88,
            baseColor: _solarPlatinumShade,
            topColor: _solarPearl,
            rimColor: _solarGold,
          );
          if (s >= -0.20) {
            final hlPt = Iso3D.project(
              cx,
              cy,
              r * 1.08,
              side * r,
              zHull + r * 0.12,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, hlPt, 1.8, _solarCyan);
            Iso3D.fillCircle(canvas, hlPt, 0.9, Colors.white);
          }
        }

        // PASS 2: Far skirt -> main sloped pearl-platinum hull -> near caterpillar track (PASS 3) & skirt!
        drawSideSkirtAndHeadlight(farSkirtSide);

        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: zHull,
          zTop: zHull + r * 0.44,
          halfLenX: r * 1.04,
          halfWidY: r * 0.68,
          topTaper: 0.88,
          baseColor: _solarPlatinum,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );

        // PASS 3: Near-side 3D extruded caterpillar track with 5 perspective elliptical roadwheels!
        VehicleWheelSystem3D.renderTrackedSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          halfLength: r * 1.14,
          trackCenterY: r * 0.78,
          trackHeight: r * 0.36,
          trackWidth: r * 0.36,
          roadWheelCount: 5,
          primary: primary,
          accent: accent,
          casingColor: const Color(0xFF1E2633),
          trimColor: _solarGold,
        );
        drawSideSkirtAndHeadlight(nearSkirtSide);

        void drawCentralCrystalBarrelAndTwinCannons() {
          final cryRec = tRig.lastCrystalRecoil;
          final sgeRec = tRig.lastSiegeRecoil;
          final farSideT = tc >= 0.0 ? -1.0 : 1.0;

          void drawCheekSiegeCannon(double side) {
            final yOff = side * 0.44 * r;
            final b0 = Iso3D.project(
              cx,
              cy,
              r * (0.28 - sgeRec),
              yOff,
              zHull + r * 0.64,
              tc,
              ts,
            );
            final bMid = Iso3D.project(
              cx,
              cy,
              r * (0.94 - sgeRec),
              yOff,
              zHull + r * 0.62,
              tc,
              ts,
            );
            final bMuzzle = Iso3D.project(
              cx,
              cy,
              r * (1.44 - sgeRec),
              yOff,
              zHull + r * 0.60,
              tc,
              ts,
            );
            Iso3D.drawLineRound(canvas, b0, bMid, _solarUndersuit, 3.8);
            Iso3D.drawLineRound(canvas, bMid, bMuzzle, _solarPlatinumShade, 2.6);
            Iso3D.fillCircle(canvas, bMid, 2.0, _solarGold);
            Iso3D.fillCircle(canvas, bMuzzle, 1.5, _solarUndersuit);
            if (sgeRec > 0.04) {
              Iso3D.fillCircle(canvas, bMuzzle, 2.6, _solarCore);
            }
          }

          // Far-cheek siege cannon -> Central Translucent Cyan Crystal Refractor Barrel -> Near-cheek siege cannon!
          drawCheekSiegeCannon(farSideT);

          final cBreech = Iso3D.project(
            cx,
            cy,
            r * (0.34 - cryRec),
            0.0,
            zHull + r * 0.66,
            tc,
            ts,
          );
          final cCollar = Iso3D.project(
            cx,
            cy,
            r * (0.58 - cryRec),
            0.0,
            zHull + r * 0.65,
            tc,
            ts,
          );
          final cMuzzle = Iso3D.project(
            cx,
            cy,
            r * (1.58 - cryRec),
            0.0,
            zHull + r * 0.62,
            tc,
            ts,
          );
          // Armored platinum/gold barrel cradle + huge translucent cyan crystal cylinder (`07`)
          Iso3D.drawLineRound(canvas, cBreech, cMuzzle, _solarGold, 7.6);
          Iso3D.drawLineRound(
            canvas,
            cCollar,
            cMuzzle,
            Iso3D.withAlpha(_solarCyan, 0.88),
            6.2,
          );
          // Internal crystalline refraction facets & specular highlight
          Iso3D.drawLineRound(
            canvas,
            cCollar,
            cMuzzle,
            Iso3D.withAlpha(Colors.white, 0.84),
            2.1,
          );
          Iso3D.fillCircle(canvas, cCollar, 3.4, _solarPlatinum);
          Iso3D.fillCircle(canvas, cMuzzle, 3.5, _solarPlatinum);
          Iso3D.fillCircle(canvas, cMuzzle, 2.4, _solarCyan);
          Iso3D.fillCircle(
            canvas,
            cMuzzle,
            cryRec > 0.04 ? 2.2 : 1.2,
            Colors.white,
          );

          drawCheekSiegeCannon(-farSideT);
        }

        // 4. Heavy angular 360° turret (`ts < 0` => barrels behind turret body; `ts >= 0` => barrels in front!)
        if (ts < 0.0) drawCentralCrystalBarrelAndTwinCannons();
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.16,
          by: 0,
          zBottom: zHull + r * 0.44,
          zTop: zHull + r * 0.88,
          halfLenX: r * 0.62,
          halfWidY: r * 0.56,
          topTaper: 0.82,
          baseColor: _solarPlatinum,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );
        if (ts >= 0.0) drawCentralCrystalBarrelAndTwinCannons();

      case FactionId.phageVirus:
        // `mac_virus` — Devastador Químico Cápside-Pesada (`07_mac_virus_devastador_quimico_capside_pesada.png`):
        // Heavy siege tank on wide armored caterpillar tracks with 4 visible roadwheels, dark gunmetal-titanium
        // sloped glacis & side skirts trimmed in neon-magenta, 2 tall vertical translucent rear plasma vats
        // capped by gunmetal domes & filled with bubbling cyan-emerald + neon-magenta plasma (`far -> near`),
        // and 360° `turretYaw` twin-cheek armored turret firing 2 long parallel recoiling chemical cannons!
        final susp = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.trackSuspension,
              walkPhase,
            ) *
            r *
            0.025;
        final farTrackSign = c >= 0.0 ? -1.0 : 1.0;
        final nearTrackSign = -farTrackSign;

        void drawCaterpillarTrackAndSkirt(double sideSign, bool isNear) {
          // 3D extruded caterpillar track with perspective-foreshortened elliptical roadwheels (ZERO flat circles!)
          VehicleWheelSystem3D.renderTrackedSide3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            wheelPhase: wheelPhase,
            farSide: !isNear,
            halfLength: r * 1.14,
            trackCenterY: r * 0.76,
            trackHeight: r * 0.36,
            trackWidth: r * 0.40,
            roadWheelCount: 4,
            primary: _phageMagenta,
            accent: _phageTurquoise,
            casingColor: const Color(0xFF181A20),
            trimColor: _phageGunmetalLit,
          );
          // Beveled side armor skirt over upper track run with neon-magenta trim!
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: -r * 0.10,
            by: sideSign * r * 0.80,
            zBottom: r * 0.24 + susp,
            zTop: r * 0.48 + susp,
            halfLenX: r * 0.68,
            halfWidY: r * 0.16,
            topTaper: 0.86,
            baseColor: _phageGunmetalDark,
            topColor: _phageGunmetalMid,
            rimColor: _phageMagenta,
          );
          final trimPt = Iso3D.project(
            cx,
            cy,
            r * 0.32,
            sideSign * r * 0.84,
            r * 0.49 + susp,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, trimPt, 1.5, _phageNeonPink);
        }

        drawCaterpillarTrackAndSkirt(farTrackSign, false);

        // Main sloped gunmetal-titanium hull + front glacis magenta vents
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.18 + susp,
          zTop: r * 0.60 + susp,
          halfLenX: r * 1.04,
          halfWidY: r * 0.62,
          topTaper: 0.84,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalMid,
          rimColor: _phageGunmetalLit,
        );
        if (s >= -0.15) {
          for (final gSide in const <double>[-0.30, 0.30]) {
            final gPt = Iso3D.project(
              cx,
              cy,
              r * 0.92,
              gSide * r,
              r * 0.38 + susp,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, gPt, 1.3, _phageMagenta);
          }
        }

        drawCaterpillarTrackAndSkirt(nearTrackSign, true);

        void drawTwinTranslucentPlasmaVats() {
          final farVat = c >= 0.0 ? -0.38 : 0.38;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farVat : -farVat;
            final vatBase = Iso3D.project(
              cx,
              cy,
              -r * 0.58,
              side * r,
              r * 0.58 + susp,
              c,
              s,
            );
            // Glowing translucent cyan-emerald & neon-magenta plasma chamber (`07_mac_virus.png`)
            Iso3D.drawCoolingTowerOrCylinder3D(
              canvas,
              cx: vatBase.dx,
              cy: vatBase.dy,
              radiusBottom: r * 0.25,
              radiusTop: r * 0.25,
              zBottom: 0,
              zTop: r * 0.52,
              waistScale: 1.0,
              bodyColor: _phageTurquoise,
              bandColor: _phageNeonPink,
              innerCoreColor: _phageMagenta,
            );
            // Magenta plasma swirl & rising convection bubble (`vatBubbleRise` LUT)
            final bRise = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.vatBubbleRise,
              visualTime * 2.0 + pass * 1.8,
            );
            final swirlPt = Offset(
              vatBase.dx - r * 0.06,
              vatBase.dy - r * (0.14 + bRise * 0.26) * Iso3D.zScale,
            );
            Iso3D.fillCircle(
              canvas,
              swirlPt,
              r * 0.13,
              Iso3D.withAlpha(_phageNeonPink, 0.85),
            );
            Iso3D.fillCircle(
              canvas,
              Offset(vatBase.dx + r * 0.07, swirlPt.dy - 1.5),
              1.3,
              _phageCyanCore,
            );
            // Heavy dark gunmetal cylindrical vat cap + pressure gauge
            Iso3D.drawCoolingTowerOrCylinder3D(
              canvas,
              cx: vatBase.dx,
              cy: vatBase.dy,
              radiusBottom: r * 0.26,
              radiusTop: r * 0.24,
              zBottom: r * 0.50,
              zTop: r * 0.68,
              bodyColor: _phageGunmetalMid,
              bandColor: _phageTurquoise,
              innerCoreColor: _phageGunmetalDark,
            );
          }
        }

        void drawTwinCheekChemicalTurret() {
          final farCheek = tc >= 0.0 ? -1.0 : 1.0;
          final nearCheek = -farCheek;

          void drawCheekPodAndCannon(double sideSign) {
            final rec = PhageOmegaSkeletonRig.sampleLut(
                  PhageOmegaSkeletonRig.recoilKick,
                  visualTime * 2.0 + (sideSign < 0 ? 0.0 : math.pi),
                ) *
                r *
                0.14;
            // Lateral armored weapon pod cheek (`07_mac_virus.png`)
            final podPt = Iso3D.project(
              cx,
              cy,
              r * 0.10,
              sideSign * r * 0.44,
              r * 0.64 + susp,
              tc,
              ts,
            );
            Iso3D.drawBox3D(
              canvas,
              cx: podPt.dx,
              cy: podPt.dy,
              yaw: turretYaw,
              zBottom: 0,
              zTop: r * 0.28,
              halfLenX: r * 0.34,
              halfWidY: r * 0.14,
              topTaper: 0.86,
              baseColor: _phageGunmetalDark,
              topColor: _phageGunmetalLit,
              rimColor: _phageTurquoise,
            );

            // Long parallel chemical cannon with glowing magenta mid-sleeve & vented cyan muzzle!
            final bRoot = Iso3D.project(
              cx,
              cy,
              r * 0.36 - rec * 0.4,
              sideSign * r * 0.44,
              r * 0.78 + susp,
              tc,
              ts,
            );
            final bMid = Iso3D.project(
              cx,
              cy,
              r * 0.92 - rec * 0.7,
              sideSign * r * 0.44,
              r * 0.76 + susp,
              tc,
              ts,
            );
            final bTip = Iso3D.project(
              cx,
              cy,
              r * 1.56 - rec,
              sideSign * r * 0.44,
              r * 0.74 + susp,
              tc,
              ts,
            );
            Iso3D.drawLineRound(canvas, bRoot, bMid, _phageGunmetalDark, 4.0);
            Iso3D.drawLineRound(canvas, bRoot, bMid, _phageMagenta, 2.0);
            Iso3D.drawLineRound(canvas, bMid, bTip, _phageGunmetalMid, 3.2);
            Iso3D.drawLineRound(canvas, bMid, bTip, _phageTurquoise, 1.3);
            Iso3D.fillCircle(canvas, bTip, 2.4, _phageGunmetalDark);
            Iso3D.fillCircle(canvas, bTip, 1.5, _phageTurquoise);
            Iso3D.fillCircle(canvas, bTip, 0.75, _phageCyanCore);
          }

          drawCheekPodAndCannon(farCheek);

          // Central sloped gunmetal turret dome + front magenta optic viewport
          final turCenter = Iso3D.project(
            cx,
            cy,
            r * 0.12,
            0,
            r * 0.60 + susp,
            tc,
            ts,
          );
          Iso3D.drawPrism3D(
            canvas,
            cx: turCenter.dx,
            cy: turCenter.dy,
            sides: 6,
            radiusBottom: r * 0.44,
            radiusTop: r * 0.32,
            zBottom: 0,
            zTop: r * 0.36,
            yaw: turretYaw,
            stretchX: 1.18,
            wallColor: _phageGunmetalMid,
            roofColor: _phageGunmetalLit,
            rimColor: _phageGunmetalLit,
          );
          if (ts >= -0.20) {
            final opticPt = Iso3D.project(
              cx,
              cy,
              r * 0.50,
              0,
              r * 0.78 + susp,
              tc,
              ts,
            );
            Iso3D.fillCircle(canvas, opticPt, 1.8, _phageMagenta);
            Iso3D.fillCircle(canvas, opticPt, 0.9, _phageRoseCore);
          }

          drawCheekPodAndCannon(nearCheek);
        }

        if (s >= -0.15) {
          drawTwinTranslucentPlasmaVats();
          drawTwinCheekChemicalTurret();
        } else {
          drawTwinCheekChemicalTurret();
          drawTwinTranslucentPlasmaVats();
        }

      case FactionId.neutral:
        VehicleWheelSystem3D.renderTrackedSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: true,
          halfLength: r * 1.08,
          trackCenterY: r * 0.72,
          trackHeight: r * 0.32,
          trackWidth: r * 0.34,
          roadWheelCount: 4,
          primary: primary,
          accent: accent,
        );
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.20,
          zTop: r * 0.66,
          halfLenX: r * 1.02,
          halfWidY: r * 0.66,
          baseColor: const Color(0xFF334155),
          rimColor: primary,
        );
        VehicleWheelSystem3D.renderTrackedSide3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          wheelPhase: wheelPhase,
          farSide: false,
          halfLength: r * 1.08,
          trackCenterY: r * 0.72,
          trackHeight: r * 0.32,
          trackWidth: r * 0.34,
          roadWheelCount: 4,
          primary: primary,
          accent: accent,
        );
    }
  }

  /// 6 Air Supremacy 3D Ships, Delta Fighters, Manta Bombers, Star Cruisers,
  /// Twin-Rotor Gunships, Wyverns & Viral Aerosol Carriers (`ol4.jpg`, `outlive-25-4`, `outlive-02.webp`).
  static void _renderAircraft3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    bool drawGroundShadow = true,
  }) {
    final alt = Iso3D.airUnitBaseAltitude + math.sin(visualTime) * 2.4;
    if (drawGroundShadow) {
      // Crisp dark displaced ground shadow (`ol4.jpg` & `outlive-25-4` signature!)
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * 2.1,
        depth: r * 1.7,
        altitudeZ: alt,
        alpha: 0.48,
      );
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);

    switch (faction) {
      case FactionId.chromeCyborg:
        // `air_cyborg` — Gunship Rotor-Duplo Valquíria-H (`08_air_cyborg_gunship_valquiria_h.png`):
        // Driven by `CyborgKinematicDpTable` (`O(1)`): stepped tandem dark-glass dual cockpit,
        // chin autocannon + red optic, landing skids, stub wings with turbine pod + 2 red/orange-tipped
        // missiles per wing, long tail boom with horizontal stabilizer + twin H-tail fins, and
        // 2 coaxial counter-rotating 4-blade rotors with bright Solar-Orange (`#FB923C`) blade tips!
        final phaseQ = CyborgKinematicDpTable.quantizePhase(visualTime);
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawHTailEmpennage() {
          final boomStart =
              Iso3D.project(cx, cy, -r * 0.66, 0, alt + r * 0.34, c, s);
          final boomEnd =
              Iso3D.project(cx, cy, -r * 1.38, 0, alt + r * 0.42, c, s);
          Iso3D.drawLineRound(
            canvas,
            boomStart,
            boomEnd,
            _cyborgTitaniumDark,
            4.8,
          );
          Iso3D.drawLineRound(
            canvas,
            boomStart,
            boomEnd,
            _cyborgChromeShade,
            2.4,
          );

          // Horizontal stabilizer bar + Twin Vertical Fins in H-Tail configuration!
          final hStabL =
              Iso3D.project(cx, cy, -r * 1.32, -r * 0.42, alt + r * 0.42, c, s);
          final hStabR =
              Iso3D.project(cx, cy, -r * 1.32, r * 0.42, alt + r * 0.42, c, s);
          Iso3D.drawLineRound(canvas, hStabL, hStabR, _cyborgChromeShade, 2.2);

          for (final side in <double>[farSide, nearSide]) {
            final finBot = Iso3D.project(
              cx,
              cy,
              -r * 1.34,
              side * r * 0.40,
              alt + r * 0.24,
              c,
              s,
            );
            final finTop = Iso3D.project(
              cx,
              cy,
              -r * 1.42,
              side * r * 0.42,
              alt + r * 0.72,
              c,
              s,
            );
            final finLead = Iso3D.project(
              cx,
              cy,
              -r * 1.20,
              side * r * 0.40,
              alt + r * 0.42,
              c,
              s,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(finLead.dx, finLead.dy)
              ..lineTo(finTop.dx, finTop.dy)
              ..lineTo(finBot.dx, finBot.dy)
              ..close();
            Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgTitaniumMid);
            Iso3D.drawLineRound(canvas, finBot, finTop, _cyborgChromeShade, 1.5);
            Iso3D.fillCircle(canvas, finTop, 1.3, _cyborgAmber);
          }
        }

        void drawStubWingAndMissiles(double side) {
          // Landing skid on this flank
          final skidRear = Iso3D.project(
            cx,
            cy,
            -r * 0.18,
            side * r * 0.36,
            alt - r * 0.12,
            c,
            s,
          );
          final skidFront = Iso3D.project(
            cx,
            cy,
            r * 0.56,
            side * r * 0.36,
            alt - r * 0.12,
            c,
            s,
          );
          final strutPt = Iso3D.project(
            cx,
            cy,
            r * 0.24,
            side * r * 0.32,
            alt + r * 0.06,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, strutPt, skidFront, _cyborgTitaniumMid, 1.4);
          Iso3D.drawLineRound(canvas, skidRear, skidFront, _cyborgChromeShade, 1.8);

          // Stub wing
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.08,
            by: side * r * 0.68,
            zBottom: alt + r * 0.22,
            zTop: alt + r * 0.34,
            halfLenX: r * 0.28,
            halfWidY: r * 0.40,
            topTaper: 0.86,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChromeShade,
            rimColor: _cyborgChrome,
          );
          // 2 underwing red/orange-tipped thermobaric missiles per stub wing!
          for (final mOff in const <double>[0.58, 0.86]) {
            final mRear = Iso3D.project(
              cx,
              cy,
              -r * 0.16,
              side * r * mOff,
              alt + r * 0.12,
              c,
              s,
            );
            final mFront = Iso3D.project(
              cx,
              cy,
              r * 0.44,
              side * r * mOff,
              alt + r * 0.12,
              c,
              s,
            );
            Iso3D.drawLineRound(
              canvas,
              mRear,
              mFront,
              _cyborgTitaniumDark,
              2.6,
            );
            Iso3D.fillCircle(canvas, mFront, 1.5, _cyborgCrimson);
            Iso3D.fillCircle(canvas, mFront, 0.7, _cyborgAmber);
          }
        }

        void drawChinCannonAndTandemCanopies() {
          final chinYaw = CyborgKinematicDpTable.boneYaw(
            CyborgRigId.valkyrieGunship,
            phaseQ,
            CyborgKinematicDpTable.bGunshipChinCannon,
          );
          final chinBase =
              Iso3D.project(cx, cy, r * 0.88, 0, alt + r * 0.06, c, s);
          final chinTip = Iso3D.project(
            cx,
            cy,
            r * 1.42,
            r * 0.16 * chinYaw,
            alt - r * 0.02,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, chinBase, chinTip, _cyborgTitaniumDark, 2.6);
          Iso3D.drawLineRound(canvas, chinBase, chinTip, _cyborgChromeShade, 1.3);
          Iso3D.fillCircle(canvas, chinBase, 1.8, _cyborgCrimson);

          // Stepped tandem dark-glass armored canopies (rear upper pilot + front lower gunner)
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.16,
            zBottom: alt + r * 0.46,
            zTop: alt + r * 0.68,
            halfLenX: r * 0.34,
            halfWidY: r * 0.24,
            topTaper: 0.78,
            baseColor: const Color(0xFF1E293B),
            topColor: const Color(0xFF334155),
            rimColor: _cyborgChrome,
          );
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.62,
            zBottom: alt + r * 0.34,
            zTop: alt + r * 0.54,
            halfLenX: r * 0.28,
            halfWidY: r * 0.22,
            topTaper: 0.72,
            baseColor: const Color(0xFF1E293B),
            topColor: const Color(0xFF475569),
            rimColor: _cyborgChrome,
          );
        }

        if (s >= 0.0) drawHTailEmpennage();
        drawStubWingAndMissiles(farSide);

        // Armored tandem fuselage + twin dorsal turbine intakes
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.14,
          zBottom: alt + r * 0.04,
          zTop: alt + r * 0.50,
          halfLenX: r * 0.88,
          halfWidY: r * 0.34,
          topTaper: 0.78,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgChromeShade,
        );
        drawChinCannonAndTandemCanopies();

        drawStubWingAndMissiles(nearSide);
        if (s < 0.0) drawHTailEmpennage();

        // Central Coaxial Mast + 2 Counter-Rotating 4-Blade Rotors with Orange Tips (`#FB923C`)!
        final mastBot = Iso3D.project(cx, cy, r * 0.04, 0, alt + r * 0.54, c, s);
        final mastTop = Iso3D.project(cx, cy, r * 0.04, 0, alt + r * 0.94, c, s);
        Iso3D.drawLineRound(canvas, mastBot, mastTop, _cyborgTitaniumDark, 3.4);
        Iso3D.drawLineRound(canvas, mastBot, mastTop, _cyborgChrome, 1.8);

        for (var tier = 0; tier < 2; tier++) {
          final rz = alt + r * (tier == 0 ? 0.74 : 0.92);
          final rCenter = Iso3D.project(cx, cy, r * 0.04, 0, rz, c, s);
          final bladeLen = r * (tier == 0 ? 1.24 : 1.14);
          final baseRot = CyborgKinematicDpTable.boneAux(
            CyborgRigId.valkyrieGunship,
            phaseQ,
            tier == 0
                ? CyborgKinematicDpTable.bGunshipUpperRotor
                : CyborgKinematicDpTable.bGunshipLowerRotor,
          );
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: rCenter,
              width: bladeLen * 2.0,
              height: bladeLen * 2.0 * Iso3D.tiltY,
            ),
            Iso3D.withAlpha(_cyborgChromeShade, 0.24),
            1.0,
          );
          // 4 distinct dark-chrome rotor blades with bright Solar-Orange (`#FB923C`) tips!
          for (var b = 0; b < 4; b++) {
            final ra = baseRot + b * (math.pi * 0.5);
            final dx = math.cos(ra) * bladeLen;
            final dy = math.sin(ra) * bladeLen * Iso3D.tiltY;
            final tipPt = Offset(rCenter.dx + dx, rCenter.dy + dy);
            final orangeStart = Offset(
              rCenter.dx + dx * 0.80,
              rCenter.dy + dy * 0.80,
            );
            Iso3D.drawLineRound(canvas, rCenter, tipPt, _cyborgTitaniumMid, 2.5);
            Iso3D.drawLineRound(canvas, rCenter, orangeStart, _cyborgChromeShade, 1.3);
            Iso3D.drawLineRound(canvas, orangeStart, tipPt, _cyborgAmber, 2.5);
          }
          Iso3D.fillCircle(canvas, rCenter, 2.4, _cyborgChrome);
        }

      case FactionId.axiomMachine:
        // `air_axiom` — Bombardeiro Manta Cálculo-Zero (`08_air_axiom_bombardeiro_manta_calculo_zero.png`):
        // Stealth W-wing manta airframe in dark abyssal titanium with upturned winglets, diamond prow +
        // glowing cyan V-visor, shoulder intake slits, cyan wing leading-edge strips, 2 elevated dorsal
        // engine nacelles with cyan intake grilles & 2 intense rear cyan ionic afterburner plumes!
        final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
        final effAlt = alt + AxiomSkeletalRig.dpMantaLiftZ[pIdx] * r * 0.30;
        final bank = AxiomSkeletalRig.dpMantaBankRoll[pIdx] * r;
        final burner = AxiomSkeletalRig.dpMantaAfterburner[pIdx];
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        // Stealth W-wing manta silhouette with subtle DP roll banking
        final nose = Iso3D.project(cx, cy, r * 1.26, 0, effAlt + r * 0.16, c, s);
        final rShoulder = Iso3D.project(
          cx,
          cy,
          r * 0.56,
          r * 0.72,
          effAlt + r * 0.15 - bank * 0.4,
          c,
          s,
        );
        final rw = Iso3D.project(
          cx,
          cy,
          -r * 0.28,
          r * 1.66,
          effAlt + r * 0.12 - bank,
          c,
          s,
        );
        final rNotch = Iso3D.project(
          cx,
          cy,
          -r * 0.88,
          r * 0.62,
          effAlt + r * 0.14 - bank * 0.35,
          c,
          s,
        );
        final centerTail =
            Iso3D.project(cx, cy, -r * 0.62, 0, effAlt + r * 0.20, c, s);
        final lNotch = Iso3D.project(
          cx,
          cy,
          -r * 0.88,
          -r * 0.62,
          effAlt + r * 0.14 + bank * 0.35,
          c,
          s,
        );
        final lw = Iso3D.project(
          cx,
          cy,
          -r * 0.28,
          -r * 1.66,
          effAlt + r * 0.12 + bank,
          c,
          s,
        );
        final lShoulder = Iso3D.project(
          cx,
          cy,
          r * 0.56,
          -r * 0.72,
          effAlt + r * 0.15 + bank * 0.4,
          c,
          s,
        );

        void drawTwinDorsalTurbinesAndPlumes() {
          for (final side in <double>[farSide, nearSide]) {
            final zShift = -side * bank * 0.28;
            final inFront = Iso3D.project(
              cx,
              cy,
              r * 0.36,
              side * r * 0.40,
              effAlt + r * 0.30 + zShift,
              c,
              s,
            );
            final nozRear = Iso3D.project(
              cx,
              cy,
              -r * 0.76,
              side * r * 0.36,
              effAlt + r * 0.26 + zShift,
              c,
              s,
            );
            final plumeEnd = Iso3D.project(
              cx,
              cy,
              -r * (1.28 + 0.26 * burner),
              side * r * 0.36,
              effAlt + r * 0.26 + zShift,
              c,
              s,
            );
            if (s >= 0.0) {
              Iso3D.drawLineRound(
                canvas,
                nozRear,
                plumeEnd,
                Iso3D.withAlpha(_axiomQuantumCyan, 0.46),
                5.4,
              );
              Iso3D.drawLineRound(canvas, nozRear, plumeEnd, _axiomGlow, 2.6);
              Iso3D.fillCircle(canvas, nozRear, 1.8, Colors.white);
            }
            // Elevated dorsal turbine nacelle + glowing cyan intake grille
            Iso3D.drawLineRound(canvas, nozRear, inFront, _axiomAbyss, 5.8);
            Iso3D.drawLineRound(canvas, nozRear, inFront, _axiomSlate, 3.8);
            Iso3D.fillCircle(canvas, inFront, 2.0, _axiomQuantumCyan);
            if (s < 0.0) {
              Iso3D.drawLineRound(
                canvas,
                nozRear,
                plumeEnd,
                Iso3D.withAlpha(_axiomQuantumCyan, 0.46),
                5.4,
              );
              Iso3D.drawLineRound(canvas, nozRear, plumeEnd, _axiomGlow, 2.6);
              Iso3D.fillCircle(canvas, nozRear, 1.8, Colors.white);
            }
          }
        }

        if (s > 0.25) drawTwinDorsalTurbinesAndPlumes();

        Iso3D.scratchPath
          ..reset()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(rShoulder.dx, rShoulder.dy)
          ..lineTo(rw.dx, rw.dy)
          ..lineTo(rNotch.dx, rNotch.dy)
          ..lineTo(centerTail.dx, centerTail.dy)
          ..lineTo(lNotch.dx, lNotch.dy)
          ..lineTo(lw.dx, lw.dy)
          ..lineTo(lShoulder.dx, lShoulder.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomAbyss);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _axiomSlate, 1.5);

        // Glowing cyan leading-edge strips & upturned winglets (`08_air_axiom...`)
        for (final side in const <double>[-1.0, 1.0]) {
          final zW = -side * bank;
          final stripA = Iso3D.project(
            cx,
            cy,
            r * 0.08,
            side * r * 1.12,
            effAlt + r * 0.14 + zW * 0.65,
            c,
            s,
          );
          final stripB = Iso3D.project(
            cx,
            cy,
            -r * 0.22,
            side * r * 1.52,
            effAlt + r * 0.13 + zW * 0.92,
            c,
            s,
          );
          final wingTipTop = Iso3D.project(
            cx,
            cy,
            -r * 0.46,
            side * r * 1.68,
            effAlt + r * 0.36 + zW,
            c,
            s,
          );
          final wingBase = side < 0 ? lw : rw;
          Iso3D.drawLineRound(canvas, stripA, stripB, _axiomQuantumCyan, 2.1);
          Iso3D.drawLineRound(canvas, wingBase, wingTipTop, _axiomSlate, 2.4);
          Iso3D.drawLineRound(canvas, wingBase, wingTipTop, _axiomChrome, 1.1);
        }

        // Sculpted diamond central cockpit spine + glowing cyan V-visor & shoulder slits
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.26,
          zBottom: effAlt + r * 0.15,
          zTop: effAlt + r * 0.36,
          halfLenX: r * 0.68,
          halfWidY: r * 0.24,
          topTaper: 0.66,
          baseColor: _axiomTitanium,
          topColor: _axiomSlate,
          rimColor: _axiomChrome,
        );
        if (s >= -0.25) {
          final vApex =
              Iso3D.project(cx, cy, r * 0.98, 0, effAlt + r * 0.22, c, s);
          final vLeft = Iso3D.project(
            cx,
            cy,
            r * 0.78,
            -r * 0.24,
            effAlt + r * 0.26,
            c,
            s,
          );
          final vRight = Iso3D.project(
            cx,
            cy,
            r * 0.78,
            r * 0.24,
            effAlt + r * 0.26,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, vLeft, vApex, _axiomQuantumCyan, 2.2);
          Iso3D.drawLineRound(canvas, vApex, vRight, _axiomQuantumCyan, 2.2);
          Iso3D.fillCircle(canvas, lShoulder, 1.7, _axiomQuantumCyan);
          Iso3D.fillCircle(canvas, rShoulder, 1.7, _axiomQuantumCyan);
        }

        if (s <= 0.25) drawTwinDorsalTurbinesAndPlumes();

      case FactionId.astralAlien:
        // `air_alien` — Cruzador de Dobra Áuriga-IX (`08_air_alien_cruzador_de_dobra_auriga_ix.png`):
        // Heavy double-crescent capital cruiser with twin forward-curving scythe prow mandibles,
        // elevated dorsal command spine with cyan bridge, swept lateral wings holding twin warp
        // nacelles (magenta nose cones + cyan aft vents), DP banking roll & incandescent stern ion engine!
        const arch = AstralRigArchetype.aurigaCruiser;
        final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);
        final bankRoll = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.airHullRoot,
          AstralSkeletalKinematicsDp.fRx,
        );
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawSternIonEngineAndPlume() {
          final sternCore =
              Iso3D.project(cx, cy, -r * 0.86, 0, alt + r * 0.26, c, s);
          final plumeMid = Iso3D.project(
            cx,
            cy,
            -r * (1.28 + 0.14 * math.sin(visualTime * 2.0)),
            0,
            alt + r * 0.28,
            c,
            s,
          );
          final plumeTip = Iso3D.project(
            cx,
            cy,
            -r * (1.58 + 0.18 * math.sin(visualTime * 2.0)),
            0,
            alt + r * 0.30,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, sternCore, plumeTip, _veyrQuasarViolet, 5.4);
          Iso3D.drawLineRound(canvas, sternCore, plumeMid, _veyrWarpCyan, 4.0);
          Iso3D.drawLineRound(canvas, sternCore, plumeMid, Colors.white, 1.8);
          Iso3D.drawDome3D(
            canvas,
            cx: sternCore.dx,
            cy: sternCore.dy,
            zBase: 0,
            radius: r * 0.28,
            fullSphere: true,
            domeColor: _veyrWarpCyan,
            collarColor: _veyrIndigo,
          );
        }

        void drawScytheProwMandibles() {
          // Twin curved scythe prow blades forming the front crescent (`08_air_alien`)
          for (final side in <double>[farSide, nearSide]) {
            final bankZ = side * bankRoll * r * 0.45;
            final mRoot = Iso3D.project(
              cx,
              cy,
              r * 0.62,
              side * r * 0.32,
              alt + r * 0.22 + bankZ,
              c,
              s,
            );
            final mOuter = Iso3D.project(
              cx,
              cy,
              r * 1.12,
              side * r * 0.92,
              alt + r * 0.20 + bankZ,
              c,
              s,
            );
            final mTip = Iso3D.project(
              cx,
              cy,
              r * 1.62,
              side * r * 0.46,
              alt + r * 0.18 + bankZ,
              c,
              s,
            );
            final mInner = Iso3D.project(
              cx,
              cy,
              r * 0.98,
              side * r * 0.38,
              alt + r * 0.20 + bankZ,
              c,
              s,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(mRoot.dx, mRoot.dy)
              ..quadraticBezierTo(mOuter.dx, mOuter.dy, mTip.dx, mTip.dy)
              ..quadraticBezierTo(mInner.dx, mInner.dy, mRoot.dx, mRoot.dy)
              ..close();
            Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrChromeShade);
            Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrIndigo, 1.2, round: true);
            Iso3D.drawLineRound(canvas, mInner, mTip, _veyrWarpCyan, 1.1);
          }
          // Armored central nose + glowing cyan prow viewport (`08_air_alien`)
          final nosePt =
              Iso3D.project(cx, cy, r * 1.16, 0, alt + r * 0.26, c, s);
          Iso3D.fillCircle(canvas, nosePt, 2.3, _veyrWarpCyan);
          Iso3D.fillCircle(canvas, nosePt, 1.0, Colors.white);
        }

        void drawWingAndWarpNacelle(double side) {
          final bankZ = side * bankRoll * r * 1.15;
          final wInFwd = Iso3D.project(
            cx,
            cy,
            r * 0.08,
            side * r * 0.32,
            alt + r * 0.24,
            c,
            s,
          );
          final wOutFwd = Iso3D.project(
            cx,
            cy,
            -r * 0.04,
            side * r * 1.18,
            alt + r * 0.24 + bankZ,
            c,
            s,
          );
          final wOutAft = Iso3D.project(
            cx,
            cy,
            -r * 0.56,
            side * r * 1.18,
            alt + r * 0.22 + bankZ,
            c,
            s,
          );
          final wInAft = Iso3D.project(
            cx,
            cy,
            -r * 0.64,
            side * r * 0.34,
            alt + r * 0.24,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(wInFwd.dx, wInFwd.dy)
            ..lineTo(wOutFwd.dx, wOutFwd.dy)
            ..lineTo(wOutAft.dx, wOutAft.dy)
            ..lineTo(wInAft.dx, wInAft.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrIndigo);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrChromeShade, 1.2);

          // Elongated warp nacelle with glowing magenta nose cone & cyan aft plasma vent (`08_air_alien`)
          final nacFwd = Iso3D.project(
            cx,
            cy,
            r * 0.44,
            side * r * 1.26,
            alt + r * 0.26 + bankZ,
            c,
            s,
          );
          final nacAft = Iso3D.project(
            cx,
            cy,
            -r * 1.02,
            side * r * 1.28,
            alt + r * 0.26 + bankZ,
            c,
            s,
          );
          final nacTrail = Iso3D.project(
            cx,
            cy,
            -r * 1.28,
            side * r * 1.28,
            alt + r * 0.26 + bankZ,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, nacAft, nacTrail, _veyrWarpCyan, 2.3);
          Iso3D.drawLineRound(canvas, nacAft, nacFwd, _veyrIndigo, 4.2);
          Iso3D.drawLineRound(canvas, nacAft, nacFwd, _veyrChromeShade, 2.1);
          Iso3D.fillCircle(canvas, nacFwd, 2.5, _veyrMagenta);
          Iso3D.fillCircle(canvas, nacFwd, 1.1, Colors.white);
        }

        if (s >= 0.0) {
          drawSternIonEngineAndPlume();
        } else {
          drawScytheProwMandibles();
        }
        drawWingAndWarpNacelle(farSide);

        // Central elongated armored hull + elevated dorsal command spine (`08_air_alien`)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.12,
          zBottom: alt + r * 0.14,
          zTop: alt + r * 0.44,
          halfLenX: r * 0.96,
          halfWidY: r * 0.34,
          topTaper: 0.82,
          baseColor: _veyrObsidian,
          topColor: _veyrChromeShade,
          rimColor: _veyrIndigo,
        );
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: -r * 0.28,
          zBottom: alt + r * 0.44,
          zTop: alt + r * 0.68,
          halfLenX: r * 0.42,
          halfWidY: r * 0.20,
          topTaper: 0.90,
          baseColor: _veyrIndigo,
          topColor: _veyrChrome,
          rimColor: _veyrWarpCyan,
        );

        drawWingAndWarpNacelle(nearSide);
        if (s >= 0.0) {
          drawScytheProwMandibles();
        } else {
          drawSternIonEngineAndPlume();
        }

      case FactionId.solarHuman:
        // `air_solar` — Interceptador Delta Hélios-V (`08_air_solar_interceptador_delta_helios_v.png`):
        // Supersonic elongated delta-wing interceptor in pearl-platinum & helioprism-gold driven by
        // `SolarSkeletalRig.heliosJet` (`O(1)`): sharp golden nose cone, forward golden canard fins,
        // teardrop glowing cyan glass canopy, lateral air intakes, wingtip photon rails, twin canted
        // vertical stabilizers & two large incandescent yellow-orange/cyan afterburner nozzles!
        final jRig = SolarSkeletalRig.heliosJet;
        jRig.solveInterceptorPose(
          cx: cx,
          cy: cy,
          r: r,
          alt: alt,
          cosYaw: c,
          sinYaw: s,
          visualTime: visualTime,
        );

        final nose = Iso3D.project(cx, cy, r * 1.66, 0, alt + r * 0.20, c, s);
        final noseCollarL =
            Iso3D.project(cx, cy, r * 1.28, -r * 0.13, alt + r * 0.19, c, s);
        final noseCollarR =
            Iso3D.project(cx, cy, r * 1.28, r * 0.13, alt + r * 0.19, c, s);
        final rCanardIn =
            Iso3D.project(cx, cy, r * 0.94, r * 0.22, alt + r * 0.18, c, s);
        final rCanardTip = jRig.screenPt(HeliosInterceptorRig.bCanardFinsR);
        final rRoot =
            Iso3D.project(cx, cy, r * 0.56, r * 0.28, alt + r * 0.18, c, s);
        final rightWing =
            Iso3D.project(cx, cy, -r * 0.72, r * 1.48, alt + r * 0.12, c, s);
        final rStern =
            Iso3D.project(cx, cy, -r * 0.88, r * 0.44, alt + r * 0.18, c, s);
        final tail =
            Iso3D.project(cx, cy, -r * 0.64, 0, alt + r * 0.26, c, s);
        final lStern =
            Iso3D.project(cx, cy, -r * 0.88, -r * 0.44, alt + r * 0.18, c, s);
        final leftWing =
            Iso3D.project(cx, cy, -r * 0.72, -r * 1.48, alt + r * 0.12, c, s);
        final lRoot =
            Iso3D.project(cx, cy, r * 0.56, -r * 0.28, alt + r * 0.18, c, s);
        final lCanardTip = jRig.screenPt(HeliosInterceptorRig.bCanardFinsL);
        final lCanardIn =
            Iso3D.project(cx, cy, r * 0.94, -r * 0.22, alt + r * 0.18, c, s);

        // Main platinum-pearl supersonic delta planform + golden leading edges
        Iso3D.scratchPath
          ..reset()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(rCanardIn.dx, rCanardIn.dy)
          ..lineTo(rCanardTip.dx, rCanardTip.dy)
          ..lineTo(rRoot.dx, rRoot.dy)
          ..lineTo(rightWing.dx, rightWing.dy)
          ..lineTo(rStern.dx, rStern.dy)
          ..lineTo(tail.dx, tail.dy)
          ..lineTo(lStern.dx, lStern.dy)
          ..lineTo(leftWing.dx, leftWing.dy)
          ..lineTo(lRoot.dx, lRoot.dy)
          ..lineTo(lCanardTip.dx, lCanardTip.dy)
          ..lineTo(lCanardIn.dx, lCanardIn.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarPearl);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarGold, 1.6, round: true);

        // Sharp golden nose cone (`08`)
        Iso3D.scratchPath
          ..reset()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(noseCollarR.dx, noseCollarR.dy)
          ..lineTo(noseCollarL.dx, noseCollarL.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarGold);

        // Wingtip photon missile rails (`08`)
        for (final side in const <double>[-1.48, 1.48]) {
          final railRear = Iso3D.project(
            cx,
            cy,
            -r * 0.96,
            side * r,
            alt + r * 0.12,
            c,
            s,
          );
          final railFront = Iso3D.project(
            cx,
            cy,
            -r * 0.42,
            side * r,
            alt + r * 0.13,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, railRear, railFront, _solarGold, 2.2);
          Iso3D.fillCircle(canvas, railRear, 1.4, _solarCyan);
        }

        // Lateral rectangular air intakes under wing roots
        if (s >= -0.30) {
          for (final intSide in const <double>[-0.32, 0.32]) {
            final inPt = Iso3D.project(
              cx,
              cy,
              r * 0.62,
              intSide * r,
              alt + r * 0.12,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, inPt, 1.7, _solarUndersuit);
            Iso3D.fillCircle(canvas, inPt, 0.8, _solarGold);
          }
        }

        final farFinSide = c >= 0.0 ? -1.0 : 1.0;
        void drawTwinAfterburners() {
          final flameLen = 1.26 + 0.16 * math.sin(visualTime * 2.0);
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farFinSide : -farFinSide;
            final jetNozzle = jRig.screenPt(
              side < 0.0
                  ? HeliosInterceptorRig.bAfterburnerNozzlesL
                  : HeliosInterceptorRig.bAfterburnerNozzlesR,
            );
            final jetFlame = Iso3D.project(
              cx,
              cy,
              -r * flameLen,
              side * r * 0.24,
              alt + r * 0.24,
              c,
              s,
            );
            // Large dark-titanium exhaust collar + incandescent amber-gold & cyan-white supersonic plume (`08`)
            Iso3D.drawLineRound(
              canvas,
              jetNozzle,
              jetFlame,
              Iso3D.withAlpha(_solarCyan, 0.82),
              4.6,
            );
            Iso3D.drawLineRound(
              canvas,
              jetNozzle,
              Offset(
                (jetNozzle.dx + jetFlame.dx) * 0.5,
                (jetNozzle.dy + jetFlame.dy) * 0.5,
              ),
              _solarAmberBurner,
              3.6,
            );
            Iso3D.fillCircle(canvas, jetNozzle, 3.2, _solarUndersuit);
            Iso3D.fillCircle(canvas, jetNozzle, 2.2, _solarAmberBurner);
            Iso3D.fillCircle(canvas, jetNozzle, 1.3, _solarCore);
          }
        }

        void drawCantedFin(double side) {
          final finB0 = Iso3D.project(
            cx,
            cy,
            -r * 0.34,
            side * r * 0.28,
            alt + r * 0.30,
            c,
            s,
          );
          final finB1 = Iso3D.project(
            cx,
            cy,
            -r * 0.82,
            side * r * 0.34,
            alt + r * 0.24,
            c,
            s,
          );
          final finTip = jRig.screenPt(
            side < 0.0
                ? HeliosInterceptorRig.bTwinRuddersL
                : HeliosInterceptorRig.bTwinRuddersR,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(finB0.dx, finB0.dy)
            ..lineTo(finB1.dx, finB1.dy)
            ..lineTo(finTip.dx, finTip.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarPlatinum);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarGold, 1.3, round: true);
        }

        if (s > 0.15) drawTwinAfterburners();
        drawCantedFin(farFinSide);

        // Twin dorsal golden engine nacelles + teardrop glowing cyan canopy (`08`)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.06,
          zBottom: alt + r * 0.18,
          zTop: alt + r * 0.46,
          halfLenX: r * 0.78,
          halfWidY: r * 0.26,
          topTaper: 0.68,
          baseColor: _solarPlatinum,
          topColor: _solarGold,
          rimColor: _solarPearl,
        );
        final canopyRear =
            Iso3D.project(cx, cy, r * 0.30, 0, alt + r * 0.46, c, s);
        final canopyFront =
            Iso3D.project(cx, cy, r * 0.94, 0, alt + r * 0.28, c, s);
        Iso3D.drawLineRound(canvas, canopyRear, canopyFront, _solarGold, 5.4);
        Iso3D.drawLineRound(canvas, canopyRear, canopyFront, _solarCyan, 3.8);
        Iso3D.drawLineRound(canvas, canopyRear, canopyFront, Colors.white, 1.3);

        drawCantedFin(-farFinSide);
        if (s <= 0.15) drawTwinAfterburners();

      case FactionId.gaiaMonster:
        // `air_gaia` — Wyvern Bio-Elétrico Trovão-Verde (`air_gaia_wyvern_trovao_verde.png`):
        // 360° Painter-sorted winged wyvern driven by `GaiaFeralSkeletonRig` (`wyvernWinged` DP):
        // multi-phalanx emerald-lime wings (`shoulder -> elbow with sparking horn-claw -> wrist -> 3 phalanges`)
        // with elastic DP phase-lag between root & tip, 2 tucked hind talons, horned draconic head firing
        // forked yellow-lime bioelectric lightning from open jaws & 4-segment sinuous DP tail with glowing crest!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
        final dpBase = GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.wyvernWinged,
          isMoving: _activeGaiaIsMoving,
          phase: phase,
        );
        final bodyLift =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chPelvisBobZ) *
                r;
        final effAlt = alt + bodyLift;
        final shZ = GaiaFeralSkeletonRig.at(
              dpBase,
              GaiaFeralSkeletonRig.chWingShoulderZ,
            ) *
            r;
        final elZ =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chWingElbowZ) *
                r;
        final wrZ =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chWingWristZ) *
                r;
        final tipZ =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chWingTipZ) *
                r;
        final ph1Z = GaiaFeralSkeletonRig.at(
              dpBase,
              GaiaFeralSkeletonRig.chWingPhalanx1Z,
            ) *
            r;
        final ph2Z = GaiaFeralSkeletonRig.at(
              dpBase,
              GaiaFeralSkeletonRig.chWingPhalanx2Z,
            ) *
            r;
        final sweepX =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chWingSweepX) *
                r;
        final membraneCol = Iso3D.withAlpha(_gaiaLime, 0.82);

        void drawWyvernWing(double side) {
          final wShoulder = Iso3D.project(
            cx,
            cy,
            r * 0.24,
            side * r * 0.22,
            effAlt + r * 0.34 + shZ,
            c,
            s,
          );
          final wElbow = Iso3D.project(
            cx,
            cy,
            r * 0.36 + sweepX * 0.45,
            side * r * 0.72,
            effAlt + r * 0.56 + elZ,
            c,
            s,
          );
          final wWrist = Iso3D.project(
            cx,
            cy,
            r * 0.16 + sweepX * 0.75,
            side * r * 1.18,
            effAlt + r * 0.58 + wrZ,
            c,
            s,
          );
          final wPhalanx0 = Iso3D.project(
            cx,
            cy,
            -r * 0.18 + sweepX,
            side * r * 1.66,
            effAlt + r * 0.50 + tipZ,
            c,
            s,
          );
          final wPhalanx1 = Iso3D.project(
            cx,
            cy,
            -r * 0.48 + sweepX * 0.7,
            side * r * 1.32,
            effAlt + r * 0.36 + ph1Z,
            c,
            s,
          );
          final wPhalanx2 = Iso3D.project(
            cx,
            cy,
            -r * 0.68 + sweepX * 0.4,
            side * r * 0.88,
            effAlt + r * 0.24 + ph2Z,
            c,
            s,
          );
          final wRear = Iso3D.project(
            cx,
            cy,
            -r * 0.72,
            side * r * 0.30,
            effAlt + r * 0.16,
            c,
            s,
          );

          Iso3D.scratchPath
            ..reset()
            ..moveTo(wShoulder.dx, wShoulder.dy)
            ..lineTo(wElbow.dx, wElbow.dy)
            ..lineTo(wWrist.dx, wWrist.dy)
            ..lineTo(wPhalanx0.dx, wPhalanx0.dy)
            ..lineTo(wPhalanx1.dx, wPhalanx1.dy)
            ..lineTo(wPhalanx2.dx, wPhalanx2.dy)
            ..lineTo(wRear.dx, wRear.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, membraneCol);
          // Articulated leading wing bones + 3 radiating phalanx ribs + sparking yellow-lime elbow claw!
          Iso3D.drawLineRound(
            canvas,
            wShoulder,
            wElbow,
            _gaiaCarapaceMid,
            2.6,
          );
          Iso3D.drawLineRound(canvas, wElbow, wWrist, _gaiaCarapaceDark, 2.2);
          Iso3D.drawLineRound(canvas, wWrist, wPhalanx0, _gaiaEmerald, 1.8);
          Iso3D.drawLineRound(canvas, wWrist, wPhalanx1, _gaiaEmerald, 1.3);
          Iso3D.drawLineRound(canvas, wElbow, wPhalanx2, _gaiaEmerald, 1.2);

          final elbowHorn = Iso3D.project(
            cx,
            cy,
            r * 0.56 + sweepX * 0.45,
            side * r * 0.76,
            effAlt + r * 0.68 + elZ,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, wElbow, elbowHorn, _gaiaAmber, 2.0);
          Iso3D.fillCircle(canvas, elbowHorn, 1.3, const Color(0xFFFEF08A));
          Iso3D.fillCircle(canvas, wPhalanx0, 1.0, _gaiaIvory);
        }

        void drawWyvernHindTalons(double side) {
          final tuckX = GaiaFeralSkeletonRig.at(
                dpBase,
                GaiaFeralSkeletonRig.chTalonTuckX,
              ) *
              r;
          final pendZ = GaiaFeralSkeletonRig.at(
                dpBase,
                GaiaFeralSkeletonRig.chTalonPendulumZ,
              ) *
              r;
          final hip = Iso3D.project(
            cx,
            cy,
            -r * 0.18,
            side * r * 0.24,
            effAlt + r * 0.08,
            c,
            s,
          );
          final claw = Iso3D.project(
            cx,
            cy,
            -r * 0.28 + tuckX,
            side * r * 0.30,
            effAlt - r * 0.30 + pendZ,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, hip, claw, _gaiaCarapaceMid, 2.3);
          Iso3D.fillCircle(canvas, claw, 1.3, _gaiaEmerald);
        }

        void drawWyvernTail() {
          final y0 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Y) *
                  r;
          final z0 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail0Z) *
                  r;
          final y1 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Y) *
                  r;
          final z1 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail1Z) *
                  r;
          final y2 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Y) *
                  r;
          final z2 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail2Z) *
                  r;
          final y3 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Y) *
                  r;
          final z3 =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chTail3Z) *
                  r;

          final t0 = Iso3D.project(
            cx,
            cy,
            -r * 0.78,
            y0 * 0.35,
            effAlt + r * 0.16 + z0,
            c,
            s,
          );
          final t1 = Iso3D.project(
            cx,
            cy,
            -r * 1.12,
            y1 * 0.68,
            effAlt + r * 0.04 + z1,
            c,
            s,
          );
          final t2 = Iso3D.project(
            cx,
            cy,
            -r * 1.42,
            y2 * 0.92,
            effAlt + r * 0.14 + z2,
            c,
            s,
          );
          final tCrest = Iso3D.project(
            cx,
            cy,
            -r * 1.66,
            y3,
            effAlt + r * 0.08 + z3,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, t0, t1, _gaiaCarapaceMid, 3.0);
          Iso3D.drawLineRound(canvas, t1, t2, _gaiaEmerald, 2.3);
          // Feathered glowing yellow-lime bioelectric tail-crest (`air_gaia_wyvern_trovao_verde.png`)
          Iso3D.drawLineRound(canvas, t2, tCrest, _gaiaLime, 2.5);
          Iso3D.drawLineRound(
            canvas,
            Offset.lerp(t2, tCrest, 0.35)!,
            tCrest,
            const Color(0xFFFEF08A),
            1.4,
          );
        }

        void drawWyvernHead() {
          final jawOpen =
              GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chJawOpen);
          final surge = GaiaFeralSkeletonRig.at(
            dpBase,
            GaiaFeralSkeletonRig.chLightningSurge,
          );
          final neckDz = GaiaFeralSkeletonRig.at(
                dpBase,
                GaiaFeralSkeletonRig.chNeckWaveZ,
              ) *
              r;
          final neck = Iso3D.project(
            cx,
            cy,
            r * 0.76,
            0,
            effAlt + r * 0.34 + neckDz * 0.5,
            c,
            s,
          );
          final head = Iso3D.project(
            cx,
            cy,
            r * 1.24,
            0,
            effAlt + r * 0.44 + neckDz,
            c,
            s,
          );
          final lowerJaw = Iso3D.project(
            cx,
            cy,
            r * 1.20,
            0,
            effAlt + r * (0.30 - jawOpen * 0.12) + neckDz,
            c,
            s,
          );
          void drawWyvernHorn(double side) {
            final horn = Iso3D.project(
              cx,
              cy,
              r * 0.94,
              side * r * 0.28,
              effAlt + r * 0.76 + neckDz,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, head, horn, _gaiaLime, 1.8);
          }

          drawWyvernHorn(farSide);
          Iso3D.drawLineRound(canvas, neck, head, _gaiaEmerald, 3.8);
          // Glowing yellow-amber throat + forked yellow-lime bioelectric mouth lightning!
          final throat = Offset(
            (head.dx + lowerJaw.dx) * 0.5,
            (head.dy + lowerJaw.dy) * 0.5,
          );
          Iso3D.fillCircle(canvas, throat, 2.1, _gaiaAmber);
          Iso3D.drawLineRound(canvas, neck, lowerJaw, _gaiaCarapaceMid, 2.2);
          final boltMid = Iso3D.project(
            cx,
            cy,
            r * 1.44,
            r * 0.06,
            effAlt + r * 0.36 + neckDz,
            c,
            s,
          );
          final boltTipA = Iso3D.project(
            cx,
            cy,
            r * 1.60,
            -r * 0.10,
            effAlt + r * 0.32 + neckDz,
            c,
            s,
          );
          final boltTipB = Iso3D.project(
            cx,
            cy,
            r * 1.52,
            r * 0.16,
            effAlt + r * 0.20 + neckDz,
            c,
            s,
          );
          final boltCol =
              Iso3D.withAlpha(const Color(0xFFFEF08A), 0.65 + 0.35 * surge);
          Iso3D.drawLineRound(canvas, throat, boltMid, boltCol, 1.7);
          Iso3D.drawLineRound(canvas, boltMid, boltTipA, _gaiaLime, 1.3);
          Iso3D.drawLineRound(canvas, boltMid, boltTipB, boltCol, 1.1);
          drawWyvernHorn(nearSide);
        }

        drawWyvernWing(farSide);
        drawWyvernHindTalons(farSide);
        if (s >= 0.0) {
          drawWyvernTail();
        } else {
          drawWyvernHead();
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.76,
          radiusTop: r * 0.46,
          zBottom: effAlt,
          zTop: effAlt + r * 0.52,
          yaw: yaw,
          stretchX: 1.34,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaEmerald,
          rimColor: _gaiaLime,
        );
        for (final sx in const <double>[-0.36, 0.0, 0.36]) {
          final spB =
              Iso3D.project(cx, cy, sx * r, 0, effAlt + r * 0.52, c, s);
          final spT = Iso3D.project(
            cx,
            cy,
            (sx - 0.12) * r,
            0,
            effAlt + r * 0.78,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, spB, spT, _gaiaLime, 1.9);
        }
        drawWyvernHindTalons(nearSide);
        if (s >= 0.0) {
          drawWyvernHead();
        } else {
          drawWyvernTail();
        }
        drawWyvernWing(nearSide);

      case FactionId.phageVirus:
        // `air_virus` — Dispersor Aéreo Nuvem-Negra (`08_air_virus_dispersor_aereo_nuvem_negra.png`):
        // Sleek supersonic gunmetal-obsidian stealth delta-wing fighter-bomber with pointed pitot nose,
        // dark armored bubble canopy, twin blended engine nacelles, canted twin V-tail stabilizers,
        // large glowing cyan-turquoise triangular bioluminescent panels inset into both delta wings,
        // underwing aerosolizer lances, twin cyan-white afterburners & rear-ordered `Nuvem-Negra` mist trail!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawAfterburnersAndMistTrail() {
          // Volumetric dark-emerald/cyan `Nuvem-Negra` aerosol plumes (`p = 3 -> 1`)
          for (var p = 3; p >= 1; p--) {
            final sway = PhageOmegaSkeletonRig.sampleLut(
                  PhageOmegaSkeletonRig.helixSin,
                  visualTime * 2.0 + p * 1.1,
                ) *
                r *
                0.24;
            final mistPt = Iso3D.project(
              cx,
              cy,
              -r * (0.94 + p * 0.32),
              sway,
              alt + r * 0.16 - p * 0.6,
              c,
              s,
            );
            Iso3D.fillCircle(
              canvas,
              mistPt,
              r * (0.42 - p * 0.06),
              Iso3D.withAlpha(
                p.isOdd ? _phageTeal : Iso3D.tint(_phageObsidian, _phageAcid, 0.52),
                0.32 - p * 0.06,
              ),
            );
          }
          // Twin glowing cyan-white jet afterburners at the stern nozzles!
          for (final nSide in <double>[farSide * 0.22, nearSide * 0.22]) {
            final noz = Iso3D.project(
              cx,
              cy,
              -r * 0.88,
              nSide * r,
              alt + r * 0.22,
              c,
              s,
            );
            final flame = Iso3D.project(
              cx,
              cy,
              -r * (1.28 + 0.10 * PhageOmegaSkeletonRig.sampleLut(PhageOmegaSkeletonRig.helixSin, visualTime * 2.0)),
              nSide * r,
              alt + r * 0.22,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, noz, flame, _phageTurquoise, 3.8);
            Iso3D.drawLineRound(canvas, noz, flame, _phageCyanCore, 2.0);
            Iso3D.fillCircle(canvas, noz, 1.5, Colors.white);
          }
        }

        void drawStealthDeltaWing(double side) {
          // Underwing forward-jutting aerosolizer lance pod (`08_air_virus.png`)
          final lanceRear = Iso3D.project(
            cx,
            cy,
            -r * 0.08,
            side * r * 0.72,
            alt + r * 0.06,
            c,
            s,
          );
          final lanceTip = Iso3D.project(
            cx,
            cy,
            r * 0.56,
            side * r * 0.76,
            alt + r * 0.04,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, lanceRear, lanceTip, _phageGunmetalMid, 2.2);
          Iso3D.fillCircle(canvas, lanceTip, 1.0, _phageCyanCore);

          // Swept stealth delta wing with hooked wingtip
          final wRootFwd = Iso3D.project(
            cx,
            cy,
            r * 0.58,
            side * r * 0.28,
            alt + r * 0.18,
            c,
            s,
          );
          final wLeadTip = Iso3D.project(
            cx,
            cy,
            -r * 0.22,
            side * r * 1.54,
            alt + r * 0.14,
            c,
            s,
          );
          final wHook = Iso3D.project(
            cx,
            cy,
            -r * 0.08,
            side * r * 1.62,
            alt + r * 0.15,
            c,
            s,
          );
          final wTrailOut = Iso3D.project(
            cx,
            cy,
            -r * 0.54,
            side * r * 1.38,
            alt + r * 0.14,
            c,
            s,
          );
          final wRootAft = Iso3D.project(
            cx,
            cy,
            -r * 0.74,
            side * r * 0.34,
            alt + r * 0.18,
            c,
            s,
          );

          Iso3D.scratchPath
            ..reset()
            ..moveTo(wRootFwd.dx, wRootFwd.dy)
            ..lineTo(wLeadTip.dx, wLeadTip.dy)
            ..lineTo(wHook.dx, wHook.dy)
            ..lineTo(wTrailOut.dx, wTrailOut.dy)
            ..lineTo(wRootAft.dx, wRootAft.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageGunmetalMid);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageGunmetalLit, 1.2);

          // Large inset glowing cyan-turquoise triangular bioluminescent wing panel (`08_air_virus.png` signature!)
          final pInFwd = Iso3D.project(
            cx,
            cy,
            r * 0.34,
            side * r * 0.38,
            alt + r * 0.19,
            c,
            s,
          );
          final pOut = Iso3D.project(
            cx,
            cy,
            -r * 0.24,
            side * r * 1.32,
            alt + r * 0.16,
            c,
            s,
          );
          final pInAft = Iso3D.project(
            cx,
            cy,
            -r * 0.52,
            side * r * 0.44,
            alt + r * 0.19,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(pInFwd.dx, pInFwd.dy)
            ..lineTo(pOut.dx, pOut.dy)
            ..lineTo(pInAft.dx, pInAft.dy)
            ..close();
          Iso3D.fillPath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(_phageTurquoise, 0.88),
          );
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageCyanCore, 1.1, round: true);
          // Bioluminescent energy vein across the triangular wing panel
          Iso3D.drawLineRound(
            canvas,
            Offset((pInFwd.dx + pInAft.dx) * 0.5, (pInFwd.dy + pInAft.dy) * 0.5),
            pOut,
            Colors.white70,
            0.9,
          );
          Iso3D.fillCircle(canvas, wLeadTip, 1.2, _phageCyanCore);
        }

        void drawCantedTailFin(double side) {
          final fFwd = Iso3D.project(
            cx,
            cy,
            -r * 0.16,
            side * r * 0.24,
            alt + r * 0.32,
            c,
            s,
          );
          final fAft = Iso3D.project(
            cx,
            cy,
            -r * 0.78,
            side * r * 0.28,
            alt + r * 0.28,
            c,
            s,
          );
          final fApex = Iso3D.project(
            cx,
            cy,
            -r * 0.68,
            side * r * 0.56,
            alt + r * 0.78,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(fFwd.dx, fFwd.dy)
            ..lineTo(fApex.dx, fApex.dy)
            ..lineTo(fAft.dx, fAft.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageGunmetalDark);
          Iso3D.drawLineRound(canvas, fFwd, fApex, _phageGunmetalLit, 1.3);
          Iso3D.drawLineRound(canvas, fApex, fAft, _phageTurquoise, 1.3);
        }

        if (s >= 0.0) drawAfterburnersAndMistTrail();
        drawStealthDeltaWing(farSide);
        drawCantedTailFin(farSide);

        // Sculpted stealth gunmetal fuselage + pointed nosecone + twin pitot sensors + dark canopy
        final noseTip =
            Iso3D.project(cx, cy, r * 1.46, 0, alt + r * 0.16, c, s);
        final pitotTip =
            Iso3D.project(cx, cy, r * 1.66, 0, alt + r * 0.14, c, s);
        final noseChineL =
            Iso3D.project(cx, cy, r * 0.74, -r * 0.32, alt + r * 0.18, c, s);
        final noseChineR =
            Iso3D.project(cx, cy, r * 0.74, r * 0.32, alt + r * 0.18, c, s);
        final sternL =
            Iso3D.project(cx, cy, -r * 0.88, -r * 0.34, alt + r * 0.22, c, s);
        final sternR =
            Iso3D.project(cx, cy, -r * 0.88, r * 0.34, alt + r * 0.22, c, s);

        if (s < 0.0) {
          Iso3D.drawLineRound(canvas, noseTip, pitotTip, _phageGunmetalLit, 1.2);
        }

        // Main stealth chine fuselage body
        Iso3D.scratchPath
          ..reset()
          ..moveTo(noseTip.dx, noseTip.dy)
          ..lineTo(noseChineR.dx, noseChineR.dy)
          ..lineTo(sternR.dx, sternR.dy)
          ..lineTo(sternL.dx, sternL.dy)
          ..lineTo(noseChineL.dx, noseChineL.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _phageGunmetalDark);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageGunmetalLit, 1.2);

        // Dorsal spine + glowing cyan engine intake spot + dark tinted stealth canopy (`08_air_virus.png`)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: -r * 0.06,
          zBottom: alt + r * 0.18,
          zTop: alt + r * 0.38,
          halfLenX: r * 0.76,
          halfWidY: r * 0.24,
          topTaper: 0.72,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalMid,
          rimColor: _phageGunmetalLit,
        );
        final ventPt = Iso3D.project(
          cx,
          cy,
          r * 0.16,
          nearSide * r * 0.24,
          alt + r * 0.28,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, ventPt, 1.5, _phageCyanCore);

        final canopyPt =
            Iso3D.project(cx, cy, r * 0.76, 0, alt + r * 0.30, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: canopyPt.dx,
          cy: canopyPt.dy,
          zBase: 0,
          radius: r * 0.24,
          domeColor: const Color(0xFF1E293B),
          collarColor: _phageGunmetalLit,
        );

        if (s >= 0.0) {
          Iso3D.drawLineRound(canvas, noseTip, pitotTip, _phageGunmetalLit, 1.2);
          // Ventral glowing cyan intake slit under chin
          final intakeL = Iso3D.project(
            cx,
            cy,
            r * 0.68,
            nearSide * r * 0.14,
            alt + r * 0.10,
            c,
            s,
          );
          final intakeR = Iso3D.project(
            cx,
            cy,
            r * 0.44,
            nearSide * r * 0.24,
            alt + r * 0.10,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, intakeL, intakeR, _phageTurquoise, 1.5);
        }

        drawStealthDeltaWing(nearSide);
        drawCantedTailFin(nearSide);
        if (s < 0.0) drawAfterburnersAndMistTrail();

      case FactionId.neutral:
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.84,
          radiusTop: r * 0.48,
          zBottom: alt,
          zTop: alt + r * 0.58,
          yaw: yaw,
          wallColor: primary,
          rimColor: accent,
        );
    }
  }

  static void _renderStandaloneUltimateWeapon3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final hover = 6.0 + math.sin(visualTime) * 2.0;
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.0,
      depth: r * 1.4,
      altitudeZ: hover,
    );

    if (faction == FactionId.solarHuman) {
      // `ult_solar` — Lança Orbital "Alvorada-Ω" Standalone (`09_ult_solar_lanca_orbital_alvorada_omega.png`):
      // Levitating orbital spear artifact driven by `SolarSkeletalRig.alvoradaRelic`:
      // faceted barbed white-solar pyramidal spearhead, axial golden shaft threading through
      // 3 stepped rotating gyroscopic rings, brilliant cyan-white singularity at the center & rear conical spike!
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final uRig = SolarSkeletalRig.alvoradaRelic;
      uRig.solveRelicPose(
        cx: cx,
        cy: cy,
        r: r,
        hoverAlt: hover,
        cosYaw: c,
        sinYaw: s,
        visualTime: visualTime,
      );

      final pommelPt = uRig.screenPt(AlvoradaRelicRig.bCounterPommel);
      final rearRingPt = uRig.screenPt(AlvoradaRelicRig.bGyroRingOuter);
      final midRingPt = uRig.screenPt(AlvoradaRelicRig.bGyroRingMid);
      final frontRingPt = uRig.screenPt(AlvoradaRelicRig.bGyroRingInner);
      final tipPt = uRig.screenPt(AlvoradaRelicRig.bSpearheadPrism);

      void drawSteppedGyroRing(
        Offset ctr,
        double diam,
        double tilt,
        Color ringCol,
        double width,
      ) {
        canvas.save();
        canvas.translate(ctr.dx, ctr.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: diam,
            height: diam * 0.56,
          ),
          ringCol,
          width,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: diam * 0.74,
            height: diam * 0.42,
          ),
          Iso3D.withAlpha(_solarPearl, 0.82),
          width * 0.65,
        );
        canvas.restore();
      }

      void drawBarbedPyramidalSpearhead() {
        final collar = Offset(
          frontRingPt.dx + (tipPt.dx - frontRingPt.dx) * 0.28,
          frontRingPt.dy + (tipPt.dy - frontRingPt.dy) * 0.28,
        );
        final dx = tipPt.dx - collar.dx;
        final dy = tipPt.dy - collar.dy;
        final len = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
        final nx = -dy / len;
        final ny = dx / len;
        Iso3D.scratchPath
          ..reset()
          ..moveTo(collar.dx - (dx / len) * r * 0.08, collar.dy - (dy / len) * r * 0.08)
          ..lineTo(collar.dx + nx * r * 0.24, collar.dy + ny * r * 0.24)
          ..lineTo(tipPt.dx, tipPt.dy)
          ..lineTo(collar.dx - nx * r * 0.24, collar.dy - ny * r * 0.24)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarPearl);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarGold, 1.5, round: true);
        Iso3D.drawLineRound(canvas, collar, tipPt, _solarCyan, 2.0);
        Iso3D.fillCircle(canvas, tipPt, 1.9, Colors.white);
      }

      void drawRearSpike() {
        Iso3D.drawLineRound(canvas, pommelPt, rearRingPt, _solarGold, 3.0);
        Iso3D.drawLineRound(canvas, pommelPt, rearRingPt, _solarPearl, 1.4);
      }

      // Back-to-front longitudinal sorting along `yaw` (`s >= 0` => rear is far, spearhead is near!)
      if (s >= 0.0) {
        drawRearSpike();
        drawSteppedGyroRing(
          rearRingPt,
          r * 0.66,
          -0.42 + 0.16 * math.sin(visualTime * 2.0),
          _solarGold,
          1.5,
        );
      } else {
        drawBarbedPyramidalSpearhead();
        drawSteppedGyroRing(
          frontRingPt,
          r * 0.86,
          0.46 + 0.18 * math.sin(visualTime + 1.1),
          _solarGold,
          1.7,
        );
      }

      // Axial golden-platinum shaft + central largest gyroscopic ring + glowing cyan singularity (`09`)
      Iso3D.drawLineRound(canvas, rearRingPt, frontRingPt, _solarGold, 3.4);
      Iso3D.drawLineRound(canvas, rearRingPt, frontRingPt, _solarPearl, 1.5);
      drawSteppedGyroRing(
        midRingPt,
        r * 1.38,
        -0.36 + 0.20 * math.sin(visualTime),
        _solarGold,
        2.2,
      );
      Iso3D.fillCircle(
        canvas,
        midRingPt,
        r * 0.26,
        Iso3D.withAlpha(_solarCyan, 0.56),
      );
      Iso3D.fillCircle(canvas, midRingPt, r * 0.13, Colors.white);

      if (s >= 0.0) {
        drawSteppedGyroRing(
          frontRingPt,
          r * 0.86,
          0.46 + 0.18 * math.sin(visualTime + 1.1),
          _solarGold,
          1.7,
        );
        drawBarbedPyramidalSpearhead();
      } else {
        drawSteppedGyroRing(
          rearRingPt,
          r * 0.66,
          -0.42 + 0.16 * math.sin(visualTime * 2.0),
          _solarGold,
          1.5,
        );
        drawRearSpike();
      }
      return;
    }

    if (faction == FactionId.axiomMachine) {
      // `ult_axiom` — Canhão de Horizonte "Kronos-Null" Standalone (`09_ult_axiom_canhao_kronos_null.png`):
      // 3 thick intersecting beveled cyan-chrome gyroscopic gimbal rings in 3D precession
      // (`dpGimbalTiltA/B/C`) around a luminous quantum singularity sphere with horizontal
      // Event-Horizon flare rays!
      final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
      final zMid = hover + r * 0.56;
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);
      final tilts = <double>[
        AxiomSkeletalRig.dpGimbalTiltA[pIdx],
        AxiomSkeletalRig.dpGimbalTiltB[pIdx],
        AxiomSkeletalRig.dpGimbalTiltC[pIdx],
      ];

      // Horizontal Event-Horizon lens-flare rays (`09_ult_axiom_canhao_kronos_null.png`)
      Iso3D.drawLineRound(
        canvas,
        Offset(centerScreen.dx - r * 1.48, centerScreen.dy),
        Offset(centerScreen.dx + r * 1.48, centerScreen.dy),
        Iso3D.withAlpha(_axiomQuantumCyan, 0.48),
        3.4,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset(centerScreen.dx - r * 1.18, centerScreen.dy),
        Offset(centerScreen.dx + r * 1.18, centerScreen.dy),
        Colors.white,
        1.2,
      );

      // Back halves / inner rings + central quantum singularity sphere + front beveled rings
      for (var k = 0; k < 2; k++) {
        canvas.save();
        canvas.translate(centerScreen.dx, centerScreen.dy);
        canvas.rotate(tilts[k] + (k == 0 ? 1.08 : -0.95));
        final w = r * (1.36 - k * 0.14);
        final h = w * 0.54;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          _axiomAbyss,
          4.4,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          k == 0 ? _axiomMirror : _axiomGlow,
          2.5,
        );
        canvas.restore();
      }

      // Central speckled blue-cyan quantum singularity sphere + white event-horizon flare
      Iso3D.fillCircle(
        canvas,
        centerScreen,
        r * 0.44,
        Iso3D.withAlpha(_axiomQuantumCyan, 0.28),
      );
      Iso3D.drawDome3D(
        canvas,
        cx: centerScreen.dx,
        cy: centerScreen.dy + r * 0.16,
        zBase: 0,
        radius: r * 0.30,
        fullSphere: true,
        domeColor: _axiomCyan,
        collarColor: _axiomGlow,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset(centerScreen.dx - r * 0.36, centerScreen.dy + r * 0.22),
        Offset(centerScreen.dx + r * 0.36, centerScreen.dy - r * 0.22),
        Colors.white,
        1.5,
      );
      Iso3D.fillCircle(canvas, centerScreen, r * 0.11, Colors.white);

      // Outer thick equatorial cyan-chrome containment ring (`09_ult_axiom_canhao_kronos_null.png`)
      canvas.save();
      canvas.translate(centerScreen.dx, centerScreen.dy);
      canvas.rotate(tilts[2] * 0.22);
      final eqRect = Rect.fromCenter(
        center: Offset.zero,
        width: r * 1.66,
        height: r * 1.66 * Iso3D.tiltY * 0.72,
      );
      Iso3D.strokeOval(canvas, eqRect, _axiomAbyss, 5.2);
      Iso3D.strokeOval(canvas, eqRect, _axiomQuantumCyan, 3.2);
      Iso3D.strokeOval(canvas, eqRect.deflate(1.2), _axiomMirror, 1.1);
      canvas.restore();
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `ult_cyborg` — Alabarda Termo-Cinética "Ragnarok-Prime" (`09_ult_cyborg_alabarda_ragnarok_prime.png`):
      // Driven by `CyborgKinematicDpTable` (`O(1)`): segmented shaft oriented in `yaw`,
      // 2 circular incandescent orange-fire gyroscopic rings (front & rear collars),
      // giant hollow-cutout crescent blade + incandescent forward spearhead, and conical rear butt-spike!
      final phaseQ = CyborgKinematicDpTable.quantizePhase(visualTime);
      final zMid = hover +
          r *
              CyborgKinematicDpTable.boneGz(
                CyborgRigId.ragnarokPolearm,
                phaseQ,
                CyborgKinematicDpTable.bUltShaftCore,
              );
      final c = math.cos(yaw);
      final s = math.sin(yaw);

      final buttPt = Iso3D.project(cx, cy, -r * 0.88, 0, zMid - r * 0.14, c, s);
      final rearRingPt =
          Iso3D.project(cx, cy, -r * 0.42, 0, zMid - r * 0.06, c, s);
      final frontRingPt =
          Iso3D.project(cx, cy, r * 0.38, 0, zMid + r * 0.06, c, s);
      final bladeBasePt =
          Iso3D.project(cx, cy, r * 0.54, 0, zMid + r * 0.09, c, s);
      final spearTipPt =
          Iso3D.project(cx, cy, r * 1.18, 0, zMid + r * 0.20, c, s);
      final crescentApexPt =
          Iso3D.project(cx, cy, r * 0.82, 0, zMid + r * 0.64, c, s);
      final crescentBellyPt =
          Iso3D.project(cx, cy, r * 1.06, 0, zMid - r * 0.14, c, s);
      final crescentHeelPt =
          Iso3D.project(cx, cy, r * 0.54, 0, zMid - r * 0.34, c, s);
      final backFlukePt =
          Iso3D.project(cx, cy, r * 0.68, 0, zMid + r * 0.40, c, s);

      CyborgSkeletalRig3D.drawRagnarokPrimePolearm3D(
        canvas,
        buttPt: buttPt,
        rearRingPt: rearRingPt,
        frontRingPt: frontRingPt,
        bladeBasePt: bladeBasePt,
        spearTipPt: spearTipPt,
        crescentApexPt: crescentApexPt,
        crescentBellyPt: crescentBellyPt,
        crescentHeelPt: crescentHeelPt,
        backFlukePt: backFlukePt,
        headInFront: s >= 0.0,
        scale: (r / 17.5).clamp(0.80, 1.35),
      );
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `ult_alien` — Cetro de Quasar "Estrela de Veyr" (`09_ult_alien_cetro_de_quasar_estrela_de_veyr.png`):
      // Diagonal chrome-violet staff shaft with conical bottom spike, inclined median nodal ring,
      // crescent cradle, 3 nested rotating DP gyroscopic rings surrounding the blazing stellar
      // singularity & 3 focused conical emitter spikes!
      const arch = AstralRigArchetype.quasarScepter;
      final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final corePt = _projectAstralDpJoint(
        cx,
        cy,
        r,
        hover,
        arch,
        phaseQ,
        AstralSkeletalKinematicsDp.ultCoreSingularity,
        c,
        s,
      );
      final pommelPt = _projectAstralDpJoint(
        cx,
        cy,
        r,
        hover,
        arch,
        phaseQ,
        AstralSkeletalKinematicsDp.ultConicalPommel,
        c,
        s,
      );
      final nodeRingPt = _projectAstralDpJoint(
        cx,
        cy,
        r,
        hover,
        arch,
        phaseQ,
        AstralSkeletalKinematicsDp.ultMedianNodeRing,
        c,
        s,
      );
      final cradlePt = _projectAstralDpJoint(
        cx,
        cy,
        r,
        hover,
        arch,
        phaseQ,
        AstralSkeletalKinematicsDp.ultCrescentCradle,
        c,
        s,
      );

      final dxAxis = corePt.dx - pommelPt.dx;
      final dyAxis = corePt.dy - pommelPt.dy;
      final axisLen = math.sqrt(dxAxis * dxAxis + dyAxis * dyAxis);
      final ux = axisLen > 1e-4 ? dxAxis / axisLen : 0.7;
      final uy = axisLen > 1e-4 ? dyAxis / axisLen : -0.7;

      void drawShaftAndNodalRing() {
        final buttCone = Offset(pommelPt.dx - ux * r * 0.28, pommelPt.dy - uy * r * 0.28);
        Iso3D.drawLineRound(canvas, pommelPt, cradlePt, _veyrObsidian, 4.2);
        Iso3D.drawLineRound(canvas, pommelPt, cradlePt, _veyrChromeShade, 2.0);
        Iso3D.drawLineRound(canvas, pommelPt, buttCone, _veyrChrome, 3.0);
        Iso3D.fillCircle(canvas, pommelPt, 2.8, _veyrChrome);
        // Inclined circular median nodal ring (`09_ult_alien`)
        canvas.save();
        canvas.translate(nodeRingPt.dx, nodeRingPt.dy);
        canvas.rotate(math.atan2(uy, ux) + math.pi * 0.5);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset.zero, width: r * 0.68, height: r * 0.26),
          _veyrChrome,
          2.1,
        );
        canvas.restore();
      }

      void drawGyroCrownAndSingularity() {
        // Soft violet singularity glow behind nested gyroscope rings
        Iso3D.fillCircle(
          canvas,
          corePt,
          r * 0.44,
          Iso3D.withAlpha(_veyrQuasarViolet, 0.36),
        );
        for (var k = 0; k < 3; k++) {
          final gBone = AstralSkeletalKinematicsDp.ultGyroOuter + k;
          final tilt = AstralSkeletalKinematicsDp.jointAtPhaseQ(
            arch,
            phaseQ,
            gBone,
            AstralSkeletalKinematicsDp.fRx,
          );
          final w = r * (1.44 - k * 0.28);
          final h = w * (k == 0 ? 0.88 : 0.48);
          canvas.save();
          canvas.translate(corePt.dx, corePt.dy);
          canvas.rotate(tilt + k * 0.72);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            k == 0
                ? _veyrChrome
                : (k == 1 ? _veyrChromeShade : _veyrWarpCyan),
            k == 0 ? 2.6 : 1.7,
          );
          canvas.restore();
        }
        // 3 focused conical emitter spikes on the outer crown (`09_ult_alien`: prominent apex + 2 lateral points)
        final apexBase = Offset(corePt.dx + ux * r * 0.68, corePt.dy + uy * r * 0.68);
        final apexTip = Offset(corePt.dx + ux * r * 1.12, corePt.dy + uy * r * 1.12);
        Iso3D.drawLineRound(canvas, apexBase, apexTip, _veyrChrome, 3.2);
        for (final pSign in const <double>[-1.0, 1.0]) {
          final latBase = Offset(
            corePt.dx - uy * pSign * r * 0.68,
            corePt.dy + ux * pSign * r * 0.68,
          );
          final latTip = Offset(
            corePt.dx - uy * pSign * r * 0.82,
            corePt.dy + ux * pSign * r * 0.82,
          );
          Iso3D.drawLineRound(canvas, latBase, latTip, _veyrChromeShade, 2.2);
        }
        // Blazing stellar singularity at the gyroscope heart
        Iso3D.fillCircle(canvas, corePt, r * 0.26, _veyrQuasarViolet);
        Iso3D.fillCircle(canvas, corePt, r * 0.16, _veyrMagenta);
        Iso3D.fillCircle(canvas, corePt, r * 0.09, Colors.white);
      }

      if (s >= 0.0) {
        drawShaftAndNodalRing();
        drawGyroCrownAndSingularity();
      } else {
        drawGyroCrownAndSingularity();
        drawShaftAndNodalRing();
      }
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `ult_gaia` — Canhão Simbiótico "Coração de Gaia" (`ult_gaia_coracao_de_gaia.png`):
      // Levitating bio-volcanic organism driven by `GaiaFeralSkeletonRig` (`symbioticHeartOrgan` DP)
      // with pulsing emerald-amber crystalline heart + rear amber bio-chamber caged by 4 curved
      // fossil-ivory rib arches & parallel twin cylindrical bone-chitin barrels!
      final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
      final dpBase = GaiaFeralSkeletonRig.poseBase(
        GaiaRigArchetype.symbioticHeartOrgan,
        isMoving: true,
        phase: phase,
      );
      final heartPulse =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chChestBreath);
      final zMid = hover + r * 0.54;
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      // Bioelectric TerraVein resonance ring
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy - (zMid - r * 0.18) * Iso3D.zScale),
          width: r * 1.56,
          height: r * 1.56 * Iso3D.tiltY * 0.68,
        ),
        Iso3D.withAlpha(_gaiaLime, 0.72),
        1.4,
      );

      void drawRibCages(double side) {
        final ribOrder = s >= 0.0
            ? const <int>[0, 1, 2, 3]
            : const <int>[3, 2, 1, 0];
        for (final idx in ribOrder) {
          final lxOff = -0.42 + idx * 0.28;
          final ribWave = GaiaFeralSkeletonRig.at(
            dpBase,
            GaiaFeralSkeletonRig.chRibWave0 + idx,
          );
          final pulse = 1.0 + ribWave * 0.85;
          final rBot = Iso3D.project(
            cx,
            cy,
            lxOff * r,
            side * r * 0.16,
            zMid - r * 0.36,
            c,
            s,
          );
          final rMid = Iso3D.project(
            cx,
            cy,
            (lxOff + 0.06) * r,
            side * r * 0.68 * pulse,
            zMid + r * 0.06,
            c,
            s,
          );
          final rTop = Iso3D.project(
            cx,
            cy,
            lxOff * r,
            side * r * 0.18,
            zMid + r * 0.50,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(rBot.dx, rBot.dy)
            ..quadraticBezierTo(rMid.dx, rMid.dy, rTop.dx, rTop.dy);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _gaiaBoneTan,
            3.0,
            round: true,
          );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _gaiaIvory,
            1.4,
            round: true,
          );
        }
      }

      void drawRearBioChamber() {
        final rearPt =
            Iso3D.project(cx, cy, -r * 0.58, 0, zMid + r * 0.10, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: rearPt.dx,
          cy: rearPt.dy,
          zBase: 0,
          radius: r * 0.26,
          fullSphere: true,
          domeColor: _gaiaMagma,
          collarColor: _gaiaLime,
        );
      }

      void drawVolcanicTwinBarrels() {
        final lRec = GaiaFeralSkeletonRig.at(
          dpBase,
          GaiaFeralSkeletonRig.chBarrelLeftRecoil,
        );
        final rRec = GaiaFeralSkeletonRig.at(
          dpBase,
          GaiaFeralSkeletonRig.chBarrelRightRecoil,
        );
        for (final side in <double>[farSide * 0.20, nearSide * 0.20]) {
          final rec = (side < 0 ? lRec : rRec) * r * 0.45;
          final bStart = Iso3D.project(
            cx,
            cy,
            r * 0.26,
            side * r,
            zMid - r * 0.02,
            c,
            s,
          );
          final bEnd = Iso3D.project(
            cx,
            cy,
            r * 1.34 - rec,
            side * r * 0.88,
            zMid - r * 0.08,
            c,
            s,
          );
          Iso3D.drawLineRound(
            canvas,
            bStart,
            bEnd,
            Iso3D.shade(_gaiaBoneTan, 0.72),
            4.8,
          );
          Iso3D.drawLineRound(canvas, bStart, bEnd, _gaiaBoneTan, 2.8);
          Iso3D.drawLineRound(
            canvas,
            bStart,
            Offset.lerp(bStart, bEnd, 0.55)!,
            _gaiaLime,
            1.1,
          );
          Iso3D.fillCircle(canvas, bEnd, 2.7, _gaiaCarapaceDark);
          Iso3D.fillCircle(canvas, bEnd, 1.5, _gaiaEmerald);
        }
      }

      drawRibCages(farSide);
      if (s >= 0.0) {
        drawRearBioChamber();
      } else {
        drawVolcanicTwinBarrels();
      }
      // Pulsing emerald-amber crystalline symbiotic heart (`ult_gaia_coracao_de_gaia.png`)
      Iso3D.drawDome3D(
        canvas,
        cx: cx,
        cy: cy - zMid * Iso3D.zScale,
        zBase: 0,
        radius: r * (0.42 + heartPulse * 0.60),
        fullSphere: true,
        domeColor: _gaiaMagma,
        collarColor: _gaiaLime,
      );
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: zMid,
        radius: r * 0.46,
        halfHeight: r * 0.68,
        spinAngle: yaw + visualTime,
        primary: _gaiaEmerald,
        accent: _gaiaAmber,
      );
      if (s >= 0.0) {
        drawVolcanicTwinBarrels();
      } else {
        drawRearBioChamber();
      }
      drawRibCages(nearSide);
      return;
    }

    if (faction == FactionId.phageVirus) {
      // `ult_virus` — Foice Molecular "Paciente Zero-Ω" (`09_ult_virus_foice_molecular_paciente_zero_omega.png`):
      // Levitating supreme artifact with diagonal intertwined neon-magenta & cyan-turquoise DNA double-helix
      // shaft + base-pair rungs, inclined elliptical cyan/magenta orbital containment rings, forked crystalline
      // upper crest, and immense curved crescent magenta-cyan plasma blade with internal DNA webbing & white-cyan edge!
      final zMid = hover + r * 0.56;
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);
      final c = math.cos(yaw);
      final s = math.sin(yaw);

      // Wide outer horizontal-tilted cyan-magenta orbital ring
      canvas.save();
      canvas.translate(centerScreen.dx, centerScreen.dy);
      canvas.rotate(-0.18);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 1.92,
          height: r * 0.72,
        ),
        Iso3D.withAlpha(_phageTurquoise, 0.46),
        1.5,
      );
      canvas.restore();

      final butt = Iso3D.project(
        cx,
        cy,
        -r * 1.08,
        r * 0.24,
        zMid + r * 0.48,
        c,
        s,
      );
      final headHub = Iso3D.project(
        cx,
        cy,
        r * 0.78,
        -r * 0.28,
        zMid - r * 0.16,
        c,
        s,
      );
      final hornBack = Iso3D.project(
        cx,
        cy,
        r * 0.56,
        -r * 0.72,
        zMid + r * 0.14,
        c,
        s,
      );
      final bladeApex = Iso3D.project(
        cx,
        cy,
        r * 1.26,
        -r * 0.34,
        zMid - r * 0.36,
        c,
        s,
      );
      final bladeBeak = Iso3D.project(
        cx,
        cy,
        r * 1.54,
        r * 0.52,
        zMid - r * 0.42,
        c,
        s,
      );
      final innerArc = Iso3D.project(
        cx,
        cy,
        r * 0.96,
        -r * 0.04,
        zMid - r * 0.18,
        c,
        s,
      );

      // Forked crystalline upper-rear crest (`09_ult_virus.png`)
      final crestA = Iso3D.project(
        cx,
        cy,
        -r * 1.28,
        r * 0.08,
        zMid + r * 0.64,
        c,
        s,
      );
      final crestB = Iso3D.project(
        cx,
        cy,
        -r * 1.22,
        r * 0.44,
        zMid + r * 0.46,
        c,
        s,
      );

      void drawCrescentBlade() {
        Iso3D.scratchPath
          ..reset()
          ..moveTo(hornBack.dx, hornBack.dy)
          ..quadraticBezierTo(
            bladeApex.dx,
            bladeApex.dy,
            bladeBeak.dx,
            bladeBeak.dy,
          )
          ..quadraticBezierTo(
            innerArc.dx,
            innerArc.dy,
            hornBack.dx,
            hornBack.dy,
          )
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(_phageMagenta, 0.78),
        );
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _phageTurquoise,
          1.9,
          round: true,
        );

        // Internal helical base-pair webbing inside crescent heel
        for (final bt in const <double>[0.24, 0.48, 0.72]) {
          final inv = 1.0 - bt;
          final ox = inv * inv * hornBack.dx +
              2.0 * inv * bt * bladeApex.dx +
              bt * bt * bladeBeak.dx;
          final oy = inv * inv * hornBack.dy +
              2.0 * inv * bt * bladeApex.dy +
              bt * bt * bladeBeak.dy;
          final ix = headHub.dx + (ox - headHub.dx) * 0.52;
          final iy = headHub.dy + (oy - headHub.dy) * 0.52;
          Iso3D.drawLineRound(
            canvas,
            Offset(ix, iy),
            Offset(ox, oy),
            Iso3D.withAlpha(_phageCyanCore, 0.84),
            1.1,
          );
        }

        // Incandescent cyan-white outer atomic cleavage edge
        Iso3D.scratchPath
          ..reset()
          ..moveTo(hornBack.dx, hornBack.dy)
          ..quadraticBezierTo(
            bladeApex.dx,
            bladeApex.dy,
            bladeBeak.dx,
            bladeBeak.dy,
          );
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _phageTurquoise,
          2.8,
          round: true,
        );
        Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 1.2, round: true);
        Iso3D.fillCircle(canvas, hornBack, 1.7, _phageCyanCore);
        Iso3D.fillCircle(canvas, bladeBeak, 2.0, Colors.white);
      }

      if (s < 0.0) drawCrescentBlade();

      // Forked upper crystal tail prongs
      Iso3D.drawLineRound(canvas, butt, crestA, _phageNeonPink, 2.1);
      Iso3D.drawLineRound(canvas, butt, crestB, _phageTurquoise, 2.1);
      Iso3D.drawLineRound(canvas, crestA, crestB, _phageCyanCore, 1.1);

      // 2 perpendicular orbital containment rings encircling the double-helix shaft (`09_ult_virus.png`)
      final dxS = headHub.dx - butt.dx;
      final dyS = headHub.dy - butt.dy;
      final shaftAng = math.atan2(dyS, dxS);
      for (var rIdx = 0; rIdx < 2; rIdx++) {
        final rt = rIdx == 0 ? 0.34 : 0.72;
        final rc = Offset(butt.dx + dxS * rt, butt.dy + dyS * rt);
        canvas.save();
        canvas.translate(rc.dx, rc.dy);
        canvas.rotate(shaftAng + math.pi * 0.5);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.92,
            height: r * 0.44,
          ),
          Iso3D.withAlpha(rIdx == 0 ? _phageTurquoise : _phageNeonPink, 0.86),
          1.7,
        );
        canvas.restore();
      }

      // Open intertwined DNA Double-Helix shaft (`8` segments + glowing base-pair rungs!)
      final lenS = math.sqrt(dxS * dxS + dyS * dyS);
      final nxS = lenS > 0.5 ? -dyS / lenS : 0.0;
      final nyS = lenS > 0.5 ? dxS / lenS : 1.0;
      const segs = 8;
      for (var seg = 0; seg < segs; seg++) {
        final t0 = seg / segs;
        final t1 = (seg + 1) / segs;
        final amp = r * 0.22;
        final w0 = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.helixSin,
              visualTime * 2.0 + t0 * math.pi * 3.2,
            ) *
            amp;
        final w1 = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.helixSin,
              visualTime * 2.0 + t1 * math.pi * 3.2,
            ) *
            amp;
        final p0x = butt.dx + dxS * t0;
        final p0y = butt.dy + dyS * t0;
        final p1x = butt.dx + dxS * t1;
        final p1y = butt.dy + dyS * t1;

        final a0 = Offset(p0x + nxS * w0, p0y + nyS * w0);
        final a1 = Offset(p1x + nxS * w1, p1y + nyS * w1);
        final b0 = Offset(p0x - nxS * w0, p0y - nyS * w0);
        final b1 = Offset(p1x - nxS * w1, p1y - nyS * w1);

        // Nucleotide base-pair rung (`|||`)
        Iso3D.drawLineRound(
          canvas,
          a0,
          b0,
          Iso3D.withAlpha(_phageCyanCore, 0.80),
          1.2,
        );
        Iso3D.drawLineRound(canvas, a0, a1, _phageNeonPink, 2.2);
        Iso3D.drawLineRound(canvas, b0, b1, _phageTurquoise, 2.1);
      }

      if (s >= 0.0) drawCrescentBlade();
      return;
    }

    Iso3D.drawCrystalOctahedron3D(
      canvas,
      cx: cx,
      cy: cy,
      zCenter: hover + r * 0.5,
      radius: r * 0.55,
      halfHeight: r * 0.75,
      spinAngle: yaw + visualTime * 0.5,
      primary: primary,
      accent: accent,
    );
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final p0 = Iso3D.project(cx, cy, -r * 1.1, 0, hover + r * 0.5, c, s);
    final p1 = Iso3D.project(cx, cy, r * 1.3, 0, hover + r * 0.65, c, s);
    Iso3D.drawLineRound(canvas, p0, p1, accent, 4.2);
    Iso3D.fillCircle(canvas, p1, 4.5, Colors.white);
  }
}
