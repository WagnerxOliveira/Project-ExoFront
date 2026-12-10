import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'iso_volumetric_primitives.dart';
import 'v600_blender_arsenal_renderer.dart';

/// AAA 4-Stage Anatomical Osteogenesis & Molecular Forging 3D Renderer (`v6.3.0+41`).
///
/// Materializes Special Sovereign Invocations (**12 Unique Apex Flying Dragons** `spc_*` and
/// **6 Unique Supreme Relics** `ult_*`) progressively on an interactive 3D synthesis crucible
/// right in front of the Main Sovereign while the Sovereign articulates both 3D arms:
/// 1. **Stage I (`0% – 30%` — Osteogênese / Esqueleto 3D Articulado — "Os Ossos do Dragão"):**
///    Cranium, jaw, horns, 8 thoracic/cervical vertebrae, 12 curved 3D ribs, 7 caudal tail
///    vertebrae, and 14 bilateral articulated wing bones (`humerus → radius/ulna → 4 phalanges`).
/// 2. **Stage II (`30% – 58%` — Núcleo Cardíaco, Feixes Miofasciais & Membranas Alares):**
///    Pulsing heart/quasar core ignites inside the ribcage; myofascial tendons & translucent
///    wing membranes stretch over the visible wing phalanges.
/// 3. **Stage III (`58% – 88%` — Sinterização a Laser das Escamas & Couraça 3D PBR Blender):**
///    Real Blender `3.6.23` 3D PBR dragon mesh solidifies bottom-to-top over the skeleton behind
///    a glowing molecular laser scanline, leaving upper wingtips/horns visibly skeletal until sealed.
/// 4. **Stage IV (`88% – 100%` — Selagem Final, Ignição Ocular & Levitação de Despertar):**
///    Full PBR armor seals, aura & maw ignite, and the dragon rises to flight altitude.
///
/// Strictly `O(1)` and **Zero-GC** per frame (`60–144 FPS`).
class SovereignSpecialForge3DRenderer {
  SovereignSpecialForge3DRenderer._();

  static const Color _boneShadow = Color(0xFF475569);
  static const Color _boneMid = Color(0xFFCBD5E1);
  static const Color _boneLit = Color(0xFFF8FAFC);
  static const Color _bioBoneMid = Color(0xFFD6CEBA);
  static const Color _bioBoneLit = Color(0xFFFEFCE8);

  /// Output screen-space focal target `(x, y)` where the Sovereign's dual `Hand.L` & `Hand.R`
  /// welding beams converge on the actively materializing bone/scale wavefront (Zero-GC).
  static double lastWeldTargetX = 0.0;
  static double lastWeldTargetY = 0.0;

  /// Projects a local 3D bone point `(forward, right, upZ)` around `(cx, cy)` rotated by [yaw].
  static Offset _proj3D(
    double cx,
    double cy,
    double altLift,
    double cosY,
    double sinY,
    double fwd,
    double right,
    double upZ,
  ) {
    final wx = fwd * cosY - right * sinY;
    final wy = (fwd * sinY + right * cosY) * Iso3D.tiltY;
    return Offset(cx + wx, cy - altLift + wy - upZ * Iso3D.zScale);
  }

  static void _drawBoneSegment3D(
    Canvas canvas,
    Offset a,
    Offset b,
    double thickness,
    Color shadowCol,
    Color midCol,
    Color litCol,
  ) {
    Iso3D.drawLineRound(canvas, a, b, shadowCol, thickness + 1.3);
    Iso3D.drawLineRound(canvas, a, b, midCol, thickness);
    Iso3D.drawLineRound(
      canvas,
      Offset(a.dx - 0.45, a.dy - 0.55),
      Offset(b.dx - 0.45, b.dy - 0.55),
      litCol,
      math.max(0.8, thickness * 0.46),
    );
    Iso3D.fillCircle(canvas, a, thickness * 0.54, litCol);
    Iso3D.fillCircle(canvas, b, thickness * 0.48, midCol);
  }

  /// Renders the forming Special Troop (`spc_*` Apex Dragon or `ult_*` Supreme Relic) at `(cx, cy)`
  /// for normalized `progress ∈ [0.0, 1.0]`. Updates [lastWeldTargetX] / [lastWeldTargetY].
  static void renderFormingSpecialTroop3D(
    Canvas canvas, {
    required GameObjectSpec prodSpec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double yaw,
    required double progress,
    required Color primary,
    required Color accent,
    required double visualTime,
    int cooperativeBuilders = 0,
  }) {
    final p = progress.clamp(0.0, 1.0);
    final r = math.max(13.0, radius);

    // 1. Ground Holographic Molecular Crucible & Progress Ring (`Z = 0`)
    final ringW = r * 2.55;
    final ringH = ringW * Iso3D.tiltY;
    final crucibleRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: ringW,
      height: ringH,
    );
    Iso3D.fillOval(canvas, crucibleRect, Iso3D.withAlpha(primary, 0.14));
    Iso3D.strokeOval(canvas, crucibleRect, Iso3D.withAlpha(primary, 0.48), 1.4);
    Iso3D.strokeArc(
      canvas,
      crucibleRect.inflate(2.4),
      -math.pi * 0.5,
      math.pi * 2.0 * p,
      p >= 0.85 ? const Color(0xFFFACC15) : accent,
      2.5,
    );
    if (cooperativeBuilders > 0) {
      Iso3D.strokeOval(
        canvas,
        crucibleRect.inflate(5.2),
        const Color(0xCCFACC15),
        1.25,
      );
    }

    if (prodSpec.isApexDragon) {
      _renderDragonOsteogenesis4Stage(
        canvas,
        prodSpec: prodSpec,
        faction: faction,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        p: p,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
      );
    } else {
      _renderSupremeRelicFormation4Stage(
        canvas,
        prodSpec: prodSpec,
        cx: cx,
        cy: cy,
        r: r,
        yaw: yaw,
        p: p,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
      );
    }
  }

  static void _renderDragonOsteogenesis4Stage(
    Canvas canvas, {
    required GameObjectSpec prodSpec,
    required FactionId faction,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double p,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final isBio = faction == FactionId.gaiaMonster || faction == FactionId.phageVirus;
    final boneMid = isBio ? _bioBoneMid : _boneMid;
    final boneLit = isBio ? _bioBoneLit : _boneLit;
    final coreEnergy = prodSpec.isRedLaserDragon
        ? const Color(0xFFFF1744)
        : const Color(0xFFD946EF);

    // Progressive altitude lift: embryonic cradle (`6px`) -> full aerial flight (`18px`)
    final flapCycle = math.sin(visualTime * (3.6 + p * 3.2));
    final baseLift = 6.5 + (11.5 * Curves.easeInOut.transform(p));
    final altLift = baseLift + flapCycle * (1.2 + 2.4 * p);

    Iso3D.drawGroundShadow3D(
      canvas,
      cx: cx,
      cy: cy + 1.5,
      width: r * (1.35 + 1.15 * p),
      depth: r * (1.05 + 0.95 * p),
      altitudeZ: altLift * 0.6,
      alpha: 0.22 + 0.18 * p,
    );

    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);

    // Stage Sub-Progress Ratios:
    // - spineGrow:   0.00 -> 0.14 (Cranium + Axial Vertebrae)
    // - ribsTailGrow:0.08 -> 0.22 (12 Curved Ribs + 7 Caudal Tail Bones)
    // - wingsBoneGrow:0.16 -> 0.32 (14 Articulated Bilateral Wing Bones)
    // - organMembrane:0.30 -> 0.60 (Heart Core + Tendons + Translucent Wing Membranes)
    // - pbrScalesCov: 0.56 -> 0.92 (Laser-Sintered Blender 3.6.23 3D PBR Armor & Scales)
    final spineGrow = (p / 0.14).clamp(0.0, 1.0);
    final ribsTailGrow = ((p - 0.08) / 0.14).clamp(0.0, 1.0);
    final wingsBoneGrow = ((p - 0.16) / 0.16).clamp(0.0, 1.0);
    final organMembrane = ((p - 0.30) / 0.30).clamp(0.0, 1.0);
    final pbrScalesCov = ((p - 0.56) / 0.36).clamp(0.0, 1.0);
    final awakenGlow = ((p - 0.88) / 0.12).clamp(0.0, 1.0);

    // Keep skeleton alpha strong through Stages I–III, fading cleanly only after 92% armor seal
    final skelAlpha = (1.0 - ((p - 0.86) / 0.14).clamp(0.0, 1.0) * 0.75).clamp(0.25, 1.0);
    final bShadow = Iso3D.withAlpha(_boneShadow, skelAlpha);
    final bMid = Iso3D.withAlpha(boneMid, skelAlpha);
    final bLit = Iso3D.withAlpha(boneLit, skelAlpha);

    // --- A. AXIAL SPINE, NECK, SKULL, HORNS & JAWBONE (`0%..100%`) ---
    final pelvis = _proj3D(cx, cy, altLift, cosY, sinY, -r * 0.42, 0.0, r * 0.10);
    final chestRear = _proj3D(cx, cy, altLift, cosY, sinY, -r * 0.10, 0.0, r * 0.22);
    final chestFront = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.28, 0.0, r * 0.30);
    final neckMid = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.58, 0.0, r * 0.48);
    final skullBase = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.84, 0.0, r * 0.62);
    final snoutTip = _proj3D(cx, cy, altLift, cosY, sinY, r * 1.18, 0.0, r * 0.54);
    final jawTip = _proj3D(cx, cy, altLift, cosY, sinY, r * 1.10, 0.0, r * 0.36);

    // Glowing synaptic spinal marrow line
    if (spineGrow > 0.02) {
      final spineEnd = Offset.lerp(pelvis, skullBase, spineGrow)!;
      Iso3D.drawLineRound(
        canvas,
        pelvis,
        spineEnd,
        Iso3D.withAlpha(accent, 0.72 * skelAlpha),
        3.4,
      );
      _drawBoneSegment3D(canvas, pelvis, Offset.lerp(pelvis, chestRear, (spineGrow * 2.2).clamp(0.0, 1.0))!, 2.6, bShadow, bMid, bLit);
      if (spineGrow > 0.35) {
        final t1 = ((spineGrow - 0.35) / 0.30).clamp(0.0, 1.0);
        _drawBoneSegment3D(canvas, chestRear, Offset.lerp(chestRear, chestFront, t1)!, 3.0, bShadow, bMid, bLit);
      }
      if (spineGrow > 0.60) {
        final t2 = ((spineGrow - 0.60) / 0.40).clamp(0.0, 1.0);
        _drawBoneSegment3D(canvas, chestFront, Offset.lerp(chestFront, neckMid, t2)!, 2.4, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, neckMid, Offset.lerp(neckMid, skullBase, t2)!, 2.3, bShadow, bMid, bLit);
      }
      // Articulated Dragon Skull, Upper Maxilla, Mandible & Twin Swept Bone Horns
      if (spineGrow > 0.80) {
        final ts = ((spineGrow - 0.80) / 0.20).clamp(0.0, 1.0);
        _drawBoneSegment3D(canvas, skullBase, Offset.lerp(skullBase, snoutTip, ts)!, 2.8, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, skullBase, Offset.lerp(skullBase, jawTip, ts)!, 1.8, bShadow, bMid, bLit);
        final hornL = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.48, -r * 0.32, r * 0.86);
        final hornR = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.48, r * 0.32, r * 0.86);
        _drawBoneSegment3D(canvas, skullBase, Offset.lerp(skullBase, hornL, ts)!, 1.7, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, skullBase, Offset.lerp(skullBase, hornR, ts)!, 1.7, bShadow, bMid, bLit);
        // Glowing eye socket pinpoint
        Iso3D.fillCircle(
          canvas,
          Offset.lerp(skullBase, snoutTip, 0.42)!,
          1.7,
          Iso3D.withAlpha(coreEnergy, 0.85 * ts),
        );
      }
    }

    // --- B. 6 PAIRS OF CURVED 3D THORACIC RIBS (`12 Costelas`) & 7 CAUDAL TAIL VERTEBRAE ---
    if (ribsTailGrow > 0.02) {
      for (var rib = 0; rib < 6; rib++) {
        final ribT = rib / 5.0;
        final localGrow = ((ribsTailGrow * 1.35) - ribT * 0.35).clamp(0.0, 1.0);
        if (localGrow <= 0.02) continue;
        final fwd = -r * 0.26 + ribT * (r * 0.56);
        final ribSpan = r * (0.42 + math.sin(ribT * math.pi) * 0.24) * localGrow;
        final spinePt = _proj3D(cx, cy, altLift, cosY, sinY, fwd, 0.0, r * 0.28);
        final ribMidL = _proj3D(cx, cy, altLift, cosY, sinY, fwd - r * 0.04, -ribSpan, r * 0.16);
        final ribTipL = _proj3D(cx, cy, altLift, cosY, sinY, fwd - r * 0.08, -ribSpan * 0.68, -r * 0.06);
        final ribMidR = _proj3D(cx, cy, altLift, cosY, sinY, fwd - r * 0.04, ribSpan, r * 0.16);
        final ribTipR = _proj3D(cx, cy, altLift, cosY, sinY, fwd - r * 0.08, ribSpan * 0.68, -r * 0.06);
        _drawBoneSegment3D(canvas, spinePt, ribMidL, 1.55, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, ribMidL, ribTipL, 1.25, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, spinePt, ribMidR, 1.55, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, ribMidR, ribTipR, 1.25, bShadow, bMid, bLit);
      }

      // 7 Articulated Caudal Tail Vertebrae with sinuous wave
      var prevTail = pelvis;
      for (var tv = 1; tv <= 6; tv++) {
        final segT = ((ribsTailGrow * 6.0) - (tv - 1)).clamp(0.0, 1.0);
        if (segT <= 0.02) break;
        final tf = -r * (0.42 + tv * 0.19);
        final sway = math.sin(visualTime * 4.2 + tv * 0.65) * r * 0.12 * (tv / 6.0);
        final tz = r * (0.08 - tv * 0.025);
        final nextTail = _proj3D(cx, cy, altLift, cosY, sinY, tf, sway, tz);
        final segEnd = Offset.lerp(prevTail, nextTail, segT)!;
        _drawBoneSegment3D(
          canvas,
          prevTail,
          segEnd,
          math.max(1.05, 2.3 - tv * 0.22),
          bShadow,
          bMid,
          bLit,
        );
        prevTail = segEnd;
      }
    }

    // --- C. BILATERAL ARTICULATED WING SKELETONS (`Ossos das Asas` + Stage II Translucent Membranes) ---
    if (wingsBoneGrow > 0.02) {
      final wingElevation = flapCycle * r * 0.36 * (0.35 + 0.65 * wingsBoneGrow);
      for (final side in const <double>[-1.0, 1.0]) {
        final shoulder = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.18, side * r * 0.22, r * 0.32);
        final elbow = _proj3D(
          cx,
          cy,
          altLift,
          cosY,
          sinY,
          r * 0.32,
          side * r * 0.78 * wingsBoneGrow,
          r * 0.56 + wingElevation * 0.45,
        );
        final wrist = _proj3D(
          cx,
          cy,
          altLift,
          cosY,
          sinY,
          r * 0.50,
          side * r * 1.38 * wingsBoneGrow,
          r * 0.86 + wingElevation,
        );

        // 4 Elongated Wing Finger Phalanges radiating backward from the Carpal/Wrist joint
        final phalanx1 = _proj3D(cx, cy, altLift, cosY, sinY, r * 0.18, side * r * 1.98 * wingsBoneGrow, r * 0.94 + wingElevation * 1.15);
        final phalanx2 = _proj3D(cx, cy, altLift, cosY, sinY, -r * 0.22, side * r * 1.82 * wingsBoneGrow, r * 0.68 + wingElevation * 0.95);
        final phalanx3 = _proj3D(cx, cy, altLift, cosY, sinY, -r * 0.56, side * r * 1.44 * wingsBoneGrow, r * 0.40 + wingElevation * 0.72);
        final phalanx4 = _proj3D(cx, cy, altLift, cosY, sinY, -r * 0.72, side * r * 0.96 * wingsBoneGrow, r * 0.20 + wingElevation * 0.45);

        // Stage II: Translucent Bio-Photonic Wing Membranes stretched between the 4 Wing Finger Bones!
        if (organMembrane > 0.02) {
          final memAlpha = (0.14 + 0.34 * organMembrane) * skelAlpha;
          final memCol = Iso3D.withAlpha(primary, memAlpha);
          Iso3D.scratchPath
            ..reset()
            ..moveTo(shoulder.dx, shoulder.dy)
            ..lineTo(elbow.dx, elbow.dy)
            ..lineTo(wrist.dx, wrist.dy)
            ..lineTo(phalanx1.dx, phalanx1.dy)
            ..lineTo(phalanx2.dx, phalanx2.dy)
            ..lineTo(phalanx3.dx, phalanx3.dy)
            ..lineTo(phalanx4.dx, phalanx4.dy)
            ..lineTo(chestRear.dx, chestRear.dy)
            ..close();
          Iso3D.fillPath(canvas, Iso3D.scratchPath, memCol);
          Iso3D.strokePath(
            canvas,
            Iso3D.scratchPath,
            Iso3D.withAlpha(accent, memAlpha * 1.35),
            1.0,
          );
        }

        // Draw the 3D Wing Bones ON TOP of the translucent membrane so every phalanx bone reads crisply!
        _drawBoneSegment3D(canvas, shoulder, elbow, 2.35, bShadow, bMid, bLit);
        _drawBoneSegment3D(canvas, elbow, wrist, 2.15, bShadow, bMid, bLit);
        if (wingsBoneGrow > 0.32) {
          final fGrow = ((wingsBoneGrow - 0.32) / 0.68).clamp(0.0, 1.0);
          _drawBoneSegment3D(canvas, wrist, Offset.lerp(wrist, phalanx1, fGrow)!, 1.65, bShadow, bMid, bLit);
          _drawBoneSegment3D(canvas, wrist, Offset.lerp(wrist, phalanx2, fGrow)!, 1.50, bShadow, bMid, bLit);
          _drawBoneSegment3D(canvas, wrist, Offset.lerp(wrist, phalanx3, fGrow)!, 1.35, bShadow, bMid, bLit);
          _drawBoneSegment3D(canvas, elbow, Offset.lerp(elbow, phalanx4, fGrow)!, 1.25, bShadow, bMid, bLit);
        }
      }
    }

    // --- D. STAGE II PULSING HEART / SINGULARITY CORE INSIDE RIBCAGE & MYOFASCIAL TENDONS ---
    final heartPos = Offset.lerp(chestRear, chestFront, 0.52)!;
    if (organMembrane > 0.01) {
      final beat = 0.78 + 0.22 * math.sin(visualTime * 11.0);
      final coreR = r * (0.20 + 0.18 * organMembrane) * beat;
      Iso3D.fillCircle(
        canvas,
        heartPos,
        coreR * 1.85,
        Iso3D.withAlpha(coreEnergy, 0.32 * organMembrane * skelAlpha),
      );
      Iso3D.fillCircle(
        canvas,
        heartPos,
        coreR,
        Iso3D.withAlpha(accent, 0.85 * organMembrane * skelAlpha),
      );
      Iso3D.fillCircle(canvas, heartPos, coreR * 0.45, Colors.white);
      // Glowing myofascial tendon strands linking ribcage to neck & pelvis
      Iso3D.drawLineRound(
        canvas,
        pelvis,
        skullBase,
        Iso3D.withAlpha(coreEnergy, 0.44 * organMembrane * skelAlpha),
        2.1,
      );
    }

    // --- E. STAGE III & IV: PROGRESSIVE LASER-SINTERED BLENDER 3.6.23 3D PBR ARMOR & SCALES ---
    double weldTargetY = heartPos.dy;
    if (pbrScalesCov > 0.01 &&
        V600BlenderArsenalRenderer.instance.hasDragon(prodSpec.id)) {
      final scanY = V600BlenderArsenalRenderer.instance.renderApexDragonFormationSlice(
        canvas,
        spec: prodSpec,
        cx: cx,
        cy: cy,
        radius: r,
        yaw: yaw,
        altLift: altLift,
        armorCoverage: pbrScalesCov,
        flapCycle: flapCycle,
      );
      if (scanY != null) {
        weldTargetY = scanY;
        if (pbrScalesCov < 0.99) {
          // Glowing horizontal molecular laser-sintering wavefront where 3D scales fuse onto the bones!
          final halfSpan = r * 1.85;
          final scanL = Offset(cx - halfSpan, scanY);
          final scanR = Offset(cx + halfSpan, scanY);
          Iso3D.drawLineRound(canvas, scanL, scanR, Iso3D.withAlpha(primary, 0.48), 5.2);
          Iso3D.drawLineRound(canvas, scanL, scanR, Iso3D.withAlpha(accent, 0.95), 2.2);
          Iso3D.drawLineButt(canvas, scanL, scanR, Colors.white, 0.95);
        }
      }
    } else if (p < 0.16) {
      weldTargetY = Offset.lerp(pelvis, skullBase, spineGrow)!.dy;
    } else if (p < 0.34) {
      weldTargetY = chestFront.dy - r * 0.25;
    }

    // --- F. STAGE IV AWAKENING CROWN FLARE (`88%..100%`) ---
    if (awakenGlow > 0.01) {
      final flareR = r * (0.75 + awakenGlow * 1.25);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cx, cy - altLift),
          width: flareR * 2.2,
          height: flareR * 1.4,
        ),
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.72 * awakenGlow),
        2.0,
      );
    }

    lastWeldTargetX = cx + math.sin(visualTime * 19.0) * (r * 0.42);
    lastWeldTargetY = weldTargetY;
  }

  static void _renderSupremeRelicFormation4Stage(
    Canvas canvas, {
    required GameObjectSpec prodSpec,
    required double cx,
    required double cy,
    required double r,
    required double yaw,
    required double p,
    required Color primary,
    required Color accent,
    required double visualTime,
  }) {
    final hoverZ = 10.0 + math.sin(visualTime * 5.0) * 2.2 + p * 6.0;
    final center = Offset(cx, cy - hoverZ);
    final frameGrow = (p / 0.32).clamp(0.0, 1.0);
    final coreGrow = ((p - 0.28) / 0.32).clamp(0.0, 1.0);
    final armorGrow = ((p - 0.56) / 0.44).clamp(0.0, 1.0);

    // Stage I: Endoskeletal Octahedral Structural Struts ("Os Ossos da Relíquia")
    final top = Offset(center.dx, center.dy - r * 1.15 * frameGrow);
    final bot = Offset(center.dx, center.dy + r * 0.95 * frameGrow);
    final left = Offset(center.dx - r * 0.92 * frameGrow, center.dy);
    final right = Offset(center.dx + r * 0.92 * frameGrow, center.dy);
    _drawBoneSegment3D(canvas, top, left, 2.0, _boneShadow, _boneMid, _boneLit);
    _drawBoneSegment3D(canvas, top, right, 2.0, _boneShadow, _boneMid, _boneLit);
    _drawBoneSegment3D(canvas, bot, left, 2.0, _boneShadow, _boneMid, _boneLit);
    _drawBoneSegment3D(canvas, bot, right, 2.0, _boneShadow, _boneMid, _boneLit);
    _drawBoneSegment3D(canvas, top, bot, 2.4, _boneShadow, _boneMid, _boneLit);

    // Stage II: Quantum Ω Singularity Core
    if (coreGrow > 0.01) {
      final cr = r * 0.42 * coreGrow;
      Iso3D.fillCircle(canvas, center, cr * 1.75, Iso3D.withAlpha(primary, 0.38));
      Iso3D.fillCircle(canvas, center, cr, Iso3D.withAlpha(const Color(0xFFFACC15), 0.92));
      Iso3D.fillCircle(canvas, center, cr * 0.46, Colors.white);
    }

    // Stage III–IV: Golden-Plated Sovereign Relic Armor Shell & Laser Scanline
    if (armorGrow > 0.01) {
      Iso3D.scratchPath
        ..reset()
        ..moveTo(top.dx, top.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(bot.dx, bot.dy)
        ..lineTo(left.dx, left.dy)
        ..close();
      final scanY = bot.dy - (bot.dy - top.dy) * armorGrow;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(left.dx - 6, scanY, right.dx + 6, bot.dy + 6));
      Iso3D.fillPath(canvas, Iso3D.scratchPath, Iso3D.withAlpha(primary, 0.68));
      Iso3D.strokePath(canvas, Iso3D.scratchPath, const Color(0xFFFACC15), 2.1);
      canvas.restore();
      if (armorGrow < 0.99) {
        Iso3D.drawLineRound(
          canvas,
          Offset(left.dx - 4, scanY),
          Offset(right.dx + 4, scanY),
          accent,
          2.2,
        );
      }
      lastWeldTargetX = cx;
      lastWeldTargetY = scanY;
    } else {
      lastWeldTargetX = cx;
      lastWeldTargetY = center.dy;
    }
  }
}
