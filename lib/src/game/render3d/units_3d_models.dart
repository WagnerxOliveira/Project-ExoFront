import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Procedural Isometric/Dimetric 3D Modeler for all Sovereign Heroes, Constructors,
/// Unique Mounts, Monsters/Viruses, Heavy Siege Tanks/Mechs, Air Supremacy Ships,
/// and Ultimate Weapons in TERRAVEIN: SOVEREIGNS OF 3021.
class Units3DModels {
  static void renderUnitOrWeapon3D(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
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
  }) {
    final walkPhase = isMoving ? visualTime * 11.0 + seedSlot : seedSlot * 0.7;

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
        shieldRatio: shieldRatio,
      );
    } else {
      _renderHeavyTankOrMech3D(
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
        shieldRatio: shieldRatio,
      );
    }

    Iso3D.drawBattleDamage3D(
      canvas,
      cx: cx,
      cy: cy,
      zRoof: spec.isFlying ? 20.0 : radius * 0.85,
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
        canvas.drawCircle(pt, 3.0, Paint()..color = const Color(0xFF09090B));
        canvas.drawCircle(pt, 1.3, Paint()..color = hubColor);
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
  }) {
    final flies = mounted &&
        (faction == FactionId.solarHuman ||
            faction == FactionId.axiomMachine ||
            faction == FactionId.astralAlien ||
            faction == FactionId.phageVirus);
    final baseAlt = flies
        ? 13.0 + math.sin(visualTime * 3.8) * 2.2
        : (mounted ? 5.5 : 0.0);

    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.1,
      depth: r * 1.9,
      altitudeZ: baseAlt,
    );

    if (abilityReady) {
      final auraY = cy - baseAlt * Iso3D.zScale;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, auraY),
          width: r * 2.45,
          height: r * 2.45 * Iso3D.tiltY,
        ),
        Paint()
          ..color = accent.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9,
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
        final flap = math.sin(visualTime * 9.0) * r * 0.35;
        for (final side in const <double>[-1.0, 1.0]) {
          final root = Iso3D.project(cx, cy, 0, side * r * 0.3, baseAlt + 2, c, s);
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
          final wing = Path()
            ..moveTo(root.dx, root.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(trail.dx, trail.dy)
            ..close();
          canvas.drawPath(wing, Paint()..color = accent.withValues(alpha: 0.82));
        }
      }
    } else {
      // Articulated 3D Hero legs
      for (final side in const <double>[-1.0, 1.0]) {
        final stride = math.sin(walkPhase + (side < 0 ? 0 : math.pi)) * r * 0.28;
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
          femurColor: Iso3D.shade(primary, 0.72),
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
      final grip = Iso3D.project(cx, cy, r * 0.25, r * 0.68, torsoZ0 + r * 0.45, c, s);
      final tip = Iso3D.project(cx, cy, r * 2.15, r * 0.55, torsoZ0 + r * 0.72, c, s);
      canvas.drawLine(
        grip,
        tip,
        Paint()
          ..color = accent
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        grip,
        tip,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(tip, 4.4, Paint()..color = primary);
      canvas.drawCircle(tip, 2.2, Paint()..color = Colors.white);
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
        final hover = 4.0 + math.sin(visualTime * 5.0) * 1.5;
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
          final p1 = Iso3D.project(cx, cy, r * 1.22, side * r * 0.5, hover + 2, c, s);
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = accent
              ..strokeWidth = 2.0,
          );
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

  /// 6 Unique 3D Mounts (`mnt_*`).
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
  }) {
    final alt = isFlying ? 14.0 + math.sin(visualTime * 4.2) * 2.0 : 0.0;
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.1,
      depth: r * 1.6,
      altitudeZ: alt,
    );
    final c = math.cos(yaw);
    final s = math.sin(yaw);

    if (isFlying) {
      final flap = math.sin(visualTime * 10.0) * r * 0.42;
      for (final side in const <double>[-1.0, 1.0]) {
        final p0 = Iso3D.project(cx, cy, r * 0.25, side * r * 0.2, alt + 3, c, s);
        final p1 = Iso3D.project(cx, cy, -r * 0.35, side * r * 1.55, alt + 6 + flap, c, s);
        final p2 = Iso3D.project(cx, cy, -r * 0.95, side * r * 0.4, alt + 2, c, s);
        final wPath = Path()
          ..moveTo(p0.dx, p0.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..close();
        canvas.drawPath(wPath, Paint()..color = accent.withValues(alpha: 0.86));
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
    } else {
      // Quadruped Fenrir-V8 Cyber-Wolf / Thunder-Scale Behemoth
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
    final alt = levitates ? 8.0 + math.sin(visualTime * 4.5) * 1.8 : 0.0;

    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.0,
      depth: r * 1.8,
      altitudeZ: alt,
    );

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
            femurColor: const Color(0xFFE2E8F0), // Chrome femur
            tibiaColor: const Color(0xFFEF4444), // Classic Chaos crimson-tipped tibia!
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

    if (levitates) {
      // Seraph of Living Plasma (`solar`) / Multi-Segment Void Leviathan (`alien`)
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: alt + r * 0.65,
        radius: r * 0.68,
        halfHeight: r * 0.78,
        spinAngle: yaw,
        primary: primary,
        accent: accent,
      );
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
  }

  /// 6 Heavy 3D Siege Tanks, Bipedal Missile Mechs & Gravitational Tripods (`mac_*`).
  static void _renderHeavyTankOrMech3D(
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
    required double shieldRatio,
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

    switch (faction) {
      case FactionId.chromeCyborg:
        // Tall Bipedal Assault Mech with twin shoulder missile pods (`gameon_nota-outlive25`)!
        for (final side in const <double>[-1.0, 1.0]) {
          final stride = math.sin(walkPhase + (side < 0 ? 0 : math.pi)) * r * 0.30;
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
        // Armored mech chest
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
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
            yaw: yaw,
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
          final p0 = Iso3D.project(cx, cy, r * 0.4, side * r, r * 0.85, c, s);
          final p1 = Iso3D.project(cx, cy, r * 1.38, side * r, r * 0.80, c, s);
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = const Color(0xFFFACC15)
              ..strokeWidth = 2.6,
          );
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
        canvas.drawCircle(
          Offset(cx, cy - r * 0.95 * Iso3D.zScale),
          r * 0.32,
          Paint()..color = accent,
        );

      case FactionId.solarHuman:
      case FactionId.axiomMachine:
      case FactionId.phageVirus:
      case FactionId.neutral:
        // Heavy Double-Tracked 3D Siege Tank (`Colosso Prisma-Titã`, `Hexa-Goliath`, `Devastador Químico`)!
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
        final hullCol = switch (faction) {
          FactionId.solarHuman => const Color(0xFFE2E8F0),
          FactionId.axiomMachine => const Color(0xFF1E293B),
          _ => const Color(0xFF3F1D38),
        };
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
            final cylPt = Iso3D.project(cx, cy, -r * 0.48, side * r, r * 0.66, c, s);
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
        // Elevated 3D turret + Twin Siege Cannons (`outlive2.jpg`!)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: yaw,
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
          final b0 = Iso3D.project(cx, cy, r * 0.45, side * r, r * 0.84, c, s);
          final b1 = Iso3D.project(cx, cy, r * 1.55, side * r, r * 0.84, c, s);
          canvas.drawLine(
            b0,
            b1,
            Paint()
              ..color = Colors.white
              ..strokeWidth = 2.8
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawCircle(b1, 2.0, Paint()..color = accent);
        }
    }

    if (shieldRatio > 0.25 && faction == FactionId.solarHuman) {
      Iso3D.drawEnergyShieldSphere3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: r * 0.6,
        radius: r * 1.42,
        shieldColor: primary,
        intensity: 0.48,
      );
    }
  }

  /// 6 Air Supremacy 3D Ships, Delta Fighters & Twin-Rotor Gunships (`ol4.jpg`, `outlive-25-4`, `outlive-02.webp`).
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
    required double shieldRatio,
  }) {
    final alt = 18.0 + math.sin(visualTime * 4.0 + cx * 0.05) * 2.4;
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
        final rotorCenter = Iso3D.project(cx, cy, r * 0.1, 0, alt + r * 0.68, c, s);
        canvas.drawOval(
          Rect.fromCenter(
            center: rotorCenter,
            width: r * 2.45,
            height: r * 2.45 * Iso3D.tiltY,
          ),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        for (var b = 0; b < 2; b++) {
          final ra = visualTime * 22.0 + b * (math.pi * 0.5);
          final dx = math.cos(ra) * r * 1.22;
          final dy = math.sin(ra) * r * 1.22 * Iso3D.tiltY;
          canvas.drawLine(
            rotorCenter - Offset(dx, dy),
            rotorCenter + Offset(dx, dy),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.85)
              ..strokeWidth = 2.0,
          );
        }

      case FactionId.solarHuman:
      case FactionId.axiomMachine:
      case FactionId.astralAlien:
        // Swept Delta-Wing Fighter (`solar`), Stealth Manta Bomber (`axiom`), Star Cruiser (`alien`)
        final nose = Iso3D.project(cx, cy, r * 1.48, 0, alt + r * 0.20, c, s);
        final leftWing = Iso3D.project(cx, cy, -r * 0.72, -r * 1.38, alt + r * 0.12, c, s);
        final rightWing = Iso3D.project(cx, cy, -r * 0.72, r * 1.38, alt + r * 0.12, c, s);
        final tail = Iso3D.project(cx, cy, -r * 0.45, 0, alt + r * 0.35, c, s);

        final delta = Path()
          ..moveTo(nose.dx, nose.dy)
          ..lineTo(rightWing.dx, rightWing.dy)
          ..lineTo(tail.dx, tail.dy)
          ..lineTo(leftWing.dx, leftWing.dy)
          ..close();
        canvas.drawPath(
          delta,
          Paint()
            ..color = faction == FactionId.axiomMachine
                ? const Color(0xFF1E293B)
                : Iso3D.tint(primary, Colors.white, 0.28),
        );
        canvas.drawPath(
          delta,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        // Elevated 3D cockpit fuselage spine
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
        // Twin glowing afterburners
        for (final side in const <double>[-0.28, 0.28]) {
          final jet = Iso3D.project(cx, cy, -r * 0.78, side * r, alt + r * 0.2, c, s);
          canvas.drawCircle(jet, 2.8, Paint()..color = accent);
        }
        if (faction == FactionId.astralAlien && shieldRatio > 0.1) {
          Iso3D.drawEnergyShieldSphere3D(
            canvas,
            cx: cx,
            cy: cy,
            zCenter: alt + r * 0.25,
            radius: r * 1.45,
            shieldColor: primary,
            intensity: 0.55,
          );
        }

      case FactionId.gaiaMonster:
      case FactionId.phageVirus:
      case FactionId.neutral:
        // Bio-Electric Wyvern (`gaia`) / Nanoviral Capsid Swarm Carrier (`virus`)
        final flap = math.sin(visualTime * 11.0) * r * 0.48;
        for (final side in const <double>[-1.0, 1.0]) {
          final w0 = Iso3D.project(cx, cy, r * 0.2, side * r * 0.25, alt + 3, c, s);
          final w1 = Iso3D.project(cx, cy, -r * 0.2, side * r * 1.52, alt + 6 + flap, c, s);
          final w2 = Iso3D.project(cx, cy, -r * 1.0, side * r * 0.45, alt + 2, c, s);
          final wing = Path()
            ..moveTo(w0.dx, w0.dy)
            ..lineTo(w1.dx, w1.dy)
            ..lineTo(w2.dx, w2.dy)
            ..close();
          canvas.drawPath(wing, Paint()..color = accent.withValues(alpha: 0.80));
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.82,
          radiusTop: r * 0.48,
          zBottom: alt,
          zTop: alt + r * 0.58,
          yaw: yaw,
          stretchX: 1.35,
          wallColor: primary,
          roofColor: Iso3D.tint(primary, Colors.white, 0.3),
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
    final hover = 6.0 + math.sin(visualTime * 3.5) * 2.0;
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
      spinAngle: yaw + visualTime * 1.6,
      primary: primary,
      accent: accent,
    );
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final p0 = Iso3D.project(cx, cy, -r * 1.1, 0, hover + r * 0.5, c, s);
    final p1 = Iso3D.project(cx, cy, r * 1.3, 0, hover + r * 0.65, c, s);
    canvas.drawLine(
      p0,
      p1,
      Paint()
        ..color = accent
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(p1, 4.5, Paint()..color = Colors.white);
  }
}
