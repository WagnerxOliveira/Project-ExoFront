import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Core Dimetric / Isometric Volumetric 3D Projection & PBR-Lite Shading Engine
/// for TERRAVEIN: SOVEREIGNS OF 3021 (`render3d`).
///
/// Inspired by the classic pre-rendered 3D school of *Outlive* and *Outlive 25*:
/// - Projects local 3D coordinates `(lx, ly, lz)` around ground anchor `(cx, cy)`
///   with yaw rotation in the ground plane, foreshortened `tiltY` (`0.64`), and
///   true vertical extrusion `zScale` (`0.88`).
/// - Applies directional Northwest-Zenith Lambertian lighting, specular dome
///   highlights, hazard stripes, articulated multi-joint limbs, translucent 3D
///   energy shield spheres, and progressive structural smoke/fire states.
class Iso3D {
  static const double tiltY = 0.64;
  static const double zScale = 0.88;

  // Canonical airborne 3D altitudes (`Z` units above ground plane)
  static const double airUnitBaseAltitude = 18.0;
  static const double flyingMountBaseAltitude = 14.0;
  static const double flyingHeroBaseAltitude = 13.0;

  // Normalized Northwest-Zenith directional sunlight vector components
  static const double _lightX = -0.66;
  static const double _lightY = -0.54;

  // Pre-allocated zero-GC scratch buffers for 60-144 FPS loop rendering
  static const int _maxPrismSides = 16;
  static final Float64List _botDx = Float64List(_maxPrismSides);
  static final Float64List _botDy = Float64List(_maxPrismSides);
  static final Float64List _topDx = Float64List(_maxPrismSides);
  static final Float64List _topDy = Float64List(_maxPrismSides);
  static final Float64List _wxTop = Float64List(_maxPrismSides);
  static final Float64List _wyTop = Float64List(_maxPrismSides);
  static final Float64List _eqDx = Float64List(4);
  static final Float64List _eqDy = Float64List(4);
  static final Path _scratchPath = Path();
  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;

  static Offset project(
    double cx,
    double cy,
    double lx,
    double ly,
    double lz,
    double cosYaw,
    double sinYaw,
  ) {
    final wx = lx * cosYaw - ly * sinYaw;
    final wy = lx * sinYaw + ly * cosYaw;
    return Offset(cx + wx, cy + wy * tiltY - lz * zScale);
  }

  static Color shade(Color base, double factor) {
    final argb = base.toARGB32();
    final a = (argb >> 24) & 0xFF;
    final r = (((argb >> 16) & 0xFF) * factor).round().clamp(0, 255);
    final g = (((argb >> 8) & 0xFF) * factor).round().clamp(0, 255);
    final b = ((argb & 0xFF) * factor).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  static Color tint(Color base, Color target, double t) {
    return Color.lerp(base, target, t.clamp(0.0, 1.0)) ?? base;
  }

  static Color lambertSide(Color base, double nx, double ny) {
    // Dot product in [-0.85, +0.85] mapped to [0.42, 0.92] brightness
    final dot = nx * _lightX + ny * _lightY;
    final factor = (0.66 + dot * 0.30).clamp(0.36, 0.96);
    return shade(base, factor);
  }

  /// Renders ambient occlusion + directional sun shadow cast onto ground (`Z = 0`),
  /// with amplified displacement for airborne units (`altitudeZ > 0`).
  static void drawGroundShadow3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double width,
    required double depth,
    double altitudeZ = 0.0,
    double alpha = 0.38,
  }) {
    final dx = 3.5 + altitudeZ * 0.56;
    final dy = 4.2 + altitudeZ * 0.70;
    final scale = altitudeZ > 0 ? 0.88 : 1.0;
    _fillPaint.color = Color.fromRGBO(2, 8, 12, alpha.clamp(0.08, 0.65));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + dx, cy + dy),
        width: width * scale,
        height: depth * tiltY * scale,
      ),
      _fillPaint,
    );
    if (altitudeZ <= 1.0) {
      // Tight contact ambient occlusion ring under grounded structures & hulls
      _fillPaint.color = const Color(0x48010509);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + 1.2),
          width: width * 0.92,
          height: depth * tiltY * 0.88,
        ),
        _fillPaint,
      );
    }
  }

  /// Draws a true 3D extruded & optionally tapered rectangular box/frustum
  /// with analytical back-face culling (`ny > 0`), 3-tone Lambertian lighting,
  /// and crisp metallic/chitinous specular bevel edges.
  static void drawBox3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    double bx = 0.0,
    double by = 0.0,
    required double zBottom,
    required double zTop,
    required double halfLenX,
    required double halfWidY,
    double topTaper = 1.0,
    required Color baseColor,
    Color? topColor,
    Color? rimColor,
    double strokeWidth = 1.0,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final tx = halfLenX * topTaper;
    final ty = halfWidY * topTaper;

    // 4 bottom corners & 4 top corners
    final b0 = project(cx, cy, bx + halfLenX, by - halfWidY, zBottom, c, s);
    final b1 = project(cx, cy, bx + halfLenX, by + halfWidY, zBottom, c, s);
    final b2 = project(cx, cy, bx - halfLenX, by + halfWidY, zBottom, c, s);
    final b3 = project(cx, cy, bx - halfLenX, by - halfWidY, zBottom, c, s);

    final t0 = project(cx, cy, bx + tx, by - ty, zTop, c, s);
    final t1 = project(cx, cy, bx + tx, by + ty, zTop, c, s);
    final t2 = project(cx, cy, bx - tx, by + ty, zTop, c, s);
    final t3 = project(cx, cy, bx - tx, by - ty, zTop, c, s);

    void drawQuad(Offset p0, Offset p1, Offset p2, Offset p3, Color col) {
      _scratchPath
        ..reset()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..close();
      _fillPaint.color = col;
      canvas.drawPath(_scratchPath, _fillPaint);
      if (rimColor != null) {
        _strokePaint
          ..color = rimColor.withValues(alpha: 0.35)
          ..strokeWidth = strokeWidth * 0.85;
        canvas.drawPath(_scratchPath, _strokePaint);
      }
    }

    // Face +X (normal: c, s)
    if (s > -0.02) {
      drawQuad(b0, b1, t1, t0, lambertSide(baseColor, c, s));
    }
    // Face -X (normal: -c, -s)
    if (-s > -0.02) {
      drawQuad(b2, b3, t3, t2, lambertSide(baseColor, -c, -s));
    }
    // Face +Y (normal: -s, c)
    if (c > -0.02) {
      drawQuad(b1, b2, t2, t1, lambertSide(baseColor, -s, c));
    }
    // Face -Y (normal: s, -c)
    if (-c > -0.02) {
      drawQuad(b3, b0, t0, t3, lambertSide(baseColor, s, -c));
    }

    // Top face (+Z)
    final roofCol = topColor ?? shade(baseColor, 1.26);
    _scratchPath
      ..reset()
      ..moveTo(t0.dx, t0.dy)
      ..lineTo(t1.dx, t1.dy)
      ..lineTo(t2.dx, t2.dy)
      ..lineTo(t3.dx, t3.dy)
      ..close();
    _fillPaint.color = roofCol;
    canvas.drawPath(_scratchPath, _fillPaint);
    _strokePaint
      ..color = (rimColor ?? Colors.white).withValues(alpha: 0.55)
      ..strokeWidth = strokeWidth;
    canvas.drawPath(_scratchPath, _strokePaint);
  }

  /// Draws an N-sided 3D extruded polygon/frustum (triangles, octagons, hexagons,
  /// icosahedral capsids, stepped citadel tiers) with per-face Lambertian lighting.
  static void drawPrism3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required int sides,
    required double radiusBottom,
    double? radiusTop,
    required double zBottom,
    required double zTop,
    double yaw = 0.0,
    double stretchX = 1.0,
    double stretchY = 1.0,
    required Color wallColor,
    Color? roofColor,
    Color? rimColor,
    double rimWidth = 1.2,
  }) {
    final clampedSides = sides.clamp(3, _maxPrismSides);
    final rTop = radiusTop ?? radiusBottom * 0.88;
    final cYaw = math.cos(yaw);
    final sYaw = math.sin(yaw);

    for (var k = 0; k < clampedSides; k++) {
      final a = (2.0 * math.pi * k) / clampedSides;
      final ca = math.cos(a) * stretchX;
      final sa = math.sin(a) * stretchY;

      final lxB = ca * radiusBottom;
      final lyB = sa * radiusBottom;
      final wxB = lxB * cYaw - lyB * sYaw;
      final wyB = lxB * sYaw + lyB * cYaw;
      _botDx[k] = cx + wxB;
      _botDy[k] = cy + wyB * tiltY - zBottom * zScale;

      final lxT = ca * rTop;
      final lyT = sa * rTop;
      final wxT = lxT * cYaw - lyT * sYaw;
      final wyT = lxT * sYaw + lyT * cYaw;
      _wxTop[k] = wxT;
      _wyTop[k] = wyT;
      _topDx[k] = cx + wxT;
      _topDy[k] = cy + wyT * tiltY - zTop * zScale;
    }

    // Draw front-facing side walls filtered by outward normal `ny > 0`
    for (var k = 0; k < clampedSides; k++) {
      final next = (k + 1) % clampedSides;
      final dx = _wxTop[next] - _wxTop[k];
      final dy = _wyTop[next] - _wyTop[k];
      final mx = (_wxTop[k] + _wxTop[next]) * 0.5;
      final my = (_wyTop[k] + _wyTop[next]) * 0.5;
      final len = math.sqrt(mx * mx + my * my);
      final nx = len > 0.001 ? mx / len : dy;
      final ny = len > 0.001 ? my / len : -dx;

      if (ny > -0.08) {
        _scratchPath
          ..reset()
          ..moveTo(_botDx[k], _botDy[k])
          ..lineTo(_botDx[next], _botDy[next])
          ..lineTo(_topDx[next], _topDy[next])
          ..lineTo(_topDx[k], _topDy[k])
          ..close();
        _fillPaint.color = lambertSide(wallColor, nx, ny);
        canvas.drawPath(_scratchPath, _fillPaint);
        if (rimColor != null) {
          _strokePaint
            ..color = rimColor.withValues(alpha: 0.30)
            ..strokeWidth = 0.9;
          canvas.drawPath(_scratchPath, _strokePaint);
        }
      }
    }

    // Roof cap
    _scratchPath
      ..reset()
      ..moveTo(_topDx[0], _topDy[0]);
    for (var k = 1; k < clampedSides; k++) {
      _scratchPath.lineTo(_topDx[k], _topDy[k]);
    }
    _scratchPath.close();
    _fillPaint.color = roofColor ?? shade(wallColor, 1.28);
    canvas.drawPath(_scratchPath, _fillPaint);
    if (rimColor != null) {
      _strokePaint
        ..color = rimColor.withValues(alpha: 0.78)
        ..strokeWidth = rimWidth;
      canvas.drawPath(_scratchPath, _strokePaint);
    }
  }

  /// Draws a smooth 3D vertical cylinder or hyperbolic cooling tower (`waistScale < 1`)
  /// with horizontal metallic/concrete shading gradient and glowing top aperture.
  static void drawCoolingTowerOrCylinder3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radiusBottom,
    required double radiusTop,
    required double zBottom,
    required double zTop,
    double waistScale = 1.0,
    required Color bodyColor,
    Color? bandColor,
    Color? innerCoreColor,
  }) {
    final yBot = cy - zBottom * zScale;
    final yTop = cy - zTop * zScale;
    final yMid = (yBot + yTop) * 0.52;
    final rMid = ((radiusBottom + radiusTop) * 0.5) * waistScale;

    final body = Path()
      ..moveTo(cx - radiusBottom, yBot)
      ..quadraticBezierTo(cx - rMid, yMid, cx - radiusTop, yTop)
      ..lineTo(cx + radiusTop, yTop)
      ..quadraticBezierTo(cx + rMid, yMid, cx + radiusBottom, yBot)
      ..arcToPoint(
        Offset(cx - radiusBottom, yBot),
        radius: Radius.elliptical(radiusBottom, radiusBottom * tiltY),
        clockwise: true,
      )
      ..close();

    final rect = Rect.fromLTRB(
      cx - math.max(radiusBottom, radiusTop),
      yTop - radiusTop * tiltY,
      cx + math.max(radiusBottom, radiusTop),
      yBot + radiusBottom * tiltY,
    );
    final grad = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: <Color>[
        shade(bodyColor, 1.22),
        shade(bodyColor, 0.96),
        shade(bodyColor, 0.52),
      ],
      stops: const <double>[0.0, 0.45, 1.0],
    ).createShader(rect);

    canvas.drawPath(body, Paint()..shader = grad);

    if (bandColor != null) {
      final bandY = yTop + (yBot - yTop) * 0.24;
      final bandR = radiusTop * 0.96;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, bandY),
          width: bandR * 2.0,
          height: bandR * 2.0 * tiltY,
        ),
        0,
        math.pi,
        false,
        Paint()
          ..color = bandColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // Top elliptical rim & glowing reactor throat
    final topOval = Rect.fromCenter(
      center: Offset(cx, yTop),
      width: radiusTop * 2.0,
      height: radiusTop * 2.0 * tiltY,
    );
    canvas.drawOval(topOval, Paint()..color = shade(bodyColor, 0.42));
    if (innerCoreColor != null) {
      canvas.drawOval(
        topOval.deflate(radiusTop * 0.24),
        Paint()..color = innerCoreColor.withValues(alpha: 0.88),
      );
    }
    canvas.drawOval(
      topOval,
      Paint()
        ..color = (bandColor ?? Colors.white).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  /// Draws a 3D hemisphere dome or pressurized reactor sphere at `(cx, cy, zBase)`
  /// with upper-left specular highlight and optional glowing collar ring.
  static void drawDome3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zBase,
    required double radius,
    bool fullSphere = false,
    required Color domeColor,
    Color? collarColor,
  }) {
    final screenY = cy - zBase * zScale;
    if (collarColor != null) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, screenY),
          width: radius * 2.15,
          height: radius * 2.15 * tiltY,
        ),
        Paint()
          ..color = collarColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    final center = Offset(cx, fullSphere ? screenY - radius * 0.55 : screenY - radius * 0.22);
    final circleRect = Rect.fromCircle(center: center, radius: radius);
    final shader = RadialGradient(
      center: const Alignment(-0.38, -0.42),
      radius: 0.95,
      colors: <Color>[
        tint(domeColor, Colors.white, 0.68),
        domeColor,
        shade(domeColor, 0.38),
      ],
      stops: const <double>[0.0, 0.48, 1.0],
    ).createShader(circleRect);

    if (fullSphere) {
      canvas.drawCircle(center, radius, Paint()..shader = shader);
    } else {
      final path = Path()
        ..moveTo(cx - radius, screenY)
        ..arcToPoint(
          Offset(cx + radius, screenY),
          radius: Radius.circular(radius),
          clockwise: true,
        )
        ..arcToPoint(
          Offset(cx - radius, screenY),
          radius: Radius.elliptical(radius, radius * tiltY),
          clockwise: true,
        )
        ..close();
      canvas.drawPath(path, Paint()..shader = shader);
    }

    // Crisp specular highlight dot (classic Outlive pre-rendered glass/chrome gleam)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 0.30, center.dy - radius * 0.28),
        width: radius * 0.42,
        height: radius * 0.24,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.62),
    );
  }

  /// Draws an industrial 3D sloped ramp with yellow & black caution stripes
  /// (inspired directly by `gameon_nota-outlive25` and `images.jpg`).
  static void drawHazardRamp3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double startX,
    required double endX,
    required double offsetY,
    required double halfWidth,
    required double zHigh,
    Color stripeColor = const Color(0xFFFACC15),
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final p0 = project(cx, cy, startX, offsetY - halfWidth, zHigh, c, s);
    final p1 = project(cx, cy, startX, offsetY + halfWidth, zHigh, c, s);
    final p2 = project(cx, cy, endX, offsetY + halfWidth, 0.0, c, s);
    final p3 = project(cx, cy, endX, offsetY - halfWidth, 0.0, c, s);

    final ramp = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    canvas.drawPath(ramp, Paint()..color = const Color(0xFF1E293B));

    // Caution stripes across ramp
    for (var k = 1; k <= 3; k++) {
      final t = k / 4.0;
      final a = Offset.lerp(p0, p3, t)!;
      final b = Offset.lerp(p1, p2, t)!;
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = stripeColor.withValues(alpha: 0.85)
          ..strokeWidth = 1.6,
      );
    }
    canvas.drawPath(
      ramp,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  /// Draws a 2-segment 3D articulated mechanical or chitinous walker leg
  /// rising from hip `(hipLx, hipLy, hipLz)` to elevated knee joint and down to footpad.
  static void drawArticulatedLeg3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double yaw,
    required double hipLx,
    required double hipLy,
    required double hipLz,
    required double footLx,
    required double footLy,
    required double kneeLiftZ,
    required Color femurColor,
    required Color tibiaColor,
    Color? jointGlow,
    double thickness = 2.4,
  }) {
    final c = math.cos(yaw);
    final s = math.sin(yaw);
    final hip = project(cx, cy, hipLx, hipLy, hipLz, c, s);
    final knee = project(
      cx,
      cy,
      (hipLx + footLx) * 0.52,
      (hipLy + footLy) * 0.62,
      hipLz + kneeLiftZ,
      c,
      s,
    );
    final foot = project(cx, cy, footLx, footLy, 0.0, c, s);

    // Footpad shadow & claw
    canvas.drawCircle(
      foot,
      thickness * 0.85,
      Paint()..color = shade(tibiaColor, 0.55),
    );
    canvas.drawLine(
      hip,
      knee,
      Paint()
        ..color = femurColor
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      knee,
      foot,
      Paint()
        ..color = tibiaColor
        ..strokeWidth = thickness * 0.86
        ..strokeCap = StrokeCap.round,
    );
    if (jointGlow != null) {
      canvas.drawCircle(knee, thickness * 0.62, Paint()..color = jointGlow);
    }
  }

  /// Draws a levitating, rotating 3D faceted octahedron/bipyramid Mana Crystal.
  static void drawCrystalOctahedron3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zCenter,
    required double radius,
    required double halfHeight,
    required double spinAngle,
    required Color primary,
    required Color accent,
  }) {
    final topDx = cx;
    final topDy = cy - (zCenter + halfHeight) * zScale;
    final botDx = cx;
    final botDy = cy - (zCenter - halfHeight) * zScale;
    final centerY = cy - zCenter * zScale;

    for (var k = 0; k < 4; k++) {
      final a = spinAngle + k * (math.pi * 0.5);
      _eqDx[k] = cx + math.cos(a) * radius;
      _eqDy[k] = centerY + math.sin(a) * radius * tiltY;
    }

    for (var k = 0; k < 4; k++) {
      final next = (k + 1) % 4;
      final midY = (_eqDy[k] + _eqDy[next]) * 0.5 - centerY;
      if (midY >= -radius * 0.15) {
        final lit = (_eqDx[k] + _eqDx[next]) * 0.5 < cx;
        final upperCol =
            lit ? tint(primary, Colors.white, 0.35) : shade(primary, 0.78);
        final lowerCol = lit ? shade(primary, 0.86) : shade(primary, 0.52);

        _scratchPath
          ..reset()
          ..moveTo(topDx, topDy)
          ..lineTo(_eqDx[k], _eqDy[k])
          ..lineTo(_eqDx[next], _eqDy[next])
          ..close();
        _fillPaint.color = upperCol;
        canvas.drawPath(_scratchPath, _fillPaint);
        _strokePaint
          ..color = Colors.white.withValues(alpha: 0.65)
          ..strokeWidth = 0.9;
        canvas.drawPath(_scratchPath, _strokePaint);

        _scratchPath
          ..reset()
          ..moveTo(botDx, botDy)
          ..lineTo(_eqDx[next], _eqDy[next])
          ..lineTo(_eqDx[k], _eqDy[k])
          ..close();
        _fillPaint.color = lowerCol;
        canvas.drawPath(_scratchPath, _fillPaint);
      }
    }

    // Inner incandescent Mana core
    _fillPaint.color = accent.withValues(alpha: 0.92);
    canvas.drawCircle(Offset(cx, centerY), radius * 0.32, _fillPaint);
  }

  /// Draws a translucent 3D Spherical Energy Shield Dome around shielded units
  /// (direct 3D homage to the glowing cyan sphere in `7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`).
  static void drawEnergyShieldSphere3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zCenter,
    required double radius,
    required Color shieldColor,
    double intensity = 1.0,
  }) {
    final center = Offset(cx, cy - zCenter * zScale);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final grad = RadialGradient(
      center: const Alignment(-0.35, -0.38),
      radius: 0.98,
      colors: <Color>[
        Colors.white.withValues(alpha: 0.36 * intensity),
        shieldColor.withValues(alpha: 0.10 * intensity),
        shieldColor.withValues(alpha: 0.44 * intensity),
      ],
      stops: const <double>[0.0, 0.62, 1.0],
    ).createShader(rect);

    canvas.drawCircle(center, radius, Paint()..shader = grad);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = tint(shieldColor, Colors.white, 0.45)
            .withValues(alpha: 0.72 * intensity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45,
    );
    // Meridian refraction arc
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 1.9, height: radius * 0.72),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22 * intensity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
  }

  /// Renders progressive 3D battle damage (dark smoke plumes & multi-tongue structural
  /// flames) when an entity's HP drops below 65% / 42% (`gameon_nota-outlive25`).
  static void drawBattleDamage3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zRoof,
    required double radius,
    required double hpRatio,
    required double visualTime,
    required int seedSlot,
  }) {
    if (hpRatio >= 0.65) return;

    final smokeCount = hpRatio < 0.38 ? 3 : 2;
    for (var s = 0; s < smokeCount; s++) {
      final phase = ((visualTime * 0.9 + s * 0.37 + seedSlot * 0.19) % 1.0);
      final sx = cx +
          math.sin(seedSlot * 1.7 + s * 2.3) * radius * 0.42 +
          math.sin(visualTime * 2.5 + s) * 3.0;
      final sy = cy -
          (zRoof + phase * 18.0) * zScale +
          math.cos(seedSlot + s) * radius * 0.18;
      final smokeAlpha = (1.0 - phase) * 0.46;
      canvas.drawCircle(
        Offset(sx, sy),
        (3.2 + phase * 6.5).clamp(2.0, 10.0),
        Paint()..color = Color.fromRGBO(18, 22, 28, smokeAlpha),
      );
    }

    if (hpRatio < 0.45) {
      final flameCount = radius > 20 ? 3 : 1;
      for (var f = 0; f < flameCount; f++) {
        final fx = cx + math.cos(seedSlot * 2.1 + f * 2.1) * radius * 0.36;
        final fy = cy -
            zRoof * zScale +
            math.sin(seedSlot * 1.3 + f * 2.1) * radius * 0.22 * tiltY;
        final flicker =
            0.78 + 0.32 * math.sin(visualTime * 19.0 + f * 1.9 + seedSlot);
        final h = (8.0 + radius * 0.28) * flicker;
        final w = (3.6 + radius * 0.13);

        final outerFlame = Path()
          ..moveTo(fx - w, fy)
          ..quadraticBezierTo(
            fx - w * 0.6,
            fy - h * 0.55,
            fx + math.sin(visualTime * 15.0 + f) * 2.2,
            fy - h,
          )
          ..quadraticBezierTo(fx + w * 0.6, fy - h * 0.55, fx + w, fy)
          ..close();
        canvas.drawPath(outerFlame, Paint()..color = const Color(0xEEFB923C));

        final innerCore = Path()
          ..moveTo(fx - w * 0.52, fy)
          ..lineTo(fx, fy - h * 0.64)
          ..lineTo(fx + w * 0.52, fy)
          ..close();
        canvas.drawPath(innerCore, Paint()..color = const Color(0xFFFEF08A));
      }
    }
  }
}
