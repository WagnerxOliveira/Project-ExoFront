import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Visual styling archetype for faction-authentic 3D cylindrical wheels & bio-rollers (`v5.8.0+36`).
enum WheelVisualStyle {
  /// Aurélio Vance (`bld_solar`, `veh_solar`): graphite industrial tire, recessed gold-platinum rim, 3-spoke solar lugs.
  solarIndustrial,

  /// Valéria Kross (`bld_cyborg`, `veh_cyborg`): deep-lug titanium military tire, gunmetal riveted dish, 4-bolt amber/chrome hub.
  cyborgMilitary,

  /// Zha'Kael (`veh_alien`): chrome-violet gyroscopic antimatter ring-wheel cylinder with glowing cyan plasma spokes.
  alienGyro,

  /// Krag'Mora (`veh_gaia`): serrated chitin-bark bio-wheel drum with fossil-ivory ridges and emerald/amber living core.
  gaiaChitin,

  /// Nyx-Phage (`veh_virus`): ribbed capsid biomechanical drum roller with neon-magenta ridges and turquoise core hub.
  virusCapsid,
}

/// Exact 3D Isometric Cylindrical Wheel & Armored Caterpillar Track Projection System (`v5.8.0+36`).
///
/// Implements the canonical 3-Pass Painter's Algorithm depth-sorting specification:
/// - **Pass 1 (`farSide: true`)**: Far-side wheels/tracks (`w_y < 0` relative to viewer) rendered
///   BEFORE the lower chassis hull & recessed wheel wells so the body naturally occludes them.
/// - **Pass 2 (Caller — `Units3DModels`)**: Lower hull, recessed wheel-well arches/fenders, and upper superstructure.
/// - **Pass 3 (`farSide: false`)**: Near-side wheels/tracks (`w_y >= 0`) tucked flush inside the wheel wells.
///
/// Mathematical Invariants (`O(1)` Zero-GC):
/// - Projects each wheel as a true **extruded 3D cylinder** using local screen-space basis vectors:
///   - Rolling tangent: `F = (cos θ · R, sin θ · tiltY · R)`
///   - Vertical radius: `U = (0, -R · zScale)`
///   - Axial tread width: `A = sideSign · (-sin θ · W, cos θ · tiltY · W)`
/// - Computes the exact analytical tangent angle `α⊥ = atan2(U · N_A, F · N_A)` so front (`90°`) and
///   rear (`270°`) views render solid, thick vertical rubber cylinders embedded in the fenders —
///   NEVER collapsing and NEVER drawing 2D flat circles facing the camera.
/// - Advances wheel spokes & rubber tread ribs strictly in the physical forward rolling direction
///   (`α = -wheelPhase + offset`) across all `360°` without heap allocations.
class VehicleWheelSystem3D {
  VehicleWheelSystem3D._();

  static const Color _tireRubberDeep = Color(0xFF0C1018);
  static const Color _tireRubberDark = Color(0xFF151C26);
  static const Color _tireRubberLit = Color(0xFF283344);
  static const Color _tireTreadGroove = Color(0xFF0A0E14);
  static const Color _tireTreadCrown = Color(0xFF3E4C61);
  static const Color _trackSteelDark = Color(0xFF141A24);
  static const Color _trackSteelMid = Color(0xFF273140);
  static const Color _trackSteelRim = Color(0xFF475569);

  /// Standard longitudinal axle fractions (`O(1)` static const tables, Zero-GC).
  static const List<double> _axles2 = <double>[-0.52, 0.52];
  static const List<double> _axles3 = <double>[-0.64, 0.0, 0.64];
  static const List<double> _axles4 = <double>[-0.72, -0.24, 0.24, 0.72];

  /// Renders either the `farSide` (`Pass 1`, before hull) or `nearSide` (`Pass 3`, after hull)
  /// 3D extruded cylindrical wheels along exact chassis axle coordinates (`O(1)` Zero-GC).
  static void renderWheeledAxleSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double wheelPhase,
    required bool farSide,
    required double axleHalfLength,
    required double axleHalfWidth,
    required double wheelRadius,
    required double tireWidth,
    required double wheelCenterZ,
    required int axleCount,
    required WheelVisualStyle style,
    required Color primary,
    required Color accent,
    double steeringAngle = 0.0,
    List<double>? customAxleXs,
    List<double>? customAxleZs,
  }) {
    if (wheelRadius <= 1.2 || axleCount <= 0) return;

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final isFrontOrRear = c.abs() < 0.18;
    // At pure Front (90° South) & Rear (270° North), both left/right wheel banks share identical depth
    // behind the hood/cab — render BOTH sides symmetrically in Pass 1 (`farSide == true`) and skip Pass 3
    // so tires NEVER overlap the windshield or hood!
    if (isFrontOrRear && !farSide) return;

    final nearSign = c >= 0.0 ? 1.0 : -1.0;
    final fracs = axleCount >= 4
        ? _axles4
        : (axleCount == 2 ? _axles2 : _axles3);
    final count = customAxleXs != null ? customAxleXs.length : fracs.length;

    void drawBank(double sideSign, bool farStyling, double halfWidthEff) {
      // Painter back-to-front longitudinal ordering along vehicle axis (`s >= 0` -> rear to front)
      for (var step = 0; step < count; step++) {
        final idx = s >= 0.0 ? step : (count - 1 - step);
        final isFront = idx == count - 1;
        final lx = customAxleXs != null
            ? customAxleXs[idx]
            : fracs[idx] * axleHalfLength;
        final lz = customAxleZs != null ? customAxleZs[idx] : wheelCenterZ;
        final ly = sideSign * halfWidthEff;

        final effYaw =
            (isFront && steeringAngle != 0.0) ? (yaw + steeringAngle) : yaw;
        final wc = effYaw == yaw ? c : math.cos(effYaw);
        final ws = effYaw == yaw ? s : math.sin(effYaw);

        drawWheelCylinder3D(
          canvas,
          cx: cx,
          cy: cy,
          localX: lx,
          localY: ly,
          zCenter: lz,
          chassisCos: c,
          chassisSin: s,
          wheelCos: wc,
          wheelSin: ws,
          sideSign: sideSign,
          wheelRadius: wheelRadius,
          tireWidth: tireWidth,
          wheelPhase: wheelPhase + idx * 0.22,
          style: style,
          primary: primary,
          accent: accent,
          isFar: farStyling,
        );
      }
    }

    if (isFrontOrRear) {
      // Symmetrical left & right flanks peeking cleanly from beneath the wheel wells (`Pass 1`)
      final frontRearBitola = axleHalfWidth + tireWidth * 0.22;
      drawBank(-1.0, false, frontRearBitola);
      drawBank(1.0, false, frontRearBitola);
      return;
    }

    final sideSign = farSide ? -nearSign : nearSign;
    drawBank(sideSign, farSide, axleHalfWidth);
  }

  /// Renders a single physically-grounded, perspective-extruded 3D cylindrical wheel
  /// at vehicle-local `(localX, localY, zCenter)` (`O(1)` Zero-GC).
  static void drawWheelCylinder3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double localX,
    required double localY,
    required double zCenter,
    required double chassisCos,
    required double chassisSin,
    required double wheelCos,
    required double wheelSin,
    required double sideSign,
    required double wheelRadius,
    required double tireWidth,
    required double wheelPhase,
    required WheelVisualStyle style,
    required Color primary,
    required Color accent,
    required bool isFar,
  }) {
    final center = Iso3D.project(
      cx,
      cy,
      localX,
      localY,
      zCenter,
      chassisCos,
      chassisSin,
    );

    // 1. Ground contact ambient occlusion shadow directly beneath tire footprint (`z = 0`)
    final groundPt = Iso3D.project(
      cx,
      cy,
      localX,
      localY,
      0.0,
      chassisCos,
      chassisSin,
    );
    final shW = (wheelRadius * 1.45 * wheelCos.abs() + tireWidth * 1.15 * wheelSin.abs())
        .clamp(tireWidth * 0.95, wheelRadius * 2.1);
    final shH = (wheelRadius * 0.72 * wheelSin.abs() + tireWidth * 0.65 * wheelCos.abs())
        .clamp(wheelRadius * 0.42, wheelRadius * 1.05);
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: groundPt, width: shW, height: shH),
      isFar ? const Color(0x36020617) : const Color(0x5A020617),
    );

    // 2. Wheel 3D orthogonal basis projected to 2D screen space:
    //    F = rolling forward tangent, U = vertical radius up, A = outward axle extrusion vector.
    final fwdX = wheelCos * wheelRadius;
    final fwdY = wheelSin * Iso3D.tiltY * wheelRadius;
    final upY = -wheelRadius * Iso3D.zScale;

    final outDx = -wheelSin * sideSign * tireWidth;
    final outDy = wheelCos * Iso3D.tiltY * sideSign * tireWidth;

    final innerPt = Offset(center.dx - outDx * 0.5, center.dy - outDy * 0.5);
    final outerPt = Offset(center.dx + outDx * 0.5, center.dy + outDy * 0.5);

    // Which circular end-cap faces the camera?
    // `outDy = (sideSign * wheelCos) * tiltY * tireWidth`. Positive screen Y = closer to viewer!
    final outerFacesCamera = outDy >= 0.0;
    final frontCap = outerFacesCamera ? outerPt : innerPt;
    final backCap = outerFacesCamera ? innerPt : outerPt;

    // 3. Exact Analytical Convex Silhouette of the 3D Extruded Cylinder Barrel
    final dxCap = frontCap.dx - backCap.dx;
    final dyCap = frontCap.dy - backCap.dy;
    final nx = -dyCap;
    final ny = dxCap;

    final dotF = fwdX * nx + fwdY * ny;
    final dotU = upY * ny;
    final alpha0 = math.atan2(dotU, dotF);

    // Choose the half of `backCap` curving AWAY from `frontCap` to form the true outer cylinder hull
    final midTestA = alpha0 + math.pi * 0.5;
    final midX = fwdX * math.cos(midTestA);
    final midY = fwdY * math.cos(midTestA) + upY * math.sin(midTestA);
    final arcSign = (midX * dxCap + midY * dyCap) > 0.0 ? -1.0 : 1.0;

    final Color barrelBase;
    final Color barrelHighlight;
    final Color treadRibColor;
    switch (style) {
      case WheelVisualStyle.solarIndustrial:
        barrelBase = isFar ? _tireRubberDeep : _tireRubberDark;
        barrelHighlight = isFar ? _tireRubberDark : _tireRubberLit;
        treadRibColor = isFar ? _tireTreadGroove : _tireTreadCrown;
      case WheelVisualStyle.cyborgMilitary:
        barrelBase = isFar ? const Color(0xFF0B0E14) : const Color(0xFF141820);
        barrelHighlight = isFar ? const Color(0xFF1A202B) : const Color(0xFF2A313E);
        treadRibColor = isFar ? const Color(0xFF0A0D12) : const Color(0xFF475569);
      case WheelVisualStyle.alienGyro:
        barrelBase = isFar ? const Color(0xFF1E1136) : const Color(0xFF2D1952);
        barrelHighlight = isFar ? const Color(0xFF3A2368) : const Color(0xFF6B42B0);
        treadRibColor = Iso3D.withAlpha(accent, isFar ? 0.45 : 0.82);
      case WheelVisualStyle.gaiaChitin:
        barrelBase = isFar ? const Color(0xFF182419) : const Color(0xFF243826);
        barrelHighlight = isFar ? const Color(0xFF2C422E) : const Color(0xFF456643);
        treadRibColor = isFar ? const Color(0xFF3E4E38) : const Color(0xFFB4A378);
      case WheelVisualStyle.virusCapsid:
        barrelBase = isFar ? const Color(0xFF13131E) : const Color(0xFF1F1C2E);
        barrelHighlight = isFar ? const Color(0xFF2B223C) : const Color(0xFF412D58);
        treadRibColor = Iso3D.withAlpha(primary, isFar ? 0.42 : 0.76);
    }

    // Build exact convex silhouette path: front(a0) -> back(a0..a0+arcSign*pi) -> front(a0+arcSign*pi..a0)
    const arcSegs = 8;
    final pA0x = fwdX * math.cos(alpha0);
    final pA0y = fwdY * math.cos(alpha0) + upY * math.sin(alpha0);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(frontCap.dx + pA0x, frontCap.dy + pA0y);
    for (var k = 0; k <= arcSegs; k++) {
      final a = alpha0 + arcSign * (k / arcSegs) * math.pi;
      final ca = math.cos(a);
      final sa = math.sin(a);
      Iso3D.scratchPath.lineTo(
        backCap.dx + fwdX * ca,
        backCap.dy + fwdY * ca + upY * sa,
      );
    }
    for (var k = arcSegs; k >= 0; k--) {
      final a = alpha0 - arcSign * (k / arcSegs) * math.pi;
      final ca = math.cos(a);
      final sa = math.sin(a);
      Iso3D.scratchPath.lineTo(
        frontCap.dx + fwdX * ca,
        frontCap.dy + fwdY * ca + upY * sa,
      );
    }
    Iso3D.scratchPath.close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, barrelBase);
    Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0x55000000), 0.70);

    // Subtle upper-crown Lambertian highlight band across the sunlit upper half of the tire barrel
    const topSteps = 4;
    final upperQ1 = alpha0 + arcSign * math.pi * 0.25;
    final upperQ2 = alpha0 + arcSign * math.pi * 0.75;
    final bool firstIsUpper = math.sin(upperQ1) >= math.sin(upperQ2);
    final crownStart = firstIsUpper
        ? (alpha0 + arcSign * math.pi * 0.08)
        : (alpha0 + arcSign * math.pi * 0.45);
    final crownEnd = firstIsUpper
        ? (alpha0 + arcSign * math.pi * 0.55)
        : (alpha0 + arcSign * math.pi * 0.92);
    Iso3D.scratchPath.reset();
    for (var k = 0; k <= topSteps; k++) {
      final a = crownStart + (crownEnd - crownStart) * (k / topSteps);
      final ca = math.cos(a);
      final sa = math.sin(a);
      final px = backCap.dx + fwdX * ca;
      final py = backCap.dy + fwdY * ca + upY * sa;
      if (k == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    for (var k = topSteps; k >= 0; k--) {
      final a = crownStart + (crownEnd - crownStart) * (k / topSteps);
      final ca = math.cos(a);
      final sa = math.sin(a);
      Iso3D.scratchPath.lineTo(
        frontCap.dx + fwdX * ca,
        frontCap.dy + fwdY * ca + upY * sa,
      );
    }
    Iso3D.scratchPath.close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(barrelHighlight, 0.70));

    // 4. Physically-Rolling Tread Ribs across the visible barrel surface (`α = -wheelPhase + offset`)
    // Only draw ribs on the camera-facing half of the rubber cylinder (exact front/back/diagonal motion!).
    final treadVisibility = (1.0 - wheelCos.abs() * 0.45).clamp(0.35, 1.0);
    if (treadVisibility > 0.30) {
      const ribCount = 8;
      const ribStep = (2.0 * math.pi) / ribCount;
      final ribWidthPx = (wheelRadius * 0.14).clamp(0.75, 1.45);
      for (var t = 0; t < ribCount; t++) {
        final ang = -wheelPhase + t * ribStep;
        final ca = math.cos(ang);
        final sa = math.sin(ang);
        // Check if this rib lies on the visible outer hemisphere of the cylinder barrel:
        // At 90° South (`wheelSin > 0`), visible hemisphere is `+F` (`ca > 0`) & `+U` (`sa > 0`).
        // General camera-facing test in 3D: dot(radial_3D, viewDir_3D) where viewDir = (0, +1, +z) ->
        // radial_y = wheelSin * ca, radial_z = sa => visibility = wheelSin * ca * 0.85 + sa * 0.55!
        final visDot = wheelSin * ca * 0.85 + sa * 0.55;
        if (visDot < -0.05) continue;

        final rx = fwdX * ca * 0.96;
        final ry = fwdY * ca * 0.96 + upY * sa * 0.96;
        final p0 = Offset(backCap.dx + rx, backCap.dy + ry);
        final p1 = Offset(frontCap.dx + rx, frontCap.dy + ry);
        final alphaRib = ((0.35 + visDot * 0.65) * treadVisibility).clamp(0.18, 0.88);
        Iso3D.drawLineRound(
          canvas,
          p0,
          p1,
          Iso3D.withAlpha(treadRibColor, alphaRib),
          ribWidthPx,
        );
      }
    }

    // 5. Foreshortened Elliptical End-Cap Rim Face (`faceVisibility = |cos θ|`)
    // At 90° South & 270° North (`|cos θ| < 0.14`), the circular rim is edge-on so we skip it completely!
    final faceVisibility = wheelCos.abs();
    if (faceVisibility < 0.14) return;

    // On `farSide`, the camera-facing cap is the dark inner differential face — never draw bright outer spokes!
    if (!outerFacesCamera || isFar) {
      _fillProjectedEllipse(
        canvas,
        center: frontCap,
        fwdX: fwdX * 0.94,
        fwdY: fwdY * 0.94,
        upY: upY * 0.94,
        fillColor: _tireRubberDeep,
      );
      return;
    }

    _drawSculptedEllipticalRimFace(
      canvas,
      center: frontCap,
      fwdX: fwdX,
      fwdY: fwdY,
      upY: upY,
      wheelPhase: wheelPhase,
      faceVisibility: faceVisibility,
      style: style,
      primary: primary,
      accent: accent,
    );
  }

  static void _drawSculptedEllipticalRimFace(
    Canvas canvas, {
    required Offset center,
    required double fwdX,
    required double fwdY,
    required double upY,
    required double wheelPhase,
    required double faceVisibility,
    required WheelVisualStyle style,
    required Color primary,
    required Color accent,
  }) {
    // 1. Outer tire sidewall ring
    _fillProjectedEllipse(
      canvas,
      center: center,
      fwdX: fwdX,
      fwdY: fwdY,
      upY: upY,
      fillColor: style == WheelVisualStyle.alienGyro
          ? const Color(0xFF28194A)
          : (style == WheelVisualStyle.gaiaChitin
              ? const Color(0xFF253827)
              : (style == WheelVisualStyle.virusCapsid
                  ? const Color(0xFF211C31)
                  : _tireRubberDark)),
      strokeColor: const Color(0xAA0A0E15),
      strokeWidth: 0.9,
    );

    // 2. Recessed metallic/faction rim dish (`64%` of tire radius)
    final Color dishFill;
    final Color rimRingCol;
    final Color spokeCol;
    final Color hubCol;
    final int spokeCount;
    switch (style) {
      case WheelVisualStyle.solarIndustrial:
        dishFill = const Color(0xFF141E2E);
        rimRingCol = const Color(0xFFFACC15); // Solar gold rim
        spokeCol = const Color(0xFFE2E8F0); // Platinum 3-spoke
        hubCol = accent;
        spokeCount = 3;
      case WheelVisualStyle.cyborgMilitary:
        dishFill = const Color(0xFF161A22);
        rimRingCol = const Color(0xFF94A3B8); // Titanium forged rim
        spokeCol = const Color(0xFFFB923C); // Amber heavy lugs
        hubCol = const Color(0xFFE2E8F0);
        spokeCount = 4;
      case WheelVisualStyle.alienGyro:
        dishFill = const Color(0xFF120A24);
        rimRingCol = accent;
        spokeCol = primary;
        hubCol = Colors.white;
        spokeCount = 3;
      case WheelVisualStyle.gaiaChitin:
        dishFill = const Color(0xFF1A291C);
        rimRingCol = const Color(0xFFD6C79C); // Fossil ivory rim
        spokeCol = primary;
        hubCol = accent;
        spokeCount = 4;
      case WheelVisualStyle.virusCapsid:
        dishFill = const Color(0xFF14111F);
        rimRingCol = primary;
        spokeCol = accent;
        hubCol = const Color(0xFF67E8F9);
        spokeCount = 3;
    }

    _fillProjectedEllipse(
      canvas,
      center: center,
      fwdX: fwdX * 0.64,
      fwdY: fwdY * 0.64,
      upY: upY * 0.64,
      fillColor: dishFill,
      strokeColor: Iso3D.withAlpha(
        rimRingCol,
        (0.55 + faceVisibility * 0.45).clamp(0.0, 1.0),
      ),
      strokeWidth: (upY.abs() * 0.20).clamp(0.9, 1.55),
    );

    // 3. Perspective-projected rotating spokes (`α = -wheelPhase + k * step` -> ALWAYS forward roll!)
    final spokeStroke = (upY.abs() * 0.16).clamp(0.8, 1.35);
    final spokeColorAlpha = Iso3D.withAlpha(
      spokeCol,
      (0.52 + faceVisibility * 0.44).clamp(0.0, 0.96),
    );
    final spokeStep = (2.0 * math.pi) / spokeCount;
    for (var sp = 0; sp < spokeCount; sp++) {
      final a = -wheelPhase + sp * spokeStep;
      final ca = math.cos(a) * 0.56;
      final sa = math.sin(a) * 0.56;
      final tip = Offset(
        center.dx + fwdX * ca,
        center.dy + fwdY * ca + upY * sa,
      );
      Iso3D.drawLineRound(canvas, center, tip, spokeColorAlpha, spokeStroke);
    }

    // 4. Sculpted elliptical hubcap (scaled horizontally by faceVisibility so it foreshortens too!)
    _fillProjectedEllipse(
      canvas,
      center: center,
      fwdX: fwdX * 0.24,
      fwdY: fwdY * 0.24,
      upY: upY * 0.24,
      fillColor: hubCol,
    );
  }

  /// Renders a true 3D extruded armored caterpillar track pod (`Pass 1` farSide or `Pass 3` nearSide)
  /// with advancing track cleats and perspective-foreshortened elliptical roadwheels (`O(1)` Zero-GC).
  static void renderTrackedSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double wheelPhase,
    required bool farSide,
    required double halfLength,
    required double trackCenterY,
    required double trackHeight,
    required double trackWidth,
    required int roadWheelCount,
    required Color primary,
    required Color accent,
    Color casingColor = _trackSteelMid,
    Color trimColor = _trackSteelRim,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final isFrontOrRear = c.abs() < 0.18;
    if (isFrontOrRear && !farSide) return;

    void drawSingleTrack(double sideSign, bool farStyling) {
      final ty = sideSign * trackCenterY;

      // 1. Extruded 3D armored caterpillar track casing prism
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: yaw,
        bx: 0.0,
        by: ty,
        zBottom: 0.0,
        zTop: trackHeight,
        halfLenX: halfLength,
        halfWidY: trackWidth * 0.5,
        topTaper: 0.92,
        baseColor: farStyling ? _trackSteelDark : casingColor,
        topColor: farStyling
            ? _trackSteelDark
            : Color.lerp(casingColor, Colors.white, 0.12)!,
        rimColor: farStyling ? _trackSteelDark : trimColor,
      );

      // 2. Advancing caterpillar tread cleats across top & sloped front/rear runs (`wheelPhase`)
      final normPhase = ((wheelPhase / (2.0 * math.pi)) % 1.0 + 1.0) % 1.0;
      const cleatCount = 6;
      final halfW = trackWidth * 0.44;
      for (var k = 0; k < cleatCount; k++) {
        final frac = ((k + normPhase) / cleatCount).clamp(0.05, 0.95);
        final lx = -halfLength * 0.92 + frac * halfLength * 1.84;
        final pL =
            Iso3D.project(cx, cy, lx, ty - halfW, trackHeight * 0.96, c, s);
        final pR =
            Iso3D.project(cx, cy, lx, ty + halfW, trackHeight * 0.96, c, s);
        Iso3D.drawLineRound(
          canvas,
          pL,
          pR,
          farStyling ? const Color(0x660F172A) : const Color(0xBB475569),
          1.1,
        );
      }

      // 3. Perspective-foreshortened elliptical roadwheels tucked cleanly into the outer track face!
      // NEVER draw flat circles when `|cos θ| < 0.20` (front/rear views show the solid extruded track tread!).
      final faceVis = c.abs();
      if (farStyling || faceVis < 0.20 || roadWheelCount <= 0) return;

      final rwRad = (trackHeight * 0.38).clamp(1.6, 4.0);
      final fwdX = c * rwRad;
      final fwdY = s * Iso3D.tiltY * rwRad;
      final upY = -rwRad * Iso3D.zScale;
      final outerFaceY = ty + sideSign * trackWidth * 0.50;

      for (var k = 0; k < roadWheelCount; k++) {
        final t = roadWheelCount == 1
            ? 0.0
            : (k / (roadWheelCount - 1)) * 2.0 - 1.0;
        final lx = t * halfLength * 0.74;
        final rwCenter =
            Iso3D.project(cx, cy, lx, outerFaceY, trackHeight * 0.44, c, s);

        _fillProjectedEllipse(
          canvas,
          center: rwCenter,
          fwdX: fwdX,
          fwdY: fwdY,
          upY: upY,
          fillColor: const Color(0xFF0E131C),
          strokeColor: Iso3D.withAlpha(
            trimColor,
            (0.50 + faceVis * 0.45).clamp(0.0, 1.0),
          ),
          strokeWidth: 0.9,
        );

        // Rotating roadwheel bolt indicator in perspective plane (`-wheelPhase` = forward roll)
        final ang = -wheelPhase - k * 0.55;
        final ca = math.cos(ang) * 0.62;
        final sa = math.sin(ang) * 0.62;
        Iso3D.drawLineRound(
          canvas,
          rwCenter,
          Offset(rwCenter.dx + fwdX * ca, rwCenter.dy + fwdY * ca + upY * sa),
          Iso3D.withAlpha(accent, 0.85),
          0.85,
        );
        _fillProjectedEllipse(
          canvas,
          center: rwCenter,
          fwdX: fwdX * 0.28,
          fwdY: fwdY * 0.28,
          upY: upY * 0.28,
          fillColor: primary,
        );
      }
    }

    if (isFrontOrRear) {
      drawSingleTrack(-1.0, false);
      drawSingleTrack(1.0, false);
      return;
    }

    final nearSign = c >= 0.0 ? 1.0 : -1.0;
    final sideSign = farSide ? -nearSign : nearSign;
    drawSingleTrack(sideSign, farSide);
  }

  /// Helper: draws a 12-segment projected ellipse into `Iso3D.scratchPath` (`O(1)` Zero-GC).
  static void _fillProjectedEllipse(
    Canvas canvas, {
    required Offset center,
    required double fwdX,
    required double fwdY,
    required double upY,
    required Color fillColor,
    Color? strokeColor,
    double strokeWidth = 0.85,
  }) {
    const segs = 12;
    Iso3D.scratchPath.reset();
    for (var i = 0; i < segs; i++) {
      final a = (i / segs) * 2.0 * math.pi;
      final ca = math.cos(a);
      final sa = math.sin(a);
      final px = center.dx + fwdX * ca;
      final py = center.dy + fwdY * ca + upY * sa;
      if (i == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    Iso3D.scratchPath.close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, fillColor);
    if (strokeColor != null) {
      Iso3D.strokePath(canvas, Iso3D.scratchPath, strokeColor, strokeWidth);
    }
  }
}
