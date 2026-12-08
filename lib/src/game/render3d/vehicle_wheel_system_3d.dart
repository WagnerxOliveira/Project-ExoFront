import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Perspective-foreshortened 3D Wheel & Armored Track Bogie System (`v5.7.0+34`).
///
/// Replaces the legacy flat circular `"X"` spoke overlay with physically-grounded 3D wheels
/// integrated into the vehicle's actual left/right chassis axles across all `360°` of `yaw`:
/// - **`farSide` wheels** are drawn BEFORE the vehicle hull/sprite so the chassis naturally
///   occludes them via Painter's Algorithm (`renderVehicleWheels3D(..., farSideOnly: true)`).
/// - **`nearSide` wheels** tuck flush beneath the lower wheel-well / track skirt (`nearSideOnly: true`).
/// - **True 3D Perspective Foreshortening:** Each wheel projects a 3D rubber tire cylinder/barrel
///   (whose width scales with `|sin(yaw)|`) and an elliptical wheel face (whose width scales with
///   `|cos(yaw)|`) with metallic rim, hubcap, and rotating lugs/tread ribs advancing smoothly on the
///   wheel's exact `(forward, up)` 3D basis vectors via `wheelPhase` (`O(1)` Zero-GC).
class VehicleWheelSystem3D {
  VehicleWheelSystem3D._();

  static const Color _tireRubberDark = Color(0xFF12161E);
  static const Color _tireRubberMid = Color(0xFF232B38);
  static const Color _tireTreadRib = Color(0xFF364152);
  static const Color _rimMetal = Color(0xFF94A3B8);
  static const Color _rimHighlight = Color(0xFFE2E8F0);
  static const Color _trackSteel = Color(0xFF1E2633);

  /// Renders either the `farSide` (occluded behind hull) or `nearSide` (foreground axle)
  /// 3D wheels/treads for any wheeled or tracked ground unit (`O(1)` Zero-GC).
  static void renderAxleSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required double wheelPhase,
    required bool isTracked,
    required Color accent,
    required bool farSide,
    double steeringAngle = 0.0,
    double verticalOffsetPx = 0.0,
  }) {
    if (radius <= 2.5) return;

    final c = math.cos(yaw);
    final s = math.sin(yaw);
    // In isometric projection `(x*c - y*s, (x*s + y*c)*tiltY)`, the chassis lateral right vector is
    // `(-s, c * tiltY)`. The side with larger projected screen Y (`side * c > 0`) is closer to viewer!
    final nearSign = c >= 0.0 ? 1.0 : -1.0;
    final sideSign = farSide ? -nearSign : nearSign;

    // Grounded contact anchor right beneath the lower edge of the hull
    final anchorY = cy + radius * 0.14 + verticalOffsetPx;

    if (isTracked) {
      _renderTrackedSide3D(
        canvas,
        cx: cx,
        cy: anchorY,
        radius: radius,
        c: c,
        s: s,
        sideSign: sideSign,
        wheelPhase: wheelPhase,
        accent: accent,
        isFar: farSide,
      );
      return;
    }

    _renderWheeledSide3D(
      canvas,
      cx: cx,
      cy: anchorY,
      radius: radius,
      yaw: yaw,
      c: c,
      s: s,
      sideSign: sideSign,
      wheelPhase: wheelPhase,
      accent: accent,
      steeringAngle: steeringAngle,
      isFar: farSide,
    );
  }

  static void _renderWheeledSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required double c,
    required double s,
    required double sideSign,
    required double wheelPhase,
    required Color accent,
    required double steeringAngle,
    required bool isFar,
  }) {
    // 3 axle pairs (rear, mid, front) integrated tightly under the chassis
    const axleFracs = <double>[-0.54, 0.0, 0.54];
    final axleHalfWidth = radius * 0.44;
    final wRad = (radius * 0.175).clamp(2.2, 6.2);
    final tireThickness = wRad * 0.62;

    for (var idx = 0; idx < axleFracs.length; idx++) {
      final isFront = idx == axleFracs.length - 1;
      final localX = axleFracs[idx] * radius * 0.94;
      final localY = sideSign * axleHalfWidth;
      final effYaw = isFront ? (yaw + steeringAngle) : yaw;
      final wc = math.cos(effYaw);
      final ws = math.sin(effYaw);

      // Center of the wheel elevated by its radius above Z=0
      final center = Iso3D.project(cx, cy, localX, localY, wRad * 0.72, c, s);
      // Inner/outer axle offset vector along the wheel's axis `(-ws, wc * tiltY)`
      final axDx = -ws * tireThickness * 0.55;
      final axDy = wc * Iso3D.tiltY * tireThickness * 0.55;
      final innerPt = Offset(center.dx - axDx * sideSign, center.dy - axDy * sideSign);
      final outerPt = Offset(center.dx + axDx * sideSign, center.dy + axDy * sideSign);

      // 3D foreshortened basis vectors of the circular wheel face:
      // Forward axis along tire rolling direction: `(wc, ws * tiltY)`
      // Vertical axis straight up in screen Z: `(0, -zScale)`
      final fwdX = wc * wRad;
      final fwdY = ws * Iso3D.tiltY * wRad;
      final upY = -wRad * Iso3D.zScale * 0.96;

      // Ground contact shadow directly underneath each tire
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + wRad * 0.68),
          width: wRad * 2.1,
          height: wRad * 0.85,
        ),
        const Color(0x52020617),
      );

      // 1. 3D Tire Barrel (connecting inner & outer tire walls so front/back views look thick & solid!)
      _drawEllipticalTireBarrel(
        canvas,
        innerPt: innerPt,
        outerPt: outerPt,
        fwdX: fwdX,
        fwdY: fwdY,
        upY: upY,
        wheelPhase: wheelPhase,
        isFar: isFar,
      );

      // 2. Outer Sculpted Elliptical Tire Face + Metallic Rim + Rotating Lugs
      _drawEllipticalWheelFace(
        canvas,
        center: outerPt,
        fwdX: fwdX,
        fwdY: fwdY,
        upY: upY,
        wheelPhase: wheelPhase,
        accent: accent,
        faceVisibility: wc.abs(),
        isFar: isFar,
      );
    }
  }

  static void _renderTrackedSide3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double c,
    required double s,
    required double sideSign,
    required double wheelPhase,
    required Color accent,
    required bool isFar,
  }) {
    final halfLen = radius * 0.64;
    final axleY = sideSign * radius * 0.46;
    final trackH = (radius * 0.22).clamp(2.6, 7.2);
    final trackThick = (radius * 0.14).clamp(1.8, 4.6);

    final rearBot = Iso3D.project(cx, cy, -halfLen, axleY, 0.0, c, s);
    final frontBot = Iso3D.project(cx, cy, halfLen, axleY, 0.0, c, s);
    final rearTop = Iso3D.project(cx, cy, -halfLen * 0.90, axleY, trackH, c, s);
    final frontTop = Iso3D.project(cx, cy, halfLen * 0.90, axleY, trackH, c, s);

    // Subtle track tread depth extrusion along lateral axle vector
    final axDx = -s * trackThick * 0.45 * sideSign;
    final axDy = c * Iso3D.tiltY * trackThick * 0.45 * sideSign;

    // 1. Dark armored track casing polygon
    Iso3D.scratchPath
      ..reset()
      ..moveTo(rearBot.dx - axDx, rearBot.dy - axDy)
      ..lineTo(frontBot.dx - axDx, frontBot.dy - axDy)
      ..lineTo(frontTop.dx - axDx, frontTop.dy - axDy)
      ..lineTo(rearTop.dx - axDx, rearTop.dy - axDy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _tireRubberDark);

    Iso3D.scratchPath
      ..reset()
      ..moveTo(rearBot.dx + axDx, rearBot.dy + axDy)
      ..lineTo(frontBot.dx + axDx, frontBot.dy + axDy)
      ..lineTo(frontTop.dx + axDx, frontTop.dy + axDy)
      ..lineTo(rearTop.dx + axDx, rearTop.dy + axDy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      isFar ? _tireRubberDark : _trackSteel,
    );
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      isFar ? const Color(0x88334155) : const Color(0xBB475569),
      1.0,
    );

    // 2. Advancing caterpillar tread cleats along top & bottom track run (driven by `wheelPhase`)
    const cleatCount = 5;
    final phaseFrac = (wheelPhase / (2.0 * math.pi)) % 1.0;
    final normFrac = phaseFrac < 0 ? phaseFrac + 1.0 : phaseFrac;
    for (var k = 0; k < cleatCount; k++) {
      final t = ((k + normFrac) / cleatCount).clamp(0.04, 0.96);
      final lx = (-halfLen + t * halfLen * 2.0);
      final pOuter = Iso3D.project(cx, cy, lx, axleY, trackH * 0.88, c, s);
      Iso3D.drawLineRound(
        canvas,
        Offset(pOuter.dx - axDx * 0.9, pOuter.dy - axDy * 0.9),
        Offset(pOuter.dx + axDx * 0.9, pOuter.dy + axDy * 0.9),
        _tireTreadRib,
        1.1,
      );
    }

    // 3. Compact perspective-foreshortened roadwheel hubs tucked INSIDE the track housing (visible when side-facing)
    if (!isFar && c.abs() > 0.22) {
      const roadWheels = 4;
      final rwRad = (trackH * 0.40).clamp(1.4, 3.4);
      final fwdX = c * rwRad;
      final fwdY = s * Iso3D.tiltY * rwRad;
      final upY = -rwRad * Iso3D.zScale * 0.9;
      for (var k = 0; k < roadWheels; k++) {
        final frac = (k / (roadWheels - 1)) * 2.0 - 1.0;
        final pt = Iso3D.project(
          cx,
          cy,
          frac * halfLen * 0.72,
          axleY,
          trackH * 0.44,
          c,
          s,
        );
        final wheelCenter = Offset(pt.dx + axDx * 0.85, pt.dy + axDy * 0.85);
        _drawCompactRoadwheelHub(
          canvas,
          center: wheelCenter,
          fwdX: fwdX,
          fwdY: fwdY,
          upY: upY,
          wheelPhase: wheelPhase + k * 0.45,
          accent: accent,
        );
      }
    }
  }

  static void _drawEllipticalTireBarrel(
    Canvas canvas, {
    required Offset innerPt,
    required Offset outerPt,
    required double fwdX,
    required double fwdY,
    required double upY,
    required double wheelPhase,
    required bool isFar,
  }) {
    // 10-vertex projected elliptical rim silhouette for inner & outer tire walls
    const segs = 10;
    Iso3D.scratchPath.reset();
    for (var i = 0; i < segs; i++) {
      final a = (i / segs) * 2.0 * math.pi;
      final ca = math.cos(a);
      final sa = math.sin(a);
      final px = innerPt.dx + fwdX * ca;
      final py = innerPt.dy + fwdY * ca + upY * sa;
      if (i == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    Iso3D.scratchPath.close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, _tireRubberDark);

    // Connect top/bottom and front/back barrel profile between innerPt and outerPt
    final topIn = Offset(innerPt.dx, innerPt.dy + upY);
    final botIn = Offset(innerPt.dx, innerPt.dy - upY);
    final topOut = Offset(outerPt.dx, outerPt.dy + upY);
    final botOut = Offset(outerPt.dx, outerPt.dy - upY);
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
      isFar ? _tireRubberDark : _tireRubberMid,
    );

    // Subtle rolling tread bands across the visible rubber barrel (realistic front/back motion!)
    for (var t = 0; t < 3; t++) {
      final ang = wheelPhase + t * (math.pi / 1.5);
      final sa = math.sin(ang);
      final ca = math.cos(ang);
      final p0 = Offset(innerPt.dx + fwdX * ca * 0.92, innerPt.dy + fwdY * ca * 0.92 + upY * sa * 0.92);
      final p1 = Offset(outerPt.dx + fwdX * ca * 0.92, outerPt.dy + fwdY * ca * 0.92 + upY * sa * 0.92);
      Iso3D.drawLineRound(canvas, p0, p1, _tireTreadRib, 0.95);
    }
  }

  static void _drawEllipticalWheelFace(
    Canvas canvas, {
    required Offset center,
    required double fwdX,
    required double fwdY,
    required double upY,
    required double wheelPhase,
    required Color accent,
    required double faceVisibility,
    required bool isFar,
  }) {
    const segs = 12;
    // Outer rubber sidewall ellipse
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
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      isFar ? _tireRubberDark : _tireRubberMid,
    );
    Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0x99334155), 0.85);

    if (isFar || faceVisibility < 0.16) return;

    // Sculpted metallic inner wheel rim (62% of tire radius)
    Iso3D.scratchPath.reset();
    for (var i = 0; i < segs; i++) {
      final a = (i / segs) * 2.0 * math.pi;
      final ca = math.cos(a) * 0.62;
      final sa = math.sin(a) * 0.62;
      final px = center.dx + fwdX * ca;
      final py = center.dy + fwdY * ca + upY * sa;
      if (i == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    Iso3D.scratchPath.close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF1E293B));
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(_rimMetal, (0.45 + faceVisibility * 0.50).clamp(0.0, 1.0)),
      1.05,
    );

    // 3 perspective-projected rotating wheel lugs/spokes strictly inside the rim plane!
    final spokeCol = Iso3D.withAlpha(
      Color.lerp(_rimHighlight, accent, 0.35)!,
      (0.38 + faceVisibility * 0.55).clamp(0.0, 0.92),
    );
    for (var sp = 0; sp < 3; sp++) {
      final a = wheelPhase + sp * (2.0 * math.pi / 3.0);
      final ca = math.cos(a) * 0.54;
      final sa = math.sin(a) * 0.54;
      final tip = Offset(
        center.dx + fwdX * ca,
        center.dy + fwdY * ca + upY * sa,
      );
      Iso3D.drawLineRound(canvas, center, tip, spokeCol, 0.95);
    }

    // Central axle cap
    Iso3D.fillCircle(
      canvas,
      center,
      (upY.abs() * 0.22).clamp(0.8, 1.8),
      Iso3D.withAlpha(_rimHighlight, 0.85),
    );
  }

  static void _drawCompactRoadwheelHub(
    Canvas canvas, {
    required Offset center,
    required double fwdX,
    required double fwdY,
    required double upY,
    required double wheelPhase,
    required Color accent,
  }) {
    const segs = 8;
    Iso3D.scratchPath.reset();
    for (var i = 0; i < segs; i++) {
      final a = (i / segs) * 2.0 * math.pi;
      final px = center.dx + fwdX * math.cos(a);
      final py = center.dy + fwdY * math.cos(a) + upY * math.sin(a);
      if (i == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    Iso3D.scratchPath.close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF0F172A));
    Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0xAA64748B), 0.85);

    // Single subtle rolling bolt notch showing roadwheel spin cleanly
    final ca = math.cos(wheelPhase) * 0.55;
    final sa = math.sin(wheelPhase) * 0.55;
    Iso3D.drawLineRound(
      canvas,
      center,
      Offset(center.dx + fwdX * ca, center.dy + fwdY * ca + upY * sa),
      Iso3D.withAlpha(accent, 0.72),
      0.85,
    );
  }
}
