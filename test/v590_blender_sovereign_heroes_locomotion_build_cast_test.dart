import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';

Future<Uint8List> _renderHeroPatch({
  required GameObjectSpec spec,
  required double yaw,
  double stridePhase = 0.0,
  double locomotionBlend = 0.0,
  bool isConstructing = false,
  double constructPhase = 0.0,
  double castProgress = 0.0,
  int size = 140,
}) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec, Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()));
  final primary = AppConfig.factionPrimaryColor(spec.faction);
  final accent = AppConfig.factionAccentColor(spec.faction);
  final ok = SovereignHeroBlenderRenderer.instance.renderSovereignHero(
    canvas,
    spec: spec,
    faction: spec.faction,
    cx: size * 0.50,
    cy: size * 0.78,
    radius: 22.0,
    yaw: yaw,
    primary: primary,
    accent: accent,
    visualTime: 1.25,
    stridePhase: stridePhase,
    locomotionBlend: locomotionBlend,
    isConstructing: isConstructing,
    constructPhase: constructPhase,
    castProgress: castProgress,
    abilityReady: true,
    drawGroundShadow: true,
  );
  expect(ok, isTrue, reason: 'Blender sheet must render for ${spec.id}');
  final pic = rec.endRecording();
  final img = await pic.toImage(size, size);
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  pic.dispose();
  img.dispose();
  return bd!.buffer.asUint8List();
}

int _countOpaquePixels(Uint8List rgba) {
  var count = 0;
  for (var i = 3; i < rgba.length; i += 4) {
    if (rgba[i] > 20) count++;
  }
  return count;
}

int _countDiffPixels(Uint8List a, Uint8List b) {
  var diff = 0;
  for (var i = 0; i < a.length; i += 4) {
    final dr = (a[i] - b[i]).abs();
    final dg = (a[i + 1] - b[i + 1]).abs();
    final db = (a[i + 2] - b[i + 2]).abs();
    final da = (a[i + 3] - b[i + 3]).abs();
    if (dr + dg + db + da > 28) diff++;
  }
  return diff;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;

  setUpAll(() async {
    final raw = await File('assets/data/game_objects.json').readAsString();
    catalog = GameCatalog.fromJsonString(raw);
    await SovereignHeroBlenderRenderer.instance.preloadWithCustomLoader(
      readText: (path) => File(path).readAsString(),
      readBytes: (path) => File(path).readAsBytes(),
      forceReload: true,
    );
  });

  test('v5.9.0+37: all 6 Blender 3.6.23 Sovereign sheets load with 15x8 grid & 64 hand sockets', () {
    expect(catalog.checksumHex, equals('748feb0c'));
    expect(SovereignHeroBlenderRenderer.instance.isLoaded, isTrue);

    for (final heroId in SovereignHeroBlenderRenderer.allHeroIds) {
      expect(SovereignHeroBlenderRenderer.instance.hasHero(heroId), isTrue);
      final sheet = SovereignHeroBlenderRenderer.instance.sheetFor(heroId)!;
      expect(sheet.cols, equals(15));
      expect(sheet.rows, equals(8));
      expect(sheet.frameWidth, equals(128));
      expect(sheet.frameHeight, equals(128));
      expect(sheet.image.width, equals(15 * 128));
      expect(sheet.image.height, equals(8 * 128));

      // Verify all 8 directions x 8 action cols (Build 7..10 + Cast 11..14) have valid 3D hand sockets
      var socketCount = 0;
      for (var d = 0; d < 8; d++) {
        for (var c = 7; c < 15; c++) {
          if (sheet.hasHandSocket[d * 15 + c] == 1) socketCount++;
        }
      }
      expect(socketCount, equals(64), reason: '$heroId must export all 64 3D hand sockets');
    }
  });

  test('v5.9.0+37: real RGBA differentiation across Directions, Walk Stride, Dual-Arm Build & [Q] Cast for ALL 6 Sovereigns', () async {
    for (final heroId in SovereignHeroBlenderRenderer.allHeroIds) {
      final spec = catalog.byId(heroId);

      // 1. Directional turnaround differentiation (South vs East vs North)
      final idleS = await _renderHeroPatch(spec: spec, yaw: math.pi * 0.5);
      final idleE = await _renderHeroPatch(spec: spec, yaw: 0.0);
      final idleN = await _renderHeroPatch(spec: spec, yaw: math.pi * 1.5);
      expect(_countOpaquePixels(idleS), greaterThan(450), reason: '$heroId South must be rich & visible');
      expect(_countDiffPixels(idleS, idleE), greaterThan(220), reason: '$heroId South vs East must differ');
      expect(_countDiffPixels(idleS, idleN), greaterThan(220), reason: '$heroId South vs North must differ');

      // 2. Fluid Walk stride differentiation (phase 0 vs phase pi)
      final walkA = await _renderHeroPatch(spec: spec, yaw: 0.0, stridePhase: 0.2, locomotionBlend: 1.0);
      final walkB = await _renderHeroPatch(spec: spec, yaw: 0.0, stridePhase: math.pi + 0.2, locomotionBlend: 1.0);
      expect(_countDiffPixels(walkA, walkB), greaterThan(160), reason: '$heroId walk frames must animate cleanly');

      // 3. Dual-arm Construction animation + moving 3D Hand.L / Hand.R screen sockets!
      final buildA = await _renderHeroPatch(spec: spec, yaw: 0.0, isConstructing: true, constructPhase: 0.2);
      final handLA = Offset(
        SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
        SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
      );
      final handRA = Offset(
        SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
        SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
      );
      expect(SovereignHeroBlenderRenderer.lastHandScreenCoordsValid, isTrue);

      final buildB = await _renderHeroPatch(spec: spec, yaw: 0.0, isConstructing: true, constructPhase: math.pi + 0.2);
      final handLB = Offset(
        SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
        SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
      );
      final handRB = Offset(
        SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
        SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
      );
      expect(_countDiffPixels(buildA, buildB), greaterThan(140), reason: '$heroId dual-arm build must animate');
      expect(
        (handLA - handLB).distance + (handRA - handRB).distance,
        greaterThan(2.5),
        reason: '$heroId 3D hand sockets must weave dynamically during construction',
      );

      // 4. Cinematic [Q] Power Cast choreography (Anticipation vs Apex Release)
      final castAnticip = await _renderHeroPatch(spec: spec, yaw: math.pi * 0.5, castProgress: 0.12);
      final castApex = await _renderHeroPatch(spec: spec, yaw: math.pi * 0.5, castProgress: 0.62);
      expect(_countDiffPixels(castAnticip, castApex), greaterThan(220), reason: '$heroId [Q] cast must transform cleanly');
    }
  });

  test('v5.9.0+37: ExoFrontFlameGame integrates distance-locked Sovereign stride phase & settles on stop (Zero Sliding)', () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.axiomMachine,
      rngSeed: 3021,
      aiDifficulty: AiDifficulty.recruit,
    );

    // Find player's Sovereign Hero slot
    int heroSlot = -1;
    for (var i = 0; i <= game.simWorld.activeHighWaterSlot; i++) {
      if (game.simWorld.active[i] == 0) continue;
      if (game.simWorld.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(game.simWorld.specIndices[i]).isCommander) {
        heroSlot = i;
        break;
      }
    }
    expect(heroSlot, greaterThanOrEqualTo(0));
    final heroId = game.simWorld.entityIds[heroSlot];
    final startX = game.simWorld.posXRaw[heroSlot] / Fix32.scaleFactor;
    final startY = game.simWorld.posYRaw[heroSlot] / Fix32.scaleFactor;

    // Issue move order 6 cells east and step 30 frames at 60 FPS
    game.simWorld.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: game.simWorld.currentTick + 1,
        teamId: SimulationWorld.team0,
        sequence: 1,
        entityIds: <int>[heroId],
        targetX: Fix32.fromDouble(startX + 6.0),
        targetY: Fix32.fromDouble(startY),
      ),
    );

    for (var f = 0; f < 30; f++) {
      game.update(1.0 / 60.0);
    }

    final movedStride = game.heroStridePhaseForSlot(heroSlot);
    final movedBlend = game.heroLocomotionBlendForSlot(heroSlot);
    expect(movedStride, greaterThan(0.45), reason: 'Stride phase must integrate real world travel distance');
    expect(movedBlend, greaterThan(0.25), reason: 'Locomotion blend must ramp smoothly while moving');

    // Issue stop order (move to current position) and advance 40 frames -> blend must damp cleanly toward 0.0 (Idle)
    final curX = game.simWorld.posXRaw[heroSlot] / Fix32.scaleFactor;
    final curY = game.simWorld.posYRaw[heroSlot] / Fix32.scaleFactor;
    game.simWorld.enqueueCommand(
      MoveUnitsCommand(
        scheduledTick: game.simWorld.currentTick + 1,
        teamId: SimulationWorld.team0,
        sequence: 2,
        entityIds: <int>[heroId],
        targetX: Fix32.fromDouble(curX),
        targetY: Fix32.fromDouble(curY),
      ),
    );
    for (var f = 0; f < 40; f++) {
      game.update(1.0 / 60.0);
    }
    expect(game.heroLocomotionBlendForSlot(heroSlot), lessThan(0.15));
  });

  test('v5.9.0+37: generate visual audit plate docs/assets/sovereign_heroes_blender_360_and_actions_v590.png', () async {
    const int cols = 6;
    const int rows = 6;
    const double cellW = 190.0;
    const double cellH = 165.0;
    const double headerH = 72.0;
    const double leftLabelW = 210.0;
    const double width = leftLabelW + cols * cellW + 24.0;
    const double height = headerH + rows * cellH + 24.0;

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, width, height));

    // Deep dark slate studio background
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFF07101C),
    );

    final fontLoader = FontLoader('Rajdhani')
      ..addFont(
        File('assets/fonts/Rajdhani-Bold.ttf')
            .readAsBytes()
            .then((bytes) => ByteData.sublistView(Uint8List.fromList(bytes))),
      );
    await fontLoader.load();

    void drawText(String text, Offset pos, {double fontSize = 13, Color color = Colors.white, bool bold = false}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Rajdhani',
            color: color,
            fontSize: fontSize,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos);
    }

    drawText(
      'TERRAVEIN: SOVEREIGNS OF 3021 (v5.9.0+37) — BLENDER 3.6.23 3D HEROES • 360° LOCOMOTION, DUAL-ARM BUILD & [Q] CAST AUDIT',
      const Offset(24, 14),
      fontSize: 16,
      color: const Color(0xFF38BDF8),
      bold: true,
    );

    const colTitles = <String>[
      'FRONT 90° S (IDLE)',
      'DIAGONAL 45° SE (WALK)',
      'PROFILE 0° E (STRIDE)',
      'BACK 270° N (CAPE/WINGS)',
      'BUILD (DUAL-ARM BEAMS)',
      '[Q] POWER CAST (APEX)',
    ];
    for (var c = 0; c < cols; c++) {
      drawText(
        colTitles[c],
        Offset(leftLabelW + c * cellW + 10, 46),
        fontSize: 11,
        color: const Color(0xFFCBD5E1),
        bold: true,
      );
    }

    for (var r = 0; r < rows; r++) {
      final heroId = SovereignHeroBlenderRenderer.allHeroIds[r];
      final spec = catalog.byId(heroId);
      final primary = AppConfig.factionPrimaryColor(spec.faction);
      final accent = AppConfig.factionAccentColor(spec.faction);
      final rowY = headerH + r * cellH;

      // Subtle row divider & hero label card
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(16, rowY + 6, leftLabelW - 26, cellH - 12),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF0E1B2D),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(16, rowY + 6, leftLabelW - 26, cellH - 12),
          const Radius.circular(8),
        ),
        Paint()
          ..color = primary.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      drawText(spec.name, Offset(26, rowY + 46), fontSize: 13, color: Colors.white, bold: true);
      drawText(heroId, Offset(26, rowY + 68), fontSize: 11, color: accent, bold: true);
      drawText('Blender 3.6.23 • 15×8', Offset(26, rowY + 90), fontSize: 10.5, color: const Color(0xFF94A3B8));

      for (var c = 0; c < cols; c++) {
        final cellX = leftLabelW + c * cellW;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cellX + 4, rowY + 6, cellW - 8, cellH - 12),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF0B1626),
        );

        final cx = cellX + cellW * (c == 4 ? 0.36 : 0.50);
        final cy = rowY + cellH * 0.78;
        final double yaw = switch (c) {
          0 => math.pi * 0.5,
          1 => math.pi * 0.25,
          2 => 0.0,
          3 => math.pi * 1.5,
          4 => 0.0,
          _ => math.pi * 0.5,
        };

        SovereignHeroBlenderRenderer.instance.renderSovereignHero(
          canvas,
          spec: spec,
          faction: spec.faction,
          cx: cx,
          cy: cy,
          radius: 26.0,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: 1.4,
          stridePhase: c == 1 ? 1.05 : (c == 2 ? 3.2 : 0.0),
          locomotionBlend: (c == 1 || c == 2) ? 1.0 : 0.0,
          isConstructing: c == 4,
          constructPhase: c == 4 ? 1.15 : 0.0,
          castProgress: c == 5 ? 0.62 : 0.0,
          abilityReady: true,
          drawGroundShadow: true,
        );

        // Draw animated dual-arm plasma welding beams directly from baked 3D Hand.L & Hand.R sockets!
        if (c == 4 && SovereignHeroBlenderRenderer.lastHandScreenCoordsValid) {
          final handL = Offset(
            SovereignHeroBlenderRenderer.lastHandScreenCoords[0],
            SovereignHeroBlenderRenderer.lastHandScreenCoords[1],
          );
          final handR = Offset(
            SovereignHeroBlenderRenderer.lastHandScreenCoords[2],
            SovereignHeroBlenderRenderer.lastHandScreenCoords[3],
          );
          final targetL = Offset(cellX + cellW * 0.80, cy - 32.0);
          final targetR = Offset(cellX + cellW * 0.82, cy - 18.0);
          // Mini holographic blueprint wireframe target
          canvas.drawRect(
            Rect.fromCenter(center: Offset(cellX + cellW * 0.81, cy - 22.0), width: 26, height: 34),
            Paint()
              ..color = accent.withValues(alpha: 0.45)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
          Iso3D.drawLineRound(canvas, handL, targetL, primary.withValues(alpha: 0.48), 4.4);
          Iso3D.drawLineRound(canvas, handL, targetL, accent.withValues(alpha: 0.95), 2.0);
          Iso3D.drawLineButt(canvas, handL, targetL, Colors.white, 0.9);
          Iso3D.drawLineRound(canvas, handR, targetR, primary.withValues(alpha: 0.48), 4.4);
          Iso3D.drawLineRound(canvas, handR, targetR, accent.withValues(alpha: 0.95), 2.0);
          Iso3D.drawLineButt(canvas, handR, targetR, Colors.white, 0.9);
          Iso3D.fillCircle(canvas, targetL, 4.5, accent.withValues(alpha: 0.6));
          Iso3D.fillCircle(canvas, targetL, 2.0, Colors.white);
          Iso3D.fillCircle(canvas, targetR, 4.5, accent.withValues(alpha: 0.6));
          Iso3D.fillCircle(canvas, targetR, 2.0, Colors.white);
        }
      }
    }

    final pic = rec.endRecording();
    final img = await pic.toImage(width.toInt(), height.toInt());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    pic.dispose();
    img.dispose();

    final outFile = File('docs/assets/sovereign_heroes_blender_360_and_actions_v590.png');
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(png!.buffer.asUint8List());
    expect(outFile.existsSync(), isTrue);
    expect(outFile.lengthSync(), greaterThan(35000));
  });
}
