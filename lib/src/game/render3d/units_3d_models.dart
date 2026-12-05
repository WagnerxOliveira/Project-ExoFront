import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Procedural Isometric/Dimetric 3D Modeler for all Sovereign Heroes, Constructors,
/// Unique Mounts, Monsters/Viruses, Heavy Siege Tanks/Mechs, Air Supremacy Ships,
/// and Ultimate Weapons in TERRAVEIN: SOVEREIGNS OF 3021.
/// Strictly Zero-GC per frame via `Iso3D` pre-allocated paints, paths & cached shaders.
class Units3DModels {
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
        (spec.isHarvester &&
            (faction == FactionId.axiomMachine ||
                faction == FactionId.astralAlien)) ||
        (spec.isMonster &&
            (faction == FactionId.solarHuman ||
                faction == FactionId.astralAlien ||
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

    Iso3D.drawBattleDamage3D(
      canvas,
      cx: cx,
      cy: cy,
      zRoof: spec.isFlying ? Iso3D.airUnitBaseAltitude + 2.0 : radius * 0.85,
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

  /// 6 Sovereign Heroes in 3D Armor + Mount + Ultimate Weapon + 3D Spherical Shield!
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
    final flies = mounted &&
        (faction == FactionId.solarHuman ||
            faction == FactionId.axiomMachine ||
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
      case FactionId.chromeCyborg:
      case FactionId.solarHuman:
        // Iconic 8-wheeled (`cyborg`) / 6-wheeled (`solar`) Armored Gatherer Truck (`images.jpg`)!
        final pairs = faction == FactionId.chromeCyborg ? 4 : 3;
        _drawWheelsOrTracks3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          halfLen: r * 1.05,
          halfWid: r * 0.68,
          wheelPairs: pairs,
          isTracked: false,
          hubColor: accent,
        );
        // Rear ribbed cargo bed
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: -r * 0.28,
          by: 0,
          zBottom: 2.5,
          zTop: r * 0.78,
          halfLenX: r * 0.68,
          halfWidY: r * 0.62,
          baseColor: faction == FactionId.chromeCyborg
              ? const Color(0xFFD97706)
              : const Color(0xFFE2E8F0),
          topColor: accent,
          rimColor: primary,
        );
        // Armored forward cab
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.62,
          by: 0,
          zBottom: 2.5,
          zTop: r * 0.92,
          halfLenX: r * 0.38,
          halfWidY: r * 0.56,
          topTaper: 0.82,
          baseColor: const Color(0xFF334155),
          topColor: primary,
          rimColor: Colors.white,
        );

      case FactionId.axiomMachine:
      case FactionId.astralAlien:
        // Hovering 3D Drone / Weaver Probe with front laser claws (`ol4.jpg`)
        final hover = 4.0 + math.sin(visualTime * 2.0) * 1.5;
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: faction == FactionId.astralAlien ? 3 : 6,
          radiusBottom: r * 0.95,
          radiusTop: r * 0.68,
          zBottom: hover,
          zTop: hover + r * 0.58,
          yaw: yaw,
          wallColor: const Color(0xFF1E293B),
          roofColor: primary,
          rimColor: accent,
        );
        for (final side in const <double>[-0.38, 0.38]) {
          final p0 = Iso3D.project(cx, cy, r * 0.65, side * r, hover + 2, c, s);
          final p1 =
              Iso3D.project(cx, cy, r * 1.22, side * r * 0.5, hover + 2, c, s);
          Iso3D.drawLineButt(canvas, p0, p1, accent, 2.0);
        }

      case FactionId.gaiaMonster:
      case FactionId.phageVirus:
      case FactionId.neutral:
        // 6-legged Scarab Symbiote / Bacteriophage Replicator Nanobot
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
    final c = math.cos(yaw);
    final s = math.sin(yaw);

    if (isFlying) {
      switch (faction) {
        case FactionId.axiomMachine:
          // `mnt_axiom` — Corcel Mag-Lev Tesseract: mirrored-chrome hover steed with 4 cyan repulsor pods!
          for (final lx in <double>[-r * 0.62, r * 0.62]) {
            for (final side in const <double>[-0.55, 0.55]) {
              final pod = Iso3D.project(cx, cy, lx, side * r, alt, c, s);
              Iso3D.fillCircle(canvas, pod, 3.0, primary);
            }
          }
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            zBottom: alt + 1.5,
            zTop: alt + r * 0.54,
            halfLenX: r * 1.12,
            halfWidY: r * 0.46,
            topTaper: 0.76,
            baseColor: const Color(0xFFCBD5E1),
            topColor: Colors.white,
            rimColor: primary,
          );
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw + visualTime * 0.5,
            zBottom: alt + r * 0.56,
            zTop: alt + r * 0.96,
            halfLenX: r * 0.28,
            halfWidY: r * 0.28,
            baseColor: primary,
            topColor: Colors.white,
            rimColor: accent,
          );

        case FactionId.astralAlien:
          // `mnt_alien` — Arraia Celeste Nebulosa-X: bio-astral manta ray with undulating luminous tail!
          final nose = Iso3D.project(cx, cy, r * 1.15, 0, alt + 3, c, s);
          final lw = Iso3D.project(cx, cy, -r * 0.25, -r * 1.55, alt + 4, c, s);
          final rw = Iso3D.project(cx, cy, -r * 0.25, r * 1.55, alt + 4, c, s);
          final rear = Iso3D.project(cx, cy, -r * 0.78, 0, alt + 2, c, s);
          Iso3D.scratchPath
            ..reset()
            ..moveTo(nose.dx, nose.dy)
            ..lineTo(rw.dx, rw.dy)
            ..lineTo(rear.dx, rear.dy)
            ..lineTo(lw.dx, lw.dy)
            ..close();
          Iso3D.fillPath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(primary, 0.88),
          );
          final whip = math.sin(visualTime * 2.0) * r * 0.45;
          final tailTip = Iso3D.project(cx, cy, -r * 1.75, whip, alt + 1, c, s);
          Iso3D.drawLineRound(canvas, rear, tailTip, accent, 2.4);
          Iso3D.fillCircle(canvas, tailTip, 2.5, Colors.white);

        case FactionId.phageVirus:
          // `mnt_virus` — Serpente Quântica Helicoide: counter-rotating double-helix floating serpent!
          Offset? prevA;
          Offset? prevB;
          for (var seg = 0; seg < 6; seg++) {
            final t = seg / 5.0;
            final lx = r * (1.15 - t * 2.35);
            final phase = visualTime * 2.0 + seg * 1.05;
            final lyA = math.sin(phase) * r * 0.48;
            final lzA = alt + 3.0 + math.cos(phase) * r * 0.28;
            final ptA = Iso3D.project(cx, cy, lx, lyA, lzA, c, s);
            final ptB = Iso3D.project(
              cx,
              cy,
              lx,
              -lyA,
              alt + 3.0 - math.cos(phase) * r * 0.28,
              c,
              s,
            );
            if (prevA != null && prevB != null) {
              Iso3D.drawLineRound(canvas, prevA, ptA, primary, 2.6);
              Iso3D.drawLineRound(canvas, prevB, ptB, accent, 2.4);
            }
            Iso3D.fillCircle(canvas, ptA, seg == 0 ? 3.4 : 2.0, Colors.white);
            prevA = ptA;
            prevB = ptB;
          }

        default:
          // `mnt_solar` — Grifo Fotônico Aether-IX: solar biomech griffin with 4 photonic wings!
          final flap = math.sin(visualTime * 3.0) * r * 0.42;
          final wingCol = Iso3D.withAlpha(accent, 0.86);
          for (final side in const <double>[-1.0, 1.0]) {
            final p0 =
                Iso3D.project(cx, cy, r * 0.25, side * r * 0.2, alt + 3, c, s);
            final p1 = Iso3D.project(
              cx,
              cy,
              -r * 0.35,
              side * r * 1.55,
              alt + 6 + flap,
              c,
              s,
            );
            final p2 =
                Iso3D.project(cx, cy, -r * 0.95, side * r * 0.4, alt + 2, c, s);
            Iso3D.scratchPath
              ..reset()
              ..moveTo(p0.dx, p0.dy)
              ..lineTo(p1.dx, p1.dy)
              ..lineTo(p2.dx, p2.dy)
              ..close();
            Iso3D.fillPath(canvas, Iso3D.scratchPath, wingCol);
          }
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            zBottom: alt,
            zTop: alt + r * 0.48,
            halfLenX: r * 1.08,
            halfWidY: r * 0.38,
            topTaper: 0.72,
            baseColor: primary,
            topColor: Colors.white,
            rimColor: accent,
          );
      }
    } else {
      // Quadruped Fenrir-V8 Cyber-Wolf (`cyborg`) / Thunder-Scale Behemoth (`gaia`)
      for (final lx in <double>[-r * 0.55, r * 0.55]) {
        for (final side in const <double>[-1.0, 1.0]) {
          final step = math.sin(walkPhase + lx + side) * r * 0.22;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            hipLx: lx,
            hipLy: side * r * 0.42,
            hipLz: r * 0.45,
            footLx: lx + step,
            footLy: side * r * 0.62,
            kneeLiftZ: r * 0.18,
            femurColor: const Color(0xFF334155),
            tibiaColor: accent,
            thickness: 2.5,
          );
        }
      }
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        zBottom: r * 0.32,
        zTop: r * 0.86,
        halfLenX: r * 1.02,
        halfWidY: r * 0.52,
        topTaper: 0.80,
        baseColor: primary,
        topColor: accent,
        rimColor: Colors.white,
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
      // Iconic 4-legged Arachnid Mecha Walker ("Chaos" — `7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`!)
      for (final lx in <double>[-r * 0.52, r * 0.52]) {
        for (final side in const <double>[-1.0, 1.0]) {
          final step = math.sin(walkPhase + lx * 0.4 + side) * r * 0.25;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            hipLx: lx * 0.65,
            hipLy: side * r * 0.45,
            hipLz: r * 0.52,
            footLx: lx * 1.45 + step,
            footLy: side * r * 1.28,
            kneeLiftZ: r * 0.48,
            femurColor: const Color(0xFFE2E8F0),
            tibiaColor: const Color(0xFFEF4444),
            jointGlow: primary,
            thickness: 2.7,
          );
        }
      }
      // Bulbous metallic arachnid carapace + glowing optic sensors
      Iso3D.drawDome3D(
        canvas,
        cx: cx,
        cy: cy,
        zBase: r * 0.42,
        radius: r * 0.72,
        fullSphere: true,
        domeColor: const Color(0xFF94A3B8),
        collarColor: primary,
      );
      return;
    }

    if (faction == FactionId.solarHuman) {
      // `mon_solar` — Serafim de Plasma Vivente: levitating astral guardian with 4 incandescent plasma wings!
      final flap = math.sin(visualTime * 2.0) * r * 0.34;
      final col0 = Iso3D.withAlpha(accent, 0.82);
      final col1 = Iso3D.withAlpha(primary, 0.82);
      for (final tier in const <double>[0.0, 1.0]) {
        final zOff = tier * r * 0.36;
        final span = tier == 0.0 ? 1.55 : 1.18;
        final wCol = tier == 0.0 ? col0 : col1;
        for (final side in const <double>[-1.0, 1.0]) {
          final root = Iso3D.project(
            cx,
            cy,
            0,
            side * r * 0.22,
            alt + r * 0.45 + zOff,
            c,
            s,
          );
          final tip = Iso3D.project(
            cx,
            cy,
            -r * (0.45 + tier * 0.22),
            side * r * span,
            alt + r * 0.85 + zOff + flap * (tier == 0 ? 1.0 : -0.7),
            c,
            s,
          );
          final trail = Iso3D.project(
            cx,
            cy,
            -r * 0.75,
            side * r * 0.45,
            alt + r * 0.25 + zOff,
            c,
            s,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(root.dx, root.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(trail.dx, trail.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, wCol);
        }
      }
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.65,
        radius: r * 0.56,
        halfHeight: r * 0.78,
        spinAngle: yaw,
        primary: primary,
        accent: accent,
      );
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `mon_alien` — Leviatã do Vácuo Estelar: 5-segment undulating 3D cosmic serpent!
      final headTint = Iso3D.tint(primary, Colors.white, 0.28);
      for (var seg = 4; seg >= 0; seg--) {
        final t = seg / 4.0;
        final lx = r * (0.95 - t * 2.15);
        final sway =
            math.sin(visualTime * 2.0 + seg * 0.95) * r * (0.14 + t * 0.34);
        final lz = alt +
            r * (0.52 - t * 0.16) +
            math.cos(visualTime * 2.0 + seg) * 1.4;
        final pt = Iso3D.project(cx, cy, lx, sway, lz, c, s);
        final segR = r * (0.56 - t * 0.26);
        Iso3D.drawDome3D(
          canvas,
          cx: pt.dx,
          cy: pt.dy,
          zBase: 0,
          radius: segR,
          fullSphere: true,
          domeColor: seg == 0 ? headTint : primary,
          collarColor: seg.isEven ? accent : null,
        );
      }
      // Twin cosmic quasar mandibles on head
      for (final side in const <double>[-0.32, 0.32]) {
        final jaw0 =
            Iso3D.project(cx, cy, r * 1.05, side * r, alt + r * 0.48, c, s);
        final jaw1 = Iso3D.project(
          cx,
          cy,
          r * 1.52,
          side * r * 0.45,
          alt + r * 0.42,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, jaw0, jaw1, accent, 2.2);
      }
      return;
    }

    // Articulated bio/cyber/viral assault predators (`cyborg`, `gaia`, `virus`)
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
    } else if (faction == FactionId.gaiaMonster) {
      // `mon_gaia` — Carnifex Dracônico Esmeralda: glowing dorsal bio-spines & draconic jaws!
      for (final sx in const <double>[-0.45, 0.0, 0.45]) {
        final spBase = Iso3D.project(cx, cy, sx * r, 0, r * 0.90, c, s);
        final spTip =
            Iso3D.project(cx, cy, (sx - 0.16) * r, 0, r * 1.36, c, s);
        Iso3D.drawLineRound(canvas, spBase, spTip, accent, 2.4);
      }
      for (final side in const <double>[-0.28, 0.28]) {
        final j0 = Iso3D.project(cx, cy, r * 0.88, side * r, r * 0.55, c, s);
        final j1 =
            Iso3D.project(cx, cy, r * 1.36, side * r * 0.35, r * 0.48, c, s);
        Iso3D.drawLineButt(canvas, j0, j1, Colors.white, 2.0);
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
        // Tall Bipedal Assault Mech with twin shoulder missile pods (`gameon_nota-outlive25`)!
        for (final side in const <double>[-1.0, 1.0]) {
          final stride =
              math.sin(walkPhase + (side < 0 ? 0 : math.pi)) * r * 0.30;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: yaw,
            hipLx: 0,
            hipLy: side * r * 0.42,
            hipLz: r * 0.58,
            footLx: stride,
            footLy: side * r * 0.52,
            kneeLiftZ: r * 0.22,
            femurColor: const Color(0xFF52525B),
            tibiaColor: const Color(0xFF27272A),
            jointGlow: accent,
            thickness: 3.4,
          );
        }
        // Armored mech chest rotating toward turretYaw
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          zBottom: r * 0.52,
          zTop: r * 1.18,
          halfLenX: r * 0.58,
          halfWidY: r * 0.68,
          baseColor: const Color(0xFF3F3F46),
          topColor: primary,
          rimColor: accent,
        );
        // Twin elevated shoulder missile pods (red/crimson warheads)
        for (final side in const <double>[-0.68, 0.68]) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: turretYaw,
            bx: -r * 0.1,
            by: side * r,
            zBottom: r * 1.05,
            zTop: r * 1.45,
            halfLenX: r * 0.36,
            halfWidY: r * 0.26,
            baseColor: primary,
            topColor: Colors.white,
            rimColor: accent,
          );
        }

      case FactionId.astralAlien:
        // Tall 3-Legged Gravitational Tripod firing twin continuous beams (`outlive2.jpg`)!
        for (var k = 0; k < 3; k++) {
          final a = yaw + k * (2 * math.pi / 3);
          final step = math.sin(walkPhase + k * 2.0) * r * 0.18;
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: a,
            hipLx: r * 0.32,
            hipLy: 0,
            hipLz: r * 0.78,
            footLx: r * 1.15 + step,
            footLy: 0,
            kneeLiftZ: r * 0.28,
            femurColor: const Color(0xFF312E81),
            tibiaColor: accent,
            jointGlow: primary,
            thickness: 2.7,
          );
        }
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: r * 0.78,
          radius: r * 0.68,
          fullSphere: true,
          domeColor: primary,
          collarColor: accent,
        );
        for (final side in const <double>[-0.25, 0.25]) {
          final p0 =
              Iso3D.project(cx, cy, r * 0.4, side * r, r * 0.85, tc, ts);
          final p1 =
              Iso3D.project(cx, cy, r * 1.38, side * r, r * 0.80, tc, ts);
          Iso3D.drawLineButt(canvas, p0, p1, const Color(0xFFFACC15), 2.6);
        }

      case FactionId.gaiaMonster:
        // Quadruped Living Carapace-Titan Siege Mortar (`gameon_nota-outlive25` organic bunker)
        for (final lx in <double>[-r * 0.58, r * 0.58]) {
          for (final side in const <double>[-1.0, 1.0]) {
            Iso3D.drawArticulatedLeg3D(
              canvas,
              cx: cx,
              cy: cy,
              yaw: yaw,
              hipLx: lx,
              hipLy: side * r * 0.55,
              hipLz: r * 0.38,
              footLx: lx,
              footLy: side * r * 0.98,
              kneeLiftZ: r * 0.18,
              femurColor: const Color(0xFF065F46),
              tibiaColor: primary,
              thickness: 3.2,
            );
          }
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.98,
          radiusTop: r * 0.66,
          zBottom: r * 0.25,
          zTop: r * 0.95,
          yaw: yaw,
          wallColor: const Color(0xFF065F46),
          roofColor: primary,
          rimColor: accent,
        );
        // Glowing bio-plasma dorsal mortar crater
        Iso3D.fillCircle(
          canvas,
          Offset(cx, cy - r * 0.95 * Iso3D.zScale),
          r * 0.32,
          accent,
        );

      case FactionId.axiomMachine:
        // `mac_axiom` — Aniquilador Hexa-Goliath: 6 heavy articulated outrigger pods + dorsal rack + twin railguns!
        for (var leg = 0; leg < 3; leg++) {
          final lx = (leg - 1) * r * 0.66;
          for (final side in const <double>[-1.0, 1.0]) {
            final step = math.sin(walkPhase + leg * 1.1 + side) * r * 0.16;
            Iso3D.drawArticulatedLeg3D(
              canvas,
              cx: cx,
              cy: cy,
              yaw: yaw,
              hipLx: lx,
              hipLy: side * r * 0.58,
              hipLz: r * 0.36,
              footLx: lx + step,
              footLy: side * r * 1.08,
              kneeLiftZ: r * 0.20,
              femurColor: const Color(0xFF475569),
              tibiaColor: const Color(0xFF94A3B8),
              jointGlow: primary,
              thickness: 2.6,
            );
          }
        }
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.24,
          zTop: r * 0.68,
          halfLenX: r * 1.06,
          halfWidY: r * 0.66,
          topTaper: 0.86,
          baseColor: const Color(0xFF1E293B),
          topColor: const Color(0xFF334155),
          rimColor: primary,
        );
        // Rear dorsal launcher pod
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: -r * 0.55,
          zBottom: r * 0.68,
          zTop: r * 1.08,
          halfLenX: r * 0.28,
          halfWidY: r * 0.46,
          baseColor: const Color(0xFF0F172A),
          topColor: accent,
          rimColor: primary,
        );
        // Independent rotating 3D railgun turret (`turretYaw` decoupled from hull `yaw`!)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: r * 0.14,
          zBottom: r * 0.68,
          zTop: r * 1.04,
          halfLenX: r * 0.52,
          halfWidY: r * 0.46,
          topTaper: 0.82,
          baseColor: primary,
          topColor: Colors.white,
          rimColor: accent,
        );
        for (final side in const <double>[-0.22, 0.22]) {
          final b0 =
              Iso3D.project(cx, cy, r * 0.45, side * r, r * 0.86, tc, ts);
          final b1 =
              Iso3D.project(cx, cy, r * 1.58, side * r, r * 0.86, tc, ts);
          Iso3D.drawLineRound(canvas, b0, b1, accent, 2.8);
          Iso3D.fillCircle(canvas, b1, 2.0, primary);
        }

      case FactionId.solarHuman:
      case FactionId.phageVirus:
      case FactionId.neutral:
        // Heavy Double-Tracked 3D Siege Tank (`Colosso Prisma-Titã`, `Devastador Químico`)!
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
        final hullCol = faction == FactionId.solarHuman
            ? const Color(0xFFE2E8F0)
            : const Color(0xFF3F1D38);
        // Sloped 3D armored tank hull
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: r * 0.20,
          zTop: r * 0.66,
          halfLenX: r * 1.05,
          halfWidY: r * 0.68,
          topTaper: 0.86,
          baseColor: hullCol,
          topColor: Iso3D.tint(hullCol, primary, 0.38),
          rimColor: primary,
        );
        // For Phage Virus Tank: twin pressurized chemical toxin cylinders on rear deck!
        if (faction == FactionId.phageVirus) {
          for (final side in const <double>[-0.38, 0.38]) {
            final cylPt =
                Iso3D.project(cx, cy, -r * 0.48, side * r, r * 0.66, c, s);
            Iso3D.drawDome3D(
              canvas,
              cx: cylPt.dx,
              cy: cylPt.dy,
              zBase: 0,
              radius: r * 0.28,
              fullSphere: true,
              domeColor: accent,
              collarColor: primary,
            );
          }
        }
        // Independently rotating 3D turret (`turretYaw`) + Twin Siege Cannons (`outlive2.jpg`!)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: r * 0.05,
          zBottom: r * 0.66,
          zTop: r * 1.02,
          halfLenX: r * 0.56,
          halfWidY: r * 0.48,
          topTaper: 0.82,
          baseColor: primary,
          topColor: Iso3D.tint(primary, Colors.white, 0.35),
          rimColor: accent,
        );
        for (final side in const <double>[-0.22, 0.22]) {
          final b0 =
              Iso3D.project(cx, cy, r * 0.45, side * r, r * 0.84, tc, ts);
          final b1 =
              Iso3D.project(cx, cy, r * 1.55, side * r, r * 0.84, tc, ts);
          Iso3D.drawLineRound(canvas, b0, b1, Colors.white, 2.8);
          Iso3D.fillCircle(canvas, b1, 2.0, accent);
        }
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
        // Twin-Rotor Armored Attack Gunship Helicopter (`outlive-25-4`)!
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          zBottom: alt,
          zTop: alt + r * 0.56,
          halfLenX: r * 1.15,
          halfWidY: r * 0.44,
          topTaper: 0.76,
          baseColor: const Color(0xFF27272A),
          topColor: primary,
          rimColor: accent,
        );
        // Stub rocket wings
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.1,
          zBottom: alt + r * 0.18,
          zTop: alt + r * 0.34,
          halfLenX: r * 0.32,
          halfWidY: r * 1.15,
          baseColor: const Color(0xFF52525B),
          rimColor: accent,
        );
        // High-speed spinning twin 3D rotor blades!
        final rotorCenter =
            Iso3D.project(cx, cy, r * 0.1, 0, alt + r * 0.68, c, s);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: rotorCenter,
            width: r * 2.45,
            height: r * 2.45 * Iso3D.tiltY,
          ),
          const Color(0x47FFFFFF),
          1.4,
        );
        for (var b = 0; b < 2; b++) {
          final ra = visualTime * 2.25 + b * (math.pi * 0.5);
          final dx = math.cos(ra) * r * 1.22;
          final dy = math.sin(ra) * r * 1.22 * Iso3D.tiltY;
          Iso3D.drawLineButt(
            canvas,
            rotorCenter - Offset(dx, dy),
            rotorCenter + Offset(dx, dy),
            const Color(0xD9FFFFFF),
            2.0,
          );
        }

      case FactionId.axiomMachine:
        // `air_axiom` — Bombardeiro Manta Cálculo-Zero: wide dark-titanium stealth manta wing (`ol4.jpg`)!
        final nose = Iso3D.project(cx, cy, r * 1.05, 0, alt + r * 0.18, c, s);
        final lw =
            Iso3D.project(cx, cy, -r * 0.35, -r * 1.65, alt + r * 0.10, c, s);
        final lNotch =
            Iso3D.project(cx, cy, -r * 0.88, -r * 0.65, alt + r * 0.14, c, s);
        final centerNotch =
            Iso3D.project(cx, cy, -r * 0.52, 0, alt + r * 0.22, c, s);
        final rNotch =
            Iso3D.project(cx, cy, -r * 0.88, r * 0.65, alt + r * 0.14, c, s);
        final rw =
            Iso3D.project(cx, cy, -r * 0.35, r * 1.65, alt + r * 0.10, c, s);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(rw.dx, rw.dy)
          ..lineTo(rNotch.dx, rNotch.dy)
          ..lineTo(centerNotch.dx, centerNotch.dy)
          ..lineTo(lNotch.dx, lNotch.dy)
          ..lineTo(lw.dx, lw.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF1E293B));
        Iso3D.strokePath(canvas, Iso3D.scratchPath, primary, 1.5);
        final corePt = Iso3D.project(cx, cy, 0, 0, alt + r * 0.24, c, s);
        Iso3D.drawDome3D(
          canvas,
          cx: corePt.dx,
          cy: corePt.dy,
          zBase: 0,
          radius: r * 0.38,
          fullSphere: true,
          domeColor: primary,
          collarColor: accent,
        );

      case FactionId.astralAlien:
        // `air_alien` — Cruzador de Dobra Áuriga-IX: crescent-arc star cruiser + forward antimatter lance!
        final bow = Iso3D.project(cx, cy, r * 1.55, 0, alt + r * 0.24, c, s);
        final lTip =
            Iso3D.project(cx, cy, r * 0.35, -r * 1.48, alt + r * 0.16, c, s);
        final rTip =
            Iso3D.project(cx, cy, r * 0.35, r * 1.48, alt + r * 0.16, c, s);
        final stern =
            Iso3D.project(cx, cy, -r * 0.78, 0, alt + r * 0.28, c, s);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(lTip.dx, lTip.dy)
          ..quadraticBezierTo(bow.dx, bow.dy, rTip.dx, rTip.dy)
          ..quadraticBezierTo(stern.dx, stern.dy, lTip.dx, lTip.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF312E81));
        Iso3D.strokePath(canvas, Iso3D.scratchPath, accent, 1.6);
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.56,
          radiusTop: r * 0.32,
          zBottom: alt + r * 0.18,
          zTop: alt + r * 0.62,
          yaw: yaw,
          wallColor: primary,
          roofColor: Colors.white,
          rimColor: accent,
        );
        Iso3D.drawLineButt(canvas, stern, bow, accent, 2.0);

      case FactionId.solarHuman:
        // `air_solar` — Interceptador Delta Hélios-V: platinum-gold supersonic delta fighter!
        final nose = Iso3D.project(cx, cy, r * 1.52, 0, alt + r * 0.20, c, s);
        final leftWing =
            Iso3D.project(cx, cy, -r * 0.72, -r * 1.38, alt + r * 0.12, c, s);
        final rightWing =
            Iso3D.project(cx, cy, -r * 0.72, r * 1.38, alt + r * 0.12, c, s);
        final tail =
            Iso3D.project(cx, cy, -r * 0.45, 0, alt + r * 0.35, c, s);

        Iso3D.scratchPath
          ..reset()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(rightWing.dx, rightWing.dy)
          ..lineTo(tail.dx, tail.dy)
          ..lineTo(leftWing.dx, leftWing.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFFF1F5F9));
        Iso3D.strokePath(canvas, Iso3D.scratchPath, accent, 1.5);

        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
          bx: r * 0.15,
          zBottom: alt + r * 0.16,
          zTop: alt + r * 0.52,
          halfLenX: r * 0.68,
          halfWidY: r * 0.26,
          topTaper: 0.68,
          baseColor: primary,
          topColor: Colors.white,
          rimColor: accent,
        );
        for (final side in const <double>[-0.28, 0.28]) {
          final jet =
              Iso3D.project(cx, cy, -r * 0.78, side * r, alt + r * 0.2, c, s);
          Iso3D.fillCircle(canvas, jet, 2.8, accent);
        }

      case FactionId.gaiaMonster:
        // `air_gaia` — Wyvern Bio-Elétrico Trovão-Verde: winged draconic wyvern + tail + bio-lightning!
        final flap = math.sin(visualTime * 3.0) * r * 0.50;
        final wingCol = Iso3D.withAlpha(accent, 0.84);
        for (final side in const <double>[-1.0, 1.0]) {
          final w0 =
              Iso3D.project(cx, cy, r * 0.25, side * r * 0.22, alt + 3, c, s);
          final w1 = Iso3D.project(
            cx,
            cy,
            -r * 0.15,
            side * r * 1.62,
            alt + 6 + flap,
            c,
            s,
          );
          final w2 =
              Iso3D.project(cx, cy, -r * 0.95, side * r * 0.45, alt + 2, c, s);
          Iso3D.scratchPath
            ..reset()
            ..moveTo(w0.dx, w0.dy)
            ..lineTo(w1.dx, w1.dy)
            ..lineTo(w2.dx, w2.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, wingCol);
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.82,
          radiusTop: r * 0.48,
          zBottom: alt,
          zTop: alt + r * 0.56,
          yaw: yaw,
          stretchX: 1.38,
          wallColor: primary,
          roofColor: accent,
          rimColor: Colors.white,
        );
        final tailBase = Iso3D.project(cx, cy, -r * 0.95, 0, alt + 2, c, s);
        final tailWhip = Iso3D.project(
          cx,
          cy,
          -r * 1.75,
          math.sin(visualTime * 2.0) * r * 0.35,
          alt + 1,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, tailBase, tailWhip, primary, 2.6);
        Iso3D.fillCircle(canvas, tailWhip, 2.3, const Color(0xFFFEF08A));

      case FactionId.phageVirus:
      case FactionId.neutral:
        // `air_virus` — Dispersor Aéreo Nuvem-Negra: icosahedral capsid carrier dispersing nanoviral mist!
        for (var p = 1; p <= 3; p++) {
          final mistPt = Iso3D.project(
            cx,
            cy,
            -r * (0.55 + p * 0.42),
            math.sin(visualTime * 2.0 + p) * r * 0.25,
            alt - p * 1.8,
            c,
            s,
          );
          Iso3D.fillCircle(
            canvas,
            mistPt,
            r * (0.48 - p * 0.08),
            Iso3D.withAlpha(
              p.isOdd ? const Color(0xFF4ADE80) : primary,
              0.36 - p * 0.07,
            ),
          );
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.52,
          zBottom: alt,
          zTop: alt + r * 0.64,
          yaw: yaw,
          stretchX: 1.22,
          wallColor: primary,
          roofColor: Iso3D.tint(primary, Colors.white, 0.32),
          rimColor: accent,
        );
        for (final side in const <double>[-0.85, 0.85]) {
          final pod =
              Iso3D.project(cx, cy, -r * 0.1, side * r, alt + r * 0.25, c, s);
          Iso3D.fillCircle(canvas, pod, r * 0.24, accent);
        }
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
