import 'dart:math' as math;
import 'dart:typed_data';

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Procedural Isometric/Dimetric 3D Modeler for all Sovereign Heroes, Constructors,
/// Unique Mounts, Monsters/Viruses, Heavy Siege Tanks/Mechs, Air Supremacy Ships,
/// and Ultimate Weapons in TERRAVEIN: SOVEREIGNS OF 3021.
/// Strictly Zero-GC per frame via `Iso3D` pre-allocated paints, paths & cached shaders.
class Units3DModels {
  static const Color _solarPearl = Color(0xFFF8FAFC);
  static const Color _solarPlatinum = Color(0xFFE2E8F0);
  static const Color _solarPlatinumShade = Color(0xFFCBD5E1);
  static const Color _solarGold = Color(0xFFFACC15);
  static const Color _solarCyan = Color(0xFF00E5FF);
  static const Color _solarCore = Color(0xFFFEF08A);

  static const Color _axiomAbyss = Color(0xFF0F172A);
  static const Color _axiomTitanium = Color(0xFF1E293B);
  static const Color _axiomSlate = Color(0xFF334155);
  static const Color _axiomChrome = Color(0xFFCBD5E1);
  static const Color _axiomMirror = Color(0xFFF8FAFC);
  static const Color _axiomCyan = Color(0xFF38BDF8);
  static const Color _axiomGlow = Color(0xFF67E8F9);
  static const Color _axiomOpticRed = Color(0xFFEF4444);
  static const Color _axiomHullDark = _axiomTitanium;
  static const Color _axiomHullMid = _axiomSlate;
  static const Color _axiomSilver = _axiomMirror;
  static const Color _axiomLaser = _axiomGlow;
  static const Color _axiomAmberWarn = _solarGold;

  static const Color _gaiaEmerald = Color(0xFF10B981);
  static const Color _gaiaLime = Color(0xFF84CC16);
  static const Color _gaiaCarapaceDark = Color(0xFF064E3B);
  static const Color _gaiaCarapaceMid = Color(0xFF065F46);
  static const Color _gaiaIvory = Color(0xFFECFDF5);
  static const Color _gaiaBoneTan = Color(0xFFD6CEBA);
  static const Color _gaiaAmber = Color(0xFFFACC15);
  static const Color _gaiaMagma = Color(0xFFFB923C);
  static const Color _gaiaSynapseCyan = Color(0xFF00E5FF);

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
  static const Color _phageObsidian = Color(0xFF1A091E);
  static const Color _phageAbyss = Color(0xFF31102F);
  static const Color _phageChitin = Color(0xFF4A1D46);
  static const Color _phageMagenta = Color(0xFFEC4899);
  static const Color _phageRoseCore = Color(0xFFF9A8D4);
  static const Color _phageTeal = Color(0xFF14B8A6);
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
  }) {
    if (radius <= 0.05) return;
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
                faction == FactionId.phageVirus));
    final slotPhase = seedSlot & 3;
    // Staggered fractional phase prevents all 170+ units from missing cache on the same frame!
    final animQ = (isMoving || animatesIdle || hpRatio < 0.60)
        ? (((visualTime * 5.0 + slotPhase * 4.25).floor()) & 15)
        : slotPhase;

    final flags = (isMoving ? 1 : 0) |
        (heroMounted ? 2 : 0) |
        (heroHasUltimate ? 4 : 0) |
        ((abilityReady && spec.isCommander) ? 8 : 0) |
        (drawGroundShadow ? 16 : 0);
    final shieldQ = shieldRatio <= 0.05
        ? 0
        : (shieldRatio < 0.50 ? 1 : 2);
    final dmgQ = hpRatio >= 0.60 ? 0 : (hpRatio >= 0.30 ? 1 : 2);

    final packedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(spec.id),
      radiusPx: radiusPx,
      yawQ: yawQ,
      turretQ: turretQ,
      animQ: animQ,
      flags: flags,
      shieldQ: shieldQ,
      dmgQ: dmgQ,
      slotPhase: slotPhase,
      paletteCode: Iso3D.internPalette(faction.index, primary, accent),
    );
    if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) return;

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    final qYaw = yawQ * 2.0 * math.pi / 32.0;
    final qTurretYaw = hasTurret ? (turretQ * 2.0 * math.pi / 32.0) : qYaw;
    final qShieldRatio = shieldQ == 0 ? 0.0 : (shieldQ == 1 ? 0.38 : 0.88);
    final qHpRatio = dmgQ == 0 ? 1.0 : (dmgQ == 1 ? 0.45 : 0.15);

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
  }) {
    const cx = 0.0;
    const cy = 0.0;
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

    if (spec.isCommander) {
      _renderSovereignHero3D(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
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
      );
    } else if (spec.isHarvester) {
      _renderConstructor3D(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
      );
    } else if (spec.isMount) {
      _renderMount3D(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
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
        cx: cx,
        cy: cy,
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
        cx: cx,
        cy: cy,
        r: radius,
        yaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        drawGroundShadow: drawGroundShadow,
      );
    } else {
      _renderHeavyTankOrMech3D(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        r: radius,
        yaw: yaw,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        walkPhase: walkPhase,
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
  }

  /// Renders multi-wheel axles (`Gatherer` 8-wheel / 6-wheel trucks) or armored tank tracks.
  static void _drawWheelsOrTracks3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double halfLen,
    required double halfWid,
    required int wheelPairs,
    required bool isTracked,
    Color hubColor = const Color(0xFF94A3B8),
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    if (isTracked) {
      for (final side in <double>[-halfWid, halfWid]) {
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: 0,
          by: side,
          zBottom: 0,
          zTop: halfWid * 0.42,
          halfLenX: halfLen * 1.04,
          halfWidY: halfWid * 0.24,
          baseColor: const Color(0xFF18181B),
          topColor: const Color(0xFF3F3F46),
        );
      }
      return;
    }

    for (var p = 0; p < wheelPairs; p++) {
      final t = wheelPairs == 1 ? 0.0 : (p / (wheelPairs - 1)) * 2.0 - 1.0;
      final wx = t * halfLen * 0.78;
      for (final side in <double>[-halfWid * 1.02, halfWid * 1.02]) {
        final pt = Iso3D.project(cx, cy, wx, side, 2.2, c, s);
        Iso3D.fillCircle(canvas, pt, 3.0, const Color(0xFF09090B));
        Iso3D.fillCircle(canvas, pt, 1.3, hubColor);
      }
    }
  }

  static void _drawSolarGriffinTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required Color accent,
    required double c,
    required double s,
  }) {
    final tailRoot = Iso3D.project(cx, cy, -r * 0.92, 0, alt + r * 0.20, c, s);
    final tailLeft =
        Iso3D.project(cx, cy, -r * 1.62, -r * 0.44, alt + r * 0.14, c, s);
    final tailMid =
        Iso3D.project(cx, cy, -r * 1.76, 0, alt + r * 0.22, c, s);
    final tailRight =
        Iso3D.project(cx, cy, -r * 1.62, r * 0.44, alt + r * 0.14, c, s);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(tailRoot.dx, tailRoot.dy)
      ..lineTo(tailLeft.dx, tailLeft.dy)
      ..lineTo(tailMid.dx, tailMid.dy)
      ..lineTo(tailRight.dx, tailRight.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_solarCyan, 0.72),
    );
    Iso3D.drawLineRound(canvas, tailRoot, tailMid, Colors.white, 1.8);
    Iso3D.drawLineRound(canvas, tailRoot, tailLeft, accent, 1.3);
    Iso3D.drawLineRound(canvas, tailRoot, tailRight, accent, 1.3);
  }

  static void _drawSolarGriffinHeadNeck3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double c,
    required double s,
  }) {
    final neckBase =
        Iso3D.project(cx, cy, r * 0.64, 0, alt + r * 0.36, c, s);
    final headPt =
        Iso3D.project(cx, cy, r * 1.06, 0, alt + r * 0.62, c, s);
    Iso3D.drawLineRound(canvas, neckBase, headPt, _solarPearl, 4.4);
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.26,
      fullSphere: true,
      domeColor: _solarPearl,
      collarColor: _solarGold,
    );
    final crestTip =
        Iso3D.project(cx, cy, r * 0.78, 0, alt + r * 0.90, c, s);
    Iso3D.drawLineRound(canvas, headPt, crestTip, _solarGold, 2.2);
    final beakTip =
        Iso3D.project(cx, cy, r * 1.48, 0, alt + r * 0.54, c, s);
    Iso3D.drawLineRound(canvas, headPt, beakTip, _solarGold, 2.6);
    Iso3D.fillCircle(canvas, beakTip, 1.6, _solarCore);
    if (s >= -0.25) {
      for (final side in const <double>[-0.14, 0.14]) {
        final eye = Iso3D.project(
          cx,
          cy,
          r * 1.14,
          side * r,
          alt + r * 0.66,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eye, 1.3, _solarCyan);
      }
    }
  }

  static void _drawSolarGriffinFlank3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double side,
    required double flapPrimary,
    required double flapSecondary,
    required Color secWingCol,
    required Color priWingCol,
    required double c,
    required double s,
  }) {
    // Tucked golden aquiline/leonine talons on this flank
    for (var legIdx = 0; legIdx < 2; legIdx++) {
      final lx = legIdx == 0 ? -r * 0.46 : r * 0.42;
      final ly = side * 0.36;
      final hip = Iso3D.project(cx, cy, lx, ly * r, alt + r * 0.08, c, s);
      final claw = Iso3D.project(
        cx,
        cy,
        lx - r * 0.14,
        ly * r * 1.15,
        alt - r * 0.16,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hip, claw, _solarGold, 2.1);
      Iso3D.fillCircle(canvas, claw, 1.6, _solarCore);
    }

    // Secondary inner stabilizer photonic wing (cyan coherent light)
    final sRoot = Iso3D.project(
      cx,
      cy,
      -r * 0.18,
      side * r * 0.28,
      alt + r * 0.28,
      c,
      s,
    );
    final sTip = Iso3D.project(
      cx,
      cy,
      -r * 0.72,
      side * r * 1.24,
      alt + r * 0.56 + flapSecondary,
      c,
      s,
    );
    final sTrail = Iso3D.project(
      cx,
      cy,
      -r * 1.06,
      side * r * 0.52,
      alt + r * 0.22 + flapSecondary * 0.35,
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
    Iso3D.drawLineRound(canvas, sRoot, sTip, Colors.white, 1.2);

    // Primary wide-span feathered photonic wing (helioprism gold + white spar)
    final wRoot = Iso3D.project(
      cx,
      cy,
      r * 0.26,
      side * r * 0.30,
      alt + r * 0.36,
      c,
      s,
    );
    final wElbow = Iso3D.project(
      cx,
      cy,
      r * 0.10,
      side * r * 0.96,
      alt + r * 0.70 + flapPrimary * 0.65,
      c,
      s,
    );
    final wTip = Iso3D.project(
      cx,
      cy,
      -r * 0.38,
      side * r * 1.72,
      alt + r * 0.86 + flapPrimary,
      c,
      s,
    );
    final wFeather = Iso3D.project(
      cx,
      cy,
      -r * 0.68,
      side * r * 1.18,
      alt + r * 0.52 + flapPrimary * 0.65,
      c,
      s,
    );
    final wTrail = Iso3D.project(
      cx,
      cy,
      -r * 0.42,
      side * r * 0.42,
      alt + r * 0.28,
      c,
      s,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(wRoot.dx, wRoot.dy)
      ..lineTo(wElbow.dx, wElbow.dy)
      ..lineTo(wTip.dx, wTip.dy)
      ..lineTo(wFeather.dx, wFeather.dy)
      ..lineTo(wTrail.dx, wTrail.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, priWingCol);
    Iso3D.drawLineRound(canvas, wRoot, wElbow, _solarPearl, 2.2);
    Iso3D.drawLineRound(canvas, wElbow, wTip, Colors.white, 1.8);
    Iso3D.fillCircle(canvas, wTip, 1.7, _solarCyan);
  }

  /// Shared bespoke 3D sculpture of `mnt_solar` (*Grifo Fotônico Aether-IX*),
  /// depth-sorted across 360° yaw (`sin(yaw)` & `cos(yaw)`) both standalone and beneath Aurélio Vance!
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
    final flapPrimary = math.sin(visualTime * 2.0) * r * 0.48;
    final flapSecondary = math.sin(visualTime * 2.0 - 0.65) * r * 0.34;
    final secWingCol = Iso3D.withAlpha(_solarCyan, 0.74);
    final priWingCol = Iso3D.withAlpha(_solarGold, 0.86);

    // Back-to-front longitudinal ordering (`s >= 0` => tail is far, head is near)
    if (s >= 0.0) {
      _drawSolarGriffinTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        accent: accent,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawSolarGriffinHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        c: c,
        s: s,
      );
    }

    // Far-side talons & dual-layer photonic wings (behind Griffin torso)
    _drawSolarGriffinFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: farSide,
      flapPrimary: flapPrimary,
      flapSecondary: flapSecondary,
      secWingCol: secWingCol,
      priWingCol: priWingCol,
      c: c,
      s: s,
    );

    // Faceted pearl-platinum leonine-aquiline torso + armored solar breastplate
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.18,
      zBottom: alt,
      zTop: alt + r * 0.44,
      halfLenX: r * 0.78,
      halfWidY: r * 0.42,
      topTaper: 0.78,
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
      stretchX: 1.45,
      stretchY: 0.88,
      wallColor: _solarPearl,
      roofColor: Colors.white,
      rimColor: primary,
    );

    if (!ridden) {
      // Sculpted dorsal photonic saddle crest when flying standalone
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.68,
        radius: r * 0.22,
        halfHeight: r * 0.28,
        spinAngle: yaw + visualTime,
        primary: _solarCyan,
        accent: _solarGold,
      );
    }

    // Near-side talons & dual-layer photonic wings (in front of Griffin torso)
    _drawSolarGriffinFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: nearSide,
      flapPrimary: flapPrimary,
      flapSecondary: flapSecondary,
      secWingCol: secWingCol,
      priWingCol: priWingCol,
      c: c,
      s: s,
    );

    if (s < 0.0) {
      _drawSolarGriffinTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        accent: accent,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawSolarGriffinHeadNeck3D(
        canvas,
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
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final capeWave = math.sin(visualTime * 2.0) * r * 0.12;
    final capeCol = Iso3D.withAlpha(_solarCyan, 0.54);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final cTopIn = Iso3D.project(
        cx,
        cy,
        -r * 0.28,
        side * r * 0.14,
        torsoZ1 - r * 0.08,
        c,
        s,
      );
      final cTopOut = Iso3D.project(
        cx,
        cy,
        -r * 0.32,
        side * r * 0.52,
        torsoZ1 - r * 0.12,
        c,
        s,
      );
      final cBotOut = Iso3D.project(
        cx,
        cy,
        -r * 1.08,
        side * r * 0.68 + capeWave * side,
        torsoZ0 - r * 0.22,
        c,
        s,
      );
      final cBotIn = Iso3D.project(
        cx,
        cy,
        -r * 0.96,
        side * r * 0.16,
        torsoZ0 - r * 0.18,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(cTopIn.dx, cTopIn.dy)
        ..lineTo(cTopOut.dx, cTopOut.dy)
        ..lineTo(cBotOut.dx, cBotOut.dy)
        ..lineTo(cBotIn.dx, cBotIn.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, capeCol);
      Iso3D.drawLineRound(canvas, cTopOut, cBotOut, _solarGold, 1.1);
    }
  }

  static void _drawSolarArchonLimbSide3D(
    Canvas canvas, {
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
    // Stepped helioprism gold shoulder pauldron + vertical photonic emitter
    final pSide = side * 0.72;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: 0,
      by: pSide * r,
      zBottom: torsoZ1 - r * 0.26,
      zTop: torsoZ1 + r * 0.10,
      halfLenX: r * 0.34,
      halfWidY: r * 0.25,
      topTaper: 0.84,
      baseColor: _solarGold,
      topColor: _solarCore,
      rimColor: Colors.white,
    );
    final finBase = Iso3D.project(
      cx,
      cy,
      -r * 0.06,
      pSide * r * 1.04,
      torsoZ1 + r * 0.08,
      c,
      s,
    );
    final finTip = Iso3D.project(
      cx,
      cy,
      -r * 0.16,
      pSide * r * 1.12,
      torsoZ1 + r * 0.44,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, finBase, finTip, _solarGold, 2.2);
    Iso3D.fillCircle(canvas, finTip, 1.5, _solarCyan);

    if (side < 0.0) {
      // Left articulated arm + refractor gauntlet
      final lShoulder = Iso3D.project(
        cx,
        cy,
        r * 0.04,
        -r * 0.74,
        torsoZ1 - r * 0.18,
        c,
        s,
      );
      final lGauntlet = Iso3D.project(
        cx,
        cy,
        r * 0.46,
        -r * 0.78,
        torsoZ0 + r * 0.34,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, lShoulder, lGauntlet, _solarPlatinum, 2.8);
      Iso3D.fillCircle(canvas, lGauntlet, 2.3, _solarGold);
      Iso3D.fillCircle(canvas, lGauntlet, 1.3, _solarCyan);
      return;
    }

    // Right articulated arm + refractor gauntlet + Wielded Weapon (`Alvorada-Ω` when `hasUlt`)
    final rShoulder = Iso3D.project(
      cx,
      cy,
      r * 0.04,
      r * 0.74,
      torsoZ1 - r * 0.18,
      c,
      s,
    );
    final rGauntlet = Iso3D.project(
      cx,
      cy,
      r * 0.44,
      r * 0.76,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rShoulder, rGauntlet, _solarPlatinum, 2.8);
    Iso3D.fillCircle(canvas, rGauntlet, 2.4, _solarGold);

    if (hasUlt) {
      final shaftButt = Iso3D.project(
        cx,
        cy,
        -r * 0.58,
        r * 0.86,
        torsoZ0 + r * 0.20,
        c,
        s,
      );
      final guardPt = Iso3D.project(
        cx,
        cy,
        r * 0.92,
        r * 0.68,
        torsoZ0 + r * 0.56,
        c,
        s,
      );
      final crystalPt = Iso3D.project(
        cx,
        cy,
        r * 1.38,
        r * 0.62,
        torsoZ0 + r * 0.68,
        c,
        s,
      );
      final bladeTip = Iso3D.project(
        cx,
        cy,
        r * 2.28,
        r * 0.52,
        torsoZ0 + r * 0.90,
        c,
        s,
      );

      void drawBladeHead() {
        Iso3D.strokeCircle(
          canvas,
          bladeTip,
          r * 0.36,
          Iso3D.withAlpha(_solarCyan, 0.72),
          1.3,
        );
        Iso3D.drawLineRound(canvas, crystalPt, bladeTip, _solarCyan, 4.6);
        Iso3D.drawLineRound(canvas, crystalPt, bladeTip, _solarCore, 2.4);
        Iso3D.fillCircle(canvas, bladeTip, 3.4, _solarCyan);
        Iso3D.fillCircle(canvas, bladeTip, 1.9, Colors.white);
      }

      if (s < 0.0) drawBladeHead();

      // Twin-helix platinum & helioprism-gold shaft + annular `Ω` ring guard
      Iso3D.drawLineRound(canvas, shaftButt, crystalPt, _solarGold, 3.8);
      Iso3D.drawLineRound(canvas, shaftButt, crystalPt, _solarPearl, 1.7);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: guardPt,
          width: r * 0.54,
          height: r * 0.38,
        ),
        _solarGold,
        1.8,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: guardPt,
          width: r * 0.36,
          height: r * 0.24,
        ),
        _solarCyan,
        1.1,
      );
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: crystalPt.dx,
        cy: crystalPt.dy,
        zCenter: 0,
        radius: r * 0.24,
        halfHeight: r * 0.30,
        spinAngle: yaw + visualTime,
        primary: _solarCyan,
        accent: _solarGold,
      );

      if (s >= 0.0) drawBladeHead();
    } else {
      final focusTip = Iso3D.project(
        cx,
        cy,
        r * 0.86,
        r * 0.72,
        torsoZ0 + r * 0.46,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, rGauntlet, focusTip, _solarCyan, 2.2);
      Iso3D.fillCircle(canvas, focusTip, 1.8, Colors.white);
    }
  }

  /// Bespoke 3D volumetric model for **Character 1 — Aurélio Vance** (`hero_solar`):
  /// 1) Grounded Archon with pearl-gold greaves, bipartite photonic cape, cyan sternum prism,
  ///    stepped emitter pauldrons, refractor gauntlets, open-visored Archon helm & levitating Noospheric Crown;
  /// 2) Anatomically coupled onto the 4-winged *Grifo Fotônico Aether-IX* (`mounted == true`);
  /// 3) Wielding the twin-helix *Lança Orbital "Alvorada-Ω"* (`hasUlt == true`), depth-sorted across 360° yaw!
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
      // Anatomical rider thigh/greave coupling gripping the Griffin's saddle flanks (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hip = Iso3D.project(
          cx,
          cy,
          -r * 0.04,
          side * r * 0.32,
          baseAlt + r * 0.36,
          c,
          s,
        );
        final stirrup = Iso3D.project(
          cx,
          cy,
          r * 0.18,
          side * r * 0.52,
          baseAlt + r * 0.12,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hip, stirrup, _solarPlatinum, 2.8);
        Iso3D.fillCircle(canvas, stirrup, 1.8, _solarGold);
      }
      if (s >= 0.0) {
        _drawSolarGriffinHeadNeck3D(
          canvas,
          cx: cx,
          cy: cy,
          r: griffinR,
          alt: griffinAlt,
          c: c,
          s: s,
        );
      }
    } else {
      // State 1 (Solo): Articulated pearl-platinum & helioprism-gold greaves (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final stride =
            math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.30;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: 0,
          hipLy: side * r * 0.28,
          hipLz: r * 0.44,
          footLx: stride,
          footLy: side * r * 0.32,
          kneeLiftZ: r * 0.16,
          femurColor: _solarPlatinum,
          tibiaColor: _solarGold,
          jointGlow: _solarCyan,
          thickness: 3.0,
        );
      }
    }

    final torsoZ0 = baseAlt + (mounted ? r * 0.34 : r * 0.40);
    final torsoZ1 = torsoZ0 + r * 0.78;

    if (s >= 0.0) {
      _drawSolarArchonCape3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron, arm & weapon (occluded behind chest/back!)
    _drawSolarArchonLimbSide3D(
      canvas,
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

    // Beveled neuro-solar breastplate in pearl-platinum + cyan prismatic sternum core (front-facing only!)
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.50,
      radiusTop: r * 0.62,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.92,
      stretchY: 1.08,
      wallColor: _solarPlatinum,
      roofColor: _solarPearl,
      rimColor: _solarGold,
    );
    if (s >= -0.05) {
      final sternumPt = Iso3D.project(
        cx,
        cy,
        r * 0.48,
        0,
        (torsoZ0 + torsoZ1) * 0.54,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, sternumPt, r * 0.20, _solarGold);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.14, _solarCyan);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.07, Colors.white);
    }

    if (s < 0.0) {
      _drawSolarArchonCape3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Open-visored Archon helm + front-only cyan luminous visor
    final headZ = torsoZ1 + r * 0.02;
    final headPt = Iso3D.project(cx, cy, r * 0.08, 0, headZ, c, s);
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.36,
      fullSphere: true,
      domeColor: _solarPearl,
      collarColor: _solarGold,
    );
    if (s >= -0.08) {
      final visorL = Iso3D.project(
        cx,
        cy,
        r * 0.36,
        -r * 0.20,
        headZ + r * 0.22,
        c,
        s,
      );
      final visorR = Iso3D.project(
        cx,
        cy,
        r * 0.36,
        r * 0.20,
        headZ + r * 0.22,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, visorL, visorR, _solarCyan, 2.4);
      Iso3D.drawLineRound(canvas, visorL, visorR, Colors.white, 1.0);
    }

    // Near-side pauldron, arm & weapon (in front of torso!)
    _drawSolarArchonLimbSide3D(
      canvas,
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

    // Levitating 3D Noospheric Crown / Halo above cranium (`Pacto Helioprisma`)
    final crownZ = headZ + r * 0.64 + math.sin(visualTime) * 0.9;
    final crownCenter = Iso3D.project(cx, cy, r * 0.04, 0, crownZ, c, s);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * 0.92,
        height: r * 0.92 * Iso3D.tiltY,
      ),
      _solarGold,
      1.7,
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * 0.68,
        height: r * 0.68 * Iso3D.tiltY,
      ),
      _solarCyan,
      1.1,
    );
    for (var k = 0; k < 3; k++) {
      final ka = yaw + visualTime + k * (2.0 * math.pi / 3.0);
      final px = crownCenter.dx + math.cos(ka) * r * 0.44;
      final py = crownCenter.dy + math.sin(ka) * r * 0.44 * Iso3D.tiltY;
      Iso3D.fillCircle(canvas, Offset(px, py), 1.6, _solarCore);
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
  static void _drawGaiaBehemothTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final sway = math.sin(visualTime * 2.0) * r * 0.20;
    final tBase = Iso3D.project(cx, cy, -r * 0.86, 0, r * 0.56, c, s);
    final tMid = Iso3D.project(cx, cy, -r * 1.24, sway * 0.55, r * 0.42, c, s);
    final tClub = Iso3D.project(cx, cy, -r * 1.54, sway, r * 0.34, c, s);
    Iso3D.drawLineRound(canvas, tBase, tMid, _gaiaCarapaceMid, 3.6);
    Iso3D.drawLineRound(canvas, tMid, tClub, _gaiaEmerald, 2.8);
    // Osteoderm thunder-mace tail club + ivory spikes
    Iso3D.fillCircle(canvas, tClub, r * 0.19, _gaiaCarapaceDark);
    Iso3D.fillCircle(canvas, tClub, r * 0.12, _gaiaLime);
    for (final side in const <double>[-0.18, 0.18]) {
      final sp = Iso3D.project(
        cx,
        cy,
        -r * 1.62,
        sway + side * r,
        r * 0.40,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, tClub, sp, _gaiaIvory, 1.6);
    }
  }

  static void _drawGaiaBehemothHead3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    void drawTusk(double side) {
      final jBase =
          Iso3D.project(cx, cy, r * 0.94, side * r * 0.34, r * 0.46, c, s);
      final jTip =
          Iso3D.project(cx, cy, r * 1.30, side * r * 0.42, r * 0.64, c, s);
      Iso3D.drawLineRound(canvas, jBase, jTip, _gaiaIvory, 2.1);
    }

    void drawNasalThunderHorn() {
      final hBase = Iso3D.project(cx, cy, r * 1.12, 0, r * 0.62, c, s);
      final hTip = Iso3D.project(cx, cy, r * 1.44, 0, r * 0.98, c, s);
      Iso3D.drawLineRound(canvas, hBase, hTip, _gaiaIvory, 2.8);
      Iso3D.drawLineRound(canvas, hBase, hTip, _gaiaLime, 1.3);
      Iso3D.fillCircle(canvas, hTip, 1.7, _gaiaSynapseCyan);
    }

    drawTusk(farSide);
    if (s < 0.0) drawNasalThunderHorn();

    // Armored cranial shield plate
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: r * 0.96,
      by: 0,
      zBottom: r * 0.40,
      zTop: r * 0.78,
      halfLenX: r * 0.26,
      halfWidY: r * 0.34,
      topTaper: 0.78,
      baseColor: _gaiaCarapaceDark,
      topColor: _gaiaEmerald,
      rimColor: _gaiaIvory,
    );
    if (s >= -0.25) {
      final eyePt =
          Iso3D.project(cx, cy, r * 1.12, nearSide * r * 0.24, r * 0.64, c, s);
      Iso3D.fillCircle(canvas, eyePt, 1.6, _gaiaSynapseCyan);
    }

    if (s >= 0.0) drawNasalThunderHorn();
    drawTusk(nearSide);
  }

  /// Bespoke 360° quadruped terrestrial colossus (`mnt_gaia` — *Behemoth Escama-Trovão*),
  /// shared between standalone mount (`ridden: false`) and Krag'Mora's mounted morphology (`ridden: true`).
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
    final firstLx = s >= 0.0 ? -r * 0.54 : r * 0.54;
    final secondLx = -firstLx;

    void drawBehemothLegPair(double side) {
      for (final lx in <double>[firstLx, secondLx]) {
        final phaseShift =
            (lx < 0 ? 0.0 : math.pi * 0.5) + (side < 0 ? 0.0 : math.pi);
        final step = math.sin(walkPhase + phaseShift) * r * 0.20;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: lx,
          hipLy: side * r * 0.46,
          hipLz: r * 0.46,
          footLx: lx + step,
          footLy: side * r * 0.78,
          kneeLiftZ: r * 0.20,
          femurColor: _gaiaBoneTan,
          tibiaColor: _gaiaIvory,
          jointGlow: _gaiaLime,
          thickness: 3.1,
        );
      }
    }

    if (s >= 0.0) {
      _drawGaiaBehemothTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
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
        c: c,
        s: s,
      );
    }

    // 3. Layered thunder-scale dorsal carapace & cyan-emerald lightning conductor spine
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      zBottom: r * 0.26,
      zTop: r * 0.74,
      halfLenX: r * 0.92,
      halfWidY: r * 0.54,
      topTaper: 0.84,
      baseColor: _gaiaCarapaceDark,
      topColor: _gaiaCarapaceMid,
      rimColor: _gaiaEmerald,
    );

    final plateOrder = s >= 0.0
        ? const <double>[-0.46, 0.0, 0.46]
        : const <double>[0.46, 0.0, -0.46];
    for (final pxOff in plateOrder) {
      if (ridden && pxOff == 0.0) {
        // Symbiotic dorsal neural-saddle cradle for Krag'Mora
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: 0,
          zBottom: r * 0.72,
          zTop: r * 0.86,
          halfLenX: r * 0.30,
          halfWidY: r * 0.46,
          baseColor: _gaiaEmerald,
          topColor: _gaiaCarapaceMid,
          rimColor: _gaiaLime,
        );
        continue;
      }
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        bx: pxOff * r,
        zBottom: r * 0.72,
        zTop: r * 0.90,
        halfLenX: r * 0.24,
        halfWidY: r * 0.42,
        topTaper: 0.72,
        baseColor: _gaiaCarapaceMid,
        topColor: _gaiaEmerald,
        rimColor: _gaiaSynapseCyan,
      );
      final nodeBase = Iso3D.project(cx, cy, pxOff * r, 0, r * 0.90, c, s);
      final nodeTip =
          Iso3D.project(cx, cy, (pxOff - 0.10) * r, 0, r * 1.18, c, s);
      Iso3D.drawLineRound(canvas, nodeBase, nodeTip, _gaiaSynapseCyan, 2.4);
      Iso3D.fillCircle(canvas, nodeTip, 1.5, Colors.white);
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
        c: c,
        s: s,
      );
    } else {
      _drawGaiaBehemothTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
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
    required double walkPhase,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final nearSide = c >= 0.0 ? 1.0 : -1.0;
    final firstLx = s >= 0.0 ? -r * 0.54 : r * 0.54;
    final secondLx = -firstLx;
    for (final lx in <double>[firstLx, secondLx]) {
      final phaseShift =
          (lx < 0 ? 0.0 : math.pi * 0.5) + (nearSide < 0 ? 0.0 : math.pi);
      final step = math.sin(walkPhase + phaseShift) * r * 0.20;
      Iso3D.drawArticulatedLeg3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        hipLx: lx,
        hipLy: nearSide * r * 0.46,
        hipLz: r * 0.46,
        footLx: lx + step,
        footLy: nearSide * r * 0.78,
        kneeLiftZ: r * 0.20,
        femurColor: _gaiaBoneTan,
        tibiaColor: _gaiaIvory,
        jointGlow: _gaiaLime,
        thickness: 3.1,
      );
    }
    if (s < 0.0) {
      _drawGaiaBehemothTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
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
    required double visualTime,
    required double c,
    required double s,
  }) {
    final sway = math.sin(visualTime * 2.0) * r * 0.24;
    final t0 = Iso3D.project(cx, cy, -r * 0.36, 0, torsoZ0 + r * 0.08, c, s);
    final t1 =
        Iso3D.project(cx, cy, -r * 0.92, sway * 0.5, torsoZ0 - r * 0.14, c, s);
    final t2 =
        Iso3D.project(cx, cy, -r * 1.42, sway, torsoZ0 - r * 0.24, c, s);
    Iso3D.drawLineRound(canvas, t0, t1, _gaiaBoneTan, 4.1);
    Iso3D.drawLineRound(canvas, t1, t2, _gaiaCarapaceMid, 2.8);
    // Bioelectric dorsal fin-crests along the reptilian tail
    for (final seg in const <(double, double)>[(-0.74, 0.35), (-1.18, 0.80)]) {
      final crestBase = Iso3D.project(
        cx,
        cy,
        seg.$1 * r,
        sway * seg.$2,
        torsoZ0 - r * 0.10,
        c,
        s,
      );
      final crestTip = Iso3D.project(
        cx,
        cy,
        (seg.$1 - 0.10) * r,
        sway * seg.$2,
        torsoZ0 + r * 0.16,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, crestBase, crestTip, _gaiaEmerald, 2.1);
      Iso3D.fillCircle(canvas, crestTip, 1.3, _gaiaSynapseCyan);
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
    required double c,
    required double s,
  }) {
    final pSide = side < 0.0 ? -1.0 : 1.0;

    // Ancestral horned chitinous pauldron + glowing bio-spore horn
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.04,
      by: pSide * r * 0.72,
      zBottom: torsoZ1 - r * 0.24,
      zTop: torsoZ1 + r * 0.14,
      halfLenX: r * 0.32,
      halfWidY: r * 0.24,
      topTaper: 0.76,
      baseColor: _gaiaCarapaceDark,
      topColor: _gaiaEmerald,
      rimColor: _gaiaAmber,
    );
    final hornBase = Iso3D.project(
      cx,
      cy,
      -r * 0.10,
      pSide * r * 0.84,
      torsoZ1 + r * 0.12,
      c,
      s,
    );
    final hornTip = Iso3D.project(
      cx,
      cy,
      -r * 0.22,
      pSide * r * 1.12,
      torsoZ1 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, hornBase, hornTip, _gaiaIvory, 2.4);
    Iso3D.fillCircle(canvas, hornTip, 1.6, _gaiaLime);

    if (side < 0.0) {
      // Left muscular symbiotic osteoderm arm + emerald gauntlet & neuro-acid claws
      final lShoulder = Iso3D.project(
        cx,
        cy,
        r * 0.06,
        -r * 0.72,
        torsoZ1 - r * 0.18,
        c,
        s,
      );
      final lClawWrist = Iso3D.project(
        cx,
        cy,
        r * 0.48,
        -r * 0.78,
        torsoZ0 + r * 0.34,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, lShoulder, lClawWrist, _gaiaBoneTan, 3.4);
      Iso3D.fillCircle(canvas, lClawWrist, 2.4, _gaiaEmerald);
      final clawOrder = c >= 0.0
          ? const <double>[0.10, -0.12]
          : const <double>[-0.12, 0.10];
      for (final cOff in clawOrder) {
        final clawTip = Iso3D.project(
          cx,
          cy,
          r * 0.84,
          -r * (0.74 + cOff),
          torsoZ0 + r * 0.28,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, lClawWrist, clawTip, _gaiaEmerald, 1.9);
        Iso3D.fillCircle(canvas, clawTip, 1.2, _gaiaLime);
      }
      return;
    }

    // Right muscular upper arm + wrist gauntlet (cannon assembly is ordered separately by true `wy`!)
    final rShoulder = Iso3D.project(
      cx,
      cy,
      r * 0.06,
      r * 0.72,
      torsoZ1 - r * 0.18,
      c,
      s,
    );
    final rWrist = Iso3D.project(
      cx,
      cy,
      r * 0.46,
      r * 0.74,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rShoulder, rWrist, _gaiaBoneTan, 3.5);
    Iso3D.fillCircle(canvas, rWrist, 2.5, _gaiaEmerald);

    if (!hasUlt) {
      final clawOrder = c >= 0.0
          ? const <double>[-0.10, 0.12]
          : const <double>[0.12, -0.10];
      for (final cOff in clawOrder) {
        final clawTip = Iso3D.project(
          cx,
          cy,
          r * 0.86,
          r * (0.72 + cOff),
          torsoZ0 + r * 0.34,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, rWrist, clawTip, _gaiaEmerald, 1.9);
        Iso3D.fillCircle(canvas, clawTip, 1.3, _gaiaLime);
      }
    }
  }

  /// State 3 — Fused Living Volcanic Symbiote Cannon (*Canhão Simbiótico "Coração de Gaia"*),
  /// ordered by true projected isometric depth (`wy = lx * s + ly * c`) across all 360°!
  static void _drawGaiaTitanSymbioticCannon3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double torsoZ0,
    required double visualTime,
    required double c,
    required double s,
  }) {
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
      r * 0.82,
      r * 0.66,
      torsoZ0 + r * 0.54,
      c,
      s,
    );
    final farBOff = c >= 0.0 ? -0.11 : 0.11;

    void drawVolcanicTwinMuzzles() {
      for (final bOff in <double>[farBOff, -farBOff]) {
        final bStart = Iso3D.project(
          cx,
          cy,
          r * 0.88,
          r * (0.65 + bOff),
          torsoZ0 + r * 0.56,
          c,
          s,
        );
        final bMuz = Iso3D.project(
          cx,
          cy,
          r * 1.66,
          r * (0.56 + bOff * 0.88),
          torsoZ0 + r * 0.68,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, bStart, bMuz, _gaiaCarapaceDark, 3.6);
        Iso3D.drawLineRound(canvas, bStart, bMuz, _gaiaMagma, 1.7);
        Iso3D.fillCircle(canvas, bMuz, 2.3, _gaiaLime);
        Iso3D.fillCircle(canvas, bMuz, 1.1, _gaiaAmber);
      }
    }

    if (s < 0.0) drawVolcanicTwinMuzzles();

    // Symbiotic root-tendons + pulsing volcanic-amber cardiac crystal + curved bone-ivory rib arches
    Iso3D.drawLineRound(canvas, graftWrist, heartPt, _gaiaCarapaceDark, 4.6);
    Iso3D.drawLineRound(canvas, graftWrist, heartPt, _gaiaMagma, 2.1);
    Iso3D.drawCrystalOctahedron3D(
      canvas,
      cx: heartPt.dx,
      cy: heartPt.dy,
      zCenter: 0,
      radius: r * 0.24,
      halfHeight: r * 0.30,
      spinAngle: yaw + visualTime,
      primary: _gaiaMagma,
      accent: _gaiaLime,
    );
    final ribOrder =
        s >= 0.0 ? const <double>[0.56, 1.00] : const <double>[1.00, 0.56];
    for (final ribLx in ribOrder) {
      final ribIn = Iso3D.project(
        cx,
        cy,
        ribLx * r,
        r * 0.48,
        torsoZ0 + r * 0.72,
        c,
        s,
      );
      final ribCtrl = Iso3D.project(
        cx,
        cy,
        (ribLx + 0.06) * r,
        r * 0.70,
        torsoZ0 + r * 0.80,
        c,
        s,
      );
      final ribOut = Iso3D.project(
        cx,
        cy,
        ribLx * r,
        r * 0.84,
        torsoZ0 + r * 0.36,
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
  /// 1) Grounded Bio-Sentient Titan with osteoderm legs, bioelectric reptilian tail,
  ///    emerald-obsidian chestplate housing the 3-stream TerraVein symbiotic core + amber scales,
  ///    horned chitinous pauldrons, neuro-acid claws & fossil-ivory crowned draconic skull + telepathic halo;
  /// 2) Anatomically coupled onto terrestrial *Behemoth Escama-Trovão* (`mounted == true`, `isFlying: false`);
  /// 3) Fused with the living *Canhão Simbiótico "Coração de Gaia"* (`hasUlt == true`), 360° Painter-sorted!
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
    final torsoZ0 = mounted ? (mountedGroundAlt + r * 0.34) : (r * 0.42);
    final torsoZ1 = torsoZ0 + r * 0.76;
    final behemothR = r * 1.02;
    // True camera-space depth (`wy`) of the right-arm forward Symbiote Cannon centroid (`lx = 1.10, ly = 0.62`):
    final cannonWy = 1.10 * s + 0.62 * c;

    void drawSoloOsteodermLeg(double side) {
      final stride =
          math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.28;
      Iso3D.drawArticulatedLeg3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        hipLx: 0,
        hipLy: side * r * 0.30,
        hipLz: r * 0.44,
        footLx: stride,
        footLy: side * r * 0.36,
        kneeLiftZ: r * 0.16,
        femurColor: _gaiaBoneTan,
        tibiaColor: _gaiaIvory,
        jointGlow: _gaiaEmerald,
        thickness: 3.3,
      );
    }

    void drawMountedRiderThigh(double side) {
      final hip = Iso3D.project(
        cx,
        cy,
        -r * 0.04,
        side * r * 0.34,
        torsoZ0 + r * 0.02,
        c,
        s,
      );
      final stirrup = Iso3D.project(
        cx,
        cy,
        r * 0.18,
        side * r * 0.58,
        mountedGroundAlt + r * 0.12,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hip, stirrup, _gaiaBoneTan, 3.3);
      Iso3D.fillCircle(canvas, stirrup, 2.0, _gaiaEmerald);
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
      drawMountedRiderThigh(farSide);
    } else {
      if (s >= 0.0) {
        _drawGaiaTitanTail3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          torsoZ0: torsoZ0,
          visualTime: visualTime,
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
      c: c,
      s: s,
    );

    // Beveled emerald-obsidian chitinous chestplate + foreshortened 3-stream TerraVein symbiotic core
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.52,
      radiusTop: r * 0.66,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.94,
      stretchY: 1.10,
      wallColor: _gaiaCarapaceDark,
      roofColor: _gaiaCarapaceMid,
      rimColor: _gaiaAmber,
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
      // Foreshortened amber abdominal plates + 3-stream TerraVein Symbiotic Heart!
      final frontScale = s.clamp(0.36, 1.0);
      final abdPt = Iso3D.project(
        cx,
        cy,
        r * 0.45,
        0,
        torsoZ0 + r * 0.18,
        c,
        s,
      );
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: abdPt,
          width: r * 0.30 * frontScale,
          height: r * 0.24,
        ),
        _gaiaMagma,
      );
      final corePt = Iso3D.project(
        cx,
        cy,
        r * 0.48,
        0,
        (torsoZ0 + torsoZ1) * 0.56,
        c,
        s,
      );
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: corePt,
          width: r * 0.40 * frontScale,
          height: r * 0.38,
        ),
        _gaiaAmber,
      );
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: corePt,
          width: r * 0.26 * frontScale,
          height: r * 0.26,
        ),
        _gaiaEmerald,
      );
      Iso3D.fillCircle(canvas, corePt, r * 0.08, _gaiaSynapseCyan);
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
          visualTime: visualTime,
          c: c,
          s: s,
        );
      }
    }

    // Fossil-Ivory Draconic-Titanic Crowned Skull + bio-resonant horns & telepathic eyes
    final headZ = torsoZ1 + r * 0.02;
    final headPt = Iso3D.project(cx, cy, r * 0.10, 0, headZ, c, s);

    void drawSkullSnoutAndEyes() {
      final snoutPt =
          Iso3D.project(cx, cy, r * 0.48, 0, headZ + r * 0.10, c, s);
      Iso3D.drawLineRound(canvas, headPt, snoutPt, _gaiaIvory, 3.4);
      for (final side in <double>[farSide, nearSide]) {
        final fang = Iso3D.project(
          cx,
          cy,
          r * 0.48,
          side * r * 0.18,
          headZ + r * 0.02,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, fang, 1.3, _gaiaIvory);
      }
      if (s >= -0.10) {
        for (final side in const <double>[-0.18, 0.18]) {
          final eye = Iso3D.project(
            cx,
            cy,
            r * 0.36,
            side * r,
            headZ + r * 0.24,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, eye, 1.5, _gaiaSynapseCyan);
        }
      }
    }

    void drawCrownHorns(double side) {
      final hBase = Iso3D.project(
        cx,
        cy,
        0,
        side * r * 0.24,
        headZ + r * 0.28,
        c,
        s,
      );
      final hTip = Iso3D.project(
        cx,
        cy,
        -r * 0.28,
        side * r * 0.56,
        headZ + r * 0.66,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hBase, hTip, _gaiaIvory, 2.5);
      Iso3D.drawLineRound(
        canvas,
        Offset.lerp(hBase, hTip, 0.55)!,
        hTip,
        _gaiaEmerald,
        2.1,
      );
      Iso3D.fillCircle(canvas, hTip, 1.4, _gaiaLime);
    }

    drawCrownHorns(farSide);
    if (s < 0.0) drawSkullSnoutAndEyes();
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.36,
      fullSphere: true,
      domeColor: _gaiaIvory,
    );
    if (s >= 0.0) drawSkullSnoutAndEyes();
    drawCrownHorns(nearSide);

    if (mounted) {
      // Near-side Behemoth flank + Krag'Mora near thigh
      _drawGaiaBehemothNearFlank3D(
        canvas,
        cx: cx,
        cy: cy,
        r: behemothR,
        yaw: yaw,
        walkPhase: walkPhase,
        visualTime: visualTime,
        c: c,
        s: s,
      );
      drawMountedRiderThigh(nearSide);
      if (s >= 0.0) {
        _drawGaiaBehemothHead3D(
          canvas,
          cx: cx,
          cy: cy,
          r: behemothR,
          yaw: yaw,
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
    final pulse = 0.82 + 0.18 * math.sin(visualTime * 2.0);
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final finRoot = Iso3D.project(
        cx,
        cy,
        -r * 0.72,
        side * r * 0.24,
        alt + r * 0.26,
        c,
        s,
      );
      final finTip = Iso3D.project(
        cx,
        cy,
        -r * 1.32,
        side * r * 0.64,
        alt + r * 0.44,
        c,
        s,
      );
      final finTrail = Iso3D.project(
        cx,
        cy,
        -r * 1.18,
        side * r * 0.22,
        alt + r * 0.14,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(finRoot.dx, finRoot.dy)
        ..lineTo(finTip.dx, finTip.dy)
        ..lineTo(finTrail.dx, finTrail.dy)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomTitanium);
      Iso3D.drawLineRound(canvas, finRoot, finTip, _axiomChrome, 1.5);
      Iso3D.drawLineRound(canvas, finTip, finTrail, _axiomCyan, 1.1);

      final nozzle = Iso3D.project(
        cx,
        cy,
        -r * 0.96,
        side * r * 0.22,
        alt + r * 0.20,
        c,
        s,
      );
      final ionPlume = Iso3D.project(
        cx,
        cy,
        -r * (1.22 + 0.12 * pulse),
        side * r * 0.22,
        alt + r * 0.20,
        c,
        s,
      );
      Iso3D.drawLineSquare(canvas, nozzle, ionPlume, _axiomCyan, 3.0);
      Iso3D.fillCircle(canvas, nozzle, 1.6, Colors.white);
    }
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
    final neckBase =
        Iso3D.project(cx, cy, r * 0.58, 0, alt + r * 0.34, c, s);
    final headPt =
        Iso3D.project(cx, cy, r * 1.02, 0, alt + r * 0.62, c, s);
    Iso3D.drawLineRound(canvas, neckBase, headPt, _axiomTitanium, 5.0);
    Iso3D.drawLineRound(canvas, neckBase, headPt, _axiomChrome, 2.4);

    // Optical cyan filament mane crests along neck
    for (var m = 0; m < 3; m++) {
      final t = m / 2.0;
      final mBase = Iso3D.project(
        cx,
        cy,
        r * (0.64 + t * 0.26),
        0,
        alt + r * (0.42 + t * 0.18),
        c,
        s,
      );
      final mTip = Iso3D.project(
        cx,
        cy,
        r * (0.46 + t * 0.22),
        0,
        alt + r * (0.62 + t * 0.22),
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, mBase, mTip, _axiomGlow, 1.5);
    }

    // Faceted equine-prismatic armored head + front optical sensor
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: r * 1.12,
      zBottom: alt + r * 0.48,
      zTop: alt + r * 0.72,
      halfLenX: r * 0.28,
      halfWidY: r * 0.19,
      topTaper: 0.72,
      baseColor: _axiomTitanium,
      topColor: _axiomMirror,
      rimColor: _axiomCyan,
    );
    if (s >= -0.22) {
      final visorPt =
          Iso3D.project(cx, cy, r * 1.38, 0, alt + r * 0.58, c, s);
      Iso3D.fillCircle(canvas, visorPt, 2.1, _axiomCyan);
      Iso3D.fillCircle(canvas, visorPt, 1.0, Colors.white);
    }
  }

  static void _drawAxiomSteedFlank3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double side,
    required double c,
    required double s,
  }) {
    final lxOrder =
        s >= 0.0 ? const <double>[-0.56, 0.54] : const <double>[0.54, -0.56];
    for (final lxScale in lxOrder) {
      final podLx = lxScale * r;
      final podLy = side * r * 0.54;
      final ringPt = Iso3D.project(cx, cy, podLx, podLy, alt - r * 0.08, c, s);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: ringPt,
          width: r * 0.48,
          height: r * 0.48 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_axiomGlow, 0.86),
        1.5,
      );
      Iso3D.fillCircle(canvas, ringPt, 1.6, Colors.white);
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        bx: podLx,
        by: podLy,
        zBottom: alt - r * 0.02,
        zTop: alt + r * 0.20,
        halfLenX: r * 0.24,
        halfWidY: r * 0.15,
        topTaper: 0.82,
        baseColor: _axiomAbyss,
        topColor: _axiomChrome,
        rimColor: _axiomCyan,
      );
    }
  }

  /// Shared bespoke 3D sculpture of `mnt_axiom` (*Corcel Mag-Lev Tesseract*),
  /// 360° Painter-sorted (`sin(yaw)` & `cos(yaw)`) both standalone and beneath AXIOM-0!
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
        alt: alt,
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
        alt: alt,
        c: c,
        s: s,
      );
    }

    // Far-side mag-lev repulsor nacelles (behind fuselage)
    _drawAxiomSteedFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      alt: alt,
      side: farSide,
      c: c,
      s: s,
    );

    // Faceted equine-aerospace lower dark-titanium keel + upper mirrored-chrome plated fuselage
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.08,
      zBottom: alt + r * 0.02,
      zTop: alt + r * 0.30,
      halfLenX: r * 0.96,
      halfWidY: r * 0.44,
      topTaper: 0.90,
      baseColor: _axiomAbyss,
      topColor: _axiomTitanium,
      rimColor: _axiomCyan,
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.54,
      radiusTop: r * 0.40,
      zBottom: alt + r * 0.24,
      zTop: alt + r * 0.52,
      yaw: yaw,
      stretchX: 1.56,
      stretchY: 0.84,
      wallColor: _axiomChrome,
      roofColor: _axiomMirror,
      rimColor: _axiomCyan,
    );

    if (ridden) {
      // Neural coupling socket cradle when AXIOM-0 is docked
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.36,
        radiusTop: r * 0.32,
        zBottom: alt + r * 0.50,
        zTop: alt + r * 0.58,
        yaw: yaw,
        wallColor: _axiomAbyss,
        roofColor: _axiomTitanium,
        rimColor: _axiomGlow,
      );
    } else {
      // Levitating rotating 3D Tesseract hypercube on the dorsal mount when flying solo
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw + visualTime * 0.5,
        zBottom: alt + r * 0.58,
        zTop: alt + r * 0.96,
        halfLenX: r * 0.26,
        halfWidY: r * 0.26,
        baseColor: Iso3D.withAlpha(_axiomCyan, 0.48),
        topColor: Iso3D.withAlpha(_axiomMirror, 0.62),
        rimColor: Colors.white,
      );
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.77,
        radius: r * 0.16,
        halfHeight: r * 0.20,
        spinAngle: -yaw - visualTime,
        primary: _axiomCyan,
        accent: Colors.white,
      );
    }

    // Near-side mag-lev repulsor nacelles (in front of fuselage)
    _drawAxiomSteedFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      yaw: yaw,
      alt: alt,
      side: nearSide,
      c: c,
      s: s,
    );

    if (s < 0.0) {
      _drawAxiomSteedRearVectorFins3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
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
        alt: alt,
        c: c,
        s: s,
      );
    }
  }

  static void _drawAxiomDemiurgeRadiatorMantle3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final hoverShift = math.sin(visualTime * 2.0) * r * 0.08;
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      for (var fin = 0; fin < 2; fin++) {
        final yScale = fin == 0 ? 0.30 : 0.58;
        final zDrop = fin == 0 ? 0.06 : 0.18;
        final topIn = Iso3D.project(
          cx,
          cy,
          -r * 0.32,
          side * r * (yScale - 0.12),
          torsoZ1 - r * zDrop + hoverShift,
          c,
          s,
        );
        final topOut = Iso3D.project(
          cx,
          cy,
          -r * 0.44,
          side * r * (yScale + 0.14),
          torsoZ1 - r * (zDrop + 0.04) + hoverShift,
          c,
          s,
        );
        final botOut = Iso3D.project(
          cx,
          cy,
          -r * 0.94,
          side * r * (yScale + 0.20),
          torsoZ0 - r * (0.06 + zDrop) + hoverShift,
          c,
          s,
        );
        final botIn = Iso3D.project(
          cx,
          cy,
          -r * 0.80,
          side * r * (yScale - 0.08),
          torsoZ0 - r * (0.02 + zDrop) + hoverShift,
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
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(fin == 0 ? _axiomTitanium : _axiomSlate, 0.88),
        );
        Iso3D.drawLineRound(canvas, topOut, botOut, _axiomCyan, 1.3);
        Iso3D.drawLineRound(canvas, topIn, topOut, _axiomChrome, 1.0);
      }
    }
  }

  static void _drawAxiomDemiurgeLimbSide3D(
    Canvas canvas, {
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
    final pSide = side * 0.74;
    // Stepped tessellated shoulder pauldron + dual Gauss coil pylons
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: 0,
      by: pSide * r,
      zBottom: torsoZ1 - r * 0.26,
      zTop: torsoZ1 + r * 0.12,
      halfLenX: r * 0.35,
      halfWidY: r * 0.25,
      topTaper: 0.82,
      baseColor: _axiomTitanium,
      topColor: _axiomChrome,
      rimColor: _axiomCyan,
    );
    for (final cxOff in const <double>[-0.12, 0.12]) {
      final coilBase = Iso3D.project(
        cx,
        cy,
        cxOff * r,
        pSide * r * 1.04,
        torsoZ1 + r * 0.08,
        c,
        s,
      );
      final coilTip = Iso3D.project(
        cx,
        cy,
        (cxOff - 0.08) * r,
        pSide * r * 1.12,
        torsoZ1 + r * 0.40,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, coilBase, coilTip, _axiomChrome, 2.0);
      Iso3D.fillCircle(canvas, coilTip, 1.5, _axiomGlow);
    }

    if (side < 0.0) {
      // Left robotic arm + quantum compilation gauntlet
      final lShoulder = Iso3D.project(
        cx,
        cy,
        r * 0.04,
        -r * 0.74,
        torsoZ1 - r * 0.18,
        c,
        s,
      );
      final lElbow = Iso3D.project(
        cx,
        cy,
        r * 0.22,
        -r * 0.82,
        torsoZ0 + r * 0.44,
        c,
        s,
      );
      final lGauntlet = Iso3D.project(
        cx,
        cy,
        r * 0.50,
        -r * 0.76,
        torsoZ0 + r * 0.34,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, lShoulder, lElbow, _axiomAbyss, 3.0);
      Iso3D.drawLineRound(canvas, lElbow, lGauntlet, _axiomChrome, 2.6);
      Iso3D.fillCircle(canvas, lGauntlet, 2.3, _axiomCyan);
      Iso3D.fillCircle(canvas, lGauntlet, 1.1, Colors.white);
      return;
    }

    // Right robotic arm + Gauss pulse emitter OR Event-Horizon Cannon "Kronos-Null" (`hasUlt`)!
    final rShoulder = Iso3D.project(
      cx,
      cy,
      r * 0.04,
      r * 0.74,
      torsoZ1 - r * 0.18,
      c,
      s,
    );
    final rGauntlet = Iso3D.project(
      cx,
      cy,
      r * 0.42,
      r * 0.76,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rShoulder, rGauntlet, _axiomChrome, 3.0);
    Iso3D.fillCircle(canvas, rGauntlet, 2.4, _axiomCyan);

    if (hasUlt) {
      // State 3 — Colossal Event-Horizon Cannon "Kronos-Null" (360° Painter-sorted & preview-bounded!)
      final breechTop = Iso3D.project(
        cx,
        cy,
        -r * 0.48,
        r * 0.82,
        torsoZ0 + r * 0.40,
        c,
        s,
      );
      final breechBot = Iso3D.project(
        cx,
        cy,
        -r * 0.48,
        r * 0.82,
        torsoZ0 + r * 0.22,
        c,
        s,
      );
      final ringMid = Iso3D.project(
        cx,
        cy,
        r * 1.12,
        r * 0.64,
        torsoZ0 + r * 0.58,
        c,
        s,
      );
      final railTipTop = Iso3D.project(
        cx,
        cy,
        r * 1.92,
        r * 0.56,
        torsoZ0 + r * 0.76,
        c,
        s,
      );
      final railTipBot = Iso3D.project(
        cx,
        cy,
        r * 1.92,
        r * 0.56,
        torsoZ0 + r * 0.56,
        c,
        s,
      );
      final singularityPt = Iso3D.project(
        cx,
        cy,
        r * 2.04,
        r * 0.54,
        torsoZ0 + r * 0.66,
        c,
        s,
      );

      void drawEventHorizonMuzzle() {
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: singularityPt,
            width: r * 0.58,
            height: r * 0.40,
          ),
          Iso3D.withAlpha(_axiomGlow, 0.85),
          1.4,
        );
        Iso3D.fillCircle(canvas, singularityPt, 4.0, _axiomCyan);
        Iso3D.fillCircle(canvas, singularityPt, 2.7, _axiomAbyss);
        Iso3D.strokeCircle(canvas, singularityPt, 2.7, Colors.white, 1.0);
      }

      if (s < 0.0) drawEventHorizonMuzzle();

      // Twin parallel titanium-chrome accelerator rails + gyroscopic containment rings
      Iso3D.drawLineRound(canvas, breechBot, railTipBot, _axiomAbyss, 3.4);
      Iso3D.drawLineRound(canvas, breechBot, railTipBot, _axiomChrome, 1.6);
      Iso3D.drawLineRound(canvas, breechTop, railTipTop, _axiomAbyss, 3.4);
      Iso3D.drawLineRound(canvas, breechTop, railTipTop, _axiomMirror, 1.6);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: ringMid,
          width: r * 0.50,
          height: r * 0.36,
        ),
        _axiomCyan,
        1.7,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: ringMid,
          width: r * 0.34,
          height: r * 0.24,
        ),
        Colors.white,
        1.0,
      );

      if (s >= 0.0) drawEventHorizonMuzzle();
    } else {
      final gaussTip = Iso3D.project(
        cx,
        cy,
        r * 0.92,
        r * 0.72,
        torsoZ0 + r * 0.44,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, rGauntlet, gaussTip, _axiomAbyss, 3.2);
      Iso3D.drawLineRound(canvas, rGauntlet, gaussTip, _axiomChrome, 1.6);
      Iso3D.fillCircle(canvas, gaussTip, 2.0, _axiomCyan);
      Iso3D.fillCircle(canvas, gaussTip, 1.0, Colors.white);
    }
  }

  /// Bespoke 3D volumetric model for **Character 2 — AXIOM-0** (`hero_axiom`, *O Demiurgo de Silício*):
  /// 1) Grounded Silicon Demiurge with heavy digitigrade robotic legs, levitating dorsal quantum radiator
  ///    mantle, octagonal abyssal-titanium chestplate with Matrioshka Singularity sternum core,
  ///    stepped Gauss pauldrons, monolithic faceted Demiurge head & levitating 4D Tesseract Halo;
  /// 2) Anatomically docked onto flying *Corcel Mag-Lev Tesseract* (`mounted == true`) with zero generic wings;
  /// 3) Wielding the twin-rail Event-Horizon Cannon *"Kronos-Null"* (`hasUlt == true`), 360° Painter-sorted!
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

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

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
      // Anatomical robotic leg coupling locked into lateral mag-lev clamps (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hip = Iso3D.project(
          cx,
          cy,
          -r * 0.04,
          side * r * 0.32,
          baseAlt + r * 0.36,
          c,
          s,
        );
        final magClamp = Iso3D.project(
          cx,
          cy,
          r * 0.18,
          side * r * 0.54,
          baseAlt + r * 0.12,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hip, magClamp, _axiomAbyss, 3.2);
        Iso3D.drawLineRound(canvas, hip, magClamp, _axiomChrome, 1.6);
        Iso3D.fillCircle(canvas, magClamp, 1.9, _axiomCyan);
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
      // State 1 (Solo): Heavy digitigrade/articulated robotic legs in abyssal titanium & chrome (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final stride =
            math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.30;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: 0,
          hipLy: side * r * 0.30,
          hipLz: r * 0.44,
          footLx: stride,
          footLy: side * r * 0.34,
          kneeLiftZ: r * 0.18,
          femurColor: _axiomAbyss,
          tibiaColor: _axiomChrome,
          jointGlow: _axiomCyan,
          thickness: 3.2,
        );
      }
    }

    final torsoZ0 = baseAlt + (mounted ? r * 0.34 : r * 0.40);
    final torsoZ1 = torsoZ0 + r * 0.78;

    if (s >= 0.0) {
      _drawAxiomDemiurgeRadiatorMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron, arm & weapon (occluded behind chest/back!)
    _drawAxiomDemiurgeLimbSide3D(
      canvas,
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

    // Octagonal beveled abyssal-titanium torso + Matrioshka Singularity Core on sternum
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 8,
      radiusBottom: r * 0.52,
      radiusTop: r * 0.64,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw + math.pi * 0.125,
      stretchX: 0.92,
      stretchY: 1.08,
      wallColor: _axiomAbyss,
      roofColor: _axiomSlate,
      rimColor: _axiomCyan,
    );
    if (s >= -0.05) {
      final sternumPt = Iso3D.project(
        cx,
        cy,
        r * 0.48,
        0,
        (torsoZ0 + torsoZ1) * 0.54,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, sternumPt, r * 0.22, _axiomChrome);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.16, _axiomCyan);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.09, _axiomAbyss);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.04, Colors.white);
    }

    if (s < 0.0) {
      _drawAxiomDemiurgeRadiatorMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Monolithic faceted Demiurge head + triple/linear cyan-white optical visor
    final headZ = torsoZ1 + r * 0.02;
    Iso3D.drawPrism3D(
      canvas,
      cx: cx + r * 0.06 * c,
      cy: cy + r * 0.06 * s * Iso3D.tiltY,
      sides: 6,
      radiusBottom: r * 0.36,
      radiusTop: r * 0.28,
      zBottom: headZ,
      zTop: headZ + r * 0.44,
      yaw: yaw,
      wallColor: _axiomTitanium,
      roofColor: _axiomMirror,
      rimColor: _axiomCyan,
    );
    if (s >= -0.08) {
      final visorL = Iso3D.project(
        cx,
        cy,
        r * 0.36,
        -r * 0.20,
        headZ + r * 0.24,
        c,
        s,
      );
      final visorC = Iso3D.project(
        cx,
        cy,
        r * 0.40,
        0,
        headZ + r * 0.24,
        c,
        s,
      );
      final visorR = Iso3D.project(
        cx,
        cy,
        r * 0.36,
        r * 0.20,
        headZ + r * 0.24,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, visorL, visorR, _axiomCyan, 2.5);
      Iso3D.drawLineRound(canvas, visorL, visorR, Colors.white, 1.1);
      Iso3D.fillCircle(canvas, visorL, 1.2, _axiomGlow);
      Iso3D.fillCircle(canvas, visorC, 1.5, Colors.white);
      Iso3D.fillCircle(canvas, visorR, 1.2, _axiomGlow);
    }

    // Near-side pauldron, arm & weapon (in front of torso!)
    _drawAxiomDemiurgeLimbSide3D(
      canvas,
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

    // Levitating 4D Tesseract Hypercube Halo above cranium (orthogonal gyroscopic rings + spinning cube)
    final haloZ = headZ + r * 0.62 + math.sin(visualTime) * 0.85;
    final haloCenter = Iso3D.project(cx, cy, r * 0.04, 0, haloZ, c, s);
    canvas.save();
    canvas.translate(haloCenter.dx, haloCenter.dy);
    canvas.rotate(0.28 * math.sin(visualTime));
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset.zero,
        width: r * 0.90,
        height: r * 0.90 * Iso3D.tiltY * 0.72,
      ),
      _axiomChrome,
      1.5,
    );
    canvas.rotate(-0.56);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset.zero,
        width: r * 0.72,
        height: r * 0.72 * Iso3D.tiltY * 0.72,
      ),
      _axiomCyan,
      1.3,
    );
    canvas.restore();
    Iso3D.drawBox3D(
      canvas,
      cx: haloCenter.dx,
      cy: haloCenter.dy,
      yaw: yaw + visualTime,
      zBottom: -r * 0.12,
      zTop: r * 0.12,
      halfLenX: r * 0.14,
      halfWidY: r * 0.14,
      baseColor: Iso3D.withAlpha(_axiomCyan, 0.78),
      topColor: Colors.white,
      rimColor: _axiomMirror,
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

  static void _drawAstralMantaWhipTail3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final whip1 = math.sin(visualTime * 2.0) * r * 0.24;
    final whip2 = math.sin(visualTime * 2.0 - 0.85) * r * 0.44;
    final t0 = Iso3D.project(cx, cy, -r * 0.72, 0, alt + r * 0.16, c, s);
    final t1 = Iso3D.project(cx, cy, -r * 1.12, whip1, alt + r * 0.12, c, s);
    final t2 =
        Iso3D.project(cx, cy, -r * 1.48, whip2 * 0.8, alt + r * 0.08, c, s);
    final t3 = Iso3D.project(cx, cy, -r * 1.76, whip2, alt + r * 0.05, c, s);
    Iso3D.drawLineRound(canvas, t0, t1, _veyrChrome, 3.0);
    Iso3D.drawLineRound(canvas, t1, t2, _veyrQuasarViolet, 2.4);
    Iso3D.drawLineRound(canvas, t2, t3, _veyrWarpCyan, 1.9);
    Iso3D.fillCircle(canvas, t1, 1.6, _veyrMagenta);
    Iso3D.fillCircle(canvas, t3, 2.3, _veyrWarpCyan);
    Iso3D.fillCircle(canvas, t3, 1.2, Colors.white);
  }

  static void _drawAstralMantaCephalicHead3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double alt,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final browPt = Iso3D.project(cx, cy, r * 0.88, 0, alt + r * 0.24, c, s);
    final prowTip = Iso3D.project(cx, cy, r * 1.18, 0, alt + r * 0.20, c, s);
    Iso3D.drawLineRound(canvas, browPt, prowTip, _veyrChrome, 3.4);
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final hornBase = Iso3D.project(
        cx,
        cy,
        r * 0.76,
        side * r * 0.30,
        alt + r * 0.22,
        c,
        s,
      );
      final hornTip = Iso3D.project(
        cx,
        cy,
        r * 1.28,
        side * r * 0.42,
        alt + r * 0.18,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, hornBase, hornTip, _veyrChrome, 2.2);
      Iso3D.drawLineRound(canvas, hornBase, hornTip, _veyrWarpCyan, 1.0);
      if (s >= -0.25) {
        final eyePt = Iso3D.project(
          cx,
          cy,
          r * 0.96,
          side * r * 0.24,
          alt + r * 0.26,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eyePt, 1.8, _veyrWarpCyan);
        Iso3D.fillCircle(canvas, eyePt, 0.9, Colors.white);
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
    required double visualTime,
    required double c,
    required double s,
  }) {
    final waveMid = math.sin(visualTime * 2.0) * r * 0.30;
    final waveTip = math.sin(visualTime * 2.0 - 0.75) * r * 0.44;
    final wFront = Iso3D.project(
      cx,
      cy,
      r * 0.56,
      side * r * 0.28,
      alt + r * 0.22,
      c,
      s,
    );
    final wLeadMid = Iso3D.project(
      cx,
      cy,
      r * 0.22,
      side * r * 0.98,
      alt + r * 0.30 + waveMid,
      c,
      s,
    );
    final wTip = Iso3D.project(
      cx,
      cy,
      -r * 0.34,
      side * r * 1.62,
      alt + r * 0.36 + waveTip,
      c,
      s,
    );
    final wTrailCurve = Iso3D.project(
      cx,
      cy,
      -r * 0.78,
      side * r * 1.04,
      alt + r * 0.20 + waveMid * 0.5,
      c,
      s,
    );
    final wRear = Iso3D.project(
      cx,
      cy,
      -r * 0.66,
      side * r * 0.26,
      alt + r * 0.16,
      c,
      s,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(wFront.dx, wFront.dy)
      ..quadraticBezierTo(wLeadMid.dx, wLeadMid.dy, wTip.dx, wTip.dy)
      ..quadraticBezierTo(wTrailCurve.dx, wTrailCurve.dy, wRear.dx, wRear.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_veyrIndigo, 0.88),
    );
    // Chrome leading crescent spar + cyan-magenta bioluminescent filaments
    Iso3D.drawLineRound(canvas, wFront, wLeadMid, _veyrChrome, 2.2);
    Iso3D.drawLineRound(canvas, wLeadMid, wTip, _veyrWarpCyan, 1.8);
    Iso3D.drawLineRound(canvas, wRear, wLeadMid, _veyrMagenta, 1.3);
    Iso3D.drawLineRound(canvas, wRear, wTrailCurve, _veyrWarpCyan, 1.2);
    Iso3D.fillCircle(canvas, wTip, 1.9, _veyrMagenta);
    Iso3D.fillCircle(canvas, wTip, 1.0, Colors.white);
  }

  /// Shared bespoke 3D sculpture of `mnt_alien` (*Arraia Celeste Nebulosa-X*),
  /// 360° Painter-sorted (`sin(yaw)` & `cos(yaw)`) both standalone and beneath Zha'Kael!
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

    if (s >= 0.0) {
      _drawAstralMantaWhipTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        alt: alt,
        visualTime: visualTime,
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
      visualTime: visualTime,
      c: c,
      s: s,
    );

    // Armored chrome-silver & abyssal-indigo dorsal spine carapace
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.56,
      radiusTop: r * 0.38,
      zBottom: alt + r * 0.08,
      zTop: alt + r * 0.44,
      yaw: yaw,
      stretchX: 1.44,
      stretchY: 0.80,
      wallColor: _veyrObsidian,
      roofColor: _veyrChrome,
      rimColor: _veyrWarpCyan,
    );

    if (ridden) {
      // Sculpted chrome-violet dorsal Neural Throne coupled to Zha'Kael
      Iso3D.drawPrism3D(
        canvas,
        cx: cx - r * 0.10 * c,
        cy: cy - r * 0.10 * s * Iso3D.tiltY,
        sides: 6,
        radiusBottom: r * 0.38,
        radiusTop: r * 0.32,
        zBottom: alt + r * 0.42,
        zTop: alt + r * 0.58,
        yaw: yaw,
        wallColor: _veyrIndigo,
        roofColor: _veyrChrome,
        rimColor: _veyrMagenta,
      );
    } else {
      // Standalone Nebula-X levitating astral core crystal on dorsal spine
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.64,
        radius: r * 0.22,
        halfHeight: r * 0.28,
        spinAngle: yaw + visualTime,
        primary: _veyrQuasarViolet,
        accent: _veyrWarpCyan,
      );
    }

    // Near-side bio-astral crescent wing fin (in front of dorsal spine)
    _drawAstralMantaWingFlank3D(
      canvas,
      cx: cx,
      cy: cy,
      r: r,
      alt: alt,
      side: nearSide,
      visualTime: visualTime,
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
        visualTime: visualTime,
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
        c: c,
        s: s,
      );
    }
  }

  static void _drawAstralHierarchMantle3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final billow = math.sin(visualTime * 2.0) * r * 0.12;
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final mTopIn = Iso3D.project(
        cx,
        cy,
        -r * 0.26,
        side * r * 0.14,
        torsoZ1 - r * 0.06,
        c,
        s,
      );
      final mTopOut = Iso3D.project(
        cx,
        cy,
        -r * 0.34,
        side * r * 0.54,
        torsoZ1 - r * 0.12,
        c,
        s,
      );
      final mBotOut = Iso3D.project(
        cx,
        cy,
        -r * 1.02,
        side * r * 0.68 + billow * side,
        torsoZ0 - r * 0.20,
        c,
        s,
      );
      final mBotIn = Iso3D.project(
        cx,
        cy,
        -r * 0.88,
        side * r * 0.16,
        torsoZ0 - r * 0.16,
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
        Iso3D.withAlpha(_veyrObsidian, 0.84),
      );
      Iso3D.drawLineRound(canvas, mTopOut, mBotOut, _veyrWarpCyan, 1.3);
      Iso3D.drawLineRound(canvas, mBotOut, mBotIn, _veyrMagenta, 1.1);
    }
  }

  static void _drawAstralHierarchLimbSide3D(
    Canvas canvas, {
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
    final pSide = side * 0.78;
    final magFloat = math.sin(visualTime * 2.0 + side) * r * 0.06;

    // Magnetically levitating crescent chrome-violet pauldron above shoulder!
    final shAnchor = Iso3D.project(
      cx,
      cy,
      0,
      side * r * 0.58,
      torsoZ1 - r * 0.04,
      c,
      s,
    );
    final cresIn = Iso3D.project(
      cx,
      cy,
      r * 0.22,
      pSide * r * 0.92,
      torsoZ1 + r * 0.10 + magFloat,
      c,
      s,
    );
    final cresApex = Iso3D.project(
      cx,
      cy,
      -r * 0.06,
      pSide * r * 1.24,
      torsoZ1 + r * 0.36 + magFloat,
      c,
      s,
    );
    final cresRear = Iso3D.project(
      cx,
      cy,
      -r * 0.34,
      pSide * r * 0.96,
      torsoZ1 + r * 0.14 + magFloat,
      c,
      s,
    );
    Iso3D.drawLineRound(
      canvas,
      shAnchor,
      cresIn,
      Iso3D.withAlpha(_veyrWarpCyan, 0.75),
      1.2,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(cresIn.dx, cresIn.dy)
      ..quadraticBezierTo(
        cresApex.dx,
        cresApex.dy - 2.2,
        cresRear.dx,
        cresRear.dy,
      )
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrChrome);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrQuasarViolet, 1.6, round: true);
    Iso3D.fillCircle(canvas, cresApex, 1.5, _veyrWarpCyan);

    if (side < 0.0) {
      // Left articulated arm + antimatter-channeling psionic gauntlet
      final lShoulder = Iso3D.project(
        cx,
        cy,
        r * 0.04,
        -r * 0.72,
        torsoZ1 - r * 0.18,
        c,
        s,
      );
      final lGauntlet = Iso3D.project(
        cx,
        cy,
        r * 0.48,
        -r * 0.78,
        torsoZ0 + r * 0.36,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, lShoulder, lGauntlet, _veyrChrome, 2.7);
      Iso3D.fillCircle(canvas, lGauntlet, 2.5, _veyrMagenta);
      Iso3D.fillCircle(canvas, lGauntlet, 1.3, _veyrWarpCyan);
      return;
    }

    // Right articulated arm + psionic gauntlet + Cetro de Quasar "Estrela de Veyr" (`hasUlt`)!
    final rShoulder = Iso3D.project(
      cx,
      cy,
      r * 0.04,
      r * 0.72,
      torsoZ1 - r * 0.18,
      c,
      s,
    );
    final rGauntlet = Iso3D.project(
      cx,
      cy,
      r * 0.44,
      r * 0.76,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rShoulder, rGauntlet, _veyrChrome, 2.8);
    Iso3D.fillCircle(canvas, rGauntlet, 2.5, _veyrMagenta);

    if (hasUlt) {
      final shaftButt = Iso3D.project(
        cx,
        cy,
        -r * 0.52,
        r * 0.84,
        torsoZ0 + r * 0.22,
        c,
        s,
      );
      final collarPt = Iso3D.project(
        cx,
        cy,
        r * 1.18,
        r * 0.64,
        torsoZ0 + r * 0.62,
        c,
        s,
      );
      final quasarCorePt = Iso3D.project(
        cx,
        cy,
        r * 1.82,
        r * 0.54,
        torsoZ0 + r * 0.78,
        c,
        s,
      );
      final scepterApex = Iso3D.project(
        cx,
        cy,
        r * 2.12,
        r * 0.50,
        torsoZ0 + r * 0.84,
        c,
        s,
      );

      void drawQuasarScepterHead() {
        // Gyroscopic gravitational containment rings
        canvas.save();
        canvas.translate(quasarCorePt.dx, quasarCorePt.dy);
        canvas.rotate(0.35 + math.sin(visualTime) * 0.2);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.62,
            height: r * 0.34,
          ),
          _veyrWarpCyan,
          1.5,
        );
        canvas.rotate(-0.72);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.52,
            height: r * 0.28,
          ),
          _veyrMagenta,
          1.3,
        );
        canvas.restore();

        // Twin Auriga crescent claws framing the incandescent Quasar singularity
        for (final clawSide in const <double>[-0.24, 0.24]) {
          final clawMid = Iso3D.project(
            cx,
            cy,
            r * 1.62,
            r * (0.56 + clawSide),
            torsoZ0 + r * (0.76 + clawSide * 0.35),
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, collarPt, clawMid, _veyrChrome, 2.1);
          Iso3D.drawLineRound(canvas, clawMid, scepterApex, _veyrWarpCyan, 1.6);
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: quasarCorePt.dx,
          cy: quasarCorePt.dy,
          zCenter: 0,
          radius: r * 0.24,
          halfHeight: r * 0.30,
          spinAngle: yaw + visualTime,
          primary: _veyrQuasarViolet,
          accent: _veyrWarpCyan,
        );
        Iso3D.fillCircle(canvas, quasarCorePt, 2.1, Colors.white);
      }

      if (s < 0.0) drawQuasarScepterHead();

      // Long chrome-silver & violet astral scepter shaft
      Iso3D.drawLineRound(canvas, shaftButt, collarPt, _veyrQuasarViolet, 3.8);
      Iso3D.drawLineRound(canvas, shaftButt, collarPt, _veyrChrome, 1.8);
      Iso3D.fillCircle(canvas, shaftButt, 1.9, _veyrWarpCyan);
      Iso3D.fillCircle(canvas, collarPt, 2.2, _veyrChrome);

      if (s >= 0.0) drawQuasarScepterHead();
    } else {
      final psiFocus = Iso3D.project(
        cx,
        cy,
        r * 0.88,
        r * 0.72,
        torsoZ0 + r * 0.46,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, rGauntlet, psiFocus, _veyrWarpCyan, 2.2);
      Iso3D.fillCircle(canvas, psiFocus, 2.2, _veyrMagenta);
      Iso3D.fillCircle(canvas, psiFocus, 1.1, Colors.white);
    }
  }

  /// Bespoke 3D volumetric model for **Character 4 — Zha'Kael** (`hero_alien`, *Hierarca Estelar de Veyr*):
  /// 1) Psionic Levitation above dimensional runic ring, chrome-indigo digitigrade legs, bipartite
  ///    obsidian-violet ceremonial mantle with cyan borders, pulsing Neutron-Star chest core,
  ///    magnetically floating crescent pauldrons, elongated Hierarch head with triple stellar tiara & orbiting Astral Orb;
  /// 2) Anatomically coupled to the dorsal Neural Throne of *Arraia Celeste Nebulosa-X* (`mounted == true`);
  /// 3) Wielding the *Cetro de Quasar "Estrela de Veyr"* (`hasUlt == true`), 360° Painter-sorted!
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
    final psionicHover = mounted ? 0.0 : (1.5 + math.sin(visualTime) * 0.85);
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
      // Subtle dimensional runic ring on ground plane (`Z = 0`) under Zha'Kael's psionic levitation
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
          width: r * 2.50,
          height: r * 2.50 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_veyrWarpCyan, 0.64),
        1.8,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.10,
          height: r * 2.10 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_veyrMagenta, 0.52),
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
      // Chrome-indigo digitigrade greaves coupled into the dorsal Neural Throne (`farSide -> nearSide`)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hip = Iso3D.project(
          cx,
          cy,
          -r * 0.06,
          side * r * 0.30,
          baseAlt + r * 0.36,
          c,
          s,
        );
        final clampPt = Iso3D.project(
          cx,
          cy,
          r * 0.16,
          side * r * 0.50,
          baseAlt + r * 0.12,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hip, clampPt, _veyrChrome, 2.8);
        Iso3D.fillCircle(canvas, clampPt, 1.8, _veyrWarpCyan);
      }
      if (s >= 0.0) {
        _drawAstralMantaCephalicHead3D(
          canvas,
          cx: cx,
          cy: cy,
          r: mantaR,
          alt: mantaAlt,
          c: c,
          s: s,
        );
      }
    } else {
      // State 1 (Solo): Articulated digitigrade chrome-indigo legs (`farSide -> nearSide`)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final stride =
            math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.28;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: -r * 0.04,
          hipLy: side * r * 0.28,
          hipLz: baseAlt + r * 0.42,
          footLx: stride,
          footLy: side * r * 0.32,
          kneeLiftZ: r * 0.18,
          femurColor: _veyrChrome,
          tibiaColor: _veyrIndigo,
          jointGlow: _veyrWarpCyan,
          thickness: 2.9,
        );
      }
    }

    final torsoZ0 = baseAlt + (mounted ? r * 0.34 : r * 0.40);
    final torsoZ1 = torsoZ0 + r * 0.78;
    final orbAng = yaw + visualTime;
    final orbBehind = math.sin(orbAng) < 0.0;

    void drawOrbitingAstralOrb() {
      if (!abilityReady) return;
      final ox = cx + math.cos(orbAng) * r * 0.94;
      final oy = cy +
          math.sin(orbAng) * r * 0.94 * Iso3D.tiltY -
          (torsoZ0 + r * 0.48) * Iso3D.zScale;
      final orbPt = Offset(ox, oy);
      Iso3D.strokeCircle(
        canvas,
        orbPt,
        r * 0.20,
        Iso3D.withAlpha(_veyrWarpCyan, 0.85),
        1.2,
      );
      Iso3D.fillCircle(canvas, orbPt, r * 0.14, _veyrMagenta);
      Iso3D.fillCircle(canvas, orbPt, r * 0.07, Colors.white);
    }

    if (orbBehind) drawOrbitingAstralOrb();

    if (s >= 0.0) {
      _drawAstralHierarchMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Far-side floating crescent pauldron, arm & weapon (occluded behind torso!)
    _drawAstralHierarchLimbSide3D(
      canvas,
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

    // Royal alien cuirass in abyssal indigo & mirrored chrome + pulsing Neutron-Star chest core
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.48,
      radiusTop: r * 0.62,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.90,
      stretchY: 1.08,
      wallColor: _veyrIndigo,
      roofColor: _veyrChrome,
      rimColor: _veyrQuasarViolet,
    );
    if (s >= -0.06) {
      final corePulse = 0.88 + 0.12 * math.sin(visualTime * 2.0);
      final neutronPt = Iso3D.project(
        cx,
        cy,
        r * 0.46,
        0,
        (torsoZ0 + torsoZ1) * 0.55,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, neutronPt, r * 0.21 * corePulse, _veyrMagenta);
      Iso3D.fillCircle(canvas, neutronPt, r * 0.14 * corePulse, _veyrWarpCyan);
      Iso3D.fillCircle(canvas, neutronPt, r * 0.07, Colors.white);
    }

    if (s < 0.0) {
      _drawAstralHierarchMantle3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Elongated Hierarch head + incandescent cyan eyes + triple stellar tiara/halo of Veyr!
    final headZ = torsoZ1 + r * 0.04;
    final craniumRear =
        Iso3D.project(cx, cy, -r * 0.16, 0, headZ + r * 0.34, c, s);
    final headPt = Iso3D.project(cx, cy, r * 0.10, 0, headZ, c, s);
    if (s >= 0.0) {
      Iso3D.drawLineRound(
        canvas,
        headPt - Offset(0, r * 0.16),
        craniumRear,
        _veyrChrome,
        r * 0.42,
      );
    }
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.34,
      fullSphere: true,
      domeColor: _veyrChrome,
      collarColor: _veyrQuasarViolet,
    );
    if (s < 0.0) {
      Iso3D.drawLineRound(
        canvas,
        headPt - Offset(0, r * 0.16),
        craniumRear,
        _veyrIndigo,
        r * 0.38,
      );
    }
    if (s >= -0.08) {
      for (final eyeSide in const <double>[-0.17, 0.17]) {
        final eyePt = Iso3D.project(
          cx,
          cy,
          r * 0.36,
          eyeSide * r,
          headZ + r * 0.22,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eyePt, 1.7, _veyrWarpCyan);
        Iso3D.fillCircle(canvas, eyePt, 0.85, Colors.white);
      }
    }

    // Near-side floating crescent pauldron, arm & weapon (in front of torso!)
    _drawAstralHierarchLimbSide3D(
      canvas,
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

    if (!orbBehind) drawOrbitingAstralOrb();

    // Triple Stellar Tiara & Astral Halo of Veyr crowning Zha'Kael
    final crownZ = headZ + r * 0.58 + math.sin(visualTime) * 0.8;
    final crownCenter = Iso3D.project(cx, cy, r * 0.02, 0, crownZ, c, s);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * 0.90,
        height: r * 0.90 * Iso3D.tiltY,
      ),
      _veyrWarpCyan,
      1.5,
    );
    for (final prongIdx in const <int>[-1, 0, 1]) {
      final pBase = Iso3D.project(
        cx,
        cy,
        r * 0.08,
        prongIdx * r * 0.24,
        headZ + r * 0.32,
        c,
        s,
      );
      final pTip = Iso3D.project(
        cx,
        cy,
        r * (prongIdx == 0 ? 0.12 : 0.02),
        prongIdx * r * 0.34,
        headZ + r * (prongIdx == 0 ? 0.72 : 0.58),
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, pBase, pTip, _veyrChrome, 1.9);
      Iso3D.fillCircle(
        canvas,
        pTip,
        1.5,
        prongIdx == 0 ? _veyrWarpCyan : _veyrMagenta,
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
    required double visualTime,
    required double c,
    required double s,
  }) {
    final whip = math.sin(visualTime * 2.0) * r * 0.16;
    final tRoot = Iso3D.project(cx, cy, -r * 0.86, 0, r * 0.56, c, s);
    final tMid =
        Iso3D.project(cx, cy, -r * 1.24, whip * 0.5, r * 0.68, c, s);
    final tTip = Iso3D.project(cx, cy, -r * 1.54, whip, r * 0.82, c, s);
    final tBladeLow =
        Iso3D.project(cx, cy, -r * 1.34, whip * 0.8, r * 0.54, c, s);
    Iso3D.drawLineRound(canvas, tRoot, tMid, _cyborgTitaniumMid, 3.0);
    Iso3D.drawLineRound(canvas, tMid, tTip, _cyborgChrome, 2.2);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(tMid.dx, tMid.dy)
      ..lineTo(tTip.dx, tTip.dy)
      ..lineTo(tBladeLow.dx, tBladeLow.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgCrimson);
    Iso3D.drawLineRound(canvas, tMid, tTip, _cyborgAmber, 1.1);
  }

  static void _drawFenrirHeadNeck3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double c,
    required double s,
  }) {
    final neckPt = Iso3D.project(cx, cy, r * 0.68, 0, r * 0.64, c, s);
    final skullPt = Iso3D.project(cx, cy, r * 1.06, 0, r * 0.78, c, s);
    final snoutTip = Iso3D.project(cx, cy, r * 1.44, 0, r * 0.66, c, s);
    final jawTip = Iso3D.project(cx, cy, r * 1.34, 0, r * 0.50, c, s);

    Iso3D.drawLineRound(canvas, neckPt, skullPt, _cyborgTitaniumMid, 4.8);
    // Hydraulic lower jaw + armored lupine snout
    Iso3D.drawLineRound(canvas, neckPt, jawTip, _cyborgChromeShade, 2.6);
    Iso3D.drawDome3D(
      canvas,
      cx: skullPt.dx,
      cy: skullPt.dy,
      zBase: 0,
      radius: r * 0.28,
      fullSphere: true,
      domeColor: _cyborgTitaniumDark,
      collarColor: _cyborgChrome,
    );
    Iso3D.drawLineRound(canvas, skullPt, snoutTip, _cyborgChrome, 3.4);
    Iso3D.fillCircle(canvas, snoutTip, 1.6, _cyborgAmber);

    // Pointed cyber-lupine ears (far -> near)
    final farEar = c >= 0.0 ? -0.22 : 0.22;
    for (final side in <double>[farEar, -farEar]) {
      final eBase =
          Iso3D.project(cx, cy, r * 0.96, side * r, r * 0.88, c, s);
      final eTip =
          Iso3D.project(cx, cy, r * 0.80, side * r * 1.18, r * 1.14, c, s);
      Iso3D.drawLineRound(canvas, eBase, eTip, _cyborgChrome, 2.0);
      Iso3D.fillCircle(canvas, eTip, 1.1, _cyborgCrimson);
    }

    if (s >= -0.25) {
      for (final side in <double>[farEar * 0.75, -farEar * 0.75]) {
        final optic =
            Iso3D.project(cx, cy, r * 1.18, side * r, r * 0.78, c, s);
        Iso3D.fillCircle(canvas, optic, 1.5, _cyborgCrimson);
        Iso3D.fillCircle(canvas, optic, 0.8, _cyborgSolarCore);
      }
    }
  }

  /// Shared bespoke 3D sculpture of `mnt_cyborg` (*Lobo Blindado Fenrir-V8*, `isFlying: false`),
  /// depth-sorted across 360° yaw both standalone (`ridden: false`) and beneath Valéria Kross (`ridden: true`)!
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

    void drawWolfLegsAndExhaustSide(double side) {
      for (final lx in <double>[-r * 0.56, r * 0.52]) {
        final step = math.sin(walkPhase + lx * 0.7 + side) * r * 0.24;
        final footX = lx + step;
        final footY = side * r * 0.64;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: lx,
          hipLy: side * r * 0.44,
          hipLz: r * 0.46,
          footLx: footX,
          footLy: footY,
          kneeLiftZ: r * 0.20,
          femurColor: _cyborgTitaniumMid,
          tibiaColor: _cyborgChromeShade,
          jointGlow: _cyborgAmber,
          thickness: 2.8,
        );
        // Heated thermo-chrome lupine paw claws at Z = 0
        final paw = Iso3D.project(cx, cy, footX, footY, 0.0, c, s);
        final claw =
            Iso3D.project(cx, cy, footX + r * 0.18, footY, 0.0, c, s);
        Iso3D.drawLineRound(canvas, paw, claw, _cyborgAmber, 1.8);
      }

      // 4 chrome V8 exhaust headers on this bank (total 8 headers!) + subtle smoke wisp
      for (var cyl = 0; cyl < 4; cyl++) {
        final exLx = -r * 0.36 + cyl * (r * 0.20);
        final headerBase = Iso3D.project(
          cx,
          cy,
          exLx,
          side * r * 0.26,
          r * 0.78,
          c,
          s,
        );
        final headerTip = Iso3D.project(
          cx,
          cy,
          exLx - r * 0.14,
          side * r * 0.60,
          r * 0.94,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, headerBase, headerTip, _cyborgChrome, 1.9);
        Iso3D.fillCircle(canvas, headerTip, 1.2, _cyborgAmber);
      }
      final puffPhase = ((visualTime / (2.0 * math.pi)) + (side < 0 ? 0.0 : 0.5)) % 1.0;
      final puffOrigin = Iso3D.project(
        cx,
        cy,
        -r * 0.32,
        side * r * 0.62,
        r * (0.98 + puffPhase * 0.30),
        c,
        s,
      );
      Iso3D.fillCircle(
        canvas,
        puffOrigin,
        1.5 + puffPhase * 1.6,
        Iso3D.withAlpha(_cyborgChromeShade, (1.0 - puffPhase) * 0.36),
      );
    }

    if (s >= 0.0) {
      _drawFenrirTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawFenrirHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        c: c,
        s: s,
      );
    }

    // 1. Far-side cyber-lupine legs & V8 bank (occluded behind wolf chassis)
    drawWolfLegsAndExhaustSide(farSide);

    // 2. Beveled dark-titanium & chrome armored lupine thorax + exposed dorsal V8 thermo-nuclear block
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: -r * 0.06,
      zBottom: r * 0.32,
      zTop: r * 0.76,
      halfLenX: r * 0.88,
      halfWidY: r * 0.46,
      topTaper: 0.82,
      baseColor: _cyborgTitaniumDark,
      topColor: _cyborgTitaniumMid,
      rimColor: _cyborgChrome,
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.46,
      radiusTop: r * 0.36,
      zBottom: r * 0.42,
      zTop: r * 0.84,
      yaw: yaw,
      stretchX: 1.48,
      stretchY: 0.84,
      wallColor: _cyborgTitaniumMid,
      roofColor: _cyborgChromeShade,
      rimColor: _cyborgCrimson,
    );

    // Exposed V8 Thermo-Nuclear supercharger block on dorsum
    final v8Bx = ridden ? -r * 0.34 : -r * 0.08;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: v8Bx,
      zBottom: r * 0.78,
      zTop: r * 1.00,
      halfLenX: r * 0.30,
      halfWidY: r * 0.24,
      topTaper: 0.86,
      baseColor: _cyborgChromeShade,
      topColor: _cyborgAmber,
      rimColor: _cyborgCrimson,
    );

    // 3. Near-side cyber-lupine legs & V8 bank (in front of wolf chassis)
    drawWolfLegsAndExhaustSide(nearSide);

    if (s < 0.0) {
      _drawFenrirTail3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    } else if (drawHeadNeck) {
      _drawFenrirHeadNeck3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        c: c,
        s: s,
      );
    }
  }

  static void _drawChromeValkyrieWings3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final pulse = 0.85 + 0.15 * math.sin(visualTime * 2.0);
    for (var pass = 0; pass < 2; pass++) {
      final side = pass == 0 ? farSide : -farSide;
      final wRoot = Iso3D.project(
        cx,
        cy,
        -r * 0.28,
        side * r * 0.20,
        torsoZ1 - r * 0.14,
        c,
        s,
      );
      final wApex = Iso3D.project(
        cx,
        cy,
        -r * 0.56,
        side * r * 1.18,
        torsoZ1 + r * 0.44,
        c,
        s,
      );
      final wOuter = Iso3D.project(
        cx,
        cy,
        -r * 0.72,
        side * r * 1.04,
        torsoZ1 + r * 0.08,
        c,
        s,
      );
      final wLower = Iso3D.project(
        cx,
        cy,
        -r * 0.44,
        side * r * 0.46,
        torsoZ0 + r * 0.16,
        c,
        s,
      );
      Iso3D.scratchPath
        ..reset()
        ..moveTo(wRoot.dx, wRoot.dy)
        ..lineTo(wApex.dx, wApex.dy)
        ..lineTo(wOuter.dx, wOuter.dy)
        ..lineTo(wLower.dx, wLower.dy)
        ..close();
      Iso3D.fillPath(
        canvas,
        Iso3D.scratchPath,
        Iso3D.withAlpha(_cyborgChromeShade, 0.90),
      );
      Iso3D.drawLineRound(canvas, wRoot, wApex, _cyborgChrome, 2.2);
      Iso3D.drawLineRound(canvas, wApex, wOuter, _cyborgCrimson, 1.5);

      // Secondary lower feather-blade + glowing thermo-adrenal thruster nozzle
      final fTip = Iso3D.project(
        cx,
        cy,
        -r * 0.78,
        side * r * 0.82,
        torsoZ0 - r * 0.04,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, wLower, fTip, _cyborgCrimson, 2.0);
      Iso3D.fillCircle(canvas, wLower, 2.2 * pulse, _cyborgAmber);
      Iso3D.fillCircle(canvas, wLower, 1.1 * pulse, _cyborgSolarCore);
    }
  }

  static void _drawChromeValkyrieLimbSide3D(
    Canvas canvas, {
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
    // Valkyrie beveled shoulder pauldron + short adrenal exhaust stack
    final pSide = side * 0.70;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: yaw,
      bx: 0,
      by: pSide * r,
      zBottom: torsoZ1 - r * 0.24,
      zTop: torsoZ1 + r * 0.12,
      halfLenX: r * 0.34,
      halfWidY: r * 0.24,
      topTaper: 0.84,
      baseColor: _cyborgTitaniumDark,
      topColor: _cyborgChrome,
      rimColor: _cyborgCrimson,
    );
    final stackBase = Iso3D.project(
      cx,
      cy,
      -r * 0.08,
      pSide * r * 1.02,
      torsoZ1 + r * 0.10,
      c,
      s,
    );
    final stackTop = Iso3D.project(
      cx,
      cy,
      -r * 0.18,
      pSide * r * 1.12,
      torsoZ1 + r * 0.38,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, stackBase, stackTop, _cyborgTitaniumMid, 2.6);
    Iso3D.fillCircle(canvas, stackTop, 1.5, _cyborgAmber);

    if (side < 0.0) {
      // Left articulated arm: twin-barrel thermo-kinetic arm cannon!
      final lShoulder = Iso3D.project(
        cx,
        cy,
        r * 0.04,
        -r * 0.72,
        torsoZ1 - r * 0.18,
        c,
        s,
      );
      final lForearm = Iso3D.project(
        cx,
        cy,
        r * 0.44,
        -r * 0.76,
        torsoZ0 + r * 0.38,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, lShoulder, lForearm, _cyborgChromeShade, 3.0);
      for (final bOff in const <double>[-0.06, 0.08]) {
        final bMuzzle = Iso3D.project(
          cx,
          cy,
          r * 0.90,
          -r * (0.74 + bOff),
          torsoZ0 + r * (0.40 + bOff),
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, lForearm, bMuzzle, _cyborgTitaniumDark, 2.2);
        Iso3D.fillCircle(canvas, bMuzzle, 1.3, _cyborgAmber);
      }
      return;
    }

    // Right articulated arm: seismic gauntlet OR monumental Alabarda "Ragnarok-Prime" (`hasUlt`)!
    final rShoulder = Iso3D.project(
      cx,
      cy,
      r * 0.04,
      r * 0.72,
      torsoZ1 - r * 0.18,
      c,
      s,
    );
    final rGauntlet = Iso3D.project(
      cx,
      cy,
      r * 0.42,
      r * 0.74,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rShoulder, rGauntlet, _cyborgChrome, 3.0);
    Iso3D.fillCircle(canvas, rGauntlet, 2.5, _cyborgCrimson);

    if (hasUlt) {
      // Monumental 3D Alabarda Termo-Cinética "Ragnarok-Prime" — framed cleanly across 32 yaw angles!
      final shaftButt = Iso3D.project(
        cx,
        cy,
        -r * 0.54,
        r * 0.84,
        torsoZ0 + r * 0.18,
        c,
        s,
      );
      final collarPt = Iso3D.project(
        cx,
        cy,
        r * 1.12,
        r * 0.62,
        torsoZ0 + r * 0.62,
        c,
        s,
      );
      final prongUpper = Iso3D.project(
        cx,
        cy,
        r * 2.04,
        r * 0.50,
        torsoZ0 + r * 0.90,
        c,
        s,
      );
      final prongLower = Iso3D.project(
        cx,
        cy,
        r * 1.98,
        r * 0.54,
        torsoZ0 + r * 0.74,
        c,
        s,
      );
      final crescentTop = Iso3D.project(
        cx,
        cy,
        r * 1.38,
        r * 0.58,
        torsoZ0 + r * 1.18,
        c,
        s,
      );
      final crescentBelly = Iso3D.project(
        cx,
        cy,
        r * 1.72,
        r * 0.54,
        torsoZ0 + r * 0.46,
        c,
        s,
      );
      final crescentLow = Iso3D.project(
        cx,
        cy,
        r * 1.20,
        r * 0.62,
        torsoZ0 + r * 0.24,
        c,
        s,
      );

      void drawRagnarokHead() {
        // Beveled incandescent crescent axe/halberd blade (`#FB923C` -> `#FEF08A` -> `#FFFFFF`)
        Iso3D.scratchPath
          ..reset()
          ..moveTo(collarPt.dx, collarPt.dy)
          ..lineTo(crescentTop.dx, crescentTop.dy)
          ..quadraticBezierTo(
            crescentBelly.dx,
            crescentBelly.dy,
            crescentLow.dx,
            crescentLow.dy,
          )
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgAmber);
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _cyborgSolarCore,
          1.8,
          round: true,
        );
        Iso3D.drawLineRound(canvas, crescentTop, crescentBelly, Colors.white, 1.2);

        // Twin piercing thermo-kinetic cannon prongs
        Iso3D.drawLineRound(canvas, collarPt, prongUpper, _cyborgChrome, 2.8);
        Iso3D.drawLineRound(canvas, collarPt, prongLower, _cyborgCrimson, 2.4);
        Iso3D.fillCircle(canvas, prongUpper, 2.3, _cyborgAmber);
        Iso3D.fillCircle(canvas, prongUpper, 1.2, Colors.white);
      }

      if (s < 0.0) drawRagnarokHead();

      // Rear thruster counterweight + dark titanium-carbon shaft + crimson-amber reactor collar
      Iso3D.fillCircle(canvas, shaftButt, 2.6, _cyborgAmber);
      Iso3D.fillCircle(canvas, shaftButt, 1.3, _cyborgSolarCore);
      Iso3D.drawLineRound(canvas, shaftButt, collarPt, _cyborgTitaniumDark, 3.8);
      Iso3D.drawLineRound(canvas, shaftButt, collarPt, _cyborgChrome, 1.6);
      Iso3D.fillCircle(canvas, collarPt, 3.2, _cyborgCrimson);
      Iso3D.fillCircle(canvas, collarPt, 1.8, _cyborgSolarCore);

      if (s >= 0.0) drawRagnarokHead();
    } else {
      // Standard seismic thermo-blade gauntlet
      final bladeTip = Iso3D.project(
        cx,
        cy,
        r * 0.92,
        r * 0.70,
        torsoZ0 + r * 0.48,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, rGauntlet, bladeTip, _cyborgAmber, 2.8);
      Iso3D.drawLineRound(canvas, rGauntlet, bladeTip, _cyborgSolarCore, 1.2);
    }
  }

  /// Bespoke 3D volumetric model for **Character 3 — Valéria Kross** (`hero_cyborg`):
  /// 1) Solo Valkyrie with titanium-chrome greaves, beveled breastplate + front-only Living Forge Heart,
  ///    dorsal mechanical Valkyrie wings, exhaust pauldrons, twin-barrel arm cannon & winged V-visor helm;
  /// 2) Anatomically mounted on the terrestrial *Lobo Blindado Fenrir-V8* (`mounted == true`, `Z = 0` shadow);
  /// 3) Wielding the monumental *Alabarda Termo-Cinética "Ragnarok-Prime"* (`hasUlt == true`), 360° Painter-sorted!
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
    // `mnt_cyborg` has `isFlying: false`: shadow is strictly projected on the ground (`Z = 0`)!
    if (drawGroundShadow || mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.28 : 2.05),
        depth: r * (mounted ? 1.92 : 1.82),
        altitudeZ: 0.0,
      );
    }

    if (abilityReady) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2.50,
          height: r * 2.50 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_cyborgCrimson, 0.64),
        1.9,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2.06,
          height: r * 2.06 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_cyborgAmber, 0.54),
        1.2,
      );
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    if (mounted) {
      final wolfR = r * 1.04;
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
      // Anatomical chrome thigh/stirrup coupling gripping Fenrir-V8's flanks (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hip = Iso3D.project(
          cx,
          cy,
          -r * 0.02,
          side * r * 0.34,
          r * 0.72,
          c,
          s,
        );
        final stirrup = Iso3D.project(
          cx,
          cy,
          r * 0.20,
          side * r * 0.56,
          r * 0.44,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hip, stirrup, _cyborgChrome, 3.0);
        Iso3D.fillCircle(canvas, stirrup, 1.8, _cyborgAmber);
      }
      if (s >= 0.0) {
        _drawFenrirHeadNeck3D(
          canvas,
          cx: cx,
          cy: cy,
          r: wolfR,
          c: c,
          s: s,
        );
      }
    } else {
      // State 1 (Solo): Articulated titanium-carbon & chrome biomechanical greaves (far -> near)
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final stride =
            math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.30;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: 0,
          hipLy: side * r * 0.28,
          hipLz: r * 0.44,
          footLx: stride,
          footLy: side * r * 0.32,
          kneeLiftZ: r * 0.16,
          femurColor: _cyborgTitaniumDark,
          tibiaColor: _cyborgChrome,
          jointGlow: _cyborgAmber,
          thickness: 3.1,
        );
      }
    }

    final torsoZ0 = mounted ? r * 0.68 : r * 0.40;
    final torsoZ1 = torsoZ0 + r * 0.74;

    // Dorsal Valkyrie mechanical wings behind torso when facing forward (`s >= 0`)
    if (s >= 0.0) {
      _drawChromeValkyrieWings3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Far-side pauldron, arm & weapon (occluded behind chest/back!)
    _drawChromeValkyrieLimbSide3D(
      canvas,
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

    // Beveled hexagonal carbon-steel & brushed-chrome breastplate + Living Forge Cardiac Core (front only!)
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.48,
      radiusTop: r * 0.60,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.92,
      stretchY: 1.08,
      wallColor: _cyborgTitaniumMid,
      roofColor: _cyborgChrome,
      rimColor: _cyborgCrimson,
    );
    if (s >= -0.05) {
      final heartPulse = 0.88 + 0.12 * math.sin(visualTime * 2.0);
      final sternumPt = Iso3D.project(
        cx,
        cy,
        r * 0.47,
        0,
        (torsoZ0 + torsoZ1) * 0.54,
        c,
        s,
      );
      Iso3D.fillCircle(canvas, sternumPt, r * 0.21 * heartPulse, _cyborgAmber);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.15 * heartPulse, _cyborgCrimson);
      Iso3D.fillCircle(canvas, sternumPt, r * 0.07, Colors.white);
    }

    // Dorsal Valkyrie mechanical wings in front of back armor when facing away (`s < 0`)
    if (s < 0.0) {
      _drawChromeValkyrieWings3D(
        canvas,
        cx: cx,
        cy: cy,
        r: r,
        torsoZ0: torsoZ0,
        torsoZ1: torsoZ1,
        visualTime: visualTime,
        c: c,
        s: s,
      );
    }

    // Polished Chrome-Valkyrie helm + lateral cranial wings (`farSide` -> dome -> `nearSide`) + front V-visor!
    final headZ = torsoZ1 + r * 0.02;
    final headPt = Iso3D.project(cx, cy, r * 0.06, 0, headZ, c, s);
    void drawCranialWing(double wSide) {
      final wBase = Iso3D.project(
        cx,
        cy,
        r * 0.02,
        wSide * r * 0.30,
        headZ + r * 0.18,
        c,
        s,
      );
      final wTip = Iso3D.project(
        cx,
        cy,
        -r * 0.24,
        wSide * r * 0.62,
        headZ + r * 0.54,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, wBase, wTip, _cyborgChrome, 2.3);
      Iso3D.fillCircle(canvas, wTip, 1.2, _cyborgCrimson);
    }

    drawCranialWing(farSide);
    Iso3D.drawDome3D(
      canvas,
      cx: headPt.dx,
      cy: headPt.dy,
      zBase: 0,
      radius: r * 0.35,
      fullSphere: true,
      domeColor: _cyborgChrome,
      collarColor: _cyborgCrimson,
    );
    if (s >= -0.08) {
      final vLeft = Iso3D.project(
        cx,
        cy,
        r * 0.34,
        -r * 0.22,
        headZ + r * 0.26,
        c,
        s,
      );
      final vMid = Iso3D.project(
        cx,
        cy,
        r * 0.38,
        0,
        headZ + r * 0.16,
        c,
        s,
      );
      final vRight = Iso3D.project(
        cx,
        cy,
        r * 0.34,
        r * 0.22,
        headZ + r * 0.26,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, vLeft, vMid, _cyborgCrimson, 2.4);
      Iso3D.drawLineRound(canvas, vMid, vRight, _cyborgCrimson, 2.4);
      Iso3D.fillCircle(canvas, vMid, 1.1, _cyborgSolarCore);
    }
    drawCranialWing(nearSide);

    // Near-side pauldron, arm & weapon (in front of torso!)
    _drawChromeValkyrieLimbSide3D(
      canvas,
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

    // Biomechanical tactical halo/crest crowning the Valkyrie helm
    final crestZ = headZ + r * 0.56 + math.sin(visualTime) * 0.6;
    final crestCenter = Iso3D.project(cx, cy, 0, 0, crestZ, c, s);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crestCenter,
        width: r * 0.78,
        height: r * 0.78 * Iso3D.tiltY,
      ),
      _cyborgCrimson,
      1.6,
    );
    Iso3D.fillCircle(canvas, crestCenter, 1.5, _cyborgAmber);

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
    final whip = math.sin(visualTime * 2.0 + 2.4) * r * 0.24;
    final basePt =
        Iso3D.project(cx, cy, -r * 1.12, whip * 0.5, alt + r * 0.16, c, s);
    final tipPt =
        Iso3D.project(cx, cy, -r * 1.56, whip, alt + r * 0.08, c, s);
    Iso3D.drawLineRound(canvas, basePt, tipPt, _phageTeal, 3.0);
    Iso3D.drawLineRound(canvas, basePt, tipPt, _phageAcid, 1.3);
    Iso3D.fillCircle(canvas, tipPt, 2.2, _phageMagenta);
    Iso3D.fillCircle(canvas, tipPt, 1.1, Colors.white);
  }

  static void _drawPhageSerpentHead3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double alt,
    required double c,
    required double s,
  }) {
    final farSide = c >= 0.0 ? -1.0 : 1.0;

    void drawMandible(double side) {
      final jawRoot = Iso3D.project(
        cx,
        cy,
        r * 0.96,
        side * r * 0.24,
        alt + r * 0.26,
        c,
        s,
      );
      final jawMid = Iso3D.project(
        cx,
        cy,
        r * 1.28,
        side * r * 0.36,
        alt + r * 0.24,
        c,
        s,
      );
      final jawTip = Iso3D.project(
        cx,
        cy,
        r * 1.48,
        side * r * 0.18,
        alt + r * 0.18,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, jawRoot, jawMid, _phageTeal, 2.5);
      Iso3D.drawLineRound(canvas, jawMid, jawTip, _phageAcid, 2.0);
      Iso3D.fillCircle(canvas, jawTip, 1.4, Colors.white);
    }

    drawMandible(farSide);

    final headCenter =
        Iso3D.project(cx, cy, r * 0.96, 0, alt + r * 0.16, c, s);
    Iso3D.drawPrism3D(
      canvas,
      cx: headCenter.dx,
      cy: headCenter.dy,
      sides: 6,
      radiusBottom: r * 0.42,
      radiusTop: r * 0.28,
      zBottom: 0,
      zTop: r * 0.36,
      yaw: yaw,
      stretchX: 1.25,
      wallColor: _phageAbyss,
      roofColor: _phageChitin,
      rimColor: _phageMagenta,
    );
    final coreEye =
        Iso3D.project(cx, cy, r * 1.10, 0, alt + r * 0.38, c, s);
    Iso3D.fillCircle(canvas, coreEye, r * 0.15, _phageMagenta);
    Iso3D.fillCircle(canvas, coreEye, r * 0.08, _phageAcid);
    Iso3D.fillCircle(canvas, coreEye, r * 0.04, Colors.white);

    drawMandible(-farSide);
  }

  /// Shared bespoke 3D sculpture of `mnt_virus` (*Serpente Quântica Helicoide*):
  /// Counter-rotating double-helix body with nucleotide bridges, lateral holographic bio-fins,
  /// nanoviral tail stinger & armored Capsid-Viper head — strictly ordered `back-to-front`
  /// by `sin(yaw)` & `cos(yaw)` across all `360°`!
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
    final farSide = c >= 0.0 ? -1.0 : 1.0;

    // Longitudinal Painter's order (`wy = lx * s`):
    // `s >= 0` -> tail (`lx < 0`) is far, head (`lx > 0`) is near (`seg = 5..1`).
    // `s < 0`  -> head (`lx > 0`) is far, tail (`lx < 0`) is near (`seg = 1..5`).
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
        c: c,
        s: s,
      );
    }

    const bodySegs = 5;
    for (var step = 0; step < bodySegs; step++) {
      final seg = s >= 0.0 ? (bodySegs - 1 - step) : step; // 0 = front neck, 4 = rear
      final t = seg / (bodySegs - 1);
      final lx = r * (0.72 - t * 1.72);
      final nextSeg = s >= 0.0 ? (seg - 1) : (seg + 1);
      final phase = visualTime * 2.0 + seg * 1.08;
      final amp = r * (0.46 - t * 0.12);
      final lyA = math.sin(phase) * amp;
      final lzOffA = math.cos(phase) * r * 0.24;
      final zMid = alt + r * (0.28 - t * 0.06);

      // Lateral holographic bio-fins on central segments (`seg = 1, 2, 3`)
      void drawBioFin(double side) {
        if (seg < 1 || seg > 3) return;
        final finFlap = math.sin(visualTime * 2.0 + seg * 0.9) * r * 0.18;
        final fRoot =
            Iso3D.project(cx, cy, lx + r * 0.14, side * r * 0.24, zMid, c, s);
        final fTip = Iso3D.project(
          cx,
          cy,
          lx - r * 0.16,
          side * r * (1.16 - seg * 0.12),
          zMid + r * 0.22 + finFlap,
          c,
          s,
        );
        final fTrail = Iso3D.project(
          cx,
          cy,
          lx - r * 0.36,
          side * r * 0.28,
          zMid - r * 0.04,
          c,
          s,
        );
        Iso3D.scratchPath
          ..reset()
          ..moveTo(fRoot.dx, fRoot.dy)
          ..lineTo(fTip.dx, fTip.dy)
          ..lineTo(fTrail.dx, fTrail.dy)
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(seg.isOdd ? _phageTeal : _phageMagenta, 0.56),
        );
        Iso3D.drawLineRound(canvas, fRoot, fTip, _phageAcid, 1.1);
      }

      drawBioFin(farSide);

      final corePt = Iso3D.project(cx, cy, lx, 0, zMid, c, s);
      final ptA = Iso3D.project(cx, cy, lx, lyA, zMid + lzOffA, c, s);
      final ptB = Iso3D.project(cx, cy, lx, -lyA, zMid - lzOffA, c, s);

      // Connect helix strands to adjacent segment toward camera
      if (nextSeg >= 0 && nextSeg < bodySegs) {
        final nt = nextSeg / (bodySegs - 1);
        final nlx = r * (0.72 - nt * 1.72);
        final nPhase = visualTime * 2.0 + nextSeg * 1.08;
        final nAmp = r * (0.46 - nt * 0.12);
        final nlyA = math.sin(nPhase) * nAmp;
        final nlzOffA = math.cos(nPhase) * r * 0.24;
        final nzMid = alt + r * (0.28 - nt * 0.06);
        final nPtA = Iso3D.project(cx, cy, nlx, nlyA, nzMid + nlzOffA, c, s);
        final nPtB = Iso3D.project(cx, cy, nlx, -nlyA, nzMid - nlzOffA, c, s);
        final nCore = Iso3D.project(cx, cy, nlx, 0, nzMid, c, s);

        Iso3D.drawLineRound(canvas, corePt, nCore, _phageAbyss, 4.2);
        final aIsFar = (lyA * c) <= (-lyA * c);
        if (aIsFar) {
          Iso3D.drawLineRound(canvas, ptA, nPtA, primary, 2.8);
          Iso3D.drawLineRound(canvas, ptB, nPtB, accent, 2.6);
        } else {
          Iso3D.drawLineRound(canvas, ptB, nPtB, accent, 2.6);
          Iso3D.drawLineRound(canvas, ptA, nPtA, primary, 2.8);
        }
      }

      // Quantum nucleotide base-pair bridge across the double helix!
      Iso3D.drawLineRound(
        canvas,
        ptA,
        ptB,
        Iso3D.withAlpha(_phageAcid, 0.80),
        1.5,
      );
      Iso3D.fillCircle(canvas, corePt, r * (0.20 - t * 0.05), _phageChitin);
      final aNodeFar = (lyA * c) <= (-lyA * c);
      if (aNodeFar) {
        Iso3D.fillCircle(canvas, ptA, 2.1, _phageRoseCore);
        Iso3D.fillCircle(canvas, ptB, 2.1, _phageAcid);
      } else {
        Iso3D.fillCircle(canvas, ptB, 2.1, _phageAcid);
        Iso3D.fillCircle(canvas, ptA, 2.1, _phageRoseCore);
      }

      if (!ridden && seg == 1) {
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: corePt.dx,
          cy: corePt.dy,
          zCenter: r * 0.24,
          radius: r * 0.20,
          halfHeight: r * 0.26,
          spinAngle: yaw + visualTime,
          primary: _phageMagenta,
          accent: _phageTeal,
        );
      }

      drawBioFin(-farSide);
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
        c: c,
        s: s,
      );
    }
  }

  static void _drawPhageDorsalTentacle3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double r,
    required double torsoZ0,
    required double torsoZ1,
    required int idx,
    required double visualTime,
    required double c,
    required double s,
  }) {
    final side = idx < 2 ? -1.0 : 1.0;
    final isUpper = idx.isOdd;
    final sway = math.sin(visualTime * 2.0 + idx * 1.45) * r * 0.14;
    final root = Iso3D.project(
      cx,
      cy,
      -r * 0.24,
      side * r * (isUpper ? 0.26 : 0.34),
      isUpper ? torsoZ1 - r * 0.12 : torsoZ0 + r * 0.32,
      c,
      s,
    );
    final mid = Iso3D.project(
      cx,
      cy,
      -r * 0.62,
      side * r * (isUpper ? 0.86 : 1.02) + sway,
      isUpper ? torsoZ1 + r * 0.34 : torsoZ0 + r * 0.56,
      c,
      s,
    );
    final claw = Iso3D.project(
      cx,
      cy,
      r * (isUpper ? 0.12 : -0.18),
      side * r * (isUpper ? 1.08 : 1.18) + sway * 0.7,
      isUpper ? torsoZ1 + r * 0.48 : torsoZ0 + r * 0.38,
      c,
      s,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(root.dx, root.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, claw.dx, claw.dy);
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      isUpper ? _phageMagenta : _phageChitin,
      2.4,
      round: true,
    );
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      _phageTeal,
      1.0,
      round: true,
    );
    Iso3D.fillCircle(canvas, claw, 2.0, _phageAcid);
    Iso3D.fillCircle(canvas, claw, 1.0, Colors.white);
  }

  static void _drawPhageOmegaLimbSide3D(
    Canvas canvas, {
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
    // Faceted bio-capsid shoulder pauldron + injector spine
    final pSide = side * 0.68;
    Iso3D.drawPrism3D(
      canvas,
      cx: cx + (-pSide * r * s),
      cy: cy + (pSide * r * c) * Iso3D.tiltY,
      sides: 6,
      radiusBottom: r * 0.28,
      radiusTop: r * 0.20,
      zBottom: torsoZ1 - r * 0.24,
      zTop: torsoZ1 + r * 0.10,
      yaw: yaw,
      wallColor: _phageAbyss,
      roofColor: _phageMagenta,
      rimColor: _phageTeal,
    );

    if (side < 0.0) {
      // Left arm + pulsing nanoviral emitter focus
      final lShoulder = Iso3D.project(
        cx,
        cy,
        r * 0.06,
        -r * 0.70,
        torsoZ1 - r * 0.16,
        c,
        s,
      );
      final lEmitter = Iso3D.project(
        cx,
        cy,
        r * 0.52,
        -r * 0.76,
        torsoZ0 + r * 0.38,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, lShoulder, lEmitter, _phageChitin, 2.7);
      Iso3D.strokeCircle(canvas, lEmitter, r * 0.22, _phageMagenta, 1.1);
      Iso3D.fillCircle(canvas, lEmitter, 2.5, _phageTeal);
      Iso3D.fillCircle(canvas, lEmitter, 1.3, _phageAcid);
      return;
    }

    // Right arm + Wielded Weapon (`Foice Molecular "Paciente Zero-Ω"` when `hasUlt`)
    final rShoulder = Iso3D.project(
      cx,
      cy,
      r * 0.06,
      r * 0.70,
      torsoZ1 - r * 0.16,
      c,
      s,
    );
    final rGauntlet = Iso3D.project(
      cx,
      cy,
      r * 0.44,
      r * 0.72,
      torsoZ0 + r * 0.42,
      c,
      s,
    );
    Iso3D.drawLineRound(canvas, rShoulder, rGauntlet, _phageChitin, 2.7);
    Iso3D.fillCircle(canvas, rGauntlet, 2.2, _phageMagenta);

    if (hasUlt) {
      final shaftButt = Iso3D.project(
        cx,
        cy,
        -r * 0.52,
        r * 0.80,
        torsoZ0 + r * 0.18,
        c,
        s,
      );
      final hubPt = Iso3D.project(
        cx,
        cy,
        r * 1.26,
        r * 0.56,
        torsoZ0 + r * 0.70,
        c,
        s,
      );
      final hornBack = Iso3D.project(
        cx,
        cy,
        r * 1.02,
        r * 0.90,
        torsoZ0 + r * 0.94,
        c,
        s,
      );
      final bladeApex = Iso3D.project(
        cx,
        cy,
        r * 2.04,
        r * 0.40,
        torsoZ0 + r * 0.82,
        c,
        s,
      );
      final bladeBeak = Iso3D.project(
        cx,
        cy,
        r * 1.72,
        -r * 0.20,
        torsoZ0 + r * 0.58,
        c,
        s,
      );
      final innerCurve = Iso3D.project(
        cx,
        cy,
        r * 1.48,
        r * 0.26,
        torsoZ0 + r * 0.68,
        c,
        s,
      );

      void drawScytheCrescent() {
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
            innerCurve.dx,
            innerCurve.dy,
            hubPt.dx,
            hubPt.dy,
          )
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(_phageMagenta, 0.88),
        );
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageTeal, 1.8, round: true);
        // Incandescent white-emerald atomic cleavage edge along outer arc
        Iso3D.scratchPath
          ..reset()
          ..moveTo(hornBack.dx, hornBack.dy)
          ..quadraticBezierTo(
            bladeApex.dx,
            bladeApex.dy,
            bladeBeak.dx,
            bladeBeak.dy,
          );
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageAcid, 2.2, round: true);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 1.0, round: true);
        Iso3D.fillCircle(canvas, bladeBeak, 2.4, _phageAcid);
        Iso3D.fillCircle(canvas, bladeBeak, 1.2, Colors.white);
      }

      if (s < 0.0) drawScytheCrescent();

      // Helical bio-quantum shaft + capsid collar crystal
      Iso3D.drawLineRound(canvas, shaftButt, hubPt, _phageAbyss, 3.8);
      Iso3D.drawLineRound(canvas, shaftButt, hubPt, _phageTeal, 1.8);
      for (var h = 1; h <= 3; h++) {
        final ht = h * 0.25;
        final hx = shaftButt.dx + (hubPt.dx - shaftButt.dx) * ht;
        final hy = shaftButt.dy + (hubPt.dy - shaftButt.dy) * ht;
        Iso3D.fillCircle(
          canvas,
          Offset(hx, hy),
          1.6,
          h.isOdd ? _phageMagenta : _phageAcid,
        );
      }
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: hubPt.dx,
        cy: hubPt.dy,
        zCenter: 0,
        radius: r * 0.22,
        halfHeight: r * 0.28,
        spinAngle: yaw + visualTime,
        primary: _phageMagenta,
        accent: _phageTeal,
      );

      if (s >= 0.0) drawScytheCrescent();
    } else {
      final injectorTip = Iso3D.project(
        cx,
        cy,
        r * 0.92,
        r * 0.66,
        torsoZ0 + r * 0.46,
        c,
        s,
      );
      Iso3D.drawLineRound(canvas, rGauntlet, injectorTip, _phageMagenta, 2.4);
      Iso3D.fillCircle(canvas, injectorTip, 1.8, _phageAcid);
    }
  }

  /// Bespoke 3D volumetric model for **Character 6 — Nyx-Phage** (`hero_virus`):
  /// 0) `Solo`: Hovering bio-quantum Sovereign with segmented dark/magenta capsid mantle,
  ///    translucent thoracic chamber housing a glowing double-helix, 4 depth-sorted dorsal
  ///    synaptic tentacles (`360°`), crowned icosahedral cranium with triple quantum visor & nanoviral emitter;
  /// 1) `Montado`: Anatomically coupled onto the flying *Serpente Quântica Helicoide* (`mounted == true`)
  ///    with viral sync rings and back-to-front ordering across `0..2π`;
  /// 2) `Supremo`: Surrounded by an expanded Omega Bio-Quantum Halo and wielding the curved crescent
  ///    *Foice Molecular "Paciente Zero-Ω"* (`hasUlt == true`)!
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
    final baseAlt = mounted
        ? Iso3D.flyingHeroBaseAltitude + math.sin(visualTime) * 2.2
        : 2.0 + math.sin(visualTime) * 0.8;

    if (drawGroundShadow || !mounted) {
      Iso3D.drawGroundShadow3D(
        canvas,
        cx: cx,
        cy: cy,
        width: r * (mounted ? 2.20 : 2.00),
        depth: r * (mounted ? 1.88 : 1.80),
        altitudeZ: baseAlt,
      );
    }

    final auraY = cy - baseAlt * Iso3D.zScale;
    if (abilityReady || hasUlt) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * (hasUlt ? 2.54 : 2.38),
          height: r * (hasUlt ? 2.54 : 2.38) * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_phageMagenta, hasUlt ? 0.72 : 0.56),
        1.8,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 1.98,
          height: r * 1.98 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_phageTeal, 0.54),
        1.2,
      );
      if (hasUlt) {
        for (var k = 0; k < 4; k++) {
          final oa = yaw + visualTime + k * (math.pi * 0.5);
          final ox = cx + math.cos(oa) * r * 1.24;
          final oy = auraY + math.sin(oa) * r * 1.24 * Iso3D.tiltY;
          Iso3D.fillCircle(
            canvas,
            Offset(ox, oy),
            1.8,
            k.isEven ? _phageAcid : _phageRoseCore,
          );
        }
      }
    }

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final farSide = c >= 0.0 ? -1.0 : 1.0;
    final nearSide = -farSide;

    if (mounted) {
      final serpR = r * 1.02;
      final serpAlt = baseAlt - r * 0.18;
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
      // Viral sync ring + rider carapace greaves coupled to the Serpent's dorsal nodes
      final syncCenter = Offset(cx, cy - (baseAlt + r * 0.16) * Iso3D.zScale);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: syncCenter,
          width: r * 1.26,
          height: r * 1.26 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_phageAcid, 0.70),
        1.3,
      );
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final hip = Iso3D.project(
          cx,
          cy,
          -r * 0.04,
          side * r * 0.30,
          baseAlt + r * 0.34,
          c,
          s,
        );
        final clampPt = Iso3D.project(
          cx,
          cy,
          r * 0.18,
          side * r * 0.48,
          baseAlt + r * 0.10,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hip, clampPt, _phageAbyss, 2.8);
        Iso3D.fillCircle(canvas, clampPt, 1.8, _phageTeal);
      }
      if (s >= 0.0) {
        _drawPhageSerpentHead3D(
          canvas,
          cx: cx,
          cy: cy,
          r: serpR,
          yaw: yaw,
          alt: serpAlt,
          c: c,
          s: s,
        );
      }
    } else {
      // State 0 (Solo): Segmented dark/magenta capsid mantle skirt & articulated bio-legs
      for (var pass = 0; pass < 2; pass++) {
        final side = pass == 0 ? farSide : nearSide;
        final stride =
            math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.24;
        final hip = Iso3D.project(
          cx,
          cy,
          0,
          side * r * 0.26,
          baseAlt + r * 0.36,
          c,
          s,
        );
        final knee = Iso3D.project(
          cx,
          cy,
          stride * 0.6 + r * 0.08,
          side * r * 0.34,
          baseAlt + r * 0.18,
          c,
          s,
        );
        final foot = Iso3D.project(
          cx,
          cy,
          stride,
          side * r * 0.28,
          baseAlt * 0.35,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, hip, knee, _phageAbyss, 2.8);
        Iso3D.drawLineRound(canvas, knee, foot, _phageTeal, 2.2);
        Iso3D.fillCircle(canvas, knee, 1.5, _phageMagenta);
      }
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.58,
        radiusTop: r * 0.40,
        zBottom: baseAlt + r * 0.14,
        zTop: baseAlt + r * 0.46,
        yaw: yaw,
        wallColor: _phageObsidian,
        roofColor: _phageAbyss,
        rimColor: _phageMagenta,
      );
    }

    final torsoZ0 = baseAlt + (mounted ? r * 0.32 : r * 0.40);
    final torsoZ1 = torsoZ0 + r * 0.76;

    // Sort 4 dorsal synaptic tentacles by exact screen depth `wy = lx * s + ly * c`
    for (var k = 0; k < 4; k++) {
      final side = k < 2 ? -1.0 : 1.0;
      final ly = side * r * (k.isOdd ? 0.62 : 0.74);
      const lxFactor = -0.34;
      _depthIdx[k] = k;
      _depthVal[k] = (lxFactor * r) * s + ly * c;
    }
    _sortDepthIndicesAsc(4);

    // 1. Dorsal tentacles behind torso (`wy < 0`)
    for (var n = 0; n < 4; n++) {
      if (_depthVal[n] < 0.0) {
        _drawPhageDorsalTentacle3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          torsoZ0: torsoZ0,
          torsoZ1: torsoZ1,
          idx: _depthIdx[n],
          visualTime: visualTime,
          c: c,
          s: s,
        );
      }
    }

    // 2. Far-side pauldron, arm & weapon (occluded behind chest/back)
    _drawPhageOmegaLimbSide3D(
      canvas,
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

    // 3. Faceted hexagonal bio-quantum torso + translucent thoracic double-helix chamber
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 0.48,
      radiusTop: r * 0.58,
      zBottom: torsoZ0,
      zTop: torsoZ1,
      yaw: yaw,
      stretchX: 0.90,
      stretchY: 1.06,
      wallColor: _phageAbyss,
      roofColor: _phageChitin,
      rimColor: _phageMagenta,
    );
    if (s >= -0.06) {
      final chestBottom =
          Iso3D.project(cx, cy, r * 0.44, 0, torsoZ0 + r * 0.18, c, s);
      final chestTop =
          Iso3D.project(cx, cy, r * 0.46, 0, torsoZ1 - r * 0.14, c, s);
      final chestMid = Offset(
        (chestBottom.dx + chestTop.dx) * 0.5,
        (chestBottom.dy + chestTop.dy) * 0.5,
      );
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: chestMid,
          width: r * 0.42,
          height: r * 0.52,
        ),
        Iso3D.withAlpha(_phageTeal, 0.34),
      );
      // Glowing miniature double-helix inside thoracic core!
      final hL0 =
          Iso3D.project(cx, cy, r * 0.46, -r * 0.12, torsoZ0 + r * 0.22, c, s);
      final hR1 =
          Iso3D.project(cx, cy, r * 0.47, r * 0.12, torsoZ1 - r * 0.18, c, s);
      final hR0 =
          Iso3D.project(cx, cy, r * 0.46, r * 0.12, torsoZ0 + r * 0.22, c, s);
      final hL1 =
          Iso3D.project(cx, cy, r * 0.47, -r * 0.12, torsoZ1 - r * 0.18, c, s);
      Iso3D.drawLineRound(canvas, hL0, hR1, _phageMagenta, 1.5);
      Iso3D.drawLineRound(canvas, hR0, hL1, _phageAcid, 1.4);
      Iso3D.fillCircle(canvas, chestMid, r * 0.08, Colors.white);
    }

    // 4. Dorsal tentacles in front of torso (`wy >= 0` when viewed from rear)
    for (var n = 0; n < 4; n++) {
      if (_depthVal[n] >= 0.0) {
        _drawPhageDorsalTentacle3D(
          canvas,
          cx: cx,
          cy: cy,
          r: r,
          torsoZ0: torsoZ0,
          torsoZ1: torsoZ1,
          idx: _depthIdx[n],
          visualTime: visualTime,
          c: c,
          s: s,
        );
      }
    }

    // 5. Crowned Icosahedral Capsid Head + Triple Quantum Visor
    final headZ = torsoZ1 + r * 0.02;
    final headBase = Iso3D.project(cx, cy, r * 0.06, 0, headZ, c, s);
    Iso3D.drawPrism3D(
      canvas,
      cx: headBase.dx,
      cy: headBase.dy,
      sides: 6,
      radiusBottom: r * 0.34,
      radiusTop: r * 0.24,
      zBottom: 0,
      zTop: r * 0.42,
      yaw: yaw,
      wallColor: _phageChitin,
      roofColor: _phageMagenta,
      rimColor: _phageTeal,
    );
    if (s >= -0.08) {
      for (final vy in const <double>[-0.15, 0.0, 0.15]) {
        final eyePt = Iso3D.project(
          cx,
          cy,
          r * 0.36,
          vy * r,
          headZ + r * (vy == 0.0 ? 0.26 : 0.21),
          c,
          s,
        );
        Iso3D.fillCircle(
          canvas,
          eyePt,
          vy == 0.0 ? 1.6 : 1.2,
          vy == 0.0 ? _phageAcid : _phageTeal,
        );
      }
    }

    // 6. Near-side pauldron, arm & weapon (in front of torso!)
    _drawPhageOmegaLimbSide3D(
      canvas,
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

    // 7. Levitating Icosahedral Quantum Crown (expanded in Supreme State 2!)
    final crownZ = headZ + r * (hasUlt ? 0.68 : 0.60) + math.sin(visualTime) * 0.8;
    final crownCenter = Iso3D.project(cx, cy, r * 0.04, 0, crownZ, c, s);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: crownCenter,
        width: r * (hasUlt ? 1.00 : 0.82),
        height: r * (hasUlt ? 1.00 : 0.82) * Iso3D.tiltY,
      ),
      _phageMagenta,
      1.6,
    );
    if (hasUlt) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: crownCenter,
          width: r * 0.72,
          height: r * 0.72 * Iso3D.tiltY,
        ),
        _phageAcid,
        1.2,
      );
    }
    Iso3D.fillCircle(canvas, crownCenter, 1.9, _phageTeal);
    Iso3D.fillCircle(canvas, crownCenter, 1.0, Colors.white);

    if (shieldRatio > 0.05) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: torsoZ0 + r * 0.36,
        radius: r * 1.48,
        shieldColor: primary,
        intensity: (0.45 + shieldRatio * 0.45).clamp(0.35, 0.9),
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
        // `bld_solar` — Engenheiro Sináptico Lúmen-4: 6x6 pearl-gold synaptic engineer
        // with panoramic cyan bubble canopy, articulated molecular-matrix arm & pulsing rear photonic capacitor!
        _drawWheelsOrTracks3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          halfLen: r * 1.06,
          halfWid: r * 0.68,
          wheelPairs: 3,
          isTracked: false,
          hubColor: _solarGold,
        );
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: -r * 0.08,
          by: 0,
          zBottom: 2.2,
          zTop: r * 0.56,
          halfLenX: r * 0.96,
          halfWidY: r * 0.60,
          topTaper: 0.90,
          baseColor: _solarPlatinum,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );
        void drawRearCapacitor() {
          final capPulse = 0.72 + 0.28 * math.sin(visualTime * 2.0);
          final capPt = Iso3D.project(cx, cy, -r * 0.46, 0, r * 0.56, c, s);
          Iso3D.drawDome3D(
            canvas,
            cx: capPt.dx,
            cy: capPt.dy,
            zBase: 0,
            radius: r * 0.36,
            fullSphere: true,
            domeColor: _solarCyan,
            collarColor: _solarGold,
          );
          Iso3D.fillCircle(
            canvas,
            Offset(capPt.dx, capPt.dy - r * 0.18),
            r * 0.16 * capPulse,
            _solarCore,
          );
          final farRib = c >= 0.0 ? -0.46 : 0.46;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farRib : -farRib;
            final rib0 =
                Iso3D.project(cx, cy, -r * 0.78, side * r, r * 0.56, c, s);
            final rib1 =
                Iso3D.project(cx, cy, -r * 0.14, side * r, r * 0.88, c, s);
            Iso3D.drawLineRound(canvas, rib0, rib1, _solarGold, 1.8);
          }
        }

        void drawFrontCabinAndArm() {
          final cabPt = Iso3D.project(cx, cy, r * 0.52, 0, r * 0.56, c, s);
          final armBase =
              Iso3D.project(cx, cy, r * 0.78, r * 0.26, r * 0.48, c, s);
          final armElbow = Iso3D.project(
            cx,
            cy,
            r * 1.12,
            r * 0.34,
            r * 0.78 + math.sin(visualTime) * r * 0.08,
            c,
            s,
          );
          final armTip =
              Iso3D.project(cx, cy, r * 1.44, r * 0.10, r * 0.54, c, s);
          void drawArm() {
            Iso3D.drawLineRound(canvas, armBase, armElbow, _solarGold, 2.5);
            Iso3D.drawLineRound(canvas, armElbow, armTip, _solarPearl, 2.0);
            Iso3D.fillCircle(canvas, armTip, 2.6, _solarCyan);
            Iso3D.fillCircle(canvas, armTip, 1.3, Colors.white);
          }

          if (s < 0.0) drawArm();
          Iso3D.drawDome3D(
            canvas,
            cx: cabPt.dx,
            cy: cabPt.dy,
            zBase: 0,
            radius: r * 0.42,
            domeColor: _solarCyan,
            collarColor: _solarPearl,
          );
          if (s >= 0.0) drawArm();
        }

        if (s >= 0.0) {
          drawRearCapacitor();
          drawFrontCabinAndArm();
        } else {
          drawFrontCabinAndArm();
          drawRearCapacitor();
        }

      case FactionId.chromeCyborg:
        // `bld_cyborg` — Tecno-Forjador Vulcano-7: 360° Painter-sorted 8x8 heavy truck (`images.jpg`),
        // 4 wheel pairs with amber hubs, rear ribbed crucible bed with glowing molten slag/Mana,
        // forward beveled armored cab with front-only crimson visor & articulated servo-hydraulic plasma welding arm!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawSideWheels(double side) {
          for (var p = 0; p < 4; p++) {
            final t = (p / 3.0) * 2.0 - 1.0;
            final wx = t * r * 0.84;
            final pt = Iso3D.project(cx, cy, wx, side * r * 0.70, 2.4, c, s);
            Iso3D.fillCircle(canvas, pt, 3.2, const Color(0xFF09090B));
            Iso3D.fillCircle(canvas, pt, 1.4, _cyborgAmber);
          }
        }

        void drawRearCrucible() {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: -r * 0.30,
            by: 0,
            zBottom: 2.6,
            zTop: r * 0.80,
            halfLenX: r * 0.66,
            halfWidY: r * 0.62,
            topTaper: 0.90,
            baseColor: _cyborgTitaniumDark,
            topColor: _cyborgTitaniumMid,
            rimColor: _cyborgChromeShade,
          );
          // Incandescent molten slag / Mana glowing inside crucible bed
          final slagPt = Iso3D.project(cx, cy, -r * 0.30, 0, r * 0.82, c, s);
          final slagPulse = 0.86 + 0.14 * math.sin(visualTime * 2.0);
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: slagPt,
              width: r * 0.86 * slagPulse,
              height: r * 0.56 * Iso3D.tiltY * slagPulse,
            ),
            _cyborgCrimson,
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: slagPt,
              width: r * 0.54 * slagPulse,
              height: r * 0.34 * Iso3D.tiltY * slagPulse,
            ),
            _cyborgAmber,
          );
          Iso3D.fillCircle(canvas, slagPt, r * 0.14, _cyborgSolarCore);
        }

        void drawForwardCabAndWelder() {
          final armBase = Iso3D.project(
            cx,
            cy,
            r * 0.66,
            r * 0.48,
            r * 0.62,
            c,
            s,
          );
          final armElbow = Iso3D.project(
            cx,
            cy,
            r * 1.06,
            r * 0.54,
            r * 0.96 + math.sin(visualTime) * r * 0.08,
            c,
            s,
          );
          final armTorch = Iso3D.project(
            cx,
            cy,
            r * 1.40,
            r * 0.18,
            r * 0.64,
            c,
            s,
          );

          void drawWelderArm() {
            Iso3D.drawLineRound(canvas, armBase, armElbow, _cyborgAmber, 2.7);
            Iso3D.drawLineRound(canvas, armElbow, armTorch, _cyborgChrome, 2.1);
            Iso3D.fillCircle(canvas, armTorch, 2.6, _cyborgCrimson);
            Iso3D.fillCircle(canvas, armTorch, 1.3, _cyborgSolarCore);
          }

          if (farSide > 0.0 || s < -0.25) drawWelderArm();

          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.62,
            by: 0,
            zBottom: 2.6,
            zTop: r * 0.94,
            halfLenX: r * 0.38,
            halfWidY: r * 0.56,
            topTaper: 0.80,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChrome,
            rimColor: _cyborgCrimson,
          );
          if (s >= -0.10) {
            final vL = Iso3D.project(cx, cy, r * 0.96, -r * 0.34, r * 0.72, c, s);
            final vR = Iso3D.project(cx, cy, r * 0.96, r * 0.34, r * 0.72, c, s);
            Iso3D.drawLineRound(canvas, vL, vR, _cyborgCrimson, 2.4);
            Iso3D.drawLineRound(canvas, vL, vR, _cyborgSolarCore, 0.9);
          }

          if (nearSide > 0.0 && s >= -0.25) drawWelderArm();
        }

        drawSideWheels(farSide);
        if (s >= 0.0) {
          drawRearCrucible();
          drawForwardCabAndWelder();
        } else {
          drawForwardCabAndWelder();
          drawRearCrucible();
        }
        drawSideWheels(nearSide);

      case FactionId.axiomMachine:
        // `bld_axiom` — Drone Arquimedes-X (`ol4.jpg`): 360° Painter-sorted octagonal
        // dark-titanium & silver orbital drone, ventral annular mag-lev thruster,
        // rear Tesseract capacitor matrix, upper cyan optic dome & 2 articulated laser-pincer arms!
        final hover = 4.2 + math.sin(visualTime * 2.0) * 1.4;
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        // Ventral annular mag-lev thruster
        final ringOuterZ = cy - (hover - 1.2) * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, ringOuterZ),
            width: r * 1.44,
            height: r * 1.44 * Iso3D.tiltY,
          ),
          _axiomCyan,
          2.2,
        );
        final ringInnerZ = cy - (hover - 0.8) * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, ringInnerZ),
            width: r * 0.84,
            height: r * 0.84 * Iso3D.tiltY,
          ),
          _axiomLaser,
          1.4,
        );

        void drawRearTesseractCapacitors() {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: -r * 0.56,
            by: 0,
            zBottom: hover + r * 0.12,
            zTop: hover + r * 0.54,
            halfLenX: r * 0.28,
            halfWidY: r * 0.48,
            topTaper: 0.84,
            baseColor: _axiomHullDark,
            topColor: _axiomSilver,
            rimColor: _axiomCyan,
          );
          final capYaw = yaw + visualTime * 0.85;
          final capAnchor =
              Iso3D.project(cx, cy, -r * 0.58, 0, 0, c, s);
          Iso3D.drawBox3D(
            canvas,
            cx: capAnchor.dx,
            cy: capAnchor.dy,
            yaw: capYaw,
            zBottom: hover + r * 0.58,
            zTop: hover + r * 0.88,
            halfLenX: r * 0.18,
            halfWidY: r * 0.18,
            baseColor: _axiomCyan,
            topColor: Colors.white,
            rimColor: _axiomChrome,
          );
        }

        void drawFrontCompilerArms() {
          for (final side in <double>[farSide, nearSide]) {
            final shoulder = Iso3D.project(
              cx,
              cy,
              r * 0.58,
              side * r * 0.46,
              hover + r * 0.26,
              c,
              s,
            );
            final armSwing =
                math.sin(visualTime * 2.0 + (side < 0 ? 0.0 : 1.5)) *
                    r *
                    0.06;
            final elbow = Iso3D.project(
              cx,
              cy,
              r * 0.96,
              side * r * 0.56,
              hover + r * 0.34 + armSwing,
              c,
              s,
            );
            final wrist = Iso3D.project(
              cx,
              cy,
              r * 1.28,
              side * r * 0.26,
              hover + r * 0.22,
              c,
              s,
            );
            final jawUpper = Iso3D.project(
              cx,
              cy,
              r * 1.44,
              side * r * 0.14,
              hover + r * 0.30,
              c,
              s,
            );
            final jawLower = Iso3D.project(
              cx,
              cy,
              r * 1.44,
              side * r * 0.22,
              hover + r * 0.12,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, shoulder, elbow, _axiomHullMid, 2.5);
            Iso3D.fillCircle(canvas, elbow, 1.8, _axiomCyan);
            Iso3D.drawLineRound(canvas, elbow, wrist, _axiomChrome, 2.1);
            Iso3D.drawLineRound(canvas, wrist, jawUpper, _axiomLaser, 1.5);
            Iso3D.drawLineRound(canvas, wrist, jawLower, _axiomLaser, 1.5);
            Iso3D.fillCircle(canvas, jawUpper, 1.4, Colors.white);
          }
          final weldSpark =
              Iso3D.project(cx, cy, r * 1.42, 0, hover + r * 0.21, c, s);
          Iso3D.fillCircle(
            canvas,
            weldSpark,
            1.7 + 0.6 * math.sin(visualTime * 3.0).abs(),
            _axiomLaser,
          );
          Iso3D.fillCircle(canvas, weldSpark, 0.9, Colors.white);
        }

        if (s >= 0.0) {
          drawRearTesseractCapacitors();
        } else {
          drawFrontCompilerArms();
        }

        // Octagonal dark-titanium & mirrored-silver orbital hull
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.66,
          zBottom: hover,
          zTop: hover + r * 0.54,
          yaw: yaw + math.pi / 8,
          stretchX: 1.08,
          wallColor: _axiomHullDark,
          roofColor: _axiomSilver,
          rimColor: _axiomCyan,
        );
        // Upper cyan optic compilation dome
        final domeAnchor =
            Iso3D.project(cx, cy, r * 0.10, 0, hover + r * 0.54, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: domeAnchor.dx,
          cy: domeAnchor.dy,
          zBase: 0,
          radius: r * 0.36,
          domeColor: _axiomCyan,
          collarColor: _axiomChrome,
        );

        if (s >= 0.0) {
          drawFrontCompilerArms();
        } else {
          drawRearTesseractCapacitors();
        }

      case FactionId.astralAlien:
        // `bld_alien` — Tecelão Astral Acólito-9 (`ol4.jpg`): 360° Painter-sorted levitating
        // chrome-violet weaver probe with crescent-shield carapace, dorsal cyan warp core &
        // 3 articulated dimensional-weaving arms converging on a frontal focal prism!
        final hover = 4.2 + math.sin(visualTime * 2.0) * 1.4;
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        // Ventral warp-levitation ring
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy - (hover - 1.0) * Iso3D.zScale),
            width: r * 1.38,
            height: r * 1.38 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(_veyrWarpCyan, 0.72),
          1.6,
        );

        void drawRearCrescentProngs() {
          for (final side in <double>[farSide, nearSide]) {
            final pBase = Iso3D.project(
              cx,
              cy,
              -r * 0.34,
              side * r * 0.54,
              hover + r * 0.24,
              c,
              s,
            );
            final pTip = Iso3D.project(
              cx,
              cy,
              -r * 0.88,
              side * r * 0.78,
              hover + r * 0.36,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, pBase, pTip, _veyrChromeShade, 2.6);
            Iso3D.fillCircle(canvas, pTip, 1.5, _veyrQuasarViolet);
          }
        }

        void drawWeavingArmsAndPrism() {
          final prismFocal = Iso3D.project(
            cx,
            cy,
            r * 1.32,
            0,
            hover + r * 0.28 + math.sin(visualTime * 2.0) * r * 0.05,
            c,
            s,
          );
          // 1) Far lateral weaving arm, 2) Dorsal third weaving arm, 3) Near lateral weaving arm
          for (var armIdx = 0; armIdx < 3; armIdx++) {
            final isDorsal = armIdx == 1;
            final side = armIdx == 0 ? farSide : (armIdx == 2 ? nearSide : 0.0);
            final shoulder = Iso3D.project(
              cx,
              cy,
              isDorsal ? r * 0.36 : r * 0.52,
              side * r * 0.52,
              hover + (isDorsal ? r * 0.58 : r * 0.26),
              c,
              s,
            );
            final elbow = Iso3D.project(
              cx,
              cy,
              r * 0.94,
              side * r * 0.62,
              hover +
                  (isDorsal ? r * 0.68 : r * 0.30) +
                  math.sin(visualTime * 2.0 + armIdx * 1.1) * r * 0.05,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, shoulder, elbow, _veyrChrome, 2.2);
            Iso3D.fillCircle(canvas, elbow, 1.5, _veyrQuasarViolet);
            Iso3D.drawLineRound(canvas, elbow, prismFocal, _veyrWarpCyan, 1.6);
          }
          Iso3D.fillCircle(canvas, prismFocal, 2.9, _veyrMagenta);
          Iso3D.fillCircle(canvas, prismFocal, 1.8, _veyrWarpCyan);
          Iso3D.fillCircle(canvas, prismFocal, 0.95, _veyrNeutronWhite);
        }

        if (s >= 0.0) {
          drawRearCrescentProngs();
        } else {
          drawWeavingArmsAndPrism();
        }

        // Crescent-shielded chrome-violet carapace + dorsal cyan warp core
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.86,
          radiusTop: r * 0.62,
          zBottom: hover,
          zTop: hover + r * 0.54,
          yaw: yaw,
          stretchX: 1.06,
          stretchY: 1.14,
          wallColor: _veyrIndigo,
          roofColor: _veyrChrome,
          rimColor: _veyrQuasarViolet,
        );
        final coreAnchor =
            Iso3D.project(cx, cy, r * 0.04, 0, hover + r * 0.54, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: coreAnchor.dx,
          cy: coreAnchor.dy,
          zBase: 0,
          radius: r * 0.34,
          domeColor: _veyrWarpCyan,
          collarColor: _veyrChromeShade,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(coreAnchor.dx, coreAnchor.dy - r * 0.14),
          r * 0.12,
          _veyrNeutronWhite,
        );

        if (s >= 0.0) {
          drawWeavingArmsAndPrism();
        } else {
          drawRearCrescentProngs();
        }

      case FactionId.gaiaMonster:
        // `bld_gaia` — Simbionte Construtor Larva-Mestre: 360° Painter-sorted hexapod
        // scarab-larval bio-weaver with 6 chitinous legs, luminous Mana-sap abdomen & crystal mandibles!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final legOrder =
            s >= 0.0 ? const <int>[0, 1, 2] : const <int>[2, 1, 0];

        void drawSymbioteLegs(double side) {
          for (final leg in legOrder) {
            final lx = (leg - 1) * r * 0.50;
            final step =
                math.sin(walkPhase + leg * 1.2 + (side < 0 ? 0.0 : math.pi)) *
                    r *
                    0.18;
            Iso3D.drawArticulatedLeg3D(
              canvas,
              cx: cx,
              cy: cy,
              yaw: yaw,
              hipLx: lx,
              hipLy: side * r * 0.40,
              hipLz: r * 0.34,
              footLx: lx + step,
              footLy: side * r * 0.96,
              kneeLiftZ: r * 0.22,
              femurColor: _gaiaCarapaceMid,
              tibiaColor: _gaiaLime,
              jointGlow: _gaiaSynapseCyan,
              thickness: 2.0,
            );
          }
        }

        void drawManaSapAbdomen() {
          final abdPt =
              Iso3D.project(cx, cy, -r * 0.48, 0, r * 0.48, c, s);
          Iso3D.drawDome3D(
            canvas,
            cx: abdPt.dx,
            cy: abdPt.dy,
            zBase: 0,
            radius: r * 0.46,
            fullSphere: true,
            domeColor: _gaiaLime,
            collarColor: _gaiaEmerald,
          );
          final sapCore =
              Iso3D.project(cx, cy, -r * 0.52, 0, r * 0.56, c, s);
          Iso3D.fillCircle(
            canvas,
            sapCore,
            r * 0.16,
            Iso3D.withAlpha(_gaiaAmber, 0.88),
          );
        }

        void drawWeavingMandibles() {
          void drawSingleMandible(double side) {
            final p0 = Iso3D.project(
              cx,
              cy,
              r * 0.68,
              side * r * 0.34,
              r * 0.40,
              c,
              s,
            );
            final p1 = Iso3D.project(
              cx,
              cy,
              r * 1.18,
              side * r * 0.16,
              r * 0.36,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, p0, p1, _gaiaIvory, 2.2);
          }

          drawSingleMandible(farSide);
          final sparkPt = Iso3D.project(cx, cy, r * 1.16, 0, r * 0.38, c, s);
          Iso3D.fillCircle(
            canvas,
            sparkPt,
            1.8 + math.sin(visualTime * 2.0).abs() * 0.8,
            _gaiaSynapseCyan,
          );
          drawSingleMandible(nearSide);
        }

        drawSymbioteLegs(farSide);
        if (s >= 0.0) {
          drawManaSapAbdomen();
        } else {
          drawWeavingMandibles();
        }
        // Beveled chitinous cephalothorax
        Iso3D.drawPrism3D(
          canvas,
          cx: Iso3D.project(cx, cy, r * 0.22, 0, 0, c, s).dx,
          cy: Iso3D.project(cx, cy, r * 0.22, 0, 0, c, s).dy,
          sides: 6,
          radiusBottom: r * 0.54,
          radiusTop: r * 0.40,
          zBottom: r * 0.24,
          zTop: r * 0.72,
          yaw: yaw,
          stretchX: 1.14,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaLime,
        );
        if (s >= 0.0) {
          drawWeavingMandibles();
        } else {
          drawManaSapAbdomen();
        }
        drawSymbioteLegs(nearSide);

      case FactionId.phageVirus:
        // `bld_virus` — Vetor Replicante Cápside-Alfa: T4 Bacteriophage constructor with
        // 6 articulated injector legs sorted back-to-front in 360°, metallic cervical collar,
        // faceted icosahedral capsid head housing visible quantum DNA & forward replicator beam!
        for (var k = 0; k < 6; k++) {
          final la = yaw + 0.32 + k * (math.pi / 3.0);
          _depthIdx[k] = k;
          _depthVal[k] = math.sin(la); // exact `wy` ordering on unit circle!
        }
        _sortDepthIndicesAsc(6);

        void drawPhageLeg(int idx) {
          final la = yaw + 0.32 + idx * (math.pi / 3.0);
          final step = math.sin(walkPhase + idx * 1.15) * r * 0.14;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: la,
            hipLx: r * 0.28,
            hipLy: 0,
            hipLz: r * 0.40,
            footLx: r * 1.06 + step,
            footLy: 0,
            kneeLiftZ: r * 0.30,
            femurColor: _phageChitin,
            tibiaColor: _phageTeal,
            jointGlow: _phageMagenta,
            thickness: 2.0,
          );
        }

        void drawReplicatorProbe() {
          final pBase = Iso3D.project(cx, cy, r * 0.34, 0, r * 0.42, c, s);
          final pTip = Iso3D.project(cx, cy, r * 1.32, 0, r * 0.32, c, s);
          Iso3D.drawLineRound(canvas, pBase, pTip, _phageTeal, 2.4);
          Iso3D.drawLineRound(canvas, pBase, pTip, _phageAcid, 1.0);
          Iso3D.fillCircle(canvas, pTip, 2.3, _phageMagenta);
          Iso3D.fillCircle(canvas, pTip, 1.1, Colors.white);
        }

        // 1. Far bacteriophage legs (`wy < 0`)
        for (var n = 0; n < 6; n++) {
          if (_depthVal[n] < 0.0) drawPhageLeg(_depthIdx[n]);
        }
        if (s < 0.0) drawReplicatorProbe();

        // 2. Contractile tail sheath + metallic cervical collar + faceted icosahedral capsid head
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: cx,
          cy: cy,
          radiusBottom: r * 0.28,
          radiusTop: r * 0.24,
          zBottom: r * 0.18,
          zTop: r * 0.64,
          waistScale: 0.86,
          bodyColor: _phageAbyss,
          bandColor: _phageTeal,
          innerCoreColor: _phageAcid,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.62,
          radiusTop: r * 0.44,
          zBottom: r * 0.62,
          zTop: r * 1.24,
          yaw: yaw,
          wallColor: _phageChitin,
          roofColor: _phageMagenta,
          rimColor: _phageTeal,
        );
        // Visible quantum DNA spark inside translucent capsid window
        final dnaCenter = Offset(cx, cy - r * 0.94 * Iso3D.zScale);
        Iso3D.fillCircle(canvas, dnaCenter, r * 0.20, Iso3D.withAlpha(_phageTeal, 0.72));
        Iso3D.fillCircle(canvas, dnaCenter, r * 0.11, _phageAcid);
        Iso3D.fillCircle(canvas, dnaCenter, r * 0.05, Colors.white);

        // 3. Near bacteriophage legs (`wy >= 0`) & forward replicator needle
        if (s >= 0.0) drawReplicatorProbe();
        for (var n = 0; n < 6; n++) {
          if (_depthVal[n] >= 0.0) drawPhageLeg(_depthIdx[n]);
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
      // `mon_axiom` — Aracno-Chaos Polimórfico (`7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`):
      // 360° Painter-sorted quadruped arachnid walker (4 multi-articulated legs sorted back-to-front,
      // beveled lower chassis, multi-plate cephalothorax + specular chrome dome, front red/cyan
      // optical sensor array & twin sub-frontal polymorphic Gauss cannons)!
      const chaosCrimson = _axiomOpticRed;
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final firstLx = s >= 0.0 ? -r * 0.54 : r * 0.54;
      final secondLx = -firstLx;

      void drawChaosLegsSide(double side) {
        for (final lx in <double>[firstLx, secondLx]) {
          final phaseOff =
              (lx < 0 ? 0.0 : math.pi * 0.55) + (side < 0 ? 0.0 : math.pi);
          final step = math.sin(walkPhase + phaseOff) * r * 0.26;
          final coxa = Iso3D.project(
            cx,
            cy,
            lx * 0.48,
            side * r * 0.36,
            r * 0.44,
            c,
            s,
          );
          final hip = Iso3D.project(
            cx,
            cy,
            lx * 0.68,
            side * r * 0.52,
            r * 0.52,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, coxa, hip, _axiomHullMid, 3.2);
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            hipLx: lx * 0.68,
            hipLy: side * r * 0.52,
            hipLz: r * 0.52,
            footLx: lx * 1.48 + step,
            footLy: side * r * 1.30,
            kneeLiftZ: r * 0.50,
            femurColor: _axiomChrome,
            tibiaColor: chaosCrimson,
            jointGlow: _axiomCyan,
            thickness: 2.7,
          );
        }
      }

      void drawPolymorphicTwinCannons() {
        for (final side in <double>[farSide * 0.30, nearSide * 0.30]) {
          final b0 =
              Iso3D.project(cx, cy, r * 0.42, side * r, r * 0.34, c, s);
          final b1 =
              Iso3D.project(cx, cy, r * 1.24, side * r * 0.82, r * 0.30, c, s);
          Iso3D.drawLineRound(canvas, b0, b1, _axiomHullDark, 2.8);
          Iso3D.drawLineRound(canvas, b0, b1, _axiomSilver, 1.4);
          Iso3D.fillCircle(canvas, b1, 1.6, _axiomLaser);
        }
      }

      // 1. Far-side articulated legs
      drawChaosLegsSide(farSide);
      if (s < 0.0) drawPolymorphicTwinCannons();

      // 2. Beveled lower dark-titanium octagonal chassis
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.64,
        radiusTop: r * 0.74,
        zBottom: r * 0.26,
        zTop: r * 0.52,
        yaw: yaw + math.pi / 8,
        wallColor: _axiomHullDark,
        roofColor: _axiomHullMid,
        rimColor: _axiomCyan,
      );

      // 3. Multi-plate armored cephalothorax collar + bulbous specular chrome dome
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.72,
        radiusTop: r * 0.58,
        zBottom: r * 0.52,
        zTop: r * 0.72,
        yaw: yaw,
        stretchX: 1.08,
        wallColor: _axiomHullMid,
        roofColor: _axiomSilver,
        rimColor: _axiomChrome,
      );
      Iso3D.drawDome3D(
        canvas,
        cx: cx,
        cy: cy,
        zBase: r * 0.66,
        radius: r * 0.62,
        fullSphere: true,
        domeColor: _axiomSilver,
        collarColor: _axiomCyan,
      );

      // 4. Front red/cyan Chaos optical sensor matrix (`s >= -0.10`)
      if (s >= -0.10) {
        final eyeCenter =
            Iso3D.project(cx, cy, r * 0.60, 0, r * 0.80, c, s);
        Iso3D.fillCircle(canvas, eyeCenter, 2.3, chaosCrimson);
        Iso3D.fillCircle(canvas, eyeCenter, 1.0, Colors.white);
        for (final side in const <double>[-0.28, 0.28]) {
          final subEye =
              Iso3D.project(cx, cy, r * 0.52, side * r, r * 0.76, c, s);
          Iso3D.fillCircle(canvas, subEye, 1.5, _axiomLaser);
        }
      }

      if (s >= 0.0) drawPolymorphicTwinCannons();
      // 5. Near-side articulated legs
      drawChaosLegsSide(nearSide);
      return;
    }

    if (faction == FactionId.solarHuman) {
      // `mon_solar` — Serafim de Plasma Vivente: levitating astral guardian with
      // 6 seraphic wings in 3 stepped pairs (gold, cyan, solar-white), faceted octahedral-humanoid
      // body, and gyroscopic noospheric Ophanim rings orbiting the chest!
      final flap = math.sin(visualTime * 2.0) * r * 0.34;
      final wingGold = Iso3D.withAlpha(_solarGold, 0.84);
      final wingCyan = Iso3D.withAlpha(_solarCyan, 0.86);
      final wingWhite = Iso3D.withAlpha(_solarCore, 0.90);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      void drawSeraphWingsSide(double side) {
        for (var tier = 0; tier < 3; tier++) {
          final zOff = tier * r * 0.32;
          final span = tier == 1 ? 1.72 : (tier == 0 ? 1.38 : 1.16);
          final sweepX = -r * (0.28 + tier * 0.18);
          final phaseSign = tier == 1 ? 1.0 : (tier == 0 ? -0.75 : 0.60);
          final wCol =
              tier == 0 ? wingGold : (tier == 1 ? wingCyan : wingWhite);
          final root = Iso3D.project(
            cx,
            cy,
            0,
            side * r * 0.22,
            alt + r * 0.34 + zOff,
            c,
            s,
          );
          final mid = Iso3D.project(
            cx,
            cy,
            r * 0.08,
            side * r * span * 0.62,
            alt + r * 0.66 + zOff + flap * phaseSign * 0.6,
            c,
            s,
          );
          final tip = Iso3D.project(
            cx,
            cy,
            sweepX,
            side * r * span,
            alt + r * 0.86 + zOff + flap * phaseSign,
            c,
            s,
          );
          final trail = Iso3D.project(
            cx,
            cy,
            -r * 0.72,
            side * r * (span * 0.38),
            alt + r * 0.22 + zOff,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(root.dx, root.dy)
            ..lineTo(mid.dx, mid.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(trail.dx, trail.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, wCol);
          Iso3D.drawLineRound(canvas, root, tip, Colors.white, 1.1);
        }
      }

      // 1. Far-side 3 seraphic wings (behind body)
      drawSeraphWingsSide(farSide);

      // 2. Faceted octahedral-humanoid seraphic torso + solar heart + visored crown
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.42,
        radiusTop: r * 0.54,
        zBottom: alt + r * 0.24,
        zTop: alt + r * 0.94,
        yaw: yaw,
        wallColor: _solarPlatinum,
        roofColor: _solarPearl,
        rimColor: _solarGold,
      );
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.62,
        radius: r * 0.44,
        halfHeight: r * 0.64,
        spinAngle: yaw + visualTime,
        primary: _solarCyan,
        accent: _solarGold,
      );
      final helmPt = Iso3D.project(cx, cy, r * 0.06, 0, alt + r * 0.96, c, s);
      Iso3D.drawDome3D(
        canvas,
        cx: helmPt.dx,
        cy: helmPt.dy,
        zBase: 0,
        radius: r * 0.26,
        fullSphere: true,
        domeColor: _solarPearl,
        collarColor: _solarGold,
      );

      // 3. Near-side 3 seraphic wings (in front of body)
      drawSeraphWingsSide(nearSide);

      // 4. Intersecting gyroscopic noospheric Ophanim rings orbiting the chest
      final chestCenter = Offset(cx, cy - (alt + r * 0.64) * Iso3D.zScale);
      for (var ringIdx = 0; ringIdx < 2; ringIdx++) {
        final tilt = (ringIdx == 0 ? 0.42 : -0.42) +
            math.sin(visualTime + ringIdx * 1.5) * 0.22;
        canvas.save();
        canvas.translate(chestCenter.dx, chestCenter.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.62,
            height: r * 1.62 * Iso3D.tiltY * 0.62,
          ),
          Iso3D.withAlpha(ringIdx == 0 ? _solarGold : _solarCyan, 0.82),
          1.5,
        );
        final eyeAng = visualTime + ringIdx * math.pi;
        final ex = math.cos(eyeAng) * r * 0.81;
        final ey = math.sin(eyeAng) * r * 0.81 * Iso3D.tiltY * 0.31;
        Iso3D.fillCircle(canvas, Offset(ex, ey), 2.0, Colors.white);
        canvas.restore();
      }
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `mon_alien` — Leviatã do Vácuo Estelar: 360° Painter-sorted cosmic abyssal predator
      // in low levitation, 5-segment chitin-crystalline indigo-violet carapace, cyan dorsal spines,
      // pulsing thoracic antimatter core & sinusoidal gravitational tentacles/mandibles!
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      void drawGravitationalTentacles(double side) {
        for (var idx = 0; idx < 2; idx++) {
          final baseLx = idx == 0 ? r * 0.44 : -r * 0.14;
          final lash = math.sin(
                visualTime * 2.0 + idx * 1.4 + (side < 0 ? 0.0 : math.pi),
              ) *
              r *
              0.24;
          final t0 = Iso3D.project(
            cx,
            cy,
            baseLx,
            side * r * 0.40,
            alt + r * 0.36,
            c,
            s,
          );
          final tMid = Iso3D.project(
            cx,
            cy,
            baseLx + r * 0.18,
            side * r * 0.88 + lash * 0.5,
            alt + r * 0.24,
            c,
            s,
          );
          final tTip = Iso3D.project(
            cx,
            cy,
            baseLx - r * 0.10 + lash,
            side * r * 1.20,
            alt + r * 0.08,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, t0, tMid, _veyrIndigo, 2.6);
          Iso3D.drawLineRound(canvas, tMid, tTip, _veyrQuasarViolet, 1.9);
          Iso3D.fillCircle(canvas, tTip, 1.4, _veyrWarpCyan);
        }
      }

      void drawQuasarMandibles() {
        for (final side in <double>[farSide, nearSide]) {
          final jaw0 = Iso3D.project(
            cx,
            cy,
            r * 0.96,
            side * r * 0.34,
            alt + r * 0.44,
            c,
            s,
          );
          final jawMid = Iso3D.project(
            cx,
            cy,
            r * 1.32,
            side * r * 0.48,
            alt + r * 0.40,
            c,
            s,
          );
          final jawTip = Iso3D.project(
            cx,
            cy,
            r * 1.56,
            side * r * 0.18,
            alt + r * 0.36,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, jaw0, jawMid, _veyrChrome, 2.5);
          Iso3D.drawLineRound(canvas, jawMid, jawTip, _veyrMagenta, 2.0);
          Iso3D.fillCircle(canvas, jawTip, 1.3, _veyrWarpCyan);
        }
        final mawPt = Iso3D.project(cx, cy, r * 1.26, 0, alt + r * 0.42, c, s);
        Iso3D.fillCircle(canvas, mawPt, 2.2, _veyrMagenta);
        Iso3D.fillCircle(canvas, mawPt, 1.1, _veyrQuasarCore);
      }

      drawGravitationalTentacles(farSide);
      if (s < 0.0) drawQuasarMandibles();

      for (var stepIdx = 0; stepIdx < 5; stepIdx++) {
        final seg = s >= 0.0 ? (4 - stepIdx) : stepIdx;
        final t = seg / 4.0;
        final lx = r * (0.88 - t * 2.04);
        final sway =
            math.sin(visualTime * 2.0 + seg * 0.95) * r * (0.10 + t * 0.28);
        final lz = alt +
            r * (0.48 - t * 0.14) +
            math.cos(visualTime * 2.0 + seg) * 1.2;
        final segAnchor = Iso3D.project(cx, cy, lx, sway, 0, c, s);
        final segR = r * (0.58 - t * 0.24);
        Iso3D.drawPrism3D(
          canvas,
          cx: segAnchor.dx,
          cy: segAnchor.dy,
          sides: 6,
          radiusBottom: segR,
          radiusTop: segR * 0.78,
          zBottom: lz - segR * 0.35,
          zTop: lz + segR * 0.52,
          yaw: yaw,
          wallColor: seg.isEven ? _veyrObsidian : _veyrIndigo,
          roofColor: seg == 0 ? _veyrChrome : _veyrQuasarViolet,
          rimColor: seg == 0 ? _veyrWarpCyan : _veyrChromeShade,
        );
        final spBase =
            Iso3D.project(cx, cy, lx, sway, lz + segR * 0.52, c, s);
        final spTip = Iso3D.project(
          cx,
          cy,
          lx - r * 0.14,
          sway,
          lz + segR * 1.12,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, spBase, spTip, _veyrWarpCyan, 2.0);
        Iso3D.fillCircle(canvas, spTip, 1.1, _veyrNeutronWhite);
        if (seg == 1) {
          final corePt =
              Iso3D.project(cx, cy, lx, sway, lz + segR * 0.56, c, s);
          Iso3D.fillCircle(canvas, corePt, segR * 0.38, _veyrMagenta);
          Iso3D.fillCircle(canvas, corePt, segR * 0.20, _veyrQuasarCore);
        }
      }

      if (s >= 0.0) drawQuasarMandibles();
      drawGravitationalTentacles(nearSide);
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `mon_gaia` — Carnifex Dracônico Esmeralda: 360° theropod-draconic apex predator
      // with counter-balancing tail, digitigrade hind legs, twin scythe fore-claws, dorsal crystal spines & neuro-acid jaws!
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      void drawCarnifexTail() {
        final whip = math.sin(walkPhase) * r * 0.22;
        final t0 = Iso3D.project(cx, cy, -r * 0.56, 0, r * 0.54, c, s);
        final t1 =
            Iso3D.project(cx, cy, -r * 1.06, whip * 0.5, r * 0.48, c, s);
        final t2 = Iso3D.project(cx, cy, -r * 1.48, whip, r * 0.42, c, s);
        Iso3D.drawLineRound(canvas, t0, t1, _gaiaCarapaceMid, 3.4);
        Iso3D.drawLineRound(canvas, t1, t2, _gaiaEmerald, 2.3);
        Iso3D.fillCircle(canvas, t2, 1.8, _gaiaLime);
      }

      void drawCarnifexLimbs(double side) {
        final stride =
            math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.26;
        // Powerful digitigrade hind leg
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: -r * 0.16,
          hipLy: side * r * 0.40,
          hipLz: r * 0.52,
          footLx: -r * 0.10 + stride,
          footLy: side * r * 0.66,
          kneeLiftZ: r * 0.26,
          femurColor: _gaiaCarapaceDark,
          tibiaColor: _gaiaEmerald,
          jointGlow: _gaiaLime,
          thickness: 2.9,
        );
        // Twin scythe-like raptorial fore-talons (far -> near)
        final shoulder = Iso3D.project(
          cx,
          cy,
          r * 0.46,
          side * r * 0.42,
          r * 0.62,
          c,
          s,
        );
        final elbow = Iso3D.project(
          cx,
          cy,
          r * 0.68,
          side * r * 0.64,
          r * 0.46,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, shoulder, elbow, _gaiaEmerald, 2.3);
        final clawOrder = c >= 0.0
            ? const <double>[-0.08, 0.10]
            : const <double>[0.10, -0.08];
        for (final clawOff in clawOrder) {
          final scytheTip = Iso3D.project(
            cx,
            cy,
            r * 1.18,
            side * r * (0.40 + clawOff),
            r * (0.28 + clawOff * 0.4),
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, elbow, scytheTip, _gaiaIvory, 2.0);
          Iso3D.fillCircle(canvas, scytheTip, 1.2, _gaiaLime);
        }
      }

      void drawCarnifexHeadJaws() {
        final neck = Iso3D.project(cx, cy, r * 0.66, 0, r * 0.74, c, s);
        final skull = Iso3D.project(cx, cy, r * 1.06, 0, r * 0.84, c, s);
        void drawJawSide(double side) {
          final jawTip = Iso3D.project(
            cx,
            cy,
            r * 1.40,
            side * r * 0.20,
            r * 0.74,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, skull, jawTip, _gaiaIvory, 1.9);
        }

        drawJawSide(farSide);
        Iso3D.drawLineRound(canvas, neck, skull, _gaiaCarapaceMid, 4.2);
        final acidMaw = Iso3D.project(cx, cy, r * 1.24, 0, r * 0.76, c, s);
        Iso3D.fillCircle(canvas, acidMaw, 2.0, _gaiaLime);
        Iso3D.fillCircle(canvas, acidMaw, 1.0, _gaiaSynapseCyan);
        drawJawSide(nearSide);
      }

      if (s >= 0.0) drawCarnifexTail();
      drawCarnifexLimbs(farSide);
      if (s < 0.0) drawCarnifexHeadJaws();

      // Forward-lunging armored theropod torso + luminescent dorsal crystal spine row
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.74,
        radiusTop: r * 0.52,
        zBottom: r * 0.34,
        zTop: r * 0.88,
        yaw: yaw,
        stretchX: 1.26,
        stretchY: 0.82,
        wallColor: _gaiaCarapaceDark,
        roofColor: _gaiaCarapaceMid,
        rimColor: _gaiaEmerald,
      );
      final spineOrder = s >= 0.0
          ? const <double>[-0.48, -0.14, 0.20, 0.52]
          : const <double>[0.52, 0.20, -0.14, -0.48];
      for (final sx in spineOrder) {
        final spBase = Iso3D.project(cx, cy, sx * r, 0, r * 0.88, c, s);
        final spTip =
            Iso3D.project(cx, cy, (sx - 0.14) * r, 0, r * 1.30, c, s);
        Iso3D.drawLineRound(canvas, spBase, spTip, _gaiaLime, 2.3);
        Iso3D.fillCircle(canvas, spTip, 1.2, _gaiaSynapseCyan);
      }

      if (s >= 0.0) drawCarnifexHeadJaws();
      drawCarnifexLimbs(nearSide);
      if (s < 0.0) drawCarnifexTail();
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `mon_cyborg` — Quimera Cromo-Carniceira: 360° Painter-sorted biomechanical assault predator
      // with muscular-hydraulic articulated legs, serrated twin thermal fore-claws, ribbed carapace,
      // pressurized synthetic blood dorsal chamber, armored predator skull & dorsal plasma/flame cannon!
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      void drawChimeraFlank(double side) {
        for (final lx in <double>[-r * 0.48, r * 0.44]) {
          final step = math.sin(walkPhase + lx * 0.8 + side) * r * 0.24;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            hipLx: lx,
            hipLy: side * r * 0.44,
            hipLz: r * 0.44,
            footLx: lx + step,
            footLy: side * r * 0.96,
            kneeLiftZ: r * 0.28,
            femurColor: _cyborgCrimson,
            tibiaColor: _cyborgTitaniumDark,
            jointGlow: _cyborgAmber,
            thickness: 2.6,
          );
        }
        // Twin serrated incandescent thermal fore-claws
        final clawRoot = Iso3D.project(
          cx,
          cy,
          r * 0.68,
          side * r * 0.46,
          r * 0.46,
          c,
          s,
        );
        final clawOuter = Iso3D.project(
          cx,
          cy,
          r * 1.42,
          side * r * 0.64,
          r * 0.34,
          c,
          s,
        );
        final clawInner = Iso3D.project(
          cx,
          cy,
          r * 1.34,
          side * r * 0.36,
          r * 0.30,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, clawRoot, clawOuter, _cyborgChrome, 2.5);
        Iso3D.drawLineRound(canvas, clawRoot, clawInner, _cyborgAmber, 2.0);
        Iso3D.fillCircle(canvas, clawOuter, 1.3, _cyborgSolarCore);
      }

      void drawChimeraHead() {
        final headPt = Iso3D.project(cx, cy, r * 0.96, 0, r * 0.64, c, s);
        final fangTip = Iso3D.project(cx, cy, r * 1.34, 0, r * 0.52, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: headPt.dx,
          cy: headPt.dy,
          zBase: 0,
          radius: r * 0.28,
          fullSphere: true,
          domeColor: _cyborgTitaniumDark,
          collarColor: _cyborgCrimson,
        );
        Iso3D.drawLineRound(canvas, headPt, fangTip, _cyborgChrome, 2.8);
        if (s >= -0.20) {
          final optic = Iso3D.project(cx, cy, r * 1.16, 0, r * 0.68, c, s);
          Iso3D.fillCircle(canvas, optic, 1.6, _cyborgCrimson);
          Iso3D.fillCircle(canvas, optic, 0.8, _cyborgSolarCore);
        }
      }

      void drawDorsalPlasmaCannon() {
        final bloodTankPt = Iso3D.project(cx, cy, -r * 0.34, 0, r * 0.86, c, s);
        final cBreech = Iso3D.project(cx, cy, -r * 0.08, 0, r * 1.06, c, s);
        final cMuzzle = Iso3D.project(cx, cy, r * 1.18, 0, r * 1.10, c, s);
        if (s >= 0.0) {
          Iso3D.drawDome3D(
            canvas,
            cx: bloodTankPt.dx,
            cy: bloodTankPt.dy,
            zBase: 0,
            radius: r * 0.24,
            fullSphere: true,
            domeColor: _cyborgCrimson,
            collarColor: _cyborgChrome,
          );
        }
        Iso3D.drawLineRound(canvas, cBreech, cMuzzle, _cyborgTitaniumDark, 4.0);
        Iso3D.drawLineRound(canvas, cBreech, cMuzzle, _cyborgChrome, 2.0);
        Iso3D.fillCircle(canvas, cMuzzle, 3.0, _cyborgAmber);
        Iso3D.fillCircle(canvas, cMuzzle, 1.5, _cyborgSolarCore);
        if (s < 0.0) {
          Iso3D.drawDome3D(
            canvas,
            cx: bloodTankPt.dx,
            cy: bloodTankPt.dy,
            zBase: 0,
            radius: r * 0.24,
            fullSphere: true,
            domeColor: _cyborgCrimson,
            collarColor: _cyborgChrome,
          );
        }
      }

      drawChimeraFlank(farSide);
      if (s < 0.0) drawChimeraHead();

      // Ribbed armored biomechanical predator carapace
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.72,
        radiusTop: r * 0.52,
        zBottom: r * 0.32,
        zTop: r * 0.88,
        yaw: yaw,
        stretchX: 1.28,
        stretchY: 0.84,
        wallColor: _cyborgTitaniumDark,
        roofColor: _cyborgTitaniumMid,
        rimColor: _cyborgCrimson,
      );
      drawDorsalPlasmaCannon();

      if (s >= 0.0) drawChimeraHead();
      drawChimeraFlank(nearSide);
      return;
    }

    if (faction == FactionId.phageVirus) {
      // `mon_virus` — Aberração Polimórfica Phage-X: polymorphic chimera of assimilated matter
      // with depth-sorted articulated limbs, asymmetric beveled carapace, infected cyber-blades,
      // whipping magenta/emerald tentacles & pulsing bioluminescent energy pustules!
      const legLx = <double>[-0.50, -0.50, 0.48, 0.48];
      const legSide = <double>[-1.0, 1.0, -1.0, 1.0];
      for (var k = 0; k < 4; k++) {
        _depthIdx[k] = k;
        _depthVal[k] = (legLx[k] * r) * s + (legSide[k] * r * 0.65) * c;
      }
      _sortDepthIndicesAsc(4);

      void drawAberrationLimb(int idx) {
        final lx = legLx[idx] * r;
        final side = legSide[idx];
        final step = math.sin(walkPhase + idx * 1.35) * r * 0.22;
        Iso3D.drawArticulatedLeg3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          hipLx: lx,
          hipLy: side * r * 0.42,
          hipLz: r * 0.40,
          footLx: lx + step,
          footLy: side * r * 0.98,
          kneeLiftZ: r * 0.28,
          femurColor: _phageAbyss,
          tibiaColor: idx.isEven ? _phageTeal : _phageMagenta,
          jointGlow: _phageAcid,
          thickness: 2.5,
        );
      }

      final farSide = c >= 0.0 ? -1.0 : 1.0;
      void drawAssimilatedBladeAndTentacle(double side) {
        // Infected cyber-blade arm extending forward
        final bShoulder =
            Iso3D.project(cx, cy, r * 0.56, side * r * 0.52, r * 0.56, c, s);
        final bElbow =
            Iso3D.project(cx, cy, r * 0.96, side * r * 0.72, r * 0.48, c, s);
        final bTip =
            Iso3D.project(cx, cy, r * 1.44, side * r * 0.36, r * 0.38, c, s);
        Iso3D.drawLineRound(canvas, bShoulder, bElbow, _phageChitin, 2.6);
        Iso3D.drawLineRound(
          canvas,
          bElbow,
          bTip,
          side < 0 ? _phageTeal : _phageMagenta,
          2.4,
        );
        Iso3D.fillCircle(canvas, bTip, 1.5, _phageAcid);

        // Whipping dorsal tentacle
        final lash = math.sin(visualTime * 2.0 + side * 1.4) * r * 0.28;
        final tRoot =
            Iso3D.project(cx, cy, -r * 0.24, side * r * 0.36, r * 0.84, c, s);
        final tMid = Iso3D.project(
          cx,
          cy,
          r * 0.28,
          side * r * 0.96 + lash,
          r * 1.18,
          c,
          s,
        );
        final tTip = Iso3D.project(
          cx,
          cy,
          r * 1.08,
          side * r * 0.84 + lash * 0.6,
          r * 0.96,
          c,
          s,
        );
        Iso3D.scratchPath
          ..reset()
          ..moveTo(tRoot.dx, tRoot.dy)
          ..quadraticBezierTo(tMid.dx, tMid.dy, tTip.dx, tTip.dy);
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          side < 0 ? _phageMagenta : _phageTeal,
          2.1,
          round: true,
        );
        Iso3D.fillCircle(canvas, tTip, 1.8, _phageAcid);
      }

      for (var n = 0; n < 4; n++) {
        if (_depthVal[n] < 0.0) drawAberrationLimb(_depthIdx[n]);
      }
      drawAssimilatedBladeAndTentacle(farSide);

      // Asymmetric polymorphic carapace + mutated dorsal shoulder hump
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.86,
        radiusTop: r * 0.58,
        zBottom: r * 0.28,
        zTop: r * 0.88,
        yaw: yaw + 0.18,
        stretchX: 1.18,
        wallColor: _phageAbyss,
        roofColor: _phageChitin,
        rimColor: _phageMagenta,
      );
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw - 0.14,
        bx: r * 0.18,
        by: -r * 0.16,
        zBottom: r * 0.66,
        zTop: r * 1.06,
        halfLenX: r * 0.44,
        halfWidY: r * 0.34,
        topTaper: 0.72,
        baseColor: _phageChitin,
        topColor: _phageMagenta,
        rimColor: _phageTeal,
      );
      // Pulsing bioluminescent viral pustules across dorsal carapace
      final pustulePulse = 0.78 + 0.22 * math.sin(visualTime * 2.0);
      for (final pOff in const <(double, double, double)>[
        (-0.36, 0.22, 0.86),
        (0.14, 0.26, 0.92),
        (0.56, 0.0, 0.74),
      ]) {
        final pPt = Iso3D.project(
          cx,
          cy,
          pOff.$1 * r,
          pOff.$2 * r,
          pOff.$3 * r,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, pPt, 2.3 * pustulePulse, _phageAcid);
        Iso3D.fillCircle(canvas, pPt, 1.1, Colors.white);
      }

      drawAssimilatedBladeAndTentacle(-farSide);
      for (var n = 0; n < 4; n++) {
        if (_depthVal[n] >= 0.0) drawAberrationLimb(_depthIdx[n]);
      }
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
        // `mac_cyborg` — Mecha Assaltante Centurião-Valkyr (`gameon_nota-outlive25`):
        // True separation between articulated bipedal legs/pelvis (`yaw`, `c`) and 360° rotating
        // upper torso (`turretYaw`, `tc`, `ts`), armored crimson-visor cockpit, 2 elevated shoulder
        // thermobaric missile pods (`farTurretSide` -> torso -> `nearTurretSide`), twin rotary arm cannons & dorsal exhausts!
        final farLegSide = c >= 0.0 ? -1.0 : 1.0;
        final nearLegSide = -farLegSide;
        for (final side in <double>[farLegSide, nearLegSide]) {
          final stride =
              math.sin(walkPhase + (side < 0 ? 0.0 : math.pi)) * r * 0.30;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            hipLx: 0,
            hipLy: side * r * 0.44,
            hipLz: r * 0.56,
            footLx: stride,
            footLy: side * r * 0.54,
            kneeLiftZ: r * 0.22,
            femurColor: _cyborgChromeShade,
            tibiaColor: _cyborgTitaniumDark,
            jointGlow: _cyborgAmber,
            thickness: 3.6,
          );
        }
        // Armored lower pelvis block oriented with `yaw`
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.42,
          zTop: r * 0.60,
          halfLenX: r * 0.42,
          halfWidY: r * 0.48,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgChromeShade,
        );

        final farTurretSide = tc >= 0.0 ? -1.0 : 1.0;
        final nearTurretSide = -farTurretSide;

        void drawDorsalExhausts() {
          for (final side in <double>[farTurretSide * 0.30, nearTurretSide * 0.30]) {
            final vBot =
                Iso3D.project(cx, cy, -r * 0.56, side * r, r * 0.72, tc, ts);
            final vTop =
                Iso3D.project(cx, cy, -r * 0.66, side * r, r * 1.24, tc, ts);
            Iso3D.drawLineRound(canvas, vBot, vTop, _cyborgTitaniumMid, 3.0);
            Iso3D.fillCircle(canvas, vTop, 1.6, _cyborgAmber);
          }
        }

        void drawMechFlankWeapons(double side) {
          // Twin rotary Gatling arm cannons (`ts`-sorted along arm axis)
          final shoulderPt = Iso3D.project(
            cx,
            cy,
            r * 0.06,
            side * r * 0.76,
            r * 0.96,
            tc,
            ts,
          );
          final muzzleUpper = Iso3D.project(
            cx,
            cy,
            r * 1.18,
            side * r * 0.74,
            r * 0.88,
            tc,
            ts,
          );
          final muzzleLower = Iso3D.project(
            cx,
            cy,
            r * 1.14,
            side * r * 0.74,
            r * 0.76,
            tc,
            ts,
          );
          Iso3D.drawLineRound(
            canvas,
            shoulderPt,
            muzzleUpper,
            _cyborgChrome,
            2.8,
          );
          Iso3D.drawLineRound(
            canvas,
            shoulderPt,
            muzzleLower,
            _cyborgTitaniumDark,
            2.6,
          );
          Iso3D.fillCircle(canvas, muzzleUpper, 1.8, _cyborgAmber);
          Iso3D.fillCircle(canvas, muzzleLower, 1.6, _cyborgCrimson);

          // Elevated shoulder thermobaric missile pod + front-facing crimson warheads
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: turretYaw,
            bx: -r * 0.08,
            by: side * r * 0.70,
            zBottom: r * 1.06,
            zTop: r * 1.48,
            halfLenX: r * 0.36,
            halfWidY: r * 0.26,
            topTaper: 0.90,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChrome,
            rimColor: _cyborgCrimson,
          );
          if (ts >= -0.15) {
            for (final wz in const <double>[1.18, 1.36]) {
              for (final wy in const <double>[-0.09, 0.09]) {
                final wh = Iso3D.project(
                  cx,
                  cy,
                  r * 0.30,
                  (side * 0.70 + wy) * r,
                  r * wz,
                  tc,
                  ts,
                );
                Iso3D.fillCircle(canvas, wh, 1.3, _cyborgCrimson);
              }
            }
          }
        }

        if (ts >= 0.0) drawDorsalExhausts();
        drawMechFlankWeapons(farTurretSide);

        // Independently rotating armored mech torso + front-facing crimson cockpit visor
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          zBottom: r * 0.58,
          zTop: r * 1.20,
          halfLenX: r * 0.56,
          halfWidY: r * 0.64,
          topTaper: 0.88,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgChromeShade,
          rimColor: _cyborgCrimson,
        );
        if (ts >= -0.10) {
          final cL = Iso3D.project(cx, cy, r * 0.54, -r * 0.32, r * 0.96, tc, ts);
          final cM = Iso3D.project(cx, cy, r * 0.60, 0, r * 0.90, tc, ts);
          final cR = Iso3D.project(cx, cy, r * 0.54, r * 0.32, r * 0.96, tc, ts);
          Iso3D.drawLineRound(canvas, cL, cM, _cyborgCrimson, 2.8);
          Iso3D.drawLineRound(canvas, cM, cR, _cyborgCrimson, 2.8);
          Iso3D.fillCircle(canvas, cM, 1.3, _cyborgSolarCore);
        }

        drawMechFlankWeapons(nearTurretSide);
        if (ts < 0.0) drawDorsalExhausts();

      case FactionId.astralAlien:
        // `mac_alien` — Trípode Gravitacional Arconte-Veyr (`outlive2.jpg`):
        // 3 long multi-articulated biomechanical legs strictly sorted in `O(1)` by screen `Y` depth,
        // lower gravity-well generator ring & independent 360° (`turretYaw`) crescent chrome-violet
        // dome-head with central Quasar Eye & twin lateral antimatter cannons!
        final a0 = yaw;
        final a1 = yaw + (2.0 * math.pi / 3.0);
        final a2 = yaw + (4.0 * math.pi / 3.0);
        final d0 = math.sin(a0);
        final d1 = math.sin(a1);
        final d2 = math.sin(a2);
        var i0 = 0;
        var i1 = 1;
        var i2 = 2;
        var v0 = d0;
        var v1 = d1;
        var v2 = d2;
        if (v0 > v1) {
          final ti = i0;
          i0 = i1;
          i1 = ti;
          final tv = v0;
          v0 = v1;
          v1 = tv;
        }
        if (v1 > v2) {
          final ti = i1;
          i1 = i2;
          i2 = ti;
          final tv = v1;
          v1 = v2;
          v2 = tv;
        }
        if (v0 > v1) {
          final ti = i0;
          i0 = i1;
          i1 = ti;
          final tv = v0;
          v0 = v1;
          v1 = tv;
        }

        void drawTripodLeg(int legIdx) {
          final ang = legIdx == 0 ? a0 : (legIdx == 1 ? a1 : a2);
          final step = math.sin(walkPhase + legIdx * 2.094) * r * 0.18;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ang,
            hipLx: r * 0.36,
            hipLy: 0,
            hipLz: r * 0.80,
            footLx: r * 1.18 + step,
            footLy: 0,
            kneeLiftZ: r * 0.34,
            femurColor: _veyrIndigo,
            tibiaColor: _veyrChrome,
            jointGlow: _veyrWarpCyan,
            thickness: 2.9,
          );
        }

        // 1. Far tripod legs (`sin(a_k) < 0` -> behind lower gravity-well ring!)
        if (v0 < 0.0) drawTripodLeg(i0);
        if (v1 < 0.0) drawTripodLeg(i1);
        if (v2 < 0.0) drawTripodLeg(i2);

        // 2. Lower gravitational-well generator ring + central pylon
        final wellScreenY = cy - r * 0.48 * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, wellScreenY),
            width: r * 1.24,
            height: r * 1.24 * Iso3D.tiltY,
          ),
          _veyrWarpCyan,
          2.1,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(cx, wellScreenY),
          r * (0.20 + 0.04 * math.sin(visualTime * 2.0)),
          _veyrMagenta,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(cx, wellScreenY),
          r * 0.09,
          _veyrNeutronWhite,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.30,
          radiusTop: r * 0.44,
          zBottom: r * 0.48,
          zTop: r * 0.84,
          yaw: yaw,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrQuasarViolet,
        );

        // 3. Near tripod legs (`sin(a_k) >= 0` -> in front of lower gravity-well ring!)
        if (v0 >= 0.0) drawTripodLeg(i0);
        if (v1 >= 0.0) drawTripodLeg(i1);
        if (v2 >= 0.0) drawTripodLeg(i2);

        // 4. Independent 360° (`turretYaw`) crescent chrome-violet dome-head, Quasar Eye & twin cannons!
        final tFarSide = tc >= 0.0 ? -1.0 : 1.0;
        final tNearSide = -tFarSide;

        void drawCrescentFlankAndCannon(double side) {
          final hornBase = Iso3D.project(
            cx,
            cy,
            r * 0.04,
            side * r * 0.56,
            r * 1.02,
            tc,
            ts,
          );
          final hornTip = Iso3D.project(
            cx,
            cy,
            -r * 0.58,
            side * r * 0.92,
            r * 1.18,
            tc,
            ts,
          );
          Iso3D.drawLineRound(canvas, hornBase, hornTip, _veyrChrome, 3.0);
          Iso3D.fillCircle(canvas, hornTip, 1.6, _veyrQuasarViolet);

          final c0 = Iso3D.project(
            cx,
            cy,
            r * 0.34,
            side * r * 0.42,
            r * 0.94,
            tc,
            ts,
          );
          final c1 = Iso3D.project(
            cx,
            cy,
            r * 1.46,
            side * r * 0.32,
            r * 0.88,
            tc,
            ts,
          );
          Iso3D.drawLineRound(canvas, c0, c1, _veyrChromeShade, 3.0);
          Iso3D.drawLineRound(canvas, c0, c1, _veyrWarpCyan, 1.3);
          Iso3D.fillCircle(canvas, c1, 2.2, _veyrAmberIgnite);
          Iso3D.fillCircle(canvas, c1, 1.1, _veyrQuasarCore);
        }

        void drawCentralQuasarEye() {
          final eyePt = Iso3D.project(cx, cy, r * 0.64, 0, r * 1.04, tc, ts);
          Iso3D.fillCircle(canvas, eyePt, r * 0.22, _veyrMagenta);
          Iso3D.fillCircle(canvas, eyePt, r * 0.13, _veyrWarpCyan);
          Iso3D.fillCircle(canvas, eyePt, r * 0.065, _veyrNeutronWhite);
        }

        drawCrescentFlankAndCannon(tFarSide);
        if (ts < 0.0) drawCentralQuasarEye();

        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.66,
          radiusTop: r * 0.52,
          zBottom: r * 0.82,
          zTop: r * 1.14,
          yaw: turretYaw,
          stretchX: 1.12,
          wallColor: _veyrIndigo,
          roofColor: _veyrChrome,
          rimColor: _veyrQuasarViolet,
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: r * 1.12,
          radius: r * 0.48,
          domeColor: _veyrQuasarViolet,
          collarColor: _veyrWarpCyan,
        );

        if (ts >= 0.0) drawCentralQuasarEye();
        drawCrescentFlankAndCannon(tNearSide);

      case FactionId.gaiaMonster:
        // `mac_gaia` — Morteiro Vivo Carapaça-Titã: 360° quadruped abyssal-chitin siege beast
        // with bioluminescent flank sacs & independent 360° dorsal volcanic mortar (`turretYaw`)!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final firstLx = s >= 0.0 ? -r * 0.58 : r * 0.58;
        final secondLx = -firstLx;

        void drawTitanMortarLegs(double side) {
          for (final lx in <double>[firstLx, secondLx]) {
            final step = math.sin(
                  walkPhase +
                      (lx < 0 ? 0.0 : math.pi * 0.5) +
                      (side < 0 ? 0.0 : math.pi),
                ) *
                r *
                0.15;
            Iso3D.drawArticulatedLeg3D(
              canvas,
              cx: cx,
              cy: cy,
              yaw: yaw,
              hipLx: lx,
              hipLy: side * r * 0.56,
              hipLz: r * 0.38,
              footLx: lx + step,
              footLy: side * r * 1.00,
              kneeLiftZ: r * 0.18,
              femurColor: _gaiaCarapaceDark,
              tibiaColor: _gaiaEmerald,
              jointGlow: _gaiaIvory,
              thickness: 3.3,
            );
          }
        }

        void drawFlankSacs(double side) {
          final sacOrder = s >= 0.0
              ? const <double>[-0.30, 0.26]
              : const <double>[0.26, -0.30];
          for (final lxOff in sacOrder) {
            final sacPt = Iso3D.project(
              cx,
              cy,
              lxOff * r,
              side * r * 0.68,
              r * 0.52,
              c,
              s,
            );
            Iso3D.drawDome3D(
              canvas,
              cx: sacPt.dx,
              cy: sacPt.dy,
              zBase: 0,
              radius: r * 0.21,
              fullSphere: true,
              domeColor: _gaiaLime,
              collarColor: _gaiaEmerald,
            );
          }
        }

        void drawFrontTusks() {
          for (final side in <double>[farSide, nearSide]) {
            final t0 = Iso3D.project(
              cx,
              cy,
              r * 0.86,
              side * r * 0.34,
              r * 0.38,
              c,
              s,
            );
            final t1 = Iso3D.project(
              cx,
              cy,
              r * 1.18,
              side * r * 0.42,
              r * 0.50,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, t0, t1, _gaiaIvory, 2.2);
          }
        }

        drawTitanMortarLegs(farSide);
        drawFlankSacs(farSide);
        if (s < 0.0) drawFrontTusks();

        // Heavy octagonal abyssal-chitin carapace with bronze-amber trim
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.00,
          radiusTop: r * 0.72,
          zBottom: r * 0.24,
          zTop: r * 0.86,
          yaw: yaw,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaAmber,
        );

        if (s >= 0.0) drawFrontTusks();
        drawFlankSacs(nearSide);
        drawTitanMortarLegs(nearSide);

        // Independent 360° high-elevation dorsal volcanic mortar (`turretYaw`: `tc`, `ts`)
        // Slope `dz/dx = 0.68 / 0.66 = 1.03 > tiltY/zScale (0.671)` => always aims steeply skyward!
        final tFarSide = tc >= 0.0 ? -1.0 : 1.0;
        final tNearSide = -tFarSide;
        final breech = Iso3D.project(cx, cy, -r * 0.10, 0, r * 0.98, tc, ts);
        final midRing = Iso3D.project(cx, cy, r * 0.18, 0, r * 1.37, tc, ts);
        final muzzle = Iso3D.project(cx, cy, r * 0.44, 0, r * 1.76, tc, ts);

        void drawStabilizerRib(double side) {
          final rBase = Iso3D.project(
            cx,
            cy,
            r * 0.06,
            side * r * 0.36,
            r * 0.96,
            tc,
            ts,
          );
          final rBrace = Iso3D.project(
            cx,
            cy,
            r * 0.28,
            side * r * 0.16,
            r * 1.44,
            tc,
            ts,
          );
          Iso3D.drawLineRound(canvas, rBase, rBrace, _gaiaIvory, 2.0);
        }

        void drawMortarBarrelAndMouth() {
          Iso3D.drawLineRound(canvas, breech, muzzle, _gaiaBoneTan, 6.4);
          Iso3D.drawLineRound(canvas, breech, muzzle, _gaiaCarapaceDark, 4.2);
          Iso3D.fillCircle(canvas, midRing, 3.2, _gaiaIvory);
          Iso3D.fillCircle(canvas, midRing, 1.9, _gaiaCarapaceMid);
          final mouthW = r * 0.44;
          final mouthH = mouthW * (0.48 + 0.26 * ts).clamp(0.24, 0.78);
          final mouthRect = Rect.fromCenter(
            center: muzzle,
            width: mouthW,
            height: mouthH,
          );
          Iso3D.fillOval(canvas, mouthRect, _gaiaMagma);
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: muzzle,
              width: mouthW * 0.62,
              height: mouthH * 0.62,
            ),
            _gaiaAmber,
          );
          Iso3D.strokeOval(canvas, mouthRect, _gaiaIvory, 1.3);
        }

        if (ts < 0.0) {
          drawStabilizerRib(tFarSide);
          drawMortarBarrelAndMouth();
          Iso3D.drawPrism3D(
            canvas,
            cx: cx,
            cy: cy,
            sides: 6,
            radiusBottom: r * 0.52,
            radiusTop: r * 0.42,
            zBottom: r * 0.86,
            zTop: r * 1.06,
            yaw: turretYaw,
            wallColor: _gaiaCarapaceMid,
            roofColor: _gaiaMagma,
            rimColor: _gaiaAmber,
          );
          drawStabilizerRib(tNearSide);
        } else {
          Iso3D.drawPrism3D(
            canvas,
            cx: cx,
            cy: cy,
            sides: 6,
            radiusBottom: r * 0.52,
            radiusTop: r * 0.42,
            zBottom: r * 0.86,
            zTop: r * 1.06,
            yaw: turretYaw,
            wallColor: _gaiaCarapaceMid,
            roofColor: _gaiaMagma,
            rimColor: _gaiaAmber,
          );
          drawStabilizerRib(tFarSide);
          drawMortarBarrelAndMouth();
          drawStabilizerRib(tNearSide);
        }

      case FactionId.axiomMachine:
        // `mac_axiom` — Aniquilador Hexa-Goliath: 360° Painter-sorted 6-legged hydraulic walker
        // (`farSide` -> beveled abyssal-titanium hull with caution trim -> `nearSide`),
        // rear quantum reactor + multi-cell dorsal launcher & independent 360° Twin Gauss Railgun Turret (`turretYaw`)!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final legOrder =
            s >= 0.0 ? const <int>[0, 1, 2] : const <int>[2, 1, 0];

        void drawHexaGoliathLegs(double side) {
          for (final leg in legOrder) {
            final lx = (leg - 1) * r * 0.66;
            final step = math.sin(
                  walkPhase + leg * 1.15 + (side < 0 ? 0.0 : math.pi),
                ) *
                r *
                0.16;
            Iso3D.drawArticulatedLeg3D(
              canvas,
              cx: cx,
              cy: cy,
              yaw: yaw,
              hipLx: lx,
              hipLy: side * r * 0.58,
              hipLz: r * 0.38,
              footLx: lx + step,
              footLy: side * r * 1.12,
              kneeLiftZ: r * 0.24,
              femurColor: _axiomHullMid,
              tibiaColor: _axiomSilver,
              jointGlow: _axiomCyan,
              thickness: 2.9,
            );
          }
        }

        void drawRearReactorAndLauncher() {
          // Multi-cell dorsal missile/capacitor launcher pod
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: -r * 0.60,
            zBottom: r * 0.68,
            zTop: r * 1.12,
            halfLenX: r * 0.28,
            halfWidY: r * 0.48,
            topTaper: 0.88,
            baseColor: _axiomAbyss,
            topColor: _axiomSilver,
            rimColor: _axiomCyan,
          );
          for (final cyOff in const <double>[-0.24, 0.24]) {
            final cellPt = Iso3D.project(
              cx,
              cy,
              -r * 0.60,
              cyOff * r,
              r * 1.13,
              c,
              s,
            );
            Iso3D.fillCircle(canvas, cellPt, 1.5, _axiomLaser);
          }
          final rearCore =
              Iso3D.project(cx, cy, -r * 0.92, 0, r * 0.56, c, s);
          Iso3D.fillCircle(canvas, rearCore, 2.2, _axiomCyan);
        }

        void drawTwinGaussRailgunBarrels() {
          final tFarBarrel = tc >= 0.0 ? -0.24 : 0.24;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? tFarBarrel : -tFarBarrel;
            final b0 =
                Iso3D.project(cx, cy, r * 0.36, side * r, r * 0.88, tc, ts);
            final b1 =
                Iso3D.project(cx, cy, r * 1.68, side * r, r * 0.88, tc, ts);
            Iso3D.drawLineRound(canvas, b0, b1, _axiomHullDark, 3.6);
            Iso3D.drawLineRound(canvas, b0, b1, _axiomChrome, 1.8);
            // 3 electromagnetic cyan accelerator coils along each Gauss railgun barrel!
            for (final dist in const <double>[0.76, 1.12, 1.46]) {
              final coilPt = Iso3D.project(
                cx,
                cy,
                r * dist,
                side * r,
                r * 0.88,
                tc,
                ts,
              );
              Iso3D.fillCircle(canvas, coilPt, 2.1, _axiomCyan);
              Iso3D.fillCircle(canvas, coilPt, 1.0, Colors.white);
            }
            Iso3D.fillCircle(canvas, b1, 2.0, _axiomLaser);
          }
        }

        void drawIndependentGaussTurret() {
          if (ts < 0.0) drawTwinGaussRailgunBarrels();
          final turAnchor = Iso3D.project(cx, cy, r * 0.14, 0, 0, c, s);
          Iso3D.drawPrism3D(
            canvas,
            cx: turAnchor.dx,
            cy: turAnchor.dy,
            sides: 8,
            radiusBottom: r * 0.54,
            radiusTop: r * 0.42,
            zBottom: r * 0.68,
            zTop: r * 1.06,
            yaw: turretYaw + math.pi / 8,
            stretchX: 1.16,
            wallColor: _axiomHullDark,
            roofColor: _axiomSilver,
            rimColor: _axiomCyan,
          );
          final opticAnchor = Iso3D.project(
            turAnchor.dx,
            turAnchor.dy,
            r * 0.08,
            0,
            r * 1.06,
            tc,
            ts,
          );
          Iso3D.drawDome3D(
            canvas,
            cx: opticAnchor.dx,
            cy: opticAnchor.dy,
            zBase: 0,
            radius: r * 0.22,
            domeColor: _axiomCyan,
            collarColor: _axiomChrome,
          );
          if (ts >= 0.0) drawTwinGaussRailgunBarrels();
        }

        // 1. Far-side 3 hydraulic legs
        drawHexaGoliathLegs(farSide);

        // 2. Beveled abyssal-titanium dreadnought hull + industrial caution trim
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.24,
          zTop: r * 0.68,
          halfLenX: r * 1.08,
          halfWidY: r * 0.66,
          topTaper: 0.86,
          baseColor: _axiomAbyss,
          topColor: _axiomHullMid,
          rimColor: _axiomCyan,
        );
        if (s >= -0.15) {
          final browL =
              Iso3D.project(cx, cy, r * 0.98, -r * 0.44, r * 0.48, c, s);
          final browR =
              Iso3D.project(cx, cy, r * 0.98, r * 0.44, r * 0.48, c, s);
          Iso3D.drawLineRound(canvas, browL, browR, _axiomAmberWarn, 1.8);
        }

        // 3. Dorsal reactor/launcher vs 360° independent Gauss turret sorted by `s`
        if (s >= -0.10) {
          drawRearReactorAndLauncher();
          drawIndependentGaussTurret();
        } else {
          drawIndependentGaussTurret();
          drawRearReactorAndLauncher();
        }

        // 4. Near-side 3 hydraulic legs
        drawHexaGoliathLegs(nearSide);

      case FactionId.solarHuman:
        // `mac_solar` — Colosso Prisma-Titã MK-IX: super-heavy double-tracked siege tank
        // with beveled platinum-gold side skirts, rear solar fusion chamber & independent Prism-Refractor turret (`360°` Painter's order)!
        _drawWheelsOrTracks3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          halfLen: r * 1.14,
          halfWid: r * 0.80,
          wheelPairs: 4,
          isTracked: true,
        );
        final farSkirtSide = c >= 0.0 ? -0.82 : 0.82;
        final nearSkirtSide = -farSkirtSide;
        void drawSideSkirt(double side) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: 0,
            by: side * r,
            zBottom: r * 0.14,
            zTop: r * 0.46,
            halfLenX: r * 1.10,
            halfWidY: r * 0.14,
            topTaper: 0.86,
            baseColor: _solarPlatinumShade,
            topColor: _solarGold,
            rimColor: _solarCyan,
          );
        }

        // 1. Far-side armored skirt (occluded behind main hull)
        drawSideSkirt(farSkirtSide);

        // 2. Wide sloped pearl-platinum main hull
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.22,
          zTop: r * 0.68,
          halfLenX: r * 1.08,
          halfWidY: r * 0.70,
          topTaper: 0.88,
          baseColor: _solarPlatinum,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );

        // 3. Near-side armored skirt (in front of main hull!)
        drawSideSkirt(nearSkirtSide);

        void drawFusionChamber() {
          final fusionPt =
              Iso3D.project(cx, cy, -r * 0.62, 0, r * 0.68, c, s);
          Iso3D.drawDome3D(
            canvas,
            cx: fusionPt.dx,
            cy: fusionPt.dy,
            zBase: 0,
            radius: r * 0.32,
            domeColor: _solarCyan,
            collarColor: _solarGold,
          );
          Iso3D.fillCircle(
            canvas,
            Offset(fusionPt.dx, fusionPt.dy - r * 0.12),
            r * 0.12,
            _solarCore,
          );
        }

        void drawTwinSiegeCannons() {
          final farBarrel = tc >= 0.0 ? -0.25 : 0.25;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farBarrel : -farBarrel;
            final b0 =
                Iso3D.project(cx, cy, r * 0.44, side * r, r * 0.88, tc, ts);
            final bMid =
                Iso3D.project(cx, cy, r * 1.08, side * r, r * 0.88, tc, ts);
            final b1 =
                Iso3D.project(cx, cy, r * 1.70, side * r, r * 0.88, tc, ts);
            Iso3D.drawLineRound(canvas, b0, b1, _solarPearl, 3.4);
            Iso3D.drawLineRound(canvas, b0, b1, _solarCyan, 1.4);
            Iso3D.fillCircle(canvas, bMid, 2.2, _solarGold);
            Iso3D.fillCircle(canvas, b1, 2.4, _solarGold);
            Iso3D.fillCircle(canvas, b1, 1.3, Colors.white);
          }
        }

        void drawPrismTurret() {
          if (ts < 0.0) drawTwinSiegeCannons();
          Iso3D.drawPrism3D(
            canvas,
            cx: cx,
            cy: cy,
            sides: 8,
            radiusBottom: r * 0.56,
            radiusTop: r * 0.45,
            zBottom: r * 0.68,
            zTop: r * 1.04,
            yaw: turretYaw + math.pi * 0.125,
            stretchX: 1.14,
            wallColor: _solarPearl,
            roofColor: Colors.white,
            rimColor: _solarGold,
          );
          final turCrystalPt =
              Iso3D.project(cx, cy, r * 0.06, 0, r * 1.24, tc, ts);
          Iso3D.drawCrystalOctahedron3D(
            canvas,
            cx: turCrystalPt.dx,
            cy: turCrystalPt.dy,
            zCenter: 0,
            radius: r * 0.28,
            halfHeight: r * 0.36,
            spinAngle: turretYaw + visualTime,
            primary: _solarCyan,
            accent: _solarGold,
          );
          if (ts >= 0.0) drawTwinSiegeCannons();
        }

        if (s >= -0.15) {
          drawFusionChamber();
          drawPrismTurret();
        } else {
          drawPrismTurret();
          drawFusionChamber();
        }

      case FactionId.phageVirus:
        // `mac_virus` — Devastador Químico Cápside-Pesada: heavy double-tracked chemical-viral tank
        // with infected side skirts, titanium-purple containment hull, twin pressurized acid/teal
        // molecular cylinders (`far -> near`) & independent 360° `turretYaw` twin chemical cannon turret!
        _drawWheelsOrTracks3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          halfLen: r * 1.12,
          halfWid: r * 0.78,
          wheelPairs: 4,
          isTracked: true,
        );
        final farSkirt = c >= 0.0 ? -0.80 : 0.80;
        void drawInfectedSkirt(double side) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: 0,
            by: side * r,
            zBottom: r * 0.14,
            zTop: r * 0.44,
            halfLenX: r * 1.08,
            halfWidY: r * 0.13,
            topTaper: 0.86,
            baseColor: _phageObsidian,
            topColor: _phageChitin,
            rimColor: _phageTeal,
          );
        }

        drawInfectedSkirt(farSkirt);

        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.20,
          zTop: r * 0.66,
          halfLenX: r * 1.06,
          halfWidY: r * 0.68,
          topTaper: 0.86,
          baseColor: _phageAbyss,
          topColor: _phageChitin,
          rimColor: _phageMagenta,
        );

        drawInfectedSkirt(-farSkirt);

        void drawTwinDissolutionCylinders() {
          final farCyl = c >= 0.0 ? -0.38 : 0.38;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farCyl : -farCyl;
            final cylBase =
                Iso3D.project(cx, cy, -r * 0.56, side * r, r * 0.66, c, s);
            Iso3D.drawCoolingTowerOrCylinder3D(
              canvas,
              cx: cylBase.dx,
              cy: cylBase.dy,
              radiusBottom: r * 0.23,
              radiusTop: r * 0.21,
              zBottom: 0,
              zTop: r * 0.44,
              bodyColor: _phageTeal,
              bandColor: _phageMagenta,
              innerCoreColor: _phageAcid,
            );
            // Containment arch over pressurized cylinder
            final archTop =
                Offset(cylBase.dx, cylBase.dy - r * 0.48 * Iso3D.zScale);
            Iso3D.fillCircle(canvas, archTop, r * 0.11, _phageAcid);
          }
        }

        void drawChemicalCannons() {
          final farBarrel = tc >= 0.0 ? -0.23 : 0.23;
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farBarrel : -farBarrel;
            final b0 =
                Iso3D.project(cx, cy, r * 0.42, side * r, r * 0.86, tc, ts);
            final bRing =
                Iso3D.project(cx, cy, r * 1.04, side * r, r * 0.86, tc, ts);
            final b1 =
                Iso3D.project(cx, cy, r * 1.62, side * r, r * 0.86, tc, ts);
            Iso3D.drawLineRound(canvas, b0, b1, _phageChitin, 3.6);
            Iso3D.drawLineRound(canvas, b0, b1, _phageTeal, 1.6);
            Iso3D.fillCircle(canvas, bRing, 2.2, _phageMagenta);
            Iso3D.fillCircle(canvas, b1, 2.5, _phageAcid);
            Iso3D.fillCircle(canvas, b1, 1.2, Colors.white);
          }
        }

        void drawChemicalTurret() {
          if (ts < 0.0) drawChemicalCannons();
          final turCenter =
              Iso3D.project(cx, cy, r * 0.10, 0, r * 0.66, tc, ts);
          Iso3D.drawPrism3D(
            canvas,
            cx: turCenter.dx,
            cy: turCenter.dy,
            sides: 6,
            radiusBottom: r * 0.56,
            radiusTop: r * 0.42,
            zBottom: 0,
            zTop: r * 0.38,
            yaw: turretYaw,
            stretchX: 1.16,
            wallColor: _phageChitin,
            roofColor: _phageMagenta,
            rimColor: _phageTeal,
          );
          final capCore =
              Iso3D.project(cx, cy, r * 0.08, 0, r * 1.06, tc, ts);
          Iso3D.fillCircle(canvas, capCore, r * 0.16, _phageAcid);
          Iso3D.fillCircle(canvas, capCore, r * 0.08, Colors.white);
          if (ts >= 0.0) drawChemicalCannons();
        }

        if (s >= -0.15) {
          drawTwinDissolutionCylinders();
          drawChemicalTurret();
        } else {
          drawChemicalTurret();
          drawTwinDissolutionCylinders();
        }

      case FactionId.neutral:
        _drawWheelsOrTracks3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          halfLen: r * 1.08,
          halfWid: r * 0.74,
          wheelPairs: 4,
          isTracked: true,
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
        // `air_cyborg` — Gunship Rotor-Duplo Valquíria-H (`outlive-25-4`): 360° Painter-sorted
        // tandem armored gunship with stepped dual cockpit, chin rotary cannon, stub wings (`far` -> hull -> `near`)
        // carrying thermobaric rocket pods, V-tail stabilizers & high-speed counter-rotating twin 3D rotors!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawVTailEmpennage() {
          final tRoot = Iso3D.project(cx, cy, -r * 1.02, 0, alt + r * 0.28, c, s);
          for (final side in <double>[farSide, nearSide]) {
            final tTip = Iso3D.project(
              cx,
              cy,
              -r * 1.38,
              side * r * 0.46,
              alt + r * 0.66,
              c,
              s,
            );
            final tTrail = Iso3D.project(
              cx,
              cy,
              -r * 1.24,
              side * r * 0.14,
              alt + r * 0.26,
              c,
              s,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(tRoot.dx, tRoot.dy)
              ..lineTo(tTip.dx, tTip.dy)
              ..lineTo(tTrail.dx, tTrail.dy)
              ..close();
            Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgTitaniumMid);
            Iso3D.drawLineRound(canvas, tRoot, tTip, _cyborgCrimson, 1.4);
          }
        }

        void drawStubWingAndRocketPod(double side) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            bx: r * 0.08,
            by: side * r * 0.72,
            zBottom: alt + r * 0.20,
            zTop: alt + r * 0.34,
            halfLenX: r * 0.30,
            halfWidY: r * 0.44,
            topTaper: 0.86,
            baseColor: _cyborgTitaniumMid,
            topColor: _cyborgChromeShade,
            rimColor: _cyborgAmber,
          );
          // Underwing cylindrical thermobaric rocket pod
          final podRear = Iso3D.project(
            cx,
            cy,
            -r * 0.24,
            side * r * 0.84,
            alt + r * 0.10,
            c,
            s,
          );
          final podFront = Iso3D.project(
            cx,
            cy,
            r * 0.46,
            side * r * 0.84,
            alt + r * 0.10,
            c,
            s,
          );
          Iso3D.drawLineRound(
            canvas,
            podRear,
            podFront,
            _cyborgTitaniumDark,
            3.8,
          );
          Iso3D.fillCircle(canvas, podFront, 2.0, _cyborgCrimson);
          Iso3D.fillCircle(canvas, podFront, 0.9, _cyborgSolarCore);
        }

        void drawChinCannonAndCanopies() {
          // Chin-mounted rotary cannon
          final chinBase =
              Iso3D.project(cx, cy, r * 0.88, 0, alt + r * 0.08, c, s);
          final chinTip =
              Iso3D.project(cx, cy, r * 1.50, 0, alt + r * 0.02, c, s);
          Iso3D.drawLineRound(canvas, chinBase, chinTip, _cyborgChrome, 2.6);
          Iso3D.fillCircle(canvas, chinTip, 1.6, _cyborgAmber);

          // Stepped tandem dual canopies (rear pilot + lower front gunner, `s`-sorted)
          final pilotPt =
              Iso3D.project(cx, cy, r * 0.26, 0, alt + r * 0.56, c, s);
          final gunnerPt =
              Iso3D.project(cx, cy, r * 0.72, 0, alt + r * 0.42, c, s);
          if (s >= 0.0) {
            Iso3D.drawDome3D(
              canvas,
              cx: pilotPt.dx,
              cy: pilotPt.dy,
              zBase: 0,
              radius: r * 0.26,
              domeColor: _cyborgCrimson,
              collarColor: _cyborgChrome,
            );
            Iso3D.drawDome3D(
              canvas,
              cx: gunnerPt.dx,
              cy: gunnerPt.dy,
              zBase: 0,
              radius: r * 0.22,
              domeColor: _cyborgAmber,
              collarColor: _cyborgChrome,
            );
          } else {
            Iso3D.drawDome3D(
              canvas,
              cx: gunnerPt.dx,
              cy: gunnerPt.dy,
              zBase: 0,
              radius: r * 0.22,
              domeColor: _cyborgAmber,
              collarColor: _cyborgChrome,
            );
            Iso3D.drawDome3D(
              canvas,
              cx: pilotPt.dx,
              cy: pilotPt.dy,
              zBase: 0,
              radius: r * 0.26,
              domeColor: _cyborgCrimson,
              collarColor: _cyborgChrome,
            );
          }
        }

        if (s >= 0.0) drawVTailEmpennage();
        drawStubWingAndRocketPod(farSide);

        // Armored tandem fuselage
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: alt,
          zTop: alt + r * 0.54,
          halfLenX: r * 1.16,
          halfWidY: r * 0.36,
          topTaper: 0.74,
          baseColor: _cyborgTitaniumDark,
          topColor: _cyborgTitaniumMid,
          rimColor: _cyborgChrome,
        );
        drawChinCannonAndCanopies();

        drawStubWingAndRocketPod(nearSide);
        if (s < 0.0) drawVTailEmpennage();

        // Counter-rotating coaxial twin 3D rotor discs (`z = 0.72r` and `z = 0.90r`)!
        final mastBot = Iso3D.project(cx, cy, r * 0.06, 0, alt + r * 0.54, c, s);
        final mastTop = Iso3D.project(cx, cy, r * 0.06, 0, alt + r * 0.92, c, s);
        Iso3D.drawLineRound(canvas, mastBot, mastTop, _cyborgChrome, 2.6);
        for (var tier = 0; tier < 2; tier++) {
          final rz = alt + r * (tier == 0 ? 0.72 : 0.90);
          final rCenter = Iso3D.project(cx, cy, r * 0.06, 0, rz, c, s);
          final discW = r * (tier == 0 ? 2.46 : 2.18);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: rCenter,
              width: discW,
              height: discW * Iso3D.tiltY,
            ),
            Iso3D.withAlpha(tier == 0 ? _cyborgChrome : _cyborgCrimson, 0.38),
            1.3,
          );
          final spinSign = tier == 0 ? 1.0 : -1.0;
          for (var b = 0; b < 2; b++) {
            final ra = spinSign * visualTime * 3.0 +
                tier * 0.55 +
                b * (math.pi * 0.5);
            final dx = math.cos(ra) * discW * 0.5;
            final dy = math.sin(ra) * discW * 0.5 * Iso3D.tiltY;
            Iso3D.drawLineRound(
              canvas,
              rCenter - Offset(dx, dy),
              rCenter + Offset(dx, dy),
              const Color(0xE0E2E8F0),
              2.0,
            );
            Iso3D.fillCircle(canvas, rCenter + Offset(dx, dy), 1.3, _cyborgAmber);
          }
        }

      case FactionId.axiomMachine:
        // `air_axiom` — Bombardeiro Manta Cálculo-Zero (`ol4.jpg`): multi-faceted brushed
        // abyssal-titanium stealth manta wing with silver/cyan geometric panels, ventral gravitational
        // bomb bays, beveled dorsal spine, Cálculo-Zero dome, canted oblique twin fins & twin rectangular cyan ion nozzles!
        final farFinSide = c >= 0.0 ? -1.0 : 1.0;

        // Ventral gravitational ordnance bays
        for (final side in const <double>[-0.50, 0.50]) {
          final bayRear = Iso3D.project(
            cx,
            cy,
            -r * 0.44,
            side * r,
            alt + r * 0.04,
            c,
            s,
          );
          final bayFront = Iso3D.project(
            cx,
            cy,
            r * 0.28,
            side * r,
            alt + r * 0.06,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, bayRear, bayFront, _axiomCyan, 2.0);
          Iso3D.fillCircle(canvas, bayFront, 1.4, _axiomLaser);
        }

        // Wide stealth manta airframe (`ol4.jpg`)
        final nose = Iso3D.project(cx, cy, r * 1.24, 0, alt + r * 0.20, c, s);
        final rShoulder =
            Iso3D.project(cx, cy, r * 0.44, r * 0.84, alt + r * 0.16, c, s);
        final rw =
            Iso3D.project(cx, cy, -r * 0.34, r * 1.68, alt + r * 0.10, c, s);
        final rNotch =
            Iso3D.project(cx, cy, -r * 0.92, r * 0.68, alt + r * 0.14, c, s);
        final centerNotch =
            Iso3D.project(cx, cy, -r * 0.56, 0, alt + r * 0.22, c, s);
        final lNotch =
            Iso3D.project(cx, cy, -r * 0.92, -r * 0.68, alt + r * 0.14, c, s);
        final lw =
            Iso3D.project(cx, cy, -r * 0.34, -r * 1.68, alt + r * 0.10, c, s);
        final lShoulder =
            Iso3D.project(cx, cy, r * 0.44, -r * 0.84, alt + r * 0.16, c, s);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(rShoulder.dx, rShoulder.dy)
          ..lineTo(rw.dx, rw.dy)
          ..lineTo(rNotch.dx, rNotch.dy)
          ..lineTo(centerNotch.dx, centerNotch.dy)
          ..lineTo(lNotch.dx, lNotch.dy)
          ..lineTo(lw.dx, lw.dy)
          ..lineTo(lShoulder.dx, lShoulder.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomHullDark);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _axiomCyan, 1.5);
        // Silver-chrome leading-edge trim & cyan geometric circuit runes on wings
        Iso3D.drawLineRound(canvas, lShoulder, nose, _axiomChrome, 1.4);
        Iso3D.drawLineRound(canvas, rShoulder, nose, _axiomChrome, 1.4);
        Iso3D.drawLineRound(canvas, lShoulder, lNotch, _axiomLaser, 1.1);
        Iso3D.drawLineRound(canvas, rShoulder, rNotch, _axiomLaser, 1.1);
        Iso3D.fillCircle(canvas, lw, 1.6, _axiomLaser);
        Iso3D.fillCircle(canvas, rw, 1.6, _axiomLaser);

        void drawRectIonNozzles() {
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farFinSide : -farFinSide;
            final nozL = Iso3D.project(
              cx,
              cy,
              -r * 0.82,
              side * r * 0.24 - r * 0.08,
              alt + r * 0.20,
              c,
              s,
            );
            final nozR = Iso3D.project(
              cx,
              cy,
              -r * 0.82,
              side * r * 0.24 + r * 0.08,
              alt + r * 0.20,
              c,
              s,
            );
            final plume = Iso3D.project(
              cx,
              cy,
              -r * (1.16 + 0.14 * math.sin(visualTime * 2.0)),
              side * r * 0.24,
              alt + r * 0.20,
              c,
              s,
            );
            final nozMid = Offset(
              (nozL.dx + nozR.dx) * 0.5,
              (nozL.dy + nozR.dy) * 0.5,
            );
            Iso3D.drawLineButt(canvas, nozMid, plume, _axiomCyan, 3.8);
            Iso3D.drawLineButt(canvas, nozL, nozR, _axiomChrome, 2.4);
            Iso3D.fillCircle(canvas, nozMid, 1.5, Colors.white);
          }
        }

        void drawObliqueMantaFin(double side) {
          final f0 = Iso3D.project(
            cx,
            cy,
            -r * 0.28,
            side * r * 0.34,
            alt + r * 0.24,
            c,
            s,
          );
          final f1 = Iso3D.project(
            cx,
            cy,
            -r * 0.82,
            side * r * 0.42,
            alt + r * 0.20,
            c,
            s,
          );
          final fTip = Iso3D.project(
            cx,
            cy,
            -r * 0.72,
            side * r * 0.68,
            alt + r * 0.62,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(f0.dx, f0.dy)
            ..lineTo(f1.dx, f1.dy)
            ..lineTo(fTip.dx, fTip.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _axiomSilver);
          Iso3D.drawLineRound(canvas, f0, fTip, _axiomCyan, 1.2);
        }

        if (s > 0.15) drawRectIonNozzles();
        drawObliqueMantaFin(farFinSide);

        // Beveled dorsal spine + synthetic Cálculo-Zero quantum dome
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.08,
          zBottom: alt + r * 0.16,
          zTop: alt + r * 0.44,
          halfLenX: r * 0.74,
          halfWidY: r * 0.26,
          topTaper: 0.68,
          baseColor: _axiomAbyss,
          topColor: _axiomSilver,
          rimColor: _axiomCyan,
        );
        final corePt = Iso3D.project(cx, cy, r * 0.22, 0, alt + r * 0.42, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: corePt.dx,
          cy: corePt.dy,
          zBase: 0,
          radius: r * 0.32,
          domeColor: _axiomCyan,
          collarColor: _axiomChrome,
        );

        drawObliqueMantaFin(-farFinSide);
        if (s <= 0.15) drawRectIonNozzles();

      case FactionId.astralAlien:
        // `air_alien` — Cruzador de Dobra Áuriga-IX (`ol4.jpg`): 360° Painter-sorted heavy
        // double-crescent star cruiser, wingtip cyan warp nacelles, elevated chrome-violet
        // prismatic command deck, spherical stern reactor with pulsing ionic plume & twin prow antimatter lances!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;

        void drawSternReactorPlume() {
          final sternCore =
              Iso3D.project(cx, cy, -r * 0.82, 0, alt + r * 0.26, c, s);
          final plumeTip = Iso3D.project(
            cx,
            cy,
            -r * (1.30 + 0.16 * math.sin(visualTime * 2.0)),
            0,
            alt + r * 0.24,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, sternCore, plumeTip, _veyrWarpCyan, 4.2);
          Iso3D.drawLineRound(canvas, sternCore, plumeTip, _veyrNeutronWhite, 1.8);
          Iso3D.drawDome3D(
            canvas,
            cx: sternCore.dx,
            cy: sternCore.dy,
            zBase: 0,
            radius: r * 0.30,
            fullSphere: true,
            domeColor: _veyrMagenta,
            collarColor: _veyrChrome,
          );
        }

        void drawProwAntimatterLances() {
          for (final side in <double>[farSide * 0.24, nearSide * 0.24]) {
            final lBase = Iso3D.project(
              cx,
              cy,
              r * 0.56,
              side * r,
              alt + r * 0.24,
              c,
              s,
            );
            final lTip = Iso3D.project(
              cx,
              cy,
              r * 1.64,
              side * r * 0.52,
              alt + r * 0.26,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, lBase, lTip, _veyrChrome, 2.8);
            Iso3D.drawLineRound(canvas, lBase, lTip, _veyrQuasarViolet, 1.3);
            Iso3D.fillCircle(canvas, lTip, 1.9, _veyrMagenta);
            Iso3D.fillCircle(canvas, lTip, 0.95, _veyrQuasarCore);
          }
        }

        void drawDoubleCrescentWingFlank(double side) {
          final rootFwd =
              Iso3D.project(cx, cy, r * 0.78, side * r * 0.24, alt + r * 0.22, c, s);
          final outerArc =
              Iso3D.project(cx, cy, r * 0.44, side * r * 1.12, alt + r * 0.20, c, s);
          final wingTip =
              Iso3D.project(cx, cy, -r * 0.28, side * r * 1.56, alt + r * 0.16, c, s);
          final innerNotch =
              Iso3D.project(cx, cy, -r * 0.08, side * r * 0.78, alt + r * 0.18, c, s);
          final innerCrescentTip =
              Iso3D.project(cx, cy, -r * 0.74, side * r * 1.04, alt + r * 0.20, c, s);
          final rootAft =
              Iso3D.project(cx, cy, -r * 0.70, side * r * 0.28, alt + r * 0.22, c, s);
          Iso3D.scratchPath
            ..reset()
            ..moveTo(rootFwd.dx, rootFwd.dy)
            ..lineTo(outerArc.dx, outerArc.dy)
            ..lineTo(wingTip.dx, wingTip.dy)
            ..lineTo(innerNotch.dx, innerNotch.dy)
            ..lineTo(innerCrescentTip.dx, innerCrescentTip.dy)
            ..lineTo(rootAft.dx, rootAft.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrIndigo);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrChromeShade, 1.4);
          Iso3D.drawLineRound(canvas, rootFwd, wingTip, _veyrQuasarViolet, 1.5);
          // Wingtip cyan warp nacelle
          final nacRear = Iso3D.project(
            cx,
            cy,
            -r * 0.48,
            side * r * 1.52,
            alt + r * 0.18,
            c,
            s,
          );
          final nacFwd = Iso3D.project(
            cx,
            cy,
            r * 0.06,
            side * r * 1.48,
            alt + r * 0.20,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, nacRear, nacFwd, _veyrChrome, 3.0);
          Iso3D.fillCircle(canvas, nacFwd, 2.0, _veyrWarpCyan);
          Iso3D.fillCircle(canvas, nacRear, 1.6, _veyrMagenta);
        }

        if (s >= 0.0) {
          drawSternReactorPlume();
        } else {
          drawProwAntimatterLances();
        }
        drawDoubleCrescentWingFlank(farSide);

        // Elevated chrome-violet prismatic command deck + astral crystal bridge
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.72,
          radiusTop: r * 0.44,
          zBottom: alt + r * 0.16,
          zTop: alt + r * 0.64,
          yaw: yaw,
          stretchX: 1.24,
          wallColor: _veyrObsidian,
          roofColor: _veyrChrome,
          rimColor: _veyrQuasarViolet,
        );
        final bridgePt =
            Iso3D.project(cx, cy, r * 0.16, 0, alt + r * 0.64, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: bridgePt.dx,
          cy: bridgePt.dy,
          zBase: 0,
          radius: r * 0.26,
          domeColor: _veyrWarpCyan,
          collarColor: _veyrQuasarViolet,
        );

        drawDoubleCrescentWingFlank(nearSide);
        if (s >= 0.0) {
          drawProwAntimatterLances();
        } else {
          drawSternReactorPlume();
        }

      case FactionId.solarHuman:
        // `air_solar` — Interceptador Delta Hélios-V: supersonic platinum-gold delta interceptor
        // with forward canards, sculpted dorsal spine, cyan-gold bubble canopy, twin canted stabilizers,
        // underwing solar missile pylons & twin incandescent afterburners!
        for (final side in const <double>[-0.72, 0.72]) {
          final mRear = Iso3D.project(
            cx,
            cy,
            -r * 0.48,
            side * r,
            alt + r * 0.04,
            c,
            s,
          );
          final mTip = Iso3D.project(
            cx,
            cy,
            r * 0.34,
            side * r,
            alt + r * 0.06,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, mRear, mTip, _solarGold, 2.2);
          Iso3D.fillCircle(canvas, mTip, 1.4, _solarCyan);
        }

        final nose = Iso3D.project(cx, cy, r * 1.62, 0, alt + r * 0.20, c, s);
        final rCanardIn =
            Iso3D.project(cx, cy, r * 0.92, r * 0.22, alt + r * 0.18, c, s);
        final rCanardTip =
            Iso3D.project(cx, cy, r * 0.64, r * 0.68, alt + r * 0.19, c, s);
        final rRoot =
            Iso3D.project(cx, cy, r * 0.52, r * 0.26, alt + r * 0.18, c, s);
        final rightWing =
            Iso3D.project(cx, cy, -r * 0.74, r * 1.46, alt + r * 0.12, c, s);
        final rStern =
            Iso3D.project(cx, cy, -r * 0.86, r * 0.42, alt + r * 0.18, c, s);
        final tail =
            Iso3D.project(cx, cy, -r * 0.56, 0, alt + r * 0.26, c, s);
        final lStern =
            Iso3D.project(cx, cy, -r * 0.86, -r * 0.42, alt + r * 0.18, c, s);
        final leftWing =
            Iso3D.project(cx, cy, -r * 0.74, -r * 1.46, alt + r * 0.12, c, s);
        final lRoot =
            Iso3D.project(cx, cy, r * 0.52, -r * 0.26, alt + r * 0.18, c, s);
        final lCanardTip =
            Iso3D.project(cx, cy, r * 0.64, -r * 0.68, alt + r * 0.19, c, s);
        final lCanardIn =
            Iso3D.project(cx, cy, r * 0.92, -r * 0.22, alt + r * 0.18, c, s);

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
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _solarGold, 1.5);
        Iso3D.fillCircle(canvas, leftWing, 1.6, _solarCyan);
        Iso3D.fillCircle(canvas, rightWing, 1.6, _solarCyan);

        // Twin canted vertical stabilizers + twin incandescent photonic afterburners (sorted by `c` & `s`)
        final farFinSide = c >= 0.0 ? -1.0 : 1.0;
        void drawAfterburners() {
          for (var pass = 0; pass < 2; pass++) {
            final side = pass == 0 ? farFinSide : -farFinSide;
            final jetNozzle = Iso3D.project(
              cx,
              cy,
              -r * 0.84,
              side * r * 0.24,
              alt + r * 0.22,
              c,
              s,
            );
            final jetFlame = Iso3D.project(
              cx,
              cy,
              -r * (1.16 + 0.14 * math.sin(visualTime * 2.0)),
              side * r * 0.24,
              alt + r * 0.22,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, jetNozzle, jetFlame, _solarCyan, 3.6);
            Iso3D.fillCircle(canvas, jetNozzle, 2.8, _solarGold);
            Iso3D.fillCircle(canvas, jetNozzle, 1.6, Colors.white);
          }
        }

        void drawCantedFin(double side) {
          final finB0 = Iso3D.project(
            cx,
            cy,
            -r * 0.36,
            side * r * 0.28,
            alt + r * 0.30,
            c,
            s,
          );
          final finB1 = Iso3D.project(
            cx,
            cy,
            -r * 0.80,
            side * r * 0.34,
            alt + r * 0.24,
            c,
            s,
          );
          final finTip = Iso3D.project(
            cx,
            cy,
            -r * 0.72,
            side * r * 0.56,
            alt + r * 0.68,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(finB0.dx, finB0.dy)
            ..lineTo(finB1.dx, finB1.dy)
            ..lineTo(finTip.dx, finTip.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, _solarGold);
          Iso3D.drawLineRound(canvas, finB0, finTip, Colors.white, 1.1);
        }

        if (s > 0.15) drawAfterburners();
        drawCantedFin(farFinSide);

        // Sculpted dorsal spine fuselage + cyan-gold bubble canopy
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.08,
          zBottom: alt + r * 0.16,
          zTop: alt + r * 0.48,
          halfLenX: r * 0.76,
          halfWidY: r * 0.24,
          topTaper: 0.66,
          baseColor: _solarPlatinum,
          topColor: _solarPearl,
          rimColor: _solarGold,
        );
        final canopyPt =
            Iso3D.project(cx, cy, r * 0.42, 0, alt + r * 0.46, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: canopyPt.dx,
          cy: canopyPt.dy,
          zBase: 0,
          radius: r * 0.28,
          domeColor: _solarCyan,
          collarColor: _solarGold,
        );

        drawCantedFin(-farFinSide);
        if (s <= 0.15) drawAfterburners();

      case FactionId.gaiaMonster:
        // `air_gaia` — Wyvern Bio-Elétrico Trovão-Verde: 360° Painter-sorted winged wyvern
        // (far wing -> longitudinal tail/head -> scaled draconic fuselage -> head/tail -> near wing)!
        final farSide = c >= 0.0 ? -1.0 : 1.0;
        final nearSide = -farSide;
        final flap = math.sin(visualTime * 3.0) * r * 0.52;
        final membraneCol = Iso3D.withAlpha(_gaiaEmerald, 0.84);
        final rimCol = Iso3D.withAlpha(_gaiaLime, 0.92);

        void drawWyvernWing(double side) {
          final wRoot = Iso3D.project(
            cx,
            cy,
            r * 0.28,
            side * r * 0.22,
            alt + r * 0.34,
            c,
            s,
          );
          final wJoint = Iso3D.project(
            cx,
            cy,
            r * 0.18,
            side * r * 0.94,
            alt + r * 0.54 + flap * 0.55,
            c,
            s,
          );
          final wTip = Iso3D.project(
            cx,
            cy,
            -r * 0.22,
            side * r * 1.68,
            alt + r * 0.50 + flap,
            c,
            s,
          );
          final wMidTrail = Iso3D.project(
            cx,
            cy,
            -r * 0.62,
            side * r * 1.08,
            alt + r * 0.26 + flap * 0.45,
            c,
            s,
          );
          final wRear = Iso3D.project(
            cx,
            cy,
            -r * 0.90,
            side * r * 0.38,
            alt + r * 0.16,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(wRoot.dx, wRoot.dy)
            ..lineTo(wJoint.dx, wJoint.dy)
            ..lineTo(wTip.dx, wTip.dy)
            ..lineTo(wMidTrail.dx, wMidTrail.dy)
            ..lineTo(wRear.dx, wRear.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, membraneCol);
          // Chitinous leading wing spar + bioelectric finger-ribs + ivory wing-thumb claw
          Iso3D.drawLineRound(canvas, wRoot, wJoint, _gaiaCarapaceDark, 2.4);
          Iso3D.drawLineRound(canvas, wJoint, wTip, rimCol, 1.9);
          Iso3D.drawLineRound(canvas, wJoint, wMidTrail, _gaiaSynapseCyan, 1.1);
          final clawPt = Iso3D.project(
            cx,
            cy,
            r * 0.44,
            side * r * 1.00,
            alt + r * 0.58 + flap * 0.55,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, wJoint, clawPt, _gaiaIvory, 1.7);
        }

        void drawWyvernTail() {
          final whip = math.sin(visualTime * 2.0) * r * 0.36;
          final tBase =
              Iso3D.project(cx, cy, -r * 0.90, 0, alt + r * 0.22, c, s);
          final tMid = Iso3D.project(
            cx,
            cy,
            -r * 1.34,
            whip * 0.5,
            alt + r * 0.16,
            c,
            s,
          );
          final tSting = Iso3D.project(
            cx,
            cy,
            -r * 1.74,
            whip,
            alt + r * 0.10,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, tBase, tMid, _gaiaCarapaceMid, 2.8);
          Iso3D.drawLineRound(canvas, tMid, tSting, _gaiaEmerald, 2.1);
          Iso3D.fillCircle(canvas, tSting, 2.4, _gaiaAmber);
          Iso3D.fillCircle(canvas, tSting, 1.2, _gaiaSynapseCyan);
        }

        void drawWyvernHead() {
          final neck =
              Iso3D.project(cx, cy, r * 0.84, 0, alt + r * 0.38, c, s);
          final head =
              Iso3D.project(cx, cy, r * 1.34, 0, alt + r * 0.48, c, s);
          void drawWyvernHorn(double side) {
            final horn = Iso3D.project(
              cx,
              cy,
              r * 1.04,
              side * r * 0.26,
              alt + r * 0.72,
              c,
              s,
            );
            Iso3D.drawLineRound(canvas, head, horn, _gaiaIvory, 1.7);
          }

          drawWyvernHorn(farSide);
          Iso3D.drawLineRound(canvas, neck, head, _gaiaCarapaceMid, 3.6);
          final spark =
              Iso3D.project(cx, cy, r * 1.54, 0, alt + r * 0.44, c, s);
          Iso3D.drawLineRound(canvas, head, spark, _gaiaSynapseCyan, 1.8);
          Iso3D.fillCircle(canvas, spark, 1.8, _gaiaLime);
          drawWyvernHorn(nearSide);
        }

        drawWyvernWing(farSide);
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
          radiusBottom: r * 0.80,
          radiusTop: r * 0.48,
          zBottom: alt,
          zTop: alt + r * 0.54,
          yaw: yaw,
          stretchX: 1.36,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaEmerald,
          rimColor: _gaiaLime,
        );
        for (final sx in const <double>[-0.36, 0.0, 0.36]) {
          final spB =
              Iso3D.project(cx, cy, sx * r, 0, alt + r * 0.54, c, s);
          final spT = Iso3D.project(
            cx,
            cy,
            (sx - 0.12) * r,
            0,
            alt + r * 0.82,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, spB, spT, _gaiaLime, 1.9);
        }
        if (s >= 0.0) {
          drawWyvernHead();
        } else {
          drawWyvernTail();
        }
        drawWyvernWing(nearSide);

      case FactionId.phageVirus:
        // `air_virus` — Dispersor Aéreo Nuvem-Negra: bio-synthetic swarm carrier with
        // faceted capsid core, beveled bio-membranous delta wings, lateral aerosolizer pods
        // (`far -> fuselage -> near`), ventral injector nozzles & rear-ordered nanoviral mist trail!
        final farPodSide = c >= 0.0 ? -1.0 : 1.0;

        void drawNanoviralMistTrail() {
          for (var p = 3; p >= 1; p--) {
            final mistPt = Iso3D.project(
              cx,
              cy,
              -r * (0.78 + p * 0.34),
              math.sin(visualTime * 2.0 + p) * r * 0.22,
              alt - p * 1.3,
              c,
              s,
            );
            Iso3D.fillCircle(
              canvas,
              mistPt,
              r * (0.44 - p * 0.07),
              Iso3D.withAlpha(
                p.isOdd ? _phageAcid : _phageMagenta,
                0.36 - p * 0.07,
              ),
            );
          }
        }

        void drawWingAndAerosolPod(double side) {
          final wRoot = Iso3D.project(
            cx,
            cy,
            r * 0.56,
            side * r * 0.26,
            alt + r * 0.18,
            c,
            s,
          );
          final wLead = Iso3D.project(
            cx,
            cy,
            -r * 0.12,
            side * r * 1.52,
            alt + r * 0.14,
            c,
            s,
          );
          final wNotch = Iso3D.project(
            cx,
            cy,
            -r * 0.78,
            side * r * 0.96,
            alt + r * 0.10,
            c,
            s,
          );
          final wTrail = Iso3D.project(
            cx,
            cy,
            -r * 0.64,
            side * r * 0.30,
            alt + r * 0.16,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(wRoot.dx, wRoot.dy)
            ..lineTo(wLead.dx, wLead.dy)
            ..lineTo(wNotch.dx, wNotch.dy)
            ..lineTo(wTrail.dx, wTrail.dy)
            ..close();
          Iso3D.fillPath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(_phageAbyss, 0.92),
          );
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageMagenta, 1.3);
          Iso3D.drawLineRound(canvas, wRoot, wLead, _phageTeal, 1.4);

          // Ventral injector nozzle + lateral aerosolizer capsule pod
          final nozzleTop = Iso3D.project(
            cx,
            cy,
            -r * 0.18,
            side * r * 0.78,
            alt + r * 0.18,
            c,
            s,
          );
          final nozzleBot = Iso3D.project(
            cx,
            cy,
            -r * 0.22,
            side * r * 0.78,
            alt - r * 0.16,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, nozzleTop, nozzleBot, _phageTeal, 2.2);
          Iso3D.fillCircle(canvas, nozzleBot, 1.6, _phageAcid);
          Iso3D.drawDome3D(
            canvas,
            cx: nozzleTop.dx,
            cy: nozzleTop.dy,
            zBase: 0,
            radius: r * 0.24,
            fullSphere: true,
            domeColor: _phageTeal,
            collarColor: _phageMagenta,
          );
        }

        // `s >= 0` => stern (`lx < 0`) is farther back than nose => draw mist trail FIRST!
        if (s >= 0.0) drawNanoviralMistTrail();
        drawWingAndAerosolPod(farPodSide);

        // Central faceted capsid core + forward quantum injector prow
        final prowTip =
            Iso3D.project(cx, cy, r * 1.44, 0, alt + r * 0.24, c, s);
        final prowBase =
            Iso3D.project(cx, cy, r * 0.62, 0, alt + r * 0.28, c, s);
        if (s < 0.0) {
          Iso3D.drawLineRound(canvas, prowBase, prowTip, _phageMagenta, 3.0);
          Iso3D.fillCircle(canvas, prowTip, 2.0, _phageAcid);
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.80,
          radiusTop: r * 0.46,
          zBottom: alt,
          zTop: alt + r * 0.62,
          yaw: yaw,
          stretchX: 1.32,
          wallColor: _phageChitin,
          roofColor: _phageMagenta,
          rimColor: _phageTeal,
        );
        final dorsalEye =
            Iso3D.project(cx, cy, r * 0.20, 0, alt + r * 0.64, c, s);
        Iso3D.fillCircle(canvas, dorsalEye, r * 0.18, _phageAcid);
        Iso3D.fillCircle(canvas, dorsalEye, r * 0.09, Colors.white);
        if (s >= 0.0) {
          Iso3D.drawLineRound(canvas, prowBase, prowTip, _phageMagenta, 3.0);
          Iso3D.fillCircle(canvas, prowTip, 2.0, _phageAcid);
        }

        drawWingAndAerosolPod(-farPodSide);
        if (s < 0.0) drawNanoviralMistTrail();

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
      // `ult_solar` — Lança Orbital "Alvorada-Ω": levitating orbital artifact with
      // 3 golden gyroscopic rings, octahedral solar crystal & twin collimator lances pointed in `yaw`!
      final zMid = hover + r * 0.56;
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);
      for (var k = 0; k < 3; k++) {
        final tilt = (k - 1) * 0.52 + math.sin(visualTime + k) * 0.20;
        canvas.save();
        canvas.translate(centerScreen.dx, centerScreen.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * (1.58 - k * 0.16),
            height: r * (1.58 - k * 0.16) * Iso3D.tiltY * 0.62,
          ),
          Iso3D.withAlpha(k == 1 ? _solarCyan : _solarGold, 0.86),
          k == 0 ? 1.8 : 1.3,
        );
        canvas.restore();
      }
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: zMid,
        radius: r * 0.52,
        halfHeight: r * 0.72,
        spinAngle: yaw + visualTime,
        primary: _solarCyan,
        accent: _solarGold,
      );
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final tip = Iso3D.project(cx, cy, r * 1.56, 0, zMid + r * 0.16, c, s);
      for (final side in const <double>[-0.22, 0.22]) {
        final butt =
            Iso3D.project(cx, cy, -r * 1.12, side * r, zMid - r * 0.08, c, s);
        final prong =
            Iso3D.project(cx, cy, r * 1.10, side * r * 0.75, zMid + r * 0.10, c, s);
        Iso3D.drawLineRound(canvas, butt, prong, _solarGold, 3.2);
        Iso3D.drawLineRound(canvas, prong, tip, _solarPearl, 2.4);
      }
      Iso3D.fillCircle(canvas, tip, 4.8, _solarCyan);
      Iso3D.fillCircle(canvas, tip, 2.5, Colors.white);
      return;
    }

    if (faction == FactionId.axiomMachine) {
      // `ult_axiom` — Canhão de Horizonte "Kronos-Null": levitating event-horizon artifact
      // with 3 gyroscopic containment rings, dark micro-singularity core with cyan-silver accretion halo
      // & twin collimator rails pointed in `yaw`!
      final zMid = hover + r * 0.56;
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);

      for (var k = 0; k < 3; k++) {
        final tilt = (k - 1) * 0.54 + math.sin(visualTime + k * 1.2) * 0.24;
        canvas.save();
        canvas.translate(centerScreen.dx, centerScreen.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * (1.62 - k * 0.16),
            height: r * (1.62 - k * 0.16) * Iso3D.tiltY * 0.64,
          ),
          Iso3D.withAlpha(
            k == 0 ? _axiomChrome : (k == 1 ? _axiomCyan : _axiomLaser),
            0.88,
          ),
          k == 0 ? 1.8 : 1.3,
        );
        canvas.restore();
      }

      void drawCollimatorRails() {
        final aperture =
            Iso3D.project(cx, cy, r * 1.54, 0, zMid + r * 0.10, c, s);
        for (final side in <double>[farSide * 0.26, nearSide * 0.26]) {
          final butt = Iso3D.project(
            cx,
            cy,
            -r * 1.10,
            side * r,
            zMid - r * 0.06,
            c,
            s,
          );
          final muzzle = Iso3D.project(
            cx,
            cy,
            r * 1.48,
            side * r * 0.72,
            zMid + r * 0.10,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, butt, muzzle, _axiomHullDark, 3.6);
          Iso3D.drawLineRound(canvas, butt, muzzle, _axiomChrome, 1.8);
          final coil = Iso3D.project(
            cx,
            cy,
            r * 0.92,
            side * r * 0.84,
            zMid + r * 0.06,
            c,
            s,
          );
          Iso3D.fillCircle(canvas, coil, 2.0, _axiomCyan);
        }
        Iso3D.fillCircle(canvas, aperture, 4.6, _axiomLaser);
        Iso3D.fillCircle(canvas, aperture, 2.8, _axiomAbyss);
        Iso3D.strokeCircle(canvas, aperture, 3.2, Colors.white, 1.1);
      }

      void drawEventHorizonSingularityCore() {
        Iso3D.fillCircle(
          canvas,
          centerScreen,
          r * 0.50,
          Iso3D.withAlpha(_axiomCyan, 0.34),
        );
        Iso3D.strokeCircle(
          canvas,
          centerScreen,
          r * 0.42,
          _axiomLaser,
          1.8,
        );
        Iso3D.fillCircle(canvas, centerScreen, r * 0.32, _axiomAbyss);
        Iso3D.strokeCircle(
          canvas,
          centerScreen,
          r * 0.33,
          Colors.white,
          1.1,
        );
      }

      if (s < 0.0) drawCollimatorRails();
      drawEventHorizonSingularityCore();
      if (s >= 0.0) drawCollimatorRails();
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `ult_cyborg` — Alabarda Termo-Cinética "Ragnarok-Prime": levitating forge artifact
      // with 3 thermo-crimson gyroscopic rings, crimson-amber octahedral Forge Core & the full
      // Alabarda-Canhão oriented in `yaw` with incandescent crescent blade and twin piercing prongs!
      final zMid = hover + r * 0.56;
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);

      for (var k = 0; k < 3; k++) {
        final tilt = (k - 1) * 0.50 + math.sin(visualTime + k * 1.1) * 0.22;
        canvas.save();
        canvas.translate(centerScreen.dx, centerScreen.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * (1.60 - k * 0.16),
            height: r * (1.60 - k * 0.16) * Iso3D.tiltY * 0.64,
          ),
          Iso3D.withAlpha(
            k == 1 ? _cyborgAmber : _cyborgCrimson,
            0.88,
          ),
          k == 0 ? 1.8 : 1.3,
        );
        canvas.restore();
      }

      final buttPt = Iso3D.project(cx, cy, -r * 1.18, 0, zMid - r * 0.10, c, s);
      final collarPt = Iso3D.project(cx, cy, r * 0.54, 0, zMid + r * 0.06, c, s);
      final prongTop = Iso3D.project(cx, cy, r * 1.56, 0, zMid + r * 0.22, c, s);
      final prongBot = Iso3D.project(cx, cy, r * 1.50, 0, zMid + r * 0.06, c, s);
      final bladeApex = Iso3D.project(cx, cy, r * 0.88, 0, zMid + r * 0.72, c, s);
      final bladeBelly = Iso3D.project(cx, cy, r * 1.28, 0, zMid - r * 0.12, c, s);
      final bladeHeel = Iso3D.project(cx, cy, r * 0.66, 0, zMid - r * 0.36, c, s);

      void drawHalberdBladeAndProngs() {
        Iso3D.scratchPath
          ..reset()
          ..moveTo(collarPt.dx, collarPt.dy)
          ..lineTo(bladeApex.dx, bladeApex.dy)
          ..quadraticBezierTo(
            bladeBelly.dx,
            bladeBelly.dy,
            bladeHeel.dx,
            bladeHeel.dy,
          )
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _cyborgAmber);
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          _cyborgSolarCore,
          1.8,
          round: true,
        );
        Iso3D.drawLineRound(canvas, bladeApex, bladeBelly, Colors.white, 1.2);
        Iso3D.drawLineRound(canvas, collarPt, prongTop, _cyborgChrome, 3.0);
        Iso3D.drawLineRound(canvas, collarPt, prongBot, _cyborgCrimson, 2.5);
        Iso3D.fillCircle(canvas, prongTop, 2.6, _cyborgAmber);
        Iso3D.fillCircle(canvas, prongTop, 1.3, Colors.white);
      }

      void drawShaftAndButt() {
        Iso3D.fillCircle(canvas, buttPt, 3.0, _cyborgAmber);
        Iso3D.fillCircle(canvas, buttPt, 1.5, _cyborgSolarCore);
        Iso3D.drawLineRound(canvas, buttPt, collarPt, _cyborgTitaniumDark, 4.0);
        Iso3D.drawLineRound(canvas, buttPt, collarPt, _cyborgChrome, 1.8);
      }

      if (s >= 0.0) drawShaftAndButt();
      if (s < 0.0) drawHalberdBladeAndProngs();

      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: zMid,
        radius: r * 0.48,
        halfHeight: r * 0.68,
        spinAngle: yaw - visualTime,
        primary: _cyborgCrimson,
        accent: _cyborgAmber,
      );

      if (s >= 0.0) drawHalberdBladeAndProngs();
      if (s < 0.0) drawShaftAndButt();
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `ult_alien` — Cetro de Quasar "Estrela de Veyr": 360° Painter-sorted levitating
      // quasar artifact with 3 inclined astral gyroscopic rings, violet-cyan octahedral
      // singularity & Auriga crescent claws pointed along `yaw`!
      final zMid = hover + r * 0.56;
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);

      for (var k = 0; k < 3; k++) {
        final tilt = (k - 1) * 0.54 + math.sin(visualTime + k * 1.15) * 0.22;
        canvas.save();
        canvas.translate(centerScreen.dx, centerScreen.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * (1.62 - k * 0.16),
            height: r * (1.62 - k * 0.16) * Iso3D.tiltY * 0.64,
          ),
          Iso3D.withAlpha(
            k == 0
                ? _veyrChrome
                : (k == 1 ? _veyrWarpCyan : _veyrMagenta),
            0.88,
          ),
          k == 0 ? 1.8 : 1.3,
        );
        canvas.restore();
      }

      final pommel = Iso3D.project(cx, cy, -r * 1.18, 0, zMid - r * 0.10, c, s);
      final collar = Iso3D.project(cx, cy, r * 0.72, 0, zMid + r * 0.06, c, s);
      final focalStar =
          Iso3D.project(cx, cy, r * 1.54, 0, zMid + r * 0.14, c, s);

      void drawScepterPommel() {
        Iso3D.drawLineRound(canvas, pommel, collar, _veyrIndigo, 3.6);
        Iso3D.drawLineRound(canvas, pommel, collar, _veyrChrome, 1.8);
        Iso3D.fillCircle(canvas, pommel, 2.4, _veyrWarpCyan);
      }

      void drawAurigaCrescentClaws() {
        for (final side in <double>[farSide, nearSide]) {
          final cMid = Iso3D.project(
            cx,
            cy,
            r * 1.12,
            side * r * 0.46,
            zMid + r * 0.10,
            c,
            s,
          );
          final cTip = Iso3D.project(
            cx,
            cy,
            r * 1.52,
            side * r * 0.18,
            zMid + r * 0.14,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, collar, cMid, _veyrChromeShade, 2.8);
          Iso3D.drawLineRound(canvas, cMid, cTip, _veyrQuasarViolet, 2.2);
          Iso3D.fillCircle(canvas, cTip, 1.4, _veyrWarpCyan);
        }
        Iso3D.fillCircle(canvas, focalStar, 4.6, _veyrMagenta);
        Iso3D.fillCircle(canvas, focalStar, 2.8, _veyrWarpCyan);
        Iso3D.fillCircle(canvas, focalStar, 1.5, _veyrNeutronWhite);
      }

      if (s >= 0.0) {
        drawScepterPommel();
      } else {
        drawAurigaCrescentClaws();
      }

      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: zMid,
        radius: r * 0.52,
        halfHeight: r * 0.72,
        spinAngle: yaw + visualTime,
        primary: _veyrQuasarViolet,
        accent: _veyrWarpCyan,
      );

      if (s >= 0.0) {
        drawAurigaCrescentClaws();
      } else {
        drawScepterPommel();
      }
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `ult_gaia` — Canhão Simbiótico "Coração de Gaia": levitating bio-volcanic organism
      // with pulsing emerald-amber cardiac crystal, 3 ivory-chitin rib arches & twin volcanic barrels!
      final zMid = hover + r * 0.54;
      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      // Bioelectric TerraVein resonance ring
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy - (zMid - r * 0.16) * Iso3D.zScale),
          width: r * 1.56,
          height: r * 1.56 * Iso3D.tiltY * 0.68,
        ),
        Iso3D.withAlpha(_gaiaSynapseCyan, 0.78),
        1.5,
      );

      void drawRibCages(double side) {
        final pulse = 1.0 + math.sin(visualTime * 2.0) * 0.08;
        final ribOrder = s >= 0.0
            ? const <double>[-0.36, 0.0, 0.36]
            : const <double>[0.36, 0.0, -0.36];
        for (final lxOff in ribOrder) {
          final rBot = Iso3D.project(
            cx,
            cy,
            lxOff * r,
            side * r * 0.16,
            zMid - r * 0.34,
            c,
            s,
          );
          final rMid = Iso3D.project(
            cx,
            cy,
            lxOff * r,
            side * r * 0.66 * pulse,
            zMid + r * 0.05,
            c,
            s,
          );
          final rTop = Iso3D.project(
            cx,
            cy,
            lxOff * r,
            side * r * 0.18,
            zMid + r * 0.46,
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
            2.6,
            round: true,
          );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _gaiaIvory,
            1.2,
            round: true,
          );
        }
      }

      void drawVolcanicTwinBarrels() {
        for (final side in <double>[farSide * 0.22, nearSide * 0.22]) {
          final bStart = Iso3D.project(
            cx,
            cy,
            r * 0.26,
            side * r,
            zMid + r * 0.02,
            c,
            s,
          );
          final bEnd = Iso3D.project(
            cx,
            cy,
            r * 1.40,
            side * r * 0.72,
            zMid + r * 0.14,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, bStart, bEnd, _gaiaCarapaceDark, 4.0);
          Iso3D.drawLineRound(canvas, bStart, bEnd, _gaiaMagma, 1.8);
          Iso3D.fillCircle(canvas, bEnd, 2.8, _gaiaMagma);
          Iso3D.fillCircle(canvas, bEnd, 1.8, _gaiaAmber);
          Iso3D.fillCircle(canvas, bEnd, 0.9, Colors.white);
        }
      }

      drawRibCages(farSide);
      if (s < 0.0) drawVolcanicTwinBarrels();
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: zMid,
        radius: r * 0.52,
        halfHeight: r * 0.72,
        spinAngle: yaw + visualTime,
        primary: _gaiaEmerald,
        accent: _gaiaAmber,
      );
      if (s >= 0.0) drawVolcanicTwinBarrels();
      drawRibCages(nearSide);
      return;
    }

    if (faction == FactionId.phageVirus) {
      // `ult_virus` — Foice Molecular "Paciente Zero-Ω": levitating apocalyptic scythe
      // with gyroscopic containment rings, quantum double-helix spine, central capsid crystal
      // & immense crescent atomic-cleavage plasma blade (`Iso3D.scratchPath`) oriented in `yaw`!
      final zMid = hover + r * 0.56;
      final centerScreen = Offset(cx, cy - zMid * Iso3D.zScale);
      for (var k = 0; k < 2; k++) {
        final tilt = (k == 0 ? 0.46 : -0.46) + math.sin(visualTime + k) * 0.22;
        canvas.save();
        canvas.translate(centerScreen.dx, centerScreen.dy);
        canvas.rotate(tilt);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * (1.52 - k * 0.18),
            height: r * (1.52 - k * 0.18) * Iso3D.tiltY * 0.62,
          ),
          Iso3D.withAlpha(k == 0 ? _phageMagenta : _phageTeal, 0.86),
          k == 0 ? 1.8 : 1.4,
        );
        canvas.restore();
      }

      final c = math.cos(yaw);
      final s = math.sin(yaw);
      final butt = Iso3D.project(cx, cy, -r * 1.16, 0, zMid - r * 0.10, c, s);
      final headHub = Iso3D.project(cx, cy, r * 0.76, 0, zMid + r * 0.12, c, s);
      final hornBack =
          Iso3D.project(cx, cy, r * 0.48, r * 0.78, zMid + r * 0.42, c, s);
      final bladeApex =
          Iso3D.project(cx, cy, r * 1.54, r * 0.22, zMid + r * 0.26, c, s);
      final bladeBeak =
          Iso3D.project(cx, cy, r * 1.24, -r * 0.78, zMid - r * 0.04, c, s);
      final innerArc =
          Iso3D.project(cx, cy, r * 0.98, -r * 0.14, zMid + r * 0.12, c, s);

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
            headHub.dx,
            headHub.dy,
          )
          ..close();
        Iso3D.fillPath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(_phageMagenta, 0.90),
        );
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageTeal, 2.0, round: true);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(hornBack.dx, hornBack.dy)
          ..quadraticBezierTo(
            bladeApex.dx,
            bladeApex.dy,
            bladeBeak.dx,
            bladeBeak.dy,
          );
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _phageAcid, 2.6, round: true);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 1.2, round: true);
        Iso3D.fillCircle(canvas, bladeBeak, 3.0, _phageAcid);
        Iso3D.fillCircle(canvas, bladeBeak, 1.5, Colors.white);
      }

      if (s < 0.0) drawCrescentBlade();

      // Quantum double-helix spine + central spinning capsid crystal
      Iso3D.drawLineRound(canvas, butt, headHub, _phageAbyss, 4.2);
      for (var seg = 0; seg < 4; seg++) {
        final t0 = seg / 4.0;
        final t1 = (seg + 1) / 4.0;
        final lx0 = -r * 1.12 + (r * 1.84) * t0;
        final lx1 = -r * 1.12 + (r * 1.84) * t1;
        final ly0 = (seg.isEven ? 1.0 : -1.0) * r * 0.18;
        final ly1 = -ly0;
        final a0 = Iso3D.project(cx, cy, lx0, ly0, zMid, c, s);
        final a1 = Iso3D.project(cx, cy, lx1, ly1, zMid + r * 0.06, c, s);
        final b0 = Iso3D.project(cx, cy, lx0, -ly0, zMid, c, s);
        final b1 = Iso3D.project(cx, cy, lx1, -ly1, zMid - r * 0.06, c, s);
        Iso3D.drawLineRound(canvas, a0, a1, _phageMagenta, 1.8);
        Iso3D.drawLineRound(canvas, b0, b1, _phageTeal, 1.6);
      }
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: zMid,
        radius: r * 0.46,
        halfHeight: r * 0.64,
        spinAngle: yaw + visualTime,
        primary: _phageMagenta,
        accent: _phageTeal,
      );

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
