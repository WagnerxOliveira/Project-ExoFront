import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// Procedural Isometric/Dimetric 3D Architectural Modeler for all Neutral Landmarks,
/// TerraVein Crystal Sockets, Plugged Mana Crystals, Main Citadels, Power-Hangars,
/// and Rotating Defense Turrets in TERRAVEIN: SOVEREIGNS OF 3021.
/// Strictly Zero-GC per frame via `Iso3D` pre-allocated paints, paths & cached shaders.
class Structures3DModels {
  static const double _iso45 = math.pi * 0.25;
  static const Color _veyrObsidian = Color(0xFF1E1B4B);
  static const Color _veyrIndigo = Color(0xFF312E81);
  static const Color _veyrChromeShade = Color(0xFFCBD5E1);
  static const Color _veyrChrome = Color(0xFFE2E8F0);
  static const Color _veyrQuasarViolet = Color(0xFFA855F7);
  static const Color _veyrMagenta = Color(0xFFD946EF);
  static const Color _veyrWarpCyan = Color(0xFF22D3EE);
  static const Color _veyrNeutronWhite = Color(0xFFF8FAFC);
  static const Color _veyrQuasarCore = Color(0xFFFEF08A);
  static const Color _gaiaEmerald = Color(0xFF10B981);
  static const Color _gaiaLime = Color(0xFF84CC16);
  static const Color _gaiaCarapaceDark = Color(0xFF064E3B);
  static const Color _gaiaCarapaceMid = Color(0xFF065F46);
  static const Color _gaiaIvory = Color(0xFFECFDF5);
  static const Color _gaiaBoneTan = Color(0xFFD6CEBA);
  static const Color _gaiaAmber = Color(0xFFFACC15);
  static const Color _gaiaSynapseCyan = Color(0xFF00E5FF);

  static final Shader _unitWaterShader = const RadialGradient(
    center: Alignment(-0.25, -0.3),
    radius: 0.95,
    colors: <Color>[
      Color(0xDD38BDF8),
      Color(0xDD0284C7),
      Color(0xEE075985),
    ],
  ).createShader(const Rect.fromLTRB(-1.0, -1.0, 1.0, 1.0));

  static const double _refBridgeWidthPx = 322.0; // 11.5 * 28.0
  static const double _refBridgeHeightPx = 145.6; // 5.2 * 28.0

  /// Renders the central 3D segmented steel-and-photon tactical bridge across the
  /// Crystal Lakes (inspired directly by the wooden/steel bridge in `REFERENCIAS/7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`).
  /// Records at canonical `322px` scale inside `_modelRecordBounds` (`±512px`) and replays
  /// at exact `(sx, sy)` scale so all zoom levels (`14..56+`) share 8 display lists in `O(1)`
  /// without riverbank detachment, `511px` clamping collisions, or degenerate `(0, 0)` cache poisoning.
  static void renderBridge3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double widthPx,
    required double heightPx,
    required double visualTime,
  }) {
    if (widthPx <= 0.5 || heightPx <= 0.5) return;
    final aspect = (heightPx / widthPx).clamp(0.12, 2.0);
    final aspectQ = (aspect * 32.0).round().clamp(4, 63);
    const refW = _refBridgeWidthPx;
    final refH = aspectQ == 14 ? _refBridgeHeightPx : refW * (aspectQ / 32.0);
    final sx = widthPx / refW;
    final sy = heightPx / refH;
    final animQ = ((visualTime * 4.0).floor()) & 7;
    final packedKey = Iso3D.packModelKey(
      specCode: 950,
      radiusPx: 322,
      yawQ: aspectQ & 31,
      turretQ: (aspectQ >> 5) & 31,
      animQ: animQ,
    );
    if (Iso3D.drawCachedScaledHit3D(canvas, packedKey, cx, cy, sx, sy)) return;

    final cycleRad = (animQ / 8.0) * (2.0 * math.pi);
    Iso3D.recordAndDrawScaledModel3D(
      canvas,
      cx: cx,
      cy: cy,
      sx: sx,
      sy: sy,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) => _recordBridge3DAtOrigin(
        mc,
        widthPx: refW,
        heightPx: refH,
        cycleRad: cycleRad,
      ),
    );
  }

  static void _recordBridge3DAtOrigin(
    Canvas canvas, {
    required double widthPx,
    required double heightPx,
    required double cycleRad,
  }) {
    const cx = 0.0;
    const cy = 0.0;
    final pulse = 0.55 + 0.45 * math.sin(cycleRad);

    // 1. Deep water shadow & twin submerged titanium bridge piers (`ambientes_do_mapa.jpg`)
    final shadowRect = Rect.fromCenter(
      center: const Offset(cx + 4, cy + 8),
      width: widthPx * 1.04,
      height: heightPx * 1.08,
    );
    Iso3D.fillPaint.color = const Color(0x72020810);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shadowRect, const Radius.circular(12)),
      Iso3D.fillPaint,
    );

    for (final pierSide in const <double>[-0.27, 0.27]) {
      final px = cx + widthPx * pierSide;
      final py = cy + heightPx * 0.50;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(px, py + 5.5),
          width: widthPx * 0.14,
          height: heightPx * 0.22,
        ),
        Iso3D.withAlpha(const Color(0xFF00E5FF), 0.34 + 0.18 * pulse),
        1.3,
      );
      final pierRect = Rect.fromCenter(
        center: Offset(px, py + 1.5),
        width: widthPx * 0.09,
        height: heightPx * 0.24,
      );
      Iso3D.fillPaint.color = const Color(0xFF0F172A);
      canvas.drawRRect(
        RRect.fromRectAndRadius(pierRect, const Radius.circular(3)),
        Iso3D.fillPaint,
      );
      Iso3D.drawLineButt(
        canvas,
        Offset(pierRect.left + 1.5, pierRect.top + 1),
        Offset(pierRect.left + 1.5, pierRect.bottom - 1),
        const Color(0xFF475569),
        1.2,
      );
    }

    final deckRect = Rect.fromCenter(
      center: Offset.zero,
      width: widthPx,
      height: heightPx,
    );

    // 2. Stepped metallic approach stairways/ramps at West & East bridgeheads (`ambientes_do_mapa.jpg`)
    final rampW = (widthPx * 0.085).clamp(6.0, 26.0);
    for (final isWest in const <bool>[true, false]) {
      final rx0 = isWest ? (deckRect.left - rampW) : deckRect.right;
      final rampRect = Rect.fromLTWH(
        rx0,
        deckRect.top + heightPx * 0.10,
        rampW,
        heightPx * 0.80,
      );
      Iso3D.fillPaint.color = const Color(0xFF334155);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rampRect, const Radius.circular(3)),
        Iso3D.fillPaint,
      );
      for (var step = 1; step <= 4; step++) {
        final sx = rampRect.left + (rampRect.width * step) / 5.0;
        Iso3D.drawLineButt(
          canvas,
          Offset(sx, rampRect.top + 1.5),
          Offset(sx, rampRect.bottom - 1.5),
          const Color(0xAA0F172A),
          1.2,
        );
        Iso3D.drawLineButt(
          canvas,
          Offset(sx + 0.9, rampRect.top + 1.5),
          Offset(sx + 0.9, rampRect.bottom - 1.5),
          const Color(0x66CBD5E1),
          0.9,
        );
      }
    }

    // 3. Extruded heavy steel-amber bridge girder wall (`ambientes_do_mapa.jpg`)
    final sideWall = Rect.fromLTRB(
      deckRect.left,
      deckRect.bottom - 4,
      deckRect.right,
      deckRect.bottom + 7,
    );
    Iso3D.fillPaint.color = const Color(0xFF1E293B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sideWall, const Radius.circular(6)),
      Iso3D.fillPaint,
    );
    Iso3D.drawLineButt(
      canvas,
      Offset(deckRect.left + 4, deckRect.bottom + 3.2),
      Offset(deckRect.right - 4, deckRect.bottom + 3.2),
      const Color(0xFFB45309),
      2.2,
    );

    // 4. Main dark-basalt two-lane armored roadway deck (`tijolo_pedra_chao.png` + `ambientes_do_mapa.jpg`)
    Iso3D.fillPaint.color = const Color(0xFF283240);
    canvas.drawRRect(
      RRect.fromRectAndRadius(deckRect, const Radius.circular(7)),
      Iso3D.fillPaint,
    );

    // Twin central tactical lane markings
    for (final laneOff in const <double>[-1.8, 1.8]) {
      Iso3D.drawLineButt(
        canvas,
        Offset(deckRect.left + 8, cy + laneOff),
        Offset(deckRect.right - 8, cy + laneOff),
        const Color(0x66F59E0B),
        1.0,
      );
    }

    // Segmented transverse 3D deck slabs & beveled joints
    const plankCount = 14;
    for (var p = 1; p < plankCount; p++) {
      final x = deckRect.left + (deckRect.width * p) / plankCount;
      Iso3D.drawLineButt(
        canvas,
        Offset(x, deckRect.top + 4),
        Offset(x, deckRect.bottom - 4),
        const Color(0x990F172A),
        1.5,
      );
      Iso3D.drawLineButt(
        canvas,
        Offset(x + 1.3, deckRect.top + 4),
        Offset(x + 1.3, deckRect.bottom - 4),
        const Color(0x3694A3B8),
        0.9,
      );
    }

    // 5. Elevated 3D Amber-Gold Armored Parapets + pulsing cyan photon strips (`ambientes_do_mapa.jpg`)
    final guideCol =
        Iso3D.withAlpha(const Color(0xFF00E5FF), 0.40 + 0.35 * pulse);
    for (final railY in <double>[deckRect.top + 2.6, deckRect.bottom - 2.6]) {
      // Dark parapet base shadow
      Iso3D.drawLineRound(
        canvas,
        Offset(deckRect.left + 3, railY + 1.2),
        Offset(deckRect.right - 3, railY + 1.2),
        const Color(0xFF78350F),
        4.0,
      );
      // Amber-bronze armored parapet body
      Iso3D.drawLineRound(
        canvas,
        Offset(deckRect.left + 3, railY - 1.4),
        Offset(deckRect.right - 3, railY - 1.4),
        const Color(0xFFD97706),
        3.2,
      );
      // Sunlit golden top bevel
      Iso3D.drawLineRound(
        canvas,
        Offset(deckRect.left + 5, railY - 2.4),
        Offset(deckRect.right - 5, railY - 2.4),
        const Color(0xFFFACC15),
        1.2,
      );
      // Inner photonic guide filament
      Iso3D.drawLineButt(
        canvas,
        Offset(deckRect.left + 8, railY + 0.6),
        Offset(deckRect.right - 8, railY + 0.6),
        guideCol,
        1.4,
      );
    }

    // 6. Four vertical illuminated bridgehead beacon pylons (`ambientes_do_mapa.jpg`)
    final pylonH = (heightPx * 0.22).clamp(6.0, 16.0);
    for (final px in <double>[deckRect.left + 5.0, deckRect.right - 5.0]) {
      for (final py in <double>[deckRect.top + 2.4, deckRect.bottom - 2.4]) {
        Iso3D.drawLineRound(
          canvas,
          Offset(px, py),
          Offset(px, py - pylonH),
          const Color(0xFF1E293B),
          3.0,
        );
        Iso3D.drawLineRound(
          canvas,
          Offset(px, py - pylonH * 0.35),
          Offset(px, py - pylonH),
          const Color(0xFFFEF08A),
          1.7,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(px, py - pylonH),
          1.8,
          Colors.white,
        );
      }
    }
  }

  /// Renders neutral 3D Earth 3021 environment landmarks & obstacles.
  static void renderNeutralObject3D(
    Canvas canvas, {
    required String specId,
    required double cx,
    required double cy,
    required double radius,
    required double visualTime,
  }) {
    if (radius <= 0.05) return;
    // Cap recorded display-list radius at 180px so Sanctuary holo-grids (`r * 1.62 = 291.6px`)
    // remain strictly inside `Iso3D._modelRecordBounds` (`±512px`), scaling cleanly above 180px.
    final radiusPx = radius.round().clamp(4, 180);
    final scale = radius > 180.0 ? (radius / radiusPx) : 1.0;
    final spatialPhase = ((cx * 0.05 + cy * 0.05).round()) & 3;
    // Staggered fractional phase prevents synchronized cache rebuilds across the map
    final animQ = specId == 'obs_habitat_dome_3021'
        ? 0
        : (((visualTime * 6.0 + spatialPhase * 4.25).floor()) & 15);
    final packedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(specId),
      radiusPx: radiusPx,
      animQ: animQ,
    );
    if (Iso3D.drawCachedScaledHit3D(canvas, packedKey, cx, cy, scale, scale)) {
      return;
    }

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    Iso3D.recordAndDrawScaledModel3D(
      canvas,
      cx: cx,
      cy: cy,
      sx: scale,
      sy: scale,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) => _recordNeutralObject3DAtOrigin(
        mc,
        specId: specId,
        radius: radiusPx.toDouble(),
        visualTime: cycleRad,
      ),
    );
  }

  static void _recordNeutralObject3DAtOrigin(
    Canvas canvas, {
    required String specId,
    required double radius,
    required double visualTime,
  }) {
    const cx = 0.0;
    const cy = 0.0;
    switch (specId) {
      case 'res_terravein_node':
        _renderCrystalSocket3D(canvas, cx, cy, radius, visualTime);

      case 'obs_crystal_water':
        // Sculpted 3D rocky shoreline basin + reflective hyper-crystalline water (`outlive-02.webp`)
        final ripple = 1.0 + 0.035 * math.sin(visualTime * 1.0);
        final outerBasin = Rect.fromCenter(
          center: Offset(cx, cy),
          width: radius * 2.65,
          height: radius * 2.10,
        );
        // Dark rocky cliff rim at top (submerged embankment illusion)
        Iso3D.fillOval(canvas, outerBasin.inflate(2.5), const Color(0xFF1E293B));
        Iso3D.fillOval(
          canvas,
          outerBasin.translate(0, 2.5),
          const Color(0xFF0369A1),
        );
        final rx = radius * 1.21 * ripple;
        final ry = radius * 0.95 * ripple;
        if (rx > 0.1 && ry > 0.1) {
          canvas.save();
          canvas.translate(cx, cy + 1.0);
          canvas.scale(rx, ry);
          Iso3D.shaderPaint.shader = _unitWaterShader;
          canvas.drawCircle(Offset.zero, 1.0, Iso3D.shaderPaint);
          canvas.restore();
        }
        // Specular sunlight shimmer
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx - radius * 0.32, cy - radius * 0.22),
            width: radius * 0.85,
            height: radius * 0.36,
          ),
          const Color(0x88E0F2FE),
        );

      case 'obs_techno_tree':
        final sway = math.sin(visualTime * 1.0) * 1.8;
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: cx,
          cy: cy,
          width: radius * 2.2,
          depth: radius * 2.0,
          altitudeZ: 3.0,
        );
        // 3D fluted trunk rising in +Z
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: cx,
          cy: cy + 2,
          radiusBottom: radius * 0.32,
          radiusTop: radius * 0.20,
          zBottom: 0,
          zTop: radius * 0.95,
          waistScale: 0.85,
          bodyColor: const Color(0xFF4B3621),
          bandColor: const Color(0xFF10B981),
        );
        // 3-tier volumetric emerald canopy domes
        Iso3D.drawDome3D(
          canvas,
          cx: cx + sway * 0.4,
          cy: cy,
          zBase: radius * 0.62,
          radius: radius * 0.98,
          fullSphere: true,
          domeColor: const Color(0xFF047857),
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx - radius * 0.28 + sway * 0.7,
          cy: cy - 1,
          zBase: radius * 1.05,
          radius: radius * 0.68,
          fullSphere: true,
          domeColor: const Color(0xFF10B981),
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx + radius * 0.25 + sway * 0.8,
          cy: cy + 1,
          zBase: radius * 1.18,
          radius: radius * 0.58,
          fullSphere: true,
          domeColor: const Color(0xFF34D399),
        );
        // Glowing techno-botanical photon buds
        Iso3D.fillCircle(
          canvas,
          Offset(cx - radius * 0.30 + sway, cy - radius * 1.35),
          2.2,
          const Color(0xFF67F3FF),
        );
        Iso3D.fillCircle(
          canvas,
          Offset(cx + radius * 0.26 + sway, cy - radius * 1.15),
          2.0,
          const Color(0xFFFDE047),
        );

      case 'obs_habitat_dome_3021':
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: cx,
          cy: cy,
          width: radius * 2.45,
          depth: radius * 2.30,
        );
        // Octagonal pearl-titanium terrace foundation (`ambientes_do_mapa.jpg`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: radius * 1.12,
          radiusTop: radius * 0.98,
          zBottom: 0,
          zTop: radius * 0.38,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF334155),
          roofColor: const Color(0xFFCBD5E1),
          rimColor: const Color(0xFF38BDF8),
        );
        // Stepped metallic residential stairway leading down at front (+Y) (`ambientes_do_mapa.jpg`)
        final stairTopY = cy + radius * 0.72 * Iso3D.tiltY;
        final stairBotY = cy + radius * 1.38 * Iso3D.tiltY;
        final stairHalfW = radius * 0.28;
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx - stairHalfW * 0.85, stairTopY)
          ..lineTo(cx + stairHalfW * 0.85, stairTopY)
          ..lineTo(cx + stairHalfW * 1.08, stairBotY)
          ..lineTo(cx - stairHalfW * 1.08, stairBotY)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF475569));
        for (var st = 1; st <= 3; st++) {
          final sy = stairTopY + (stairBotY - stairTopY) * (st / 4.0);
          Iso3D.drawLineButt(
            canvas,
            Offset(cx - stairHalfW * 0.92, sy),
            Offset(cx + stairHalfW * 0.92, sy),
            const Color(0xAA0F172A),
            1.0,
          );
        }
        // Warm amber-gold residential window ports (`Protocolo Véspera` — lights left on!)
        for (final wa in const <double>[0.45, 1.15, 1.99, 2.69]) {
          final wx = cx + math.cos(wa) * radius * 0.92;
          final wy =
              cy + math.sin(wa) * radius * 0.92 * Iso3D.tiltY - radius * 0.18 * Iso3D.zScale;
          Iso3D.fillCircle(canvas, Offset(wx, wy), 1.6, const Color(0xFFFDE047));
        }
        // Geodesic pearl-glass solar dome + golden skylight collar + structural ribs
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: radius * 0.38,
          radius: radius * 0.78,
          domeColor: const Color(0xFFD8E6F3),
          collarColor: const Color(0xFFFACC15),
        );
        final domeBaseY = cy - radius * 0.38 * Iso3D.zScale;
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, domeBaseY),
            width: radius * 0.86,
            height: radius * 1.48,
          ),
          math.pi,
          math.pi,
          const Color(0x66334155),
          1.1,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, domeBaseY - radius * 0.42),
            width: radius * 1.12,
            height: radius * 0.34,
          ),
          const Color(0x55334155),
          1.0,
        );

      case 'obs_tech_arch_3021':
      default:
        final pulse = 0.65 + 0.35 * math.sin(visualTime * 2.0);
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: cx,
          cy: cy,
          width: radius * 2.4,
          depth: radius * 1.9,
        );
        // Twin 3D sloped quantum pylons connected by high resonance arch
        for (final side in const <double>[-0.62, 0.62]) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: _iso45 * 0.4,
            bx: side * radius,
            by: 0,
            zBottom: 0,
            zTop: radius * 1.35,
            halfLenX: radius * 0.26,
            halfWidY: radius * 0.28,
            topTaper: 0.68,
            baseColor: const Color(0xFF334155),
            topColor: const Color(0xFF94A3B8),
            rimColor: const Color(0xFF00E5FF),
          );
        }
        final archTopY = cy - radius * 1.35 * Iso3D.zScale;
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, archTopY + radius * 0.15),
            width: radius * 1.45,
            height: radius * 0.95,
          ),
          math.pi,
          math.pi,
          Iso3D.withAlpha(const Color(0xFF00E5FF), pulse),
          3.2,
        );
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: radius * 0.95,
          radius: radius * 0.28,
          halfHeight: radius * 0.38,
          spinAngle: visualTime * 0.5,
          primary: const Color(0xFFFACC15),
          accent: const Color(0xFF00E5FF),
        );
    }
  }

  static void _renderCrystalSocket3D(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    double visualTime,
  ) {
    final pulse = 0.6 + 0.4 * math.sin(visualTime * 2.0);

    // 1. Subtle isometric diamond placement holo-grid around Sanctuary (`ambientes_do_mapa.jpg`)
    final gridCol = Iso3D.withAlpha(const Color(0xFF7DD3FC), 0.16 + 0.08 * pulse);
    final gridSpan = r * 1.62;
    for (var g = -2; g <= 2; g++) {
      final t = g * 0.42 * r;
      final a0 = Offset(cx - gridSpan + t * 0.35, cy + (t - gridSpan * 0.5) * Iso3D.tiltY);
      final a1 = Offset(cx + gridSpan + t * 0.35, cy + (t + gridSpan * 0.5) * Iso3D.tiltY);
      final b0 = Offset(cx - gridSpan - t * 0.35, cy + (t + gridSpan * 0.5) * Iso3D.tiltY);
      final b1 = Offset(cx + gridSpan - t * 0.35, cy + (t - gridSpan * 0.5) * Iso3D.tiltY);
      Iso3D.drawLineButt(canvas, a0, a1, gridCol, 0.8);
      Iso3D.drawLineButt(canvas, b0, b1, gridCol, 0.8);
    }

    // 2. Stepped 12-sided circular dark-titanium Sanctuary Plinth (`ambientes_do_mapa.jpg`)
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.48,
      depth: r * 2.24,
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 12,
      radiusBottom: r * 1.24,
      radiusTop: r * 1.08,
      zBottom: 0,
      zTop: r * 0.16,
      yaw: 0.12,
      wallColor: const Color(0xFF1E293B),
      roofColor: const Color(0xFF334155),
      rimColor: const Color(0xFF64748B),
    );
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 12,
      radiusBottom: r * 0.98,
      radiusTop: r * 0.90,
      zBottom: r * 0.16,
      zTop: r * 0.28,
      yaw: 0.12,
      wallColor: const Color(0xFF0F172A),
      roofColor: const Color(0xFF1E293B),
      rimColor: const Color(0xFF475569),
    );

    final topCenter = Offset(cx, cy - r * 0.28 * Iso3D.zScale);

    // 3. Concentric golden-amber Sanctuary indicator ring + 4 cardinal anchor lugs (`ambientes_do_mapa.jpg`)
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: topCenter,
        width: r * 1.54,
        height: r * 1.54 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(const Color(0xFFF59E0B), 0.78 + 0.20 * pulse),
      1.7,
    );
    for (var m = 0; m < 4; m++) {
      final ma = m * (math.pi * 0.5) + 0.785;
      final lx0 = cx + math.cos(ma) * r * 0.88;
      final ly0 = topCenter.dy + math.sin(ma) * r * 0.88 * Iso3D.tiltY;
      final lx1 = cx + math.cos(ma) * r * 1.16;
      final ly1 = topCenter.dy + math.sin(ma) * r * 1.16 * Iso3D.tiltY;
      Iso3D.drawLineRound(
        canvas,
        Offset(lx0, ly0),
        Offset(lx1, ly1),
        const Color(0xFF94A3B8),
        2.4,
      );
    }

    // 4. Three converging TerraVein current nodes (Cyan, Emerald, Solar Gold)
    const veinCols = <Color>[
      Color(0xFF00E5FF),
      Color(0xFF10B981),
      Color(0xFFFACC15),
    ];
    for (var k = 0; k < 3; k++) {
      final a = visualTime * 1.0 + k * (2 * math.pi / 3);
      final nx = cx + math.cos(a) * r * 0.64;
      final ny = topCenter.dy + math.sin(a) * r * 0.64 * Iso3D.tiltY;
      Iso3D.drawLineButt(
        canvas,
        Offset(nx, ny),
        topCenter,
        Iso3D.withAlpha(veinCols[k], 0.76 * pulse),
        1.8,
      );
      Iso3D.fillCircle(canvas, Offset(nx, ny), 2.3, veinCols[k]);
    }
    // Central glowing socket aperture + vertical zenithal TerraVein light spire (`referencia2.jpg`)
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: topCenter,
        width: r * 0.68,
        height: r * 0.68 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(const Color(0xFF00E5FF), 0.52 * pulse),
    );
    final spireH = r * (1.28 + 0.22 * pulse) * Iso3D.zScale;
    Iso3D.scratchPath
      ..reset()
      ..moveTo(topCenter.dx - r * 0.22, topCenter.dy)
      ..lineTo(topCenter.dx, topCenter.dy - spireH)
      ..lineTo(topCenter.dx + r * 0.22, topCenter.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(const Color(0xFF22D3EE), 0.22 * pulse),
    );
    Iso3D.drawLineRound(
      canvas,
      topCenter,
      Offset(topCenter.dx, topCenter.dy - spireH * 0.82),
      Iso3D.withAlpha(const Color(0xFFA7F3D0), 0.42 * pulse),
      1.6,
    );
    Iso3D.fillCircle(canvas, topCenter, r * 0.16, Colors.white);
  }

  /// Main entry point for all playable Faction 3D Structures:
  /// - `isEnergyCrystal`: 3D Plugged Mana Crystal + Faction Extractor Rig
  /// - `isMainBase`: 3D Multi-Tier Sovereign Citadel
  /// - `rea_*`: 3D Tactical Power Plant / Hangar
  /// - `wep_*`: 3D Stationary Defense Turret with Independent Rotating Head
  static void renderFactionStructure3D(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
    bool underConstruction = false,
    double constructionProgress = 1.0,
    bool isProducing = false,
    double hpRatio = 1.0,
    int seedSlot = 0,
  }) {
    if (underConstruction) {
      _renderConstructionScaffold3D(
        canvas,
        cx: cx,
        cy: cy,
        radius: radius,
        progress: constructionProgress,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
      );
      return;
    }

    if (radius <= 0.05) return;
    final radiusPx = radius.round().clamp(4, 511);
    final lodRadius = radiusPx.toDouble();
    final isTurret =
        !spec.isMainBase && !spec.isEnergyCrystal && !spec.id.startsWith('rea_');
    final yawQ = isTurret
        ? (((turretYaw / (2.0 * math.pi)) * 32.0).round() & 31)
        : 0;
    final slotPhase = seedSlot & 3;
    final animQ =
        ((visualTime * 5.0 + slotPhase * 4.25).floor()) & 15;
    final prodFlag = isProducing ? 1 : 0;
    final dmgQ = hpRatio >= 0.60 ? 0 : (hpRatio >= 0.30 ? 1 : 2);

    final packedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(spec.id),
      radiusPx: radiusPx,
      yawQ: yawQ,
      animQ: animQ,
      flags: prodFlag,
      dmgQ: dmgQ,
      slotPhase: slotPhase,
      paletteCode: Iso3D.internPalette(faction.index, primary, accent),
    );
    if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) return;

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    final qHpRatio = dmgQ == 0 ? 1.0 : (dmgQ == 1 ? 0.45 : 0.15);
    final qTurretYaw = isTurret ? (yawQ * 2.0 * math.pi / 32.0) : turretYaw;

    Iso3D.recordAndDrawModel3D(
      canvas,
      cx: cx,
      cy: cy,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) {
        if (spec.isEnergyCrystal) {
          _renderPluggedManaCrystal3D(
            mc,
            faction: faction,
            cx: 0.0,
            cy: 0.0,
            r: lodRadius,
            primary: primary,
            accent: accent,
            visualTime: cycleRad,
          );
          Iso3D.drawBattleDamage3D(
            mc,
            cx: 0.0,
            cy: 0.0,
            zRoof: lodRadius * 1.1,
            radius: lodRadius * 0.8,
            hpRatio: qHpRatio,
            visualTime: cycleRad,
            seedSlot: slotPhase,
          );
          return;
        }

        final animTime = isProducing ? cycleRad * 2.0 : cycleRad;
        if (spec.isMainBase) {
          _renderMainCitadel3D(
            mc,
            faction: faction,
            cx: 0.0,
            cy: 0.0,
            r: lodRadius,
            primary: primary,
            accent: accent,
            visualTime: animTime,
          );
        } else if (spec.id.startsWith('rea_')) {
          _renderReactorHangar3D(
            mc,
            faction: faction,
            cx: 0.0,
            cy: 0.0,
            r: lodRadius,
            primary: primary,
            accent: accent,
            visualTime: animTime,
          );
        } else {
          _renderTacticalTurret3D(
            mc,
            faction: faction,
            cx: 0.0,
            cy: 0.0,
            r: lodRadius,
            turretYaw: qTurretYaw,
            primary: primary,
            accent: accent,
            visualTime: animTime,
          );
        }

        if (isProducing) {
          _renderActiveProductionBeacons3D(
            mc,
            cx: 0.0,
            cy: 0.0,
            radius: lodRadius,
            zRoof: lodRadius * (spec.isMainBase ? 1.05 : 0.72),
            primary: primary,
            accent: accent,
            visualTime: cycleRad,
          );
        }

        Iso3D.drawBattleDamage3D(
          mc,
          cx: 0.0,
          cy: 0.0,
          zRoof: lodRadius * (spec.isMainBase ? 1.05 : 0.85),
          radius: lodRadius,
          hpRatio: qHpRatio,
          visualTime: cycleRad,
          seedSlot: slotPhase,
        );
      },
    );
  }

  /// Renders pulsing 3D status beacons, energized launch-bay glow, and rotating
  /// telemetry strobes when a Citadel or Power-Hangar is actively fabricating troops.
  static void _renderActiveProductionBeacons3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double zRoof,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final pulse = 0.55 + 0.45 * math.sin(visualTime * 2.0);
    // Energized front deployment ramp / bay aperture glow
    final bayCenter =
        Offset(cx + radius * 0.56, cy + radius * 0.36 * Iso3D.tiltY);
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: bayCenter,
        width: radius * 0.62,
        height: radius * 0.36,
      ),
      Iso3D.withAlpha(accent, 0.28 + 0.34 * pulse),
    );
    // 4 pulsing cardinal status lights around upper deck
    final dimCol = Iso3D.withAlpha(primary, 0.65);
    for (var k = 0; k < 4; k++) {
      final a = visualTime * 1.0 + k * (math.pi * 0.5);
      final lx = cx + math.cos(a) * radius * 0.82;
      final ly = cy +
          math.sin(a) * radius * 0.82 * Iso3D.tiltY -
          zRoof * 0.52 * Iso3D.zScale;
      final lit = (((visualTime / (2.0 * math.pi)) * 4.0 + k).floor()).isEven;
      Iso3D.fillCircle(
        canvas,
        Offset(lx, ly),
        lit ? 2.6 : 1.6,
        lit ? accent : dimCol,
      );
    }
  }

  static void _renderConstructionScaffold3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double radius,
    required double progress,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final pct = progress.clamp(0.08, 1.0);
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: radius * 2.1,
      depth: radius * 2.0,
    );
    // Solid foundation slab
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 8,
      radiusBottom: radius * 1.02,
      radiusTop: radius * 0.96,
      zBottom: 0,
      zTop: radius * 0.18,
      yaw: _iso45 * 0.5,
      wallColor: const Color(0xFF1E293B),
      roofColor: const Color(0xFF0F172A),
      rimColor: const Color(0xFF10B981),
    );
    // Rising 3D holographic core proportional to construction completion
    final maxZ = radius * 1.15;
    final curZ = maxZ * pct;
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: _iso45,
      zBottom: radius * 0.18,
      zTop: radius * 0.18 + curZ,
      halfLenX: radius * 0.62,
      halfWidY: radius * 0.62,
      topTaper: 0.85,
      baseColor: Iso3D.withAlpha(primary, 0.42),
      topColor: Iso3D.withAlpha(accent, 0.55),
      rimColor: const Color(0xFF10B981),
    );
    // 4 vertical laser scaffold pylons
    for (var k = 0; k < 4; k++) {
      final a = _iso45 + k * (math.pi * 0.5);
      final px = cx + math.cos(a) * radius * 0.85;
      final py = cy + math.sin(a) * radius * 0.85 * Iso3D.tiltY;
      Iso3D.drawLineButt(
        canvas,
        Offset(px, py),
        Offset(px, py - (maxZ + 4) * Iso3D.zScale),
        const Color(0xAA10B981),
        1.6,
      );
    }
    // Scanning laser ring at current build height
    final scanY = cy - (radius * 0.18 + curZ) * Iso3D.zScale;
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx, scanY),
        width: radius * 1.75,
        height: radius * 1.75 * Iso3D.tiltY,
      ),
      const Color(0xFF6EE7B7),
      1.8,
    );
  }

  /// 6 Faction-Exclusive 3D Mana Crystal Rigs (`images.jpg`, `ol4.jpg`, `outlive2.jpg`).
  static void _renderPluggedManaCrystal3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.1,
      depth: r * 2.0,
    );
    final hoverZ = math.sin(visualTime * 2.0) * 2.2;

    switch (faction) {
      case FactionId.solarHuman:
        // `str_crystal_solar` — Cristal Solar Helioprisma: 3 radial conduits coupled
        // to the Blue-Cyan, Emerald-Green & Solar-Gold TerraVein currents + hexagonal
        // pearl-platinum collar + spinning collector ring + levitating solar crystal with voltaic sparks!
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final a = -math.pi / 2 + k * (2 * math.pi / 3);
          final ex = cx + math.cos(a) * r * 1.28;
          final ey = cy + math.sin(a) * r * 1.28 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(ex, ey),
            const Color(0xFFE2E8F0),
            3.2,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(ex, ey),
            Iso3D.withAlpha(veinCols[k], 0.85),
            1.5,
          );
          Iso3D.fillCircle(canvas, Offset(ex, ey), 3.1, veinCols[k]);
          Iso3D.fillCircle(canvas, Offset(ex, ey), 1.4, Colors.white);
        }
        // Hexagonal pearl-platinum socket collar
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.74,
          radiusTop: r * 0.54,
          zBottom: 0,
          zTop: r * 0.36,
          wallColor: const Color(0xFFE2E8F0),
          roofColor: const Color(0xFFF8FAFC),
          rimColor: accent,
        );
        // Spinning golden-cyan collector ring + voltaic sparks to levitating crystal
        final ringZ = r * 0.68 + hoverZ * 0.45;
        final ringY = cy - ringZ * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, ringY),
            width: r * 1.44,
            height: r * 1.44 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(accent, 0.86),
          1.7,
        );
        final crystalZ = r * 1.04 + hoverZ;
        final crystalCenter = Offset(cx, cy - crystalZ * Iso3D.zScale);
        for (var k = 0; k < 3; k++) {
          final ra = visualTime + k * (2.0 * math.pi / 3.0);
          final rx = cx + math.cos(ra) * r * 0.72;
          final ry = ringY + math.sin(ra) * r * 0.72 * Iso3D.tiltY;
          final nodePt = Offset(rx, ry);
          Iso3D.fillCircle(
            canvas,
            nodePt,
            2.1,
            k.isEven ? primary : accent,
          );
          Iso3D.drawLineRound(
            canvas,
            nodePt,
            crystalCenter,
            Iso3D.withAlpha(k.isEven ? primary : const Color(0xFFFEF08A), 0.72),
            1.1,
          );
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.58,
          halfHeight: r * 0.76,
          spinAngle: visualTime * 0.5,
          primary: primary,
          accent: accent,
        );

      case FactionId.axiomMachine:
        // `str_crystal_axiom` — Cristal Quântico Tesseract: 3 radial conduits coupled to the
        // Blue-Cyan, Emerald-Green & Solar-Gold TerraVeins + 4 dark-titanium `X` mechanical claws (`ol4.jpg`)
        // + gyroscopic collector ring + levitating 4D Tesseract Hypercube (outer cube + counter-rotating inner octahedron + voltaic arcs)!
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final va = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
          final vx = cx + math.cos(va) * r * 1.28;
          final vy = cy + math.sin(va) * r * 1.28 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            const Color(0xFF1E293B),
            3.4,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            Iso3D.withAlpha(veinCols[k], 0.88),
            1.6,
          );
          Iso3D.fillCircle(canvas, Offset(vx, vy), 3.1, const Color(0xFFCBD5E1));
          Iso3D.fillCircle(canvas, Offset(vx, vy), 1.5, veinCols[k]);
        }

        // Octagonal abyssal-titanium sub-crustal socket collar
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.74,
          radiusTop: r * 0.56,
          zBottom: 0,
          zTop: r * 0.24,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF0F172A),
          roofColor: const Color(0xFF1E293B),
          rimColor: primary,
        );

        // 4 X-shaped dark-titanium mechanical claws (`ol4.jpg`) sorted North -> South (`k = 2, 3, 1, 0`)
        for (final k in const <int>[2, 3, 1, 0]) {
          final a = _iso45 + k * (math.pi * 0.5);
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: a,
            bx: r * 0.64,
            by: 0,
            zBottom: 0,
            zTop: r * 0.30,
            halfLenX: r * 0.42,
            halfWidY: r * 0.17,
            topTaper: 0.82,
            baseColor: const Color(0xFF1E293B),
            topColor: const Color(0xFF475569),
            rimColor: primary,
          );
          final clawHip = Offset(
            cx + math.cos(a) * r * 0.86,
            cy + math.sin(a) * r * 0.86 * Iso3D.tiltY - r * 0.28 * Iso3D.zScale,
          );
          final clawTip = Offset(
            cx + math.cos(a) * r * 0.50,
            cy +
                math.sin(a) * r * 0.50 * Iso3D.tiltY -
                (r * 0.74 + hoverZ * 0.4) * Iso3D.zScale,
          );
          Iso3D.drawLineRound(
            canvas,
            clawHip,
            clawTip,
            const Color(0xFFCBD5E1),
            2.2,
          );
          Iso3D.fillCircle(canvas, clawTip, 1.8, const Color(0xFF67E8F9));
        }

        // Gyroscopic collector ring
        final ringCenter = Offset(
          cx,
          cy - (r * 0.78 + hoverZ * 0.65) * Iso3D.zScale,
        );
        canvas.save();
        canvas.translate(ringCenter.dx, ringCenter.dy);
        canvas.rotate(math.sin(visualTime * 0.5) * 0.24);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.38,
            height: r * 1.38 * Iso3D.tiltY * 0.72,
          ),
          Iso3D.withAlpha(primary, 0.88),
          1.6,
        );
        canvas.restore();

        // Levitating 4D Tesseract Hypercube: outer metallic-cyan cube + counter-rotating inner quantum octahedron + voltaic arcs!
        final zCubeBot = r * 0.56 + hoverZ;
        final zCubeTop = r * 1.34 + hoverZ;
        final zCubeMid = (zCubeBot + zCubeTop) * 0.5;
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: visualTime * 0.5,
          zBottom: zCubeBot,
          zTop: zCubeTop,
          halfLenX: r * 0.44,
          halfWidY: r * 0.44,
          baseColor: Iso3D.withAlpha(primary, 0.52),
          topColor: Iso3D.withAlpha(Colors.white, 0.68),
          rimColor: accent,
        );
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: zCubeMid,
          radius: r * 0.28,
          halfHeight: r * 0.34,
          spinAngle: -visualTime * 1.0,
          primary: const Color(0xFF67E8F9),
          accent: Colors.white,
        );
        // Cyan-white voltaic hypercube arcs
        final tesseractCenter = Offset(cx, cy - zCubeMid * Iso3D.zScale);
        for (var v = 0; v < 3; v++) {
          final va = visualTime * 1.5 + v * (2.0 * math.pi / 3.0);
          final arcEnd = Offset(
            tesseractCenter.dx + math.cos(va) * r * 0.64,
            tesseractCenter.dy + math.sin(va) * r * 0.64 * Iso3D.tiltY,
          );
          final arcMid = Offset(
            (tesseractCenter.dx + arcEnd.dx) * 0.5 + math.sin(va * 2.0) * 2.4,
            (tesseractCenter.dy + arcEnd.dy) * 0.5 - 2.6,
          );
          Iso3D.drawLineRound(
            canvas,
            tesseractCenter,
            arcMid,
            const Color(0xFF67E8F9),
            1.3,
          );
          Iso3D.drawLineRound(canvas, arcMid, arcEnd, Colors.white, 1.0);
        }

      case FactionId.chromeCyborg:
        // `str_crystal_cyborg` — Cristal Termo-Cromo Rubro: 3 armored conduits coupled to the
        // Blue-Cyan, Emerald-Green & Solar-Gold TerraVeins, octagonal dark-titanium turbine base,
        // 4 Y-sorted articulated hydraulic claws/pistons, crimson-amber inductor ring & levitating crystal!
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final va = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
          final vx = cx + math.cos(va) * r * 1.26;
          final vy = cy + math.sin(va) * r * 1.26 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            const Color(0xFF3F3F46),
            3.4,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            Iso3D.withAlpha(veinCols[k], 0.85),
            1.5,
          );
          Iso3D.fillCircle(canvas, Offset(vx, vy), 3.0, const Color(0xFFCBD5E1));
          Iso3D.fillCircle(canvas, Offset(vx, vy), 1.5, veinCols[k]);
        }

        void drawHydraulicClaw(double clawAng) {
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: clawAng,
            hipLx: r * 0.36,
            hipLy: 0,
            hipLz: r * 0.44,
            footLx: r * 1.08,
            footLy: 0,
            kneeLiftZ: r * 0.22,
            femurColor: const Color(0xFFCBD5E1),
            tibiaColor: const Color(0xFF27272A),
            jointGlow: accent,
            thickness: 2.8,
          );
        }

        // 1. Northern hydraulic pistons (`sin(a) < 0`, behind turbine base)
        for (var k = 0; k < 4; k++) {
          final a = _iso45 + k * (math.pi * 0.5);
          if (math.sin(a) < 0.0) drawHydraulicClaw(a);
        }

        // 2. Heavy octagonal dark-titanium & brushed-chrome thermal turbine base
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.68,
          zBottom: 0,
          zTop: r * 0.42,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFCBD5E1),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy - r * 0.42 * Iso3D.zScale),
            width: r * 0.76,
            height: r * 0.76 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(accent, 0.78),
        );

        // 3. Southern hydraulic pistons (`sin(a) >= 0`, in front of turbine base)
        for (var k = 0; k < 4; k++) {
          final a = _iso45 + k * (math.pi * 0.5);
          if (math.sin(a) >= 0.0) drawHydraulicClaw(a);
        }

        // 4. Crimson-amber thermal inductor ring + voltaic arcs + Multifaceted Thermo-Chrome Crystal
        final ringZ = r * 0.68 + hoverZ * 0.45;
        final ringY = cy - ringZ * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, ringY),
            width: r * 1.46,
            height: r * 1.46 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(accent, 0.88),
          1.8,
        );
        final crystalZ = r * 1.06 + hoverZ;
        final crystalCenter = Offset(cx, cy - crystalZ * Iso3D.zScale);
        for (var k = 0; k < 3; k++) {
          final ra = -visualTime + k * (2.0 * math.pi / 3.0);
          final rx = cx + math.cos(ra) * r * 0.73;
          final ry = ringY + math.sin(ra) * r * 0.73 * Iso3D.tiltY;
          final nodePt = Offset(rx, ry);
          Iso3D.drawLineRound(
            canvas,
            nodePt,
            crystalCenter,
            Iso3D.withAlpha(
              k.isEven ? primary : const Color(0xFFFEF08A),
              0.78,
            ),
            1.2,
          );
          Iso3D.fillCircle(
            canvas,
            nodePt,
            2.2,
            k.isEven ? const Color(0xFFE2E8F0) : accent,
          );
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.58,
          halfHeight: r * 0.78,
          spinAngle: -visualTime * 0.5,
          primary: primary,
          accent: accent,
        );

      case FactionId.astralAlien:
        // `str_crystal_alien` — Cristal Astral de Quasar: 3 TerraVein transmutation conduits,
        // `Y`-sorted Nova Veyr tripod anchoring claws (`outlive2.jpg`), obsidian-chrome collar,
        // levitating multifaceted violet-cyan Quasar bipyramid, orbiting shards & voltaic warp arcs!
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final va = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
          final vx = cx + math.cos(va) * r * 1.24;
          final vy = cy + math.sin(va) * r * 1.24 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            _veyrIndigo,
            3.0,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            Iso3D.withAlpha(veinCols[k], 0.80),
            1.4,
          );
          Iso3D.fillCircle(canvas, Offset(vx, vy), 2.8, _veyrMagenta);
          Iso3D.fillCircle(canvas, Offset(vx, vy), 1.3, veinCols[k]);
        }

        void drawAnchorClaw(double clawAng) {
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: clawAng,
            hipLx: r * 0.30,
            hipLy: 0,
            hipLz: r * 0.52,
            footLx: r * 1.12,
            footLy: 0,
            kneeLiftZ: r * 0.20,
            femurColor: _veyrChrome,
            tibiaColor: _veyrIndigo,
            jointGlow: _veyrMagenta,
            thickness: 2.8,
          );
        }

        // 1. North / rear tripod anchoring claws (`sin(a) < 0`)
        for (var k = 0; k < 3; k++) {
          final a = 0.42 + k * (2.0 * math.pi / 3.0);
          if (math.sin(a) < 0.0) drawAnchorClaw(a);
        }

        // 2. Hexagonal astral obsidian-chrome containment socket collar
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.72,
          radiusTop: r * 0.52,
          zBottom: 0,
          zTop: r * 0.36,
          yaw: 0.42,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrWarpCyan,
        );

        // 3. South / front tripod anchoring claws (`sin(a) >= 0`)
        for (var k = 0; k < 3; k++) {
          final a = 0.42 + k * (2.0 * math.pi / 3.0);
          if (math.sin(a) >= 0.0) drawAnchorClaw(a);
        }

        final crystalZ = r * 1.06 + hoverZ;
        final crystalScreen = Offset(cx, cy - crystalZ * Iso3D.zScale);
        final warpRingY = cy - (r * 0.66 + hoverZ * 0.45) * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, warpRingY),
            width: r * 1.48,
            height: r * 1.48 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(_veyrWarpCyan, 0.82),
          1.6,
        );

        void drawOrbitingShard(int idx) {
          final sa = visualTime + idx * (2.0 * math.pi / 3.0);
          final sx = cx + math.cos(sa) * r * 0.76;
          final sy = crystalScreen.dy +
              math.sin(sa) * r * 0.76 * Iso3D.tiltY +
              math.cos(sa * 2.0) * 1.8;
          final shardPt = Offset(sx, sy);
          Iso3D.drawLineRound(
            canvas,
            shardPt,
            crystalScreen,
            Iso3D.withAlpha(idx.isEven ? _veyrWarpCyan : _veyrMagenta, 0.72),
            1.2,
          );
          Iso3D.drawCrystalOctahedron3D(
            canvas,
            cx: sx,
            cy: sy,
            zCenter: 0,
            radius: r * 0.14,
            halfHeight: r * 0.20,
            spinAngle: -sa,
            primary: idx.isEven ? _veyrWarpCyan : _veyrMagenta,
            accent: _veyrNeutronWhite,
          );
        }

        // Far satellite shards (`sin(sa) < 0`, behind Quasar Crystal)
        for (var k = 0; k < 3; k++) {
          if (math.sin(visualTime + k * (2.0 * math.pi / 3.0)) < 0.0) {
            drawOrbitingShard(k);
          }
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.56,
          halfHeight: r * 0.78,
          spinAngle: visualTime * 0.5,
          primary: primary,
          accent: accent,
        );
        // Near satellite shards (`sin(sa) >= 0`, in front of Quasar Crystal)
        for (var k = 0; k < 3; k++) {
          if (math.sin(visualTime + k * (2.0 * math.pi / 3.0)) >= 0.0) {
            drawOrbitingShard(k);
          }
        }

      case FactionId.gaiaMonster:
        // `str_crystal_gaia` — Cristal Bio-Esmeralda Vivo: 3 radial living roots siphoning
        // Blue-Cyan, Emerald-Green & Solar-Yellow TerraVeins (depth-sorted back/front),
        // chitinous petal calyx, orbiting voltaic spores & levitating multifaceted emerald-lime crystal!
        const veinColors = <Color>[
          _gaiaSynapseCyan,
          _gaiaEmerald,
          _gaiaAmber,
        ];
        void drawLivingRoots(bool frontPass) {
          for (var k = 0; k < 3; k++) {
            final a = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final rx0 = cx + math.cos(a) * r * 1.18;
            final ry0 = cy + math.sin(a) * r * 1.18 * Iso3D.tiltY;
            final rx1 = cx + math.cos(a) * r * 0.54;
            final ry1 = cy +
                math.sin(a) * r * 0.54 * Iso3D.tiltY -
                r * 0.30 * Iso3D.zScale;
            Iso3D.drawLineRound(
              canvas,
              Offset(rx0, ry0),
              Offset(rx1, ry1),
              _gaiaBoneTan,
              3.8,
            );
            Iso3D.drawLineRound(
              canvas,
              Offset(rx0, ry0),
              Offset(rx1, ry1),
              veinColors[k],
              1.5,
            );
          }
        }

        drawLivingRoots(false);

        // Chitinous root-cradle pedestal
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.90,
          radiusTop: r * 0.64,
          zBottom: 0,
          zTop: r * 0.34,
          yaw: _iso45 * 0.5,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaEmerald,
        );

        drawLivingRoots(true);

        void drawCalyxPetals(bool frontPass) {
          for (var k = 0; k < 6; k++) {
            final pa = 0.26 + k * (math.pi / 3.0);
            final isFront = math.sin(pa) >= 0.0;
            if (isFront != frontPass) continue;
            final pBase = Offset(
              cx + math.cos(pa) * r * 0.54,
              cy +
                  math.sin(pa) * r * 0.54 * Iso3D.tiltY -
                  r * 0.32 * Iso3D.zScale,
            );
            final pTip = Offset(
              cx + math.cos(pa) * r * 0.78,
              cy +
                  math.sin(pa) * r * 0.78 * Iso3D.tiltY -
                  r * 0.74 * Iso3D.zScale,
            );
            Iso3D.drawLineRound(canvas, pBase, pTip, _gaiaBoneTan, 2.8);
            Iso3D.drawLineRound(canvas, pBase, pTip, _gaiaIvory, 1.2);
          }
        }

        drawCalyxPetals(false);

        final zCrystal = r * 0.98 + hoverZ;
        final eqY = cy - zCrystal * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, eqY),
            width: r * 1.48,
            height: r * 1.48 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(_gaiaLime, 0.76),
          1.4,
        );
        for (var k = 0; k < 3; k++) {
          final sa = visualTime + k * (2.0 * math.pi / 3.0);
          final sx = cx + math.cos(sa) * r * 0.74;
          final sy = eqY + math.sin(sa) * r * 0.74 * Iso3D.tiltY;
          Iso3D.fillCircle(
            canvas,
            Offset(sx, sy),
            1.8,
            k == 0 ? _gaiaSynapseCyan : _gaiaLime,
          );
        }

        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: zCrystal,
          radius: r * 0.58,
          halfHeight: r * 0.76,
          spinAngle: visualTime * 0.5,
          primary: primary,
          accent: accent,
        );
        // Jagged 2-segment bioelectric discharge arc from crystal facet to active calyx petal
        final arcIdx = ((visualTime * 3.0).floor()) % 6;
        final aa = 0.26 + arcIdx * (math.pi / 3.0);
        final arcStart = Offset(
          cx + math.cos(aa) * r * 0.36,
          eqY + math.sin(aa) * r * 0.36 * Iso3D.tiltY,
        );
        final arcKnee = Offset(
          cx + math.cos(aa + 0.18) * r * 0.58,
          eqY + math.sin(aa + 0.18) * r * 0.58 * Iso3D.tiltY + r * 0.08,
        );
        final arcTip = Offset(
          cx + math.cos(aa) * r * 0.76,
          cy +
              math.sin(aa) * r * 0.76 * Iso3D.tiltY -
              r * 0.72 * Iso3D.zScale,
        );
        Iso3D.drawLineRound(
          canvas,
          arcStart,
          arcKnee,
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.88),
          1.3,
        );
        Iso3D.drawLineRound(
          canvas,
          arcKnee,
          arcTip,
          Iso3D.withAlpha(_gaiaLime, 0.88),
          1.2,
        );

        drawCalyxPetals(true);

      case FactionId.phageVirus:
        // `str_crystal_virus` — Cristal Nanoviral Cápside-Ω: infected sub-crustal socket
        // entangling the 3 TerraVein currents transduced by viral filaments, 6 depth-sorted
        // molecular anchoring claws, orbiting quantum double-helix & levitating capsid crystal!
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final a = -math.pi / 2 + k * (2 * math.pi / 3);
          final ex = cx + math.cos(a) * r * 1.24;
          final ey = cy + math.sin(a) * r * 1.24 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(ex, ey),
            const Color(0xFF31102F),
            3.4,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(ex, ey),
            Iso3D.withAlpha(veinCols[k], 0.85),
            1.6,
          );
          Iso3D.fillCircle(canvas, Offset(ex, ey), 3.0, primary);
          Iso3D.fillCircle(canvas, Offset(ex, ey), 1.4, veinCols[k]);
        }

        void drawAnchorClaw(double ang) {
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ang,
            hipLx: r * 0.44,
            hipLy: 0,
            hipLz: r * 0.36,
            footLx: r * 0.96,
            footLy: 0,
            kneeLiftZ: r * 0.16,
            femurColor: const Color(0xFF4A1D46),
            tibiaColor: accent,
            jointGlow: primary,
            thickness: 2.1,
          );
        }

        // 1. Far-side molecular anchor claws (`sin(ang) < 0`)
        for (var k = 0; k < 6; k++) {
          final ang = 0.25 + k * (math.pi / 3.0);
          if (math.sin(ang) < 0.0) drawAnchorClaw(ang);
        }

        // 2. Infected hexagonal sub-crustal socket collar
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.80,
          radiusTop: r * 0.56,
          zBottom: 0,
          zTop: r * 0.36,
          wallColor: const Color(0xFF31102F),
          roofColor: const Color(0xFF4A1D46),
          rimColor: accent,
        );

        // 3. Levitating Capsid-Ω crystal + orbital double-helix rings & voltaic arcs
        final crystalZ = r * 1.02 + hoverZ;
        final crystalCenter = Offset(cx, cy - crystalZ * Iso3D.zScale);
        for (var ringIdx = 0; ringIdx < 2; ringIdx++) {
          final tilt =
              (ringIdx == 0 ? 0.36 : -0.36) + math.sin(visualTime + ringIdx) * 0.16;
          canvas.save();
          canvas.translate(crystalCenter.dx, crystalCenter.dy);
          canvas.rotate(tilt);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset.zero,
              width: r * 1.44,
              height: r * 1.44 * Iso3D.tiltY * 0.64,
            ),
            Iso3D.withAlpha(
              ringIdx == 0 ? primary : const Color(0xFF4ADE80),
              0.80,
            ),
            1.4,
          );
          canvas.restore();
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.56,
          halfHeight: r * 0.76,
          spinAngle: visualTime,
          primary: primary,
          accent: accent,
        );
        for (var k = 0; k < 3; k++) {
          final va = visualTime + k * (2.0 * math.pi / 3.0);
          final vx = cx + math.cos(va) * r * 0.64;
          final vy =
              (cy - r * 0.36 * Iso3D.zScale) + math.sin(va) * r * 0.64 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(vx, vy),
            crystalCenter,
            Iso3D.withAlpha(k.isEven ? primary : accent, 0.72),
            1.1,
          );
        }

        // 4. Near-side molecular anchor claws (`sin(ang) >= 0`)
        for (var k = 0; k < 6; k++) {
          final ang = 0.25 + k * (math.pi / 3.0);
          if (math.sin(ang) >= 0.0) drawAnchorClaw(ang);
        }

      case FactionId.neutral:
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.80,
          radiusTop: r * 0.58,
          zBottom: 0,
          zTop: r * 0.34,
          wallColor: const Color(0xFF1E293B),
          roofColor: const Color(0xFF334155),
          rimColor: accent,
        );
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: r * 1.0 + hoverZ,
          radius: r * 0.54,
          halfHeight: r * 0.74,
          spinAngle: visualTime,
          primary: primary,
          accent: accent,
        );
    }
  }

  /// 6 Faction-Exclusive 3D Main Citadels (`gameon_nota-outlive25`, `images (1).jpg`, `outlive2.jpg`, `outlive-02.webp`).
  static void _renderMainCitadel3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.55,
      depth: r * 2.40,
    );

    switch (faction) {
      case FactionId.solarHuman:
        // `bas_solar` — Cidadela Noosférica Lumina: 3 stepped octagonal pearl-platinum tiers,
        // 4 diagonal prismatic buttresses, front deployment ramp with golden caution stripes,
        // peripheral synaptic spires, central noospheric dome & twin levitating orbital rings!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.20,
          radiusTop: r * 1.06,
          zBottom: 0,
          zTop: r * 0.34,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFCBD5E1),
          roofColor: const Color(0xFFE2E8F0),
          rimColor: primary,
        );
        // 4 diagonal prismatic buttresses + 4 peripheral synaptic spires
        for (var k = 0; k < 4; k++) {
          final ba = _iso45 + k * (math.pi * 0.5);
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ba,
            bx: r * 0.88,
            by: 0,
            zBottom: 0,
            zTop: r * 0.54,
            halfLenX: r * 0.28,
            halfWidY: r * 0.16,
            topTaper: 0.72,
            baseColor: const Color(0xFFE2E8F0),
            topColor: const Color(0xFFF8FAFC),
            rimColor: accent,
          );
          final spX = cx + math.cos(ba) * r * 0.94;
          final spY = cy + math.sin(ba) * r * 0.94 * Iso3D.tiltY;
          final spBase = Offset(spX, spY - r * 0.54 * Iso3D.zScale);
          final spTip = Offset(spX, spY - r * 0.86 * Iso3D.zScale);
          Iso3D.drawLineRound(canvas, spBase, spTip, accent, 2.0);
          Iso3D.fillCircle(canvas, spTip, 1.9, primary);
        }
        // Tier 2 octagonal terrace
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.74,
          zBottom: r * 0.34,
          zTop: r * 0.68,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFE2E8F0),
          roofColor: const Color(0xFFF8FAFC),
          rimColor: accent,
        );
        // Front deployment ramp with golden alert stripes
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          startX: r * 0.66,
          endX: r * 1.28,
          offsetY: 0,
          halfWidth: r * 0.27,
          zHigh: r * 0.34,
          stripeColor: accent,
        );
        // Tier 3 sanctum crown + central pearl-gold noospheric dome
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.62,
          radiusTop: r * 0.52,
          zBottom: r * 0.68,
          zTop: r * 0.96,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFF8FAFC),
          roofColor: Colors.white,
          rimColor: primary,
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: r * 0.96,
          radius: r * 0.44,
          domeColor: const Color(0xFFF8FAFC),
          collarColor: accent,
        );
        // Twin levitating luminous orbital rings at the apex
        final haloLift = math.sin(visualTime) * 1.2;
        final haloY = cy - (r * 1.44 + haloLift) * Iso3D.zScale;
        canvas.save();
        canvas.translate(cx, haloY);
        canvas.rotate(0.20 * math.sin(visualTime));
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.22,
            height: r * 1.22 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(primary, 0.88),
          2.0,
        );
        canvas.rotate(-0.48);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.92,
            height: r * 0.92 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(accent, 0.90),
          1.6,
        );
        Iso3D.fillCircle(canvas, Offset.zero, 2.5, const Color(0xFFFEF08A));
        canvas.restore();

      case FactionId.axiomMachine:
        // `bas_axiom` — Forja Matricial Omni-Core (`gameon_nota-outlive25`):
        // Stepped hexagonal dark-titanium foundation + twin lateral mirrored-chrome reactor spheres with cyan conduits
        // + monumental Triangular Manta Citadel with cyan wing runes + twin front hazard ramps (`drawHazardRamp3D`)
        // + central Matrioshka dome with orthogonal gyroscopic rings & levitating Tesseract cube at apex!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 1.38,
          radiusTop: r * 1.22,
          zBottom: 0,
          zTop: r * 0.20,
          yaw: math.pi / 6,
          wallColor: const Color(0xFF0F172A),
          roofColor: const Color(0xFF1E293B),
          rimColor: primary,
        );
        // Twin lateral mirrored-chrome reactor spheres + glowing cyan energy conduits
        for (final side in const <double>[-0.90, 0.90]) {
          final sx = cx + side * r;
          final sy = cy - r * 0.18;
          final condStart = Offset(sx, sy - r * 0.34 * Iso3D.zScale);
          final condEnd = Offset(
            cx + side * r * 0.36,
            cy - r * 0.08 - r * 0.48 * Iso3D.zScale,
          );
          Iso3D.drawLineRound(
            canvas,
            condStart,
            condEnd,
            const Color(0xFF334155),
            3.6,
          );
          Iso3D.drawLineButt(
            canvas,
            condStart,
            condEnd,
            const Color(0xFF67E8F9),
            1.6,
          );
          Iso3D.drawDome3D(
            canvas,
            cx: sx,
            cy: sy,
            zBase: r * 0.20,
            radius: r * 0.30,
            fullSphere: true,
            domeColor: const Color(0xFFCBD5E1),
            collarColor: primary,
          );
        }

        // Monumental Triangular Manta Citadel (`gameon_nota-outlive25`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 3,
          radiusBottom: r * 1.34,
          radiusTop: r * 0.92,
          zBottom: r * 0.18,
          zTop: r * 0.66,
          yaw: math.pi * 0.5, // Apex pointing forward-south like Outlive 25!
          stretchX: 1.14,
          wallColor: const Color(0xFF1E293B),
          roofColor: const Color(0xFF334155),
          rimColor: primary,
          rimWidth: 1.7,
        );
        // Glowing cyan geometric Matrioshka runes along the triangular Manta roof wings
        final roofZ = cy - r * 0.66 * Iso3D.zScale;
        for (final side in const <double>[-1.0, 1.0]) {
          final rWing = Offset(
            cx + side * r * 0.72,
            roofZ - r * 0.24 * Iso3D.tiltY,
          );
          final rCenter = Offset(
            cx + side * r * 0.18,
            roofZ + r * 0.38 * Iso3D.tiltY,
          );
          Iso3D.drawLineRound(
            canvas,
            rWing,
            rCenter,
            const Color(0xFF67E8F9),
            1.5,
          );
          Iso3D.fillCircle(canvas, rWing, 1.8, Colors.white);
        }

        // Twin front yellow/black hazard ramps (`gameon_nota-outlive25`)
        for (final ry in const <double>[-0.34, 0.34]) {
          Iso3D.drawHazardRamp3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: math.pi * 0.5,
            startX: r * 0.52,
            endX: r * 1.20,
            offsetY: ry * r,
            halfWidth: r * 0.18,
            zHigh: r * 0.48,
          );
        }

        // Central Matrioshka quantum dome + orthogonal gyroscopic rings + levitating Tesseract cube at apex!
        final domeY = cy - r * 0.08;
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: domeY,
          zBase: r * 0.66,
          radius: r * 0.46,
          domeColor: const Color(0xFF38BDF8),
          collarColor: accent,
        );
        final apexCenter = Offset(cx, domeY - r * 1.28 * Iso3D.zScale);
        for (var ringIdx = 0; ringIdx < 2; ringIdx++) {
          final tilt = (ringIdx == 0 ? 0.46 : -0.46) +
              math.sin(visualTime * 0.5 + ringIdx * 1.4) * 0.22;
          canvas.save();
          canvas.translate(apexCenter.dx, apexCenter.dy);
          canvas.rotate(tilt);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset.zero,
              width: r * 1.06,
              height: r * 1.06 * Iso3D.tiltY * 0.62,
            ),
            Iso3D.withAlpha(
              ringIdx == 0 ? accent : const Color(0xFF67E8F9),
              0.88,
            ),
            1.5,
          );
          canvas.restore();
        }
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: domeY,
          yaw: visualTime,
          zBottom: r * 1.16,
          zTop: r * 1.44,
          halfLenX: r * 0.20,
          halfWidY: r * 0.20,
          baseColor: primary,
          topColor: Colors.white,
          rimColor: accent,
        );

      case FactionId.chromeCyborg:
        // `bas_cyborg` — Bastião Biomecânico Valhala-Prime: multi-level Forge-Citadel
        // (`gameon_nota-outlive25` + `images (1).jpg`) strictly Y-sorted North -> South:
        // 1) Twin northern thermo-industrial smokestacks with crimson rings & smoke/ember plumes;
        // 2) Beveled dark-titanium & brushed-chrome ribbed bastion + crimson Ascension Core;
        // 3) Pressurized synthetic blood sphere with arterial conduits;
        // 4) Incandescent frontal furnace maw + industrial hazard dispatch ramp!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.18,
          radiusTop: r * 1.04,
          zBottom: 0,
          zTop: r * 0.28,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFCBD5E1),
        );

        // 1. North-sector twin tall thermo-industrial smokestacks (`cy - 0.46r` -> `cy - 0.36r`)
        for (final stack in const <(double, double, int)>[
          (-0.24, -0.46, 0),
          (-0.62, -0.36, 1),
        ]) {
          final sx = cx + stack.$1 * r;
          final sy = cy + stack.$2 * r;
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: sx,
            cy: sy,
            radiusBottom: r * 0.19,
            radiusTop: r * 0.14,
            zBottom: r * 0.26,
            zTop: r * 1.42,
            waistScale: 0.90,
            bodyColor: const Color(0xFF52525B),
            bandColor: primary,
            innerCoreColor: accent,
          );
          for (var p = 0; p < 2; p++) {
            final puffPhase =
                ((visualTime / (2.0 * math.pi)) + stack.$3 * 0.45 + p * 0.5) %
                    1.0;
            final puffY =
                sy - (r * 1.44 + puffPhase * r * 0.62) * Iso3D.zScale;
            final puffX = sx + puffPhase * 3.4 + math.sin(visualTime + p) * 1.2;
            final pAlpha =
                ((1.0 - puffPhase) * 0.46 * 255.0).round().clamp(0, 255);
            Iso3D.fillCircle(
              canvas,
              Offset(puffX, puffY),
              2.4 + puffPhase * 3.6,
              Color.fromARGB(pAlpha, 148, 163, 184),
            );
            if (p == 0) {
              Iso3D.fillCircle(
                canvas,
                Offset(sx, sy - (r * 1.42 + puffPhase * r * 0.28) * Iso3D.zScale),
                1.5,
                Iso3D.withAlpha(const Color(0xFFFEF08A), 1.0 - puffPhase),
              );
            }
          }
        }

        // 2. Main beveled ribbed bastion hall (`cy - 0.04r`) + brushed-chrome armor ribs + Ascension Core
        final hallCy = cy - r * 0.04;
        Iso3D.drawBox3D(
          canvas,
          cx: cx - r * 0.06,
          cy: hallCy,
          yaw: _iso45,
          zBottom: r * 0.24,
          zTop: r * 0.78,
          halfLenX: r * 0.84,
          halfWidY: r * 0.78,
          topTaper: 0.86,
          baseColor: const Color(0xFF27272A),
          topColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFE2E8F0),
        );
        for (final ribOff in const <double>[-0.36, 0.0, 0.36]) {
          final ribL = Offset(
            cx - r * 0.52 + ribOff * r * 0.42,
            hallCy + ribOff * r * 0.32 - r * 0.78 * Iso3D.zScale,
          );
          final ribR = Offset(
            cx + r * 0.34 + ribOff * r * 0.42,
            hallCy + ribOff * r * 0.32 - r * 0.78 * Iso3D.zScale,
          );
          Iso3D.drawLineRound(
            canvas,
            ribL,
            ribR,
            const Color(0xFFCBD5E1),
            2.0,
          );
        }
        Iso3D.drawDome3D(
          canvas,
          cx: cx - r * 0.08,
          cy: hallCy,
          zBase: r * 0.78,
          radius: r * 0.36,
          domeColor: primary,
          collarColor: const Color(0xFFE2E8F0),
        );

        // 3. East-flank pressurized synthetic blood sphere (`cy + 0.12r`) + arterial conduits
        final sphereX = cx + r * 0.68;
        final sphereY = cy + r * 0.12;
        final ductStart = Offset(
          cx + r * 0.26,
          hallCy - r * 0.48 * Iso3D.zScale,
        );
        final ductEnd = Offset(
          sphereX - r * 0.14,
          sphereY - r * 0.42 * Iso3D.zScale,
        );
        Iso3D.drawLineRound(
          canvas,
          ductStart,
          ductEnd,
          const Color(0xFFCBD5E1),
          3.6,
        );
        Iso3D.drawLineRound(canvas, ductStart, ductEnd, primary, 1.8);
        Iso3D.drawDome3D(
          canvas,
          cx: sphereX,
          cy: sphereY,
          zBase: r * 0.26,
          radius: r * 0.34,
          fullSphere: true,
          domeColor: primary,
          collarColor: const Color(0xFFE2E8F0),
        );

        // 4. South-front incandescent furnace maw (`cy + 0.24r`) + caution dispatch ramp (`drawHazardRamp3D`)
        final mawCenter = Offset(
          cx + r * 0.16,
          cy + r * 0.24 - r * 0.30 * Iso3D.zScale,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: mawCenter, width: r * 0.62, height: r * 0.38),
          primary,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: mawCenter, width: r * 0.46, height: r * 0.26),
          accent,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: mawCenter, width: r * 0.26, height: r * 0.15),
          const Color(0xFFFEF08A),
        );
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          startX: r * 0.64,
          endX: r * 1.28,
          offsetY: 0,
          halfWidth: r * 0.28,
          zHigh: r * 0.28,
          stripeColor: accent,
        );

      case FactionId.astralAlien:
        // `bas_alien` — Pináculo Dimensional Zênite-Veyr: stepped obsidian-indigo star terrace
        // with chrome-cyan bevels, 4 curved crescent buttresses (`Y`-sorted back-to-front!),
        // central Auriga portal, slender dimensional pinnacle, suspended warp rings & transmutation ramp!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.20,
          radiusTop: r * 1.04,
          zBottom: 0,
          zTop: r * 0.30,
          yaw: _iso45 * 0.5,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrWarpCyan,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.90,
          radiusTop: r * 0.76,
          zBottom: r * 0.30,
          zTop: r * 0.56,
          yaw: _iso45 * 0.5,
          wallColor: _veyrIndigo,
          roofColor: _veyrChromeShade,
          rimColor: _veyrChrome,
        );

        void drawCrescentButtress(double ang) {
          final ca = math.cos(ang);
          final sa = math.sin(ang);
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ang,
            bx: r * 0.88,
            by: 0,
            zBottom: r * 0.08,
            zTop: r * 0.48,
            halfLenX: r * 0.26,
            halfWidY: r * 0.15,
            topTaper: 0.74,
            baseColor: _veyrIndigo,
            topColor: _veyrChrome,
            rimColor: _veyrWarpCyan,
          );
          final outerPt = Offset(
            cx + ca * r * 1.02,
            cy + sa * r * 1.02 * Iso3D.tiltY - r * 0.44 * Iso3D.zScale,
          );
          final midCtrl = Offset(
            cx + ca * r * 0.82,
            cy + sa * r * 0.82 * Iso3D.tiltY - r * 0.96 * Iso3D.zScale,
          );
          final crownPt = Offset(
            cx + ca * r * 0.34,
            cy + sa * r * 0.34 * Iso3D.tiltY - r * 1.04 * Iso3D.zScale,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(outerPt.dx, outerPt.dy)
            ..quadraticBezierTo(midCtrl.dx, midCtrl.dy, crownPt.dx, crownPt.dy);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrChrome, 3.2, round: true);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrMagenta, 1.3, round: true);
          Iso3D.fillCircle(canvas, outerPt, 2.2, _veyrWarpCyan);
        }

        // 1. North crescent buttresses (`sin(ang) < 0`: rear-left & rear-right)
        for (final ang in const <double>[math.pi * 1.25, math.pi * 1.75]) {
          drawCrescentButtress(ang);
        }

        // 2. Central dimensional portal + slender Zênite-Veyr pinnacle + suspended warp rings + Auriga singularity
        final portalY = cy - r * 0.56 * Iso3D.zScale;
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, portalY),
            width: r * 0.96,
            height: r * 0.96 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(_veyrWarpCyan, 0.44),
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.58,
          radiusTop: r * 0.28,
          zBottom: r * 0.54,
          zTop: r * 1.18,
          yaw: 0.35,
          wallColor: _veyrObsidian,
          roofColor: _veyrChrome,
          rimColor: _veyrQuasarViolet,
        );
        for (var ringIdx = 0; ringIdx < 2; ringIdx++) {
          final ringZ = r * (0.82 + ringIdx * 0.26);
          final tilt = (ringIdx == 0 ? 0.20 : -0.22) * math.sin(visualTime + ringIdx);
          final w = r * (1.72 - ringIdx * 0.36);
          canvas.save();
          canvas.translate(cx, cy - ringZ * Iso3D.zScale);
          canvas.rotate(tilt);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset.zero,
              width: w,
              height: w * Iso3D.tiltY * 0.66,
            ),
            Iso3D.withAlpha(ringIdx == 0 ? _veyrWarpCyan : _veyrMagenta, 0.86),
            ringIdx == 0 ? 2.1 : 1.6,
          );
          canvas.restore();
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: r * 1.38 + math.sin(visualTime) * 1.1,
          radius: r * 0.30,
          halfHeight: r * 0.38,
          spinAngle: visualTime * 0.5,
          primary: primary,
          accent: accent,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(cx, cy - (r * 1.38 + math.sin(visualTime) * 1.1) * Iso3D.zScale),
          2.2,
          _veyrNeutronWhite,
        );

        // 3. South crescent buttresses (`sin(ang) >= 0`: front-right & front-left) + luminous transmutation ramp
        for (final ang in const <double>[math.pi * 0.25, math.pi * 0.75]) {
          drawCrescentButtress(ang);
        }
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: math.pi * 0.5,
          startX: r * 0.68,
          endX: r * 1.22,
          offsetY: 0,
          halfWidth: r * 0.25,
          zHigh: r * 0.30,
          stripeColor: _veyrWarpCyan,
        );

      case FactionId.gaiaMonster:
        // `bas_gaia` — Catedral-Ninho Bio-Gênese: stepped organic root foundation,
        // 4 diagonal root-buttresses with emerald/cyan veins, central luminous bio-lagoon,
        // chitinous hatching ramp & 6 vaulted cathedral ribs crowned by a pulsing spore-beacon!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.22,
          radiusTop: r * 1.05,
          zBottom: 0,
          zTop: r * 0.30,
          yaw: _iso45 * 0.5,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaEmerald,
        );

        // Back diagonal root-buttresses (`sin(ba) < 0`)
        for (var k = 0; k < 4; k++) {
          final ba = _iso45 + k * (math.pi * 0.5);
          if (math.sin(ba) >= 0.0) continue;
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ba,
            bx: r * 0.92,
            by: 0,
            zBottom: 0,
            zTop: r * 0.48,
            halfLenX: r * 0.28,
            halfWidY: r * 0.16,
            topTaper: 0.68,
            baseColor: _gaiaCarapaceDark,
            topColor: _gaiaEmerald,
            rimColor: _gaiaLime,
          );
        }

        // Upper nest terrace
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.94,
          radiusTop: r * 0.80,
          zBottom: r * 0.30,
          zTop: r * 0.56,
          yaw: _iso45 * 0.5,
          wallColor: _gaiaCarapaceMid,
          roofColor: _gaiaCarapaceDark,
          rimColor: _gaiaLime,
        );

        // Front chitinous hatching ramp with bioluminescent lime guide-stripes
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          startX: r * 0.72,
          endX: r * 1.28,
          offsetY: 0,
          halfWidth: r * 0.26,
          zHigh: r * 0.32,
          stripeColor: _gaiaLime,
        );

        // Front diagonal root-buttresses (`sin(ba) >= 0`) with emerald/cyan vascular veins
        for (var k = 0; k < 4; k++) {
          final ba = _iso45 + k * (math.pi * 0.5);
          if (math.sin(ba) < 0.0) continue;
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ba,
            bx: r * 0.92,
            by: 0,
            zBottom: 0,
            zTop: r * 0.48,
            halfLenX: r * 0.28,
            halfWidY: r * 0.16,
            topTaper: 0.68,
            baseColor: _gaiaCarapaceDark,
            topColor: _gaiaEmerald,
            rimColor: _gaiaSynapseCyan,
          );
        }

        // Glowing emerald-amber bio-genesis lagoon in the heart of the nest
        final poolY = cy - r * 0.56 * Iso3D.zScale;
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 1.18,
            height: r * 0.74,
          ),
          Iso3D.withAlpha(_gaiaEmerald, 0.90),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 0.78,
            height: r * 0.48,
          ),
          Iso3D.withAlpha(_gaiaLime, 0.88),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 0.36,
            height: r * 0.22,
          ),
          Iso3D.withAlpha(_gaiaAmber, 0.92),
        );

        // 6 overarching chitinous cathedral ribs sorted back-to-front around pulsing spore-beacon
        final apexZ = r * 1.36 + math.sin(visualTime) * 0.9;
        final apex = Offset(cx, cy - apexZ * Iso3D.zScale);

        void drawCathedralRibs(bool frontPass) {
          for (var k = 0; k < 6; k++) {
            final a = 0.28 + k * (math.pi / 3.0);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final bx = cx + math.cos(a) * r * 0.88;
            final by = cy +
                math.sin(a) * r * 0.88 * Iso3D.tiltY -
                r * 0.52 * Iso3D.zScale;
            Iso3D.scratchPath
              ..reset()
              ..moveTo(bx, by)
              ..quadraticBezierTo(
                cx + math.cos(a) * r * 0.52,
                apex.dy - r * 0.12,
                apex.dx,
                apex.dy,
              );
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaCarapaceMid,
              3.4,
              round: true,
            );
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaIvory,
              1.3,
              round: true,
            );
          }
        }

        drawCathedralRibs(false);
        Iso3D.drawDome3D(
          canvas,
          cx: apex.dx,
          cy: apex.dy,
          zBase: 0,
          radius: r * 0.24,
          fullSphere: true,
          domeColor: _gaiaLime,
          collarColor: _gaiaSynapseCyan,
        );
        drawCathedralRibs(true);

      case FactionId.phageVirus:
        // `bas_virus` — Núcleo Incubador Cápside-Suprema: infected sub-crustal foundation
        // rooted into TerraVeins, 6 monumental injector legs depth-sorted (`sin < 0` behind,
        // `sin >= 0` in front), peripheral gestation pods, central bio-quantum transduction
        // column with rising energy pulses & giant rotating icosahedral capsid crown!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 1.04,
          radiusTop: r * 0.90,
          zBottom: 0,
          zTop: r * 0.22,
          yaw: 0.25,
          wallColor: const Color(0xFF1A091E),
          roofColor: const Color(0xFF31102F),
          rimColor: accent,
        );
        // Infected TerraVein root veins radiating onto the ground
        for (var v = 0; v < 3; v++) {
          final va = -0.35 + v * (2.0 * math.pi / 3.0);
          final rx0 = cx + math.cos(va) * r * 0.88;
          final ry0 = cy + math.sin(va) * r * 0.88 * Iso3D.tiltY;
          final rx1 = cx + math.cos(va) * r * 1.24;
          final ry1 = cy + math.sin(va) * r * 1.24 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(rx0, ry0),
            Offset(rx1, ry1),
            v == 0 ? primary : (v == 1 ? const Color(0xFF4ADE80) : accent),
            2.2,
          );
        }

        void drawMonumentalLeg(double ang) {
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ang,
            hipLx: r * 0.44,
            hipLy: 0,
            hipLz: r * 0.56,
            footLx: r * 1.18,
            footLy: 0,
            kneeLiftZ: r * 0.32,
            femurColor: const Color(0xFF4A1D46),
            tibiaColor: accent,
            jointGlow: primary,
            thickness: 2.8,
          );
        }

        void drawIncubatorPod(double pxOff, double pyOff) {
          Iso3D.drawDome3D(
            canvas,
            cx: cx + pxOff * r,
            cy: cy + pyOff * r * Iso3D.tiltY,
            zBase: r * 0.22,
            radius: r * 0.24,
            fullSphere: true,
            domeColor: const Color(0xFF4ADE80),
            collarColor: primary,
          );
        }

        // 1. Rear monumental injector legs (`sin < 0`) & rear gestation pods
        for (var k = 0; k < 6; k++) {
          final ang = 0.25 + k * (math.pi / 3.0);
          if (math.sin(ang) < 0.0) drawMonumentalLeg(ang);
        }
        drawIncubatorPod(-0.56, -0.44);
        drawIncubatorPod(0.56, -0.44);

        // 2. Central bio-quantum transduction column + rising energy pulse bubbles
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: cx,
          cy: cy,
          radiusBottom: r * 0.48,
          radiusTop: r * 0.42,
          zBottom: r * 0.20,
          zTop: r * 0.76,
          waistScale: 0.88,
          bodyColor: accent,
          bandColor: primary,
          innerCoreColor: const Color(0xFF4ADE80),
        );
        for (var b = 0; b < 2; b++) {
          final bPhase = ((visualTime / (2.0 * math.pi)) + b * 0.5) % 1.0;
          final bz = r * (0.28 + bPhase * 0.44);
          final bx = cx + math.sin(visualTime * 2.0 + b * 2.2) * r * 0.16;
          Iso3D.fillCircle(
            canvas,
            Offset(bx, cy - bz * Iso3D.zScale),
            2.1,
            const Color(0xFF4ADE80),
          );
        }

        // 3. Giant rotating icosahedral capsid upper dome (2-stage faceted crown + specular cap)
        final spinYaw = visualTime * 0.5;
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.80,
          radiusTop: r * 0.64,
          zBottom: r * 0.72,
          zTop: r * 1.08,
          yaw: spinYaw,
          wallColor: const Color(0xFF4A1D46),
          roofColor: primary,
          rimColor: accent,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.64,
          radiusTop: r * 0.30,
          zBottom: r * 1.08,
          zTop: r * 1.40,
          yaw: spinYaw + math.pi / 6.0,
          wallColor: primary,
          roofColor: Iso3D.tint(primary, Colors.white, 0.38),
          rimColor: const Color(0xFF4ADE80),
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: r * 1.40,
          radius: r * 0.24,
          domeColor: const Color(0xFF4ADE80),
          collarColor: Colors.white,
        );

        // 4. Front gestation pods, hazard bio-ramp & near monumental injector legs (`sin >= 0`)
        drawIncubatorPod(-0.56, 0.44);
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          startX: r * 0.64,
          endX: r * 1.20,
          offsetY: 0,
          halfWidth: r * 0.24,
          zHigh: r * 0.22,
          stripeColor: accent,
        );
        for (var k = 0; k < 6; k++) {
          final ang = 0.25 + k * (math.pi / 3.0);
          if (math.sin(ang) >= 0.0) drawMonumentalLeg(ang);
        }

      case FactionId.neutral:
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.86,
          zBottom: 0,
          zTop: r * 0.68,
          wallColor: const Color(0xFF1E293B),
          roofColor: const Color(0xFF334155),
          rimColor: accent,
        );
    }
  }

  /// 6 Faction-Exclusive 3D Power Plants & Aerospace Hangars (`rea_*` — Twin Cooling Towers,
  /// Twin Reactor Spheres, Helipad `H`, Warp Ring Matrix, Bio-Vault, Nanoviral ICBM Silo).
  static void _renderReactorHangar3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.35,
      depth: r * 2.20,
    );

    switch (faction) {
      case FactionId.solarHuman:
        // `rea_solar` — Usina Helioprisma de Torres Gêmeas: beveled aerospace platform,
        // lateral dispatch deck, twin hyperbolic photonic cooling towers interconnected
        // by an elevated energy skybridge, incandescent cyan throats & soft luminous vapor (`Y`-sorted)!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy + r * 0.12,
          sides: 8,
          radiusBottom: r * 1.10,
          radiusTop: r * 0.98,
          zBottom: 0,
          zTop: r * 0.34,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFCBD5E1),
          roofColor: const Color(0xFFF8FAFC),
          rimColor: primary,
        );
        final tLeftX = cx - r * 0.48;
        final tLeftY = cy - r * 0.14;
        final tRightX = cx + r * 0.24;
        final tRightY = cy - r * 0.20;

        void drawPhotonicTower(double tx, double ty, int idx) {
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: tx,
            cy: ty,
            radiusBottom: r * 0.36,
            radiusTop: r * 0.27,
            zBottom: r * 0.20,
            zTop: r * 1.28,
            waistScale: 0.70,
            bodyColor: const Color(0xFFF8FAFC),
            bandColor: accent,
            innerCoreColor: primary,
          );
          final vPhase = ((visualTime / (2.0 * math.pi)) + idx * 0.5) % 1.0;
          final vy = ty - (r * 1.30 + vPhase * r * 0.48) * Iso3D.zScale;
          final vAlpha =
              ((1.0 - vPhase) * 0.46 * 255.0).round().clamp(0, 255);
          Iso3D.fillCircle(
            canvas,
            Offset(tx + math.sin(visualTime + idx) * 1.8, vy),
            r * (0.16 + vPhase * 0.14),
            Color.fromARGB(vAlpha, 165, 243, 252),
          );
        }

        // 1. Rear-right hyperbolic cooling tower (`tRightY = cy - 0.20r`, farther north)
        drawPhotonicTower(tRightX, tRightY, 1);

        // 2. Elevated photonic skybridge interconnecting the twin towers (`z = 0.88r`)
        final bridgeZ = r * 0.88 * Iso3D.zScale;
        final br0 = Offset(tLeftX + r * 0.18, tLeftY - bridgeZ);
        final br1 = Offset(tRightX - r * 0.18, tRightY - bridgeZ);
        Iso3D.drawLineRound(canvas, br0, br1, accent, 3.8);
        Iso3D.drawLineRound(canvas, br0, br1, primary, 1.8);

        // 3. Front-left hyperbolic cooling tower (`tLeftY = cy - 0.14r`, closer south)
        drawPhotonicTower(tLeftX, tLeftY, 0);

        // 4. Front-right lateral aerospace dispatch deck (`cy + 0.28r`, closest south!)
        Iso3D.drawBox3D(
          canvas,
          cx: cx + r * 0.42,
          cy: cy + r * 0.28,
          yaw: _iso45,
          zBottom: r * 0.12,
          zTop: r * 0.46,
          halfLenX: r * 0.44,
          halfWidY: r * 0.36,
          topTaper: 0.92,
          baseColor: const Color(0xFFE2E8F0),
          topColor: Colors.white,
          rimColor: accent,
        );
        final padCenter = Offset(
          cx + r * 0.42,
          cy + r * 0.28 - r * 0.46 * Iso3D.zScale,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: padCenter,
            width: r * 0.48,
            height: r * 0.48 * Iso3D.tiltY,
          ),
          primary,
          1.4,
        );

      case FactionId.axiomMachine:
        // `rea_axiom` — Reator Quântico de Esferas Duplas (`gameon_nota-outlive25` + `images (1).jpg`),
        // strictly Y-sorted North -> South:
        // 1) Rear rotating matrix radar antenna mast;
        // 2) Beveled octagonal industrial dark-titanium base;
        // 3) Twin Mirrored Quantum Spheres interconnected by glowing cyan plasma bridge;
        // 4) Front aerospace landing pad with tactical `X` marking in cyan/amber!
        final radarX = cx;
        final radarY = cy - r * 0.54;
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: radarX,
          cy: radarY,
          radiusBottom: r * 0.14,
          radiusTop: r * 0.09,
          zBottom: r * 0.28,
          zTop: r * 1.02,
          bodyColor: const Color(0xFF1E293B),
          bandColor: primary,
          innerCoreColor: accent,
        );
        final radarTop = Offset(radarX, radarY - r * 1.08 * Iso3D.zScale);
        final rDx = math.cos(visualTime) * r * 0.32;
        final rDy = math.sin(visualTime) * r * 0.32 * Iso3D.tiltY;
        Iso3D.drawLineRound(
          canvas,
          radarTop - Offset(rDx, rDy),
          radarTop + Offset(rDx, rDy),
          const Color(0xFFE2E8F0),
          2.6,
        );
        Iso3D.fillCircle(canvas, radarTop, 2.0, const Color(0xFF67E8F9));

        // Beveled octagonal industrial foundation
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.18,
          radiusTop: r * 1.02,
          zBottom: 0,
          zTop: r * 0.34,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF0F172A),
          roofColor: const Color(0xFF1E293B),
          rimColor: primary,
        );

        // Twin Mirrored Quantum Spheres + interconnecting cyan plasma bridge!
        final sphereY = cy - r * 0.16;
        final leftBridge = Offset(
          cx - r * 0.46,
          sphereY - r * 0.66 * Iso3D.zScale,
        );
        final rightBridge = Offset(
          cx + r * 0.46,
          sphereY - r * 0.66 * Iso3D.zScale,
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx - r * 0.46,
          cy: sphereY,
          zBase: r * 0.34,
          radius: r * 0.38,
          fullSphere: true,
          domeColor: const Color(0xFFE2E8F0),
          collarColor: primary,
        );
        // Luminous cyan plasma bridge linking the twin spheres
        Iso3D.drawLineRound(
          canvas,
          leftBridge,
          rightBridge,
          const Color(0xFF38BDF8),
          4.2,
        );
        Iso3D.drawLineRound(canvas, leftBridge, rightBridge, Colors.white, 1.8);
        Iso3D.fillCircle(
          canvas,
          Offset(
            (leftBridge.dx + rightBridge.dx) * 0.5,
            (leftBridge.dy + rightBridge.dy) * 0.5,
          ),
          3.2 + 0.8 * math.sin(visualTime * 2.0).abs(),
          const Color(0xFF67E8F9),
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx + r * 0.46,
          cy: sphereY,
          zBase: r * 0.34,
          radius: r * 0.38,
          fullSphere: true,
          domeColor: const Color(0xFFE2E8F0),
          collarColor: primary,
        );

        // Front landing pad with tactical `X` marking in cyan & amber (`images (1).jpg`)!
        final padCenter = Offset(
          cx,
          cy + r * 0.34 * Iso3D.tiltY - r * 0.35 * Iso3D.zScale,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: padCenter,
            width: r * 0.82,
            height: r * 0.82 * Iso3D.tiltY,
          ),
          const Color(0xFFFACC15),
          1.5,
        );
        final xHalfW = r * 0.24;
        final xHalfH = r * 0.24 * Iso3D.tiltY;
        Iso3D.drawLineRound(
          canvas,
          padCenter + Offset(-xHalfW, -xHalfH),
          padCenter + Offset(xHalfW, xHalfH),
          const Color(0xFF67E8F9),
          2.1,
        );
        Iso3D.drawLineRound(
          canvas,
          padCenter + Offset(-xHalfW, xHalfH),
          padCenter + Offset(xHalfW, -xHalfH),
          const Color(0xFF67E8F9),
          2.1,
        );

      case FactionId.chromeCyborg:
        // `rea_cyborg` — Heliporto Termo-Nuclear Valquíria-H (`outlive-25-4` + `images.jpg`),
        // strictly Y-sorted North -> South:
        // 1) North-sector rotating 3D ATC Radar Mast;
        // 2) Lateral pressurized thermo-nuclear spherical tanks;
        // 3) Elevated octagonal armored flight deck with perimeter strobes, tactical ring & crisp `H`!
        final mastX = cx - r * 0.56;
        final mastY = cy - r * 0.34;
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: mastX,
          cy: mastY,
          radiusBottom: r * 0.15,
          radiusTop: r * 0.10,
          zBottom: r * 0.28,
          zTop: r * 1.06,
          bodyColor: const Color(0xFF52525B),
          bandColor: primary,
          innerCoreColor: accent,
        );
        final dishCenter = Offset(mastX, mastY - r * 1.12 * Iso3D.zScale);
        final dishAng = visualTime;
        final dishDx = math.cos(dishAng) * r * 0.32;
        final dishDy = math.sin(dishAng) * r * 0.32 * Iso3D.tiltY;
        Iso3D.drawLineRound(
          canvas,
          dishCenter - Offset(dishDx, dishDy),
          dishCenter + Offset(dishDx, dishDy),
          const Color(0xFFE2E8F0),
          2.8,
        );
        Iso3D.fillCircle(canvas, dishCenter, 2.2, primary);

        // North-east pressurized thermo-nuclear sphere (`cy - 0.22r`, behind main deck)
        Iso3D.drawDome3D(
          canvas,
          cx: cx + r * 0.68,
          cy: cy - r * 0.22,
          zBase: r * 0.18,
          radius: r * 0.28,
          fullSphere: true,
          domeColor: const Color(0xFFCBD5E1),
          collarColor: accent,
        );

        // Main armored octagonal elevated flight deck (`cy + 0.06r`)
        final deckCy = cy + r * 0.06;
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: deckCy,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.96,
          zBottom: 0,
          zTop: r * 0.46,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFCBD5E1),
        );
        final deckY = deckCy - r * 0.46 * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, deckY),
            width: r * 1.30,
            height: r * 1.30 * Iso3D.tiltY,
          ),
          accent,
          1.8,
        );
        // 8 perimeter ATC strobe lights around octagonal flight deck
        for (var k = 0; k < 8; k++) {
          final sa = _iso45 * 0.5 + k * (math.pi * 0.25);
          final sx = cx + math.cos(sa) * r * 0.84;
          final sy = deckY + math.sin(sa) * r * 0.84 * Iso3D.tiltY;
          final activeStrobe =
              (((visualTime / (2.0 * math.pi)) * 8.0 + k).floor() & 1) == 0;
          Iso3D.fillCircle(
            canvas,
            Offset(sx, sy),
            activeStrobe ? 2.1 : 1.4,
            k.isEven ? primary : const Color(0xFFFEF08A),
          );
        }
        // Crisp industrial `H` marking on flight deck
        Iso3D.squareStrokePaint
          ..color = const Color(0xFFFEF08A)
          ..strokeWidth = 2.4;
        canvas.drawLine(
          Offset(cx - r * 0.23, deckY - r * 0.18),
          Offset(cx - r * 0.23, deckY + r * 0.18),
          Iso3D.squareStrokePaint,
        );
        canvas.drawLine(
          Offset(cx + r * 0.23, deckY - r * 0.18),
          Offset(cx + r * 0.23, deckY + r * 0.18),
          Iso3D.squareStrokePaint,
        );
        canvas.drawLine(
          Offset(cx - r * 0.23, deckY),
          Offset(cx + r * 0.23, deckY),
          Iso3D.squareStrokePaint,
        );

        // South-west pressurized thermo-nuclear sphere (`cy + 0.24r`, in front of deck edge)
        Iso3D.drawDome3D(
          canvas,
          cx: cx - r * 0.72,
          cy: cy + r * 0.24,
          zBase: r * 0.16,
          radius: r * 0.26,
          fullSphere: true,
          domeColor: primary,
          collarColor: const Color(0xFFE2E8F0),
        );

      case FactionId.astralAlien:
        // `rea_alien` — Matriz Anelar de Plasma-Veyr: beveled decagonal dark-chrome foundation,
        // `Y`-sorted rear violet plasma cylinders (`outlive2.jpg`), central antimatter containment dome,
        // double inclined concentric warp rings (`ol4.jpg`) & front-right aerospace warp dispatch pad!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy + r * 0.08,
          sides: 10,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.94,
          zBottom: 0,
          zTop: r * 0.36,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrChrome,
        );

        // 1. Rear-north translucent vertical violet/magenta plasma cylinders (`outlive2.jpg`, `Y`-sorted!)
        for (final cyl in const <(double, double, double)>[
          (-0.22, -0.32, 1.02),
          (-0.56, -0.18, 0.94),
        ]) {
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: cx + cyl.$1 * r,
            cy: cy + cyl.$2 * r,
            radiusBottom: r * 0.20,
            radiusTop: r * 0.18,
            zBottom: r * 0.24,
            zTop: r * cyl.$3,
            waistScale: 0.94,
            bodyColor: _veyrMagenta,
            bandColor: _veyrChrome,
            innerCoreColor: _veyrWarpCyan,
          );
        }

        // 2. Central antimatter containment dome + elevated warp core
        Iso3D.drawDome3D(
          canvas,
          cx: cx - r * 0.04,
          cy: cy + r * 0.04,
          zBase: r * 0.36,
          radius: r * 0.50,
          domeColor: _veyrQuasarViolet,
          collarColor: _veyrWarpCyan,
        );
        final coreZ = r * 0.92;
        final coreScreen = Offset(cx - r * 0.04, cy + r * 0.04 - coreZ * Iso3D.zScale);
        Iso3D.fillCircle(canvas, coreScreen, r * 0.18, _veyrMagenta);
        Iso3D.fillCircle(canvas, coreScreen, r * 0.09, _veyrNeutronWhite);

        // 3. Double inclined concentric spatial warp rings (`ol4.jpg`) with cyan-violet energy nodes
        for (var ringIdx = 0; ringIdx < 2; ringIdx++) {
          final ringTilt = (ringIdx == 0 ? 0.32 : -0.34) +
              0.14 * math.sin(visualTime + ringIdx * 1.6);
          final rw = r * (1.72 - ringIdx * 0.34);
          final rh = rw * Iso3D.tiltY * 0.68;
          canvas.save();
          canvas.translate(coreScreen.dx, coreScreen.dy);
          canvas.rotate(ringTilt);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(center: Offset.zero, width: rw, height: rh),
            Iso3D.withAlpha(ringIdx == 0 ? _veyrWarpCyan : _veyrChrome, 0.88),
            ringIdx == 0 ? 2.1 : 1.6,
          );
          for (var n = 0; n < 3; n++) {
            final na = (ringIdx == 0 ? visualTime : -visualTime) +
                n * (2.0 * math.pi / 3.0);
            final nx = math.cos(na) * rw * 0.5;
            final ny = math.sin(na) * rh * 0.5;
            Iso3D.fillCircle(
              canvas,
              Offset(nx, ny),
              2.1,
              n.isEven ? _veyrWarpCyan : _veyrMagenta,
            );
          }
          canvas.restore();
        }

        // 4. Front-right lateral warp dispatch platform (`cy + 0.28r`, closest south!)
        Iso3D.drawBox3D(
          canvas,
          cx: cx + r * 0.46,
          cy: cy + r * 0.28,
          yaw: _iso45,
          zBottom: r * 0.10,
          zTop: r * 0.44,
          halfLenX: r * 0.40,
          halfWidY: r * 0.34,
          topTaper: 0.90,
          baseColor: _veyrIndigo,
          topColor: _veyrChrome,
          rimColor: _veyrWarpCyan,
        );
        final warpPadPt = Offset(
          cx + r * 0.46,
          cy + r * 0.28 - r * 0.44 * Iso3D.zScale,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: warpPadPt,
            width: r * 0.46,
            height: r * 0.46 * Iso3D.tiltY,
          ),
          _veyrWarpCyan,
          1.5,
        );
        Iso3D.fillCircle(canvas, warpPadPt, 1.9, _veyrMagenta);

      case FactionId.gaiaMonster:
        // `rea_gaia` — Abóbada Incubadora Trovão-Vivo: basal root platform,
        // twin ribbed chitinous vaults Y-sorted north->south, translucent incubation pods,
        // thunder-green bioelectric arcs & organic Wyvern launch deck!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.96,
          zBottom: 0,
          zTop: r * 0.22,
          yaw: _iso45 * 0.5,
          wallColor: _gaiaCarapaceDark,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaEmerald,
        );

        // Elevated organic Wyvern takeoff deck on the eastern terrace
        final deckCenter = Offset(
          cx + r * 0.46,
          cy + r * 0.06 - r * 0.26 * Iso3D.zScale,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: deckCenter,
            width: r * 0.68,
            height: r * 0.68 * Iso3D.tiltY,
          ),
          _gaiaCarapaceDark,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: deckCenter,
            width: r * 0.60,
            height: r * 0.60 * Iso3D.tiltY,
          ),
          _gaiaSynapseCyan,
          1.5,
        );

        void drawRibbedVault(double vx, double vy) {
          final vCx = cx + vx;
          final vCy = cy + vy;
          Iso3D.drawBox3D(
            canvas,
            cx: vCx,
            cy: vCy,
            yaw: _iso45 * 0.25,
            zBottom: r * 0.20,
            zTop: r * 0.76,
            halfLenX: r * 0.34,
            halfWidY: r * 0.60,
            topTaper: 0.70,
            baseColor: _gaiaCarapaceMid,
            topColor: _gaiaEmerald,
            rimColor: _gaiaLime,
          );
          // Curved fossil-ivory vaulted rib arches + translucent incubation chamber dome
          for (final ry in const <double>[-0.32, 0.0, 0.32]) {
            final ribL = Offset(
              vCx - r * 0.32,
              vCy + ry * r * Iso3D.tiltY - r * 0.26 * Iso3D.zScale,
            );
            final ribCtrl = Offset(
              vCx,
              vCy + ry * r * Iso3D.tiltY - r * 0.98 * Iso3D.zScale,
            );
            final ribR = Offset(
              vCx + r * 0.32,
              vCy + ry * r * Iso3D.tiltY - r * 0.26 * Iso3D.zScale,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(ribL.dx, ribL.dy)
              ..quadraticBezierTo(ribCtrl.dx, ribCtrl.dy, ribR.dx, ribR.dy);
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
          Iso3D.drawDome3D(
            canvas,
            cx: vCx,
            cy: vCy,
            zBase: r * 0.76,
            radius: r * 0.22,
            domeColor: _gaiaLime,
            collarColor: _gaiaAmber,
          );
        }

        // Strict Y-depth sort: northern vault (`vy < 0`) -> thunder-green arcs -> southern vault (`vy > 0`)!
        drawRibbedVault(-r * 0.36, -r * 0.18);
        final northCrest = Offset(
          cx - r * 0.36,
          (cy - r * 0.18) - r * 0.90 * Iso3D.zScale,
        );
        final southCrest = Offset(
          cx - r * 0.04,
          (cy + r * 0.22) - r * 0.90 * Iso3D.zScale,
        );
        final arcMid = Offset(
          (northCrest.dx + southCrest.dx) * 0.5,
          (northCrest.dy + southCrest.dy) * 0.5 -
              4.0 -
              math.sin(visualTime * 2.0) * 2.5,
        );
        Iso3D.drawLineRound(canvas, northCrest, arcMid, _gaiaSynapseCyan, 2.0);
        Iso3D.drawLineRound(canvas, arcMid, southCrest, _gaiaLime, 2.0);
        Iso3D.fillCircle(canvas, arcMid, 2.0, Colors.white);
        drawRibbedVault(-r * 0.04, r * 0.22);

      case FactionId.phageVirus:
        // `rea_virus` — Silo Pandêmico Nanoviral-Ω: armored subterranean launch silo (`outlive-25-4`)
        // in strict Painter's depth order: rear pressurized reservoirs -> octagonal blast apron with
        // alert stripes -> incandescent nanoviral culture pit + retracted hatch -> tall lattice launch
        // tower with umbilical arms & rising toxic vapor puffs!
        // 1. Rear-right pressurized nanoviral serum reservoirs (`cy - 0.24r`, farthest north)
        for (final txOff in const <double>[0.18, 0.56]) {
          Iso3D.drawDome3D(
            canvas,
            cx: cx + txOff * r,
            cy: cy - r * 0.26,
            zBase: r * 0.24,
            radius: r * 0.24,
            fullSphere: true,
            domeColor: accent,
            collarColor: primary,
          );
        }

        // 2. Armored octagonal subterranean bunker apron + retracted octagonal hatch door
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy + r * 0.06,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.98,
          zBottom: 0,
          zTop: r * 0.28,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF31102F),
          roofColor: const Color(0xFF4A1D46),
          rimColor: primary,
        );
        // Hinged-open octagonal blast hatch on upper-right rim (`cy - 0.08r`)
        Iso3D.drawBox3D(
          canvas,
          cx: cx + r * 0.66,
          cy: cy - r * 0.02,
          yaw: -0.45,
          zBottom: r * 0.28,
          zTop: r * 0.72,
          halfLenX: r * 0.10,
          halfWidY: r * 0.34,
          topTaper: 0.92,
          baseColor: const Color(0xFF3F3F46),
          topColor: const Color(0xFFFACC15),
          rimColor: primary,
        );

        // 3. Incandescent nanoviral culture shaft + alert collar + emerging capsid payload
        final pitCenter = Offset(
          cx + r * 0.16,
          cy + r * 0.10 - r * 0.28 * Iso3D.zScale,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: pitCenter,
            width: r * 0.96,
            height: r * 0.96 * Iso3D.tiltY,
          ),
          const Color(0xFFFACC15),
          2.0,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: pitCenter,
            width: r * 0.84,
            height: r * 0.84 * Iso3D.tiltY,
          ),
          const Color(0xFF1A091E),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: pitCenter,
            width: r * 0.68,
            height: r * 0.68 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(accent, 0.90),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: pitCenter,
            width: r * 0.42,
            height: r * 0.42 * Iso3D.tiltY,
          ),
          const Color(0xFF4ADE80),
        );
        // Emerging nanoviral capsid warhead nosecone inside silo shaft
        final warheadLift = math.sin(visualTime) * r * 0.06;
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: pitCenter.dx,
          cy: cy + r * 0.10,
          zCenter: r * 0.42 + warheadLift,
          radius: r * 0.20,
          halfHeight: r * 0.32,
          spinAngle: visualTime,
          primary: primary,
          accent: const Color(0xFF4ADE80),
        );

        // 4. Tall lattice launch gantry tower (`cx - 0.48r, cy + 0.08r`) + umbilical arms + toxic vapor
        final gantryX = cx - r * 0.48;
        final gantryY = cy + r * 0.08;
        Iso3D.drawBox3D(
          canvas,
          cx: gantryX,
          cy: gantryY,
          yaw: _iso45,
          zBottom: r * 0.28,
          zTop: r * 1.48,
          halfLenX: r * 0.20,
          halfWidY: r * 0.20,
          topTaper: 0.62,
          baseColor: const Color(0xFF4A1D46),
          topColor: primary,
          rimColor: accent,
        );
        // Lattice cross-bracing & twin umbilical arms reaching toward the silo shaft
        for (var tier = 0; tier < 3; tier++) {
          final z0 = r * (0.42 + tier * 0.32);
          final z1 = z0 + r * 0.28;
          final pA = Offset(gantryX - r * 0.14, gantryY - z0 * Iso3D.zScale);
          final pB = Offset(gantryX + r * 0.14, gantryY - z1 * Iso3D.zScale);
          Iso3D.drawLineButt(canvas, pA, pB, accent, 1.2);
        }
        for (final armZ in const <double>[0.78, 1.12]) {
          final arm0 = Offset(gantryX + r * 0.12, gantryY - r * armZ * Iso3D.zScale);
          final arm1 = Offset(pitCenter.dx - r * 0.06, pitCenter.dy - r * (armZ - 0.28) * Iso3D.zScale);
          Iso3D.drawLineRound(canvas, arm0, arm1, primary, 2.2);
          Iso3D.fillCircle(canvas, arm1, 1.8, const Color(0xFF4ADE80));
        }
        // Rising toxic emerald/magenta vapor puffs above pit & gantry
        final vPhase = (visualTime / (2.0 * math.pi)) % 1.0;
        final vaporY = pitCenter.dy - (r * 0.38 + vPhase * r * 0.56) * Iso3D.zScale;
        final vAlpha = ((1.0 - vPhase) * 0.48 * 255.0).round().clamp(0, 255);
        Iso3D.fillCircle(
          canvas,
          Offset(pitCenter.dx + math.sin(visualTime) * 2.2, vaporY),
          r * (0.16 + vPhase * 0.16),
          Color.fromARGB(vAlpha, 74, 222, 128),
        );

      case FactionId.neutral:
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.00,
          radiusTop: r * 0.90,
          zBottom: 0,
          zTop: r * 0.36,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: primary,
        );
    }
  }

  /// 6 Faction-Exclusive 3D Stationary Defense Turrets (`wep_*`) with 360° independent aiming!
  static void _renderTacticalTurret3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.0,
      depth: r * 1.9,
    );

    if (faction == FactionId.solarHuman) {
      // `wep_solar` — Obelisco Refrator Hélio-Sentinela: stepped octagonal pearl-platinum base,
      // tall prismatic obelisk + 360° rotating refractor head (`turretYaw`) with floating collimator lenses & twin solar beam emitters!
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.92,
        radiusTop: r * 0.74,
        zBottom: 0,
        zTop: r * 0.30,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFFCBD5E1),
        roofColor: const Color(0xFFE2E8F0),
        rimColor: accent,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.68,
        radiusTop: r * 0.52,
        zBottom: r * 0.30,
        zTop: r * 0.56,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFFE2E8F0),
        roofColor: const Color(0xFFF8FAFC),
        rimColor: primary,
      );
      // Tall tapered prismatic obelisk column
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 4,
        radiusBottom: r * 0.44,
        radiusTop: r * 0.26,
        zBottom: r * 0.56,
        zTop: r * 1.12,
        yaw: _iso45,
        wallColor: const Color(0xFFF8FAFC),
        roofColor: Colors.white,
        rimColor: accent,
      );

      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final rotHeadZ = r * 1.24;

      void drawLensesAndEmitters() {
        final farSide = c >= 0.0 ? -0.22 : 0.22;
        for (var pass = 0; pass < 2; pass++) {
          final side = pass == 0 ? farSide : -farSide;
          final emStart =
              Iso3D.project(cx, cy, r * 0.26, side * r, rotHeadZ, c, s);
          final emEnd =
              Iso3D.project(cx, cy, r * 1.26, side * r, rotHeadZ, c, s);
          Iso3D.drawLineRound(
            canvas,
            emStart,
            emEnd,
            const Color(0xFFF8FAFC),
            2.8,
          );
          Iso3D.drawLineRound(canvas, emStart, emEnd, primary, 1.2);
          Iso3D.fillCircle(canvas, emEnd, 2.2, accent);
          Iso3D.fillCircle(canvas, emEnd, 1.1, Colors.white);
        }
        for (final distScale in const <double>[0.58, 0.92]) {
          final lensPt =
              Iso3D.project(cx, cy, r * distScale, 0, rotHeadZ, c, s);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: lensPt,
              width: r * 0.42,
              height: r * 0.30,
            ),
            distScale < 0.7 ? accent : primary,
            1.5,
          );
        }
      }

      if (s < 0.0) drawLensesAndEmitters();
      // 360° rotating refractor head + spinning solar crystal
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: rotHeadZ + r * 0.14,
        radius: r * 0.38,
        halfHeight: r * 0.50,
        spinAngle: turretYaw + visualTime * 0.5,
        primary: primary,
        accent: accent,
      );
      if (s >= 0.0) drawLensesAndEmitters();
      return;
    }

    if (faction == FactionId.phageVirus) {
      // `wep_virus` — Torre Injetora de Nanovírus: armored hexagonal abyssal pedestal
      // with vertical nanoviral serum ampoules + 360° depth-sorted (`sin(turretYaw)`)
      // rotating capsid head featuring triple hypodermic energy injectors & quantum sight lens!
      for (var k = 0; k < 6; k++) {
        final va = 0.26 + k * (math.pi / 3.0);
        if (math.sin(va) < 0.0) {
          final ax = cx + math.cos(va) * r * 0.78;
          final ay = cy + math.sin(va) * r * 0.78 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(ax, ay - r * 0.08 * Iso3D.zScale),
            Offset(ax, ay - r * 0.46 * Iso3D.zScale),
            const Color(0xFF4ADE80),
            2.6,
          );
        }
      }
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.90,
        radiusTop: r * 0.64,
        zBottom: 0,
        zTop: r * 0.54,
        yaw: 0.26,
        wallColor: const Color(0xFF31102F),
        roofColor: const Color(0xFF4A1D46),
        rimColor: accent,
      );
      for (var k = 0; k < 6; k++) {
        final va = 0.26 + k * (math.pi / 3.0);
        if (math.sin(va) >= 0.0) {
          final ax = cx + math.cos(va) * r * 0.78;
          final ay = cy + math.sin(va) * r * 0.78 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(ax, ay - r * 0.08 * Iso3D.zScale),
            Offset(ax, ay - r * 0.46 * Iso3D.zScale),
            const Color(0xFF4ADE80),
            2.6,
          );
          Iso3D.fillCircle(
            canvas,
            Offset(ax, ay - r * 0.46 * Iso3D.zScale),
            1.4,
            primary,
          );
        }
      }

      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final headZ = r * 0.76;

      void drawTripleHypodermicInjectors() {
        final farNeedle = c >= 0.0 ? -0.24 : 0.24;
        // Lateral lower hypodermic needles (`far -> near`)
        for (var pass = 0; pass < 2; pass++) {
          final side = pass == 0 ? farNeedle : -farNeedle;
          final n0 =
              Iso3D.project(cx, cy, r * 0.28, side * r, headZ - r * 0.04, c, s);
          final n1 =
              Iso3D.project(cx, cy, r * 1.30, side * r, headZ - r * 0.04, c, s);
          Iso3D.drawLineRound(canvas, n0, n1, accent, 2.7);
          Iso3D.drawLineRound(canvas, n0, n1, const Color(0xFF4ADE80), 1.1);
          Iso3D.fillCircle(canvas, n1, 1.9, primary);
        }
        // Central elevated dorsal hypodermic needle + quantum targeting lens ring
        final top0 =
            Iso3D.project(cx, cy, r * 0.30, 0, headZ + r * 0.14, c, s);
        final top1 =
            Iso3D.project(cx, cy, r * 1.40, 0, headZ + r * 0.14, c, s);
        final lensPt =
            Iso3D.project(cx, cy, r * 0.78, 0, headZ + r * 0.04, c, s);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: lensPt, width: r * 0.42, height: r * 0.30),
          primary,
          1.4,
        );
        Iso3D.drawLineRound(canvas, top0, top1, primary, 2.8);
        Iso3D.drawLineRound(canvas, top0, top1, Colors.white, 1.1);
        Iso3D.fillCircle(canvas, top1, 2.1, const Color(0xFF4ADE80));
      }

      if (s < 0.0) drawTripleHypodermicInjectors();

      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.54,
        radiusTop: r * 0.40,
        zBottom: r * 0.54,
        zTop: r * 0.96,
        yaw: turretYaw,
        stretchX: 1.18,
        wallColor: const Color(0xFF4A1D46),
        roofColor: primary,
        rimColor: accent,
      );
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: r * 1.14,
        radius: r * 0.26,
        halfHeight: r * 0.34,
        spinAngle: turretYaw + visualTime * 0.5,
        primary: primary,
        accent: const Color(0xFF4ADE80),
      );

      if (s >= 0.0) drawTripleHypodermicInjectors();
      return;
    }

    if (faction == FactionId.axiomMachine) {
      // `wep_axiom` — Torre Gauss Tesselada MK-XII: 2-tier tessellated octagonal heavy-titanium
      // pedestal + 360° rotating cradle (`turretYaw`, `s < 0` / `s >= 0` ordered), twin Gauss Railgun
      // barrels pierced by 3 incandescent cyan annular coils & upper optical sensor dome!
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.94,
        radiusTop: r * 0.74,
        zBottom: 0,
        zTop: r * 0.30,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFF0F172A),
        roofColor: const Color(0xFF1E293B),
        rimColor: primary,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.68,
        radiusTop: r * 0.54,
        zBottom: r * 0.30,
        zTop: r * 0.54,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFF1E293B),
        roofColor: const Color(0xFF334155),
        rimColor: accent,
      );

      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final headZ = r * 0.78;
      final farSide = c >= 0.0 ? -0.22 : 0.22;

      void drawTwinGaussBarrels() {
        for (var pass = 0; pass < 2; pass++) {
          final side = pass == 0 ? farSide : -farSide;
          final bStart =
              Iso3D.project(cx, cy, r * 0.26, side * r, headZ, c, s);
          final bEnd =
              Iso3D.project(cx, cy, r * 1.38, side * r, headZ, c, s);
          Iso3D.drawLineRound(
            canvas,
            bStart,
            bEnd,
            const Color(0xFF0F172A),
            3.8,
          );
          Iso3D.drawLineRound(
            canvas,
            bStart,
            bEnd,
            const Color(0xFFCBD5E1),
            1.9,
          );
          Iso3D.fillCircle(canvas, bEnd, 2.1, const Color(0xFF67E8F9));
        }
        // 3 incandescent cyan annular Gauss coils piercing both twin railgun barrels!
        for (final distScale in const <double>[0.58, 0.88, 1.18]) {
          final coilCenter =
              Iso3D.project(cx, cy, r * distScale, 0, headZ, c, s);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: coilCenter,
              width: r * 0.56,
              height: r * 0.32,
            ),
            const Color(0xFF38BDF8),
            1.7,
          );
          Iso3D.fillCircle(canvas, coilCenter, 1.4, Colors.white);
        }
      }

      if (s < 0.0) drawTwinGaussBarrels();

      // 360° rotating tessellated octagonal Gauss cradle + top optical sensor dome
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.54,
        radiusTop: r * 0.42,
        zBottom: r * 0.54,
        zTop: r * 0.96,
        yaw: turretYaw + _iso45 * 0.5,
        stretchX: 1.16,
        wallColor: const Color(0xFF1E293B),
        roofColor: const Color(0xFFCBD5E1),
        rimColor: primary,
      );
      final opticDome = Iso3D.project(cx, cy, r * 0.08, 0, r * 0.96, c, s);
      Iso3D.drawDome3D(
        canvas,
        cx: opticDome.dx,
        cy: opticDome.dy,
        zBase: 0,
        radius: r * 0.22,
        domeColor: const Color(0xFF38BDF8),
        collarColor: accent,
      );

      if (s >= 0.0) drawTwinGaussBarrels();
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `wep_cyborg` — Bateria Rotativa Vulcão-Cromo: armored octagonal dark-titanium bunker
      // pedestal + 360° rotating turret head (`turretYaw`) sorted by `tc`/`ts` with twin
      // multi-barrel Gatling rotary cannons, lateral SAM anti-air pod & incandescent thermal drum!
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.94,
        radiusTop: r * 0.72,
        zBottom: 0,
        zTop: r * 0.34,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFF27272A),
        roofColor: const Color(0xFF3F3F46),
        rimColor: const Color(0xFFCBD5E1),
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.66,
        radiusTop: r * 0.54,
        zBottom: r * 0.34,
        zTop: r * 0.54,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFF3F3F46),
        roofColor: const Color(0xFF52525B),
        rimColor: accent,
      );

      final tc = math.cos(turretYaw);
      final ts = math.sin(turretYaw);
      final farSide = tc >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final headZ = r * 0.76;

      void drawThermalDrum() {
        final drumPt = Iso3D.project(cx, cy, -r * 0.46, 0, r * 0.72, tc, ts);
        Iso3D.drawDome3D(
          canvas,
          cx: drumPt.dx,
          cy: drumPt.dy,
          zBase: 0,
          radius: r * 0.26,
          fullSphere: true,
          domeColor: accent,
          collarColor: primary,
        );
      }

      void drawSamMissilePod() {
        // Mounted on right cheek (`+Y` local -> `side = +1.0`)
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.04,
          by: r * 0.54,
          zBottom: r * 0.62,
          zTop: r * 0.98,
          halfLenX: r * 0.30,
          halfWidY: r * 0.18,
          topTaper: 0.90,
          baseColor: const Color(0xFF3F3F46),
          topColor: const Color(0xFFCBD5E1),
          rimColor: primary,
        );
        if (ts >= -0.15) {
          for (final oz in const <double>[0.72, 0.88]) {
            final warhead =
                Iso3D.project(cx, cy, r * 0.28, r * 0.54, r * oz, tc, ts);
            Iso3D.fillCircle(canvas, warhead, 1.5, primary);
          }
        }
      }

      void drawTwinVulcanGatlings() {
        for (final side in <double>[farSide * 0.24, nearSide * 0.24]) {
          final bRoot = Iso3D.project(cx, cy, r * 0.32, side * r, headZ, tc, ts);
          final bClamp = Iso3D.project(cx, cy, r * 0.88, side * r, headZ, tc, ts);
          final bTip = Iso3D.project(cx, cy, r * 1.34, side * r, headZ, tc, ts);
          // Multi-barrel Gatling cluster
          Iso3D.drawLineRound(
            canvas,
            bRoot,
            bTip,
            const Color(0xFF27272A),
            4.2,
          );
          Iso3D.drawLineRound(
            canvas,
            bRoot,
            bTip,
            const Color(0xFFE2E8F0),
            2.2,
          );
          Iso3D.fillCircle(canvas, bClamp, 2.3, primary);
          Iso3D.fillCircle(canvas, bTip, 2.3, accent);
          Iso3D.fillCircle(canvas, bTip, 1.1, const Color(0xFFFEF08A));
        }
      }

      if (ts >= 0.0) drawThermalDrum();
      if (ts < 0.0) drawTwinVulcanGatlings();
      if (farSide > 0.0) drawSamMissilePod();

      // Rotating armored turret cupola + crimson optical rangefinder
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: turretYaw,
        zBottom: r * 0.54,
        zTop: r * 0.98,
        halfLenX: r * 0.48,
        halfWidY: r * 0.42,
        topTaper: 0.82,
        baseColor: const Color(0xFF27272A),
        topColor: const Color(0xFFCBD5E1),
        rimColor: primary,
      );
      if (ts >= -0.10) {
        final optic = Iso3D.project(cx, cy, r * 0.44, 0, r * 0.88, tc, ts);
        Iso3D.fillCircle(canvas, optic, 2.0, primary);
        Iso3D.fillCircle(canvas, optic, 1.0, const Color(0xFFFEF08A));
      }

      if (nearSide > 0.0) drawSamMissilePod();
      if (ts >= 0.0) drawTwinVulcanGatlings();
      if (ts < 0.0) drawThermalDrum();
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `wep_alien` — Pilar de Dobra Prisma-Vazio: stepped hexagonal obsidian-chrome pedestal,
      // conductive spire with floating warp rings & 360° rotating prismatic tuning-fork head (`turretYaw`)
      // holding a Void Crystal between twin prongs (`ts = sin(turretYaw)` sorted)!
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.92,
        radiusTop: r * 0.72,
        zBottom: 0,
        zTop: r * 0.30,
        yaw: 0.35,
        wallColor: _veyrObsidian,
        roofColor: _veyrIndigo,
        rimColor: _veyrWarpCyan,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.64,
        radiusTop: r * 0.46,
        zBottom: r * 0.30,
        zTop: r * 0.56,
        yaw: 0.35,
        wallColor: _veyrIndigo,
        roofColor: _veyrChromeShade,
        rimColor: _veyrChrome,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.36,
        radiusTop: r * 0.24,
        zBottom: r * 0.56,
        zTop: r * 1.04,
        yaw: 0.35,
        wallColor: _veyrObsidian,
        roofColor: _veyrChrome,
        rimColor: _veyrQuasarViolet,
      );
      for (final rz in const <double>[0.70, 0.90]) {
        final ry = cy - r * rz * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, ry),
            width: r * 0.88,
            height: r * 0.88 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(rz < 0.8 ? _veyrWarpCyan : _veyrMagenta, 0.84),
          1.4,
        );
      }

      final tc = math.cos(turretYaw);
      final ts = math.sin(turretYaw);
      final forkZ = r * 1.18;
      final farSide = tc >= 0.0 ? -0.26 : 0.26;

      void drawTuningForkProngs() {
        for (var pass = 0; pass < 2; pass++) {
          final side = pass == 0 ? farSide : -farSide;
          final pRoot = Iso3D.project(cx, cy, -r * 0.14, side * r * 0.65, forkZ - r * 0.06, tc, ts);
          final pElbow = Iso3D.project(cx, cy, r * 0.36, side * r * 1.12, forkZ + r * 0.02, tc, ts);
          final pTip = Iso3D.project(cx, cy, r * 1.24, side * r * 0.78, forkZ + r * 0.04, tc, ts);
          Iso3D.drawLineRound(canvas, pRoot, pElbow, _veyrChrome, 3.0);
          Iso3D.drawLineRound(canvas, pElbow, pTip, _veyrChrome, 2.6);
          Iso3D.drawLineRound(canvas, pElbow, pTip, _veyrQuasarViolet, 1.2);
          Iso3D.fillCircle(canvas, pTip, 2.3, _veyrWarpCyan);
          Iso3D.fillCircle(canvas, pTip, 1.1, _veyrNeutronWhite);
        }
        final beamFocus = Iso3D.project(cx, cy, r * 0.88, 0, forkZ + r * 0.04, tc, ts);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: beamFocus, width: r * 0.38, height: r * 0.26),
          _veyrWarpCyan,
          1.4,
        );
        Iso3D.fillCircle(canvas, beamFocus, 1.8, _veyrQuasarCore);
      }

      if (ts < 0.0) drawTuningForkProngs();
      // Rotating prismatic cradle + suspended Void Crystal
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.42,
        radiusTop: r * 0.34,
        zBottom: r * 1.02,
        zTop: r * 1.20,
        yaw: turretYaw,
        stretchX: 1.18,
        wallColor: _veyrIndigo,
        roofColor: _veyrChrome,
        rimColor: _veyrWarpCyan,
      );
      final voidCrystalPt = Iso3D.project(cx, cy, r * 0.34, 0, forkZ + r * 0.08, tc, ts);
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: voidCrystalPt.dx,
        cy: voidCrystalPt.dy,
        zCenter: 0,
        radius: r * 0.30,
        halfHeight: r * 0.40,
        spinAngle: turretYaw + visualTime * 0.5,
        primary: primary,
        accent: accent,
      );
      if (ts >= 0.0) drawTuningForkProngs();
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `wep_gaia` — Espinho Cuspidor Neuro-Ácido: segmented armored bio-stalk anchored by
      // 4 fossil-ivory root-talons, pressurized lime acid sacs & 360° rotating head (`turretYaw`)
      // with strictly `wy`-sorted triple mandibles & twin neuro-acid stingers!
      void drawRootTalons(bool frontPass) {
        for (var k = 0; k < 4; k++) {
          final ra = _iso45 + k * (math.pi * 0.5);
          final isFront = math.sin(ra) >= 0.0;
          if (isFront != frontPass) continue;
          final rBase = Offset(
            cx + math.cos(ra) * r * 0.60,
            cy +
                math.sin(ra) * r * 0.60 * Iso3D.tiltY -
                r * 0.16 * Iso3D.zScale,
          );
          final rClaw = Offset(
            cx + math.cos(ra) * r * 1.08,
            cy + math.sin(ra) * r * 1.08 * Iso3D.tiltY,
          );
          Iso3D.drawLineRound(canvas, rBase, rClaw, _gaiaBoneTan, 3.3);
          Iso3D.drawLineRound(
            canvas,
            Offset.lerp(rBase, rClaw, 0.45)!,
            rClaw,
            _gaiaIvory,
            2.0,
          );
        }
      }

      void drawAcidSacs(bool frontPass) {
        for (var k = 0; k < 3; k++) {
          final sa = 0.5 + k * (2.0 * math.pi / 3.0);
          final isFront = math.sin(sa) >= 0.0;
          if (isFront != frontPass) continue;
          final sx = cx + math.cos(sa) * r * 0.68;
          final sy = cy + math.sin(sa) * r * 0.68 * Iso3D.tiltY;
          Iso3D.drawDome3D(
            canvas,
            cx: sx,
            cy: sy,
            zBase: r * 0.18,
            radius: r * 0.25,
            fullSphere: true,
            domeColor: _gaiaLime,
            collarColor: _gaiaEmerald,
          );
        }
      }

      drawRootTalons(false);
      drawAcidSacs(false);
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.90,
        radiusTop: r * 0.58,
        zBottom: 0,
        zTop: r * 0.58,
        yaw: _iso45 * 0.5,
        wallColor: _gaiaCarapaceDark,
        roofColor: _gaiaBoneTan,
        rimColor: _gaiaEmerald,
      );
      drawAcidSacs(true);
      drawRootTalons(true);

      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final headZ = r * 0.90;

      void drawMandiblesAndTwinStingers() {
        void drawLateralMandible(double side) {
          final mBase = Iso3D.project(
            cx,
            cy,
            r * 0.34,
            side * r * 0.36,
            headZ - r * 0.04,
            c,
            s,
          );
          final mTip = Iso3D.project(
            cx,
            cy,
            r * 1.06,
            side * r * 0.20,
            headZ - r * 0.10,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, mBase, mTip, _gaiaIvory, 2.2);
        }

        void drawNeuroAcidStinger(double sideScale) {
          final st0 =
              Iso3D.project(cx, cy, r * 0.32, sideScale * r, headZ, c, s);
          final st1 = Iso3D.project(
            cx,
            cy,
            r * 1.24,
            sideScale * r,
            headZ + r * 0.04,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, st0, st1, _gaiaCarapaceDark, 3.0);
          Iso3D.drawLineRound(canvas, st0, st1, _gaiaLime, 1.4);
          Iso3D.fillCircle(canvas, st1, 2.2, _gaiaLime);
          Iso3D.fillCircle(canvas, st1, 1.1, _gaiaAmber);
        }

        // Strict monotonic `wy` depth order: far mandible -> far stinger -> dorsal hook -> near stinger -> near mandible!
        drawLateralMandible(farSide);
        drawNeuroAcidStinger(farSide * 0.16);
        final dBase =
            Iso3D.project(cx, cy, r * 0.30, 0, headZ + r * 0.20, c, s);
        final dTip =
            Iso3D.project(cx, cy, r * 0.96, 0, headZ + r * 0.12, c, s);
        Iso3D.drawLineRound(canvas, dBase, dTip, _gaiaIvory, 2.0);
        drawNeuroAcidStinger(nearSide * 0.16);
        drawLateralMandible(nearSide);
      }

      if (s < 0.0) drawMandiblesAndTwinStingers();
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.54,
        radiusTop: r * 0.40,
        zBottom: r * 0.58,
        zTop: r * 1.12,
        yaw: turretYaw,
        stretchX: 1.16,
        wallColor: _gaiaCarapaceMid,
        roofColor: _gaiaEmerald,
        rimColor: _gaiaLime,
      );
      final eyeNode = Iso3D.project(cx, cy, r * 0.22, 0, r * 1.14, c, s);
      Iso3D.fillCircle(canvas, eyeNode, 2.2, _gaiaAmber);
      Iso3D.fillCircle(canvas, eyeNode, 1.1, _gaiaSynapseCyan);
      if (s >= 0.0) drawMandiblesAndTwinStingers();
      return;
    }

    // 1. Stationary armored 3D pedestal
    final pedestalWall = switch (faction) {
      FactionId.gaiaMonster => const Color(0xFF065F46),
      FactionId.phageVirus => const Color(0xFF4A1D46),
      _ => const Color(0xFF1E293B),
    };
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides:
          faction == FactionId.astralAlien || faction == FactionId.phageVirus
              ? 6
              : 8,
      radiusBottom: r * 0.88,
      radiusTop: r * 0.62,
      zBottom: 0,
      zTop: r * 0.52,
      yaw: _iso45 * 0.5,
      wallColor: pedestalWall,
      rimColor: primary,
    );

    // 2. Independently rotating 3D turret head at `z = r * 0.52..0.95`
    final c = math.cos(turretYaw);
    final s = math.sin(turretYaw);
    final headZ = r * 0.72;

    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: turretYaw,
      zBottom: r * 0.52,
      zTop: r * 0.92,
      halfLenX: r * 0.48,
      halfWidY: r * 0.40,
      topTaper: 0.82,
      baseColor: primary,
      topColor: Iso3D.tint(primary, Colors.white, 0.35),
      rimColor: accent,
    );

    // Twin 3D barrels (`images (1).jpg`, `outlive2.jpg`, `outlive-02.webp`)
    final barrelCol = faction == FactionId.astralAlien ? primary : Colors.white;
    for (final side in const <double>[-0.20, 0.20]) {
      final muzzleStart =
          Iso3D.project(cx, cy, r * 0.28, side * r, headZ, c, s);
      final muzzleEnd = Iso3D.project(cx, cy, r * 1.28, side * r, headZ, c, s);
      Iso3D.drawLineRound(canvas, muzzleStart, muzzleEnd, barrelCol, 2.8);
      Iso3D.fillCircle(canvas, muzzleEnd, 2.0, accent);
    }
  }
}
