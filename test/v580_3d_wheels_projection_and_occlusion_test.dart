import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';

Future<void> _loadFontsForPlate() async {
  Future<void> tryLoad(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final bytes = await f.readAsBytes();
    final loader = FontLoader(family)
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await tryLoad('Orbitron', 'assets/fonts/Orbitron-Bold.ttf');
  await tryLoad('Rajdhani', 'assets/fonts/Rajdhani-Bold.ttf');
  await tryLoad('JetBrainsMono', 'assets/fonts/JetBrainsMono-Bold.ttf');
}

void _drawPlateText(
  Canvas canvas,
  String text,
  Offset offset, {
  double fontSize = 13,
  Color color = Colors.white,
  bool bold = false,
  double maxWidth = 600,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Rajdhani',
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  tp.paint(canvas, offset);
}

Future<({int minX, int maxX, int minY, int maxY, int opaqueCount})> _measureUnitRgbaBounds(
  GameObjectSpec spec, {
  required double yaw,
  double radius = 34.0,
  double wheelPhase = 0.45,
}) async {
  const size = 160;
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 160, 160));
  Units3DModels.renderUnitOrWeapon3D(
    canvas,
    spec: spec,
    faction: spec.faction,
    cx: size * 0.5,
    cy: size * 0.58,
    radius: radius,
    yaw: yaw,
    turretYaw: yaw,
    primary: AppConfig.factionPrimaryColor(spec.faction),
    accent: AppConfig.factionAccentColor(spec.faction),
    visualTime: 0.4,
    isMoving: true,
    drawGroundShadow: false,
    wheelPhase: wheelPhase,
  );
  final img = await rec.endRecording().toImage(size, size);
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  final bytes = bd!.buffer.asUint8List();
  var minX = size;
  var maxX = -1;
  var minY = size;
  var maxY = -1;
  var count = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      // Threshold >= 220 excludes translucent ground shadows and measures exact solid hull + 3D tire pixels
      final a = bytes[(y * size + x) * 4 + 3];
      if (a >= 220) {
        count++;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  img.dispose();
  return (minX: minX, maxX: maxX, minY: minY, maxY: maxY, opaqueCount: count);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GameCatalog catalog;

  setUpAll(() async {
    catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
    await _loadFontsForPlate();
  });

  test('v5.8.0 Locomotion Census: exact 7 wheeled + 3 tracked units, zero legged/wolf misclassifications', () {
    expect(catalog.schemaVersion, equals('6.8.0'));
    expect(catalog.checksumHex, equals('adc7834c'));
    expect(catalog.objects.length, equals(149));

    // Non-wheeled legged units MUST NOT get truck wheels or tank tracks!
    expect(catalog.byId('mnt_cyborg').hasRotatingWheels, isFalse);
    expect(catalog.byId('mnt_cyborg').leavesGroundWheelTrail, isFalse);
    expect(catalog.byId('mnt_cyborg').wheelAxleCount, equals(0));
    expect(catalog.byId('mac_cyborg').hasTankTreads, isFalse);
    expect(catalog.byId('mac_cyborg').hasRotatingWheels, isFalse);
    expect(catalog.byId('mac_axiom').hasTankTreads, isFalse);
    expect(catalog.byId('mac_alien').hasRotatingWheels, isFalse);
    expect(catalog.byId('mac_gaia').hasRotatingWheels, isFalse);

    // Exact 7 wheeled troops + exact axle counts (3=6x6, 4=8x8, 2=4x4 gyro)
    final expectedWheeled = <String, int>{
      'bld_solar': 3,
      'veh_solar': 3,
      'bld_cyborg': 4,
      'veh_cyborg': 4,
      'veh_alien': 2,
      'veh_gaia': 3,
      'veh_virus': 3,
    };
    for (final entry in expectedWheeled.entries) {
      final spec = catalog.byId(entry.key);
      expect(spec.hasRotatingWheels, isTrue, reason: '${entry.key} must have rotating 3D wheels');
      expect(spec.hasTankTreads, isFalse, reason: '${entry.key} is wheeled, not tracked');
      expect(spec.wheelAxleCount, equals(entry.value), reason: '${entry.key} axle count mismatch');
      expect(spec.leavesGroundWheelTrail, isTrue);
    }

    // Exact 3 tracked siege tanks
    for (final id in const <String>['mac_solar', 'veh_axiom', 'mac_virus']) {
      final spec = catalog.byId(id);
      expect(spec.hasTankTreads, isTrue, reason: '$id must have 3D caterpillar tracks');
      expect(spec.hasRotatingWheels, isFalse);
      expect(spec.leavesGroundWheelTrail, isTrue);
    }
  });

  test('v5.8.0 RGBA 360° Front/Rear Foreshortening Audit: zero pancake wheel ears at 90° South & 270° North', () async {
    const r = 34.0;
    for (final id in const <String>['bld_solar', 'bld_cyborg', 'veh_solar', 'veh_cyborg']) {
      final spec = catalog.byId(id);
      final east = await _measureUnitRgbaBounds(spec, yaw: 0.0, radius: r);
      final south = await _measureUnitRgbaBounds(spec, yaw: math.pi * 0.5, radius: r);
      final north = await _measureUnitRgbaBounds(spec, yaw: math.pi * 1.5, radius: r);

      final eastW = east.maxX - east.minX;
      final southW = south.maxX - south.minX;
      final northW = north.maxX - north.minX;

      expect(east.opaqueCount, greaterThan(450), reason: '$id East profile must render cleanly');
      expect(south.opaqueCount, greaterThan(450), reason: '$id South front view must render cleanly');
      expect(north.opaqueCount, greaterThan(450), reason: '$id North rear view must render cleanly');

      // In front (90°) and rear (270°) views, true 3D cylindrical wheels tucked inside the fenders MUST be
      // substantially narrower horizontally than the truck's side profile (0° East), never protruding out like flat circles!
      expect(
        southW,
        lessThan(eastW * 0.88),
        reason: '$id South 90° width ($southW px) must be narrower than East 0° length ($eastW px) — no protruding flat circles!',
      );
      expect(
        northW,
        lessThan(eastW * 0.88),
        reason: '$id North 270° width ($northW px) must be narrower than East 0° length ($eastW px) — no protruding flat circles!',
      );
      // Max half-width from center (x=80) must stay tightly inside fender + embedded tire (`<= 1.02 * r`)
      final southHalfMax = math.max((80 - south.minX).abs(), (south.maxX - 80).abs());
      expect(
        southHalfMax,
        lessThanOrEqualTo((r * 1.02).ceil()),
        reason: '$id South 90° half-width ($southHalfMax px) exceeded embedded fender envelope',
      );
      if (id == 'veh_solar' || id == 'veh_cyborg') {
        final leftSpan = (80 - south.minX).abs();
        final rightSpan = (south.maxX - 80).abs();
        expect(
          (leftSpan - rightSpan).abs(),
          lessThanOrEqualTo(3),
          reason: '$id South 90° front view must be mirror-symmetrical (left=$leftSpan, right=$rightSpan)',
        );
      }
    }
  });

  test('Generate official v5.8.0 360° 8-Direction Wheel & Track Engineering Turnaround Plate (docs/assets/)', () async {
    const plateW = 1480;
    const plateH = 980;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1480, 980));

    // Tactical dark blueprint slate background + subtle grid
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1480, 980),
      Paint()..color = const Color(0xFF07111D),
    );
    final gridPaint = Paint()
      ..color = const Color(0x1400E5FF)
      ..strokeWidth = 1.0;
    for (var gx = 0.0; gx < plateW; gx += 40) {
      canvas.drawLine(Offset(gx, 0), Offset(gx, plateH.toDouble()), gridPaint);
    }
    for (var gy = 0.0; gy < plateH; gy += 40) {
      canvas.drawLine(Offset(0, gy), Offset(plateW.toDouble(), gy), gridPaint);
    }

    _drawPlateText(
      canvas,
      'TERRAVEIN 3021 (v5.8.0+36) — 3D CYLINDRICAL WHEEL PROJECTION & 3-PASS PAINTER OCCLUSION (360° TURNAROUND)',
      const Offset(28, 18),
      fontSize: 21,
      bold: true,
      color: const Color(0xFF00E5FF),
      maxWidth: 1420,
    );
    _drawPlateText(
      canvas,
      'Pass 1: Far-Side Wheels (occluded) -> Pass 2: Chassis & Recessed Wheel Wells -> Pass 3: Near-Side Extruded 3D Cylinders (0°..315°) • Zero 2D Flat Circles • Zero Duplicate Layers',
      const Offset(28, 46),
      fontSize: 13.5,
      color: const Color(0xFF94A3B8),
      maxWidth: 1420,
    );

    const dirLabels = <String>[
      '0° LESTE',
      '45° SUDESTE',
      '90° SUL (FRENTE)',
      '135° SUDOESTE',
      '180° OESTE',
      '225° NOROESTE',
      '270° NORTE (COSTAS)',
      '315° NORDESTE',
    ];

    void drawTurnaroundStrip(String title, String specId, double topY) {
      final spec = catalog.byId(specId);
      final primary = AppConfig.factionPrimaryColor(spec.faction);
      final accent = AppConfig.factionAccentColor(spec.faction);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(24, topY, 1432, 188), const Radius.circular(12)),
        Paint()..color = const Color(0xCC0B1828),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(24, topY, 1432, 188), const Radius.circular(12)),
        Paint()
          ..color = primary.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      _drawPlateText(
        canvas,
        '$title  [${spec.id}]',
        Offset(40, topY + 10),
        fontSize: 14.5,
        bold: true,
        color: primary,
        maxWidth: 900,
      );

          for (var k = 0; k < 8; k++) {
        final yaw = k * (math.pi * 0.25);
        final cx = 114.0 + k * 176.0;
        final cy = topY + 120.0;
        _drawPlateText(
          canvas,
          dirLabels[k],
          Offset(cx - 54, topY + 36),
          fontSize: 11.0,
          bold: true,
          color: const Color(0xFFFACC15),
          maxWidth: 130,
        );
        Units3DModels.renderUnitOrWeapon3D(
          canvas,
          spec: spec,
          faction: spec.faction,
          cx: cx,
          cy: cy,
          radius: 34.0,
          yaw: yaw,
          turretYaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: 0.5,
          isMoving: true,
          wheelPhase: k * 0.65,
        );
      }
    }

    // Row 1: bld_solar 6x6 full 8-direction turnaround (exact comparison to engineering spec sheet!)
    drawTurnaroundStrip('1. ENGENHEIRO SINÁPTICO LÚMEN-4 (6×6 • 3 EIXOS / 6 RODAS 3D)', 'bld_solar', 82);

    // Row 2: bld_cyborg 8x8 full 8-direction turnaround
    drawTurnaroundStrip('2. TECNO-FORJADOR VULCANO-7 (8×8 • 4 EIXOS / 8 RODAS 3D)', 'bld_cyborg', 288);

    // Row 3 & 4: All 8 remaining wheeled & tracked units (3/4 diagonal 45° + Front 90° pair each!)
    _drawPlateText(
      canvas,
      '3. CENSO INTEGRAL DAS DEMAIS 8 TROPAS RODADAS & LAGARTAS (PERFIL DIAGONAL 45° + FRENTE 90° SUL)',
      const Offset(28, 496),
      fontSize: 15.0,
      bold: true,
      color: const Color(0xFF00E5FF),
      maxWidth: 1400,
    );

    const galleryIds = <String>[
      'veh_solar',
      'veh_cyborg',
      'veh_alien',
      'veh_gaia',
      'veh_virus',
      'veh_axiom',
      'mac_solar',
      'mac_virus',
    ];
      for (var i = 0; i < galleryIds.length; i++) {
      final spec = catalog.byId(galleryIds[i]);
      final primary = AppConfig.factionPrimaryColor(spec.faction);
      final accent = AppConfig.factionAccentColor(spec.faction);
      final col = i % 4;
      final row = i ~/ 4;
      final bx = 24.0 + col * 362.0;
      final by = 526.0 + row * 218.0;

      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, 346, 202), const Radius.circular(11)),
        Paint()..color = const Color(0xCC0B1828),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, 346, 202), const Radius.circular(11)),
        Paint()
          ..color = primary.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      final modeLabel = spec.hasTankTreads
          ? 'LAGARTAS 3D'
          : '${spec.wheelAxleCount * 2} RODAS 3D (${spec.wheelAxleCount} EIXOS)';
      _drawPlateText(
        canvas,
        spec.name,
        Offset(bx + 12, by + 10),
        fontSize: 13.0,
        bold: true,
        color: primary,
        maxWidth: 324,
      );
      _drawPlateText(
        canvas,
        '${spec.id} • $modeLabel',
        Offset(bx + 12, by + 28),
        fontSize: 10.8,
        color: const Color(0xFFCBD5E1),
        maxWidth: 324,
      );

      // Left slot: 45° Southeast diagonal
      _drawPlateText(canvas, '45° SE', Offset(bx + 68, by + 50), fontSize: 10.5, color: const Color(0xFFFACC15));
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: bx + 98,
        cy: by + 132,
        radius: 34.0,
        yaw: math.pi * 0.25,
        turretYaw: math.pi * 0.18,
        primary: primary,
        accent: accent,
        visualTime: 0.6,
        isMoving: true,
        wheelPhase: 0.7,
      );

      // Right slot: 90° South front view (proving zero protruding flat circle ears!)
      _drawPlateText(canvas, '90° FRENTE', Offset(bx + 216, by + 50), fontSize: 10.5, color: const Color(0xFFFACC15));
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: bx + 250,
        cy: by + 132,
        radius: 34.0,
        yaw: math.pi * 0.5,
        turretYaw: math.pi * 0.5,
        primary: primary,
        accent: accent,
        visualTime: 0.6,
        isMoving: true,
        wheelPhase: 1.2,
      );
    }

    final img = await rec.endRecording().toImage(plateW, plateH);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();

    final outFile = File('docs/assets/wheeled_troops_360_turnaround_v580.png');
    outFile.parent.createSync(recursive: true);
    outFile.writeAsBytesSync(png!.buffer.asUint8List());
    expect(outFile.existsSync(), isTrue);
    expect(outFile.lengthSync(), greaterThan(30000));
  });
}
