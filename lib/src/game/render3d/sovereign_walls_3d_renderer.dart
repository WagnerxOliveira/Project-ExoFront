import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';

/// 6 Faction-Exclusive 3D Defensive Walls (`wal_solar`..`wal_virus`) with Auto-Joining
/// Perimeter Connectors & **5 Progressive Visual HP Destruction Stages** (`v5.7.0+34`):
/// - Stage 0 (`100%–75% HP`): Intact fortified rampart with full energy crest/battlements
/// - Stage 1 (`74%–50% HP`): Surface fractures, charred impact scorch marks & intermittent sparks
/// - Stage 2 (`49%–25% HP`): Breached/sheared upper masonry chunks, exposed internal ribs & smoke
/// - Stage 3 (`24%–1% HP`): Critical crumbling half-core, flickering flames & heavy smoke plume
/// - Stage 4 (`0% HP`): Collapsed faction rubble ruin (used for destruction showcase & aftermath)
class SovereignWalls3DRenderer {
  SovereignWalls3DRenderer._();

  /// Maps continuous `hpRatio` (`0.0..1.0`) to canonical 5-stage destruction index (`0..4`).
  static int damageStageForHpRatio(double hpRatio) {
    if (hpRatio <= 0.001) return 4;
    if (hpRatio < 0.25) return 3;
    if (hpRatio < 0.50) return 2;
    if (hpRatio < 0.75) return 1;
    return 0;
  }

  static String stageLabelPtBr(int stage) => switch (stage) {
        0 => 'Estágio 1 • Íntegro (100%–75%)',
        1 => 'Estágio 2 • Fissurado (74%–50%)',
        2 => 'Estágio 3 • Rompido (49%–25%)',
        3 => 'Estágio 4 • Crítico / Chamas (24%–1%)',
        _ => 'Estágio 5 • Ruína / Destruído (0%)',
      };

  /// Renders a unique 3D Defensive Wall for [faction] at `(cx, cy)` with [hpRatio] and
  /// optional [connectMask] (`bit 0 = +X East`, `bit 1 = -X West`, `bit 2 = +Y South`, `bit 3 = -Y North`).
  static void renderWall3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required Color primary,
    required Color accent,
    required double visualTime,
    double hpRatio = 1.0,
    int connectMask = 0,
    int seedSlot = 0,
  }) {
    final stage = damageStageForHpRatio(hpRatio);
    final r = radius;
    final pulse = 0.55 + 0.45 * math.sin(visualTime * 3.1 + seedSlot * 0.7);

    // 1. Ground Contact Shadow
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx + 2.0, cy + 2.5),
        width: r * (stage == 4 ? 2.25 : 2.15),
        height: r * (stage == 4 ? 1.55 : 1.50),
      ),
      const Color(0x6E020617),
    );

    // Stage 4 (0% HP): Collapsed Rubble Ruin!
    if (stage == 4) {
      _renderCollapsedWallRubble(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        r: r,
        primary: primary,
        accent: accent,
        seedSlot: seedSlot,
      );
      return;
    }

    // Height shrinks slightly as top battlements are sheared off at Stage 2 & Stage 3!
    final heightScale = switch (stage) {
      0 => 1.00,
      1 => 0.96,
      2 => 0.78,
      _ => 0.54,
    };

    // 2. Auto-joining Perimeter Wall Segments (drawn behind/around core bastion pillar)
    if (connectMask != 0) {
      _renderWallConnectors(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        r: r,
        primary: primary,
        accent: accent,
        connectMask: connectMask,
        heightScale: heightScale,
        stage: stage,
        pulse: pulse,
      );
    }

    // 3. Unique Faction Core Wall Bastion Geometry
    switch (faction) {
      case FactionId.solarHuman:
        _renderSolarPrismaticWall(canvas, cx, cy, r, primary, accent, heightScale, stage, pulse);
      case FactionId.axiomMachine:
        _renderAxiomTesseractWall(canvas, cx, cy, r, primary, accent, heightScale, stage, pulse, visualTime);
      case FactionId.chromeCyborg:
        _renderCyborgForgeWall(canvas, cx, cy, r, primary, accent, heightScale, stage, pulse);
      case FactionId.astralAlien:
        _renderAstralVeyrWall(canvas, cx, cy, r, primary, accent, heightScale, stage, pulse, visualTime);
      case FactionId.gaiaMonster:
        _renderGaiaChitinWall(canvas, cx, cy, r, primary, accent, heightScale, stage, pulse);
      case FactionId.phageVirus:
      case FactionId.neutral:
        _renderPhageCapsidWall(canvas, cx, cy, r, primary, accent, heightScale, stage, pulse, visualTime);
    }

    // 4. Progressive Structural Damage Overlays (Cracks, Missing Chunks, Exposed Struts, Smoke & Flames)
    if (stage >= 1) {
      _renderWallDamageOverlay(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        r: r,
        heightScale: heightScale,
        stage: stage,
        visualTime: visualTime,
        seedSlot: seedSlot,
      );
    }
  }

  static const List<(int, double, double)> _connectorDirs8 =
      <(int, double, double)>[
    (8, 0.0, -1.0), // North (drawn first for Painter depth)
    (64, 1.0, -1.0), // North-East
    (128, -1.0, -1.0), // North-West
    (1, 1.0, 0.0), // East
    (2, -1.0, 0.0), // West
    (4, 0.0, 1.0), // South
    (16, 1.0, 1.0), // South-East
    (32, -1.0, 1.0), // South-West
  ];

  static void _renderWallConnectors(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required int connectMask,
    required double heightScale,
    required int stage,
    required double pulse,
  }) {
    final (topCol, sideDark, sideMid, trimCol) = switch (faction) {
      FactionId.solarHuman => (
          const Color(0xFFF1F5F9),
          const Color(0xFF94A3B8),
          const Color(0xFFCBD5E1),
          const Color(0xFFEAB308),
        ),
      FactionId.axiomMachine => (
          const Color(0xFF64748B),
          const Color(0xFF1E293B),
          const Color(0xFF334155),
          const Color(0xFF00E5FF),
        ),
      FactionId.chromeCyborg => (
          const Color(0xFF525E70),
          const Color(0xFF1A202C),
          const Color(0xFF374151),
          const Color(0xFFDC2626),
        ),
      FactionId.astralAlien => (
          const Color(0xFF5B21B6),
          const Color(0xFF1E1B4B),
          const Color(0xFF3B1D6A),
          const Color(0xFFC4B5FD),
        ),
      FactionId.gaiaMonster => (
          const Color(0xFF3A7D44),
          const Color(0xFF1B3420),
          const Color(0xFF285231),
          const Color(0xFFE6DBC3),
        ),
      FactionId.phageVirus || FactionId.neutral => (
          const Color(0xFF6B21A8),
          const Color(0xFF240B36),
          const Color(0xFF441366),
          const Color(0xFFF032E6),
        ),
    };

    // Exact world grid step (`wal_*` has collisionRadiusMilliCells = 720 -> r = 0.72 * cellSize).
    // Span slightly past 0.50 * cellPx (0.58 * cellPx) so contiguous 1x1 walls interlock with ZERO gap or seam!
    final cellPx = r / 0.72;
    final wallLift = r * 0.90 * heightScale * Iso3D.zScale;
    final halfThick = r * 0.58;
    final roofInset = r * 0.45;

    for (var i = 0; i < _connectorDirs8.length; i++) {
      final (bit, dx, dy) = _connectorDirs8[i];
      if ((connectMask & bit) == 0) continue;
      final isDiag = dx != 0.0 && dy != 0.0;
      // Avoid noisy diagonal spurs when two orthogonal neighbors already form a crisp solid 90° L-corner.
      if (isDiag) {
        final hBit = dx > 0 ? 1 : 2;
        final vBit = dy > 0 ? 4 : 8;
        if ((connectMask & hBit) != 0 || (connectMask & vBit) != 0) continue;
      }

      final ex = cx + dx * cellPx * 0.58;
      final ey = cy + dy * cellPx * 0.58;
      final invLen = isDiag ? 0.70710678 : 1.0;
      final nx = -dy * invLen;
      final ny = dx * invLen;

      final b0x = cx + nx * halfThick;
      final b0y = cy + ny * halfThick;
      final b1x = ex + nx * halfThick;
      final b1y = ey + ny * halfThick;
      final b2x = ex - nx * halfThick;
      final b2y = ey - ny * halfThick;
      final b3x = cx - nx * halfThick;
      final b3y = cy - ny * halfThick;

      final t0x = cx + nx * roofInset;
      final t0y = cy + ny * roofInset - wallLift;
      final t1x = ex + nx * roofInset;
      final t1y = ey + ny * roofInset - wallLift;
      final t2x = ex - nx * roofInset;
      final t2y = ey - ny * roofInset - wallLift;
      final t3x = cx - nx * roofInset;
      final t3y = cy - ny * roofInset - wallLift;

      // Ground skirt shadow anchoring the rampart seam cleanly
      Iso3D.scratchPath
        ..reset()
        ..moveTo(b0x + 1.5, b0y + 2.5)
        ..lineTo(b1x + 1.5, b1y + 2.5)
        ..lineTo(b2x + 1.5, b2y + 2.5)
        ..lineTo(b3x + 1.5, b3y + 2.5)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0x55020617));

      // Shaded vertical armor walls (both flanks for seamless cardinal/vertical/diagonal bevels)
      Iso3D.scratchPath
        ..reset()
        ..moveTo(b0x, b0y)
        ..lineTo(b1x, b1y)
        ..lineTo(t1x, t1y)
        ..lineTo(t0x, t0y)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, dy >= 0 ? sideMid : sideDark);

      Iso3D.scratchPath
        ..reset()
        ..moveTo(b2x, b2y)
        ..lineTo(b3x, b3y)
        ..lineTo(t3x, t3y)
        ..lineTo(t2x, t2y)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, dx >= 0 ? sideDark : sideMid);

      // South-facing thick end cap skirt for N/S vertical ramparts
      Iso3D.scratchPath
        ..reset()
        ..moveTo(b1x, b1y)
        ..lineTo(b2x, b2y)
        ..lineTo(t2x, t2y)
        ..lineTo(t1x, t1y)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, sideDark);

      // Lit upper armored parapet deck
      Iso3D.scratchPath
        ..reset()
        ..moveTo(t0x, t0y)
        ..lineTo(t1x, t1y)
        ..lineTo(t2x, t2y)
        ..lineTo(t3x, t3y)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, topCol);
      Iso3D.strokePath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(trimCol, 0.72), 1.0);

      // Continuous luminous crest barrier linking contiguous wall bastions
      if (stage <= 1) {
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, cy - wallLift),
          Offset(ex, ey - wallLift),
          Iso3D.withAlpha(stage == 0 ? primary : accent, 0.56 + 0.34 * pulse),
          stage == 0 ? 2.6 : 1.8,
        );
      }
    }
  }

  /// 1. `wal_solar` — Muralha Prismática Helioprisma (White-gold beveled hexagonal energy barrier)
  static void _renderSolarPrismaticWall(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color primary,
    Color accent,
    double hScale,
    int stage,
    double pulse,
  ) {
    // Stepped pearl-marble foundation plinth
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.84,
      halfWidY: r * 0.54,
      zBottom: 0.0,
      zTop: r * 0.36 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFFCBD5E1),
    );
    // Main gleaming white-gold prism bulkhead
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.72,
      halfWidY: r * 0.42,
      zBottom: r * 0.32 * hScale,
      zTop: r * 1.12 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFFF1F5F9),
    );
    // Twin golden solar pylons on flanks
    for (final sx in const <double>[-0.56, 0.56]) {
      Iso3D.drawBox3D(
        canvas,
        cx: cx + sx * r,
        cy: cy,
        halfLenX: r * 0.16,
        halfWidY: r * 0.48,
        zBottom: 0.0,
        zTop: r * (stage >= 2 && sx > 0 ? 0.82 : 1.28) * hScale,
        yaw: 0.0,
        baseColor: const Color(0xFFD97706),
      );
    }
    // Translucent cyan-gold photonic crest shield (dims/flickers on damage!)
    if (stage <= 2) {
      final crestY = cy - r * 1.24 * hScale * Iso3D.zScale;
      Iso3D.drawLineRound(
        canvas,
        Offset(cx - r * 0.56, crestY),
        Offset(cx + r * 0.56, crestY),
        Iso3D.withAlpha(primary, stage == 0 ? 0.88 : 0.42 * pulse),
        stage == 0 ? 3.2 : 1.8,
      );
      Iso3D.fillCircle(
        canvas,
        Offset(cx, crestY + r * 0.20),
        r * 0.16,
        Iso3D.withAlpha(accent, 0.65 + 0.30 * pulse),
      );
    }
  }

  /// 2. `wal_axiom` — Barricada Monolítica Tesseract (Dark titanium sloped slab + cyan laser lattice)
  static void _renderAxiomTesseractWall(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color primary,
    Color accent,
    double hScale,
    int stage,
    double pulse,
    double t,
  ) {
    // Heavy chrome-titanium angled bastion base
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.88,
      halfWidY: r * 0.56,
      zBottom: 0.0,
      zTop: r * 0.44 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFF1E293B),
    );
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.76,
      halfWidY: r * 0.40,
      zBottom: r * 0.40 * hScale,
      zTop: r * 1.18 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFF334155),
    );
    // Geometric cyan laser lattice lines etched into front armor
    if (stage <= 2) {
      final topY = cy - r * 1.16 * hScale * Iso3D.zScale;
      final midY = cy - r * 0.66 * hScale * Iso3D.zScale;
      final col = Iso3D.withAlpha(primary, (stage == 0 ? 0.85 : 0.48) * pulse);
      Iso3D.drawLineRound(canvas, Offset(cx - r * 0.62, topY), Offset(cx + r * 0.62, topY), col, 2.0);
      Iso3D.drawLineRound(canvas, Offset(cx - r * 0.52, midY), Offset(cx + r * 0.52, midY), col, 1.4);
      // Floating mini diamond node
      if (stage <= 1) {
        final hover = math.sin(t * 2.8) * 1.8;
        Iso3D.fillCircle(canvas, Offset(cx, topY - r * 0.22 + hover), r * 0.14, primary);
        Iso3D.fillCircle(canvas, Offset(cx, topY - r * 0.22 + hover), r * 0.07, accent);
      }
    }
  }

  /// 3. `wal_cyborg` — Muro Blindado Forja-Aço (Riveted gunmetal bunker, amber hazard stripes & laser wire)
  static void _renderCyborgForgeWall(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color primary,
    Color accent,
    double hScale,
    int stage,
    double pulse,
  ) {
    // Reinforced gunmetal concrete-steel bunker wall
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.86,
      halfWidY: r * 0.58,
      zBottom: 0.0,
      zTop: r * 1.06 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFF2D3644),
    );
    // Heavy steel merlons / battlements along crest
    for (final sx in const <double>[-0.58, 0.0, 0.58]) {
      if (stage >= 2 && sx == 0.0) continue; // Center merlon blasted away at Stage 2+!
      Iso3D.drawBox3D(
        canvas,
        cx: cx + sx * r,
        cy: cy,
        halfLenX: r * 0.20,
        halfWidY: r * 0.44,
        zBottom: r * 1.00 * hScale,
        zTop: r * 1.28 * hScale,
        yaw: 0.0,
        baseColor: const Color(0xFF475569),
      );
    }
    // Amber industrial hazard stripe + glowing crimson forge vent
    final ventY = cy - r * 0.52 * hScale * Iso3D.zScale;
    Iso3D.drawLineRound(
      canvas,
      Offset(cx - r * 0.64, ventY + r * 0.22),
      Offset(cx + r * 0.64, ventY + r * 0.22),
      const Color(0xFFF59E0B),
      2.2,
    );
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: Offset(cx, ventY), width: r * 0.46, height: r * 0.16),
      Iso3D.withAlpha(primary, 0.55 + 0.35 * pulse),
    );
    // Barbed laser-wire coil on top when intact/cracked
    if (stage <= 1) {
      final wireY = cy - r * 1.32 * hScale * Iso3D.zScale;
      Iso3D.drawLineRound(
        canvas,
        Offset(cx - r * 0.70, wireY),
        Offset(cx + r * 0.70, wireY),
        Iso3D.withAlpha(accent, 0.80),
        1.5,
      );
    }
  }

  /// 4. `wal_alien` — Velo Cristalino de Veyr (Violet obelisk pylons + magenta hard-light curtain)
  static void _renderAstralVeyrWall(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color primary,
    Color accent,
    double hScale,
    int stage,
    double pulse,
    double t,
  ) {
    // Low obsidian-violet rune pedestal
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.84,
      halfWidY: r * 0.46,
      zBottom: 0.0,
      zTop: r * 0.36 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFF2E1065),
    );
    // Twin crystalline obelisk pylons
    for (final sx in const <double>[-0.58, 0.58]) {
      final pylonH = r * (stage >= 3 && sx < 0 ? 0.68 : 1.36) * hScale;
      Iso3D.drawBox3D(
        canvas,
        cx: cx + sx * r,
        cy: cy,
        halfLenX: r * 0.18,
        halfWidY: r * 0.26,
        zBottom: r * 0.24 * hScale,
        zTop: pylonH,
        yaw: 0.0,
        baseColor: const Color(0xFF581C87),
      );
      Iso3D.fillCircle(
        canvas,
        Offset(cx + sx * r, cy - pylonH * Iso3D.zScale),
        r * 0.12,
        Iso3D.withAlpha(accent, 0.75 + 0.25 * pulse),
      );
    }
    // Shimmering magenta-violet gravitational hard-light wall membrane
    if (stage <= 2) {
      final botY = cy - r * 0.34 * hScale * Iso3D.zScale;
      final topY = cy - r * 1.24 * hScale * Iso3D.zScale;
      final alpha = stage == 0 ? 0.58 : (stage == 1 ? 0.42 : 0.22);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(cx - r * 0.48, botY)
        ..lineTo(cx + r * 0.48, botY)
        ..lineTo(cx + r * 0.48, topY)
        ..lineTo(cx - r * 0.48, topY)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(primary, alpha));
      final waveY = topY + (botY - topY) * (0.3 + 0.4 * (0.5 + 0.5 * math.sin(t * 3.5)));
      Iso3D.drawLineRound(
        canvas,
        Offset(cx - r * 0.48, waveY),
        Offset(cx + r * 0.48, waveY),
        Iso3D.withAlpha(accent, 0.75),
        1.6,
      );
    }
  }

  /// 5. `wal_gaia` — Espinhaço Quitinoso Vivo (Armored bone-carapace ribs + thorny vines + emerald nodes)
  static void _renderGaiaChitinWall(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color primary,
    Color accent,
    double hScale,
    int stage,
    double pulse,
  ) {
    // Organic mossy root mound base
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: Offset(cx, cy), width: r * 1.85, height: r * 1.10),
      const Color(0xFF1F3A26),
    );
    // 3 interlocking curved chitinous carapace plates
    final plates = <(double, double, Color)>[
      (-0.48, 1.05, const Color(0xFF3F4E30)),
      (0.48, 1.05, const Color(0xFF3F4E30)),
      (0.0, 1.28, const Color(0xFF53633D)),
    ];
    for (final p in plates) {
      if (stage >= 2 && p.$1 > 0.2) continue; // Right carapace rib shattered at Stage 2+!
      final px = cx + p.$1 * r;
      final ph = r * p.$2 * hScale;
      Iso3D.drawBox3D(
        canvas,
        cx: px,
        cy: cy,
        halfLenX: r * 0.26,
        halfWidY: r * 0.34,
        zBottom: 0.0,
        zTop: ph,
        yaw: 0.0,
        baseColor: p.$3,
      );
      // Curved bone crest horn at top
      final tip = Offset(px, cy - (ph + r * 0.24 * hScale) * Iso3D.zScale);
      Iso3D.drawLineRound(
        canvas,
        Offset(px, cy - ph * Iso3D.zScale),
        tip,
        const Color(0xFFD6D3B0),
        2.6,
      );
    }
    // Pulsing bioluminescent emerald heart nodules
    if (stage <= 2) {
      Iso3D.fillCircle(
        canvas,
        Offset(cx, cy - r * 0.62 * hScale * Iso3D.zScale),
        r * 0.16,
        Iso3D.withAlpha(primary, 0.72 + 0.25 * pulse),
      );
      Iso3D.fillCircle(
        canvas,
        Offset(cx, cy - r * 0.62 * hScale * Iso3D.zScale),
        r * 0.08,
        accent,
      );
    }
  }

  /// 6. `wal_virus` — Membrana Capsídica Ômega (Icosahedral chitin-gel lattice + neon filaments)
  static void _renderPhageCapsidWall(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color primary,
    Color accent,
    double hScale,
    int stage,
    double pulse,
    double t,
  ) {
    final breathe = 1.0 + 0.03 * math.sin(t * 3.6);
    // Organic capsid-gel bastion base
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      halfLenX: r * 0.80 * breathe,
      halfWidY: r * 0.50 * breathe,
      zBottom: 0.0,
      zTop: r * 0.96 * hScale,
      yaw: 0.0,
      baseColor: const Color(0xFF4A1942),
    );
    // Faceted icosahedral capsid spires
    for (final sx in const <double>[-0.44, 0.0, 0.44]) {
      if (stage >= 2 && sx < -0.2) continue;
      final sy = cy - r * (sx == 0.0 ? 1.14 : 0.94) * hScale * Iso3D.zScale;
      Iso3D.fillCircle(
        canvas,
        Offset(cx + sx * r, sy),
        r * (sx == 0.0 ? 0.28 : 0.22),
        const Color(0xFF831843),
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCircle(center: Offset(cx + sx * r, sy), radius: r * (sx == 0.0 ? 0.28 : 0.22)),
        Iso3D.withAlpha(accent, 0.65 + 0.30 * pulse),
        1.4,
      );
    }
    // Glowing emerald/magenta viral filament web
    if (stage <= 2) {
      final midY = cy - r * 0.56 * hScale * Iso3D.zScale;
      Iso3D.drawLineRound(
        canvas,
        Offset(cx - r * 0.62, midY),
        Offset(cx + r * 0.62, midY - r * 0.14),
        Iso3D.withAlpha(accent, 0.78),
        1.6,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset(cx - r * 0.52, midY + r * 0.16),
        Offset(cx + r * 0.56, midY + r * 0.06),
        Iso3D.withAlpha(primary, 0.78),
        1.4,
      );
    }
  }

  static void _renderWallDamageOverlay(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double heightScale,
    required int stage,
    required double visualTime,
    required int seedSlot,
  }) {
    final topY = cy - r * 0.85 * heightScale * Iso3D.zScale;
    final seed = (seedSlot & 7) * 0.71;

    // Stage 1+: Jagged structural cracks + dark scorch impact decal
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: Offset(cx - r * 0.16, topY + r * 0.18), width: r * 0.58, height: r * 0.34),
      const Color(0x88090D16),
    );
    Iso3D.drawLineRound(
      canvas,
      Offset(cx - r * 0.32, topY - r * 0.06),
      Offset(cx - r * 0.08, topY + r * 0.24),
      const Color(0xDD020617),
      1.7,
    );
    Iso3D.drawLineRound(
      canvas,
      Offset(cx - r * 0.08, topY + r * 0.24),
      Offset(cx + r * 0.16, topY + r * 0.10),
      const Color(0xDD020617),
      1.4,
    );

    // Stage 2+: Sheared missing masonry notch + exposed internal reinforcement rebar + smoke
    if (stage >= 2) {
      Iso3D.scratchPath
        ..reset()
        ..moveTo(cx + r * 0.06, topY - r * 0.26)
        ..lineTo(cx + r * 0.44, topY - r * 0.12)
        ..lineTo(cx + r * 0.34, topY + r * 0.26)
        ..lineTo(cx - r * 0.04, topY + r * 0.16)
        ..close();
      Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xE8060A12));
      Iso3D.drawLineRound(
        canvas,
        Offset(cx + r * 0.02, topY - r * 0.10),
        Offset(cx + r * 0.38, topY + r * 0.08),
        const Color(0xFF94A3B8),
        1.25,
      );

      // Rising volumetric dark smoke puffs
      final puffs = stage >= 3 ? 4 : 2;
      for (var k = 0; k < puffs; k++) {
        final phase = (visualTime * 0.85 + k / puffs + seed) % 1.0;
        final ox = cx + math.sin(visualTime * 2.2 + k * 1.9 + seed) * r * 0.28;
        final oy = topY - phase * r * 0.95;
        final pr = r * (0.16 + phase * 0.24);
        Iso3D.fillCircle(
          canvas,
          Offset(ox, oy),
          pr,
          Iso3D.withAlpha(const Color(0xFF111827), (1.0 - phase) * 0.62),
        );
        // Stage 3 (<25% HP): Active flickering flames!
        if (stage >= 3 && phase < 0.56) {
          final fade = (1.0 - phase / 0.56).clamp(0.0, 1.0);
          final flameOuter = faction == FactionId.phageVirus
              ? const Color(0xFFD946EF)
              : (faction == FactionId.gaiaMonster
                  ? const Color(0xFF84CC16)
                  : const Color(0xFFEA580C));
          Iso3D.fillCircle(
            canvas,
            Offset(ox, oy + 2.5),
            pr * 0.72,
            Iso3D.withAlpha(flameOuter, 0.88 * fade),
          );
          Iso3D.fillCircle(
            canvas,
            Offset(ox, oy + 3.5),
            pr * 0.42,
            Iso3D.withAlpha(const Color(0xFFFEF08A), 0.95 * fade),
          );
        }
      }
    }
  }

  /// Stage 4 (`0% HP`): Shattered faction rubble mound & charred crater!
  static void _renderCollapsedWallRubble(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required int seedSlot,
  }) {
    final chunkCol = switch (faction) {
      FactionId.solarHuman => const Color(0xFFCBD5E1),
      FactionId.axiomMachine => const Color(0xFF334155),
      FactionId.chromeCyborg => const Color(0xFF3B4252),
      FactionId.astralAlien => const Color(0xFF4C1D95),
      FactionId.gaiaMonster => const Color(0xFF4B5535),
      FactionId.phageVirus || FactionId.neutral => const Color(0xFF581C4F),
    };
    // Charred scorch crater bed
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: Offset(cx, cy), width: r * 1.95, height: r * 1.18),
      const Color(0xC00B111A),
    );
    // Scattered broken 3D wall slabs & severed struts
    const rubble = <(double, double, double, double)>[
      (-0.46, -0.10, 0.28, 0.20),
      (0.38, -0.16, 0.26, 0.24),
      (-0.10, 0.16, 0.34, 0.22),
      (0.42, 0.18, 0.20, 0.16),
      (-0.52, 0.20, 0.18, 0.14),
    ];
    for (final rb in rubble) {
      Iso3D.drawBox3D(
        canvas,
        cx: cx + rb.$1 * r,
        cy: cy + rb.$2 * r,
        halfLenX: rb.$3 * r,
        halfWidY: rb.$4 * r,
        zBottom: 0.0,
        zTop: r * (0.18 + rb.$4 * 0.45),
        yaw: 0.39,
        baseColor: chunkCol,
      );
    }
    // Faint dying energy ember spark
    Iso3D.fillCircle(
      canvas,
      Offset(cx - r * 0.08, cy + r * 0.04),
      r * 0.10,
      Iso3D.withAlpha(primary, 0.42),
    );
    Iso3D.drawLineRound(
      canvas,
      Offset(cx - r * 0.35, cy - r * 0.08),
      Offset(cx + r * 0.26, cy + r * 0.10),
      Iso3D.withAlpha(accent, 0.35),
      1.1,
    );
  }
}
