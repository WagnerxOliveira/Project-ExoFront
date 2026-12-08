import 'dart:math' as math;
import 'dart:typed_data';

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import 'biome_terrain_renderer.dart';
import 'iso_volumetric_primitives.dart';

/// Fixed-capacity `O(1)` Zero-GC Ring Buffer for realistic Tank Tread & Wheeled Troop Tire Trails.
/// Marks appear beneath every moving wheeled/tracked unit across all 6 Sovereigns, adapt subtly
/// to `grass`, `dirt`, and `stone`, and fade away completely over exactly **`30.0 seconds`**.
class GroundTreadTrailRingBuffer {
  static const double maxLifetimeSec = 30.0;

  final int capacity;
  final Float32List worldX;
  final Float32List worldY;
  final Float32List dirX;
  final Float32List dirY;
  final Float32List halfGaugeCells;
  final Float32List ageSec;
  final Uint8List isTankTread;
  final Uint8List surfaceBiome;
  final Uint8List active;

  int _head = 0;
  int _activeCount = 0;
  int _totalRecorded = 0;

  static final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt
    ..isAntiAlias = true;
  static final Paint _fillPaint = Paint()..isAntiAlias = true;

  GroundTreadTrailRingBuffer({this.capacity = 2048})
      : assert(capacity >= 32),
        worldX = Float32List(capacity),
        worldY = Float32List(capacity),
        dirX = Float32List(capacity),
        dirY = Float32List(capacity),
        halfGaugeCells = Float32List(capacity),
        ageSec = Float32List(capacity),
        isTankTread = Uint8List(capacity),
        surfaceBiome = Uint8List(capacity),
        active = Uint8List(capacity);

  int get activeCount => _activeCount;
  int get totalRecorded => _totalRecorded;

  void clear() {
    _head = 0;
    _activeCount = 0;
    _totalRecorded = 0;
    active.fillRange(0, capacity, 0);
  }

  /// Records a single pair of left/right wheel or tank caterpillar tread marks in strict `O(1)`.
  int recordTrackMark({
    required double wx,
    required double wy,
    required double yawRad,
    required double halfGauge,
    required bool tankTread,
    CraterBiomeSurface surface = CraterBiomeSurface.grass,
  }) {
    if (surface == CraterBiomeSurface.water) return -1;
    final slot = _head;
    _head = (_head + 1) % capacity;
    if (active[slot] == 0) {
      _activeCount++;
    }
    _totalRecorded++;
    active[slot] = 1;
    worldX[slot] = wx;
    worldY[slot] = wy;
    dirX[slot] = math.cos(yawRad);
    dirY[slot] = math.sin(yawRad);
    halfGaugeCells[slot] = halfGauge.clamp(0.14, 0.65);
    ageSec[slot] = 0.0;
    isTankTread[slot] = tankTread ? 1 : 0;
    surfaceBiome[slot] = surface.index;
    return slot;
  }

  /// Advances trail age in `O(capacity)` Zero-GC, expiring marks strictly at `>= 30.0 seconds`.
  void stepAge(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.5);
    if (dt <= 0.0 || _activeCount == 0) return;
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final nextAge = ageSec[i] + dt;
      if (nextAge >= maxLifetimeSec) {
        active[i] = 0;
        ageSec[i] = maxLifetimeSec;
        if (_activeCount > 0) _activeCount--;
      } else {
        ageSec[i] = nextAge;
      }
    }
  }

  /// Renders all viewport-visible wheel and tank tread tracks (`O(V_viewport)`, Zero-GC).
  void renderVisible(
    Canvas canvas, {
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    SimulationWorld? fogWorld,
    int viewerTeam = 0,
    bool revealAllFog = true,
  }) {
    if (_activeCount == 0 || cellSize <= 0.5) return;
    final segLenPx = cellSize * 0.28;
    final padPx = cellSize * 0.9;

    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final wx = worldX[i];
      final wy = worldY[i];
      final cx = wx * cellSize;
      final cy = wy * cellSize;
      if (cx + padPx < cullLeft ||
          cx - padPx > cullRight ||
          cy + padPx < cullTop ||
          cy - padPx > cullBottom) {
        continue;
      }
      if (!revealAllFog && fogWorld != null) {
        if (fogWorld.cellFogState(viewerTeam, wx.floor(), wy.floor()) ==
            SimulationWorld.fogUnexplored) {
          continue;
        }
      }

      final rem = (1.0 - ageSec[i] / maxLifetimeSec).clamp(0.0, 1.0);
      // Smooth ease-out fade over 30 seconds (strong & readable early, silky disappear near 30s)
      final fade = rem * rem * (3.0 - 2.0 * rem);
      if (fade <= 0.01) continue;

      final dx = dirX[i];
      final dy = dirY[i];
      // Isometric perpendicular axis for left/right axle wheel track offset
      final px = -dy;
      final py = dx * Iso3D.tiltY;
      final gaugePx = halfGaugeCells[i] * cellSize;
      final tank = isTankTread[i] != 0;
      final biome = CraterBiomeSurface.values[surfaceBiome[i]];

      final Color baseRgb;
      final double baseAlpha;
      switch (biome) {
        case CraterBiomeSurface.dirt:
          baseRgb = const Color(0xFF3E2613);
          baseAlpha = tank ? 0.52 : 0.44;
        case CraterBiomeSurface.stone:
          baseRgb = const Color(0xFF1F2937);
          baseAlpha = tank ? 0.34 : 0.28;
        case CraterBiomeSurface.grass:
        case CraterBiomeSurface.water:
          baseRgb = const Color(0xFF282B14);
          baseAlpha = tank ? 0.48 : 0.40;
      }

      final strokeW = (tank ? cellSize * 0.145 : cellSize * 0.088).clamp(1.2, 6.2);
      _paint
        ..color = Iso3D.withAlpha(baseRgb, baseAlpha * fade)
        ..strokeWidth = strokeW;

      final hx = dx * segLenPx * 0.52;
      final hy = dy * segLenPx * 0.52 * Iso3D.tiltY;

      for (final side in const <double>[-1.0, 1.0]) {
        final tx = cx + px * gaugePx * side;
        final ty = cy + py * gaugePx * side;
        canvas.drawLine(
          Offset(tx - hx, ty - hy),
          Offset(tx + hx, ty + hy),
          _paint,
        );
        if (tank) {
          // Ribbed caterpillar cleat cross-bars for unmistakable tank tread silhouette
          _fillPaint.color = Iso3D.withAlpha(
            const Color(0xFF18120B),
            baseAlpha * 0.72 * fade,
          );
          final cleatR = (strokeW * 0.38).clamp(0.8, 2.5);
          canvas.drawCircle(Offset(tx - hx * 0.45, ty - hy * 0.45), cleatR, _fillPaint);
          canvas.drawCircle(Offset(tx + hx * 0.45, ty + hy * 0.45), cleatR, _fillPaint);
        }
      }
    }
  }
}

/// Faction-specific permanent battlefield aftermath categories (Zero-GC indexed enum).
enum AftermathKind {
  /// Humans (`solarHuman` biological): fresh crimson red `#DC2626` -> dried permanent `#581313`.
  humanRedBlood,

  /// Monsters (`gaiaMonster`): fresh organic green `#22C55E` -> dried permanent `#14532D`.
  monsterGreenBlood,

  /// Virus (`phageVirus`): fresh bright light-purple `#F0ABFC` -> matured permanent `#6B21A8`.
  virusPurpleBlood,

  /// Cyborgs (`chromeCyborg`): fresh bright light-blue `#7DD3FC` -> oxidized permanent `#075985`.
  cyborgBlueBlood,

  /// Aliens (`astralAlien`): fresh luminous astral violet `#C084FC` -> permanent `#3B0764`.
  alienAstralIchor,

  /// Machines (`axiomMachine` — ZERO blood!) + destroyed mechanical tanks/fighters:
  /// broken metallic parts & gears cooling from hot-ember titanium -> weathered permanent dark-steel.
  machineBrokenParts,
}

/// Permanent `O(1)` Zero-GC Battlefield Aftermath Layer (Blood Drying & Broken Mechanical Wreckage).
///
/// Records NEVER disappear during a match: each spill/wreckage matures smoothly over
/// **`7.0 seconds`** from fresh/hot hue to permanent dried/oxidized tone and composites
/// cleanly over terrain **AND inside craters**!
class PersistentBattlefieldAftermathLayer {
  static const double maturationDurationSec = 7.0;

  final int capacity;
  final Float32List worldX;
  final Float32List worldY;
  final Float32List radiusCells;
  final Float32List ageSec;
  final Uint8List kindIndex;
  final Uint8List variantIndex;
  final Uint8List inCraterFlag;
  final Uint8List active;

  int _head = 0;
  int _count = 0;
  int _insertSeq = 0;

  PersistentBattlefieldAftermathLayer({this.capacity = 2048})
      : assert(capacity >= 32),
        worldX = Float32List(capacity),
        worldY = Float32List(capacity),
        radiusCells = Float32List(capacity),
        ageSec = Float32List(capacity),
        kindIndex = Uint8List(capacity),
        variantIndex = Uint8List(capacity),
        inCraterFlag = Uint8List(capacity),
        active = Uint8List(capacity);

  int get count => _count;
  int get totalInserted => _insertSeq;

  void clear() {
    _head = 0;
    _count = 0;
    _insertSeq = 0;
    active.fillRange(0, capacity, 0);
  }

  /// Resolves the canonical [AftermathKind] for any destroyed unit [spec] in `O(1)`.
  static AftermathKind resolveKindForSpec(GameObjectSpec spec) {
    if (!spec.leavesBloodOnDeath) {
      return AftermathKind.machineBrokenParts;
    }
    return switch (spec.faction) {
      FactionId.solarHuman => AftermathKind.humanRedBlood,
      FactionId.gaiaMonster => AftermathKind.monsterGreenBlood,
      FactionId.phageVirus => AftermathKind.virusPurpleBlood,
      FactionId.chromeCyborg => AftermathKind.cyborgBlueBlood,
      FactionId.astralAlien => AftermathKind.alienAstralIchor,
      FactionId.axiomMachine => AftermathKind.machineBrokenParts,
      FactionId.neutral => AftermathKind.machineBrokenParts,
    };
  }

  /// Returns `(freshColor, driedPermanentColor)` for any [AftermathKind] (`O(1)`).
  static (Color, Color) paletteForKind(AftermathKind kind) {
    return switch (kind) {
      AftermathKind.humanRedBlood =>
        (const Color(0xFFDC2626), const Color(0xFF581313)),
      AftermathKind.monsterGreenBlood =>
        (const Color(0xFF22C55E), const Color(0xFF14532D)),
      AftermathKind.virusPurpleBlood =>
        (const Color(0xFFF0ABFC), const Color(0xFF6B21A8)),
      AftermathKind.cyborgBlueBlood =>
        (const Color(0xFF7DD3FC), const Color(0xFF075985)),
      AftermathKind.alienAstralIchor =>
        (const Color(0xFFC084FC), const Color(0xFF3B0764)),
      AftermathKind.machineBrokenParts =>
        (const Color(0xFFCBD5E1), const Color(0xFF334155)),
    };
  }

  /// Records a permanent blood spill or broken mechanical wreckage cluster in `O(1)`.
  int recordAftermath({
    required AftermathKind kind,
    required double wx,
    required double wy,
    required double radius,
    bool inCrater = false,
  }) {
    final slot = _head;
    _head = (_head + 1) % capacity;
    if (_count < capacity) _count++;
    final seq = _insertSeq++;
    active[slot] = 1;
    worldX[slot] = wx;
    worldY[slot] = wy;
    radiusCells[slot] = radius.clamp(0.32, 1.95);
    ageSec[slot] = 0.0;
    kindIndex[slot] = kind.index;
    variantIndex[slot] = ((wx.round() * 11 + wy.round() * 17 + seq) & 3);
    inCraterFlag[slot] = inCrater ? 1 : 0;
    return slot;
  }

  /// Advances color maturation (`0..7s`) smoothly; once mature, stays permanent forever with zero decay.
  void stepMaturation(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.5);
    if (dt <= 0.0 || _count == 0) return;
    final limit = _count < capacity ? _count : capacity;
    for (var i = 0; i < limit; i++) {
      if (active[i] == 0) continue;
      final a = ageSec[i];
      if (a < maturationDurationSec) {
        final next = a + dt;
        ageSec[i] = next > maturationDurationSec ? maturationDurationSec : next;
      }
    }
  }

  /// Renders all visible permanent blood stains & broken mechanical pieces (`O(V_viewport)`, Zero-GC).
  /// Call AFTER `Vfx3DModels.renderGroundCraterBuffer3D` so blood & wreckage render permanently inside craters!
  void renderVisible(
    Canvas canvas, {
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
    SimulationWorld? fogWorld,
    int viewerTeam = 0,
    bool revealAllFog = true,
  }) {
    if (_count == 0 || cellSize <= 0.5) return;
    final limit = _count < capacity ? _count : capacity;
    final oldestSlot = _count < capacity ? 0 : _head;

    for (var step = 0; step < limit; step++) {
      final slot = (oldestSlot + step) % capacity;
      if (active[slot] == 0) continue;
      final wx = worldX[slot];
      final wy = worldY[slot];
      final rCells = radiusCells[slot];
      final cx = wx * cellSize;
      final cy = wy * cellSize;
      final pad = rCells * cellSize + 18.0;
      if (cx + pad < cullLeft ||
          cx - pad > cullRight ||
          cy + pad < cullTop ||
          cy - pad > cullBottom) {
        continue;
      }
      if (!revealAllFog && fogWorld != null) {
        if (fogWorld.cellFogState(viewerTeam, wx.floor(), wy.floor()) ==
            SimulationWorld.fogUnexplored) {
          continue;
        }
      }

      final kind = AftermathKind.values[kindIndex[slot]];
      final mat = (ageSec[slot] / maturationDurationSec).clamp(0.0, 1.0);
      renderSingleAftermath(
        canvas,
        kind: kind,
        cx: cx,
        cy: cy,
        radiusCells: rCells,
        cellSize: cellSize,
        maturation: mat,
        variant: variantIndex[slot],
        inCrater: inCraterFlag[slot] != 0,
      );
    }
  }

  /// Renders a single permanent blood pool or broken mechanical parts cluster cached in `Iso3D` `ui.Picture`.
  static void renderSingleAftermath(
    Canvas canvas, {
    required AftermathKind kind,
    required double cx,
    required double cy,
    required double radiusCells,
    required double cellSize,
    required double maturation,
    int variant = 0,
    bool inCrater = false,
  }) {
    if (radiusCells <= 0.05 || cellSize <= 0.5) return;
    const refCell = 28.0;
    final canonicalRPx = (radiusCells * refCell).round().clamp(6, 120);
    final scale = (radiusCells * cellSize) / canonicalRPx;
    final matQ = (maturation.clamp(0.0, 1.0) * 3.0).round().clamp(0, 3);

    final packedKey = Iso3D.packModelKey(
      specCode: 980 + kind.index,
      radiusPx: canonicalRPx,
      dmgQ: matQ,
      slotPhase: ((variant & 3) | (inCrater ? 4 : 0)),
      paletteCode: kind.index + 1,
    );
    if (Iso3D.drawCachedScaledHit3D(canvas, packedKey, cx, cy, scale, scale)) {
      return;
    }

    Iso3D.recordAndDrawScaledModel3D(
      canvas,
      cx: cx,
      cy: cy,
      sx: scale,
      sy: scale,
      packedKey: packedKey,
      recordModelAtOrigin: (mc) => _recordAftermathAtOrigin(
        mc,
        kind: kind,
        r: canonicalRPx.toDouble(),
        maturation: matQ / 3.0,
        variant: variant & 3,
        inCrater: inCrater,
      ),
    );
  }

  static void _recordAftermathAtOrigin(
    Canvas canvas, {
    required AftermathKind kind,
    required double r,
    required double maturation,
    required int variant,
    required bool inCrater,
  }) {
    final rot = variant * 1.17;
    final (fresh, dried) = paletteForKind(kind);
    final baseCol = Color.lerp(fresh, dried, maturation)!;

    if (kind == AftermathKind.machineBrokenParts) {
      // Permanent broken machine wreckage: shattered titanium armor plates, broken gear, severed strut & scorch!
      final scorchAlpha = inCrater ? 0.34 : 0.44;
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 1.95,
          height: r * 1.95 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(const Color(0xFF0F172A), scorchAlpha),
      );

      final plateLight = Color.lerp(
        const Color(0xFFE2E8F0),
        const Color(0xFF64748B),
        maturation,
      )!;
      final plateMid = baseCol;
      final plateDark = Color.lerp(
        const Color(0xFF475569),
        const Color(0xFF1E293B),
        maturation,
      )!;
      final emberGlow = (1.0 - maturation).clamp(0.0, 1.0);

      // 1. Fractured hexagonal/beveled chassis armor shards scattered organically
      for (var k = 0; k < 5; k++) {
        final a = rot + k * 1.24 + (k.isEven ? 0.14 : -0.11);
        final dist = r * (0.20 + (k % 3) * 0.24);
        final px = math.cos(a) * dist;
        final py = math.sin(a) * dist * Iso3D.tiltY;
        final pw = r * (0.34 - (k % 3) * 0.05);
        final ph = pw * 0.56;

        // Cast ground shadow under shard
        Iso3D.fillOval(
          canvas,
          Rect.fromCenter(center: Offset(px + 1.4, py + 1.4), width: pw * 1.15, height: ph * 1.1),
          const Color(0x5A020617),
        );
        // Extruded broken titanium shard
        Iso3D.scratchPath
          ..reset()
          ..moveTo(px - pw * 0.52, py - ph * 0.18)
          ..lineTo(px + pw * 0.16, py - ph * 0.54)
          ..lineTo(px + pw * 0.54, py + ph * 0.12)
          ..lineTo(px - pw * 0.08, py + ph * 0.50)
          ..close();
        Iso3D.fillPath(canvas, Iso3D.scratchPath, k.isEven ? plateMid : plateDark);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, plateLight, 0.9);

        if (emberGlow > 0.12 && k < 2) {
          // Hot freshly sheared metal glow that cools to weathered steel over ~7s!
          Iso3D.drawLineRound(
            canvas,
            Offset(px - pw * 0.24, py - ph * 0.10),
            Offset(px + pw * 0.28, py + ph * 0.12),
            Iso3D.withAlpha(const Color(0xFFFB923C), 0.78 * emberGlow),
            1.4,
          );
        }
      }

      // 2. Broken mechanical gear / servo ring + severed strut
      final gx = math.cos(rot + 0.6) * r * 0.18;
      final gy = math.sin(rot + 0.6) * r * 0.12;
      final gearR = r * 0.24;
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(gx, gy),
          width: gearR * 2.0,
          height: gearR * 2.0 * Iso3D.tiltY,
        ),
        plateLight,
        1.7,
      );
      Iso3D.fillCircle(canvas, Offset(gx, gy), gearR * 0.34, plateDark);
      Iso3D.drawLineRound(
        canvas,
        Offset(-r * 0.48, -r * 0.06),
        Offset(r * 0.32, r * 0.18),
        plateLight,
        1.5,
      );
      return;
    }

    // Organic / Synthetic Blood Pool (fresh glossy -> dried/matured permanent matte tone!)
    final poolDark = Color.lerp(baseCol, const Color(0xFF0A0A0D), 0.36)!;
    final glossAlpha = (1.0 - maturation) * 0.42;
    final poolAlpha = inCrater ? 0.88 : (0.86 - maturation * 0.08);

    // Outer organic multi-lobe splatter silhouette (never a plain flat circle!)
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(math.cos(rot) * r * 0.12, math.sin(rot) * r * 0.08),
        width: r * 1.48,
        height: r * 1.42 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(poolDark, poolAlpha * 0.78),
    );
    Iso3D.fillOval(
      canvas,
      Rect.fromCenter(
        center: Offset(-math.sin(rot) * r * 0.18, math.cos(rot) * r * 0.10),
        width: r * 1.18,
        height: r * 1.12 * Iso3D.tiltY,
      ),
      Iso3D.withAlpha(baseCol, poolAlpha),
    );

    // Secondary radiating organic lobes & droplets
    for (var k = 0; k < 7; k++) {
      final a = rot + k * (2.0 * math.pi / 7.0) + (k.isEven ? 0.22 : -0.15);
      final dist = r * (0.48 + (k % 3) * 0.24);
      final lx = math.cos(a) * dist;
      final ly = math.sin(a) * dist * Iso3D.tiltY;
      final lr = r * (0.28 - (k % 3) * 0.075);
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset(lx, ly),
          width: lr * 2.1,
          height: lr * 1.9 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(k.isEven ? baseCol : poolDark, poolAlpha * 0.90),
      );
    }

    // Wet specular sheen on fresh blood/ichor (disappears cleanly as it dries over ~7s!)
    if (glossAlpha > 0.04) {
      final sheenCol = (kind == AftermathKind.virusPurpleBlood ||
              kind == AftermathKind.cyborgBlueBlood)
          ? Colors.white
          : Color.lerp(fresh, Colors.white, 0.55)!;
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(
          center: Offset(-r * 0.16, -r * 0.10),
          width: r * 0.52,
          height: r * 0.28 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(sheenCol, glossAlpha),
      );
    }
  }
}

/// Zero-GC Fixed-Capacity Pool of Flying Disassembly Shards & Impact Splatter on Unit Death (`0 HP`).
class DeathDisassemblyBurstPool {
  static const int maxShards = 192;

  final Float32List x = Float32List(maxShards);
  final Float32List y = Float32List(maxShards);
  final Float32List z = Float32List(maxShards);
  final Float32List vx = Float32List(maxShards);
  final Float32List vy = Float32List(maxShards);
  final Float32List vz = Float32List(maxShards);
  final Float32List sizePx = Float32List(maxShards);
  final Float32List rot = Float32List(maxShards);
  final Float32List ttl = Float32List(maxShards);
  final Float32List totalTtl = Float32List(maxShards);
  final Uint32List colorArgb = Uint32List(maxShards);
  final Uint8List isMetal = Uint8List(maxShards);
  final Uint8List active = Uint8List(maxShards);

  int _head = 0;
  int _activeCount = 0;

  int get activeCount => _activeCount;

  void clear() {
    _head = 0;
    _activeCount = 0;
    active.fillRange(0, maxShards, 0);
  }

  /// Spawns a burst of flying mechanical parts (tanks/machines/fighters) or organic droplets in `O(1)`.
  void spawnDeathBurst({
    required double wx,
    required double wy,
    required bool mechanicalExplosion,
    required Color primaryColor,
    required Color secondaryColor,
    int seed = 0,
  }) {
    final count = mechanicalExplosion ? 10 : 7;
    for (var k = 0; k < count; k++) {
      final slot = _head;
      _head = (_head + 1) % maxShards;
      if (active[slot] == 0) _activeCount++;
      final angle = (k * (2.0 * math.pi / count)) + ((seed * 37 + k * 19) % 100) * 0.015;
      final speed = (mechanicalExplosion ? 2.1 : 1.4) + (k % 3) * 0.72;
      active[slot] = 1;
      x[slot] = wx;
      y[slot] = wy;
      z[slot] = mechanicalExplosion ? 0.25 : 0.18;
      vx[slot] = math.cos(angle) * speed;
      vy[slot] = math.sin(angle) * speed;
      vz[slot] = (mechanicalExplosion ? 3.4 : 2.3) + (k % 3) * 0.85;
      sizePx[slot] = mechanicalExplosion ? (3.2 + (k % 3) * 1.4) : (2.2 + (k % 2) * 1.1);
      rot[slot] = angle;
      final dur = mechanicalExplosion ? 0.88 : 0.62;
      ttl[slot] = dur;
      totalTtl[slot] = dur;
      isMetal[slot] = mechanicalExplosion ? 1 : 0;
      colorArgb[slot] = (k.isEven ? primaryColor : secondaryColor).toARGB32();
    }
  }

  void step(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.12);
    if (dt <= 0.0 || _activeCount == 0) return;
    for (var i = 0; i < maxShards; i++) {
      if (active[i] == 0) continue;
      final rem = ttl[i] - dt;
      if (rem <= 0.0) {
        active[i] = 0;
        if (_activeCount > 0) _activeCount--;
        continue;
      }
      ttl[i] = rem;
      x[i] += vx[i] * dt;
      y[i] += vy[i] * dt;
      vz[i] -= 9.2 * dt;
      z[i] += vz[i] * dt;
      if (z[i] < 0.0) {
        z[i] = 0.0;
        vz[i] = -vz[i] * 0.28;
        vx[i] *= 0.55;
        vy[i] *= 0.55;
      }
      rot[i] += (isMetal[i] != 0 ? 7.5 : 3.2) * dt;
    }
  }

  void renderVisible(
    Canvas canvas, {
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
  }) {
    if (_activeCount == 0 || cellSize <= 0.5) return;
    for (var i = 0; i < maxShards; i++) {
      if (active[i] == 0) continue;
      final sx = x[i] * cellSize;
      final sy = y[i] * cellSize;
      if (sx < cullLeft - 24 ||
          sx > cullRight + 24 ||
          sy < cullTop - 32 ||
          sy > cullBottom + 24) {
        continue;
      }
      final fade = (ttl[i] / math.max(0.05, totalTtl[i])).clamp(0.0, 1.0);
      final liftPx = z[i] * cellSize * Iso3D.zScale;
      final col = Color(colorArgb[i]);
      final sz = sizePx[i] * (cellSize / 28.0).clamp(0.65, 1.8);

      // Ground shadow
      Iso3D.fillCircle(
        canvas,
        Offset(sx, sy),
        sz * 0.65,
        Iso3D.withAlpha(const Color(0xFF020617), 0.34 * fade),
      );
      final pt = Offset(sx, sy - liftPx);
      if (isMetal[i] != 0) {
        final dx = math.cos(rot[i]) * sz;
        final dy = math.sin(rot[i]) * sz * 0.65;
        Iso3D.drawLineRound(
          canvas,
          Offset(pt.dx - dx, pt.dy - dy),
          Offset(pt.dx + dx, pt.dy + dy),
          Iso3D.withAlpha(col, 0.92 * fade),
          (sz * 0.62).clamp(1.2, 4.2),
        );
      } else {
        Iso3D.fillCircle(
          canvas,
          pt,
          sz * 0.72,
          Iso3D.withAlpha(col, 0.88 * fade),
        );
      }
    }
  }
}

/// Fixed-capacity `O(1)` Zero-GC Ring Buffer for discreet, realistic rising sand/earth dust
/// plumes kicked up behind moving tanks and wheeled troops when rolling over sand roads.
class SandDustPuffRingBuffer {
  final int capacity;
  final Uint8List active;
  final Float32List worldX;
  final Float32List worldY;
  final Float32List liftZ;
  final Float32List velX;
  final Float32List velY;
  final Float32List ageSec;
  final Float32List lifetimeSec;
  final Float32List baseRadiusPx;

  int _head = 0;
  int _activeCount = 0;

  SandDustPuffRingBuffer({this.capacity = 256})
      : assert(capacity >= 32),
        active = Uint8List(capacity),
        worldX = Float32List(capacity),
        worldY = Float32List(capacity),
        liftZ = Float32List(capacity),
        velX = Float32List(capacity),
        velY = Float32List(capacity),
        ageSec = Float32List(capacity),
        lifetimeSec = Float32List(capacity),
        baseRadiusPx = Float32List(capacity);

  int get activeCount => _activeCount;

  void clear() {
    _head = 0;
    _activeCount = 0;
    active.fillRange(0, capacity, 0);
  }

  /// Emits a discreet pair of soft tan dust puffs behind rear wheels/treads in strict `O(1)`.
  void emitWheelDust({
    required double wx,
    required double wy,
    required double yawRad,
    required double halfGaugeCells,
    required bool isTank,
    int seed = 0,
  }) {
    final c = math.cos(yawRad);
    final s = math.sin(yawRad);
    final backDist = isTank ? 0.42 : 0.32;
    final rearX = wx - c * backDist;
    final rearY = wy - s * backDist;
    final perpX = -s;
    final perpY = c;

    for (final side in const <double>[-1.0, 1.0]) {
      final slot = _head;
      _head = (_head + 1) % capacity;
      if (active[slot] == 0) _activeCount++;
      final jitter = (((seed * 73 + slot * 31) & 31) / 31.0 - 0.5) * 0.14;
      active[slot] = 1;
      worldX[slot] = rearX + perpX * halfGaugeCells * side + jitter;
      worldY[slot] = rearY + perpY * halfGaugeCells * side - jitter * 0.7;
      liftZ[slot] = 0.04;
      velX[slot] = -c * 0.22 + jitter * 0.45;
      velY[slot] = -s * 0.22 - 0.08;
      ageSec[slot] = 0.0;
      lifetimeSec[slot] = isTank ? 0.82 : 0.64;
      baseRadiusPx[slot] = isTank ? 4.8 : 3.6;
    }
  }

  void step(double rawDt, {double windBiasX = 0.18}) {
    final dt = rawDt.clamp(0.0, 0.12);
    if (dt <= 0.0 || _activeCount == 0) return;
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final nextAge = ageSec[i] + dt;
      if (nextAge >= lifetimeSec[i]) {
        active[i] = 0;
        if (_activeCount > 0) _activeCount--;
        continue;
      }
      ageSec[i] = nextAge;
      worldX[i] += (velX[i] + windBiasX * 0.28) * dt;
      worldY[i] += velY[i] * dt;
      liftZ[i] += 0.34 * dt;
      velX[i] *= 0.94;
      velY[i] *= 0.94;
    }
  }

  void renderVisible(
    Canvas canvas, {
    required double cellSize,
    required double cullLeft,
    required double cullRight,
    required double cullTop,
    required double cullBottom,
  }) {
    if (_activeCount == 0 || cellSize <= 0.5) return;
    final scale = (cellSize / 32.0).clamp(0.60, 1.75);
    for (var i = 0; i < capacity; i++) {
      if (active[i] == 0) continue;
      final sx = worldX[i] * cellSize;
      final sy = worldY[i] * cellSize - liftZ[i] * cellSize * Iso3D.zScale;
      if (sx < cullLeft - 24 ||
          sx > cullRight + 24 ||
          sy < cullTop - 24 ||
          sy > cullBottom + 24) {
        continue;
      }
      final t = (ageSec[i] / lifetimeSec[i]).clamp(0.0, 1.0);
      // Discreet soft bell-curve fade (`peak alpha ~0.27`) so dust feels atmospheric, never cluttered!
      final alpha = math.sin(t * math.pi) * (1.0 - t * 0.35) * 0.30;
      if (alpha <= 0.015) continue;
      final r = baseRadiusPx[i] * scale * (0.75 + t * 1.45);
      Iso3D.fillOval(
        canvas,
        Rect.fromCenter(center: Offset(sx, sy), width: r * 2.2, height: r * 1.45),
        Iso3D.withAlpha(const Color(0xFFD6B485), alpha),
      );
      Iso3D.fillCircle(
        canvas,
        Offset(sx - r * 0.18, sy - r * 0.14),
        r * 0.58,
        Iso3D.withAlpha(const Color(0xFFEAD4AE), alpha * 0.72),
      );
    }
  }
}
