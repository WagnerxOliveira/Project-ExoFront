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

  /// Renders the central 3D segmented steel-and-photon tactical bridge across the
  /// Crystal Lakes (inspired directly by the wooden/steel bridge in `REFERENCIAS/7AY3QUFDZVPHZKCJSAODGQ5PJQ.png`).
  static void renderBridge3D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double widthPx,
    required double heightPx,
    required double visualTime,
  }) {
    final wPx = widthPx.round().clamp(8, 511);
    final hQ = (heightPx * 0.25).round().clamp(1, 31);
    final animQ = ((visualTime * 4.0).floor()) & 7;
    final packedKey = Iso3D.packModelKey(
      specCode: 950,
      radiusPx: wPx,
      yawQ: hQ,
      animQ: animQ,
    );
    if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) return;

    final cycleRad = (animQ / 8.0) * (2.0 * math.pi);
    Iso3D.recordAndDrawModel3D(
      canvas,
      cx: cx,
      cy: cy,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) => _recordBridge3DAtOrigin(
        mc,
        widthPx: widthPx,
        heightPx: heightPx,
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
    // Bridge pilings & dark water shadow underneath
    final shadowRect = Rect.fromCenter(
      center: const Offset(cx + 4, cy + 7),
      width: widthPx * 1.02,
      height: heightPx * 1.05,
    );
    Iso3D.fillPaint.color = const Color(0x66020810);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shadowRect, const Radius.circular(12)),
      Iso3D.fillPaint,
    );

    // Extruded bridge abutment side walls
    final deckRect = Rect.fromCenter(
      center: Offset.zero,
      width: widthPx,
      height: heightPx,
    );
    final sideWall = Rect.fromLTRB(
      deckRect.left,
      deckRect.bottom - 4,
      deckRect.right,
      deckRect.bottom + 6,
    );
    Iso3D.fillPaint.color = const Color(0xFF1E293B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sideWall, const Radius.circular(6)),
      Iso3D.fillPaint,
    );

    // Main armored deck surface
    Iso3D.fillPaint.color = const Color(0xFF334155);
    canvas.drawRRect(
      RRect.fromRectAndRadius(deckRect, const Radius.circular(8)),
      Iso3D.fillPaint,
    );

    // Segmented transverse 3D deck planks (Outlive bridge signature!)
    const plankCount = 14;
    for (var p = 1; p < plankCount; p++) {
      final x = deckRect.left + (deckRect.width * p) / plankCount;
      Iso3D.drawLineButt(
        canvas,
        Offset(x, deckRect.top + 3),
        Offset(x, deckRect.bottom - 3),
        const Color(0x880F172A),
        1.6,
      );
      Iso3D.drawLineButt(
        canvas,
        Offset(x + 1.4, deckRect.top + 3),
        Offset(x + 1.4, deckRect.bottom - 3),
        const Color(0x3894A3B8),
        1.0,
      );
    }

    // Elevated top & bottom 3D guardrails + pulsing cyan photon guide strips
    final pulse = 0.55 + 0.45 * math.sin(cycleRad);
    final guideCol =
        Iso3D.withAlpha(const Color(0xFF00E5FF), 0.35 + 0.35 * pulse);
    for (final railY in <double>[deckRect.top + 2.5, deckRect.bottom - 2.5]) {
      Iso3D.drawLineRound(
        canvas,
        Offset(deckRect.left + 4, railY - 2.5),
        Offset(deckRect.right - 4, railY - 2.5),
        const Color(0xFF64748B),
        3.2,
      );
      Iso3D.drawLineButt(
        canvas,
        Offset(deckRect.left + 8, railY),
        Offset(deckRect.right - 8, railY),
        guideCol,
        1.6,
      );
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
    final radiusPx = radius.round().clamp(4, 511);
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
    if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) return;

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    Iso3D.recordAndDrawModel3D(
      canvas,
      cx: cx,
      cy: cy,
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
          width: radius * 2.35,
          depth: radius * 2.25,
        );
        // Octagonal pearl-titanium terrace foundation
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: radius * 1.08,
          radiusTop: radius * 0.96,
          zBottom: 0,
          zTop: radius * 0.38,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF334155),
          roofColor: const Color(0xFFCBD5E1),
          rimColor: const Color(0xFF38BDF8),
        );
        // Geodesic pearl solar dome + golden skylight collar
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: radius * 0.38,
          radius: radius * 0.76,
          domeColor: const Color(0xFFE2E8F0),
          collarColor: const Color(0xFFFACC15),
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
    // 3D beveled hexagonal sub-crustal socket rim
    Iso3D.drawPrism3D(
      canvas,
      cx: cx,
      cy: cy,
      sides: 6,
      radiusBottom: r * 1.05,
      radiusTop: r * 0.88,
      zBottom: 0,
      zTop: r * 0.22,
      yaw: 0.2,
      wallColor: const Color(0xFF1E293B),
      roofColor: const Color(0xFF0F172A),
      rimColor: const Color(0xFF10B981),
    );
    // 3 converging TerraVein current nodes (Cyan, Emerald, Solar Gold)
    const veinCols = <Color>[
      Color(0xFF00E5FF),
      Color(0xFF10B981),
      Color(0xFFFACC15),
    ];
    final centerPt = Offset(cx, cy - r * 0.22 * Iso3D.zScale);
    for (var k = 0; k < 3; k++) {
      final a = visualTime * 1.0 + k * (2 * math.pi / 3);
      final nx = cx + math.cos(a) * r * 0.68;
      final ny =
          cy + math.sin(a) * r * 0.68 * Iso3D.tiltY - r * 0.22 * Iso3D.zScale;
      Iso3D.drawLineButt(
        canvas,
        Offset(nx, ny),
        centerPt,
        Iso3D.withAlpha(veinCols[k], 0.72 * pulse),
        1.8,
      );
      Iso3D.fillCircle(canvas, Offset(nx, ny), 2.4, veinCols[k]);
    }
    // Central glowing socket aperture
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: centerPt,
        width: r * 0.75,
        height: r * 0.75 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(const Color(0xFF00E5FF), 0.45 * pulse),
    );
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
        // X-shaped 4-claw dark-titanium dock (`ol4.jpg`) + rotating Tesseract cube
        for (var k = 0; k < 4; k++) {
          final a = _iso45 + k * (math.pi * 0.5);
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: a,
            bx: r * 0.62,
            by: 0,
            zBottom: 0,
            zTop: r * 0.28,
            halfLenX: r * 0.42,
            halfWidY: r * 0.18,
            baseColor: const Color(0xFF1E293B),
            topColor: const Color(0xFF475569),
            rimColor: primary,
          );
        }
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: visualTime * 0.5,
          zBottom: r * 0.55 + hoverZ,
          zTop: r * 1.32 + hoverZ,
          halfLenX: r * 0.42,
          halfWidY: r * 0.42,
          baseColor: primary,
          topColor: Colors.white,
          rimColor: accent,
        );

      case FactionId.chromeCyborg:
        // Heavy thermal turbine base + hydraulic pistons + blazing crimson prism
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.72,
          zBottom: 0,
          zTop: r * 0.40,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: accent,
        );
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: r * 1.02 + hoverZ,
          radius: r * 0.58,
          halfHeight: r * 0.76,
          spinAngle: -visualTime * 0.5,
          primary: primary,
          accent: accent,
        );

      case FactionId.astralAlien:
        // Tripod dark-chrome plasma extractor with magenta pods & spinning rotor (`outlive2.jpg`)
        for (var k = 0; k < 3; k++) {
          final a = 0.4 + k * (2 * math.pi / 3);
          Iso3D.drawArticulatedLeg3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: a,
            hipLx: r * 0.25,
            hipLy: 0,
            hipLz: r * 0.55,
            footLx: r * 1.08,
            footLy: 0,
            kneeLiftZ: r * 0.15,
            femurColor: const Color(0xFF334155),
            tibiaColor: const Color(0xFF1E293B),
            jointGlow: primary,
            thickness: 2.6,
          );
        }
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: r * 1.05 + hoverZ,
          radius: r * 0.54,
          halfHeight: r * 0.78,
          spinAngle: visualTime * 0.5,
          primary: primary,
          accent: accent,
        );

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
        // Bioelectric discharge arc from crystal center to active petal
        final arcIdx = ((visualTime * 3.0).floor()) % 6;
        final aa = 0.26 + arcIdx * (math.pi / 3.0);
        final arcTip = Offset(
          cx + math.cos(aa) * r * 0.76,
          cy +
              math.sin(aa) * r * 0.76 * Iso3D.tiltY -
              r * 0.72 * Iso3D.zScale,
        );
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, eqY),
          arcTip,
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.85),
          1.3,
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
        // Iconic dark-titanium Triangular Manta Citadel (`gameon_nota-outlive25`)!
        for (final side in const <double>[-0.82, 0.82]) {
          Iso3D.drawDome3D(
            canvas,
            cx: cx + side * r,
            cy: cy - r * 0.12,
            zBase: r * 0.15,
            radius: r * 0.30,
            fullSphere: true,
            domeColor: const Color(0xFF94A3B8),
            collarColor: primary,
          );
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 3,
          radiusBottom: r * 1.32,
          radiusTop: r * 0.88,
          zBottom: 0,
          zTop: r * 0.62,
          yaw: math.pi * 0.5, // Apex pointing forward-south like Outlive 25!
          stretchX: 1.12,
          wallColor: const Color(0xFF1E293B),
          roofColor: const Color(0xFF334155),
          rimColor: primary,
          rimWidth: 1.6,
        );
        // Twin front yellow/black hazard ramps (`gameon_nota-outlive25`)
        for (final ry in const <double>[-0.34, 0.34]) {
          Iso3D.drawHazardRamp3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: math.pi * 0.5,
            startX: r * 0.52,
            endX: r * 1.18,
            offsetY: ry * r,
            halfWidth: r * 0.18,
            zHigh: r * 0.45,
          );
        }
        // Central dark-violet/cyan quantum dome
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy - r * 0.08,
          zBase: r * 0.62,
          radius: r * 0.46,
          domeColor: const Color(0xFF38BDF8),
          collarColor: accent,
        );

      case FactionId.chromeCyborg:
        // Ribbed heavy steel Foundry (`gameon_nota-outlive25` + `images (1).jpg`):
        // Twin tall smokestacks + molten orange furnace core + pressurized sphere!
        for (final sxOff in const <double>[-0.58, -0.18]) {
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: cx + sxOff * r,
            cy: cy - r * 0.42,
            radiusBottom: r * 0.18,
            radiusTop: r * 0.14,
            zBottom: r * 0.35,
            zTop: r * 1.38,
            bodyColor: const Color(0xFF71717A),
            bandColor: primary,
            innerCoreColor: accent,
          );
          // Rising industrial furnace exhaust puffs from twin smokestacks (`images (1).jpg`)
          final puffPhase =
              ((visualTime / (2.0 * math.pi)) + (sxOff < -0.3 ? 0.0 : 0.5)) %
                  1.0;
          final puffY = (cy - r * 0.42) -
              (r * 1.38 + puffPhase * r * 0.55) * Iso3D.zScale;
          final pAlpha = ((1.0 - puffPhase) * 0.42 * 255.0).round().clamp(0, 255);
          Iso3D.fillCircle(
            canvas,
            Offset(cx + sxOff * r + puffPhase * 3.0, puffY),
            2.2 + puffPhase * 3.2,
            Color.fromARGB(pAlpha, 148, 163, 184),
          );
        }
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          zBottom: 0,
          zTop: r * 0.68,
          halfLenX: r * 0.92,
          halfWidY: r * 0.86,
          topTaper: 0.86,
          baseColor: const Color(0xFF27272A),
          topColor: const Color(0xFF3F3F46),
          rimColor: primary,
        );
        // Incandescent molten orange furnace maw on front wall
        final mawCenter = Offset(
          cx + r * 0.22,
          cy + r * 0.28 - r * 0.22 * Iso3D.zScale,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: mawCenter, width: r * 0.55, height: r * 0.34),
          const Color(0xFFFB923C),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: mawCenter, width: r * 0.32, height: r * 0.18),
          const Color(0xFFFEF08A),
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx + r * 0.62,
          cy: cy + r * 0.12,
          zBase: r * 0.20,
          radius: r * 0.32,
          fullSphere: true,
          domeColor: const Color(0xFFD4D4D8),
          collarColor: accent,
        );

      case FactionId.astralAlien:
        // Dark-chrome Pinnacle + glowing violet/magenta plasma cylinders (`outlive2.jpg`)
        for (final pxOff in const <double>[-0.68, 0.68]) {
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: cx + pxOff * r,
            cy: cy - r * 0.15,
            radiusBottom: r * 0.22,
            radiusTop: r * 0.20,
            zBottom: 0,
            zTop: r * 0.92,
            bodyColor: primary,
            bandColor: accent,
            innerCoreColor: Colors.white,
          );
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 1.12,
          radiusTop: r * 0.52,
          zBottom: 0,
          zTop: r * 1.05,
          yaw: 0.3,
          wallColor: const Color(0xFF1E1B4B),
          roofColor: const Color(0xFF312E81),
          rimColor: accent,
        );
        // Spinning orbital warp ring
        canvas.save();
        canvas.translate(cx, cy - r * 0.72 * Iso3D.zScale);
        canvas.rotate(math.sin(visualTime * 1.0) * 0.18);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.85,
            height: r * 1.85 * Iso3D.tiltY * 0.65,
          ),
          Iso3D.withAlpha(accent, 0.82),
          2.2,
        );
        canvas.restore();
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: r * 1.32,
          radius: r * 0.34,
          halfHeight: r * 0.44,
          spinAngle: visualTime * 0.5,
          primary: primary,
          accent: accent,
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

        // Glowing cyan-emerald bio-genesis lagoon in the heart of the nest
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
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.88),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 0.36,
            height: r * 0.22,
          ),
          Iso3D.withAlpha(Colors.white, 0.90),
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
              _gaiaSynapseCyan,
              1.2,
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
          domeColor: _gaiaSynapseCyan,
          collarColor: _gaiaLime,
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
        // Twin Chrome Reactor Spheres (`gameon_nota-outlive25`) + X-Docking Pad (`images (1).jpg`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 4,
          radiusBottom: r * 1.12,
          radiusTop: r * 0.98,
          zBottom: 0,
          zTop: r * 0.34,
          yaw: _iso45,
          wallColor: const Color(0xFF1E293B),
          roofColor: const Color(0xFF334155),
          rimColor: primary,
        );
        for (final sxOff in const <double>[-0.38, 0.38]) {
          Iso3D.drawDome3D(
            canvas,
            cx: cx + sxOff * r,
            cy: cy - sxOff * r * 0.18,
            zBase: r * 0.34,
            radius: r * 0.42,
            fullSphere: true,
            domeColor: const Color(0xFFCBD5E1),
            collarColor: primary,
          );
        }

      case FactionId.chromeCyborg:
        // Armored Elevated Helipad with yellow `H` marking (`outlive-25-4`) + rotating ATC radar!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.96,
          zBottom: 0,
          zTop: r * 0.45,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: accent,
        );
        final deckY = cy - r * 0.45 * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, deckY),
            width: r * 1.25,
            height: r * 1.25 * Iso3D.tiltY,
          ),
          const Color(0xFFFACC15),
          1.6,
        );
        // Iconic `H` marking on flight deck
        Iso3D.squareStrokePaint
          ..color = const Color(0xFFFACC15)
          ..strokeWidth = 2.2;
        canvas.drawLine(
          Offset(cx - r * 0.22, deckY - r * 0.18),
          Offset(cx - r * 0.22, deckY + r * 0.18),
          Iso3D.squareStrokePaint,
        );
        canvas.drawLine(
          Offset(cx + r * 0.22, deckY - r * 0.18),
          Offset(cx + r * 0.22, deckY + r * 0.18),
          Iso3D.squareStrokePaint,
        );
        canvas.drawLine(
          Offset(cx - r * 0.22, deckY),
          Offset(cx + r * 0.22, deckY),
          Iso3D.squareStrokePaint,
        );
        // Rotating 3D ATC Radar Mast on rear-left corner (`images.jpg` & `outlive-25-4`)
        final mastX = cx - r * 0.64;
        final mastY = cy - r * 0.26;
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: mastX,
          cy: mastY,
          radiusBottom: r * 0.14,
          radiusTop: r * 0.10,
          zBottom: r * 0.45,
          zTop: r * 0.96,
          bodyColor: const Color(0xFF52525B),
          bandColor: primary,
        );
        final dishCenter = Offset(mastX, mastY - r * 1.02 * Iso3D.zScale);
        final dishAng = visualTime * 0.5;
        final dishDx = math.cos(dishAng) * r * 0.28;
        final dishDy = math.sin(dishAng) * r * 0.28 * Iso3D.tiltY;
        Iso3D.drawLineRound(
          canvas,
          dishCenter - Offset(dishDx, dishDy),
          dishCenter + Offset(dishDx, dishDy),
          const Color(0xFFE2E8F0),
          2.6,
        );
        Iso3D.fillCircle(canvas, dishCenter, 2.0, primary);

      case FactionId.astralAlien:
        // Concentric Ring Matrix (`ol4.jpg`) + Violet Plasma Core (`outlive2.jpg`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 10,
          radiusBottom: r * 1.06,
          radiusTop: r * 0.92,
          zBottom: 0,
          zTop: r * 0.36,
          wallColor: const Color(0xFF1E1B4B),
          roofColor: const Color(0xFF312E81),
          rimColor: accent,
        );
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: r * 0.36,
          radius: r * 0.52,
          domeColor: primary,
          collarColor: accent,
        );
        final ringY = cy - r * 0.85 * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, ringY),
            width: r * 1.65,
            height: r * 1.65 * Iso3D.tiltY,
          ),
          accent,
          2.0,
        );

      case FactionId.gaiaMonster:
        // `rea_gaia` — Abóbada Incubadora Trovão-Vivo: basal bone-rimmed platform,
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
          wallColor: _gaiaBoneTan,
          roofColor: _gaiaCarapaceMid,
          rimColor: _gaiaIvory,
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
          _gaiaBoneTan,
          1.8,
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
          // Fossil-ivory rib arches + translucent incubation chamber dome
          for (final ry in const <double>[-0.32, 0.0, 0.32]) {
            final ribL = Offset(
              vCx - r * 0.30,
              vCy + ry * r * Iso3D.tiltY - r * 0.32 * Iso3D.zScale,
            );
            final ribTop = Offset(
              vCx,
              vCy + ry * r * Iso3D.tiltY - r * 0.84 * Iso3D.zScale,
            );
            final ribR = Offset(
              vCx + r * 0.30,
              vCy + ry * r * Iso3D.tiltY - r * 0.32 * Iso3D.zScale,
            );
            Iso3D.drawLineRound(canvas, ribL, ribTop, _gaiaIvory, 1.8);
            Iso3D.drawLineRound(canvas, ribTop, ribR, _gaiaIvory, 1.8);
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

    if (faction == FactionId.gaiaMonster) {
      // `wep_gaia` — Espinho Cuspidor Neuro-Ácido: armored root pedestal anchored by 4 fossil-ivory
      // root-talons, pressurized lateral lime acid sacs + 360° rotating chitinous head (`turretYaw`)!
      void drawRootTalons(bool frontPass) {
        for (var k = 0; k < 4; k++) {
          final ra = _iso45 + k * (math.pi * 0.5);
          final isFront = math.sin(ra) >= 0.0;
          if (isFront != frontPass) continue;
          final rBase = Offset(
            cx + math.cos(ra) * r * 0.62,
            cy +
                math.sin(ra) * r * 0.62 * Iso3D.tiltY -
                r * 0.14 * Iso3D.zScale,
          );
          final rClaw = Offset(
            cx + math.cos(ra) * r * 1.06,
            cy + math.sin(ra) * r * 1.06 * Iso3D.tiltY,
          );
          Iso3D.drawLineRound(canvas, rBase, rClaw, _gaiaBoneTan, 3.2);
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
            zBase: r * 0.14,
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
        radiusTop: r * 0.62,
        zBottom: 0,
        zTop: r * 0.48,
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
      final headZ = r * 0.78;

      void drawMandiblesAndTwinStingers() {
        // Triple fossil-ivory mandibles (far lateral -> dorsal hook -> near lateral)
        for (final side in <double>[farSide, nearSide]) {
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
            r * 1.04,
            side * r * 0.20,
            headZ - r * 0.08,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, mBase, mTip, _gaiaIvory, 2.2);
        }
        final dBase =
            Iso3D.project(cx, cy, r * 0.30, 0, headZ + r * 0.20, c, s);
        final dTip =
            Iso3D.project(cx, cy, r * 0.96, 0, headZ + r * 0.12, c, s);
        Iso3D.drawLineRound(canvas, dBase, dTip, _gaiaIvory, 2.0);

        // Twin neuro-acid stinger barrels (far -> near)
        for (final side in <double>[farSide * 0.16, nearSide * 0.16]) {
          final st0 = Iso3D.project(cx, cy, r * 0.32, side * r, headZ, c, s);
          final st1 =
              Iso3D.project(cx, cy, r * 1.24, side * r, headZ + r * 0.04, c, s);
          Iso3D.drawLineRound(canvas, st0, st1, _gaiaCarapaceDark, 3.0);
          Iso3D.drawLineRound(canvas, st0, st1, _gaiaLime, 1.4);
          Iso3D.fillCircle(canvas, st1, 2.2, _gaiaLime);
          Iso3D.fillCircle(canvas, st1, 1.1, _gaiaAmber);
        }
      }

      if (s < 0.0) drawMandiblesAndTwinStingers();
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.54,
        radiusTop: r * 0.40,
        zBottom: r * 0.48,
        zTop: r * 0.96,
        yaw: turretYaw,
        stretchX: 1.15,
        wallColor: _gaiaCarapaceMid,
        roofColor: _gaiaEmerald,
        rimColor: _gaiaLime,
      );
      final eyeNode = Iso3D.project(cx, cy, r * 0.18, 0, r * 0.98, c, s);
      Iso3D.fillCircle(canvas, eyeNode, 2.0, _gaiaSynapseCyan);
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
