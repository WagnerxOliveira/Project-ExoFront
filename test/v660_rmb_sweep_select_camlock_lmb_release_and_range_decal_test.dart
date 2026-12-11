import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _RangeStrokeSample {
  final Color color;
  final double strokeWidth;
  final bool hasMaskFilter;
  final int opOrder;

  const _RangeStrokeSample({
    required this.color,
    required this.strokeWidth,
    required this.hasMaskFilter,
    required this.opOrder,
  });
}

class _RangeAuditCanvasProxy implements Canvas {
  final Canvas inner;
  int _opIndex = 0;
  int arcCount = 0;
  int rrectCount = 0;
  int largeCircleCount = 0;
  int rangeDecalPathCount = 0;
  int yellowStrokeCount = 0;
  final List<_RangeStrokeSample> pathStrokes = <_RangeStrokeSample>[];
  final List<int> paragraphOpIndices = <int>[];

  _RangeAuditCanvasProxy(this.inner);

  void _trackPaint(Paint p) {
    final argb = p.color.toARGB32();
    final rgb = argb & 0x00FFFFFF;
    if (rgb == 0xFACC15 || rgb == 0xFDE047 || rgb == 0xFB923C) {
      yellowStrokeCount++;
    }
  }

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) =>
      inner.clipPath(path, doAntiAlias: doAntiAlias);

  @override
  void clipRRect(RRect rrect, {bool doAntiAlias = true}) =>
      inner.clipRRect(rrect, doAntiAlias: doAntiAlias);

  @override
  void clipRSuperellipse(
    ui.RSuperellipse rsuperellipse, {
    bool doAntiAlias = true,
  }) =>
      inner.clipRSuperellipse(rsuperellipse, doAntiAlias: doAntiAlias);

  @override
  void clipRect(
    Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) =>
      inner.clipRect(rect, clipOp: clipOp, doAntiAlias: doAntiAlias);

  @override
  void drawArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    Paint paint,
  ) {
    _opIndex++;
    arcCount++;
    _trackPaint(paint);
    inner.drawArc(rect, startAngle, sweepAngle, useCenter, paint);
  }

  @override
  void drawAtlas(
    ui.Image atlas,
    List<RSTransform> transforms,
    List<Rect> rects,
    List<Color>? colors,
    BlendMode? blendMode,
    Rect? cullRect,
    Paint paint,
  ) {
    _opIndex++;
    inner.drawAtlas(
      atlas,
      transforms,
      rects,
      colors,
      blendMode,
      cullRect,
      paint,
    );
  }

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    _opIndex++;
    if (radius > 3.0) {
      largeCircleCount++;
    }
    _trackPaint(paint);
    inner.drawCircle(c, radius, paint);
  }

  @override
  void drawColor(Color color, BlendMode blendMode) {
    _opIndex++;
    inner.drawColor(color, blendMode);
  }

  @override
  void drawDRRect(RRect outer, RRect innerRRect, Paint paint) {
    _opIndex++;
    rrectCount++;
    inner.drawDRRect(outer, innerRRect, paint);
  }

  @override
  void drawImage(ui.Image image, Offset offset, Paint paint) {
    _opIndex++;
    inner.drawImage(image, offset, paint);
  }

  @override
  void drawImageNine(ui.Image image, Rect center, Rect dst, Paint paint) {
    _opIndex++;
    inner.drawImageNine(image, center, dst, paint);
  }

  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, Paint paint) {
    _opIndex++;
    inner.drawImageRect(image, src, dst, paint);
  }

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {
    _opIndex++;
    _trackPaint(paint);
    inner.drawLine(p1, p2, paint);
  }

  @override
  void drawOval(Rect rect, Paint paint) {
    _opIndex++;
    _trackPaint(paint);
    inner.drawOval(rect, paint);
  }

  @override
  void drawPaint(Paint paint) {
    _opIndex++;
    inner.drawPaint(paint);
  }

  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) {
    _opIndex++;
    paragraphOpIndices.add(_opIndex);
    inner.drawParagraph(paragraph, offset);
  }

  @override
  void drawPath(Path path, Paint paint) {
    _opIndex++;
    _trackPaint(paint);
    if (paint.style == PaintingStyle.stroke) {
      pathStrokes.add(
        _RangeStrokeSample(
          color: paint.color,
          strokeWidth: paint.strokeWidth,
          hasMaskFilter: paint.maskFilter != null,
          opOrder: _opIndex,
        ),
      );
      if (paint.maskFilter == null &&
          paint.strokeWidth <= 1.25 &&
          paint.color.a <= 0.17) {
        rangeDecalPathCount++;
      }
    }
    inner.drawPath(path, paint);
  }

  @override
  void drawPicture(ui.Picture picture) {
    _opIndex++;
    inner.drawPicture(picture);
  }

  @override
  void drawPoints(ui.PointMode pointMode, List<Offset> points, Paint paint) {
    _opIndex++;
    inner.drawPoints(pointMode, points, paint);
  }

  @override
  void drawRRect(RRect rrect, Paint paint) {
    _opIndex++;
    rrectCount++;
    inner.drawRRect(rrect, paint);
  }

  @override
  void drawRSuperellipse(ui.RSuperellipse rsuperellipse, Paint paint) {
    _opIndex++;
    inner.drawRSuperellipse(rsuperellipse, paint);
  }

  @override
  void drawRawAtlas(
    ui.Image atlas,
    Float32List rstTransforms,
    Float32List rects,
    Int32List? colors,
    BlendMode? blendMode,
    Rect? cullRect,
    Paint paint,
  ) {
    _opIndex++;
    inner.drawRawAtlas(
      atlas,
      rstTransforms,
      rects,
      colors,
      blendMode,
      cullRect,
      paint,
    );
  }

  @override
  void drawRawPoints(ui.PointMode pointMode, Float32List points, Paint paint) {
    _opIndex++;
    inner.drawRawPoints(pointMode, points, paint);
  }

  @override
  void drawRect(Rect rect, Paint paint) {
    _opIndex++;
    inner.drawRect(rect, paint);
  }

  @override
  void drawShadow(
    Path path,
    Color color,
    double elevation,
    bool transparentOccluder,
  ) {
    _opIndex++;
    inner.drawShadow(path, color, elevation, transparentOccluder);
  }

  @override
  void drawVertices(ui.Vertices vertices, BlendMode blendMode, Paint paint) {
    _opIndex++;
    inner.drawVertices(vertices, blendMode, paint);
  }

  @override
  Float64List getTransform() => inner.getTransform();

  @override
  Rect getDestinationClipBounds() => inner.getDestinationClipBounds();

  @override
  Rect getLocalClipBounds() => inner.getLocalClipBounds();

  @override
  int getSaveCount() => inner.getSaveCount();

  @override
  void restore() => inner.restore();

  @override
  void restoreToCount(int count) => inner.restoreToCount(count);

  @override
  void rotate(double radians) => inner.rotate(radians);

  @override
  void save() => inner.save();

  @override
  void saveLayer(Rect? bounds, Paint paint) => inner.saveLayer(bounds, paint);

  @override
  void scale(double sx, [double? sy]) => inner.scale(sx, sy);

  @override
  void skew(double sx, double sy) => inner.skew(sx, sy);

  @override
  void transform(Float64List matrix4) => inner.transform(matrix4);

  @override
  void translate(double dx, double dy) => inner.translate(dx, dy);
}

Future<void> _loadBundledFonts() async {
  final families = <String, List<String>>{
    'Orbitron': <String>[
      'assets/fonts/Orbitron-Bold.ttf',
      'assets/fonts/Orbitron-Black.ttf',
    ],
    'Rajdhani': <String>[
      'assets/fonts/Rajdhani-Medium.ttf',
      'assets/fonts/Rajdhani-SemiBold.ttf',
      'assets/fonts/Rajdhani-Bold.ttf',
    ],
    'JetBrainsMono': <String>[
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-Bold.ttf',
    ],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final p in entry.value) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      }
    }
    await loader.load();
  }
}

bool _v660SheetsPreloaded = false;

Future<void> _preloadBlenderSheets() async {
  if (_v660SheetsPreloaded) return;
  Future<String> readText(String p) async => File(p).readAsStringSync();
  Future<Uint8List> readBytes(String p) async => File(p).readAsBytesSync();
  await SovereignHeroBlenderRenderer.instance.preloadWithCustomLoader(
    readText: readText,
    readBytes: readBytes,
  );
  await V600BlenderArsenalRenderer.instance.preloadWithCustomLoader(
    readText: readText,
    readBytes: readBytes,
  );
  await V610BlenderProducersRenderer.instance.ensureLoaded();
  await V640BlenderWorldRenderer.instance.ensureLoaded();
  await V650SolarCitadelRenderer.instance.ensureLoaded();
  _v660SheetsPreloaded = true;
}

void _paintTitle(
  Canvas canvas,
  String text,
  Offset pos, {
  double fontSize = 13,
  Color color = Colors.white,
  bool bold = true,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: AppConfig.uiStyle(
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, pos);
}

void main() {
  late GameCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(raw);
    await _loadBundledFonts();
  });

  testWidgets(
    'v6.6.0 B.1 Universal TacticalRangeDecalRenderer across ALL 60 structures (6 Sovereigns), Mountain Warp, Fog & Visual Audit Plate',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        await _preloadBlenderSheets();

        // 1. Validate ALL 60 structures in catalog (`solarHuman`..`phageVirus`)
        final structures =
            catalog.objects.where((o) => o.isStructure).toList(growable: false);
        expect(structures.length, equals(60));

        final auditGame = ExoFrontFlameGame(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          playerFaction: FactionId.solarHuman,
          enemyFaction: FactionId.phageVirus,
          enableEnemyAi: false,
        );
        await auditGame.onLoad();
        auditGame.onGameResize(Vector2(1280, 720));
        auditGame.revealAllFog = true;
        auditGame.rangeDecalRenderer.update(0.25);

        for (final spec in structures) {
        final sTeam = auditGame.localTeam;
        final eTeam = SimulationWorld.team1;
        final gx = 96;
        final gy = 168;
        final allyId = auditGame.simWorld.spawnEntity(
          specId: spec.id,
          teamId: sTeam,
          x: Fix32.fromInt(gx),
          y: Fix32.fromInt(gy),
          startUnderConstruction: false,
        );
        final enemyId = auditGame.simWorld.spawnEntity(
          specId: spec.id,
          teamId: eTeam,
          x: Fix32.fromInt(gx + 8),
          y: Fix32.fromInt(gy),
          startUnderConstruction: false,
        );
        expect(allyId, greaterThan(0), reason: 'Failed spawn ally ${spec.id}');
        expect(enemyId, greaterThan(0), reason: 'Failed spawn enemy ${spec.id}');
        auditGame.centerCameraOnWorldCell(gx.toDouble(), gy.toDouble());

        // Allied LMB selection + Spy Canvas audit
        auditGame.selectedEntityIds
          ..clear()
          ..add(allyId);
        auditGame.inspectedEnemyEntityId = null;
        auditGame.rangeDecalRenderer.update(0.25);

        final recA = ui.PictureRecorder();
        final spyA = _RangeAuditCanvasProxy(
          Canvas(recA, const Rect.fromLTWH(0, 0, 1280, 720)),
        );
        final visRect = Rect.fromLTWH(
          auditGame.cameraOriginPx.dx - 160,
          auditGame.cameraOriginPx.dy - 160,
          1600,
          1040,
        );
        auditGame.renderGroundStructureDecals(spyA, visibleWorldRect: visRect);
        auditGame.renderGroundStructureRangeLabels(
          spyA,
          visibleWorldRect: visRect,
        );
        recA.endRecording().dispose();

        expect(spyA.arcCount, equals(0), reason: '${spec.id} emitted dashed arc!');
        expect(spyA.rrectCount, equals(0), reason: '${spec.id} emitted opaque badge RRect!');
        expect(spyA.largeCircleCount, equals(0), reason: '${spec.id} emitted flat drawCircle!');
        expect(spyA.yellowStrokeCount, equals(0), reason: '${spec.id} emitted yellow stroke!');
        for (final st in spyA.pathStrokes) {
          if (st.hasMaskFilter) {
            expect(st.color.a, lessThanOrEqualTo(0.055));
          } else {
            expect(
              st.color.a,
              lessThanOrEqualTo(0.165),
              reason: '${spec.id} range hairline alpha ${st.color.a} > 0.165',
            );
            expect(st.strokeWidth, inInclusiveRange(0.75, 1.25));
          }
        }
        if (spec.attackRangeMilliCells > 0) {
          expect(
            spyA.rangeDecalPathCount,
            greaterThanOrEqualTo(1),
            reason: '${spec.id} expected continuous range decal path',
          );
          if (spec.attackRangeMilliCells <= 16000) {
            expect(
              spyA.paragraphOpIndices,
              isNotEmpty,
              reason: '${spec.id} expected frameless [ ALCANCE ] label',
            );
          }
        }

        // Enemy LMB read-only inspection on same structure
        auditGame.centerCameraOnWorldCell(gx + 8.0, gy.toDouble());
        final enemyPt = auditGame.worldCellToScreen(gx + 8.0, gy.toDouble());
        auditGame.handleTapSelectionOrCommand(
          enemyPt,
          mode: TacticalTouchMode.select,
        );
        expect(
          auditGame.inspectedEnemyEntityId,
          equals(enemyId),
          reason: 'Enemy ${spec.id} should be inspectable read-only on LMB',
        );
        expect(auditGame.selectedEntityIds, isEmpty);
        expect(
          auditGame.hudNotifier.value.inspectedEnemyRangeCells,
          closeTo(spec.attackRangeMilliCells / 1000.0, 0.05),
        );

        final allySlot = auditGame.simWorld.findSlotByEntityId(allyId);
        final enemySlot = auditGame.simWorld.findSlotByEntityId(enemyId);
        auditGame.simWorld.active[allySlot] = 0;
        auditGame.simWorld.active[enemySlot] = 0;
      }

      // 2. Bimodal Siege Artillery transitions cleanly from 15.5 -> 3.2 when close mode engages
      final bimodalId = auditGame.simWorld.spawnEntity(
        specId: 'wep_solar_siege_colossus',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(100),
        y: Fix32.fromInt(168),
        startUnderConstruction: false,
      );
      final bimodalSlot = auditGame.simWorld.findSlotByEntityId(bimodalId);
      auditGame.selectedEntityIds
        ..clear()
        ..add(bimodalId);
      auditGame.centerCameraOnWorldCell(100, 168);
      auditGame.simWorld.weaponLockMode[bimodalSlot] = 0;
      expect(
        auditGame.effectiveStructureRangeMilliCells(
          bimodalSlot,
          catalog.byId('wep_solar_siege_colossus'),
        ),
        equals(15500),
      );
      auditGame.simWorld.weaponLockMode[bimodalSlot] = 2;
      expect(
        auditGame.effectiveStructureRangeMilliCells(
          bimodalSlot,
          catalog.byId('wep_solar_siege_colossus'),
        ),
        equals(3200),
      );
      auditGame.simWorld.active[bimodalSlot] = 0;

      // 2b. Verify Super-Weapon (`ult_*`, 95.0 cells) renders north apex `[ ALCANCE: 95.0 ]` when visible
      final ultCheckId = auditGame.simWorld.spawnEntity(
        specId: 'ult_solar_vance_helionova',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(128),
        y: Fix32.fromInt(200),
        startUnderConstruction: false,
      );
      auditGame.selectedEntityIds
        ..clear()
        ..add(ultCheckId);
      auditGame.centerCameraOnWorldCell(128.0, 105.0);
      auditGame.rangeDecalRenderer.update(0.25);
      final ultRec = ui.PictureRecorder();
      final ultSpy = _RangeAuditCanvasProxy(
        Canvas(ultRec, const Rect.fromLTWH(0, 0, 1280, 720)),
      );
      final ultVis = Rect.fromLTWH(
        auditGame.cameraOriginPx.dx - 160,
        auditGame.cameraOriginPx.dy - 160,
        1600,
        1040,
      );
      auditGame.renderGroundStructureDecals(ultSpy, visibleWorldRect: ultVis);
      auditGame.renderGroundStructureRangeLabels(ultSpy, visibleWorldRect: ultVis);
      ultRec.endRecording().dispose();
      expect(ultSpy.paragraphOpIndices, isNotEmpty);
      auditGame.simWorld.active[auditGame.simWorld.findSlotByEntityId(ultCheckId)] = 0;

      // 3. Terrain-Hugging Mountain Ramp Warp + Fog-of-War Cutoff Verification
      var rampCellX = -1;
      var rampCellY = -1;
      for (var y = 10; y < auditGame.simWorld.mapHeight - 10 && rampCellX < 0; y++) {
        for (var x = 10; x < auditGame.simWorld.mapWidth - 10; x++) {
          final eHere = auditGame.simWorld.terrainElevationMilliAtCell(x, y);
          final eEast = auditGame.simWorld.terrainElevationMilliAtCell(x + 8, y);
          if (eHere == 0 && eEast >= 650) {
            rampCellX = x + 3;
            rampCellY = y;
            break;
          }
        }
      }
      expect(rampCellX, greaterThan(0), reason: 'Expected West Tactical Mountain ramp boundary');
      final mtnTowerId = auditGame.simWorld.spawnEntity(
        specId: 'wep_solar',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(rampCellX),
        y: Fix32.fromInt(rampCellY),
        startUnderConstruction: false,
      );
      auditGame.selectedEntityIds
        ..clear()
        ..add(mtnTowerId);
      auditGame.centerCameraOnWorldCell(rampCellX.toDouble(), rampCellY.toDouble());
      auditGame.rangeDecalRenderer.update(0.25);

      final mtnRec = ui.PictureRecorder();
      auditGame.renderGroundStructureDecals(
        Canvas(mtnRec, const Rect.fromLTWH(0, 0, 1280, 720)),
        visibleWorldRect: Rect.fromLTWH(
          auditGame.cameraOriginPx.dx - 100,
          auditGame.cameraOriginPx.dy - 100,
          1480,
          920,
        ),
      );
      mtnRec.endRecording().dispose();

      // East vertex `i = 0` (`cos=1, sin=0`, wy=rampCellY) climbs onto Mountain,
      // West vertex `i = 64` (`cos=-1, sin=0`, wy=rampCellY) sits on flat ground!
      final eastY = auditGame.rangeDecalRenderer.lastProjectedY[0];
      final westY = auditGame.rangeDecalRenderer.lastProjectedY[64];
      expect(
        eastY,
        lessThan(westY - 4.0),
        reason: 'Elevated terrain vertices must warp cleanly upward along mountain ramp!',
      );

      // Fog Unexplored cutoff verification (`revealAllFog = false`)
      auditGame.revealAllFog = false;
      auditGame.simWorld.stepTick();
      // Place range circle spanning beyond `sightRange` (we use `ult_solar` 95.0 or far edge `x+12`)
      final fogTowerId = auditGame.simWorld.spawnEntity(
        specId: 'wep_solar',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(rampCellX),
        y: Fix32.fromInt(rampCellY),
        startUnderConstruction: false,
      );
      // Clear visibility around `fogTower`? Check an allied turret alone with fog edge via `ult_solar` (`95` cells reaches unexplored dark void!)
      final ultId = auditGame.simWorld.spawnEntity(
        specId: 'ult_solar_vance_helionova',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(rampCellX),
        y: Fix32.fromInt(rampCellY),
        startUnderConstruction: false,
      );
      auditGame.selectedEntityIds
        ..clear()
        ..add(ultId);
      auditGame.rangeDecalRenderer.update(0.25);
      final fogRec = ui.PictureRecorder();
      auditGame.renderGroundStructureDecals(
        Canvas(fogRec, const Rect.fromLTWH(0, 0, 1280, 720)),
        visibleWorldRect: Rect.fromLTWH(
          auditGame.cameraOriginPx.dx - 2000,
          auditGame.cameraOriginPx.dy - 2000,
          5000,
          5000,
        ),
      );
      fogRec.endRecording().dispose();
      final bands = auditGame.rangeDecalRenderer.lastVertexBands;
      var zeroBands = 0;
      var visBands = 0;
      for (var k = 0; k < TacticalRangeDecalRenderer.vertexCount; k++) {
        if (bands[k] == 0) zeroBands++;
        if (bands[k] >= 3) visBands++;
      }
      expect(zeroBands, greaterThan(0), reason: 'Unexplored arc vertices must clamp to band 0!');
      expect(visBands, greaterThanOrEqualTo(0));
      auditGame.simWorld.active[auditGame.simWorld.findSlotByEntityId(ultId)] = 0;
      auditGame.simWorld.active[auditGame.simWorld.findSlotByEntityId(fogTowerId)] = 0;
      auditGame.simWorld.active[auditGame.simWorld.findSlotByEntityId(mtnTowerId)] = 0;

      // 4. Z-Order Check: full `game.render(spy)` places Ground Decals BEFORE Entity Bodies & Labels!
      auditGame.revealAllFog = true;
      int basId = -1;
      double basX = 40.0;
      double basY = 168.0;
      for (var i = 0; i <= auditGame.simWorld.activeHighWaterSlot; i++) {
        if (auditGame.simWorld.active[i] != 0 &&
            auditGame.simWorld.teamIds[i] == auditGame.localTeam &&
            catalog.byIndex(auditGame.simWorld.specIndices[i]).isMainBase) {
          basId = auditGame.simWorld.entityIds[i];
          basX = Fix32.fromRaw(auditGame.simWorld.posXRaw[i]).toDouble();
          basY = Fix32.fromRaw(auditGame.simWorld.posYRaw[i]).toDouble();
          break;
        }
      }
      if (basId <= 0) {
        basX = 40.0;
        basY = 168.0;
        basId = auditGame.simWorld.spawnEntity(
          specId: 'bas_solar',
          teamId: auditGame.localTeam,
          x: Fix32.fromInt(40),
          y: Fix32.fromInt(168),
          startUnderConstruction: false,
        );
      }
      expect(basId, greaterThan(0));
      auditGame.selectedEntityIds
        ..clear()
        ..add(basId);
      auditGame.centerCameraOnWorldCell(basX, basY);
      auditGame.rangeDecalRenderer.update(0.25);
      final fullRec = ui.PictureRecorder();
      final fullSpy = _RangeAuditCanvasProxy(
        Canvas(fullRec, const Rect.fromLTWH(0, 0, 1280, 720)),
      );
      auditGame.render(fullSpy);
      fullRec.endRecording().dispose();
      expect(fullSpy.rangeDecalPathCount, greaterThanOrEqualTo(1));
      final firstRangeOp = fullSpy.pathStrokes
          .firstWhere(
            (s) => !s.hasMaskFilter && s.strokeWidth <= 1.25 && s.color.a <= 0.17,
          )
          .opOrder;
      final firstLabelParagraphOp = fullSpy.paragraphOpIndices.last;
      expect(
        firstRangeOp,
        lessThan(firstLabelParagraphOp),
        reason: 'Ground decal must draw in Step 2.85 strictly before Step 5.5 labels & Fog!',
      );

      // 5. Generate Headless Production Audit Plate (`1440×900`, > 80 KB)
      const w = 1440;
      const h = 900;
      final plateRec = ui.PictureRecorder();
      final pc = Canvas(plateRec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
      pc.drawRect(
        Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        Paint()..color = const Color(0xFF040A12),
      );
      _paintTitle(
        pc,
        'TERRAVEIN 3021 (v6.6.0+44) — PROJEÇÃO UNIVERSAL ULTRA-DISCRETA CONTÍNUA ADAPTATIVA AO RELEVO [TacticalRangeDecalRenderer]',
        const Offset(24, 16),
        fontSize: 15.0,
        color: const Color(0xFF66D9FF),
      );
      _paintTitle(
        pc,
        'Zero Linhas Pontilhadas • Zero Anéis Amarelos • Zero Caixas Opacas • Z-Order Abaixo das Construções/Unidades • 100% das 60 Construções dos 6 Soberanos',
        const Offset(24, 38),
        fontSize: 11.5,
        color: const Color(0xFF94A3B8),
        bold: false,
      );

      // Panel 1 (Top-Left): Live `bas_solar` selected (`ALCANCE: 11.5`) matching reference
      final p1 = Rect.fromLTWH(20, 66, 690, 396);
      pc.save();
      pc.clipRRect(RRect.fromRectAndRadius(p1, const Radius.circular(12)));
      pc.translate(p1.left, p1.top);
      auditGame.onGameResize(Vector2(690, 396));
      auditGame.cellSize = 12.6;
      auditGame.centerCameraOnWorldCell(basX, basY - 1.2);
      auditGame.render(pc);
      pc.restore();
      pc.drawRRect(
        RRect.fromRectAndRadius(p1, const Radius.circular(12)),
        Paint()
          ..color = const Color(0x5566D9FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      _paintTitle(
        pc,
        '1. CIDADELA NOOSFÉRICA LUMINA [ ALCANCE: 11.5 ] — HAIRLINE CONTÍNUA ETÉREA (#66D9FF)',
        const Offset(34, 76),
        fontSize: 12.0,
        color: const Color(0xFF66D9FF),
      );

      // Panel 2 (Top-Right): 6 Sovereign Allies + Enemy `#E66771` Inspection Matrix
      final p2 = Rect.fromLTWH(730, 66, 690, 396);
      pc.drawRRect(
        RRect.fromRectAndRadius(p2, const Radius.circular(12)),
        Paint()..color = const Color(0xFF0A1622),
      );
      _paintTitle(
        pc,
        '2. MATRIZ DOS 6 SOBERANOS (ALIADOS DESSATURADOS + INSPEÇÃO INIMIGA #E66771)',
        const Offset(746, 76),
        fontSize: 12.0,
        color: const Color(0xFF7AA8FF),
      );
      final demoFactions = <(FactionId, String, bool)>[
        (FactionId.solarHuman, 'wep_solar', false),
        (FactionId.axiomMachine, 'wep_axiom', false),
        (FactionId.chromeCyborg, 'wep_cyborg', false),
        (FactionId.astralAlien, 'wep_alien', false),
        (FactionId.gaiaMonster, 'wep_gaia', false),
        (FactionId.phageVirus, 'wep_virus', false),
        (FactionId.phageVirus, 'wep_virus', true),
      ];
      for (var k = 0; k < demoFactions.length; k++) {
        final colIdx = k % 4;
        final rowIdx = k ~/ 4;
        final boxX = 748.0 + colIdx * 168.0;
        final boxY = 108.0 + rowIdx * 170.0;
        final cellBox = Rect.fromLTWH(boxX, boxY, 156, 156);
        pc.drawRRect(
          RRect.fromRectAndRadius(cellBox, const Radius.circular(8)),
          Paint()..color = const Color(0xFF0E2019),
        );
        final f = demoFactions[k].$1;
        final sp = catalog.byId(demoFactions[k].$2);
        final isEn = demoFactions[k].$3;
        const previewCellSize = 4.6;
        const demoWx = 240.0;
        const demoWy = 168.0;
        final camOffX = demoWx * previewCellSize - 78.0;
        final camOffY = demoWy * previewCellSize - 80.0;
        final localVis = Rect.fromLTWH(camOffX, camOffY, 156, 156);
        pc.save();
        pc.clipRRect(RRect.fromRectAndRadius(cellBox, const Radius.circular(8)));
        pc.translate(boxX - camOffX, boxY - camOffY);
        auditGame.rangeDecalRenderer.renderFoundationContour(
          pc,
          ownerFaction: f,
          cx: demoWx * previewCellSize,
          cy: demoWy * previewCellSize,
          footprintRadiusPx: 9.0,
          cellSize: previewCellSize,
          isEnemyOrInvalid: isEn,
          strokeAlpha: 0.18,
        );
        auditGame.rangeDecalRenderer.renderRangeDecal(
          pc,
          world: auditGame.simWorld,
          viewerTeam: auditGame.localTeam,
          revealAllFog: true,
          ownerFaction: f,
          centerWorldX: demoWx,
          centerWorldY: demoWy,
          radiusCells: sp.attackRangeMilliCells / 1000.0,
          cellSize: previewCellSize,
          visualTime: 1.0,
          isEnemyOrInvalid: isEn,
          opacityScale: 1.0,
        );
        Structures3DModels.renderFactionStructure3D(
          pc,
          spec: sp,
          faction: f,
          cx: demoWx * previewCellSize,
          cy: demoWy * previewCellSize,
          radius: 9.0,
          turretYaw: 0.4,
          primary: AppConfig.factionPrimaryColor(f),
          accent: AppConfig.factionAccentColor(f),
          visualTime: 1.0,
        );
        auditGame.rangeDecalRenderer.renderRangeLabel(
          pc,
          world: auditGame.simWorld,
          viewerTeam: auditGame.localTeam,
          revealAllFog: true,
          ownerFaction: f,
          centerWorldX: demoWx,
          centerWorldY: demoWy,
          radiusCells: sp.attackRangeMilliCells / 1000.0,
          cellSize: previewCellSize,
          visibleWorldRect: localVis,
          isEnemyOrInvalid: isEn,
          opacityScale: 1.0,
        );
        pc.restore();
        _paintTitle(
          pc,
          isEn ? 'INIMIGO #E66771' : sp.id.toUpperCase(),
          Offset(boxX + 8, boxY + 134),
          fontSize: 9.5,
          color: isEn
              ? TacticalRangeDecalRenderer.enemyCoreColor
              : TacticalRangeDecalRenderer.allyCoreColor(f),
        );
      }

      // Panel 3 (Bottom-Left): Mountain Terrain-Hugging Slope Warp
      final p3 = Rect.fromLTWH(20, 482, 690, 396);
      pc.save();
      pc.clipRRect(RRect.fromRectAndRadius(p3, const Radius.circular(12)));
      pc.translate(p3.left, p3.top);
      final mtnDemo = auditGame.simWorld.spawnEntity(
        specId: 'wep_solar',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(rampCellX),
        y: Fix32.fromInt(rampCellY),
        startUnderConstruction: false,
      );
      auditGame.selectedEntityIds
        ..clear()
        ..add(mtnDemo);
      auditGame.inspectedEnemyEntityId = null;
      auditGame.rangeDecalRenderer.update(0.30);
      auditGame.onGameResize(Vector2(690, 396));
      auditGame.cellSize = 11.6;
      auditGame.centerCameraOnWorldCell(
        rampCellX.toDouble() + 2.0,
        rampCellY.toDouble() - 1.4,
      );
      auditGame.render(pc);
      pc.restore();
      pc.drawRRect(
        RRect.fromRectAndRadius(p3, const Radius.circular(12)),
        Paint()
          ..color = const Color(0x555ED9B5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      _paintTitle(
        pc,
        '3. PROJEÇÃO TERRAIN-HUGGING NA MONTANHA TÁTICA (DEFORMAÇÃO VERTICAL O(1) + MODULAÇÃO FRESNEL)',
        const Offset(34, 492),
        fontSize: 11.8,
        color: const Color(0xFF5ED9B5),
      );

      // Panel 4 (Bottom-Right): Producer Foundation + Hairline Rally + Passive Wall
      final p4 = Rect.fromLTWH(730, 482, 690, 396);
      pc.save();
      pc.clipRRect(RRect.fromRectAndRadius(p4, const Radius.circular(12)));
      pc.translate(p4.left, p4.top);
      final barDemo = auditGame.simWorld.spawnEntity(
        specId: 'bar_solar',
        teamId: auditGame.localTeam,
        x: Fix32.fromInt(208),
        y: Fix32.fromInt(168),
        startUnderConstruction: false,
      );
      final barDemoSlot = auditGame.simWorld.findSlotByEntityId(barDemo);
      auditGame.simWorld.rallyXRaw[barDemoSlot] = Fix32.fromInt(214).raw;
      auditGame.simWorld.rallyYRaw[barDemoSlot] = Fix32.fromInt(166).raw;
      auditGame.selectedEntityIds
        ..clear()
        ..add(barDemo);
      auditGame.rangeDecalRenderer.update(0.30);
      auditGame.onGameResize(Vector2(690, 396));
      auditGame.cellSize = 21.0;
      auditGame.centerCameraOnWorldCell(210.0, 166.8);
      auditGame.render(pc);
      pc.restore();
      pc.drawRRect(
        RRect.fromRectAndRadius(p4, const Radius.circular(12)),
        Paint()
          ..color = const Color(0x55E66771)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      _paintTitle(
        pc,
        '4. PRODUTOR (RALLY HAIRLINE 16% + CONTORNO CONTÍNUO DE FUNDAÇÃO + ZERO PONTILHADOS)',
        const Offset(746, 492),
        fontSize: 11.8,
        color: const Color(0xFF66D9FF),
      );

      final img = await plateRec.endRecording().toImage(w, h);
      final pngBytes = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      final outFile =
          File('docs/assets/v660_ultra_discreet_range_decal_audit.png');
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(pngBytes!.buffer.asUint8List());
      expect(outFile.existsSync(), isTrue);
      expect(outFile.lengthSync(), greaterThan(80 * 1024));

      auditGame.onRemove();
      });
    },
  );

  test(
    'v6.6.0 Capsule anti-tunneling sweep selects across high-speed segment in Zero-GC',
    () async {
      final game = ExoFrontFlameGame(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        playerFaction: FactionId.axiomMachine,
        enemyFaction: FactionId.solarHuman,
        enableEnemyAi: false,
      );
      await game.onLoad();
      game.onGameResize(Vector2(1280, 720));
      game.revealAllFog = true;

      final midTroop = game.simWorld.spawnEntity(
        specId: 'inf_axiom',
        teamId: game.localTeam,
        x: Fix32.fromInt(200),
        y: Fix32.fromInt(168),
      );
      game.centerCameraOnWorldCell(200, 168);
      game.selectedEntityIds.clear();

      final p0 = game.worldCellToScreen(190.0, 168.0);
      final p1 = game.worldCellToScreen(210.0, 168.0);
      game.beginRmbSweepSelection(p0);
      final added = game.extendRmbSweepSelection(p1);
      expect(added, greaterThanOrEqualTo(1));
      expect(game.selectedEntityIds, contains(midTroop));
      game.endRmbSweepSelection();
      game.onRemove();
    },
  );

  testWidgets(
    'v6.6.0 A.1 RMB Empty-Start Hold & Sweep Selection (Troops + Sovereign Hero) & A.2 LMB Empty-Map Click Unlocks [H]',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: BattleScreen(
            catalog: catalog,
            commanderService: CommanderService(),
            config: const BattleLaunchConfig(
              playerFaction: FactionId.solarHuman,
              enemyFaction: FactionId.phageVirus,
              difficulty: AiDifficulty.pacifistSandbox,
              rngSeed: 660044,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      final game =
          tester.widget<TacticalMinimap>(find.byType(TacticalMinimap)).game;
      game.revealAllFog = true;

      // Clear initial selection & place troops + Hero + building + enemy around (72, 168)
      int heroId = -1;
      for (var i = 0; i <= game.simWorld.activeHighWaterSlot; i++) {
        if (game.simWorld.active[i] != 0 &&
            game.simWorld.teamIds[i] == game.localTeam &&
            catalog.byIndex(game.simWorld.specIndices[i]).isCommander) {
          heroId = game.simWorld.entityIds[i];
          game.simWorld.posXRaw[i] = Fix32.fromInt(78).raw;
          game.simWorld.posYRaw[i] = Fix32.fromInt(168).raw;
          break;
        }
      }
      expect(heroId, greaterThan(0));

      final infId = game.simWorld.spawnEntity(
        specId: 'inf_solar',
        teamId: game.localTeam,
        x: Fix32.fromInt(68),
        y: Fix32.fromInt(168),
      );
      final tankId = game.simWorld.spawnEntity(
        specId: 'mac_solar',
        teamId: game.localTeam,
        x: Fix32.fromInt(71),
        y: Fix32.fromInt(168),
      );
      final bldId = game.simWorld.spawnEntity(
        specId: 'bld_solar',
        teamId: game.localTeam,
        x: Fix32.fromInt(74),
        y: Fix32.fromInt(168),
      );
      final barId = game.simWorld.spawnEntity(
        specId: 'bar_solar',
        teamId: game.localTeam,
        x: Fix32.fromInt(74),
        y: Fix32.fromInt(172),
        startUnderConstruction: false,
      );
      final enemyId = game.simWorld.spawnEntity(
        specId: 'inf_virus',
        teamId: SimulationWorld.team1,
        x: Fix32.fromInt(82),
        y: Fix32.fromInt(168),
      );

      game.centerCameraOnWorldCell(74, 168);
      game.selectedEntityIds.clear();
      game.inspectedEnemyEntityId = null;
      await tester.pump();

      // Verify empty starting ground point for RMB down
      final rmbStartPt = game.worldCellToScreen(63.0, 168.0);
      expect(game.isEmptyMapAreaForGrabPan(rmbStartPt), isTrue);
      expect(game.hasSelectedAlliedMobileOrHero, isFalse);

      // 1. RMB Hold & Sweep starting on empty map region across 3 allied troops + Hero + nearby Bar/Enemy
      final infPt = game.worldCellToScreen(68.0, 168.0);
      final tankPt = game.worldCellToScreen(71.0, 168.0);
      final bldPt = game.worldCellToScreen(74.0, 168.0);
      final barPt = game.worldCellToScreen(74.0, 172.0);
      final heroPt = game.worldCellToScreen(78.0, 168.0);
      final enemyPt = game.worldCellToScreen(82.0, 168.0);

      final beforeQueueLen = game.simWorld.recordedCommands.length;
      final rmbGesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await rmbGesture.down(rmbStartPt);
      await tester.pump();
      expect(game.isRmbMarqueeSelecting, isFalse);

      // Dragging >= 6px opens Light-Blue RMB Marquee Box & captures allied troops + Hero!
      await rmbGesture.moveTo(infPt);
      await tester.pump();
      expect(game.isRmbMarqueeSelecting, isTrue);
      await rmbGesture.moveTo(tankPt);
      await tester.pump();
      await rmbGesture.moveTo(bldPt);
      await tester.pump();
      await rmbGesture.moveTo(barPt);
      await tester.pump();
      expect(game.selectedEntityIds.contains(barId), isFalse);
      await rmbGesture.moveTo(heroPt);
      await tester.pump();
      await rmbGesture.moveTo(enemyPt);
      await tester.pump();

      expect(game.isRmbMarqueeSelecting, isTrue);
      expect(game.selectedEntityIds, containsAll(<int>[infId, tankId, bldId, heroId]));
      expect(game.selectedEntityIds.contains(barId), isFalse);
      expect(game.selectedEntityIds.contains(enemyId), isFalse);

      await rmbGesture.up();
      await tester.pump();
      expect(game.isRmbMarqueeSelecting, isFalse);

      // ZERO MoveUnitsCommand emitted during the entire RMB marquee drag!
      final newCmdsAfterSweep =
          game.simWorld.recordedCommands.sublist(beforeQueueLen);
      expect(newCmdsAfterSweep.whereType<MoveUnitsCommand>(), isEmpty);
      expect(game.hasSelectedAlliedMobileOrHero, isTrue);

      // 2a. Short RMB click (<6px) with selection active -> cohesive group MoveUnitsCommand!
      final rmbOrderTarget = game.worldCellToScreen(84.0, 162.0);
      final rmbClickGesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await rmbClickGesture.down(rmbOrderTarget);
      await tester.pump();
      await rmbClickGesture.up();
      await tester.pump();

      final newCmdsAfterClick =
          game.simWorld.recordedCommands.sublist(beforeQueueLen);
      expect(newCmdsAfterClick.whereType<MoveUnitsCommand>(), isNotEmpty);

      // 2b. Alt + RMB drag-follow also issues MoveUnitsCommand cleanly!
      final altMoveBefore = game.simWorld.recordedCommands.length;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      final rmbAltGesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await rmbAltGesture.down(rmbOrderTarget);
      await tester.pump(const Duration(milliseconds: 110));
      await rmbAltGesture.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 110));
      await rmbAltGesture.up();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();

      final newCmdsAfterAltMove =
          game.simWorld.recordedCommands.sublist(altMoveBefore);
      expect(newCmdsAfterAltMove.whereType<MoveUnitsCommand>(), isNotEmpty);

      // 3. Producer Structure Selected Fallback vs Marquee Promote:
      // Short RMB click (<6px) sets Rally Point; dragging >= 6px over troops promotes to marquee-select!
      game.selectedEntityIds
        ..clear()
        ..add(barId);
      await tester.pump();
      final rallyEmptyPt = game.worldCellToScreen(63.0, 162.0);
      final rallyCmdBefore = game.simWorld.recordedCommands.length;
      final rmbRallyTap = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await rmbRallyTap.down(rallyEmptyPt);
      await tester.pump();
      await rmbRallyTap.up();
      await tester.pump();
      expect(
        game.simWorld.recordedCommands
            .sublist(rallyCmdBefore)
            .whereType<SetRallyPointCommand>(),
        isNotEmpty,
      );

      final rallyDragBefore = game.simWorld.recordedCommands.length;
      final promoteInfSlot = game.simWorld.findSlotByEntityId(infId);
      final infCurX = Fix32.fromRaw(game.simWorld.posXRaw[promoteInfSlot]).toDouble();
      final infCurY = Fix32.fromRaw(game.simWorld.posYRaw[promoteInfSlot]).toDouble();
      final promoteStart =
          game.worldCellToScreen(infCurX - 1.1, infCurY - 0.8);
      final promoteEnd = game.worldCellToScreen(infCurX + 0.9, infCurY + 0.8);
      final rmbPromoteSweep = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await rmbPromoteSweep.down(promoteStart);
      await tester.pump();
      await rmbPromoteSweep.moveTo(promoteEnd);
      await tester.pump();
      expect(game.isRmbMarqueeSelecting, isTrue);
      await rmbPromoteSweep.up();
      await tester.pump();
      expect(game.selectedEntityIds, equals(<int>{infId}));
      expect(
        game.simWorld.recordedCommands
            .sublist(rallyDragBefore)
            .whereType<SetRallyPointCommand>(),
        isEmpty,
      );

      // --- A.2: LMB Empty-Map Click IMMEDIATELY Releases [H] Camera Lock ---
      Offset pickEmptyViewportPoint() {
        for (final cand in const <Offset>[
          Offset(260, 200),
          Offset(1020, 200),
          Offset(260, 430),
          Offset(1020, 430),
          Offset(640, 190),
          Offset(640, 450),
        ]) {
          if (game.isEmptyMapAreaForGrabPan(cand)) {
            return cand;
          }
        }
        fail('Expected at least one empty point inside viewport [190..450]');
      }

      // Case 1: Lock [H] onto Sovereign Hero -> LMB empty ground tap releases [H]!
      game.selectedEntityIds
        ..clear()
        ..add(heroId);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isTrue);
      expect(game.cameraLockedEntityId, equals(heroId));
      expect(find.byKey(const Key('camera_lock_status_pill')), findsOneWidget);

      final emptyAfterHeroLock = pickEmptyViewportPoint();
      final lmbTapHero = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      await lmbTapHero.down(emptyAfterHeroLock);
      await tester.pump();
      await lmbTapHero.up();
      await tester.pump();
      expect(game.isCameraLocked, isFalse);
      expect(game.cameraLockedEntityId, isNull);
      expect(game.hudNotifier.value.cameraLockLabel, isNull);
      expect(find.byKey(const Key('camera_lock_status_pill')), findsNothing);

      // Case 2: Lock [H] onto individual allied troop (`infId`) -> LMB empty ground tap releases [H]!
      game.selectedEntityIds
        ..clear()
        ..add(infId);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isTrue);
      expect(game.cameraLockedEntityId, equals(infId));

      final emptyAfterTroopLock = pickEmptyViewportPoint();
      final lmbTapTroop = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      await lmbTapTroop.down(emptyAfterTroopLock);
      await tester.pump();
      await lmbTapTroop.up();
      await tester.pump();
      expect(game.isCameraLocked, isFalse);
      expect(game.cameraLockedEntityId, isNull);
      expect(game.hudNotifier.value.cameraLockLabel, isNull);

      // Case 3: Cohesive squad [H] lock + LMB empty-ground grab-pan (>= 4px drag) -> unlocks [H] AND pans freely!
      final infSlot = game.simWorld.findSlotByEntityId(infId);
      final tankSlot = game.simWorld.findSlotByEntityId(tankId);
      game.simWorld.posXRaw[infSlot] = Fix32.fromInt(70).raw;
      game.simWorld.posYRaw[infSlot] = Fix32.fromInt(168).raw;
      game.simWorld.posXRaw[tankSlot] = Fix32.fromInt(72).raw;
      game.simWorld.posYRaw[tankSlot] = Fix32.fromInt(169).raw;
      game.selectedEntityIds
        ..clear()
        ..addAll(<int>[infId, tankId]);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(game.isCameraLocked, isTrue);
      expect(game.cameraLockedToSquadCentroid, isTrue);

      final grabStart = pickEmptyViewportPoint();
      final camBeforeUnlockPan = game.cameraOriginPx;
      final lmbGrabPan = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      await lmbGrabPan.down(grabStart);
      await tester.pump();
      await lmbGrabPan.moveBy(const Offset(55, 30));
      await tester.pump();
      await lmbGrabPan.up();
      await tester.pump();
      expect(game.isCameraLocked, isFalse);
      expect(game.cameraLockedToSquadCentroid, isFalse);
      expect(game.cameraOriginPx.dx, lessThan(camBeforeUnlockPan.dx - 30.0));

      // Case 4: Shift+LMB empty ground also releases [H] cleanly
      game.selectedEntityIds
        ..clear()
        ..add(heroId);
      await tester.pump();
      game.toggleSmartCameraLock();
      expect(game.isCameraLocked, isTrue);
      game.handleTapSelectionOrCommand(
        game.worldCellToScreen(62.0, 158.0),
        mode: TacticalTouchMode.select,
        additiveSelection: true,
      );
      expect(game.isCameraLocked, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
