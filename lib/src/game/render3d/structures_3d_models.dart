import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'astral_skeletal_kinematics_dp.dart';
import 'axiom_skeletal_kinematics.dart';
import 'cyborg_skeletal_rig_3d.dart';
import 'gaia_feral_skeleton_rig.dart';
import 'biome_terrain_renderer.dart';
import 'iso_volumetric_primitives.dart';
import 'water_shader_renderer.dart';
import 'wind_field_dp.dart';
import 'phage_omega_skeleton_rig.dart';
import 'solar_skeletal_rig.dart';
import 'sovereign_walls_3d_renderer.dart';
import 'v610_blender_producers_renderer.dart';
import 'v600_blender_arsenal_renderer.dart';
import 'v640_blender_world_renderer.dart';
import 'v650_solar_citadel_renderer.dart';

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
  static const Color _axiomAbyss = Color(0xFF0F172A);
  static const Color _axiomTitanium = Color(0xFF1E293B);
  static const Color _axiomSlate = Color(0xFF334155);
  static const Color _axiomChrome = Color(0xFFCBD5E1);
  static const Color _axiomMirror = Color(0xFFF8FAFC);
  static const Color _axiomCyan = Color(0xFF38BDF8);
  static const Color _axiomQuantumCyan = Color(0xFF00E5FF);
  static const Color _axiomGlow = Color(0xFF67E8F9);

  /// Draws a true 4D Tesseract Hypercube (outer 3D cube + inner 3D cube + 8 diagonal
  /// 4D projection struts) faithful to `12_bas_axiom` & `14_str_crystal_axiom`.
  static void _drawAxiomTesseractCube4D(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double zCenter,
    required double outerHalf,
    required double spinYaw,
  }) {
    final c = math.cos(spinYaw);
    final s = math.sin(spinYaw);
    final innerHalf = outerHalf * 0.54;

    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: spinYaw,
      zBottom: zCenter - innerHalf,
      zTop: zCenter + innerHalf,
      halfLenX: innerHalf,
      halfWidY: innerHalf,
      baseColor: Iso3D.withAlpha(_axiomQuantumCyan, 0.72),
      topColor: Colors.white,
      rimColor: _axiomMirror,
      strokeWidth: 1.0,
    );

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
            Iso3D.withAlpha(_axiomGlow, 0.90),
            1.15,
          );
        }
      }
    }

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
      Iso3D.drawLineRound(canvas, p0, p1, edgeCol, 1.5);
      Iso3D.drawLineRound(canvas, p1, p2, edgeCol, 1.5);
      Iso3D.drawLineRound(canvas, p2, p3, edgeCol, 1.5);
      Iso3D.drawLineRound(canvas, p3, p0, edgeCol, 1.5);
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
        Iso3D.drawLineRound(canvas, bPt, tPt, _axiomCyan, 1.45);
      }
    }
  }

  static const Color _phageGunmetalDark = Color(0xFF1E252D);
  static const Color _phageGunmetalMid = Color(0xFF2E3743);
  static const Color _phageGunmetalLit = Color(0xFF4B5563);
  static const Color _phageRootDark = Color(0xFF4A1D46);
  static const Color _phageRootLit = Color(0xFF863A7B);
  static const Color _phageMagenta = Color(0xFFEC4899);
  static const Color _phageNeonPink = Color(0xFFF472B6);
  static const Color _phageTurquoise = Color(0xFF2DD4BF);
  static const Color _phageCyanCore = Color(0xFF67E8F9);
  static const Color _phageEmerald = Color(0xFF10B981);

  static final Shader _unitWaterShader = const RadialGradient(
    center: Alignment(-0.28, -0.32),
    radius: 0.96,
    colors: <Color>[
      Color(0xEE67E8F9),
      Color(0xEE06B6D4),
      Color(0xF00284C7),
      Color(0xF5083344),
    ],
    stops: <double>[0.0, 0.34, 0.68, 1.0],
  ).createShader(const Rect.fromLTRB(-1.0, -1.0, 1.0, 1.0));

  /// Live 60–144 FPS animated Hydro-Canyon water pass (`O(V_water)` frustum-culled, Zero-GC):
  /// renders flowing caustic light meshes, current streamlines, bridge-pier foam wakes,
  /// and refracted bioluminescent *TerraVein* pulses over the central river!
  static void renderLivingWaterOverlay3D(
    Canvas canvas, {
    required int mapW,
    required int mapH,
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    required double visualTime,
    required double windDirX,
  }) {
    final sxScale = mapW / 256.0;
    final syScale = mapH / 168.0;
    final srScale = math.max(0.45, math.min(sxScale, syScale));
    final riverCenterPx = 128.0 * sxScale * cellSize;
    final riverHalfSpanPx = 14.0 * sxScale * cellSize;
    if (riverCenterPx + riverHalfSpanPx < cullLeft ||
        riverCenterPx - riverHalfSpanPx > cullRight) {
      return;
    }

    final minYCell = ((cullTop / (syScale * cellSize)).floor()).clamp(16, 152);
    final maxYCell = ((cullBottom / (syScale * cellSize)).ceil()).clamp(16, 152);
    if (maxYCell <= minYCell) return;

    // 1. Flowing glowing current streamlines (scrolling downward along canyon spine)
    final flowOffset = (visualTime * 3.8) % 8.0;
    Iso3D.scratchPath.reset();
    Iso3D.scratchPathB.reset();
    final stepY = 4.0;
    final startRow = ((minYCell - 8) ~/ 4) * 4.0 + flowOffset;
    for (var yCell = startRow; yCell <= maxYCell + 4; yCell += stepY) {
      if (yCell < 18.0 || yCell > 149.0) continue;
      final spineX = 128.0 + math.sin((yCell - 84.0) * 0.085) * 1.65;
      final nextY = yCell + 2.6;
      final nextSpineX = 128.0 + math.sin((nextY - 84.0) * 0.085) * 1.65;
      final wave = math.sin(yCell * 0.45 + visualTime * 2.4) * 0.65;

      // Primary turquoise caustic ribbon
      final x0 = (spineX - 1.45 + wave) * sxScale * cellSize;
      final y0 = yCell * syScale * cellSize;
      final x1 = (nextSpineX - 1.25 - wave * 0.6) * sxScale * cellSize;
      final y1 = nextY * syScale * cellSize;
      Iso3D.scratchPath
        ..moveTo(x0, y0)
        ..quadraticBezierTo((x0 + x1) * 0.5 + windDirX * 3.0, (y0 + y1) * 0.5, x1, y1);

      // Secondary sunlit foam/specular streak on opposite channel flank
      final sx0 = (spineX + 1.65 - wave * 0.7) * sxScale * cellSize;
      final sy0 = (yCell + 1.2) * syScale * cellSize;
      final sx1 = (nextSpineX + 1.45 + wave * 0.5) * sxScale * cellSize;
      final sy1 = (nextY + 1.2) * syScale * cellSize;
      Iso3D.scratchPathB
        ..moveTo(sx0, sy0)
        ..lineTo(sx1, sy1);
    }
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPath,
      const Color(0x5567F3FF),
      (2.4 * srScale).clamp(1.2, 3.6),
      round: true,
    );
    Iso3D.strokePath(
      canvas,
      Iso3D.scratchPathB,
      const Color(0x46E0F2FE),
      (1.5 * srScale).clamp(0.9, 2.4),
      round: true,
    );

    // 2. Shimmering elliptical caustic rings & shoreline foam pulses along visible riverbanks
    final causticStep = 7;
    final cStart = (minYCell ~/ causticStep) * causticStep;
    for (var yC = cStart; yC <= maxYCell; yC += causticStep) {
      if (yC < 20 || yC > 148) continue;
      final spineX = 128.0 + math.sin((yC - 84.0) * 0.085) * 1.65;
      final pulse = 0.55 + 0.45 * math.sin(visualTime * 3.1 + yC * 0.6);
      final cxPx = (spineX + math.sin(yC * 1.3 + visualTime * 1.4) * 1.6) * sxScale * cellSize;
      final cyPx = yC * syScale * cellSize;
      final wR = (2.1 + pulse * 0.9) * srScale * cellSize;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: Offset(cxPx, cyPx), width: wR, height: wR * 0.46),
        Iso3D.withAlpha(const Color(0xFFA5F3FC), 0.24 * pulse),
        1.15,
      );

      // Subtle white shoreline foam ticks on left & right canyon banks
      final bankHalf = 4.35 * srScale * cellSize;
      final bankX = spineX * sxScale * cellSize;
      Iso3D.drawLineRound(
        canvas,
        Offset(bankX - bankHalf, cyPx - 2.0),
        Offset(bankX - bankHalf + 2.2, cyPx + 4.5),
        Iso3D.withAlpha(const Color(0xFFE0F2FE), 0.30 + 0.18 * pulse),
        1.4,
      );
      Iso3D.drawLineRound(
        canvas,
        Offset(bankX + bankHalf, cyPx - 2.5),
        Offset(bankX + bankHalf - 2.2, cyPx + 4.0),
        Iso3D.withAlpha(const Color(0xFFE0F2FE), 0.30 + 0.18 * pulse),
        1.4,
      );
    }
  }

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

  /// Pre-records the point-reflection symmetric `(x, y) <-> (64 - x, 42 - y)`
  /// Bioluminescent Hydro-Canyon, Submerged *TerraVein* Filaments, Chamfered Retaining
  /// Records the continuous Bioluminescent Hydro-Canyon, Retaining Walls with Light Pylons,
  /// Double-Lane Metallic Staircases, and *Protocolo Véspera* Relics faithful to
  /// `ambientes_do_mapa.jpg` & `referencia2.jpg` into a static `O(1)` ground `ui.Picture` chunk.
  /// Native `256×168` continental geometry (`sxScale = mapW / 256.0`) flows seamlessly under
  /// ALL THREE bridges (`Passarela Boreal (128,36)`, `Ponte Central (128,84)`, `Passarela Austral (128,132)`),
  /// while preserving clean proportional scaling on smaller `64×42` test worlds!
  static void recordValleyCanyonAndTerracesOnGround(
    Canvas gCanvas, {
    required int mapW,
    required int mapH,
    required double refCell,
    Color? factionTint,
  }) {
    final sxScale = mapW / 256.0;
    final syScale = mapH / 168.0;
    final srScale = math.max(0.45, math.min(sxScale, syScale));

    // 1. Continuous Bioluminescent Hydro-Canyon flowing under ALL 3 bridges (y=16..152)
    //    leaving only the extreme far-north (y<=12) and far-south (y>=156) mountain passes dry!
    final canyonRimOuter = Paint()
      ..color = const Color(0xD80A131E)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final canyonShelf = Paint()
      ..color = const Color(0xE006344B)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final canyonTurquoise = Paint()
      ..color = factionTint != null
          ? Color.lerp(const Color(0xCC0EA5E9), factionTint, 0.14)!
          : const Color(0xCC0EA5E9)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final canyonCoreGlow = Paint()
      ..color = const Color(0x9938BDF8)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final canyonPath = Path();
    void strokeCanyonSpan(double yStart, double yEnd, double widthCells) {
      canyonPath.reset();
      const steps = 32;
      for (var s = 0; s <= steps; s++) {
        final yCell = yStart + (yEnd - yStart) * (s / steps);
        // Exact odd symmetry around Cor-Nexus (128, 84)
        final xCell = 128.0 + math.sin((yCell - 84.0) * 0.085) * 1.65;
        final px = xCell * sxScale * refCell;
        final py = yCell * syScale * refCell;
        if (s == 0) {
          canyonPath.moveTo(px, py);
        } else {
          canyonPath.lineTo(px, py);
        }
      }
      final baseW = widthCells * srScale * refCell;
      canyonRimOuter.strokeWidth = baseW * 1.24;
      canyonShelf.strokeWidth = baseW * 1.02;
      canyonTurquoise.strokeWidth = baseW * 0.78;
      canyonCoreGlow.strokeWidth = baseW * 0.40;
      gCanvas.drawPath(canyonPath, canyonRimOuter);
      gCanvas.drawPath(canyonPath, canyonShelf);
      gCanvas.drawPath(canyonPath, canyonTurquoise);
      gCanvas.drawPath(canyonPath, canyonCoreGlow);
    }

    // Continuous Hydro-Canyon passing under Passarela Boreal (128,36), Cor-Nexus Bridge (128,84),
    // and Passarela Austral (128,132), staying within x ∈ [116..140] (zero chunk-boundary clipping!)
    strokeCanyonSpan(18.0, 150.0, 9.6);
    // North & South abyssal canyon mouths
    strokeCanyonSpan(1.0, 11.0, 7.6);
    strokeCanyonSpan(157.0, 167.0, 7.6);

    // Proportioned Boreal & Austral turquoise lagoon bowls framing the 18 `obs_crystal_water` basins
    // (staying cleanly inside x ∈ [115..141] so adjacent 32×32 chunks never clip them!)
    final lagoonShelf = Paint()..color = const Color(0xCC083344);
    final lagoonWater = Paint()..color = const Color(0xBB0284C7);
    for (final basin in const <(double, double, double, double)>[
      (127.6, 56.0, 15.2, 11.4),
      (128.4, 112.0, 15.2, 11.4),
      (127.8, 23.0, 11.4, 7.2),
      (128.2, 145.0, 11.4, 7.2),
    ]) {
      final bRect = Rect.fromCenter(
        center: Offset(
          basin.$1 * sxScale * refCell,
          basin.$2 * syScale * refCell,
        ),
        width: basin.$3 * srScale * refCell,
        height: basin.$4 * srScale * refCell,
      );
      gCanvas.drawOval(bRect.inflate(6.0 * srScale), lagoonShelf);
      gCanvas.drawOval(bRect, lagoonWater);
    }

    // Submerged glowing cyan & emerald *TerraVein* lightning filaments inside the canyon water (`ambientes_do_mapa.jpg`)
    final subVeinHalo = Paint()
      ..color = const Color(0x5800E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2 * srScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final subVeinCore = Paint()
      ..color = const Color(0xCC67F3FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * srScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final subEmeraldCore = Paint()
      ..color = const Color(0xBB34D399)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9 * srScale
      ..strokeCap = StrokeCap.round;

    canyonPath.reset();
    for (var s = 0; s <= 36; s++) {
      final yCell = 18.5 + (131.0 * s) / 36.0;
      final zig = (s.isEven ? -1.1 : 1.1) * math.cos((yCell - 84.0) * 0.12);
      final xCell = 128.0 + math.sin((yCell - 84.0) * 0.085) * 1.55 + zig;
      final px = xCell * sxScale * refCell;
      final py = yCell * syScale * refCell;
      if (s == 0) {
        canyonPath.moveTo(px, py);
      } else {
        canyonPath.lineTo(px, py);
      }
    }
    gCanvas.drawPath(canyonPath, subVeinHalo);
    gCanvas.drawPath(canyonPath, subVeinCore);
    // Symmetric submerged emerald tributary forks in Boreal & Austral basins
    for (final fork in const <(double, double, double, double)>[
      (127.6, 58.0, 122.4, 52.0),
      (128.4, 110.0, 133.6, 116.0),
      (127.6, 61.0, 133.2, 54.0),
      (128.4, 107.0, 122.8, 114.0),
    ]) {
      gCanvas.drawLine(
        Offset(fork.$1 * sxScale * refCell, fork.$2 * syScale * refCell),
        Offset(fork.$3 * sxScale * refCell, fork.$4 * syScale * refCell),
        subEmeraldCore,
      );
    }

    // 2. Chamfered Metallic Canyon Retaining Walls + Illuminated Corner Pylons (`ambientes_do_mapa.jpg`)
    final wallShadow = Paint()
      ..color = const Color(0xDD0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.4 * srScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final wallSteel = Paint()
      ..color = const Color(0xEE475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8 * srScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final wallAmberTrim = Paint()
      ..color = const Color(0xBBF59E0B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * srScale
      ..strokeCap = StrokeCap.round;
    final pylonPost = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 3.2 * srScale
      ..strokeCap = StrokeCap.round;
    final pylonLight = Paint()
      ..color = const Color(0xFFFEF08A)
      ..strokeWidth = 1.9 * srScale
      ..strokeCap = StrokeCap.round;
    final pylonHalo = Paint()..color = const Color(0x2CFACC15);

    const retainingWalls = <List<(double, double)>>[
      // West-North & East-South canyon rim walls flanking Cor-Nexus & Passarelas (within x ∈ [116..140])
      <(double, double)>[(118.5, 44.0), (117.0, 58.0), (118.2, 74.0)],
      <(double, double)>[(137.5, 124.0), (139.0, 110.0), (137.8, 94.0)],
      // West-South & East-North canyon rim walls (exact point-reflection mirrors)
      <(double, double)>[(118.2, 94.0), (117.0, 110.0), (118.5, 124.0)],
      <(double, double)>[(137.8, 74.0), (139.0, 58.0), (137.5, 44.0)],
    ];
    for (final seg in retainingWalls) {
      canyonPath
        ..reset()
        ..moveTo(seg.first.$1 * sxScale * refCell, seg.first.$2 * syScale * refCell);
      for (var i = 1; i < seg.length; i++) {
        canyonPath.lineTo(seg[i].$1 * sxScale * refCell, seg[i].$2 * syScale * refCell);
      }
      gCanvas.drawPath(canyonPath, wallShadow);
      gCanvas.save();
      gCanvas.translate(0, -1.8 * srScale);
      gCanvas.drawPath(canyonPath, wallSteel);
      gCanvas.drawPath(canyonPath, wallAmberTrim);
      gCanvas.restore();

      for (final endPt in <(double, double)>[seg.first, seg.last]) {
        final px = endPt.$1 * sxScale * refCell;
        final py = endPt.$2 * syScale * refCell;
        gCanvas.drawCircle(Offset(px, py - 5.0 * srScale), 8.5 * srScale, pylonHalo);
        gCanvas.drawLine(
          Offset(px, py),
          Offset(px, py - 12.0 * srScale),
          pylonPost,
        );
        gCanvas.drawLine(
          Offset(px, py - 6.0 * srScale),
          Offset(px, py - 12.0 * srScale),
          pylonLight,
        );
      }
    }

    // 3. Double-Lane Chamfered Metallic Terrace Staircases (`ambientes_do_mapa.jpg`)
    void drawDoubleMetallicStaircase(
      double cxCell,
      double cyCell,
      double angleRad,
    ) {
      final px = cxCell * sxScale * refCell;
      final py = cyCell * syScale * refCell;
      final w = refCell * 2.4 * srScale;
      final h = refCell * 1.55 * srScale;
      gCanvas.save();
      gCanvas.translate(px, py);
      gCanvas.rotate(angleRad);

      final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
      gCanvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(1.6), const Radius.circular(3)),
        Paint()..color = const Color(0xCC0F172A),
      );
      gCanvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2.5)),
        Paint()..color = const Color(0xEE334155),
      );
      final treadShadow = Paint()
        ..color = const Color(0xBB0F172A)
        ..strokeWidth = 1.2;
      final treadHighlight = Paint()
        ..color = const Color(0x88CBD5E1)
        ..strokeWidth = 0.9;
      for (var st = 1; st <= 5; st++) {
        final sy = rect.top + (rect.height * st) / 6.0;
        gCanvas.drawLine(
          Offset(rect.left + 2.0, sy),
          Offset(rect.right - 2.0, sy),
          treadShadow,
        );
        gCanvas.drawLine(
          Offset(rect.left + 2.0, sy + 0.8),
          Offset(rect.right - 2.0, sy + 0.8),
          treadHighlight,
        );
      }
      final railPaint = Paint()
        ..color = const Color(0xEE94A3B8)
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round;
      for (final rx in <double>[rect.left + 1.4, 0.0, rect.right - 1.4]) {
        gCanvas.drawLine(
          Offset(rx, rect.top + 1.0),
          Offset(rx, rect.bottom - 1.0),
          railPaint,
        );
      }
      gCanvas.restore();
    }

    // Symmetric radial pairs `(x, y) <-> (256 - x, 168 - y)` flanking the 3 Canyon approaches
    drawDoubleMetallicStaircase(114.0, 74.0, 0.34);
    drawDoubleMetallicStaircase(142.0, 94.0, 0.34);
    drawDoubleMetallicStaircase(114.0, 94.0, -0.34);
    drawDoubleMetallicStaircase(142.0, 74.0, -0.34);
    drawDoubleMetallicStaircase(114.0, 36.0, 0.15);
    drawDoubleMetallicStaircase(142.0, 132.0, 0.15);
  }

  /// Renders neutral 3D Earth 3021 environment landmarks & obstacles with articulated
  /// sub-volumes, `WindFieldDP` sway, Sanctuary coupling columns, and `<65%` / `<35%` damage skeletons.
  static void renderNeutralObject3D(
    Canvas canvas, {
    required String specId,
    required double cx,
    required double cy,
    required double radius,
    required double visualTime,
    double hpRatio = 1.0,
    int windQ = 1,
    FactionId? pluggedFaction,
    int? seedKey,
  }) {
    if (radius <= 0.05) return;

    // Module 8: Sculpted 2.5D/3D Pre-Rendered Botanical Tree Atlas (`trees_3021_hd_atlas.png`)
    if (specId == 'obs_techno_tree') {
      final windDx = WindFieldDP.windOffsetPxForState(windQ);
      final renderedHd = BiomeTerrainRenderer.instance.renderTree25D(
        canvas,
        cx: cx,
        cy: cy,
        radius: radius,
        seedKey: seedKey ?? ((cx * 7.0).round() ^ ((cy * 13.0).round() << 5)),
        hpRatio: hpRatio,
        visualTime: visualTime,
        windDx: windDx,
      );
      if (renderedHd) return;
    }

    // Module 5: When real-time GPU Water Shader is active, draw only subtle shoreline rocks & shimmer
    // so we never paint flat blue vector ovals on top of the GLSL bathymetry!
    if (specId == 'obs_crystal_water' &&
        WaterShaderRenderer.instance.isShaderReady) {
      final shimmer = 0.5 + 0.5 * math.sin(visualTime * 2.2 + cx * 0.03);
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx - radius * 0.25, cy - radius * 0.14),
          width: radius * 0.55,
          height: radius * 0.20,
        ),
        Iso3D.withAlpha(const Color(0xFFE0F2FE), 0.32 * shimmer),
      );
      return;
    }
    // Cap recorded display-list radius at 180px so Sanctuary holo-grids (`r * 1.62 = 291.6px`)
    // remain strictly inside `Iso3D._modelRecordBounds` (`±512px`), scaling cleanly above 180px.
    final radiusPx = radius.round().clamp(4, 180);
    final scale = radius > 180.0 ? (radius / radiusPx) : 1.0;
    final spatialPhase = ((cx * 0.05 + cy * 0.05).round()) & 3;
    final dmgQ = hpRatio >= 0.65 ? 0 : (hpRatio >= 0.35 ? 1 : 2);
    final plugCode = (pluggedFaction != null && pluggedFaction.isPlayable)
        ? (pluggedFaction.index + 1)
        : 0;
    // Staggered fractional phase prevents synchronized cache rebuilds across the map
    final animQ = (specId == 'obs_habitat_dome_3021' && dmgQ == 0)
        ? 0
        : (((visualTime * 6.0 + spatialPhase * 4.25).floor()) & 15);
    final packedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(specId),
      radiusPx: radiusPx,
      yawQ: windQ & 3,
      animQ: animQ,
      dmgQ: dmgQ,
      paletteCode: plugCode,
    );
    if (Iso3D.drawCachedScaledHit3D(canvas, packedKey, cx, cy, scale, scale)) {
      return;
    }

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    final windDx = WindFieldDP.windOffsetPxForState(windQ);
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
        dmgQ: dmgQ,
        windDx: windDx,
        pluggedFaction: pluggedFaction,
      ),
    );
  }

  static void _recordNeutralObject3DAtOrigin(
    Canvas canvas, {
    required String specId,
    required double radius,
    required double visualTime,
    int dmgQ = 0,
    double windDx = 1.1,
    FactionId? pluggedFaction,
  }) {
    const cx = 0.0;
    const cy = 0.0;
    switch (specId) {
      case 'res_terravein_node':
        _renderCrystalSocket3D(
          canvas,
          cx,
          cy,
          radius,
          visualTime,
          pluggedFaction: pluggedFaction,
        );

      case 'obs_crystal_water':
        // Multi-layered Hyper-Crystalline Lagoon (`ambientes_do_mapa.jpg`):
        // stepped mossy-basalt rocky embankment, wet shoreline shelf, deep bathymetric turquoise gradient,
        // animated caustic ripples, shoreline foam crests & refracted submerged TerraVein glow!
        final ripple = 1.0 + 0.03 * math.sin(visualTime * 1.0);
        final shimmerPhase = 0.55 + 0.45 * math.sin(visualTime * 2.0);
        final outerBasin = Rect.fromCenter(
          center: const Offset(cx, cy),
          width: radius * 2.75,
          height: radius * 2.15,
        );
        // 1. Sculpted rocky shoreline embankment & wet dark rim
        Iso3D.fillOval(canvas, outerBasin.inflate(4.0), const Color(0xAA1C2B22));
        Iso3D.fillOval(canvas, outerBasin.inflate(1.8), const Color(0xEE1E293B));
        Iso3D.fillOval(
          canvas,
          outerBasin.translate(0, 1.8),
          const Color(0xEE0C4A6E),
        );
        // 2. Bathymetric sapphire-to-turquoise water mirror
        final rx = radius * 1.24 * ripple;
        final ry = radius * 0.96 * ripple;
        if (rx > 0.1 && ry > 0.1) {
          canvas.save();
          canvas.translate(cx, cy + 1.0);
          canvas.scale(rx, ry);
          Iso3D.shaderPaint.shader = _unitWaterShader;
          canvas.drawCircle(Offset.zero, 1.0, Iso3D.shaderPaint);
          canvas.restore();
        }
        // 3. Refracted submerged TerraVein energy filament & soft halo
        Iso3D.drawLineRound(
          canvas,
          Offset(cx - radius * 0.62, cy + radius * 0.18),
          Offset(cx + radius * 0.56, cy - radius * 0.16),
          Iso3D.withAlpha(const Color(0xFF00E5FF), 0.34 + 0.22 * shimmerPhase),
          4.8,
        );
        Iso3D.drawLineRound(
          canvas,
          Offset(cx - radius * 0.58, cy + radius * 0.16),
          Offset(cx + radius * 0.52, cy - radius * 0.14),
          Iso3D.withAlpha(const Color(0xFFECFEFF), 0.65 * shimmerPhase),
          1.4,
        );
        // 4. Animated concentric caustic light ripples & white shoreline foam arcs
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx + windDx * 0.2, cy + 0.5),
            width: radius * (1.42 + 0.24 * shimmerPhase),
            height: radius * (0.98 + 0.16 * shimmerPhase),
          ),
          Iso3D.withAlpha(const Color(0xFFA5F3FC), 0.42 * (1.1 - shimmerPhase * 0.5)),
          1.2,
        );
        Iso3D.strokeArc(
          canvas,
          outerBasin.deflate(2.5),
          math.pi * 0.12,
          math.pi * 0.65,
          Iso3D.withAlpha(const Color(0xFFE0F2FE), 0.52),
          1.6,
        );
        Iso3D.strokeArc(
          canvas,
          outerBasin.deflate(3.2),
          math.pi * 1.15,
          math.pi * 0.55,
          Iso3D.withAlpha(const Color(0xFFBAE6FD), 0.42),
          1.3,
        );
        // 5. Wind-drifted specular sun reflections & small shoreline boulders
        final shimmerShift = windDx * 0.42;
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx - radius * 0.34 + shimmerShift, cy - radius * 0.22),
            width: radius * 0.72,
            height: radius * 0.26,
          ),
          Iso3D.withAlpha(const Color(0xFFE0F2FE), 0.72 * shimmerPhase),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx + radius * 0.30 - shimmerShift * 0.5, cy + radius * 0.24),
            width: radius * 0.44,
            height: radius * 0.16,
          ),
          const Color(0x66FFFFFF),
        );
        // Sculpted shoreline rocks
        for (final rock in const <(double, double, double)>[
          (-1.05, -0.32, 0.22),
          (0.98, 0.35, 0.20),
          (-0.78, 0.62, 0.16),
        ]) {
          final rp = Offset(cx + rock.$1 * radius, cy + rock.$2 * radius);
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: rp, width: radius * rock.$3 * 2.1, height: radius * rock.$3 * 1.4),
            const Color(0xFF334155),
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: Offset(rp.dx - 1.2, rp.dy - 1.0),
              width: radius * rock.$3 * 1.2,
              height: radius * rock.$3 * 0.8,
            ),
            const Color(0xFF64748B),
          );
        }

      case 'obs_techno_tree':
        // Sculpted 3D Organic-Futuristic Forest Tree (`ambientes_do_mapa.jpg`):
        // gnarled mossy buttress roots, textured bark trunk & 3D limbs, 7 overlapping scalloped
        // organic foliage clusters (deep forest shadow -> rich emerald -> sunlit lime crown) &
        // height-differentiated `WindFieldDP` sway!
        final sway = math.sin(visualTime * 1.0) * 1.5 + windDx * 0.85;
        final qHp = dmgQ == 0 ? 1.0 : (dmgQ == 1 ? 0.50 : 0.20);

        // 1. Directional canopy shadow + mossy root-floor mound
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: cx + 2.5,
          cy: cy + 2.0,
          width: radius * 2.65,
          depth: radius * 2.35,
          altitudeZ: 4.5,
          alpha: 0.44,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: const Offset(cx, cy + 1.5),
            width: radius * 1.55,
            height: radius * 1.0,
          ),
          const Color(0x5514532D),
        );

        // 2. Gnarled buttress roots gripping the earth with subtle bioluminescent xylem veins
        final barkDark = dmgQ == 2 ? const Color(0xFF1C1917) : const Color(0xFF2E1F14);
        final barkMid = dmgQ == 2 ? const Color(0xFF292524) : const Color(0xFF4A3220);
        final barkLit = dmgQ == 2 ? const Color(0xFF44403C) : const Color(0xFF6B4A31);
        for (final root in const <(double, double)>[
          (-0.66, 0.28),
          (0.64, 0.26),
          (-0.34, 0.52),
          (0.32, 0.48),
          (0.0, -0.44),
        ]) {
          final rEnd = Offset(cx + root.$1 * radius, cy + root.$2 * radius * Iso3D.tiltY + 2.0);
          final rMid = Offset(cx + root.$1 * radius * 0.42, cy - radius * 0.14 * Iso3D.zScale);
          Iso3D.drawLineRound(canvas, rMid, rEnd, barkDark, math.max(2.6, radius * 0.16));
          Iso3D.drawLineRound(canvas, rMid, rEnd, barkLit, math.max(1.1, radius * 0.06));
        }

        // 3. Tapered organic trunk rising in +Z with sunlit NW bark edge & glowing sap vein
        final trunkBase = const Offset(cx, cy + 2.0);
        final trunkTop = Offset(cx + sway * 0.24, cy - radius * 0.96 * Iso3D.zScale);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(trunkBase.dx - radius * 0.28, trunkBase.dy)
          ..quadraticBezierTo(
            cx - radius * 0.18 + sway * 0.1,
            cy - radius * 0.45 * Iso3D.zScale,
            trunkTop.dx - radius * 0.16,
            trunkTop.dy,
          )
          ..lineTo(trunkTop.dx + radius * 0.16, trunkTop.dy)
          ..quadraticBezierTo(
            cx + radius * 0.20 + sway * 0.1,
            cy - radius * 0.45 * Iso3D.zScale,
            trunkBase.dx + radius * 0.28,
            trunkBase.dy,
          )
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, barkMid);
        Iso3D.drawLineRound(
          canvas,
          Offset(trunkBase.dx - radius * 0.18, trunkBase.dy - 1.0),
          Offset(trunkTop.dx - radius * 0.10, trunkTop.dy),
          barkLit,
          math.max(1.6, radius * 0.09),
        );
        Iso3D.drawLineRound(
          canvas,
          Offset(trunkBase.dx + radius * 0.16, trunkBase.dy - 1.0),
          Offset(trunkTop.dx + radius * 0.10, trunkTop.dy),
          barkDark,
          math.max(1.5, radius * 0.08),
        );
        // Subtle bioluminescent sap vein along trunk
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, cy - radius * 0.12),
          Offset(trunkTop.dx, trunkTop.dy + radius * 0.12),
          dmgQ == 2 ? const Color(0xFFEA580C) : const Color(0xAA34D399),
          1.2,
        );

        // 4. Sculpted primary limbs branching outward into the crown
        for (final limb in const <(double, double)>[
          (-0.64, 1.15),
          (0.62, 1.18),
          (0.06, 1.42),
          (-0.34, 1.32),
        ]) {
          Iso3D.drawLineRound(
            canvas,
            trunkTop,
            Offset(
              cx + limb.$1 * radius + sway * 0.72,
              cy - limb.$2 * radius * Iso3D.zScale,
            ),
            dmgQ == 2 ? const Color(0xFF34D399) : barkDark,
            dmgQ == 2 ? 2.2 : math.max(2.0, radius * 0.11),
          );
        }

        // 5. Multi-Tier Organic Scalloped Foliage Crown (7 layered foliage clusters!)
        final canopyScale = dmgQ == 2 ? 0.58 : (dmgQ == 1 ? 0.86 : 1.0);
        final colDeep = dmgQ == 2
            ? const Color(0xFF27272A)
            : (dmgQ == 1 ? const Color(0xFF064E3B) : const Color(0xFF063B27));
        final colMid = dmgQ == 2
            ? const Color(0xFF3F3F46)
            : (dmgQ == 1 ? const Color(0xFF047857) : const Color(0xFF116B3E));
        final colRich = dmgQ == 2
            ? const Color(0xFF065F46)
            : (dmgQ == 1 ? const Color(0xFF10B981) : const Color(0xFF1E8449));
        final colSun = dmgQ == 2
            ? const Color(0xFF10B981)
            : (dmgQ == 1 ? const Color(0xFF34D399) : const Color(0xFF4ADE80));
        final colCrownHi = dmgQ == 2
            ? const Color(0xFF34D399)
            : const Color(0xFF84CC16);

        void drawLeafCluster(
          double ox,
          double oy,
          double z,
          double rad,
          double swayMult,
          Color baseCol,
          Color topCol,
        ) {
          final lcx = cx + ox * radius + sway * swayMult;
          final lcy = cy + oy * radius * Iso3D.tiltY - z * radius * Iso3D.zScale;
          final lr = rad * radius * canopyScale;
          // Underside canopy occlusion shadow
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: Offset(lcx + 1.5, lcy + lr * 0.24), width: lr * 2.15, height: lr * 1.48),
            colDeep,
          );
          // Main organic scalloped foliage lobes (3 overlapping ovals for non-spherical silhouette!)
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: Offset(lcx - lr * 0.34, lcy + lr * 0.04), width: lr * 1.38, height: lr * 1.08),
            baseCol,
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: Offset(lcx + lr * 0.36, lcy + lr * 0.08), width: lr * 1.32, height: lr * 1.02),
            Iso3D.shade(baseCol, 0.84),
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: Offset(lcx, lcy - lr * 0.14), width: lr * 1.56, height: lr * 1.18),
            topCol,
          );
          // Sunlit NW leaf specular cluster highlight
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: Offset(lcx - lr * 0.26, lcy - lr * 0.32), width: lr * 0.78, height: lr * 0.52),
            Iso3D.withAlpha(colCrownHi, dmgQ == 0 ? 0.52 : 0.25),
          );
        }

        // Back-to-front / bottom-to-top lush overlapping forest crown
        drawLeafCluster(-0.56, -0.18, 0.92, 0.62, 0.52, colDeep, colMid);
        drawLeafCluster(0.58, -0.14, 0.95, 0.60, 0.56, colDeep, colMid);
        drawLeafCluster(0.0, 0.16, 0.88, 0.66, 0.62, colMid, colRich);
        drawLeafCluster(-0.44, 0.10, 1.18, 0.58, 0.82, colMid, colRich);
        drawLeafCluster(0.42, 0.12, 1.22, 0.55, 0.88, colMid, colRich);
        if (dmgQ < 2) {
          drawLeafCluster(-0.14, -0.06, 1.44, 0.56, 1.05, colRich, colSun);
          drawLeafCluster(0.22, 0.02, 1.54, 0.44, 1.16, colRich, colSun);
        }

        // 6. Delicate bioluminescent techno-botanical buds & hanging spore fireflies
        Iso3D.fillCircle(
          canvas,
          Offset(cx - radius * 0.34 + sway * 1.12, cy - radius * 1.42 * Iso3D.zScale),
          dmgQ == 2 ? 1.4 : 2.1,
          const Color(0xCC67F3FF),
        );
        Iso3D.fillCircle(
          canvas,
          Offset(cx + radius * 0.28 + sway * 1.15, cy - radius * 1.24 * Iso3D.zScale),
          dmgQ == 2 ? 1.3 : 1.9,
          const Color(0xCCFDE047),
        );
        if (dmgQ > 0) {
          Iso3D.drawBattleDamage3D(
            canvas,
            cx: cx + sway * 0.5,
            cy: cy,
            zRoof: radius * 1.12,
            radius: radius * 0.85,
            hpRatio: qHp,
            visualTime: visualTime,
            seedSlot: 1,
            windBiasPx: windDx,
          );
        }

      case 'obs_habitat_dome_3021':
        final qHp = dmgQ == 0 ? 1.0 : (dmgQ == 1 ? 0.50 : 0.20);
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: cx,
          cy: cy,
          width: radius * 2.45,
          depth: radius * 2.30,
        );
        // Sub-volume 1: Octagonal pearl-titanium terrace foundation (`ambientes_do_mapa.jpg`)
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
          wallColor: dmgQ == 2 ? const Color(0xFF1E293B) : const Color(0xFF334155),
          roofColor: dmgQ == 2 ? const Color(0xFF64748B) : const Color(0xFFCBD5E1),
          rimColor: dmgQ == 2 ? const Color(0xFFFB923C) : const Color(0xFF38BDF8),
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
        // Sub-volume 2: Warm amber-gold residential window ports (`Protocolo Véspera` — lights left on!)
        for (var wIdx = 0; wIdx < 4; wIdx++) {
          const waList = <double>[0.45, 1.15, 1.99, 2.69];
          final wa = waList[wIdx];
          final wx = cx + math.cos(wa) * radius * 0.92;
          final wy = cy +
              math.sin(wa) * radius * 0.92 * Iso3D.tiltY -
              radius * 0.18 * Iso3D.zScale;
          final winCol = dmgQ == 2 && wIdx.isOdd
              ? const Color(0xFFFF3D71)
              : const Color(0xFFFDE047);
          Iso3D.fillCircle(canvas, Offset(wx, wy), 1.6, winCol);
        }
        // Sub-volume 3: Geodesic pearl-glass solar dome + structural rib skeleton + golden collar
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: radius * 0.38,
          radius: radius * (dmgQ == 2 ? 0.72 : 0.78),
          domeColor: dmgQ == 2
              ? const Color(0xFF334155)
              : (dmgQ == 1 ? const Color(0xFF94A3B8) : const Color(0xFFD8E6F3)),
          collarColor: dmgQ == 2
              ? const Color(0xFFFB923C)
              : const Color(0xFFFACC15),
        );
        final domeBaseY = cy - radius * 0.38 * Iso3D.zScale;
        final ribCol =
            dmgQ == 2 ? const Color(0xEE94A3B8) : const Color(0x66334155);
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, domeBaseY),
            width: radius * 0.86,
            height: radius * 1.48,
          ),
          math.pi,
          math.pi,
          ribCol,
          dmgQ == 2 ? 1.8 : 1.1,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, domeBaseY - radius * 0.42),
            width: radius * 1.12,
            height: radius * 0.34,
          ),
          ribCol,
          dmgQ == 2 ? 1.6 : 1.0,
        );
        if (dmgQ > 0) {
          Iso3D.drawBattleDamage3D(
            canvas,
            cx: cx,
            cy: cy,
            zRoof: radius * 0.92,
            radius: radius * 0.90,
            hpRatio: qHp,
            visualTime: visualTime,
            seedSlot: 2,
            windBiasPx: windDx,
          );
        }

      case 'obs_tech_arch_3021':
      default:
        final qHp = dmgQ == 0 ? 1.0 : (dmgQ == 1 ? 0.50 : 0.20);
        final pulse = 0.65 + 0.35 * math.sin(visualTime * 2.0);
        Iso3D.drawGroundShadow3D(
          canvas,
          cx: cx,
          cy: cy,
          width: radius * 2.4,
          depth: radius * 1.9,
        );
        // Sub-volume 1: Twin 3D sloped quantum pylons (`Z: 0 -> 1.35r`)
        for (final side in const <double>[-0.62, 0.62]) {
          final pylonTopZ =
              dmgQ == 2 && side > 0 ? radius * 1.06 : radius * 1.35;
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: _iso45 * 0.4,
            bx: side * radius,
            by: 0,
            zBottom: 0,
            zTop: pylonTopZ,
            halfLenX: radius * 0.26,
            halfWidY: radius * 0.28,
            topTaper: 0.68,
            baseColor: dmgQ == 2 ? const Color(0xFF1E293B) : const Color(0xFF334155),
            topColor: dmgQ == 2 ? const Color(0xFF475569) : const Color(0xFF94A3B8),
            rimColor: dmgQ == 2 ? const Color(0xFFFB923C) : const Color(0xFF00E5FF),
          );
          if (dmgQ == 2) {
            // Exposed internal conduit core rod
            final px = cx + side * radius;
            Iso3D.drawLineRound(
              canvas,
              Offset(px, cy - radius * 0.50 * Iso3D.zScale),
              Offset(px, cy - (pylonTopZ + radius * 0.20) * Iso3D.zScale),
              const Color(0xFF38BDF8),
              1.6,
            );
          }
        }
        // Sub-volume 2: Overhead quantum resonance arc
        final archTopY = cy - radius * 1.35 * Iso3D.zScale;
        Iso3D.strokeArc(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, archTopY + radius * 0.15),
            width: radius * 1.45,
            height: radius * 0.95,
          ),
          math.pi,
          dmgQ == 2 ? math.pi * 0.68 : math.pi,
          Iso3D.withAlpha(
            dmgQ == 2 ? const Color(0xFFFACC15) : const Color(0xFF00E5FF),
            pulse,
          ),
          dmgQ == 2 ? 2.2 : 3.2,
        );
        // Sub-volume 3: Levitating rotating crystal octahedron (`zCenter: 0.95r`)
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: radius * (dmgQ == 2 ? 0.78 : 0.95),
          radius: radius * 0.28,
          halfHeight: radius * 0.38,
          spinAngle: visualTime * (dmgQ == 2 ? 1.5 : 0.5),
          primary: dmgQ == 2 ? const Color(0xFFFB923C) : const Color(0xFFFACC15),
          accent: const Color(0xFF00E5FF),
        );
        if (dmgQ > 0) {
          Iso3D.drawBattleDamage3D(
            canvas,
            cx: cx,
            cy: cy,
            zRoof: radius * 1.05,
            radius: radius * 0.90,
            hpRatio: qHp,
            visualTime: visualTime,
            seedSlot: 3,
            windBiasPx: windDx,
          );
        }
    }
  }

  static Color _pluggedBeamColorFor(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => const Color(0xFFFACC15),
      FactionId.axiomMachine => const Color(0xFF38BDF8),
      FactionId.chromeCyborg => const Color(0xFFFF3D71),
      FactionId.astralAlien => const Color(0xFFA855F7),
      FactionId.gaiaMonster => const Color(0xFF10B981),
      FactionId.phageVirus => const Color(0xFFEC4899),
      FactionId.neutral => const Color(0xFF00E5FF),
    };
  }

  static void _renderCrystalSocket3D(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    double visualTime, {
    FactionId? pluggedFaction,
  }) {
    final pulse = 0.6 + 0.4 * math.sin(visualTime * 2.0);
    final isPlugged = pluggedFaction != null && pluggedFaction.isPlayable;
    final beamPrimary =
        isPlugged ? _pluggedBeamColorFor(pluggedFaction) : const Color(0xFF22D3EE);

    // 1. Subtle isometric diamond placement holo-grid around Sanctuary (`ambientes_do_mapa.jpg`)
    final gridCol = Iso3D.withAlpha(
      isPlugged ? beamPrimary : const Color(0xFF7DD3FC),
      (isPlugged ? 0.22 : 0.16) + 0.08 * pulse,
    );
    final gridSpan = r * 1.62;
    for (var g = -2; g <= 2; g++) {
      final t = g * 0.42 * r;
      final a0 = Offset(
        cx - gridSpan + t * 0.35,
        cy + (t - gridSpan * 0.5) * Iso3D.tiltY,
      );
      final a1 = Offset(
        cx + gridSpan + t * 0.35,
        cy + (t + gridSpan * 0.5) * Iso3D.tiltY,
      );
      final b0 = Offset(
        cx - gridSpan - t * 0.35,
        cy + (t + gridSpan * 0.5) * Iso3D.tiltY,
      );
      final b1 = Offset(
        cx + gridSpan - t * 0.35,
        cy + (t - gridSpan * 0.5) * Iso3D.tiltY,
      );
      Iso3D.drawLineButt(canvas, a0, a1, gridCol, 0.8);
      Iso3D.drawLineButt(canvas, b0, b1, gridCol, 0.8);
    }

    // 2. Curved ancestral/monolithic perimeter containment arcs + upright pillars (`referencia2.jpg`)
    final arcRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: r * 2.86,
      height: r * 2.86 * Iso3D.tiltY,
    );
    // North-West & North-East rear containment wall arcs (drawn behind plinth!)
    for (final startA in const <double>[math.pi * 1.06, math.pi * 1.58]) {
      Iso3D.strokeArc(
        canvas,
        arcRect.translate(0, 1.8),
        startA,
        0.72,
        const Color(0xCC0F172A),
        3.4,
      );
      Iso3D.strokeArc(
        canvas,
        arcRect.translate(0, -1.2),
        startA,
        0.72,
        const Color(0xEE475569),
        2.2,
      );
    }
    for (final monoA in const <double>[math.pi * 1.08, math.pi * 1.92]) {
      final mx = cx + math.cos(monoA) * r * 1.42;
      final my = cy + math.sin(monoA) * r * 1.42 * Iso3D.tiltY;
      Iso3D.drawBox3D(
        canvas,
        cx: mx,
        cy: my,
        yaw: monoA,
        zBottom: 0,
        zTop: r * 0.42,
        halfLenX: r * 0.11,
        halfWidY: r * 0.15,
        topTaper: 0.78,
        baseColor: const Color(0xFF1E293B),
        topColor: const Color(0xFF64748B),
        rimColor: isPlugged ? beamPrimary : const Color(0xFF38BDF8),
      );
    }

    // 3. Stepped 12-sided circular dark-titanium Sanctuary Plinth (`ambientes_do_mapa.jpg`)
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

    // 4. Concentric golden-amber Sanctuary indicator ring + 8 radial coupling claws (`ambientes_do_mapa.jpg`)
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: topCenter,
        width: r * 1.54,
        height: r * 1.54 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(const Color(0xFFF59E0B), 0.78 + 0.20 * pulse),
      1.8,
    );
    for (var m = 0; m < 8; m++) {
      final ma = m * (math.pi * 0.25) + 0.392;
      final lx0 = cx + math.cos(ma) * r * 0.86;
      final ly0 = topCenter.dy + math.sin(ma) * r * 0.86 * Iso3D.tiltY;
      final lx1 = cx + math.cos(ma) * r * (m.isEven ? 1.20 : 1.12);
      final ly1 =
          topCenter.dy + math.sin(ma) * r * (m.isEven ? 1.20 : 1.12) * Iso3D.tiltY;
      Iso3D.drawLineRound(
        canvas,
        Offset(lx0, ly0),
        Offset(lx1, ly1),
        m.isEven ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
        m.isEven ? 2.4 : 1.7,
      );
    }

    // 5. Three converging TerraVein current nodes (Cyan, Emerald, Solar Gold)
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
        Iso3D.withAlpha(veinCols[k], 0.78 * pulse),
        1.8,
      );
      Iso3D.fillCircle(canvas, Offset(nx, ny), 2.3, veinCols[k]);
    }

    // 6. Central glowing socket aperture + Ascending Energetic Spire (amplified in faction color when plugged — `referencia2.jpg`!)
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: topCenter,
        width: r * (isPlugged ? 0.86 : 0.68),
        height: r * (isPlugged ? 0.86 : 0.68) * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(beamPrimary, (isPlugged ? 0.68 : 0.52) * pulse),
    );
    final spireH =
        r * ((isPlugged ? 2.35 : 1.28) + 0.24 * pulse) * Iso3D.zScale;
    final coneHalfW = r * (isPlugged ? 0.34 : 0.22);
    Iso3D.scratchPath
      ..reset()
      ..moveTo(topCenter.dx - coneHalfW, topCenter.dy)
      ..lineTo(topCenter.dx, topCenter.dy - spireH)
      ..lineTo(topCenter.dx + coneHalfW, topCenter.dy)
      ..close();
    Iso3D.fillPath(
      canvas,
      Iso3D.scratchPath,
      Iso3D.withAlpha(beamPrimary, (isPlugged ? 0.30 : 0.22) * pulse),
    );
    Iso3D.drawLineRound(
      canvas,
      topCenter,
      Offset(topCenter.dx, topCenter.dy - spireH * 0.88),
      Iso3D.withAlpha(
        isPlugged ? Colors.white : const Color(0xFFA7F3D0),
        (isPlugged ? 0.66 : 0.42) * pulse,
      ),
      isPlugged ? 2.4 : 1.6,
    );
    Iso3D.fillCircle(canvas, topCenter, r * 0.16, Colors.white);
  }

  static final Paint _blueprintGhostLayerPaint = Paint()
    ..color = const Color(0x46FFFFFF);

  static void _drawExactStructureGeometry(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double r,
    required double turretYaw,
    required Color primary,
    required Color accent,
    required double animTime,
    required double recoilProgress,
  }) {
    if (spec.isEnergyCrystal) {
      _renderPluggedManaCrystal3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else if (spec.isMainBase) {
      _renderMainCitadel3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else if (spec.id.startsWith('rea_')) {
      _renderReactorHangar3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else if (spec.isDefensiveWall) {
      SovereignWalls3DRenderer.renderWall3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        radius: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else if (spec.id.startsWith('bar_')) {
      _renderVanguardBarracks3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else if (spec.id.startsWith('fac_')) {
      _renderArmoredFoundry3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else if (spec.id.startsWith('hng_')) {
      _renderOrbitalHangar3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        primary: primary,
        accent: accent,
        visualTime: animTime,
      );
    } else {
      _renderTacticalTurret3D(
        canvas,
        faction: faction,
        cx: 0.0,
        cy: 0.0,
        r: r,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: animTime,
        recoilProgress: recoilProgress,
      );
    }
  }

  static (Color, Color, Color) _factionHullPalette(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => (
        const Color(0xFFE2E8F0),
        const Color(0xFFF8FAFC),
        const Color(0xFFFACC15),
      ),
      FactionId.axiomMachine => (
        const Color(0xFF475569),
        const Color(0xFF94A3B8),
        const Color(0xFF38BDF8),
      ),
      FactionId.chromeCyborg => (
        const Color(0xFF3F3F46),
        const Color(0xFF71717A),
        const Color(0xFFFF3D71),
      ),
      FactionId.astralAlien => (
        const Color(0xFF3B1F5C),
        const Color(0xFF6D28D9),
        const Color(0xFF22D3EE),
      ),
      FactionId.gaiaMonster => (
        const Color(0xFF1F4D36),
        const Color(0xFF2F7A4D),
        const Color(0xFF84CC16),
      ),
      FactionId.phageVirus => (
        const Color(0xFF4A183B),
        const Color(0xFF7E225C),
        const Color(0xFF14B8A6),
      ),
      FactionId.neutral => (
        const Color(0xFF475569),
        const Color(0xFF94A3B8),
        const Color(0xFF00E5FF),
      ),
    };
  }

  /// Tier 1+💎 Faction Vanguard Barracks / Hatchery / Sanctuary (`bar_*`).
  static void _renderVanguardBarracks3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final (hull, roof, trim) = _factionHullPalette(faction);
    final pulse = 0.55 + 0.45 * math.sin(visualTime * 1.8);
    Iso3D.drawGroundShadow3D(canvas, cx: cx, cy: cy, width: r * 2.25, depth: r * 1.95, alpha: 0.42);
    // Beveled octagonal tactical foundation
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: 0.0,
      bx: 0,
      by: 0,
      zBottom: 0,
      zTop: r * 0.24,
      halfLenX: r * 0.96,
      halfWidY: r * 0.86,
      baseColor: const Color(0xFF1E293B),
      topColor: hull,
    );
    // Main fortified training hall
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: 0.0,
      bx: -r * 0.08,
      by: 0,
      zBottom: r * 0.22,
      zTop: r * 0.82,
      halfLenX: r * 0.66,
      halfWidY: r * 0.62,
      baseColor: hull,
      topColor: roof,
    );
    // Twin forward gateway pylons framing the troop deployment ramp
    for (final side in <double>[-r * 0.46, r * 0.46]) {
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: 0.0,
        bx: r * 0.52,
        by: side,
        zBottom: r * 0.20,
        zTop: r * 0.98,
        halfLenX: r * 0.20,
        halfWidY: r * 0.16,
        baseColor: hull,
        topColor: trim,
      );
    }
    // Illuminated troop exit portal bay
    final bayCenter = Offset(cx + r * 0.46, cy + r * 0.14);
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: bayCenter, width: r * 0.58, height: r * 0.34),
      Iso3D.withAlpha(primary, 0.35 + 0.35 * pulse),
    );
    // Rooftop faction energy crest dome
    Iso3D.drawDome3D(
      canvas,
      cx: cx - r * 0.08,
      cy: cy,
      zBase: r * 0.80,
      radius: r * 0.34,
      domeColor: primary,
      collarColor: accent,
    );
  }

  /// Tier 2+💎 Heavy Armored Vehicle & Bio-Roller Foundry (`fac_*`).
  static void _renderArmoredFoundry3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final (hull, roof, trim) = _factionHullPalette(faction);
    final pulse = 0.50 + 0.50 * math.sin(visualTime * 2.2);
    Iso3D.drawGroundShadow3D(canvas, cx: cx, cy: cy, width: r * 2.45, depth: r * 2.1, alpha: 0.45);
    // Wide armored ramp platform for heavy wheeled/tracked vehicles
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: 0.0,
      bx: 0,
      by: 0,
      zBottom: 0,
      zTop: r * 0.26,
      halfLenX: r * 1.06,
      halfWidY: r * 0.92,
      baseColor: const Color(0xFF0F172A),
      topColor: const Color(0xFF334155),
    );
    // Twin industrial assembly bays
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: 0.0,
      bx: -r * 0.22,
      by: -r * 0.22,
      zBottom: r * 0.24,
      zTop: r * 0.96,
      halfLenX: r * 0.62,
      halfWidY: r * 0.48,
      baseColor: hull,
      topColor: roof,
    );
    // Twin thermal / plasma cooling stacks
    for (final oy in <double>[-r * 0.56, r * 0.48]) {
      Iso3D.drawCoolingTowerOrCylinder3D(
        canvas,
        cx: cx - r * 0.46,
        cy: cy + oy * Iso3D.tiltY,
        radiusBottom: r * 0.22,
        radiusTop: r * 0.16,
        zBottom: r * 0.22,
        zTop: r * 1.18,
        waistScale: 0.88,
        bodyColor: hull,
        bandColor: trim,
        innerCoreColor: Iso3D.withAlpha(accent, 0.72 + 0.25 * pulse),
      );
    }
    // Overhead gantry crane beam + hazard-lit rollout bay
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: 0.0,
      bx: r * 0.36,
      by: r * 0.16,
      zBottom: r * 0.82,
      zTop: r * 0.94,
      halfLenX: r * 0.46,
      halfWidY: r * 0.54,
      baseColor: trim,
      topColor: roof,
    );
    final padPt = Offset(cx + r * 0.42, cy + r * 0.18);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(center: padPt, width: r * 0.76, height: r * 0.44),
      Iso3D.withAlpha(accent, 0.65 + 0.30 * pulse),
      1.7,
    );
    Iso3D.fillCircle(canvas, padPt, r * 0.14, Iso3D.withAlpha(primary, 0.55 + 0.35 * pulse));
  }

  /// Tier 3+💎 Orbital Aerospace Hangar & Elite Pinnacle (`hng_*`).
  static void _renderOrbitalHangar3D(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final (hull, roof, trim) = _factionHullPalette(faction);
    final pulse = 0.50 + 0.50 * math.sin(visualTime * 2.4);
    Iso3D.drawGroundShadow3D(canvas, cx: cx, cy: cy, width: r * 2.55, depth: r * 2.15, alpha: 0.46);
    // Elevated octagonal aerospace flight deck
    Iso3D.drawBox3D(
      canvas,
      cx: cx,
      cy: cy,
      yaw: 0.0,
      bx: 0,
      by: 0,
      zBottom: 0,
      zTop: r * 0.34,
      halfLenX: r * 1.08,
      halfWidY: r * 0.96,
      baseColor: const Color(0xFF0F172A),
      topColor: hull,
    );
    // Glowing concentric orbital launch pad rings on top deck
    final deckCenter = Offset(cx + r * 0.10, cy - r * 0.34 * Iso3D.zScale);
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(center: deckCenter, width: r * 1.44, height: r * 1.44 * Iso3D.tiltY),
      const Color(0xCC0A1628),
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(center: deckCenter, width: r * 1.32, height: r * 1.32 * Iso3D.tiltY),
      Iso3D.withAlpha(primary, 0.72 + 0.24 * pulse),
      2.1,
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(center: deckCenter, width: r * 0.78, height: r * 0.78 * Iso3D.tiltY),
      Iso3D.withAlpha(accent, 0.78 + 0.20 * pulse),
      1.6,
    );
    // Twin tall orbital telemetry control spires flanking the flight deck
    for (final side in <double>[-r * 0.68, r * 0.68]) {
      Iso3D.drawCoolingTowerOrCylinder3D(
        canvas,
        cx: cx - r * 0.54,
        cy: cy + side * Iso3D.tiltY,
        radiusBottom: r * 0.20,
        radiusTop: r * 0.09,
        zBottom: r * 0.32,
        zTop: r * 1.42,
        waistScale: 0.85,
        bodyColor: roof,
        bandColor: trim,
        innerCoreColor: primary,
      );
      final beaconY = cy + side * Iso3D.tiltY - r * 1.46 * Iso3D.zScale;
      Iso3D.fillCircle(canvas, Offset(cx - r * 0.54, beaconY), 3.0 + pulse * 1.2, accent);
    }
    // Floating rotating launch core crystal/gyro above pad
    final coreY = deckCenter.dy - (r * 0.58 + math.sin(visualTime * 2.6) * 3.0) * Iso3D.zScale;
    Iso3D.fillCircle(canvas, Offset(deckCenter.dx, coreY), r * 0.22, Iso3D.withAlpha(primary, 0.42));
    Iso3D.fillCircle(canvas, Offset(deckCenter.dx, coreY), r * 0.12, accent);
    Iso3D.fillCircle(canvas, Offset(deckCenter.dx, coreY), r * 0.06, Colors.white);
  }

  /// Main entry point for all playable Faction 3D Structures:
  /// - `isEnergyCrystal`: 3D Plugged Mana Crystal + Faction Extractor Rig
  /// - `isMainBase`: 3D Multi-Tier Sovereign Citadel
  /// - `rea_*`: 3D Tactical Power Plant / Hangar
  /// - `wep_*`: 3D Stationary Defense Turret with Independent Rotating Head
  ///
  /// When `underConstruction == true`, renders the **EXACT target 3D building** progressively
  /// materializing upward from its foundation (`Z = 0 -> Z_max * progress`) inside a cached
  /// `ui.Picture` (`O(1)` Zero-GC) instead of a generic cube scaffold!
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
    int entityId = -1,
    bool isFiring = false,
    double recoilProgress = 0.0,
    int windQ = 1,
    int wallConnectMask = 0,
    int weaponStateCol = 0,
  }) {
    if (radius <= 0.05) return;
    if ((spec.isBimodalArtillery || spec.isUltimateReactor) &&
        V600BlenderArsenalRenderer.instance.hasWeapon(spec.id)) {
      final rendered = V600BlenderArsenalRenderer.instance.renderSuperWeapon(
        canvas,
        spec: spec,
        cx: cx,
        cy: cy,
        radius: radius,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        underConstruction: underConstruction,
        constructionProgress: constructionProgress,
        weaponStateCol: weaponStateCol,
        hpRatio: hpRatio,
        seedSlot: seedSlot,
      );
      if (rendered) return;
    }
    if (V650SolarCitadelRenderer.instance.isLoaded &&
        V650SolarCitadelRenderer.instance.hasStructure(spec.id)) {
      final rendered = V650SolarCitadelRenderer.instance.renderCitadel(
        canvas,
        cx: cx,
        cy: cy,
        radius: radius,
        visualTime: visualTime,
        hpRatio: hpRatio,
        isProducing: isProducing,
        seedSlot: seedSlot,
        entityId: entityId,
        underConstruction: underConstruction,
        constructionProgress: constructionProgress,
      );
      if (rendered) {
        if (!underConstruction && hpRatio < 0.78) {
          Iso3D.drawBattleDamage3D(
            canvas,
            cx: cx,
            cy: cy,
            zRoof: radius * 0.92,
            radius: radius,
            hpRatio: hpRatio,
            visualTime: visualTime,
            seedSlot: seedSlot,
          );
        }
        return;
      }
    }
    if (V640BlenderWorldRenderer.instance.isLoaded &&
        V640BlenderWorldRenderer.instance.hasStructure(spec.id)) {
      if (underConstruction) {
        final prog = constructionProgress.clamp(0.08, 1.0);
        final drawSize = radius * 3.85;
        final bottomY = cy + drawSize * 0.32;
        final clipTop = bottomY - drawSize * prog;
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(cx - drawSize, clipTop, cx + drawSize, bottomY + 4.0),
        );
        V640BlenderWorldRenderer.instance.renderStructure(
          canvas,
          spec: spec,
          faction: faction,
          cx: cx,
          cy: cy,
          radius: radius,
          turretYaw: turretYaw,
          primary: primary,
          accent: accent,
          visualTime: visualTime,
          isProducing: false,
          seedSlot: seedSlot,
          recoilProgress: recoilProgress,
        );
        canvas.restore();
        Iso3D.drawLineRound(
          canvas,
          Offset(cx - radius * 1.15, clipTop),
          Offset(cx + radius * 1.15, clipTop),
          Iso3D.withAlpha(accent, 0.85),
          2.0,
        );
        return;
      }
      final rendered = V640BlenderWorldRenderer.instance.renderStructure(
        canvas,
        spec: spec,
        faction: faction,
        cx: cx,
        cy: cy,
        radius: radius,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        isProducing: isProducing,
        seedSlot: seedSlot,
        recoilProgress: recoilProgress,
      );
      if (rendered) {
        if (hpRatio < 0.78) {
          Iso3D.drawBattleDamage3D(
            canvas,
            cx: cx,
            cy: cy,
            zRoof: radius * (spec.id.startsWith('wep_') ? 1.15 : 0.88),
            radius: radius,
            hpRatio: hpRatio,
            visualTime: visualTime,
            seedSlot: seedSlot,
          );
        }
        return;
      }
    }
    if (V610BlenderProducersRenderer.instance.hasProducer(spec.id)) {
      if (underConstruction) {
        final prog = constructionProgress.clamp(0.08, 1.0);
        final drawSize = radius * 3.12;
        final bottomY = cy + drawSize * 0.33;
        final clipTop = bottomY - drawSize * prog;
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(cx - drawSize, clipTop, cx + drawSize, bottomY + 4.0));
        V610BlenderProducersRenderer.instance.renderProducer(
          canvas,
          specId: spec.id,
          cx: cx,
          cy: cy,
          radius: radius,
          primary: primary,
          visualTime: visualTime,
          isProducing: false,
        );
        canvas.restore();
        Iso3D.drawLineRound(
          canvas,
          Offset(cx - radius * 1.15, clipTop),
          Offset(cx + radius * 1.15, clipTop),
          Iso3D.withAlpha(accent, 0.85),
          2.0,
        );
        return;
      }
      final rendered = V610BlenderProducersRenderer.instance.renderProducer(
        canvas,
        specId: spec.id,
        cx: cx,
        cy: cy,
        radius: radius,
        primary: primary,
        visualTime: visualTime,
        isProducing: isProducing,
      );
      if (rendered) {
        if (hpRatio < 0.78) {
          Iso3D.drawBattleDamage3D(
            canvas,
            cx: cx,
            cy: cy,
            zRoof: radius * 0.86,
            radius: radius,
            hpRatio: hpRatio,
            visualTime: visualTime,
            seedSlot: seedSlot,
          );
        }
        return;
      }
    }
    if (!underConstruction && spec.isDefensiveWall) {
      SovereignWalls3DRenderer.renderWall3D(
        canvas,
        faction: faction,
        cx: cx,
        cy: cy,
        radius: radius,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        hpRatio: hpRatio,
        connectMask: wallConnectMask,
        seedSlot: seedSlot,
      );
      return;
    }
    final radiusPx = radius.round().clamp(4, 511);
    final lodRadius = radiusPx.toDouble();

    if (underConstruction) {
      // Faithful Progressive 3D Construction cached in 24 smooth steps (`O(1)` Zero-GC!)
      final clampedPct = constructionProgress.clamp(0.0, 0.999);
      final progQ = clampedPct <= 0.005
          ? 0
          : (1 + (clampedPct * 22.0).floor()).clamp(1, 23);
      final pulseQ = ((visualTime * 4.0).floor()) & 3;
      final packedKey = Iso3D.packModelKey(
        specCode: Iso3D.internSpecId(spec.id),
        radiusPx: radiusPx,
        yawQ: progQ & 31,
        animQ: pulseQ,
        flags: 24, // Dedicated construction-mode flag bits (never collides with completed flags!)
        paletteCode: Iso3D.internPalette(faction.index, primary, accent),
      );
      if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) return;

      final qPct = progQ == 0 ? 0.0 : (progQ / 23.0).clamp(0.04, 0.98);
      final qTime = (pulseQ / 4.0) * (2.0 * math.pi);
      Iso3D.recordAndDrawModel3D(
        canvas,
        cx: cx,
        cy: cy,
        packedKey: packedKey,
        recordModelAtOrigin: (mc) => _renderFaithfulStructureConstruction3D(
          mc,
          spec: spec,
          faction: faction,
          r: lodRadius,
          turretYaw: turretYaw,
          progress: qPct,
          primary: primary,
          accent: accent,
          visualTime: qTime,
        ),
      );
      return;
    }

    final isTurret =
        !spec.isMainBase && !spec.isEnergyCrystal && !spec.id.startsWith('rea_');
    final yawQ = isTurret
        ? (((turretYaw / (2.0 * math.pi)) * 32.0).round() & 31)
        : 0;
    final slotPhase = seedSlot & 3;
    final animQ =
        ((visualTime * 5.0 + slotPhase * 4.25).floor()) & 15;
    final prodAndWindFlags = (isProducing ? 1 : 0) | ((windQ & 3) << 1);
    final effRecoil = recoilProgress > 0.02
        ? recoilProgress.clamp(0.0, 0.99)
        : (isFiring ? 0.16 : 0.0);
    final recoilQ = (isTurret && effRecoil > 0.02)
        ? ((effRecoil * 3.0).ceil().clamp(1, 3))
        : 0;
    final dmgQ = hpRatio >= 0.65 ? 0 : (hpRatio >= 0.35 ? 1 : 2);

    final packedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId(spec.id),
      radiusPx: radiusPx,
      yawQ: yawQ,
      animQ: animQ,
      flags: prodAndWindFlags,
      shieldQ: recoilQ,
      dmgQ: dmgQ,
      slotPhase: slotPhase,
      paletteCode: Iso3D.internPalette(faction.index, primary, accent),
    );
    if (Iso3D.drawCachedHit3D(canvas, packedKey, cx, cy)) return;

    final cycleRad = (animQ / 16.0) * (2.0 * math.pi);
    final qHpRatio = dmgQ == 0 ? 1.0 : (dmgQ == 1 ? 0.50 : 0.20);
    final qTurretYaw = isTurret ? (yawQ * 2.0 * math.pi / 32.0) : turretYaw;
    final qRecoilProgress =
        recoilQ == 0 ? 0.0 : (recoilQ == 1 ? 0.12 : (recoilQ == 2 ? 0.38 : 0.72));
    final windDx = WindFieldDP.windOffsetPxForState(windQ);

    Iso3D.recordAndDrawModel3D(
      canvas,
      cx: cx,
      cy: cy,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) {
        final animTime = (spec.isEnergyCrystal || !isProducing)
            ? cycleRad
            : cycleRad * 2.0;
        _drawExactStructureGeometry(
          mc,
          spec: spec,
          faction: faction,
          r: lodRadius,
          turretYaw: qTurretYaw,
          primary: primary,
          accent: accent,
          animTime: animTime,
          recoilProgress: qRecoilProgress,
        );

        if (!spec.isEnergyCrystal && isProducing) {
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
          zRoof: lodRadius * (spec.isMainBase ? 1.05 : (spec.isEnergyCrystal ? 1.1 : 0.85)),
          radius: lodRadius * (spec.isEnergyCrystal ? 0.8 : 1.0),
          hpRatio: qHpRatio,
          visualTime: cycleRad,
          seedSlot: slotPhase,
          windBiasPx: windDx,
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

  /// Renders the **exact target 3D building (`spec`, `faction`)** progressively materializing
  /// from its ground foundation (`Z = 0 -> Z_max * progress`), with holographic blueprint
  /// silhouette above the laser assembly scanline, corner surveyor beacons, and plasma sparks!
  static void _renderFaithfulStructureConstruction3D(
    Canvas canvas, {
    required GameObjectSpec spec,
    required FactionId faction,
    required double r,
    required double turretYaw,
    required double progress,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final pulse = 0.55 + 0.45 * math.sin(visualTime);
    final awaitingBuilder = progress <= 0.005;

    // 1. Ground surveyor perimeter & blueprint foundation ring matched to building radius
    final footRect = Rect.fromCenter(
      center: Offset.zero,
      width: r * 2.28,
      height: r * 2.28 * Iso3D.tiltY,
    );
    Iso3D.fillOval(
      canvas,
      footRect,
      Iso3D.withAlpha(awaitingBuilder ? const Color(0xFF00E5FF) : primary, 0.14 + 0.08 * pulse),
    );
    Iso3D.strokeOval(
      canvas,
      footRect,
      Iso3D.withAlpha(awaitingBuilder ? const Color(0xFF67F3FF) : accent, 0.65 + 0.25 * pulse),
      1.8,
    );

    // 2. Holographic translucent blueprint silhouette of the EXACT target structure
    final bounds = Rect.fromLTRB(-r * 2.5, -r * 2.8, r * 2.5, r * 1.6);
    canvas.saveLayer(bounds, _blueprintGhostLayerPaint);
    _drawExactStructureGeometry(
      canvas,
      spec: spec,
      faction: faction,
      r: r,
      turretYaw: turretYaw,
      primary: primary,
      accent: accent,
      animTime: 0.0,
      recoilProgress: 0.0,
    );
    canvas.restore();

    // 3. Corner surveyor beacons (pulsing amber/cyan while awaiting builder, emerald/primary while assembling)
    final maxH = r * (spec.isMainBase ? 1.55 : (spec.isEnergyCrystal ? 1.85 : 1.35));
    final pylonCol = awaitingBuilder ? const Color(0xFFFACC15) : const Color(0xFF10B981);
    for (var k = 0; k < 4; k++) {
      final a = _iso45 + k * (math.pi * 0.5);
      final px = math.cos(a) * r * 1.05;
      final py = math.sin(a) * r * 1.05 * Iso3D.tiltY;
      final pylonTop = py - (awaitingBuilder ? r * 0.38 : maxH * progress.clamp(0.18, 1.0)) * Iso3D.zScale;
      Iso3D.drawLineButt(
        canvas,
        Offset(px, py),
        Offset(px, pylonTop),
        Iso3D.withAlpha(pylonCol, 0.72),
        1.5,
      );
      Iso3D.fillCircle(canvas, Offset(px, pylonTop), 2.1, Colors.white);
    }

    if (awaitingBuilder) {
      // Waiting for Builder/Sovereign: crisp inner target ring indicating 0% blueprint state
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset.zero,
          width: r * (1.25 + 0.18 * pulse),
          height: r * (1.25 + 0.18 * pulse) * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.75 * pulse),
        1.5,
      );
      return;
    }

    // 4. Solid Exact 3D Model Rising Progressively from Bottom (`bottomY`) to `cutY(progress)`!
    final bottomY = r * 1.05;
    final topY = -r * (spec.isEnergyCrystal ? 2.15 : (spec.isMainBase ? 1.85 : 1.55));
    final cutY = bottomY + (topY - bottomY) * progress.clamp(0.04, 0.99);

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-r * 2.5, cutY, r * 2.5, bottomY + r * 0.5));
    _drawExactStructureGeometry(
      canvas,
      spec: spec,
      faction: faction,
      r: r,
      turretYaw: turretYaw,
      primary: primary,
      accent: accent,
      animTime: visualTime * 0.35,
      recoilProgress: 0.0,
    );
    canvas.restore();

    // 5. Active Laser Materialization Scanline & Welding Sparks along `cutY`!
    final scanW = r * (1.92 - progress * 0.38);
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(0.0, cutY),
        width: scanW,
        height: scanW * Iso3D.tiltY * 0.62,
      ),
      Iso3D.withAlpha(accent, 0.92),
      2.2,
    );
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(0.0, cutY),
        width: scanW * 0.88,
        height: scanW * 0.88 * Iso3D.tiltY * 0.62,
      ),
      const Color(0xCCFFFFFF),
      1.0,
    );
    // Welding sparks orbiting the active assembly cut-plane
    for (var sp = 0; sp < 3; sp++) {
      final sa = visualTime * 2.0 + sp * (2.0 * math.pi / 3.0);
      final sx = math.cos(sa) * scanW * 0.48;
      final sy = cutY + math.sin(sa) * scanW * 0.28 * Iso3D.tiltY;
      Iso3D.fillCircle(canvas, Offset(sx, sy), 2.8, Iso3D.withAlpha(primary, 0.72));
      Iso3D.fillCircle(canvas, Offset(sx, sy), 1.4, Colors.white);
    }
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
        // `str_crystal_solar` — Cristal Solar Helioprisma (`12_str_crystal_solar_cristal_solar_helioprisma.png`):
        // Driven by `SolarSkeletalRig.crystal`: 3 glowing TerraVein streams, mechanical 3-claw platinum
        // tripod clamp socket (2 rear-lateral claws + 1 front plunging claw), central cyan emitter collar,
        // and large levitating/rotating violet-cyan-solar multifaceted octahedral crystal!
        final cRig = SolarSkeletalRig.crystal;
        cRig.solveCrystalPose(
          cx: cx,
          cy: cy,
          r: r,
          visualTime: visualTime,
        );
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final a = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
          final ex = cx + math.cos(a) * r * 1.18;
          final ey = cy + math.sin(a) * r * 1.18 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(ex, ey),
            Iso3D.withAlpha(veinCols[k], 0.58),
            2.6,
          );
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(ex, ey),
            Colors.white,
            0.9,
          );
        }

        void drawTripodClawLeg(double angleRad) {
          final shoulder = Offset(
            cx + math.cos(angleRad) * r * 0.44,
            cy +
                math.sin(angleRad) * r * 0.44 * Iso3D.tiltY -
                r * 0.28 * Iso3D.zScale,
          );
          final knee = Offset(
            cx + math.cos(angleRad) * r * 0.94,
            cy +
                math.sin(angleRad) * r * 0.94 * Iso3D.tiltY -
                r * 0.28 * Iso3D.zScale,
          );
          final clawTip = Offset(
            cx + math.cos(angleRad) * r * 0.86,
            cy + math.sin(angleRad) * r * 0.86 * Iso3D.tiltY + r * 0.06,
          );
          // Articulated platinum horizontal strut + downward gripping talon (`12`)
          Iso3D.drawLineRound(
            canvas,
            shoulder,
            knee,
            const Color(0xFF94A3B8),
            4.6,
          );
          Iso3D.drawLineRound(
            canvas,
            shoulder,
            knee,
            const Color(0xFFF8FAFC),
            2.6,
          );
          Iso3D.drawLineRound(
            canvas,
            knee,
            clawTip,
            const Color(0xFF475569),
            4.2,
          );
          Iso3D.drawLineRound(
            canvas,
            knee,
            clawTip,
            const Color(0xFFE2E8F0),
            2.2,
          );
          Iso3D.fillCircle(canvas, knee, 2.2, const Color(0xFFF8FAFC));
          Iso3D.fillCircle(canvas, clawTip, 1.5, primary);
        }

        // 1. Rear-left & rear-right tripod claws (`Y <= cy`)
        drawTripodClawLeg(-math.pi * 0.92);
        drawTripodClawLeg(-math.pi * 0.08);

        // 2. Central circular platinum tripod hub + glowing cyan emitter lens (`12`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.46,
          radiusTop: r * 0.52,
          zBottom: 0,
          zTop: r * 0.36,
          wallColor: const Color(0xFFCBD5E1),
          roofColor: const Color(0xFFF8FAFC),
          rimColor: const Color(0xFF94A3B8),
        );
        final emitterPt = cRig.screenPt(HelioprismCrystalRig.bEmitterCollar);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: emitterPt,
            width: r * 0.66,
            height: r * 0.66 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(primary, 0.88),
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: emitterPt,
            width: r * 0.44,
            height: r * 0.44 * Iso3D.tiltY,
          ),
          Colors.white,
          1.2,
        );

        // 3. Front plunging tripod claw (`angle = +pi/2`, closest south!)
        drawTripodClawLeg(math.pi * 0.50);

        // 4. Large multifaceted Violet-Cyan-Solar Diamond Octahedron levitating & rotating above (`12`)
        final crystalZ =
            cRig.worldLz(HelioprismCrystalRig.bLevitatingOctahedron);
        final crystalScreen =
            cRig.screenPt(HelioprismCrystalRig.bLevitatingOctahedron);
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.68,
          halfHeight: r * 0.78,
          spinAngle: visualTime * 0.5 + 0.38,
          primary: const Color(0xFFA855F7),
          accent: primary,
        );
        // Concentric inner cyan-white diamond refraction core (`12`)
        Iso3D.scratchPath
          ..reset()
          ..moveTo(crystalScreen.dx, crystalScreen.dy - r * 0.34)
          ..lineTo(crystalScreen.dx + r * 0.32, crystalScreen.dy)
          ..lineTo(crystalScreen.dx, crystalScreen.dy + r * 0.34)
          ..lineTo(crystalScreen.dx - r * 0.32, crystalScreen.dy)
          ..close();
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(Colors.white, 0.88),
          1.4,
          round: true,
        );
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(accent, 0.62),
          0.8,
          round: true,
        );

      case FactionId.axiomMachine:
        // `str_crystal_axiom` — Cristal Quântico Tesseract (`14_str_crystal_axiom_cristal_tesseract.png`):
        // 3 TerraVein conduits + 4 splayed `X` stabilizer legs with triangular footpads + glowing central
        // cyan core hub + 4 upward angled collector arms cradling a levitating 4D Tesseract Hypercube
        // wrapped in crackling voltaic lightning arcs (`AxiomSkeletalRig` `O(1)` DP)!
        final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
        final arcJitter = AxiomSkeletalRig.dpVoltaicArcJitter[pIdx];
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
            _axiomTitanium,
            3.4,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            Iso3D.withAlpha(veinCols[k], 0.88),
            1.6,
          );
          Iso3D.fillCircle(canvas, Offset(vx, vy), 3.1, _axiomChrome);
          Iso3D.fillCircle(canvas, Offset(vx, vy), 1.5, veinCols[k]);
        }

        // Central sub-crustal hub + glowing cyan energy sockets
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.50,
          radiusTop: r * 0.42,
          zBottom: r * 0.08,
          zTop: r * 0.34,
          yaw: _iso45 * 0.5,
          wallColor: _axiomSlate,
          roofColor: _axiomChrome,
          rimColor: _axiomQuantumCyan,
        );

        // 4 splayed lower stabilizer legs in `X` + 4 upward angled collector arms (sorted North -> South)
        final zCubeMid = r * 1.02 + hoverZ;
        for (final k in const <int>[2, 3, 1, 0]) {
          final a = _iso45 + k * (math.pi * 0.5);
          final ca = math.cos(a);
          final sa = math.sin(a);
          final hubLow = Offset(
            cx + ca * r * 0.28,
            cy + sa * r * 0.28 * Iso3D.tiltY - r * 0.22 * Iso3D.zScale,
          );
          final kneeLow = Offset(
            cx + ca * r * 0.72,
            cy + sa * r * 0.72 * Iso3D.tiltY - r * 0.14 * Iso3D.zScale,
          );
          final footLow = Offset(
            cx + ca * r * 1.08,
            cy + sa * r * 1.08 * Iso3D.tiltY,
          );
          // Stabilizer footpad + armored leg strut with cyan strip
          Iso3D.drawLineRound(
            canvas,
            Offset(footLow.dx - 2.6, footLow.dy + 0.6),
            Offset(footLow.dx + 2.6, footLow.dy + 0.6),
            _axiomAbyss,
            3.2,
          );
          Iso3D.drawLineRound(canvas, hubLow, kneeLow, _axiomAbyss, 4.2);
          Iso3D.drawLineRound(canvas, hubLow, kneeLow, _axiomChrome, 2.4);
          Iso3D.drawLineRound(canvas, hubLow, kneeLow, _axiomQuantumCyan, 1.0);
          Iso3D.drawLineRound(canvas, kneeLow, footLow, _axiomAbyss, 3.8);
          Iso3D.drawLineRound(canvas, kneeLow, footLow, _axiomMirror, 2.1);

          // Upper angled collector arm rising from hub to cradle the 4D Tesseract
          final armElbow = Offset(
            cx + ca * r * 0.76,
            cy + sa * r * 0.76 * Iso3D.tiltY - r * 0.58 * Iso3D.zScale,
          );
          final armTip = Offset(
            cx + ca * r * 0.58,
            cy + sa * r * 0.58 * Iso3D.tiltY - (zCubeMid - r * 0.16) * Iso3D.zScale,
          );
          Iso3D.drawLineRound(canvas, hubLow, armElbow, _axiomSlate, 3.6);
          Iso3D.drawLineRound(canvas, hubLow, armElbow, _axiomChrome, 1.9);
          Iso3D.drawLineRound(canvas, armElbow, armTip, _axiomMirror, 2.0);
          Iso3D.fillCircle(canvas, armTip, 1.8, _axiomGlow);
        }

        // Glowing cyan core beam rising from hub into the 4D Tesseract
        final hubTop = Offset(cx, cy - r * 0.34 * Iso3D.zScale);
        final tesseractCenter = Offset(cx, cy - zCubeMid * Iso3D.zScale);
        Iso3D.drawLineRound(
          canvas,
          hubTop,
          tesseractCenter,
          Iso3D.withAlpha(_axiomQuantumCyan, 0.52),
          4.0,
        );
        Iso3D.drawLineRound(canvas, hubTop, tesseractCenter, Colors.white, 1.4);

        // Levitating 4D Tesseract Hypercube + crackling voltaic lightning arcs (`14_str_crystal_axiom...`)
        _drawAxiomTesseractCube4D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: zCubeMid,
          outerHalf: r * 0.42,
          spinYaw: _iso45 + visualTime * 0.5,
        );
        final apexArc = Offset(
          tesseractCenter.dx,
          tesseractCenter.dy - r * 0.58 * Iso3D.zScale,
        );
        for (final side in const <double>[-1.0, 1.0]) {
          final tipOrigin = Offset(
            cx + side * r * 0.58,
            tesseractCenter.dy + r * 0.18 * Iso3D.zScale,
          );
          final midArc = Offset(
            cx + side * r * (0.50 + 0.08 * arcJitter),
            tesseractCenter.dy - r * 0.24 * Iso3D.zScale,
          );
          Iso3D.drawLineRound(canvas, tipOrigin, midArc, _axiomGlow, 1.6);
          Iso3D.drawLineRound(canvas, midArc, apexArc, Colors.white, 1.2);
        }

      case FactionId.chromeCyborg:
        // `str_crystal_cyborg` — Cristal Termo-Cromo Rubro (`13_str_crystal_cyborg_termo_cromo_rubro.png`):
        // Driven by `CyborgKinematicDpTable` (`O(1)`): circular incandescent crimson-orange mechanical well
        // anchored by 4 curved arachnid chrome-titanium legs + 3 talons each (`Y`-sorted North -> South),
        // levitating faceted Ruby-Crimson Crystal & crossed `X` gyroscopic crimson plasma rings with voltaic arcs!
        final phaseQ = CyborgKinematicDpTable.quantizePhase(visualTime);
        final wellPulse = CyborgKinematicDpTable.boneAux(
          CyborgRigId.thermoCrystal,
          phaseQ,
          CyborgKinematicDpTable.bCryThermalWell,
        );
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final va = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
          final vx = cx + math.cos(va) * r * 1.18;
          final vy = cy + math.sin(va) * r * 1.18 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            const Color(0xFF3F3F46),
            3.0,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            Iso3D.withAlpha(veinCols[k], 0.82),
            1.3,
          );
        }

        void drawArachnidAnchorClaw(int clawIdx, double clawAng) {
          final gripShift = CyborgKinematicDpTable.boneGx(
                CyborgRigId.thermoCrystal,
                phaseQ,
                CyborgKinematicDpTable.bCryArachnidClaw0 + clawIdx,
              ).abs() -
              0.78;
          final ca = math.cos(clawAng);
          final sa = math.sin(clawAng);
          final hipPt = Iso3D.project(
            cx,
            cy,
            r * 0.56,
            0,
            r * 0.28,
            ca,
            sa,
          );
          final kneePt = Iso3D.project(
            cx,
            cy,
            r * (0.94 + gripShift),
            0,
            r * 0.50,
            ca,
            sa,
          );
          final footPt = Iso3D.project(
            cx,
            cy,
            r * (1.12 + gripShift),
            0,
            0.0,
            ca,
            sa,
          );
          Iso3D.drawLineRound(
            canvas,
            hipPt,
            kneePt,
            const Color(0xFF52525B),
            3.4,
          );
          Iso3D.drawLineRound(
            canvas,
            kneePt,
            footPt,
            const Color(0xFFCBD5E1),
            3.2,
          );
          Iso3D.fillCircle(canvas, kneePt, 2.0, const Color(0xFF27272A));
          Iso3D.strokeCircle(canvas, kneePt, 2.0, primary, 0.9);
          // 3 sharp chrome talons dug into the ground
          for (final tOff in const <double>[-0.14, 0.0, 0.14]) {
            final talonPt = Iso3D.project(
              cx,
              cy,
              r * (1.28 + gripShift),
              r * tOff,
              0.0,
              ca,
              sa,
            );
            Iso3D.drawLineRound(
              canvas,
              footPt,
              talonPt,
              const Color(0xFFE2E8F0),
              1.5,
            );
          }
        }

        // 1. Northern curved arachnid claws (`sin(a) < 0`, behind socket well)
        const clawAngles = <double>[
          -math.pi * 0.78,
          -math.pi * 0.22,
          math.pi * 0.16,
          math.pi * 0.84,
        ];
        for (var k = 0; k < 4; k++) {
          if (math.sin(clawAngles[k]) < 0.0) {
            drawArachnidAnchorClaw(k, clawAngles[k]);
          }
        }

        // 2. Circular incandescent crimson-orange mechanical socket well
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 12,
          radiusBottom: r * 0.84,
          radiusTop: r * 0.68,
          zBottom: 0,
          zTop: r * 0.34,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFCBD5E1),
        );
        final wellTopY = cy - r * 0.34 * Iso3D.zScale;
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, wellTopY),
            width: r * 0.96,
            height: r * 0.96 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(primary, 0.86 * wellPulse),
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, wellTopY),
            width: r * 0.68,
            height: r * 0.68 * Iso3D.tiltY,
          ),
          const Color(0xFFFEF08A),
          1.3,
        );

        // 3. Southern curved arachnid claws (`sin(a) >= 0`, in front of socket well)
        for (var k = 0; k < 4; k++) {
          if (math.sin(clawAngles[k]) >= 0.0) {
            drawArachnidAnchorClaw(k, clawAngles[k]);
          }
        }

        // 4. Levitating Ruby-Crimson Polyhedral Crystal + Crossed `X` Gyroscopic Crimson Plasma Rings & Voltaic Arcs!
        final crystalZ = r * 1.04 + hoverZ;
        final crystalCenter = Offset(cx, cy - crystalZ * Iso3D.zScale);
        final tiltA = CyborgKinematicDpTable.boneAux(
          CyborgRigId.thermoCrystal,
          phaseQ,
          CyborgKinematicDpTable.bCryGyroPlasmaA,
        );
        final tiltB = CyborgKinematicDpTable.boneAux(
          CyborgRigId.thermoCrystal,
          phaseQ,
          CyborgKinematicDpTable.bCryGyroPlasmaB,
        );

        void drawGyroPlasmaHalf(double tilt, bool backHalf) {
          canvas.save();
          canvas.translate(crystalCenter.dx, crystalCenter.dy);
          canvas.rotate(tilt);
          final rect = Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.66,
            height: r * 0.86,
          );
          final startAng = backHalf ? math.pi : 0.0;
          Iso3D.strokeArc(
            canvas,
            rect,
            startAng,
            math.pi,
            Iso3D.withAlpha(primary, 0.88),
            3.0,
          );
          Iso3D.strokeArc(
            canvas,
            rect,
            startAng,
            math.pi,
            const Color(0xFFFFE4E6),
            1.1,
          );
          canvas.restore();
        }

        drawGyroPlasmaHalf(tiltA, true);
        drawGyroPlasmaHalf(tiltB, true);

        // White-pink jagged voltaic plasma arcs orbiting crystal
        for (var v = 0; v < 4; v++) {
          final va = visualTime * 2.0 + v * (math.pi * 0.5);
          final p0 = Offset(
            crystalCenter.dx + math.cos(va) * r * 0.78,
            crystalCenter.dy + math.sin(va) * r * 0.56,
          );
          final pMid = Offset(
            crystalCenter.dx + math.cos(va + 0.38) * r * 0.90,
            crystalCenter.dy + math.sin(va + 0.38) * r * 0.64,
          );
          final p1 = Offset(
            crystalCenter.dx + math.cos(va + 0.75) * r * 0.74,
            crystalCenter.dy + math.sin(va + 0.75) * r * 0.52,
          );
          Iso3D.drawLineRound(canvas, p0, pMid, const Color(0xFFFFE4E6), 1.15);
          Iso3D.drawLineRound(canvas, pMid, p1, primary, 1.25);
        }

        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.58,
          halfHeight: r * 0.76,
          spinAngle: -visualTime * 0.5,
          primary: primary,
          accent: const Color(0xFFFFE4E6),
        );

        drawGyroPlasmaHalf(tiltA, false);
        drawGyroPlasmaHalf(tiltB, false);

      case FactionId.astralAlien:
        // `str_crystal_alien` — Cristal Astral de Quasar (`12_str_crystal_alien_cristal_astral_de_quasar.png`):
        // Circular cyan-lit containment socket gripped by 3 heavy curved tripod anchoring claws
        // (`Y`-sorted back-to-front), levitating multifaceted violet-cyan octahedral Quasar Crystal &
        // orbiting crystalline satellite shards driven by `AstralSkeletalKinematicsDp`!
        const arch = AstralRigArchetype.quasarCrystalSocket;
        final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);
        const veinCols = <Color>[
          Color(0xFF00E5FF),
          Color(0xFF10B981),
          Color(0xFFFACC15),
        ];
        for (var k = 0; k < 3; k++) {
          final va = -math.pi * 0.5 + k * (2.0 * math.pi / 3.0);
          final vx = cx + math.cos(va) * r * 1.22;
          final vy = cy + math.sin(va) * r * 1.22 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            _veyrObsidian,
            2.8,
          );
          Iso3D.drawLineButt(
            canvas,
            Offset(cx, cy),
            Offset(vx, vy),
            Iso3D.withAlpha(veinCols[k], 0.80),
            1.3,
          );
        }

        void drawHeavyTripodClamp(double clawAng) {
          final ca = math.cos(clawAng);
          final sa = math.sin(clawAng);
          final knuckle = Offset(
            cx + ca * r * 0.62,
            cy + sa * r * 0.62 * Iso3D.tiltY - r * 0.44 * Iso3D.zScale,
          );
          final elbow = Offset(
            cx + ca * r * 0.96,
            cy + sa * r * 0.96 * Iso3D.tiltY - r * 0.22 * Iso3D.zScale,
          );
          final footHook = Offset(
            cx + ca * r * 1.08,
            cy + sa * r * 1.08 * Iso3D.tiltY,
          );
          final innerHook = Offset(
            cx + ca * r * 0.90,
            cy + sa * r * 0.90 * Iso3D.tiltY + 1.4,
          );
          Iso3D.drawLineRound(canvas, knuckle, elbow, _veyrChromeShade, 3.8);
          Iso3D.drawLineRound(canvas, elbow, footHook, _veyrIndigo, 3.4);
          Iso3D.drawLineRound(canvas, footHook, innerHook, _veyrChrome, 2.2);
          // Glowing cyan knuckle plate (`12_str_crystal_alien`)
          Iso3D.fillCircle(canvas, knuckle, 2.2, _veyrWarpCyan);
        }

        // 1. Rear tripod clamps (`sin(a) < 0`)
        for (final a in const <double>[math.pi * 1.18, math.pi * 1.82, math.pi * 0.50]) {
          if (math.sin(a) < 0.0) drawHeavyTripodClamp(a);
        }

        // 2. Circular dark-chrome containment socket + glowing cyan inner aperture ring (`12_str_crystal_alien`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 10,
          radiusBottom: r * 0.68,
          radiusTop: r * 0.58,
          zBottom: 0,
          zTop: r * 0.34,
          wallColor: _veyrObsidian,
          roofColor: _veyrObsidian,
          rimColor: _veyrChromeShade,
        );
        final socketTopY = cy - r * 0.34 * Iso3D.zScale;
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, socketTopY),
            width: r * 0.92,
            height: r * 0.92 * Iso3D.tiltY,
          ),
          _veyrWarpCyan,
          2.2,
        );

        // 3. Front tripod clamp (`sin(a) >= 0`)
        for (final a in const <double>[math.pi * 1.18, math.pi * 1.82, math.pi * 0.50]) {
          if (math.sin(a) >= 0.0) drawHeavyTripodClamp(a);
        }

        final crystalZ = AstralSkeletalKinematicsDp.jointAtPhaseQ(
              arch,
              phaseQ,
              AstralSkeletalKinematicsDp.cryMainOctahedron,
              2,
            ) *
            r;

        void drawSatelliteShard(int shardIdx) {
          final bone = AstralSkeletalKinematicsDp.cryShard0 + shardIdx;
          final slx =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 0) *
                  r;
          final sly =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 1) *
                  r;
          final slz =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 2) *
                  r;
          final sx = cx + slx;
          final sy = cy + sly * Iso3D.tiltY - slz * Iso3D.zScale;
          Iso3D.drawCrystalOctahedron3D(
            canvas,
            cx: sx,
            cy: sy,
            zCenter: 0,
            radius: r * 0.14,
            halfHeight: r * 0.18,
            spinAngle: visualTime + shardIdx,
            primary: _veyrChromeShade,
            accent: _veyrWarpCyan,
          );
        }

        // 4. Far orbiting shards -> Large Octahedral Quasar Crystal -> Near orbiting shards!
        for (var sIdx = 0; sIdx < 3; sIdx++) {
          final sly = AstralSkeletalKinematicsDp.jointAtPhaseQ(
            arch,
            phaseQ,
            AstralSkeletalKinematicsDp.cryShard0 + sIdx,
            1,
          );
          if (sly < 0.0) drawSatelliteShard(sIdx);
        }

        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: crystalZ,
          radius: r * 0.62,
          halfHeight: r * 0.80,
          spinAngle: visualTime * 0.5 + 0.38,
          primary: primary,
          accent: accent,
        );

        for (var sIdx = 0; sIdx < 3; sIdx++) {
          final sly = AstralSkeletalKinematicsDp.jointAtPhaseQ(
            arch,
            phaseQ,
            AstralSkeletalKinematicsDp.cryShard0 + sIdx,
            1,
          );
          if (sly >= 0.0) drawSatelliteShard(sIdx);
        }

      case FactionId.gaiaMonster:
        // `str_crystal_gaia` — Cristal Bio-Esmeralda Vivo (`str_crystal_gaia_bio_esmeralda.png`):
        // 4 arched fossil-ivory root-claws with lime-green under-arch lightning, woody emerald stalk,
        // sculpted bone-ivory calyx cup & levitating multifaceted emerald crystal wrapped in voltaic arcs!
        final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
        final dpBase = GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.symbioticHeartOrgan,
          isMoving: true,
          phase: phase,
        );
        final arcPulse = GaiaFeralSkeletonRig.at(
          dpBase,
          GaiaFeralSkeletonRig.chBioArcPulse,
        );

        void drawArchedIvoryRoots(bool frontPass) {
          for (var k = 0; k < 4; k++) {
            final a = _iso45 + k * (math.pi * 0.5);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final tipPt = Offset(
              cx + math.cos(a) * r * 1.16,
              cy + math.sin(a) * r * 1.16 * Iso3D.tiltY,
            );
            final archKnee = Offset(
              cx + math.cos(a) * r * 0.78,
              cy +
                  math.sin(a) * r * 0.78 * Iso3D.tiltY -
                  r * 0.30 * Iso3D.zScale,
            );
            final stalkJoin = Offset(
              cx + math.cos(a) * r * 0.30,
              cy +
                  math.sin(a) * r * 0.30 * Iso3D.tiltY -
                  r * 0.34 * Iso3D.zScale,
            );
            // Jagged lime-green bioelectric arc beneath root arch (`str_crystal_gaia_bio_esmeralda.png`)
            final underArc = Offset(
              cx + math.cos(a + 0.16) * r * 0.62,
              cy +
                  math.sin(a + 0.16) * r * 0.62 * Iso3D.tiltY -
                  r * 0.06 * Iso3D.zScale,
            );
            Iso3D.drawLineRound(
              canvas,
              stalkJoin,
              underArc,
              Iso3D.withAlpha(_gaiaLime, 0.55 + 0.35 * arcPulse),
              1.3,
            );
            Iso3D.drawLineRound(
              canvas,
              underArc,
              tipPt,
              Iso3D.withAlpha(Colors.white, 0.45 + 0.35 * arcPulse),
              0.9,
            );
            // Arched woody-emerald & fossil-ivory root-claw
            Iso3D.scratchPath
              ..reset()
              ..moveTo(stalkJoin.dx, stalkJoin.dy)
              ..quadraticBezierTo(archKnee.dx, archKnee.dy, tipPt.dx, tipPt.dy);
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaBoneTan,
              4.0,
              round: true,
            );
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaIvory,
              1.8,
              round: true,
            );
          }
        }

        drawArchedIvoryRoots(false);

        // Woody emerald trunk + sculpted fossil-ivory bone calyx cup
        Iso3D.drawCoolingTowerOrCylinder3D(
          canvas,
          cx: cx,
          cy: cy,
          radiusBottom: r * 0.36,
          radiusTop: r * 0.58,
          zBottom: r * 0.16,
          zTop: r * 0.62,
          waistScale: 0.76,
          bodyColor: _gaiaBoneTan,
          bandColor: _gaiaIvory,
          innerCoreColor: _gaiaEmerald,
        );

        drawArchedIvoryRoots(true);

        void drawCalyxCrownHorns(bool frontPass) {
          for (var k = 0; k < 4; k++) {
            final pa = _iso45 * 0.5 + k * (math.pi * 0.5);
            final isFront = math.sin(pa) >= 0.0;
            if (isFront != frontPass) continue;
            final pBase = Offset(
              cx + math.cos(pa) * r * 0.52,
              cy +
                  math.sin(pa) * r * 0.52 * Iso3D.tiltY -
                  r * 0.56 * Iso3D.zScale,
            );
            final pTip = Offset(
              cx + math.cos(pa) * r * 0.68,
              cy +
                  math.sin(pa) * r * 0.68 * Iso3D.tiltY -
                  r * 0.80 * Iso3D.zScale,
            );
            Iso3D.drawLineRound(canvas, pBase, pTip, _gaiaBoneTan, 2.8);
            Iso3D.drawLineRound(canvas, pBase, pTip, _gaiaIvory, 1.3);
          }
        }

        drawCalyxCrownHorns(false);

        final zCrystal = r * 1.06 + hoverZ;
        final eqY = cy - zCrystal * Iso3D.zScale;
        Iso3D.fillCircle(
          canvas,
          Offset(cx, eqY),
          r * 0.72,
          Iso3D.withAlpha(_gaiaEmerald, 0.22 + 0.10 * arcPulse),
        );
        Iso3D.drawCrystalOctahedron3D(
          canvas,
          cx: cx,
          cy: cy,
          zCenter: zCrystal,
          radius: r * 0.60,
          halfHeight: r * 0.74,
          spinAngle: visualTime * 0.5,
          primary: _gaiaEmerald,
          accent: _gaiaLime,
        );
        // Crackling white-lime voltaic lightning ring around the levitating emerald crystal
        for (var k = 0; k < 4; k++) {
          final aa = visualTime + k * (math.pi * 0.5);
          final a0 = Offset(
            cx + math.cos(aa) * r * 0.56,
            eqY + math.sin(aa) * r * 0.56 * Iso3D.tiltY,
          );
          final aMid = Offset(
            cx + math.cos(aa + 0.38) * r * 0.72,
            eqY + math.sin(aa + 0.38) * r * 0.72 * Iso3D.tiltY - 2.0,
          );
          final a1 = Offset(
            cx + math.cos(aa + 0.72) * r * 0.54,
            eqY + math.sin(aa + 0.72) * r * 0.54 * Iso3D.tiltY + 2.0,
          );
          Iso3D.drawLineRound(
            canvas,
            a0,
            aMid,
            Iso3D.withAlpha(_gaiaLime, 0.88),
            1.4,
          );
          Iso3D.drawLineRound(
            canvas,
            aMid,
            a1,
            Iso3D.withAlpha(Colors.white, 0.82),
            1.0,
          );
        }

        drawCalyxCrownHorns(true);

      case FactionId.phageVirus:
        // `str_crystal_virus` — Cristal Nanoviral Cápside-Ω (`12_str_crystal_virus_cristal_nanoviral_capside_omega.png`):
        // Dense radial nest of sinuous magenta & cyan-turquoise viral roots infecting the TerraVein Sanctuary,
        // dark biomechanical pedestal with glowing vertical magenta slit & cyan throat orb, and 4 large curved
        // articulated claws (`2 rear -> Bicolor Octahedron Crystal -> 2 front`) cradling the levitating crystal!
        // 1. Sub-crustal cyan-turquoise TerraVein glow fissures + 10 sinuous organic viral roots
        for (var v = 0; v < 5; v++) {
          final va = 0.20 + v * (2.0 * math.pi / 5.0);
          final gx = cx + math.cos(va) * r * 1.12;
          final gy = cy + math.sin(va) * r * 1.12 * Iso3D.tiltY;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx, cy),
            Offset(gx, gy),
            Iso3D.withAlpha(_phageTurquoise, 0.40),
            3.6,
          );
        }
        for (var k = 0; k < 10; k++) {
          final a = 0.14 + k * (2.0 * math.pi / 10.0);
          final len = (k.isEven ? 1.28 : 1.08) * r;
          final curl = (k.isEven ? 0.22 : -0.20);
          final midX = cx + math.cos(a + curl) * len * 0.56;
          final midY = cy + math.sin(a + curl) * len * 0.56 * Iso3D.tiltY;
          final endX = cx + math.cos(a) * len;
          final endY = cy + math.sin(a) * len * Iso3D.tiltY;
          Iso3D.scratchPath
            ..reset()
            ..moveTo(cx, cy)
            ..quadraticBezierTo(midX, midY, endX, endY);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _phageRootDark,
            k.isEven ? 2.8 : 2.0,
            round: true,
          );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _phageRootLit,
            1.1,
            round: true,
          );
        }

        // Helper for the 4 large curved biomechanical cradling claws (`12_str_crystal_virus.png`)
        void drawCradlingClaw(double ang) {
          final ca = math.cos(ang);
          final sa = math.sin(ang);
          final basePt = Offset(
            cx + ca * r * 0.36,
            cy + sa * r * 0.36 * Iso3D.tiltY - r * 0.36 * Iso3D.zScale,
          );
          final elbowPt = Offset(
            cx + ca * r * 0.84,
            cy + sa * r * 0.84 * Iso3D.tiltY - r * 0.78 * Iso3D.zScale,
          );
          final wristPt = Offset(
            cx + ca * r * 0.76,
            cy + sa * r * 0.76 * Iso3D.tiltY - r * 1.32 * Iso3D.zScale,
          );
          final outerTalon = Offset(
            cx + ca * r * 0.34,
            cy + sa * r * 0.34 * Iso3D.tiltY - r * 1.62 * Iso3D.zScale,
          );
          final innerTalon = Offset(
            cx + ca * r * 0.44,
            cy + sa * r * 0.44 * Iso3D.tiltY - r * 1.18 * Iso3D.zScale,
          );

          Iso3D.drawLineRound(canvas, basePt, elbowPt, _phageGunmetalDark, 4.2);
          Iso3D.drawLineRound(canvas, basePt, elbowPt, _phageRootLit, 1.8);
          Iso3D.drawLineRound(canvas, elbowPt, wristPt, _phageGunmetalMid, 3.8);
          Iso3D.drawLineRound(
            canvas,
            wristPt,
            outerTalon,
            const Color(0xFFCBD5E1),
            2.4,
          );
          Iso3D.drawLineRound(
            canvas,
            elbowPt,
            innerTalon,
            const Color(0xFF94A3B8),
            1.8,
          );
          // Glowing cyan servo-joint eye on each claw elbow (`12_str_crystal_virus.png`)
          Iso3D.fillCircle(canvas, elbowPt, 2.0, _phageGunmetalDark);
          Iso3D.fillCircle(canvas, elbowPt, 1.1, _phageCyanCore);
        }

        // 2. Rear pair of curved cradling claws (`sin(ang) < 0`)
        for (final ang in const <double>[math.pi * 1.22, math.pi * 1.78]) {
          drawCradlingClaw(ang);
        }

        // 3. Dark biomechanical pedestal with buttress legs, vertical magenta core slit & cyan throat orb
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.64,
          radiusTop: r * 0.46,
          zBottom: 0,
          zTop: r * 0.42,
          yaw: _iso45 * 0.5,
          wallColor: _phageGunmetalDark,
          roofColor: _phageGunmetalMid,
          rimColor: _phageTurquoise,
        );
        for (final bAng in const <double>[
          math.pi * 0.22,
          math.pi * 0.36,
          math.pi * 0.64,
          math.pi * 0.78,
        ]) {
          final bTop = Offset(
            cx + math.cos(bAng) * r * 0.42,
            cy + math.sin(bAng) * r * 0.42 * Iso3D.tiltY - r * 0.36 * Iso3D.zScale,
          );
          final bFoot = Offset(
            cx + math.cos(bAng) * r * 0.72,
            cy + math.sin(bAng) * r * 0.72 * Iso3D.tiltY,
          );
          Iso3D.drawLineRound(canvas, bTop, bFoot, _phageGunmetalLit, 2.6);
        }
        // Vertical glowing magenta slit + cyan pedestal throat orb (`12_str_crystal_virus.png`)
        final slitBot = Offset(cx, cy + r * 0.24 * Iso3D.tiltY - r * 0.10 * Iso3D.zScale);
        final slitTop = Offset(cx, cy - r * 0.40 * Iso3D.zScale);
        Iso3D.drawLineRound(canvas, slitBot, slitTop, _phageMagenta, 3.0);
        Iso3D.drawLineRound(canvas, slitBot, slitTop, _phageNeonPink, 1.3);
        Iso3D.fillCircle(canvas, slitTop, r * 0.16, _phageTurquoise);
        Iso3D.fillCircle(canvas, slitTop, r * 0.08, _phageCyanCore);

        // 4. Large Translucent Bicolor Octahedron Crystal (Cyan-Turquoise upper + Neon-Magenta lower)!
        final crystalZ = r * 1.12 + hoverZ;
        final topApex = Offset(cx, cy - (crystalZ + r * 0.62) * Iso3D.zScale);
        final botApex = Offset(cx, cy - (crystalZ - r * 0.58) * Iso3D.zScale);
        final midY = cy - crystalZ * Iso3D.zScale;
        final spin = visualTime * 0.5 + 0.35;
        final cs = math.cos(spin);
        final ss = math.sin(spin);
        final eqPts = <Offset>[
          Offset(cx + cs * r * 0.56, midY + ss * r * 0.56 * Iso3D.tiltY),
          Offset(cx - ss * r * 0.56, midY + cs * r * 0.56 * Iso3D.tiltY),
          Offset(cx - cs * r * 0.56, midY - ss * r * 0.56 * Iso3D.tiltY),
          Offset(cx + ss * r * 0.56, midY - cs * r * 0.56 * Iso3D.tiltY),
        ];
        for (var k = 0; k < 4; k++) {
          final next = (k + 1) & 3;
          final e0 = eqPts[k];
          final e1 = eqPts[next];
          if ((e0.dy + e1.dy) * 0.5 - midY < -r * 0.16) continue;
          final lit = (e0.dx + e1.dx) * 0.5 <= cx;

          // Upper cyan-turquoise facet
          Iso3D.scratchPath
            ..reset()
            ..moveTo(topApex.dx, topApex.dy)
            ..lineTo(e0.dx, e0.dy)
            ..lineTo(e1.dx, e1.dy)
            ..close();
          Iso3D.fillPath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(lit ? _phageCyanCore : _phageTurquoise, 0.86),
          );
          Iso3D.strokePath(canvas, Iso3D.scratchPath, Colors.white, 1.1, round: true);

          // Lower neon-magenta facet (`12_str_crystal_virus.png` bicolor signature!)
          Iso3D.scratchPath
            ..reset()
            ..moveTo(botApex.dx, botApex.dy)
            ..lineTo(e1.dx, e1.dy)
            ..lineTo(e0.dx, e0.dy)
            ..close();
          Iso3D.fillPath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(lit ? _phageNeonPink : _phageMagenta, 0.88),
          );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            const Color(0xEEFFFFFF),
            1.0,
            round: true,
          );
        }

        // 5. Front pair of curved cradling claws (`sin(ang) >= 0`)
        for (final ang in const <double>[math.pi * 0.22, math.pi * 0.78]) {
          drawCradlingClaw(ang);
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
        // `bas_solar` — Cidadela Noosférica Lumina (`10_bas_solar_cidadela_noosferica_lumina.png`):
        // Colossal 3-tiered octagonal fortress in pearl-platinum & white-gold with continuous
        // luminous golden terrace rings (`#FACC15`), recessed cyan-emerald light band on Tier 2,
        // sloped vertex buttresses, grand illuminated golden portals + stairways/ramps, and a
        // circular glowing cyan-white noospheric oculus lens set in a golden bezel on the Tier 3 sanctum!
        // 1. Rear lateral sloped buttresses (`Y < cy`)
        for (final ba in const <double>[-math.pi * 0.85, -math.pi * 0.15]) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: ba,
            bx: r * 0.98,
            by: 0,
            zBottom: 0,
            zTop: r * 0.32,
            halfLenX: r * 0.24,
            halfWidY: r * 0.12,
            topTaper: 0.62,
            baseColor: const Color(0xFFCBD5E1),
            topColor: const Color(0xFFF8FAFC),
            rimColor: accent,
          );
        }

        // 2. Tier 1 colossal octagonal bastion + continuous golden terrace ring (`#FACC15`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.18,
          radiusTop: r * 1.06,
          zBottom: 0,
          zTop: r * 0.38,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFCBD5E1),
          roofColor: const Color(0xFFF1F5F9),
          rimColor: accent,
        );

        // 3. Tier 2 octagonal terrace + recessed cyan-emerald light band + continuous golden terrace ring
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.80,
          zBottom: r * 0.38,
          zTop: r * 0.56,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF99F6E4),
          roofColor: const Color(0xFFE2E8F0),
          rimColor: primary,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.82,
          radiusTop: r * 0.76,
          zBottom: r * 0.54,
          zTop: r * 0.72,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFE2E8F0),
          roofColor: const Color(0xFFF8FAFC),
          rimColor: accent,
        );

        // 4. Tier 3 octagonal sanctum + continuous golden crown ring + glowing circular Noospheric Oculus (`10`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.58,
          radiusTop: r * 0.52,
          zBottom: r * 0.72,
          zTop: r * 1.02,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFFF8FAFC),
          roofColor: Colors.white,
          rimColor: accent,
        );
        final oculusZ = r * 1.02;
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 0.28,
          radiusTop: r * 0.22,
          zBottom: oculusZ,
          zTop: oculusZ + r * 0.10,
          yaw: _iso45 * 0.5,
          wallColor: accent,
          roofColor: const Color(0xFFFEF08A),
          rimColor: Colors.white,
        );
        final oculusCenter =
            Offset(cx, cy - (oculusZ + r * 0.11) * Iso3D.zScale);
        final oculusPulse = 0.84 + 0.16 * math.sin(visualTime * 2.0);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: oculusCenter,
            width: r * 0.34 * oculusPulse,
            height: r * 0.34 * Iso3D.tiltY * oculusPulse,
          ),
          Iso3D.withAlpha(primary, 0.75),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: oculusCenter,
            width: r * 0.24,
            height: r * 0.24 * Iso3D.tiltY,
          ),
          Colors.white,
        );

        // 5. Twin front-diagonal illuminated golden portals + grand stepped stairways & front buttress ramp (`10`)
        for (final rampYaw in const <double>[math.pi * 0.26, math.pi * 0.74]) {
          final rc = math.cos(rampYaw);
          final rs = math.sin(rampYaw);
          final portalPt =
              Iso3D.project(cx, cy, r * 0.90, 0, r * 0.28, rc, rs);
          Iso3D.fillCircle(canvas, portalPt, r * 0.12, accent);
          Iso3D.fillCircle(
            canvas,
            portalPt,
            r * 0.06,
            const Color(0xFFFEF08A),
          );
          Iso3D.drawHazardRamp3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: rampYaw,
            startX: r * 0.84,
            endX: r * 1.24,
            offsetY: 0,
            halfWidth: r * 0.20,
            zHigh: r * 0.26,
            stripeColor: accent,
          );
        }
        // Central front white-gold buttress ramp (`angle = +pi/2`)
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: math.pi * 0.50,
          startX: r * 0.92,
          endX: r * 1.22,
          offsetY: 0,
          halfWidth: r * 0.13,
          zHigh: r * 0.26,
          rampColor: const Color(0xFFF8FAFC),
          stripeColor: accent,
        );

      case FactionId.axiomMachine:
        // `bas_axiom` — Forja Matricial Omni-Core (`12_bas_axiom_forja_matricial_omni_core.png`):
        // Stepped pyramidal/octagonal chrome-silver & titanium citadel with 2 divergent front
        // industrial hazard ramps (yellow/black stripes), 3 mirrored-chrome reactor spheres nestled
        // in the Left, Right & Front bays (each with glowing cyan zenith node & front cyan viewport),
        // central vertical cyan telemetry ladder & levitating 4D Tesseract Hypercube atop circular pedestal!
        final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
        final cubeHover = AxiomSkeletalRig.dpMagLevHoverZ[pIdx] * r * 0.14;

        void drawOmniReactorSphere(double sx, double sy, double zBase, double rad) {
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: sx,
            cy: sy,
            radiusBottom: rad * 0.76,
            radiusTop: rad * 0.72,
            zBottom: 0,
            zTop: zBase,
            bodyColor: _axiomTitanium,
            bandColor: _axiomSlate,
          );
          Iso3D.drawDome3D(
            canvas,
            cx: sx,
            cy: sy,
            zBase: zBase,
            radius: rad,
            fullSphere: true,
            domeColor: _axiomChrome,
            collarColor: _axiomSlate,
          );
          final zenithY = sy - (zBase + rad * 1.18) * Iso3D.zScale;
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: Offset(sx, zenithY),
              width: rad * 0.92,
              height: rad * 0.92 * Iso3D.tiltY,
            ),
            _axiomAbyss,
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(
              center: Offset(sx, zenithY),
              width: rad * 0.56,
              height: rad * 0.56 * Iso3D.tiltY,
            ),
            _axiomQuantumCyan,
          );
          final frontPort = Offset(
            sx,
            sy - (zBase + rad * 0.36) * Iso3D.zScale + rad * 0.28,
          );
          Iso3D.fillCircle(canvas, frontPort, rad * 0.24, _axiomAbyss);
          Iso3D.fillCircle(canvas, frontPort, rad * 0.14, _axiomGlow);
        }

        // 1. Stepped octagonal foundation & lateral rear buttresses
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.32,
          radiusTop: r * 1.12,
          zBottom: 0,
          zTop: r * 0.22,
          yaw: _iso45 * 0.5,
          wallColor: _axiomTitanium,
          roofColor: _axiomSlate,
          rimColor: _axiomChrome,
        );

        // 2. Left & Right lateral mirrored-chrome reactor spheres (`Y` behind front ramps)
        for (final side in const <double>[-0.98, 0.98]) {
          drawOmniReactorSphere(
            cx + side * r,
            cy - r * 0.04,
            r * 0.14,
            r * 0.31,
          );
        }

        // 3. Stepped pyramidal chrome-silver & titanium Omni-Core bastion + vertical cyan spine
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy - r * 0.06,
          sides: 8,
          radiusBottom: r * 1.02,
          radiusTop: r * 0.68,
          zBottom: r * 0.18,
          zTop: r * 0.72,
          yaw: _iso45 * 0.5,
          wallColor: _axiomChrome,
          roofColor: _axiomMirror,
          rimColor: _axiomSlate,
          rimWidth: 1.5,
        );
        final stripTop =
            Offset(cx, cy - r * 0.06 - r * 0.68 * Iso3D.zScale + r * 0.36);
        final stripBot =
            Offset(cx, cy - r * 0.06 - r * 0.24 * Iso3D.zScale + r * 0.44);
        Iso3D.drawLineSquare(canvas, stripTop, stripBot, _axiomAbyss, 4.6);
        Iso3D.drawLineSquare(canvas, stripTop, stripBot, _axiomQuantumCyan, 2.4);

        // 4. Two divergent front industrial ramps with yellow/black hazard borders (`12_bas_axiom...`)
        for (final side in const <double>[-1.0, 1.0]) {
          Iso3D.drawHazardRamp3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: math.pi * 0.5 - side * 0.42,
            startX: r * 0.42,
            endX: r * 1.24,
            offsetY: side * r * 0.16,
            halfWidth: r * 0.21,
            zHigh: r * 0.50,
          );
        }

        // 5. Front-center mirrored-chrome reactor sphere nestled between the 2 hazard ramps!
        drawOmniReactorSphere(
          cx,
          cy + r * 0.50,
          r * 0.12,
          r * 0.30,
        );

        // 6. Circular cyan Holo-Pedestal on roof + levitating 4D Tesseract Hypercube!
        final pedScreen = Offset(cx, cy - r * 0.06 - r * 0.73 * Iso3D.zScale);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: pedScreen,
            width: r * 0.88,
            height: r * 0.88 * Iso3D.tiltY,
          ),
          _axiomAbyss,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(
            center: pedScreen,
            width: r * 0.72,
            height: r * 0.72 * Iso3D.tiltY,
          ),
          _axiomQuantumCyan,
          1.8,
        );
        _drawAxiomTesseractCube4D(
          canvas,
          cx: cx,
          cy: cy - r * 0.06,
          zCenter: r * 1.14 + cubeHover,
          outerHalf: r * 0.32,
          spinYaw: _iso45 + visualTime * 0.5,
        );

      case FactionId.chromeCyborg:
        // `bas_cyborg` — Bastião Biomecânico Valhala-Prime (`11_bas_cyborg_bastiao_valhala_prime.png`):
        // Strictly Y-sorted North -> South & driven by `CyborgKinematicDpTable` (`O(1)`):
        // 1) 3 tall cylindrical northern smokestacks belching orange flames & dark smoke;
        // 2) 4 incandescent crimson vertical cylindrical arterial silos (2 on each flank) with chrome caps;
        // 3) Elevated central fortress block with glowing red antennas, Valkyrie crest, furnace maw & louver stairs;
        // 4) Heavy ribbed bastion walls + 2 parallel front dispatch ramps with orange/yellow hazard stripes!
        final phaseQ = CyborgKinematicDpTable.quantizePhase(visualTime);

        // Lower diamond/octagonal ribbed bastion terrace
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          zBottom: 0,
          zTop: r * 0.36,
          halfLenX: r * 1.04,
          halfWidY: r * 1.04,
          topTaper: 0.94,
          baseColor: const Color(0xFF27272A),
          topColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFCBD5E1),
        );

        void drawArterialSilo(double sx, double sy, int siloIdx) {
          final siloPulse = CyborgKinematicDpTable.boneAux(
            CyborgRigId.valhallaBastion,
            phaseQ,
            CyborgKinematicDpTable.bBasArterialSiloNW + siloIdx,
          );
          // Armored base collar
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: sx,
            cy: sy,
            radiusBottom: r * 0.20,
            radiusTop: r * 0.18,
            zBottom: r * 0.34,
            zTop: r * 0.80,
            bodyColor: Iso3D.tint(primary, accent, 0.24 * siloPulse),
            bandColor: const Color(0xFFCBD5E1),
            innerCoreColor: const Color(0xFFFEF08A),
          );
          // Armored brushed-chrome dome cap atop crimson arterial silo
          Iso3D.drawDome3D(
            canvas,
            cx: sx,
            cy: sy,
            zBase: r * 0.80,
            radius: r * 0.19,
            domeColor: const Color(0xFFCBD5E1),
            collarColor: const Color(0xFF27272A),
          );
        }

        // 1. 3 Tall Northern Cylindrical Smokestacks belching orange flames & dark smoke!
        for (final stack in const <(double, double, int)>[
          (0.18, -0.52, 0),
          (-0.46, -0.44, 1),
          (0.46, -0.40, 2),
        ]) {
          final sx = cx + stack.$1 * r;
          final sy = cy + stack.$2 * r;
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: sx,
            cy: sy,
            radiusBottom: r * 0.13,
            radiusTop: r * 0.11,
            zBottom: r * 0.36,
            zTop: r * 1.44,
            bodyColor: const Color(0xFF52525B),
            bandColor: primary,
            innerCoreColor: accent,
          );
          // Orange flame tongue + dark smoke puff
          final plumePhase = CyborgKinematicDpTable.boneAux(
            CyborgRigId.valhallaBastion,
            phaseQ,
            CyborgKinematicDpTable.bBasSmokestack0 + stack.$3,
          );
          final topY = sy - r * 1.44 * Iso3D.zScale;
          Iso3D.fillCircle(
            canvas,
            Offset(sx, topY - 2.4),
            r * 0.10,
            accent,
          );
          Iso3D.fillCircle(
            canvas,
            Offset(sx, topY - 1.5),
            r * 0.055,
            const Color(0xFFFEF08A),
          );
          final puffX = sx + plumePhase * 4.5;
          final puffY = topY - (4.0 + plumePhase * r * 0.48) * Iso3D.zScale;
          final sAlpha = ((1.0 - plumePhase) * 0.44 * 255.0).round().clamp(0, 255);
          Iso3D.fillCircle(
            canvas,
            Offset(puffX, puffY),
            2.4 + plumePhase * 3.2,
            Color.fromARGB(sAlpha, 82, 82, 91),
          );
        }

        // 2. Outer Flank Arterial Silos (West-North & East-North, behind central hall)
        drawArterialSilo(cx - r * 0.80, cy - r * 0.06, 0);
        drawArterialSilo(cx + r * 0.80, cy - r * 0.06, 1);

        // 3. Elevated Central Fortress Hall + Red Antenna Spires + Valkyrie Crest + Furnace & Louver Stairs!
        final hallCy = cy - r * 0.06;
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: hallCy,
          yaw: _iso45,
          zBottom: r * 0.36,
          zTop: r * 0.92,
          halfLenX: r * 0.56,
          halfWidY: r * 0.56,
          topTaper: 0.86,
          baseColor: const Color(0xFF3F3F46),
          topColor: const Color(0xFF52525B),
          rimColor: const Color(0xFFE2E8F0),
        );
        // Upper command penthouse + glowing red spire antennas
        Iso3D.drawBox3D(
          canvas,
          cx: cx - r * 0.04,
          cy: hallCy - r * 0.06,
          yaw: _iso45,
          zBottom: r * 0.92,
          zTop: r * 1.18,
          halfLenX: r * 0.32,
          halfWidY: r * 0.30,
          topTaper: 0.88,
          baseColor: const Color(0xFF27272A),
          topColor: const Color(0xFFCBD5E1),
          rimColor: primary,
        );
        for (final ant in const <(double, double)>[(-0.10, 0.38), (0.04, 0.46)]) {
          final ax = cx + ant.$1 * r;
          final ay0 = hallCy - r * 1.18 * Iso3D.zScale;
          final ay1 = hallCy - r * (1.18 + ant.$2) * Iso3D.zScale;
          Iso3D.drawLineRound(
            canvas,
            Offset(ax, ay0),
            Offset(ax, ay1),
            primary,
            1.6,
          );
          Iso3D.fillCircle(canvas, Offset(ax, ay1), 1.1, const Color(0xFFFEF08A));
        }

        // Left-front glowing orange furnace maw + winged Valkyrie crest
        final mawPt = Offset(
          cx - r * 0.34,
          hallCy + r * 0.16 - r * 0.48 * Iso3D.zScale,
        );
        Iso3D.fillCircle(canvas, mawPt, r * 0.16, primary);
        Iso3D.fillCircle(canvas, mawPt, r * 0.11, accent);
        Iso3D.fillCircle(
          canvas,
          Offset(mawPt.dx, mawPt.dy - r * 0.22),
          r * 0.08,
          accent,
        );

        // Right-front sloped thermal louver stairs
        for (var st = 0; st < 4; st++) {
          final ly = hallCy +
              r * (0.04 + st * 0.07) -
              r * (0.76 - st * 0.10) * Iso3D.zScale;
          Iso3D.drawLineRound(
            canvas,
            Offset(cx + r * 0.18, ly),
            Offset(cx + r * 0.36, ly - 1.5),
            accent,
            1.5,
          );
        }

        // 4. Inner Southern Arterial Silos (completing the 4 glowing crimson silos!)
        drawArterialSilo(cx - r * 0.02, cy + r * 0.26, 2);

        // 5. Two Parallel Front Ramps (Left & Right) with Orange/Yellow Hazard Stripes!
        // Left front ramp descending South-West (`yaw = 3π/4`)
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx - r * 0.42,
          cy: cy + r * 0.22,
          yaw: math.pi * 0.72,
          startX: r * 0.10,
          endX: r * 0.82,
          offsetY: 0,
          halfWidth: r * 0.22,
          zHigh: r * 0.36,
          stripeColor: accent,
        );
        // Right front ramp descending South-East (`yaw = π/4`)
        Iso3D.drawHazardRamp3D(
          canvas,
          cx: cx + r * 0.42,
          cy: cy + r * 0.22,
          yaw: math.pi * 0.28,
          startX: r * 0.10,
          endX: r * 0.82,
          offsetY: 0,
          halfWidth: r * 0.22,
          zHigh: r * 0.36,
          stripeColor: accent,
        );
        // Fourth arterial silo nestled on upper right terrace
        drawArterialSilo(cx + r * 0.48, cy - r * 0.26, 3);

      case FactionId.astralAlien:
        // `bas_alien` — Pináculo Dimensional Zênite-Veyr (`10_bas_alien_pinaculo_dimensional_zenite_veyr.png`):
        // Stepped circular/octagonal terrace, 4 massive curved silver-violet crescent buttress arches
        // (`Y`-sorted back-to-front) converging into an upper collar, swirling cyan-magenta-violet
        // dimensional portal vortex, and slender faceted pinnacle spire encircled by 3 rotating DP rings!
        const arch = AstralRigArchetype.zenithPinnacle;
        final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);

        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 12,
          radiusBottom: r * 1.18,
          radiusTop: r * 1.04,
          zBottom: 0,
          zTop: r * 0.24,
          yaw: _iso45 * 0.5,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrWarpCyan,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 10,
          radiusBottom: r * 0.88,
          radiusTop: r * 0.78,
          zBottom: r * 0.24,
          zTop: r * 0.42,
          yaw: _iso45 * 0.5,
          wallColor: _veyrIndigo,
          roofColor: _veyrObsidian,
          rimColor: _veyrChromeShade,
        );

        void drawCrescentButtressArch(double ang) {
          final ca = math.cos(ang);
          final sa = math.sin(ang);
          final footOut = Offset(
            cx + ca * r * 1.16,
            cy + sa * r * 1.16 * Iso3D.tiltY - r * 0.06 * Iso3D.zScale,
          );
          final midCurve = Offset(
            cx + ca * r * 0.96,
            cy + sa * r * 0.96 * Iso3D.tiltY - r * 0.72 * Iso3D.zScale,
          );
          final collarJoin = Offset(
            cx + ca * r * 0.44,
            cy + sa * r * 0.44 * Iso3D.tiltY - r * 0.84 * Iso3D.zScale,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(footOut.dx, footOut.dy)
            ..quadraticBezierTo(midCurve.dx, midCurve.dy, collarJoin.dx, collarJoin.dy);
          Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrObsidian, 5.8, round: true);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            sa >= 0.0 ? _veyrChrome : _veyrChromeShade,
            3.6,
            round: true,
          );
          Iso3D.fillCircle(canvas, footOut, 2.4, _veyrWarpCyan);
        }

        // 1. North crescent buttress arches (`sin(ang) < 0`)
        for (final ang in const <double>[math.pi * 1.22, math.pi * 1.78]) {
          drawCrescentButtressArch(ang);
        }

        // 2. Swirling cyan-magenta-violet Dimensional Portal Vortex + Twin Portal Columns (`10_bas_alien`)
        final portalScale = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.basPortalVortex,
          AstralSkeletalKinematicsDp.fRx,
        );
        final swirlAng = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          arch,
          phaseQ,
          AstralSkeletalKinematicsDp.basPortalVortex,
          AstralSkeletalKinematicsDp.fRz,
        );
        final portalCenter = Offset(cx, cy - r * 0.62 * Iso3D.zScale);
        Iso3D.fillCircle(
          canvas,
          portalCenter,
          r * 0.34 * portalScale,
          _veyrQuasarViolet,
        );
        Iso3D.fillCircle(
          canvas,
          portalCenter,
          r * 0.24 * portalScale,
          _veyrMagenta,
        );
        for (var arm = 0; arm < 3; arm++) {
          final a0 = swirlAng + arm * (2.0 * math.pi / 3.0);
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(
              center: portalCenter,
              width: r * 0.44,
              height: r * 0.40,
            ),
            a0,
            1.45,
            _veyrWarpCyan,
            1.6,
          );
        }
        Iso3D.fillCircle(canvas, portalCenter, r * 0.11, _veyrWarpCyan);
        Iso3D.fillCircle(canvas, portalCenter, r * 0.075, _veyrQuasarCore);
        Iso3D.fillCircle(canvas, portalCenter, r * 0.048, _veyrNeutronWhite);

        // Twin vertical portal columns + upper circular collar (`10_bas_alien`)
        for (final colX in const <double>[-0.36, 0.36]) {
          final cBot = Offset(cx + colX * r, cy - r * 0.38 * Iso3D.zScale);
          final cTop = Offset(cx + colX * r, cy - r * 0.82 * Iso3D.zScale);
          Iso3D.drawLineButt(canvas, cBot, cTop, _veyrIndigo, 4.0);
          Iso3D.drawLineButt(canvas, cBot, cTop, _veyrChromeShade, 1.5);
        }
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 10,
          radiusBottom: r * 0.56,
          radiusTop: r * 0.44,
          zBottom: r * 0.80,
          zTop: r * 0.96,
          wallColor: _veyrIndigo,
          roofColor: _veyrChrome,
          rimColor: _veyrQuasarViolet,
        );

        // 3. Slender faceted central spire + 3 inclined rotating dimensional rings (`10_bas_alien`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 0.22,
          radiusTop: r * 0.06,
          zBottom: r * 0.96,
          zTop: r * 1.56,
          yaw: 0.35,
          wallColor: _veyrIndigo,
          roofColor: _veyrChrome,
          rimColor: _veyrChrome,
        );
        for (var ringIdx = 0; ringIdx < 3; ringIdx++) {
          final bone = AstralSkeletalKinematicsDp.basRingCollar + ringIdx;
          final rz =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 2) * r;
          final tilt = AstralSkeletalKinematicsDp.jointAtPhaseQ(
            arch,
            phaseQ,
            bone,
            AstralSkeletalKinematicsDp.fRx,
          );
          final w = ringIdx == 0 ? r * 1.06 : r * (0.72 - (ringIdx - 1) * 0.12);
          canvas.save();
          canvas.translate(cx, cy - rz * Iso3D.zScale);
          canvas.rotate(tilt);
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset.zero,
              width: w,
              height: w * Iso3D.tiltY * (ringIdx == 0 ? 0.82 : 0.62),
            ),
            ringIdx == 0
                ? _veyrWarpCyan
                : (ringIdx == 1 ? _veyrQuasarViolet : _veyrChrome),
            ringIdx == 0 ? 2.2 : 1.7,
          );
          canvas.restore();
        }

        // 4. South crescent buttress arches (`sin(ang) >= 0`)
        for (final ang in const <double>[math.pi * 0.22, math.pi * 0.78]) {
          drawCrescentButtressArch(ang);
        }

      case FactionId.gaiaMonster:
        // `bas_gaia` — Catedral-Ninho Bio-Gênese (`bas_gaia_catedral_ninho.png`):
        // Circular earth-stone & stepped ivory terraces, twisted dark roots veined with cyan-emerald
        // TerraVeins, central glowing cyan bio-lagoon + levitating cyan spore-orb & 6 curved cathedral horn-ribs!
        final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
        final dpBase = GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.symbioticHeartOrgan,
          isMoving: true,
          phase: phase,
        );
        final ribBreath =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chRibWave1);

        // 1. Circular earth-stone mossy plateau
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 12,
          radiusBottom: r * 1.20,
          radiusTop: r * 1.12,
          zBottom: 0,
          zTop: r * 0.24,
          yaw: 0.12,
          wallColor: const Color(0xFF4A3728),
          roofColor: const Color(0xFF365338),
          rimColor: _gaiaLime,
        );

        void drawTwistedVeinRoots(bool frontPass) {
          for (var k = 0; k < 8; k++) {
            final a = 0.20 + k * (math.pi * 0.25);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final rimPt = Offset(
              cx + math.cos(a) * r * 0.68,
              cy +
                  math.sin(a) * r * 0.68 * Iso3D.tiltY -
                  r * 0.48 * Iso3D.zScale,
            );
            final midPt = Offset(
              cx + math.cos(a + 0.14) * r * 0.98,
              cy +
                  math.sin(a + 0.14) * r * 0.98 * Iso3D.tiltY -
                  r * 0.24 * Iso3D.zScale,
            );
            final tipPt = Offset(
              cx + math.cos(a - 0.06) * r * 1.24,
              cy + math.sin(a - 0.06) * r * 1.24 * Iso3D.tiltY,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(rimPt.dx, rimPt.dy)
              ..quadraticBezierTo(midPt.dx, midPt.dy, tipPt.dx, tipPt.dy);
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              const Color(0xFF283A36),
              4.0,
              round: true,
            );
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaSynapseCyan,
              1.3,
              round: true,
            );
          }
        }

        drawTwistedVeinRoots(false);

        // 2. Stepped circular ivory-stone nest terraces (`bas_gaia_catedral_ninho.png`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 10,
          radiusBottom: r * 0.92,
          radiusTop: r * 0.84,
          zBottom: r * 0.24,
          zTop: r * 0.40,
          yaw: 0.20,
          wallColor: const Color(0xFF788276),
          roofColor: _gaiaBoneTan,
          rimColor: _gaiaEmerald,
        );
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 10,
          radiusBottom: r * 0.74,
          radiusTop: r * 0.68,
          zBottom: r * 0.40,
          zTop: r * 0.54,
          yaw: 0.20,
          wallColor: _gaiaBoneTan,
          roofColor: _gaiaCarapaceDark,
          rimColor: _gaiaIvory,
        );

        drawTwistedVeinRoots(true);

        // 3. Glowing cyan-turquoise bio-genesis lagoon + levitating cyan spore-orb!
        final poolY = cy - r * 0.54 * Iso3D.zScale;
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 1.12,
            height: r * 0.70,
          ),
          Iso3D.withAlpha(const Color(0xFF0D9488), 0.94),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 0.76,
            height: r * 0.46,
          ),
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.92),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, poolY),
            width: r * 0.34,
            height: r * 0.20,
          ),
          Iso3D.withAlpha(Colors.white, 0.88),
        );

        final orbZ = r * (0.98 + ribBreath * 0.45);
        final orbPt = Offset(cx, cy - orbZ * Iso3D.zScale);

        // 4. 8 inward-curving fossil-ivory cathedral horn-ribs (4 back, 4 front, open apex!)
        void drawCathedralHornRibs(bool frontPass) {
          for (var k = 0; k < 8; k++) {
            final a = 0.39 + k * (math.pi * 0.25);
            final isFront = math.sin(a) >= 0.0;
            if (isFront != frontPass) continue;
            final bx = cx + math.cos(a) * r * 0.68;
            final by = cy +
                math.sin(a) * r * 0.68 * Iso3D.tiltY -
                r * 0.52 * Iso3D.zScale;
            final ctrlX = cx + math.cos(a) * r * (0.86 + ribBreath * 0.22);
            final ctrlY = cy +
                math.sin(a) * r * 0.82 * Iso3D.tiltY -
                r * 1.02 * Iso3D.zScale;
            final tipX = cx + math.cos(a) * r * 0.34;
            final tipY = cy +
                math.sin(a) * r * 0.34 * Iso3D.tiltY -
                r * (1.36 + (k.isEven ? 0.08 : -0.04)) * Iso3D.zScale;
            Iso3D.scratchPath
              ..reset()
              ..moveTo(bx, by)
              ..quadraticBezierTo(ctrlX, ctrlY, tipX, tipY);
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaBoneTan,
              3.6,
              round: true,
            );
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaIvory,
              1.6,
              round: true,
            );
            Iso3D.drawLineRound(
              canvas,
              Offset(bx, by),
              Offset.lerp(Offset(bx, by), Offset(ctrlX, ctrlY), 0.55)!,
              _gaiaSynapseCyan,
              1.0,
            );
          }
        }

        drawCathedralHornRibs(false);
        Iso3D.drawLineRound(
          canvas,
          Offset(cx, poolY),
          orbPt,
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.85),
          1.5,
        );
        Iso3D.fillCircle(
          canvas,
          orbPt,
          r * 0.22,
          Iso3D.withAlpha(_gaiaSynapseCyan, 0.35),
        );
        Iso3D.fillCircle(canvas, orbPt, r * 0.13, _gaiaSynapseCyan);
        Iso3D.fillCircle(canvas, orbPt, r * 0.07, Colors.white);
        drawCathedralHornRibs(true);

      case FactionId.phageVirus:
        // `bas_virus` — Núcleo Incubador Cápside-Suprema (`10_bas_virus_nucleo_incubador_capside_suprema.png`):
        // Multi-lobed hexagonal/octagonal dark-titanium citadel with magenta recessed channels,
        // supported by 6 heavy splayed mechanical legs & armored footpads (`back-to-front`),
        // dense subterranean nest of writhing magenta/turquoise roots beneath the raised hull,
        // 6 vertical glowing cyan cylindrical incubation chambers on the upper lobes, and crowned
        // by a large triangulated translucent cyan-turquoise geodesic dome!
        // 1. Subterranean glowing magenta bio-nest + 12 writhing root tendrils beneath the hull
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.04),
            width: r * 1.48,
            height: r * 1.48 * Iso3D.tiltY,
          ),
          Iso3D.withAlpha(_phageMagenta, 0.34),
        );
        for (var rt = 0; rt < 12; rt++) {
          final ra = 0.12 + rt * (math.pi / 6.0);
          final sway = PhageOmegaSkeletonRig.sampleWhipWave(
                2,
                visualTime + rt * 0.75,
              ) *
              r *
              0.08;
          final rootTop = Offset(
            cx + math.cos(ra) * r * 0.28,
            cy + math.sin(ra) * r * 0.28 * Iso3D.tiltY - r * 0.22 * Iso3D.zScale,
          );
          final rootMid = Offset(
            cx + math.cos(ra + 0.18) * r * 0.72 + sway,
            cy + math.sin(ra + 0.18) * r * 0.72 * Iso3D.tiltY,
          );
          final rootEnd = Offset(
            cx + math.cos(ra) * r * (rt.isEven ? 1.32 : 1.06),
            cy + math.sin(ra) * r * (rt.isEven ? 1.32 : 1.06) * Iso3D.tiltY + r * 0.06,
          );
          Iso3D.scratchPath
            ..reset()
            ..moveTo(rootTop.dx, rootTop.dy)
            ..quadraticBezierTo(rootMid.dx, rootMid.dy, rootEnd.dx, rootEnd.dy);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            _phageRootDark,
            rt.isEven ? 2.8 : 2.1,
            round: true,
          );
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            rt % 3 == 0 ? _phageTurquoise : _phageRootLit,
            1.0,
            round: true,
          );
        }

        // Helper for the 6 heavy splayed mechanical legs + beveled rectangular footpads
        void drawSplayedMechLeg(double ang) {
          final ca = math.cos(ang);
          final sa = math.sin(ang);
          final hipPt = Offset(
            cx + ca * r * 0.72,
            cy + sa * r * 0.72 * Iso3D.tiltY - r * 0.38 * Iso3D.zScale,
          );
          final anklePt = Offset(
            cx + ca * r * 1.12,
            cy + sa * r * 1.12 * Iso3D.tiltY - r * 0.10 * Iso3D.zScale,
          );
          // Heavy armored footpad at ground (`z = 0..0.14r`)
          Iso3D.drawBox3D(
            canvas,
            cx: cx + ca * r * 1.14,
            cy: cy + sa * r * 1.14 * Iso3D.tiltY,
            yaw: ang,
            zBottom: 0,
            zTop: r * 0.14,
            halfLenX: r * 0.22,
            halfWidY: r * 0.16,
            topTaper: 0.84,
            baseColor: _phageGunmetalDark,
            topColor: _phageGunmetalMid,
            rimColor: _phageTurquoise,
          );
          // Hydraulic twin-strut leg beam
          Iso3D.drawLineRound(canvas, hipPt, anklePt, _phageGunmetalDark, 5.2);
          Iso3D.drawLineRound(canvas, hipPt, anklePt, _phageGunmetalLit, 2.4);
          Iso3D.fillCircle(canvas, hipPt, 1.8, _phageMagenta);
        }

        // Helper for the 6 vertical glowing cyan cylindrical incubation chambers
        void drawCyanIncubationChamber(double ang) {
          final px = cx + math.cos(ang) * r * 0.76;
          final py = cy + math.sin(ang) * r * 0.76 * Iso3D.tiltY;
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: px,
            cy: py,
            radiusBottom: r * 0.14,
            radiusTop: r * 0.13,
            zBottom: r * 0.56,
            zTop: r * 0.94,
            waistScale: 1.0,
            bodyColor: _phageTurquoise,
            bandColor: _phageGunmetalLit,
            innerCoreColor: _phageCyanCore,
          );
          Iso3D.drawDome3D(
            canvas,
            cx: px,
            cy: py,
            zBase: r * 0.94,
            radius: r * 0.13,
            domeColor: _phageGunmetalLit,
            collarColor: _phageCyanCore,
          );
        }

        // 2. Rear splayed mechanical legs (`sin(ang) < 0`)
        const legAngles = <double>[
          0.32,
          math.pi * 0.50,
          math.pi - 0.32,
          math.pi + 0.32,
          math.pi * 1.50,
          2.0 * math.pi - 0.32,
        ];
        for (final ang in legAngles) {
          if (math.sin(ang) < 0.0) drawSplayedMechLeg(ang);
        }

        // 3. Elevated Multi-Lobed Dark-Titanium Citadel Superstructure (`z = 0.32r .. 0.62r`)
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 6,
          radiusBottom: r * 1.04,
          radiusTop: r * 0.98,
          zBottom: r * 0.30,
          zTop: r * 0.56,
          yaw: 0.0,
          wallColor: _phageGunmetalDark,
          roofColor: _phageGunmetalMid,
          rimColor: _phageMagenta,
        );
        for (final lobeAng in legAngles) {
          final lx = cx + math.cos(lobeAng) * r * 0.72;
          final ly = cy + math.sin(lobeAng) * r * 0.72 * Iso3D.tiltY;
          Iso3D.drawPrism3D(
            canvas,
            cx: lx,
            cy: ly,
            sides: 6,
            radiusBottom: r * 0.34,
            radiusTop: r * 0.30,
            zBottom: r * 0.32,
            zTop: r * 0.58,
            yaw: lobeAng,
            wallColor: _phageGunmetalDark,
            roofColor: _phageGunmetalMid,
            rimColor: _phageNeonPink,
          );
        }

        // Rear vertical cyan incubation chambers (`sin < 0`)
        for (final ang in legAngles) {
          if (math.sin(ang) < 0.0) drawCyanIncubationChamber(ang);
        }

        // 4. Stepped central collar + Large Triangulated Translucent Cyan-Turquoise Geodesic Dome!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 12,
          radiusBottom: r * 0.68,
          radiusTop: r * 0.58,
          zBottom: r * 0.56,
          zTop: r * 0.78,
          wallColor: _phageGunmetalMid,
          roofColor: _phageGunmetalLit,
          rimColor: _phageTurquoise,
        );
        final domeBaseZ = r * 0.78;
        final domeR = r * 0.54;
        Iso3D.drawDome3D(
          canvas,
          cx: cx,
          cy: cy,
          zBase: domeBaseZ,
          radius: domeR,
          domeColor: _phageTurquoise,
          collarColor: _phageGunmetalLit,
        );
        // Geodesic triangulated metallic wireframe lattice over the cyan dome (`10_bas_virus.png` signature!)
        final dBaseY = cy - domeBaseZ * Iso3D.zScale;
        final dApex = Offset(cx, dBaseY - domeR * 1.18);
        final spinYaw = visualTime * 0.25;
        final midRing = <Offset>[];
        final botRing = <Offset>[];
        for (var g = 0; g < 6; g++) {
          final ga = spinYaw + g * (math.pi / 3.0);
          midRing.add(
            Offset(
              cx + math.cos(ga) * domeR * 0.68,
              dBaseY - domeR * 0.62 + math.sin(ga) * domeR * 0.24,
            ),
          );
          botRing.add(
            Offset(
              cx + math.cos(ga + math.pi / 6.0) * domeR * 0.96,
              dBaseY - domeR * 0.12 + math.sin(ga + math.pi / 6.0) * domeR * 0.34,
            ),
          );
        }
        Iso3D.scratchPath.reset();
        for (var g = 0; g < 6; g++) {
          final next = (g + 1) % 6;
          final m0 = midRing[g];
          final m1 = midRing[next];
          final b0 = botRing[g];
          Iso3D.scratchPath
            ..moveTo(dApex.dx, dApex.dy)
            ..lineTo(m0.dx, m0.dy)
            ..lineTo(m1.dx, m1.dy)
            ..moveTo(m0.dx, m0.dy)
            ..lineTo(b0.dx, b0.dy)
            ..lineTo(m1.dx, m1.dy);
        }
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          const Color(0xCCCBD5E1),
          1.1,
          round: true,
        );

        // 5. Front vertical cyan incubation chambers & front splayed mechanical legs (`sin >= 0`)
        for (final ang in legAngles) {
          if (math.sin(ang) >= 0.0) drawCyanIncubationChamber(ang);
        }
        for (final ang in legAngles) {
          if (math.sin(ang) >= 0.0) drawSplayedMechLeg(ang);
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
        // `rea_solar` — Usina Helioprisma de Torres Gêmeas (`11_rea_solar_usina_helioprisma_torres_gemeas.png`):
        // Beveled industrial platform with TWO tall hyperbolic twin towers in pearl-platinum,
        // golden & cyan illuminated base collars, vertical glowing cyan conduit strips, incandescent
        // cyan top apertures with photonic vapor, and illuminated golden suspended skybridges (`Y`-sorted)!
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy + r * 0.14,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.96,
          zBottom: 0,
          zTop: r * 0.24,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF94A3B8),
          roofColor: const Color(0xFFE2E8F0),
          rimColor: accent,
        );
        final tNorthWestX = cx - r * 0.44;
        final tNorthWestY = cy - r * 0.18;
        final tSouthEastX = cx + r * 0.36;
        final tSouthEastY = cy + r * 0.12;

        void drawHyperbolicPhotonicTower(double tx, double ty, int idx) {
          // Golden & cyan illuminated circular base collar (`11`)
          Iso3D.drawPrism3D(
            canvas,
            cx: tx,
            cy: ty,
            sides: 12,
            radiusBottom: r * 0.46,
            radiusTop: r * 0.42,
            zBottom: r * 0.14,
            zTop: r * 0.32,
            wallColor: accent,
            roofColor: const Color(0xFFFEF08A),
            rimColor: primary,
          );
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: tx,
            cy: ty,
            radiusBottom: r * 0.38,
            radiusTop: r * 0.28,
            zBottom: r * 0.30,
            zTop: r * 1.42,
            waistScale: 0.68,
            bodyColor: const Color(0xFFF8FAFC),
            bandColor: accent,
            innerCoreColor: primary,
          );
          // Vertical glowing cyan conduit ladder strip along front-right flank (`11`)
          final cBot = Offset(
            tx + r * 0.24,
            ty + r * 0.14 * Iso3D.tiltY - r * 0.32 * Iso3D.zScale,
          );
          final cTop = Offset(
            tx + r * 0.18,
            ty + r * 0.10 * Iso3D.tiltY - r * 1.38 * Iso3D.zScale,
          );
          Iso3D.drawLineRound(canvas, cBot, cTop, primary, 1.8);
          Iso3D.drawLineRound(canvas, cBot, cTop, Colors.white, 0.7);

          final vPhase = ((visualTime / (2.0 * math.pi)) + idx * 0.5) % 1.0;
          final vy = ty - (r * 1.46 + vPhase * r * 0.42) * Iso3D.zScale;
          final vAlpha =
              ((1.0 - vPhase) * 0.48 * 255.0).round().clamp(0, 255);
          Iso3D.fillCircle(
            canvas,
            Offset(tx + math.sin(visualTime + idx) * 1.4, vy),
            r * (0.16 + vPhase * 0.12),
            Color.fromARGB(vAlpha, 103, 232, 249),
          );
        }

        // 1. Rear-left (north-west) hyperbolic cooling tower (`tNorthWestY < tSouthEastY`)
        drawHyperbolicPhotonicTower(tNorthWestX, tNorthWestY, 0);

        // 2. Twin illuminated golden suspended skybridges (upper & mid height) uniting the twin towers (`11`)
        for (final zFrac in const <double>[0.66, 1.12]) {
          final bZ = r * zFrac * Iso3D.zScale;
          final br0 = Offset(tNorthWestX + r * 0.18, tNorthWestY - bZ);
          final br1 = Offset(tSouthEastX - r * 0.18, tSouthEastY - bZ);
          Iso3D.drawLineRound(
            canvas,
            Offset(br0.dx, br0.dy + 1.8),
            Offset(br1.dx, br1.dy + 1.8),
            const Color(0xFF475569),
            4.6,
          );
          Iso3D.drawLineRound(canvas, br0, br1, accent, 3.8);
          Iso3D.drawLineRound(
            canvas,
            br0,
            br1,
            const Color(0xFFFEF08A),
            1.5,
          );
        }

        // 3. Lower golden access walkway leading to front-left stairs (`11`)
        final walkTop = Offset(
          cx + r * 0.04,
          cy + r * 0.02 - r * 0.34 * Iso3D.zScale,
        );
        final walkBot = Offset(
          cx - r * 0.68,
          cy + r * 0.54 - r * 0.10 * Iso3D.zScale,
        );
        Iso3D.drawLineRound(
          canvas,
          Offset(walkTop.dx, walkTop.dy + 2.0),
          Offset(walkBot.dx, walkBot.dy + 2.0),
          const Color(0xFF475569),
          5.0,
        );
        Iso3D.drawLineRound(canvas, walkTop, walkBot, accent, 4.0);

        // 4. Front-right (south-east) hyperbolic cooling tower + glowing cyan access ramp (`11`)
        drawHyperbolicPhotonicTower(tSouthEastX, tSouthEastY, 1);
        final stairTop = Offset(
          tSouthEastX + r * 0.20,
          tSouthEastY + r * 0.22 * Iso3D.tiltY - r * 0.28 * Iso3D.zScale,
        );
        final stairBot = Offset(
          tSouthEastX + r * 0.44,
          tSouthEastY + r * 0.52 * Iso3D.tiltY,
        );
        Iso3D.drawLineRound(canvas, stairTop, stairBot, primary, 3.4);
        Iso3D.drawLineRound(canvas, stairTop, stairBot, Colors.white, 1.3);

      case FactionId.axiomMachine:
        // `rea_axiom` — Reator Quântico de Esferas Duplas (`13_rea_axiom_reator_esferas_duplas.png`):
        // Isometric rectangular dark-titanium landing runway extending forward-left with crisp white `X`
        // marking & center dashed line + lateral chrome curb rails with vertical antennas + 2 large
        // mirrored-chrome quantum spheres on the rear/right with glowing cyan equatorial belts,
        // crackling blue-cyan electric arcs (`dpVoltaicArcJitter`) & top parabolic radar dishes!
        final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
        final arcJit = AxiomSkeletalRig.dpVoltaicArcJitter[pIdx];
        const padYaw = 2.48; // Points toward South-West like `13_rea_axiom_reator_esferas_duplas.png`!
        final pc = math.cos(padYaw);
        final ps = math.sin(padYaw);

        // 1. Sloped rectangular dark-titanium aerospace runway deck + crisp white `X` & dashed centerline
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: padYaw,
          bx: r * 0.16,
          by: 0,
          zBottom: 0,
          zTop: r * 0.14,
          halfLenX: r * 1.06,
          halfWidY: r * 0.44,
          baseColor: _axiomAbyss,
          topColor: _axiomTitanium,
          rimColor: _axiomSlate,
        );
        // White runway side lines, center dashes & crisp `X` landing mark!
        for (final side in const <double>[-0.36, 0.36]) {
          final l0 = Iso3D.project(cx, cy, -r * 0.72, side * r, r * 0.15, pc, ps);
          final l1 = Iso3D.project(cx, cy, r * 1.08, side * r, r * 0.15, pc, ps);
          Iso3D.drawLineButt(canvas, l0, l1, const Color(0xAACBD5E1), 1.1);
        }
        for (var d = 0; d < 3; d++) {
          final x0 = -r * 0.48 + d * r * 0.34;
          final dA = Iso3D.project(cx, cy, x0, 0, r * 0.15, pc, ps);
          final dB = Iso3D.project(cx, cy, x0 + r * 0.18, 0, r * 0.15, pc, ps);
          Iso3D.drawLineButt(canvas, dA, dB, const Color(0xCCCBD5E1), 1.3);
        }
        final xC0 = Iso3D.project(cx, cy, r * 0.48, -r * 0.24, r * 0.15, pc, ps);
        final xC1 = Iso3D.project(cx, cy, r * 0.94, r * 0.24, r * 0.15, pc, ps);
        final xC2 = Iso3D.project(cx, cy, r * 0.48, r * 0.24, r * 0.15, pc, ps);
        final xC3 = Iso3D.project(cx, cy, r * 0.94, -r * 0.24, r * 0.15, pc, ps);
        Iso3D.drawLineRound(canvas, xC0, xC1, _axiomMirror, 2.3);
        Iso3D.drawLineRound(canvas, xC2, xC3, _axiomMirror, 2.3);

        // Lateral chrome curb modules + vertical telemetry antennas along runway flanks
        for (final side in const <double>[-0.56, 0.56]) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx,
            cy: cy,
            yaw: padYaw,
            bx: r * 0.38,
            by: side * r,
            zBottom: 0,
            zTop: r * 0.28,
            halfLenX: r * 0.46,
            halfWidY: r * 0.13,
            topTaper: 0.86,
            baseColor: _axiomSlate,
            topColor: _axiomChrome,
            rimColor: _axiomQuantumCyan,
          );
          final antBase =
              Iso3D.project(cx, cy, r * 0.56, side * r, r * 0.28, pc, ps);
          final antTip = Offset(
            antBase.dx,
            antBase.dy - r * (side > 0 ? 0.52 : 0.34) * Iso3D.zScale,
          );
          Iso3D.drawLineRound(canvas, antBase, antTip, _axiomAbyss, 2.3);
          Iso3D.drawLineRound(canvas, antBase, antTip, _axiomMirror, 1.1);
        }

        // 2. Twin Mirrored Quantum Spheres (North-West rear sphere -> electric arcs -> South-East sphere)
        final sphLX = cx - r * 0.28;
        final sphLY = cy - r * 0.30;
        final sphRX = cx + r * 0.52;
        final sphRY = cy + r * 0.04;

        void drawQuantumSphere(double sx, double sy, double rad, bool withDualDish) {
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: sx,
            cy: sy,
            radiusBottom: rad * 0.78,
            radiusTop: rad * 0.72,
            zBottom: 0,
            zTop: r * 0.26,
            bodyColor: _axiomTitanium,
            bandColor: _axiomQuantumCyan,
          );
          Iso3D.drawDome3D(
            canvas,
            cx: sx,
            cy: sy,
            zBase: r * 0.28,
            radius: rad,
            fullSphere: true,
            domeColor: _axiomMirror,
            collarColor: _axiomSlate,
          );
          // Luminous cyan equatorial belt (`13_rea_axiom_reator_esferas_duplas.png`)
          final eqY = sy - (r * 0.28 + rad * 0.52) * Iso3D.zScale;
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(
              center: Offset(sx, eqY),
              width: rad * 2.02,
              height: rad * 2.02 * Iso3D.tiltY * 0.72,
            ),
            0.05,
            math.pi - 0.10,
            _axiomAbyss,
            3.6,
          );
          Iso3D.strokeArc(
            canvas,
            Rect.fromCenter(
              center: Offset(sx, eqY),
              width: rad * 2.02,
              height: rad * 2.02 * Iso3D.tiltY * 0.72,
            ),
            0.08,
            math.pi - 0.16,
            _axiomQuantumCyan,
            2.0,
          );
          // Top circular collar + parabolic telemetry dish!
          final topY = sy - (r * 0.28 + rad * 1.18) * Iso3D.zScale;
          Iso3D.strokeOval(
            canvas,
            Rect.fromCenter(
              center: Offset(sx, topY),
              width: rad * 0.90,
              height: rad * 0.90 * Iso3D.tiltY,
            ),
            _axiomSlate,
            1.6,
          );
          final mastBase = Offset(sx + (withDualDish ? rad * 0.14 : rad * 0.18), topY);
          final dishCenter = Offset(mastBase.dx, mastBase.dy - rad * 0.52);
          Iso3D.drawLineRound(canvas, mastBase, dishCenter, _axiomSlate, 2.0);
          Iso3D.fillCircle(canvas, dishCenter, rad * 0.28, _axiomSlate);
          Iso3D.strokeCircle(canvas, dishCenter, rad * 0.28, _axiomMirror, 1.3);
          if (withDualDish) {
            final subBase = Offset(sx - rad * 0.24, topY + 1.0);
            final subDish = Offset(subBase.dx - 1.5, subBase.dy - rad * 0.36);
            Iso3D.drawLineRound(canvas, subBase, subDish, _axiomSlate, 1.7);
            Iso3D.fillCircle(canvas, subDish, rad * 0.18, _axiomMirror);
          }
        }

        drawQuantumSphere(sphLX, sphLY, r * 0.44, true);

        // Crackling blue-cyan electric plasma arcs leaping between the two spheres!
        final arcUpperL = Offset(sphLX + r * 0.16, sphLY - r * 0.80 * Iso3D.zScale);
        final arcUpperR = Offset(sphRX - r * 0.14, sphRY - r * 0.74 * Iso3D.zScale);
        final arcUpperMid = Offset(
          (arcUpperL.dx + arcUpperR.dx) * 0.5 + arcJit * 2.4,
          (arcUpperL.dy + arcUpperR.dy) * 0.5 - r * 0.18 - arcJit * 1.8,
        );
        Iso3D.drawLineRound(canvas, arcUpperL, arcUpperMid, _axiomQuantumCyan, 3.0);
        Iso3D.drawLineRound(canvas, arcUpperMid, arcUpperR, _axiomQuantumCyan, 3.0);
        Iso3D.drawLineRound(canvas, arcUpperL, arcUpperMid, Colors.white, 1.2);
        Iso3D.drawLineRound(canvas, arcUpperMid, arcUpperR, Colors.white, 1.2);

        final arcLowL = Offset(sphLX + r * 0.22, sphLY - r * 0.48 * Iso3D.zScale);
        final arcLowR = Offset(sphRX - r * 0.28, sphRY - r * 0.44 * Iso3D.zScale);
        final arcLowMid = Offset(
          (arcLowL.dx + arcLowR.dx) * 0.5 - arcJit * 2.0,
          (arcLowL.dy + arcLowR.dy) * 0.5 + r * 0.06,
        );
        Iso3D.drawLineRound(canvas, arcLowL, arcLowMid, _axiomGlow, 2.6);
        Iso3D.drawLineRound(canvas, arcLowMid, arcLowR, _axiomGlow, 2.6);
        Iso3D.drawLineRound(canvas, arcLowL, arcLowMid, Colors.white, 1.1);
        Iso3D.drawLineRound(canvas, arcLowMid, arcLowR, Colors.white, 1.1);

        drawQuantumSphere(sphRX, sphRY, r * 0.42, false);

      case FactionId.chromeCyborg:
        // `rea_cyborg` — Heliporto Termo-Nuclear Valquíria-H (`12_rea_cyborg_heliporto_valquiria_h.png`):
        // Driven by `CyborgKinematicDpTable` (`O(1)`): ribbed octagonal armored platform with
        // octagonal orange stripe + dashed circle + large white/chrome `H`, rotating tilted circular
        // parabolic radar dish at North-East, and 2 vertical pressurized cylindrical tanks with orange rings at South-East!
        final phaseQ = CyborgKinematicDpTable.quantizePhase(visualTime);
        final dishRot = CyborgKinematicDpTable.boneAux(
          CyborgRigId.valkyrieHelipad,
          phaseQ,
          CyborgKinematicDpTable.bReaParabolicDish,
        );

        // Main ribbed octagonal armored landing platform
        final deckCy = cy + r * 0.04;
        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: deckCy,
          sides: 8,
          radiusBottom: r * 1.08,
          radiusTop: r * 0.98,
          zBottom: 0,
          zTop: r * 0.44,
          yaw: _iso45 * 0.5,
          wallColor: const Color(0xFF27272A),
          roofColor: const Color(0xFF3F3F46),
          rimColor: const Color(0xFFCBD5E1),
        );

        final deckY = deckCy - r * 0.44 * Iso3D.zScale;
        // Octagonal/diamond orange perimeter marking on flight deck
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx, deckY - r * 0.72 * Iso3D.tiltY)
          ..lineTo(cx + r * 0.76, deckY)
          ..lineTo(cx, deckY + r * 0.72 * Iso3D.tiltY)
          ..lineTo(cx - r * 0.76, deckY)
          ..close();
        Iso3D.strokePath(
          canvas,
          Iso3D.scratchPath,
          Iso3D.withAlpha(accent, 0.85),
          1.3,
        );

        // Segmented/dashed orange helipad circle
        final circleRect = Rect.fromCenter(
          center: Offset(cx, deckY),
          width: r * 1.06,
          height: r * 1.06 * Iso3D.tiltY,
        );
        for (var seg = 0; seg < 4; seg++) {
          Iso3D.strokeArc(
            canvas,
            circleRect,
            seg * (math.pi * 0.5) + 0.14,
            math.pi * 0.5 - 0.28,
            accent,
            2.1,
          );
        }

        // 8 perimeter red/amber ATC deck strobes
        for (var k = 0; k < 8; k++) {
          final sa = _iso45 * 0.5 + k * (math.pi * 0.25);
          final sx = cx + math.cos(sa) * r * 0.84;
          final sy = deckY + math.sin(sa) * r * 0.84 * Iso3D.tiltY;
          Iso3D.fillCircle(canvas, Offset(sx, sy), 1.6, primary);
        }

        // Large crisp white/chrome `H` marking on flight deck
        Iso3D.squareStrokePaint
          ..color = const Color(0xFFE2E8F0)
          ..strokeWidth = 2.8;
        canvas.drawLine(
          Offset(cx - r * 0.24, deckY - r * 0.17),
          Offset(cx - r * 0.24, deckY + r * 0.17),
          Iso3D.squareStrokePaint,
        );
        canvas.drawLine(
          Offset(cx + r * 0.24, deckY - r * 0.17),
          Offset(cx + r * 0.24, deckY + r * 0.17),
          Iso3D.squareStrokePaint,
        );
        canvas.drawLine(
          Offset(cx - r * 0.24, deckY),
          Offset(cx + r * 0.24, deckY),
          Iso3D.squareStrokePaint,
        );

        // Rotating Tilted Circular Parabolic Dish at North-East corner!
        final dishBaseX = cx + r * 0.42;
        final dishBaseY = deckCy - r * 0.34;
        Iso3D.drawBox3D(
          canvas,
          cx: dishBaseX,
          cy: dishBaseY,
          yaw: _iso45,
          zBottom: r * 0.44,
          zTop: r * 0.58,
          halfLenX: r * 0.18,
          halfWidY: r * 0.18,
          baseColor: const Color(0xFF27272A),
          topColor: const Color(0xFFCBD5E1),
          rimColor: const Color(0xFFE2E8F0),
        );
        final dishCenter = Offset(dishBaseX, dishBaseY - r * 0.84 * Iso3D.zScale);
        final dishTilt = 0.35 + 0.22 * math.sin(dishRot);
        canvas.save();
        canvas.translate(dishCenter.dx, dishCenter.dy);
        canvas.rotate(dishTilt);
        final dishRect = Rect.fromCenter(
          center: Offset.zero,
          width: r * 0.56,
          height: r * 0.44,
        );
        Iso3D.fillOval(canvas, dishRect, const Color(0xFF94A3B8));
        Iso3D.strokeOval(canvas, dishRect, const Color(0xFFE2E8F0), 1.5);
        Iso3D.drawLineRound(
          canvas,
          Offset.zero,
          Offset(math.cos(dishRot) * r * 0.14, -r * 0.10),
          const Color(0xFF27272A),
          1.4,
        );
        Iso3D.fillCircle(canvas, Offset.zero, 1.5, const Color(0xFFE2E8F0));
        canvas.restore();

        // 2 Vertical Pressurized Cylindrical Tanks with Orange Rings on South-East flank!
        for (final tank in const <(double, double)>[(0.74, 0.14), (0.52, 0.30)]) {
          final tx = cx + tank.$1 * r;
          final ty = deckCy + tank.$2 * r;
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: tx,
            cy: ty,
            radiusBottom: r * 0.15,
            radiusTop: r * 0.14,
            zBottom: r * 0.04,
            zTop: r * 0.46,
            bodyColor: const Color(0xFF71717A),
            bandColor: accent,
            innerCoreColor: const Color(0xFFCBD5E1),
          );
        }

      case FactionId.astralAlien:
        // `rea_alien` — Matriz Anelar de Plasma-Veyr (`11_rea_alien_matriz_anelar_de_plasma_veyr.png`):
        // Beveled decagonal dark-chrome foundation with front cyan holo-consoles, circular crown
        // of 6 vertical translucent plasma cylinders (`Y`-sorted back-to-front!) filled with
        // magenta-violet + cyan plasma and brushed-chrome radiator caps, bound by an elevated ring girder!
        const arch = AstralRigArchetype.plasmaRingMatrix;
        final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);

        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy + r * 0.06,
          sides: 10,
          radiusBottom: r * 1.12,
          radiusTop: r * 0.96,
          zBottom: 0,
          zTop: r * 0.32,
          wallColor: _veyrObsidian,
          roofColor: _veyrIndigo,
          rimColor: _veyrChromeShade,
        );

        final ringGirderY = cy + r * 0.04 - r * 0.62 * Iso3D.zScale;
        final ringGirderRect = Rect.fromCenter(
          center: Offset(cx, ringGirderY),
          width: r * 1.84,
          height: r * 1.84 * Iso3D.tiltY,
        );

        // Rear half of the elevated outer structural ring girder (`pi .. 2*pi`)
        Iso3D.strokeArc(
          canvas,
          ringGirderRect,
          math.pi,
          math.pi,
          _veyrChromeShade,
          3.4,
        );

        void drawPlasmaCylinder(int cIdx) {
          final bone = AstralSkeletalKinematicsDp.reaCylinder0 + cIdx;
          final clx =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 0) * r;
          final cly =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 1) * r;
          final topZ =
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, bone, 2);
          final pulse = AstralSkeletalKinematicsDp.jointAtPhaseQ(
            arch,
            phaseQ,
            bone,
            AstralSkeletalKinematicsDp.fRx,
          );
          final colX = cx + clx;
          final colY = cy + r * 0.04 + cly * Iso3D.tiltY;
          // Lower magenta-violet plasma chamber
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: colX,
            cy: colY,
            radiusBottom: r * 0.20,
            radiusTop: r * 0.20,
            zBottom: r * 0.24,
            zTop: r * 0.64,
            waistScale: 1.0,
            bodyColor: _veyrMagenta,
            bandColor: _veyrWarpCyan,
          );
          // Upper cyan plasma meniscus + brushed-chrome radiator cap (`11_rea_alien`)
          Iso3D.drawCoolingTowerOrCylinder3D(
            canvas,
            cx: colX,
            cy: colY,
            radiusBottom: r * 0.20,
            radiusTop: r * 0.20,
            zBottom: r * 0.62,
            zTop: r * (topZ + 0.04 * pulse),
            waistScale: 1.0,
            bodyColor: _veyrWarpCyan,
            bandColor: _veyrChrome,
            innerCoreColor: _veyrObsidian,
          );
        }

        // 6 cylinders already ordered North -> Center -> South (`0,1` rear, `2,3` mid, `4,5` front)
        for (var cIdx = 0; cIdx < 6; cIdx++) {
          drawPlasmaCylinder(cIdx);
        }

        // Front half of the elevated outer structural ring girder (`0 .. pi`) + cyan indicator slot
        Iso3D.strokeArc(
          canvas,
          ringGirderRect,
          0.0,
          math.pi,
          _veyrChrome,
          3.8,
        );
        Iso3D.strokeArc(
          canvas,
          ringGirderRect,
          math.pi * 0.40,
          math.pi * 0.20,
          _veyrWarpCyan,
          1.6,
        );

        // Twin front-flank glowing cyan holo-consoles (`11_rea_alien`)
        for (final side in const <double>[-0.58, 0.58]) {
          final pCenter = Offset(
            cx + side * r,
            cy + r * 0.50 - r * 0.14 * Iso3D.zScale,
          );
          Iso3D.fillOval(
            canvas,
            Rect.fromCenter(center: pCenter, width: r * 0.24, height: r * 0.20),
            _veyrWarpCyan,
          );
        }

      case FactionId.gaiaMonster:
        // `rea_gaia` — Abóbada Incubadora Trovão-Vivo (`rea_gaia_abobada_incubadora.png`):
        // Stepped fossil-ivory ribbed foundation + warm wooden-chitinous eastern terrace,
        // twin translucent emerald tunnel vaults Y-sorted north->south with thick external ivory ribs
        // & 3 jumping cyan-emerald bioelectric lightning arcs between vault crests!
        final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
        final dpBase = GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.symbioticHeartOrgan,
          isMoving: true,
          phase: phase,
        );
        final vaultPulse =
            GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chRibWave0);

        Iso3D.drawPrism3D(
          canvas,
          cx: cx,
          cy: cy,
          sides: 8,
          radiusBottom: r * 1.10,
          radiusTop: r * 0.98,
          zBottom: 0,
          zTop: r * 0.26,
          yaw: _iso45 * 0.5,
          wallColor: _gaiaBoneTan,
          roofColor: const Color(0xFF785538),
          rimColor: _gaiaIvory,
        );

        void drawRibbedTunnelVault(
          double vx,
          double vy, {
          required bool frontPortal,
        }) {
          final vCx = cx + vx;
          final vCy = cy + vy;
          Iso3D.drawBox3D(
            canvas,
            cx: vCx,
            cy: vCy,
            yaw: _iso45 * 0.25,
            zBottom: r * 0.22,
            zTop: r * (0.76 + vaultPulse * 0.16),
            halfLenX: r * 0.36,
            halfWidY: r * 0.58,
            topTaper: 0.68,
            baseColor: _gaiaCarapaceMid,
            topColor: _gaiaEmerald,
            rimColor: _gaiaLime,
          );
          // 4 thick external curved fossil-ivory rib arches (`rea_gaia_abobada_incubadora.png`)
          for (final ry in const <double>[-0.42, -0.14, 0.14, 0.42]) {
            final ribL = Offset(
              vCx - r * 0.38,
              vCy + ry * r * Iso3D.tiltY - r * 0.22 * Iso3D.zScale,
            );
            final ribCtrl = Offset(
              vCx,
              vCy +
                  ry * r * Iso3D.tiltY -
                  r * (1.04 + vaultPulse * 0.22) * Iso3D.zScale,
            );
            final ribR = Offset(
              vCx + r * 0.38,
              vCy + ry * r * Iso3D.tiltY - r * 0.22 * Iso3D.zScale,
            );
            Iso3D.scratchPath
              ..reset()
              ..moveTo(ribL.dx, ribL.dy)
              ..quadraticBezierTo(ribCtrl.dx, ribCtrl.dy, ribR.dx, ribR.dy);
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaBoneTan,
              3.4,
              round: true,
            );
            Iso3D.strokePath(
              canvas,
              Iso3D.scratchPath,
              _gaiaIvory,
              1.5,
              round: true,
            );
          }
          if (frontPortal) {
            final portalPt = Offset(
              vCx - r * 0.16,
              vCy + r * 0.46 * Iso3D.tiltY - r * 0.14 * Iso3D.zScale,
            );
            Iso3D.fillOval(
              canvas,
              Rect.fromCenter(
                center: portalPt,
                width: r * 0.22,
                height: r * 0.30,
              ),
              _gaiaEmerald,
            );
            Iso3D.strokeOval(
              canvas,
              Rect.fromCenter(
                center: portalPt,
                width: r * 0.24,
                height: r * 0.32,
              ),
              _gaiaIvory,
              1.5,
            );
          }
        }

        // Strict Y-depth sort: north vault (`vy < 0`) -> 3 jumping bioelectric arcs -> south vault (`vy > 0`)!
        drawRibbedTunnelVault(r * 0.14, -r * 0.22, frontPortal: false);
        for (var aIdx = 0; aIdx < 3; aIdx++) {
          final shift = (aIdx - 1) * r * 0.20;
          final northCrest = Offset(
            cx + r * 0.14 + shift * 0.5,
            (cy - r * 0.22 + shift * Iso3D.tiltY) - r * 0.88 * Iso3D.zScale,
          );
          final southCrest = Offset(
            cx - r * 0.22 + shift * 0.5,
            (cy + r * 0.18 + shift * Iso3D.tiltY) - r * 0.88 * Iso3D.zScale,
          );
          final arcMid = Offset(
            (northCrest.dx + southCrest.dx) * 0.5,
            (northCrest.dy + southCrest.dy) * 0.5 -
                3.5 -
                math.sin(visualTime * 2.0 + aIdx * 1.4) * 2.2,
          );
          Iso3D.drawLineRound(
            canvas,
            northCrest,
            arcMid,
            _gaiaSynapseCyan,
            1.8,
          );
          Iso3D.drawLineRound(canvas, arcMid, southCrest, _gaiaLime, 1.6);
        }
        drawRibbedTunnelVault(-r * 0.22, r * 0.18, frontPortal: true);

      case FactionId.phageVirus:
        // `rea_virus` — Silo Pandêmico Nanoviral-Ω (`11_rea_virus_silo_pandemico_nanoviral_omega.png`):
        // Isometric square/rectangular dark-steel industrial-pandemic complex in strict North->South order:
        // 2 tall rear lattice gantry towers with magenta beacon crowns & crane arms, recessed central
        // rectangular courtyard boiling with neon-magenta plasma, front-left twin yellow-black blast gates,
        // front-right emerald-lit dispatch bay/tunnel, and 4 corner vents expelling green-cyan plumes!
        final c45 = math.cos(_iso45);
        final s45 = math.sin(_iso45);

        void drawEmeraldVentPlume(double lx, double ly, double zBase, int idx) {
          final pt = Iso3D.project(cx, cy, lx * r, ly * r, zBase * r, c45, s45);
          final rise = PhageOmegaSkeletonRig.sampleLut(
            PhageOmegaSkeletonRig.vatBubbleRise,
            visualTime * 2.0 + idx * 1.5,
          );
          for (var p = 0; p < 3; p++) {
            final u = (rise + p * 0.33) % 1.0;
            final py = pt.dy - (r * 0.10 + u * r * 0.46) * Iso3D.zScale;
            final px = pt.dx + math.sin(visualTime * 2.0 + p + idx) * 1.4;
            Iso3D.fillCircle(
              canvas,
              Offset(px, py),
              r * (0.09 + u * 0.08),
              Iso3D.withAlpha(_phageTurquoise, (1.0 - u) * 0.42),
            );
          }
          Iso3D.fillCircle(canvas, pt, 1.6, _phageCyanCore);
        }

        void drawLatticeGantryTower(
          double lx,
          double ly,
          double zTopFactor,
          double armDx,
          double armDy,
        ) {
          final basePt = Iso3D.project(cx, cy, lx * r, ly * r, r * 0.42, c45, s45);
          Iso3D.drawBox3D(
            canvas,
            cx: basePt.dx,
            cy: basePt.dy,
            yaw: _iso45,
            zBottom: 0,
            zTop: r * zTopFactor,
            halfLenX: r * 0.14,
            halfWidY: r * 0.14,
            topTaper: 0.76,
            baseColor: _phageGunmetalDark,
            topColor: _phageGunmetalMid,
            rimColor: _phageMagenta,
          );
          // Steel X-lattice cross-bracing along the tower
          for (var t = 0; t < 3; t++) {
            final y0 = basePt.dy - r * (0.14 + t * 0.30) * Iso3D.zScale;
            final y1 = y0 - r * 0.26 * Iso3D.zScale;
            Iso3D.drawLineButt(
              canvas,
              Offset(basePt.dx - r * 0.10, y0),
              Offset(basePt.dx + r * 0.10, y1),
              _phageGunmetalLit,
              0.9,
            );
            Iso3D.drawLineButt(
              canvas,
              Offset(basePt.dx + r * 0.10, y0),
              Offset(basePt.dx - r * 0.10, y1),
              _phageGunmetalLit,
              0.9,
            );
          }
          // Glowing neon-magenta crown + twin antenna beacons + articulated crane arm!
          final topPt = Offset(basePt.dx, basePt.dy - r * zTopFactor * Iso3D.zScale);
          for (final aSide in const <double>[-0.10, 0.10]) {
            final antTip = Offset(topPt.dx + aSide * r, topPt.dy - r * 0.14);
            Iso3D.drawLineRound(
              canvas,
              Offset(topPt.dx + aSide * r, topPt.dy),
              antTip,
              _phageGunmetalLit,
              1.0,
            );
            Iso3D.fillCircle(canvas, antTip, 1.3, _phageNeonPink);
          }
          final armJoint = Offset(topPt.dx, topPt.dy + r * 0.16);
          final armEnd = Offset(armJoint.dx + armDx * r, armJoint.dy + armDy * r);
          final hookPt = Offset(armEnd.dx, armEnd.dy + r * 0.24);
          Iso3D.drawLineRound(canvas, armJoint, armEnd, _phageGunmetalLit, 2.2);
          Iso3D.drawLineRound(canvas, armEnd, hookPt, _phageMagenta, 1.3);
          Iso3D.fillCircle(canvas, hookPt, 1.8, _phageNeonPink);
        }

        // 1. Tarmac blast aprons on front-left & front-right (`z = 0`)
        final apronFL = Iso3D.project(cx, cy, r * 0.22, r * 0.92, 0, c45, s45);
        final apronFR = Iso3D.project(cx, cy, r * 0.92, r * 0.18, 0, c45, s45);
        for (final ap in <Offset>[apronFL, apronFR]) {
          Iso3D.drawBox3D(
            canvas,
            cx: ap.dx,
            cy: ap.dy,
            yaw: _iso45,
            zBottom: 0,
            zTop: r * 0.05,
            halfLenX: r * 0.34,
            halfWidY: r * 0.34,
            baseColor: _phageGunmetalDark,
            topColor: _phageGunmetalMid,
            rimColor: const Color(0xFFCA8A04),
          );
        }

        // 2. North-West & North-East rear perimeter walls (`z = 0..0.46r`) + boiling neon-magenta central pit!
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          bx: -r * 0.64,
          by: 0,
          zBottom: 0,
          zTop: r * 0.46,
          halfLenX: r * 0.16,
          halfWidY: r * 0.80,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalMid,
          rimColor: _phageGunmetalLit,
        );
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          bx: 0,
          by: -r * 0.64,
          zBottom: 0,
          zTop: r * 0.46,
          halfLenX: r * 0.80,
          halfWidY: r * 0.16,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalMid,
          rimColor: _phageGunmetalLit,
        );

        // Recessed central courtyard boiling with neon-magenta nanoviral plasma (`11_rea_virus.png`!)
        final pitP0 = Iso3D.project(cx, cy, -r * 0.48, -r * 0.48, r * 0.08, c45, s45);
        final pitP1 = Iso3D.project(cx, cy, r * 0.48, -r * 0.48, r * 0.08, c45, s45);
        final pitP2 = Iso3D.project(cx, cy, r * 0.48, r * 0.48, r * 0.08, c45, s45);
        final pitP3 = Iso3D.project(cx, cy, -r * 0.48, r * 0.48, r * 0.08, c45, s45);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(pitP0.dx, pitP0.dy)
          ..lineTo(pitP1.dx, pitP1.dy)
          ..lineTo(pitP2.dx, pitP2.dy)
          ..lineTo(pitP3.dx, pitP3.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0xFF281236));
        final pitGlow = Iso3D.project(cx, cy, -r * 0.16, r * 0.14, r * 0.12, c45, s45);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: pitGlow, width: r * 0.82, height: r * 0.50),
          Iso3D.withAlpha(_phageMagenta, 0.72),
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: pitGlow, width: r * 0.44, height: r * 0.26),
          _phageNeonPink,
        );

        // Rear corner vents + 2 Tall Rear Lattice Gantry Towers (`North` & `East`)!
        drawEmeraldVentPlume(-0.74, -0.74, 0.46, 0);
        drawEmeraldVentPlume(-0.74, 0.68, 0.46, 1);
        drawLatticeGantryTower(-0.64, -0.62, 1.12, -0.10, 0.28);
        drawLatticeGantryTower(0.62, -0.64, 0.92, -0.24, 0.02);

        // 3. Front-Right Emerald-Lit Dispatch Bay/Tunnel (`bx = +0.64r`) + Front-Left Twin Yellow Blast Gates!
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: _iso45,
          bx: r * 0.64,
          by: 0,
          zBottom: 0,
          zTop: r * 0.46,
          halfLenX: r * 0.16,
          halfWidY: r * 0.78,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalMid,
          rimColor: _phageNeonPink,
        );
        final tunnelCenter =
            Iso3D.project(cx, cy, r * 0.78, r * 0.04, r * 0.20, c45, s45);
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: tunnelCenter,
            width: r * 0.48,
            height: r * 0.34,
          ),
          _phageEmerald,
        );
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(
            center: tunnelCenter,
            width: r * 0.28,
            height: r * 0.20,
          ),
          _phageCyanCore,
        );

        // Central front Bastion Pillar between left blast gates and right emerald bay
        final centerPillar =
            Iso3D.project(cx, cy, r * 0.58, r * 0.58, 0, c45, s45);
        Iso3D.drawBox3D(
          canvas,
          cx: centerPillar.dx,
          cy: centerPillar.dy,
          yaw: _iso45,
          zBottom: 0,
          zTop: r * 0.54,
          halfLenX: r * 0.20,
          halfWidY: r * 0.20,
          baseColor: _phageGunmetalDark,
          topColor: _phageGunmetalLit,
          rimColor: _phageTurquoise,
        );

        // Front-Left Twin Hinged Yellow-Black Caution Blast Gates (`11_rea_virus.png` signature!)
        for (final gateSign in const <double>[-1.0, 1.0]) {
          final hinge = Iso3D.project(
            cx,
            cy,
            (gateSign < 0 ? -0.44 : 0.42) * r,
            r * 0.72,
            0,
            c45,
            s45,
          );
          Iso3D.drawBox3D(
            canvas,
            cx: hinge.dx,
            cy: hinge.dy,
            yaw: _iso45 + gateSign * 0.52,
            bx: r * 0.16,
            zBottom: r * 0.02,
            zTop: r * 0.38,
            halfLenX: r * 0.20,
            halfWidY: r * 0.04,
            baseColor: const Color(0xFFB45309),
            topColor: const Color(0xFFFACC15),
            rimColor: const Color(0xFFFEF08A),
          );
        }

        // Front corner emerald-cyan vent plumes (`South` & `East`)
        drawEmeraldVentPlume(0.74, -0.68, 0.46, 2);
        drawEmeraldVentPlume(0.58, 0.58, 0.54, 3);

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
    double recoilProgress = 0.0,
  }) {
    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy,
      width: r * 2.0,
      depth: r * 1.9,
    );

    if (faction == FactionId.solarHuman) {
      // `wep_solar` — Obelisco Refrator Hélio-Sentinela (`13_wep_solar_obelisco_refrator_helio_sentinela.png`):
      // Driven by `SolarSkeletalRig.obelisk`: stepped beveled platinum-gold plinth with golden buttress lugs,
      // tall tapered white-platinum 4-sided obelisk with golden circuit channels, pyramidal apex,
      // circular golden-bezel focalizer eye/lens, and 360° horizontal orbital ring with focus lenses!
      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final oRig = SolarSkeletalRig.obelisk;
      oRig.solveObeliskPose(
        cx: cx,
        cy: cy,
        r: r,
        cosYaw: c,
        sinYaw: s,
        visualTime: visualTime,
        recoilProgress: recoilProgress,
      );

      // 1. Stepped square beveled platinum plinth + golden collar trim + golden buttress lugs (`13`)
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 4,
        radiusBottom: r * 0.90,
        radiusTop: r * 0.72,
        zBottom: 0,
        zTop: r * 0.24,
        yaw: _iso45,
        wallColor: const Color(0xFFCBD5E1),
        roofColor: const Color(0xFFE2E8F0),
        rimColor: const Color(0xFFF8FAFC),
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 4,
        radiusBottom: r * 0.68,
        radiusTop: r * 0.50,
        zBottom: r * 0.24,
        zTop: r * 0.46,
        yaw: _iso45,
        wallColor: const Color(0xFFE2E8F0),
        roofColor: const Color(0xFFF8FAFC),
        rimColor: accent,
      );
      for (final lugAng in const <double>[math.pi * 0.25, math.pi * 0.75]) {
        final lx = cx + math.cos(lugAng) * r * 0.56;
        final ly = cy + math.sin(lugAng) * r * 0.56 * Iso3D.tiltY;
        Iso3D.drawLineRound(
          canvas,
          Offset(lx, ly - r * 0.04 * Iso3D.zScale),
          Offset(lx, ly - r * 0.22 * Iso3D.zScale),
          accent,
          3.4,
        );
      }

      final ringCenter = oRig.screenPt(HelioSentinelObeliskRig.bOrbitalRing360);
      final ringRect = Rect.fromCenter(
        center: ringCenter,
        width: r * 1.18,
        height: r * 1.18 * Iso3D.tiltY,
      );

      // 2. Back half of the 360° horizontal orbital ring (occluded behind obelisk shaft!)
      Iso3D.strokeArc(
        canvas,
        ringRect,
        math.pi,
        math.pi,
        const Color(0xFF94A3B8),
        2.8,
      );
      Iso3D.strokeArc(
        canvas,
        ringRect,
        math.pi,
        math.pi,
        const Color(0xFFF8FAFC),
        1.4,
      );

      // 3. Tall, slender tapered 4-sided white-platinum obelisk shaft + pyramidal apex (`13`)
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 4,
        radiusBottom: r * 0.44,
        radiusTop: r * 0.30,
        zBottom: r * 0.46,
        zTop: r * 1.54,
        yaw: _iso45,
        wallColor: const Color(0xFFF1F5F9),
        roofColor: Colors.white,
        rimColor: accent,
      );
      // Pyramidal obelisk cap (`pyramidion`)
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 4,
        radiusBottom: r * 0.30,
        radiusTop: r * 0.03,
        zBottom: r * 1.54,
        zTop: r * 1.82,
        yaw: _iso45,
        wallColor: Colors.white,
        roofColor: Colors.white,
        rimColor: const Color(0xFFE2E8F0),
      );
      // Vertical golden circuit channels inlaid on visible front faces (`13`)
      for (final chSide in const <double>[-0.14, 0.14]) {
        final bPt = Offset(
          cx + chSide * r,
          cy + r * 0.16 * Iso3D.tiltY - r * 0.48 * Iso3D.zScale,
        );
        final tPt = Offset(
          cx + chSide * r * 0.85,
          cy + r * 0.12 * Iso3D.tiltY - r * 1.12 * Iso3D.zScale,
        );
        Iso3D.drawLineRound(canvas, bPt, tPt, accent, 1.6);
      }

      // 4. Twin front-face Circular Golden-Bezel Focalizer Eyes/Lenses (`13`)
      final lensBoost =
          1.0 + 0.32 * SolarDpKinematics.lookupRecoilO1(recoilProgress);
      for (final faceSide in const <double>[-0.13, 0.13]) {
        final eyePt = Offset(
          cx + faceSide * r,
          cy + r * 0.10 * Iso3D.tiltY - r * 1.36 * Iso3D.zScale,
        );
        Iso3D.fillCircle(canvas, eyePt, r * 0.125, accent);
        Iso3D.fillCircle(
          canvas,
          eyePt,
          r * 0.08 * lensBoost,
          primary,
        );
        Iso3D.fillCircle(canvas, eyePt, r * 0.04 * lensBoost, Colors.white);
      }

      // 5. Front half of the 360° horizontal orbital ring + revolving focus lens along `turretYaw` (`13`)
      Iso3D.strokeArc(
        canvas,
        ringRect,
        0.0,
        math.pi,
        const Color(0xFF475569),
        3.6,
      );
      Iso3D.strokeArc(
        canvas,
        ringRect,
        0.0,
        math.pi,
        Colors.white,
        2.1,
      );
      final focusOrbX = ringCenter.dx + c * r * 0.59;
      final focusOrbY = ringCenter.dy + s * r * 0.59 * Iso3D.tiltY;
      // Draw revolving focus lens when on front hemisphere (`s >= -0.15`)
      if (s >= -0.15) {
        Iso3D.fillCircle(
          canvas,
          Offset(focusOrbX, focusOrbY),
          r * 0.11 * lensBoost,
          accent,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(focusOrbX, focusOrbY),
          r * 0.06 * lensBoost,
          primary,
        );
        Iso3D.fillCircle(
          canvas,
          Offset(focusOrbX, focusOrbY),
          r * 0.03,
          Colors.white,
        );
      }
      return;
    }

    if (faction == FactionId.phageVirus) {
      // `wep_virus` — Torre Injetora de Nanovírus (`13_wep_virus_torre_injetora_de_nanovirus.png`):
      // Heavy 2-tier beveled hexagonal bunker base with 6 protruding buttress lugs & magenta panels,
      // central tapered hexagonal pylon with vertical cyan & magenta conduits, and 360° rotating
      // hexagonal turret head (`turretYaw`) carrying 6 radial glowing cyan-emerald syringe-ampoules
      // (magenta base ring + bright cyan-emerald cylinder + protruding hypodermic needle, depth-sorted 360°)!
      // 1. Rear bunker buttress lugs (`sin < 0`)
      for (var k = 0; k < 6; k++) {
        final ba = math.pi / 6.0 + k * (math.pi / 3.0);
        if (math.sin(ba) < 0.0) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx + math.cos(ba) * r * 0.88,
            cy: cy + math.sin(ba) * r * 0.88 * Iso3D.tiltY,
            yaw: ba,
            zBottom: 0,
            zTop: r * 0.22,
            halfLenX: r * 0.18,
            halfWidY: r * 0.14,
            topTaper: 0.78,
            baseColor: _phageGunmetalDark,
            topColor: _phageGunmetalMid,
            rimColor: _phageMagenta,
          );
        }
      }

      // 2. Two-tier beveled hexagonal bunker base (`z = 0..0.24r` and `0.24r..0.44r`)
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.96,
        radiusTop: r * 0.84,
        zBottom: 0,
        zTop: r * 0.24,
        yaw: math.pi / 6.0,
        wallColor: _phageGunmetalDark,
        roofColor: _phageGunmetalMid,
        rimColor: _phageGunmetalLit,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.80,
        radiusTop: r * 0.72,
        zBottom: r * 0.24,
        zTop: r * 0.42,
        yaw: math.pi / 6.0,
        wallColor: _phageGunmetalMid,
        roofColor: _phageGunmetalLit,
        rimColor: _phageTurquoise,
      );

      // Front bunker buttress lugs with glowing magenta upper panels (`sin >= 0`)
      for (var k = 0; k < 6; k++) {
        final ba = math.pi / 6.0 + k * (math.pi / 3.0);
        if (math.sin(ba) >= 0.0) {
          Iso3D.drawBox3D(
            canvas,
            cx: cx + math.cos(ba) * r * 0.88,
            cy: cy + math.sin(ba) * r * 0.88 * Iso3D.tiltY,
            yaw: ba,
            zBottom: 0,
            zTop: r * 0.22,
            halfLenX: r * 0.18,
            halfWidY: r * 0.14,
            topTaper: 0.78,
            baseColor: _phageGunmetalDark,
            topColor: k.isOdd ? _phageMagenta : _phageGunmetalMid,
            rimColor: _phageNeonPink,
          );
        }
      }

      // 3. Central tapered hexagonal pylon (`z = 0.42r..0.88r`) + vertical cyan conduit & magenta side panels!
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.50,
        radiusTop: r * 0.36,
        zBottom: r * 0.42,
        zTop: r * 0.88,
        yaw: math.pi / 6.0,
        wallColor: _phageGunmetalDark,
        roofColor: _phageGunmetalMid,
        rimColor: _phageMagenta,
      );
      final condBot = Offset(cx, cy + r * 0.34 * Iso3D.tiltY - r * 0.46 * Iso3D.zScale);
      final condTop = Offset(cx, cy + r * 0.26 * Iso3D.tiltY - r * 0.84 * Iso3D.zScale);
      Iso3D.drawLineRound(canvas, condBot, condTop, _phageTurquoise, 3.0);
      Iso3D.drawLineRound(canvas, condBot, condTop, _phageCyanCore, 1.3);
      for (final pSide in const <double>[-0.28, 0.28]) {
        final mBot = Offset(cx + pSide * r, condBot.dy - 1.5);
        final mTop = Offset(cx + pSide * r * 0.78, condTop.dy + 1.0);
        Iso3D.drawLineRound(canvas, mBot, mTop, _phageMagenta, 2.2);
      }

      // 4. 360° Rotating Hexagonal Turret Head + 6 Radial Glowing Cyan-Emerald Syringe-Ampoules!
      final headZ = r * 1.12;
      for (var k = 0; k < 6; k++) {
        final sa = turretYaw + k * (math.pi / 3.0);
        PhageOmegaSkeletonRig.sortIdx[k] = k;
        PhageOmegaSkeletonRig.sortDepth[k] = math.sin(sa);
      }
      PhageOmegaSkeletonRig.sortScratchByDepthAsc(6);

      void drawRadialSyringeAmpoule(int idx) {
        final ang = turretYaw + idx * (math.pi / 3.0);
        final ca = math.cos(ang);
        final sa = math.sin(ang);
        final rec = PhageOmegaSkeletonRig.sampleLut(
              PhageOmegaSkeletonRig.recoilKick,
              visualTime * 2.0 + idx * 1.047,
            ) *
            r *
            0.09;
        final sockPt = Iso3D.project(cx, cy, r * 0.34, 0, headZ, ca, sa);
        final ringPt =
            Iso3D.project(cx, cy, r * 0.48 - rec * 0.3, 0, headZ - r * 0.02, ca, sa);
        final ampEnd =
            Iso3D.project(cx, cy, r * 0.88 - rec * 0.7, 0, headZ - r * 0.08, ca, sa);
        final needleTip =
            Iso3D.project(cx, cy, r * 1.14 - rec, 0, headZ - r * 0.12, ca, sa);

        // Dark mount collar + neon-magenta ring + glowing cyan-emerald glass ampoule + silver needle!
        Iso3D.drawLineRound(canvas, sockPt, ampEnd, _phageGunmetalDark, 5.2);
        Iso3D.drawLineRound(canvas, sockPt, ringPt, _phageMagenta, 3.8);
        Iso3D.drawLineRound(canvas, ringPt, ampEnd, _phageTurquoise, 3.6);
        Iso3D.drawLineRound(canvas, ringPt, ampEnd, _phageCyanCore, 1.6);
        Iso3D.drawLineRound(
          canvas,
          ampEnd,
          needleTip,
          const Color(0xFFE2E8F0),
          1.2,
        );
        Iso3D.fillCircle(canvas, ampEnd, 1.6, _phageGunmetalMid);
      }

      // Rear radial syringes (`wy < 0`)
      for (var n = 0; n < 6; n++) {
        if (PhageOmegaSkeletonRig.sortDepth[n] < 0.0) {
          drawRadialSyringeAmpoule(PhageOmegaSkeletonRig.sortIdx[n]);
        }
      }

      // Rotating hexagonal armored head (`z = 0.88r..1.34r`) + glowing magenta roof hexagon & central eye
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.44,
        radiusTop: r * 0.42,
        zBottom: r * 0.88,
        zTop: r * 1.34,
        yaw: turretYaw,
        wallColor: _phageGunmetalDark,
        roofColor: _phageGunmetalMid,
        rimColor: _phageGunmetalLit,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.30,
        radiusTop: r * 0.28,
        zBottom: r * 1.34,
        zTop: r * 1.38,
        yaw: turretYaw,
        wallColor: _phageMagenta,
        roofColor: _phageGunmetalMid,
        rimColor: _phageNeonPink,
      );
      final eyePt = Iso3D.project(
        cx,
        cy,
        r * 0.42,
        0,
        headZ,
        math.cos(turretYaw),
        math.sin(turretYaw),
      );
      if (math.sin(turretYaw) >= -0.15) {
        Iso3D.fillCircle(canvas, eyePt, 2.0, _phageMagenta);
        Iso3D.fillCircle(canvas, eyePt, 0.95, _phageNeonPink);
      }

      // Front radial syringes (`wy >= 0`)
      for (var n = 0; n < 6; n++) {
        if (PhageOmegaSkeletonRig.sortDepth[n] >= 0.0) {
          drawRadialSyringeAmpoule(PhageOmegaSkeletonRig.sortIdx[n]);
        }
      }
      return;
    }

    if (faction == FactionId.axiomMachine) {
      // `wep_axiom` — Torre Gauss Tesselada MK-XII (`10_wep_axiom_torre_gauss_modulo.png` &
      // `11_wep_axiom_torre_gauss_mk_xii.png`): Stepped octagonal chrome-titanium bunker with
      // perimeter cyan-lit buttresses, glowing cyan tessellated moat/well (`dpGaussCoilPulse`),
      // and 360° (`turretYaw`) elevated twin-Gauss turret with side trunnion hub & rear cyan capacitors!
      final pIdx = AxiomSkeletalRig.lookupPhaseIndex(visualTime);
      final coilPulse = AxiomSkeletalRig.dpGaussCoilPulse[pIdx];

      // 1. Stepped octagonal armored bunker pedestal + 4 perimeter cyan-lit buttress pods
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.98,
        radiusTop: r * 0.86,
        zBottom: 0,
        zTop: r * 0.16,
        yaw: _iso45 * 0.5,
        wallColor: _axiomAbyss,
        roofColor: _axiomTitanium,
        rimColor: _axiomSlate,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.84,
        radiusTop: r * 0.64,
        zBottom: r * 0.14,
        zTop: r * 0.54,
        yaw: _iso45 * 0.5,
        wallColor: _axiomChrome,
        roofColor: _axiomMirror,
        rimColor: _axiomSlate,
      );
      for (final bAngle in const <double>[0.65, 1.57, 2.49]) {
        final bx = cx + math.cos(bAngle) * r * 0.80;
        final by = cy + math.sin(bAngle) * r * 0.80 * Iso3D.tiltY - r * 0.14 * Iso3D.zScale;
        Iso3D.fillCircle(canvas, Offset(bx, by), 2.8, _axiomAbyss);
        Iso3D.fillCircle(canvas, Offset(bx, by), 1.6, _axiomQuantumCyan);
      }

      // 2. Glowing cyan tessellated upper moat & concentric ring well (`10_wep` + `11_wep`)
      final wellCenter = Offset(cx, cy - r * 0.56 * Iso3D.zScale);
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: wellCenter,
          width: r * 1.06,
          height: r * 1.06 * Iso3D.tiltY,
        ),
        _axiomAbyss,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: wellCenter,
          width: r * 0.96,
          height: r * 0.96 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(_axiomQuantumCyan, 0.70 + 0.30 * coilPulse),
        2.2,
      );

      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final headZ = r * 0.84;
      final farSide = c >= 0.0 ? -0.28 : 0.28;

      void drawTwinGaussBarrels() {
        for (var pass = 0; pass < 2; pass++) {
          final side = pass == 0 ? farSide : -farSide;
          // Rear cyan-ribbed capacitor pod -> trunnion mount -> long twin-rail Gauss barrel
          final bCap = Iso3D.project(cx, cy, -r * 0.50, side * r, headZ + r * 0.08, c, s);
          final bMount = Iso3D.project(cx, cy, r * 0.18, side * r, headZ + r * 0.04, c, s);
          final bEnd = Iso3D.project(cx, cy, r * 1.38, side * r, headZ - r * 0.02, c, s);

          Iso3D.drawLineSquare(canvas, bCap, bMount, _axiomAbyss, 5.0);
          Iso3D.drawLineSquare(canvas, bCap, bMount, _axiomQuantumCyan, 2.2);
          Iso3D.drawLineSquare(
            canvas,
            Offset(bCap.dx * 0.4 + bMount.dx * 0.6, bCap.dy * 0.4 + bMount.dy * 0.6),
            bMount,
            _axiomChrome,
            3.2,
          );
          Iso3D.drawLineRound(canvas, bMount, bEnd, _axiomAbyss, 4.4);
          Iso3D.drawLineRound(canvas, bMount, bEnd, _axiomMirror, 2.2);
          Iso3D.drawLineRound(
            canvas,
            Offset(bMount.dx * 0.55 + bEnd.dx * 0.45, bMount.dy * 0.55 + bEnd.dy * 0.45),
            bEnd,
            _axiomQuantumCyan,
            1.1,
          );
          Iso3D.fillCircle(canvas, bEnd, 1.8, _axiomGlow);
        }
      }

      if (s < 0.0) drawTwinGaussBarrels();

      // 3. 360° rotating armored central turret cradle + front cyan sensor panel & side trunnion hub
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: turretYaw,
        bx: -r * 0.04,
        zBottom: r * 0.56,
        zTop: r * 1.00,
        halfLenX: r * 0.36,
        halfWidY: r * 0.24,
        topTaper: 0.80,
        baseColor: _axiomSlate,
        topColor: _axiomMirror,
        rimColor: _axiomChrome,
      );
      if (s >= -0.20) {
        final panelPt = Iso3D.project(cx, cy, r * 0.31, 0, r * 0.82, c, s);
        Iso3D.fillCircle(canvas, panelPt, 2.0, _axiomQuantumCyan);
      }

      if (s >= 0.0) drawTwinGaussBarrels();
      return;
    }

    if (faction == FactionId.chromeCyborg) {
      // `wep_cyborg` — Bateria Rotativa Vulcão-Cromo (`10_wep_cyborg_bateria_vulcao_cromo.png`):
      // Driven by `CyborgKinematicDpTable` (`O(1)`): 2-tier stepped beveled octagonal bunker pedestal
      // + 360° rotating turret (`turretYaw`, `tc`, `ts`) with twin long multi-barrel Rotary Gatlings
      // bound by metallic clamp bands, central rotary sensor drum & 2 lateral SAM pods (`2x2` warheads) on BOTH flanks!
      final phaseQ = CyborgKinematicDpTable.quantizePhase(visualTime);
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.94,
        radiusTop: r * 0.76,
        zBottom: 0,
        zTop: r * 0.34,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFF27272A),
        roofColor: const Color(0xFF52525B),
        rimColor: const Color(0xFFCBD5E1),
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.64,
        radiusTop: r * 0.56,
        zBottom: r * 0.34,
        zTop: r * 0.54,
        yaw: _iso45 * 0.5,
        wallColor: const Color(0xFF3F3F46),
        roofColor: const Color(0xFF71717A),
        rimColor: const Color(0xFFE2E8F0),
      );

      final tc = math.cos(turretYaw);
      final ts = math.sin(turretYaw);
      final farSide = tc >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;
      final headZ = r * 0.74;

      void drawFlankSamPod(double side) {
        // Rectangular lateral SAM pod (`2x2` crimson warheads) mounted on BOTH flanks!
        Iso3D.drawBox3D(
          canvas,
          cx: cx,
          cy: cy,
          yaw: turretYaw,
          bx: -r * 0.04,
          by: side * r * 0.58,
          zBottom: r * 0.62,
          zTop: r * 0.96,
          halfLenX: r * 0.32,
          halfWidY: r * 0.16,
          topTaper: 0.92,
          baseColor: const Color(0xFF3F3F46),
          topColor: const Color(0xFFCBD5E1),
          rimColor: const Color(0xFFE2E8F0),
        );
        if (ts >= -0.15) {
          for (final oz in const <double>[0.71, 0.87]) {
            for (final oy in const <double>[-0.05, 0.05]) {
              final warhead = Iso3D.project(
                cx,
                cy,
                r * 0.29,
                (side * 0.58 + oy) * r,
                r * oz,
                tc,
                ts,
              );
              Iso3D.fillCircle(canvas, warhead, 1.2, primary);
            }
          }
        }
      }

      void drawGatlingBarrelsAndCentralDrum() {
        for (final side in <double>[farSide * 0.30, nearSide * 0.30]) {
          final recoil = CyborgKinematicDpTable.boneGx(
                CyborgRigId.vulcanTurret,
                phaseQ,
                side < 0
                    ? CyborgKinematicDpTable.bWepGatlingL
                    : CyborgKinematicDpTable.bWepGatlingR,
              ) -
              0.34;
          final bRoot = Iso3D.project(
            cx,
            cy,
            r * (0.34 + recoil),
            side * r,
            headZ,
            tc,
            ts,
          );
          final bBand1 = Iso3D.project(
            cx,
            cy,
            r * (0.72 + recoil),
            side * r,
            headZ,
            tc,
            ts,
          );
          final bBand2 = Iso3D.project(
            cx,
            cy,
            r * (1.06 + recoil),
            side * r,
            headZ,
            tc,
            ts,
          );
          final bTip = Iso3D.project(
            cx,
            cy,
            r * (1.36 + recoil),
            side * r,
            headZ,
            tc,
            ts,
          );
          Iso3D.drawLineRound(
            canvas,
            bRoot,
            bTip,
            const Color(0xFF18181B),
            4.4,
          );
          Iso3D.drawLineRound(
            canvas,
            bRoot,
            bTip,
            const Color(0xFFCBD5E1),
            2.1,
          );
          // Metallic Gatling barrel clamp rings
          Iso3D.fillCircle(canvas, bBand1, 2.2, const Color(0xFFE2E8F0));
          Iso3D.fillCircle(canvas, bBand2, 2.2, const Color(0xFFE2E8F0));
          Iso3D.fillCircle(canvas, bTip, 2.2, const Color(0xFF27272A));
          Iso3D.fillCircle(canvas, bTip, 0.9, accent);
        }
        // Central short rotary barrel/targeter drum between the two Gatlings
        final cRoot = Iso3D.project(cx, cy, r * 0.42, 0, headZ + r * 0.06, tc, ts);
        final cTip = Iso3D.project(cx, cy, r * 0.72, 0, headZ + r * 0.06, tc, ts);
        Iso3D.drawLineRound(canvas, cRoot, cTip, const Color(0xFF27272A), 5.0);
        Iso3D.fillCircle(canvas, cTip, 2.3, const Color(0xFFCBD5E1));
        Iso3D.fillCircle(canvas, cTip, 1.0, const Color(0xFF18181B));
      }

      if (ts < 0.0) drawGatlingBarrelsAndCentralDrum();
      drawFlankSamPod(farSide);

      // Rotating armored turret housing
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: turretYaw,
        bx: -r * 0.04,
        zBottom: r * 0.54,
        zTop: r * 1.02,
        halfLenX: r * 0.48,
        halfWidY: r * 0.42,
        topTaper: 0.84,
        baseColor: const Color(0xFF3F3F46),
        topColor: const Color(0xFFCBD5E1),
        rimColor: const Color(0xFFE2E8F0),
      );

      drawFlankSamPod(nearSide);
      if (ts >= 0.0) drawGatlingBarrelsAndCentralDrum();
      return;
    }

    if (faction == FactionId.astralAlien) {
      // `wep_alien` — Pilar de Dobra Prisma-Vazio (`13_wep_alien_pilar_de_dobra_prisma_vazio.png`):
      // Stepped armored silver-indigo obelisk with 4 flared corner base buttresses (`Y`-sorted)
      // & glowing cyan channels, topped by a 360° rotating cradle (`turretYaw`) with two opposing
      // horizontal conical silver emitter spikes flanking a levitating violet-cyan Void Prism!
      const arch = AstralRigArchetype.voidPrismPillar;
      final phaseQ = AstralSkeletalKinematicsDp.quantizePhase(visualTime);

      void drawBaseButtresses(bool frontPass) {
        for (var k = 0; k < 4; k++) {
          final a = _iso45 + k * (math.pi * 0.5);
          final isFront = math.sin(a) >= 0.0;
          if (isFront != frontPass) continue;
          final bTop = Offset(
            cx + math.cos(a) * r * 0.44,
            cy + math.sin(a) * r * 0.44 * Iso3D.tiltY - r * 0.46 * Iso3D.zScale,
          );
          final bFoot = Offset(
            cx + math.cos(a) * r * 0.88,
            cy + math.sin(a) * r * 0.88 * Iso3D.tiltY,
          );
          Iso3D.drawLineRound(
            canvas,
            bTop,
            bFoot,
            isFront ? _veyrChromeShade : _veyrIndigo,
            3.8,
          );
        }
      }

      drawBaseButtresses(false);

      // Stepped obelisk base + tall silver-indigo shaft + hexagonal collar (`13_wep_alien`)
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.72,
        radiusTop: r * 0.56,
        zBottom: 0,
        zTop: r * 0.26,
        yaw: 0.52,
        wallColor: _veyrObsidian,
        roofColor: _veyrIndigo,
        rimColor: _veyrWarpCyan,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.46,
        radiusTop: r * 0.40,
        zBottom: r * 0.26,
        zTop: r * 0.90,
        yaw: 0.52,
        wallColor: _veyrIndigo,
        roofColor: _veyrChromeShade,
        rimColor: _veyrWarpCyan,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 6,
        radiusBottom: r * 0.52,
        radiusTop: r * 0.46,
        zBottom: r * 0.90,
        zTop: r * 1.04,
        yaw: turretYaw,
        wallColor: _veyrIndigo,
        roofColor: _veyrChrome,
        rimColor: _veyrChromeShade,
      );

      drawBaseButtresses(true);

      final tc = math.cos(turretYaw);
      final ts = math.sin(turretYaw);
      final prismZ = AstralSkeletalKinematicsDp.jointAtPhaseQ(
            arch,
            phaseQ,
            AstralSkeletalKinematicsDp.wepVoidPrism,
            2,
          ) *
          r;
      final farConeSide = tc >= 0.0 ? -1.0 : 1.0;

      void drawOpposedEmitterCone(double side) {
        final coneBone = side < 0
            ? AstralSkeletalKinematicsDp.wepEmitterConeL
            : AstralSkeletalKinematicsDp.wepEmitterConeR;
        final tipLy =
            AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, phaseQ, coneBone, 1) *
                r;
        final cRootTop =
            Iso3D.project(cx, cy, 0, side * r * 0.36, prismZ + r * 0.12, tc, ts);
        final cRootBot =
            Iso3D.project(cx, cy, 0, side * r * 0.36, prismZ - r * 0.10, tc, ts);
        final cTip = Iso3D.project(cx, cy, 0, tipLy, prismZ - r * 0.04, tc, ts);
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cRootTop.dx, cRootTop.dy)
          ..lineTo(cTip.dx, cTip.dy)
          ..lineTo(cRootBot.dx, cRootBot.dy)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, _veyrChrome);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, _veyrIndigo, 1.1, round: true);
      }

      // 1. Far lateral emitter cone -> 2. Levitating Void Prism + Apex Spike -> 3. Near lateral emitter cone!
      drawOpposedEmitterCone(farConeSide);

      final apexBase = Offset(cx, cy - (prismZ + r * 0.28) * Iso3D.zScale);
      final apexTip = Offset(cx, cy - (prismZ + r * 0.62) * Iso3D.zScale);
      Iso3D.drawLineRound(canvas, apexBase, apexTip, _veyrChrome, 2.8);

      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: prismZ,
        radius: r * 0.40,
        halfHeight: r * 0.36,
        spinAngle: turretYaw + 0.78,
        primary: primary,
        accent: accent,
      );

      drawOpposedEmitterCone(-farConeSide);
      return;
    }

    if (faction == FactionId.gaiaMonster) {
      // `wep_gaia` — Espinho Cuspidor Neuro-Ácido (`wep_gaia_espinho_neuro_acido.png`):
      // Driven by `GaiaFeralSkeletonRig` (`spitterSerpentStalk` DP): 4 fossil-ivory base claws with
      // emerald-chitinous shin plates, 3 globular translucent lime-green acid sacs with ivory caps,
      // sculpted ivory collar cup, S-curved 360° serpent neck (`turretYaw`), and hooded fanged
      // draconic-insectoid head with lateral venom glands, 3 crown spikes & ruby-amber eyes!
      final phase = GaiaFeralSkeletonRig.phaseFromVisualTime(visualTime);
      final dpBase = GaiaFeralSkeletonRig.poseBase(
        GaiaRigArchetype.spitterSerpentStalk,
        isMoving: recoilProgress > 0.02,
        phase: phase,
      );
      final sacWave0 =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chRibWave0);
      final sacWave1 =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chRibWave1);
      final neck1Y =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chNeck1X) * r;
      final neck1Z =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chNeck1Z) * r;
      final neck2Y =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chNeck2X) * r;
      final neck2Z =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chNeck2Z) * r;
      final jawOpen =
          GaiaFeralSkeletonRig.at(dpBase, GaiaFeralSkeletonRig.chJawOpen)
              .clamp(0.20, 0.85);
      final recBack = recoilProgress * r * 0.14;

      void drawRootTalons(bool frontPass) {
        for (var k = 0; k < 4; k++) {
          final ra = _iso45 + k * (math.pi * 0.5);
          final isFront = math.sin(ra) >= 0.0;
          if (isFront != frontPass) continue;
          final shinTop = Offset(
            cx + math.cos(ra) * r * 0.54,
            cy +
                math.sin(ra) * r * 0.54 * Iso3D.tiltY -
                r * 0.28 * Iso3D.zScale,
          );
          final rBase = Offset(
            cx + math.cos(ra) * r * 0.72,
            cy +
                math.sin(ra) * r * 0.72 * Iso3D.tiltY -
                r * 0.10 * Iso3D.zScale,
          );
          final rClaw = Offset(
            cx + math.cos(ra) * r * 1.12,
            cy + math.sin(ra) * r * 1.12 * Iso3D.tiltY,
          );
          // Emerald-chitinous buttress shin + sharp fossil-ivory talon
          Iso3D.drawLineRound(canvas, shinTop, rBase, _gaiaCarapaceMid, 4.2);
          Iso3D.drawLineRound(canvas, shinTop, rBase, _gaiaEmerald, 2.0);
          Iso3D.drawLineRound(canvas, rBase, rClaw, _gaiaBoneTan, 3.4);
          Iso3D.drawLineRound(
            canvas,
            Offset.lerp(rBase, rClaw, 0.35)!,
            rClaw,
            _gaiaIvory,
            2.0,
          );
        }
      }

      void drawAcidSacs(bool frontPass) {
        for (var k = 0; k < 3; k++) {
          final sa = 0.52 + k * (2.0 * math.pi / 3.0);
          final isFront = math.sin(sa) >= 0.0;
          if (isFront != frontPass) continue;
          final pulse = (k.isEven ? sacWave0 : sacWave1) * 0.42;
          final sx = cx + math.cos(sa) * r * 0.66;
          final sy = cy + math.sin(sa) * r * 0.66 * Iso3D.tiltY;
          final sacRad = r * (0.25 + pulse * 0.14);
          Iso3D.drawDome3D(
            canvas,
            cx: sx,
            cy: sy,
            zBase: r * 0.22,
            radius: sacRad,
            fullSphere: true,
            domeColor: _gaiaLime,
            collarColor: _gaiaEmerald,
          );
          // Translucent yellow-lime bio-acid core + sculpted ivory cap ring (`wep_gaia_espinho_neuro_acido.png`)
          final sacCenter = Offset(sx, sy - (r * 0.22 + sacRad) * Iso3D.zScale);
          Iso3D.fillCircle(
            canvas,
            Offset(sacCenter.dx - sacRad * 0.18, sacCenter.dy - sacRad * 0.12),
            sacRad * 0.36,
            Iso3D.withAlpha(const Color(0xFFFEF08A), 0.72),
          );
          Iso3D.fillCircle(
            canvas,
            Offset(sx, sacCenter.dy - sacRad * 0.78),
            sacRad * 0.42,
            _gaiaBoneTan,
          );
        }
      }

      drawRootTalons(false);
      drawAcidSacs(false);
      // Lower osteoderm trunk + upper sculpted fossil-ivory collar cup
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.88,
        radiusTop: r * 0.54,
        zBottom: 0,
        zTop: r * 0.52,
        yaw: _iso45 * 0.5,
        wallColor: _gaiaCarapaceDark,
        roofColor: _gaiaBoneTan,
        rimColor: _gaiaEmerald,
      );
      Iso3D.drawPrism3D(
        canvas,
        cx: cx,
        cy: cy,
        sides: 8,
        radiusBottom: r * 0.56,
        radiusTop: r * 0.48,
        zBottom: r * 0.50,
        zTop: r * 0.66,
        yaw: _iso45 * 0.5,
        wallColor: _gaiaBoneTan,
        roofColor: _gaiaCarapaceMid,
        rimColor: _gaiaIvory,
      );
      drawAcidSacs(true);
      drawRootTalons(true);

      final c = math.cos(turretYaw);
      final s = math.sin(turretYaw);
      final farSide = c >= 0.0 ? -1.0 : 1.0;
      final nearSide = -farSide;

      // S-curved 3-segment serpent neck (`360°` `turretYaw`) rising from the ivory collar!
      final n0 = Iso3D.project(cx, cy, -r * 0.06, 0, r * 0.64, c, s);
      final n1 = Iso3D.project(
        cx,
        cy,
        -r * 0.22 - recBack * 0.4,
        neck1Y * 0.45,
        r * 0.82 + neck1Z * 0.35,
        c,
        s,
      );
      final headZ = r * 1.02 + neck2Z * 0.35;
      final headLx = r * 0.10 - recBack;
      final headLy = neck2Y * 0.45;
      final n2 = Iso3D.project(cx, cy, headLx, headLy, headZ, c, s);
      Iso3D.drawLineRound(canvas, n0, n1, _gaiaCarapaceDark, 4.8);
      Iso3D.drawLineRound(canvas, n0, n1, _gaiaEmerald, 2.2);
      Iso3D.drawLineRound(canvas, n1, n2, _gaiaCarapaceMid, 4.4);

      void drawHoodGlandAndCrownSpikes(double side) {
        // Lateral spotted lime venom gland at rear of skull (`wep_gaia_espinho_neuro_acido.png`)
        final glandPt = Iso3D.project(
          cx,
          cy,
          headLx - r * 0.16,
          headLy + side * r * 0.26,
          headZ + r * 0.04,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, glandPt, r * 0.16, _gaiaLime);
        Iso3D.fillCircle(
          canvas,
          Offset(glandPt.dx - 0.6, glandPt.dy - 0.6),
          r * 0.07,
          const Color(0xFFFEF08A),
        );
      }

      void drawFangedJawsAndMandibles() {
        final upperJawTip = Iso3D.project(
          cx,
          cy,
          headLx + r * 0.78,
          headLy,
          headZ + r * (0.06 + jawOpen * 0.06),
          c,
          s,
        );
        final lowerJawTip = Iso3D.project(
          cx,
          cy,
          headLx + r * 0.66,
          headLy,
          headZ - r * (0.14 + jawOpen * 0.16),
          c,
          s,
        );
        void drawLateralMandible(double side) {
          final mBase = Iso3D.project(
            cx,
            cy,
            headLx + r * 0.18,
            headLy + side * r * 0.28,
            headZ - r * 0.06,
            c,
            s,
          );
          final mTip = Iso3D.project(
            cx,
            cy,
            headLx + r * 0.62,
            headLy + side * r * (0.16 + jawOpen * 0.10),
            headZ - r * 0.16,
            c,
            s,
          );
          Iso3D.drawLineRound(canvas, mBase, mTip, _gaiaBoneTan, 2.3);
          Iso3D.drawLineRound(
            canvas,
            Offset.lerp(mBase, mTip, 0.45)!,
            mTip,
            _gaiaIvory,
            1.4,
          );
        }

        drawLateralMandible(farSide);
        // Crimson-acid inner throat + toothed lower & upper jaws with curved ivory fangs!
        final mawMid = Offset(
          (upperJawTip.dx + lowerJawTip.dx) * 0.5,
          (upperJawTip.dy + lowerJawTip.dy) * 0.5,
        );
        Iso3D.drawLineRound(
          canvas,
          n2,
          mawMid,
          const Color(0xFF991B1B),
          2.6,
        );
        Iso3D.drawLineRound(canvas, n2, lowerJawTip, _gaiaCarapaceMid, 2.4);
        Iso3D.drawLineRound(canvas, n2, upperJawTip, _gaiaEmerald, 3.2);
        // Long curved front ivory fangs
        final fangTip = Offset(upperJawTip.dx, upperJawTip.dy + r * 0.14);
        Iso3D.drawLineRound(canvas, upperJawTip, fangTip, _gaiaIvory, 1.7);
        final lowFang = Offset(lowerJawTip.dx, lowerJawTip.dy - r * 0.10);
        Iso3D.drawLineRound(canvas, lowerJawTip, lowFang, _gaiaIvory, 1.4);
        drawLateralMandible(nearSide);
      }

      drawHoodGlandAndCrownSpikes(farSide);
      if (s < 0.0) drawFangedJawsAndMandibles();

      // Hooded armored dark-emerald carapace skull + 3 swept dorsal crown spikes
      Iso3D.drawBox3D(
        canvas,
        cx: cx,
        cy: cy,
        yaw: turretYaw,
        bx: headLx,
        by: headLy,
        zBottom: headZ - r * 0.08,
        zTop: headZ + r * 0.24,
        halfLenX: r * 0.34,
        halfWidY: r * 0.26,
        topTaper: 0.78,
        baseColor: _gaiaCarapaceDark,
        topColor: _gaiaCarapaceMid,
        rimColor: _gaiaEmerald,
      );
      for (final spCfg in const <(double, double)>[
        (0.02, 0.40),
        (-0.18, 0.48),
        (-0.36, 0.34),
      ]) {
        final sB = Iso3D.project(
          cx,
          cy,
          headLx + spCfg.$1 * r,
          headLy,
          headZ + r * 0.20,
          c,
          s,
        );
        final sT = Iso3D.project(
          cx,
          cy,
          headLx + (spCfg.$1 - 0.32) * r,
          headLy,
          headZ + spCfg.$2 * r,
          c,
          s,
        );
        Iso3D.drawLineRound(canvas, sB, sT, _gaiaLime, 1.9);
        Iso3D.fillCircle(canvas, sT, 0.9, _gaiaIvory);
      }
      drawHoodGlandAndCrownSpikes(nearSide);

      // Predatory ruby-amber slit eye (`wep_gaia_espinho_neuro_acido.png`)
      if (s >= -0.30) {
        final eyeNode = Iso3D.project(
          cx,
          cy,
          headLx + r * 0.22,
          headLy + nearSide * r * 0.22,
          headZ + r * 0.10,
          c,
          s,
        );
        Iso3D.fillCircle(canvas, eyeNode, 2.1, const Color(0xFFEF4444));
        Iso3D.fillCircle(canvas, eyeNode, 1.2, _gaiaAmber);
      }
      if (s >= 0.0) drawFangedJawsAndMandibles();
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
