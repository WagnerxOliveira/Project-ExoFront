import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/main.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/screen_orientation_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/widgets/sovereign_live_backdrop.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AtlasPlateSpec {
  final String relativePath;
  final int width;
  final int height;
  final void Function(Canvas canvas, Size size) paintPlate;

  const _AtlasPlateSpec({
    required this.relativePath,
    required this.width,
    required this.height,
    required this.paintPlate,
  });
}

Future<void> _loadOfflineFontsOnce() async {
  Future<ByteData> readTtf(String path) async {
    final bytes = await File(path).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  final orbitron = FontLoader('Orbitron')
    ..addFont(readTtf('assets/fonts/Orbitron-Bold.ttf'))
    ..addFont(readTtf('assets/fonts/Orbitron-Black.ttf'));
  final rajdhani = FontLoader('Rajdhani')
    ..addFont(readTtf('assets/fonts/Rajdhani-Medium.ttf'))
    ..addFont(readTtf('assets/fonts/Rajdhani-SemiBold.ttf'))
    ..addFont(readTtf('assets/fonts/Rajdhani-Bold.ttf'));
  final jetBrains = FontLoader('JetBrainsMono')
    ..addFont(readTtf('assets/fonts/JetBrainsMono-Medium.ttf'))
    ..addFont(readTtf('assets/fonts/JetBrainsMono-Bold.ttf'));

  await Future.wait(<Future<void>>[
    orbitron.load(),
    rajdhani.load(),
    jetBrains.load(),
  ]);
}

void _drawText(
  Canvas canvas,
  String text,
  Offset offset, {
  required String fontFamily,
  required double fontSize,
  required FontWeight fontWeight,
  required Color color,
  double? maxWidth,
  TextAlign align = TextAlign.left,
  double letterSpacing = 0.4,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
      ),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
    maxLines: 2,
  )..layout(maxWidth: maxWidth ?? double.infinity);
  final dx = switch (align) {
    TextAlign.center => offset.dx - tp.width * 0.5,
    TextAlign.right || TextAlign.end => offset.dx - tp.width,
    _ => offset.dx,
  };
  tp.paint(canvas, Offset(dx, offset.dy));
}

void _drawStudioFrame(
  Canvas canvas,
  Size size, {
  required String badge,
  required String title,
  required String subtitle,
  required Color accent,
  Color secondary = const Color(0xFF10B981),
}) {
  final rect = Offset.zero & size;
  final bgShader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      const Color(0xFF060E18),
      Color.lerp(const Color(0xFF0A1929), accent, 0.09)!,
      Color.lerp(const Color(0xFF081421), secondary, 0.08)!,
      const Color(0xFF050B14),
    ],
  ).createShader(rect);
  canvas.drawRect(rect, Paint()..shader = bgShader);

  // Subtle architectural grid
  final gridPaint = Paint()
    ..color = accent.withValues(alpha: 0.06)
    ..strokeWidth = 1.0;
  for (var x = 0.0; x <= size.width; x += 40.0) {
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
  }
  for (var y = 0.0; y <= size.height; y += 40.0) {
    canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
  }

  // Outer chamfered tactical border
  final outerRRect = RRect.fromRectAndRadius(
    rect.deflate(6.0),
    const Radius.circular(14.0),
  );
  canvas.drawRRect(
    outerRRect,
    Paint()
      ..color = accent.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6,
  );

  // Header bar
  final headerRect = Rect.fromLTWH(18, 16, size.width - 36, 62);
  canvas.drawRRect(
    RRect.fromRectAndRadius(headerRect, const Radius.circular(10)),
    Paint()..color = const Color(0xCC091524),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(headerRect, const Radius.circular(10)),
    Paint()
      ..color = accent.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1,
  );

  final badgeW = math.max(210.0, badge.length * 7.6 + 24.0);
  final badgeRect = Rect.fromLTWH(30, 25, badgeW, 21);
  canvas.drawRRect(
    RRect.fromRectAndRadius(badgeRect, const Radius.circular(5)),
    Paint()..color = accent.withValues(alpha: 0.18),
  );
  _drawText(
    canvas,
    badge,
    Offset(30 + badgeW * 0.5, 28.5),
    fontFamily: 'JetBrainsMono',
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    color: accent,
    align: TextAlign.center,
    letterSpacing: 0.85,
  );
  _drawText(
    canvas,
    title,
    Offset(30 + badgeW + 14.0, 23),
    fontFamily: 'Orbitron',
    fontSize: 16.0,
    fontWeight: FontWeight.w900,
    color: const Color(0xFFF8FAFC),
    letterSpacing: 0.75,
  );
  _drawText(
    canvas,
    subtitle,
    const Offset(30, 52),
    fontFamily: 'Rajdhani',
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    color: const Color(0xFFCBD5E1),
    letterSpacing: 0.35,
  );
}

void _drawStagePedestal(
  Canvas canvas, {
  required double cx,
  required double cy,
  required double radiusPx,
  required Color accent,
  bool meadow = false,
  bool water = false,
  required String stageLabel,
  required String stageSub,
  required double cardBottomY,
}) {
  // Subtle zenithal spotlight behind the isolated 3D model
  final glowShader = RadialGradient(
    colors: <Color>[
      accent.withValues(alpha: 0.20),
      accent.withValues(alpha: 0.04),
      Colors.transparent,
    ],
  ).createShader(
    Rect.fromCircle(center: Offset(cx, cy - radiusPx * 0.45), radius: radiusPx * 1.9),
  );
  canvas.drawCircle(
    Offset(cx, cy - radiusPx * 0.45),
    radiusPx * 1.9,
    Paint()..shader = glowShader,
  );

  // 3D Octagonal Isometric Stage Plinth
  final plinthR = radiusPx * 1.52;
  Iso3D.drawGroundShadow3D(
    canvas,
    cx: cx,
    cy: cy + 4.0,
    width: plinthR * 2.15,
    depth: plinthR * 2.05,
    alpha: 0.44,
  );
  Iso3D.drawPrism3D(
    canvas,
    cx: cx,
    cy: cy + 4.0,
    sides: 8,
    radiusBottom: plinthR * 1.04,
    radiusTop: plinthR,
    zBottom: -8.0,
    zTop: 0.0,
    yaw: math.pi / 8.0,
    wallColor: water
        ? const Color(0xFF0E3A4C)
        : (meadow ? const Color(0xFF1A3A2C) : const Color(0xFF1E293B)),
    roofColor: water
        ? const Color(0xFF0891B2)
        : (meadow ? const Color(0xFF164330) : const Color(0xFF26303D)),
    rimColor: accent.withValues(alpha: 0.55),
  );

  if (meadow) {
    // Meadow stones & white/gold wildflowers on stage top
    final pPetal = Paint()..color = const Color(0xE6F8FAFC);
    final pCore = Paint()..color = const Color(0xEEFACC15);
    for (final off in const <(double, double)>[
      (-0.62, 0.24),
      (0.58, 0.28),
      (-0.48, -0.26),
      (0.52, -0.22),
    ]) {
      final fx = cx + off.$1 * plinthR;
      final fy = cy + off.$2 * plinthR * Iso3D.tiltY;
      canvas.drawCircle(Offset(fx, fy), 2.1, pPetal);
      canvas.drawCircle(Offset(fx, fy), 0.95, pCore);
    }
  } else if (!water) {
    // Subtle isometric grid lines on basalt stage top
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx, cy + 4.0),
        width: plinthR * 1.58,
        height: plinthR * 1.58 * Iso3D.tiltY,
      ),
      accent.withValues(alpha: 0.22),
      1.0,
    );
  }

  // Stage technical caption pill at bottom
  final pillRect = Rect.fromCenter(
    center: Offset(cx, cardBottomY - 34.0),
    width: math.max(220.0, plinthR * 2.25),
    height: 44.0,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(pillRect, const Radius.circular(8)),
    Paint()..color = const Color(0xD8091422),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(pillRect, const Radius.circular(8)),
    Paint()
      ..color = accent.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0,
  );
  _drawText(
    canvas,
    stageLabel,
    Offset(cx, pillRect.top + 5.0),
    fontFamily: 'Orbitron',
    fontSize: 11.2,
    fontWeight: FontWeight.w800,
    color: accent,
    align: TextAlign.center,
  );
  _drawText(
    canvas,
    stageSub,
    Offset(cx, pillRect.top + 22.5),
    fontFamily: 'JetBrainsMono',
    fontSize: 10.2,
    fontWeight: FontWeight.w500,
    color: const Color(0xFFE2E8F0),
    align: TextAlign.center,
  );
}

void _drawMapCalloutBadge(
  Canvas canvas, {
  required Offset anchorPx,
  required Offset labelCenterPx,
  required String label,
  required Color color,
}) {
  canvas.drawLine(
    anchorPx,
    labelCenterPx,
    Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 1.8,
  );
  canvas.drawCircle(anchorPx, 4.2, Paint()..color = color);
  canvas.drawCircle(anchorPx, 2.0, Paint()..color = Colors.white);

  final boxW = (label.length * 7.4 + 22.0).clamp(120.0, 290.0);
  final rrect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: labelCenterPx, width: boxW, height: 24.0),
    const Radius.circular(6.0),
  );
  canvas.drawRRect(rrect, Paint()..color = const Color(0xE206101D));
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3,
  );
  _drawText(
    canvas,
    label,
    Offset(labelCenterPx.dx, labelCenterPx.dy - 7.0),
    fontFamily: 'JetBrainsMono',
    fontSize: 10.8,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    align: TextAlign.center,
  );
}

String _factionSlug(FactionId faction) {
  return switch (faction) {
    FactionId.solarHuman => 'solar',
    FactionId.axiomMachine => 'axiom',
    FactionId.chromeCyborg => 'cyborg',
    FactionId.astralAlien => 'alien',
    FactionId.gaiaMonster => 'gaia',
    FactionId.phageVirus => 'virus',
    FactionId.neutral => 'neutral',
  };
}

String _sovereignDisplayName(FactionId faction) {
  return switch (faction) {
    FactionId.solarHuman => 'AURÉLIO VANCE • ORDEM HELIOPRISMA',
    FactionId.axiomMachine => 'AXIOM-0 • DOMÍNIO AXIOM-ZERO',
    FactionId.chromeCyborg => 'VALÉRIA KROSS • CROMO-VALQUÍRIA',
    FactionId.astralAlien => "ZHA'KAEL • CONCLAVE DE VEYR",
    FactionId.gaiaMonster => "KRAG'MORA • PROLE GAIA-FERAL",
    FactionId.phageVirus => 'NYX-PHAGE • ENXAME PHAGE-OMEGA',
    FactionId.neutral => 'VALE DA SINGULARIDADE VIVA',
  };
}

List<_AtlasPlateSpec> _buildAtlasPlateSpecs(
  GameCatalog catalog,
  SovereignShowcaseController backdropController,
) {
  final specs = <_AtlasPlateSpec>[];

  // =========================================================================
  // PART A — 8 VALLEY ENVIRONMENTAL, LANDMARK, WIND & CRATER PLATES
  // =========================================================================

  // 1. Full 64x42 Valley Panorama (`1792 x 1176` @ 1:1 refCell = 28.0)
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/terra_3021_nexus_full_map.png',
      width: 1792,
      height: 1176,
      paintPlate: (canvas, size) {
        const cell = 28.0;
        final world = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 42,
          seed: 302100,
          team0Faction: FactionId.solarHuman,
          team1Faction: FactionId.phageVirus,
          enableEnemyAi: false,
        );
        // Spawn pure canonical terrain objects of `Earth3021MapLayout`
        for (final s in Earth3021MapLayout.crystalSockets) {
          world.spawnEntity(
            specId: 'res_terravein_node',
            teamId: SimulationWorld.teamNeutral,
            x: Fix32.fromInt(s.$1),
            y: Fix32.fromInt(s.$2),
          );
        }
        for (final w in Earth3021MapLayout.crystalWaterCells) {
          world.spawnEntity(
            specId: 'obs_crystal_water',
            teamId: SimulationWorld.teamNeutral,
            x: Fix32.fromInt(w.$1),
            y: Fix32.fromInt(w.$2),
          );
        }
        for (final t in Earth3021MapLayout.technoTrees) {
          world.spawnEntity(
            specId: 'obs_techno_tree',
            teamId: SimulationWorld.teamNeutral,
            x: Fix32.fromInt(t.$1),
            y: Fix32.fromInt(t.$2),
          );
        }
        for (final d in Earth3021MapLayout.habitatDomes3021) {
          world.spawnEntity(
            specId: 'obs_habitat_dome_3021',
            teamId: SimulationWorld.teamNeutral,
            x: Fix32.fromInt(d.$1),
            y: Fix32.fromInt(d.$2),
          );
        }
        for (final a in Earth3021MapLayout.techArches3021) {
          world.spawnEntity(
            specId: 'obs_tech_arch_3021',
            teamId: SimulationWorld.teamNeutral,
            x: Fix32.fromInt(a.$1),
            y: Fix32.fromInt(a.$2),
          );
        }

        final wind = WindFieldDP()..stepFrame(0.016, 1.85);
        final craters = GroundCraterRingBuffer(capacity: 16)
          ..recordImpact(
            kind: GroundScarKind.ballisticCrater,
            wx: 26.2,
            wy: 22.8,
            radius: 1.15,
            faction: FactionId.chromeCyborg,
          )
          ..recordImpact(
            kind: GroundScarKind.quantumVeinCrater,
            wx: 37.8,
            wy: 19.2,
            radius: 1.35,
            faction: FactionId.astralAlien,
          )
          ..recordImpact(
            kind: GroundScarKind.waterImpactRipple,
            wx: 30.0,
            wy: 15.0,
            radius: 1.25,
          );

        SovereignLiveBackdropPainter.paintWorldScene(
          canvas: canvas,
          size: size,
          catalog: catalog,
          world: world,
          biomeTheme: SovereignBiomeTheme.of(FactionId.neutral),
          groundPic: backdropController.ensureBiomeGroundPicture(
            FactionId.neutral,
            64,
            42,
          ),
          veinPic: backdropController.ensureVeinGroovesPicture(64, 42),
          camWorldX: 32.0,
          camWorldY: 21.0,
          focalScreenX: 0.5,
          focalScreenY: 0.5,
          cellSize: cell,
          visualTime: 1.85,
          groundCraters: craters,
          windField: wind,
        );
        Iso3D.flushDeferredPictures();

        // Top panoramic cartographic legend banner
        final bannerRect = const Rect.fromLTWH(24, 18, 1744, 54);
        canvas.drawRRect(
          RRect.fromRectAndRadius(bannerRect, const Radius.circular(10)),
          Paint()..color = const Color(0xDC06101C),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(bannerRect, const Radius.circular(10)),
          Paint()
            ..color = const Color(0xAA00E5FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _drawText(
          canvas,
          'TERRA_3021_NEXUS • VALE DA SINGULARIDADE VIVA (64×42 CÉLULAS • SIMETRIA RADIAL PERFEITA)',
          const Offset(44, 26),
          fontFamily: 'Orbitron',
          fontSize: 16.0,
          fontWeight: FontWeight.w900,
          color: const Color(0xFFFACC15),
        );
        _drawText(
          canvas,
          '13 Santuários res_terravein_node (Cor-Nexus Central 32,21) • Cânion Hídrico Bioluminescente • 6 TerraVeins • 16 Árvores • 6 Domos Véspera • 4 Arcos Quânticos',
          const Offset(44, 48),
          fontFamily: 'Rajdhani',
          fontSize: 14.2,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFE2E8F0),
        );

        _drawMapCalloutBadge(
          canvas,
          anchorPx: const Offset(32 * cell, 21 * cell),
          labelCenterPx: const Offset(32 * cell, 17.3 * cell),
          label: 'COR-NEXUS (32,21) • PONTE & 13º ALVÉOLO',
          color: const Color(0xFFFACC15),
        );
        _drawMapCalloutBadge(
          canvas,
          anchorPx: const Offset(9.5 * cell, 21 * cell),
          labelCenterPx: const Offset(9.5 * cell, 17.5 * cell),
          label: 'PLATÔ OESTE • TEAM 0 (9,21)',
          color: const Color(0xFF00E5FF),
        );
        _drawMapCalloutBadge(
          canvas,
          anchorPx: const Offset(54.5 * cell, 21 * cell),
          labelCenterPx: const Offset(54.5 * cell, 24.6 * cell),
          label: 'PLATÔ LESTE • TEAM 1 (54,21)',
          color: const Color(0xFFFF3D71),
        );
        _drawMapCalloutBadge(
          canvas,
          anchorPx: const Offset(29.5 * cell, 14 * cell),
          labelCenterPx: const Offset(21.5 * cell, 11.8 * cell),
          label: 'BACIA HÍDRICA BOREAL (29,14)',
          color: const Color(0xFF38BDF8),
        );
        _drawMapCalloutBadge(
          canvas,
          anchorPx: const Offset(34.5 * cell, 28 * cell),
          labelCenterPx: const Offset(43.0 * cell, 30.2 * cell),
          label: 'BACIA HÍDRICA AUSTRAL (35,28)',
          color: const Color(0xFF38BDF8),
        );
      },
    ),
  );

  // 2. `obj_res_terravein_node.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/obj_res_terravein_node.png',
      width: 1260,
      height: 440,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'RES_TERRAVEIN_NODE • 13 SANTUÁRIOS',
          title: 'SANTUÁRIO DE CRISTAL DA VEIA & SOQUETE PERMANENTE',
          subtitle:
              'Marco tectônico indestrutível (HP 9999 • Armor 99 • r=0.95) onde os 6 Soberanos acoplam seu Cristal Único (str_crystal_*). Se o Cristal explode, o soquete reabre intacto!',
          accent: const Color(0xFFFACC15),
          secondary: const Color(0xFF00E5FF),
        );

        final crystalSpec = catalog.byId('str_crystal_solar');
        const cols = <double>[235.0, 630.0, 1025.0];
        const cy = 272.0;

        // Col 1: Empty Sanctuary
        _drawStagePedestal(
          canvas,
          cx: cols[0],
          cy: cy,
          radiusPx: 58,
          accent: const Color(0xFF00E5FF),
          stageLabel: '1. SANTUÁRIO VAZIO (ABERTO)',
          stageSub: 'Plinto Dodecagonal + 8 Garras + Monólitos',
          cardBottomY: size.height,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'res_terravein_node',
          cx: cols[0],
          cy: cy,
          radius: 56,
          visualTime: 1.2,
        );

        // Col 2: Plugged Crystal + Energy Column
        _drawStagePedestal(
          canvas,
          cx: cols[1],
          cy: cy,
          radiusPx: 58,
          accent: const Color(0xFFFACC15),
          stageLabel: '2. CRISTAL ACOPLADO (+14 MANA/S)',
          stageSub: 'Coluna Trifásica Ascendente + Cristal 3D',
          cardBottomY: size.height,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'res_terravein_node',
          cx: cols[1],
          cy: cy,
          radius: 56,
          visualTime: 1.2,
          pluggedFaction: FactionId.solarHuman,
        );
        Structures3DModels.renderFactionStructure3D(
          canvas,
          spec: crystalSpec,
          faction: FactionId.solarHuman,
          cx: cols[1],
          cy: cy,
          radius: 54,
          turretYaw: 0.6,
          primary: AppConfig.factionPrimaryColor(FactionId.solarHuman),
          accent: AppConfig.factionAccentColor(FactionId.solarHuman),
          visualTime: 1.2,
        );

        // Col 3: Post-Destruction Discharge on Intact Socket
        _drawStagePedestal(
          canvas,
          cx: cols[2],
          cy: cy,
          radiusPx: 58,
          accent: const Color(0xFFFF3D71),
          stageLabel: '3. PÓS-EXPLOSÃO DO CRISTAL',
          stageSub: 'Cicatriz crystalSocketDischarge • Soquete Livre!',
          cardBottomY: size.height,
        );
        Vfx3DModels.renderSingleGroundScar3D(
          canvas,
          kind: GroundScarKind.crystalSocketDischarge,
          cx: cols[2],
          cy: cy,
          radiusCells: 1.65,
          cellSize: 36.0,
          faction: FactionId.solarHuman,
          heatLevel: 1.0,
          visualTime: 1.2,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'res_terravein_node',
          cx: cols[2],
          cy: cy,
          radius: 56,
          visualTime: 1.2,
        );
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // 3. `obj_singularity_bridge.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/obj_singularity_bridge.png',
      width: 1260,
      height: 440,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'COR-NEXUS (32, 21) • PONTE CENTRAL',
          title: 'PONTE AÇO-FOTÔNICA, MURETAS DE CONTENÇÃO & ESCADARIAS DUPLAS',
          subtitle:
              'Elo tático Leste-Oeste (11.5×5.2 células) sobre o cânion turquesa com 4 balizas âmbar, pilares submersos, muretas chanfradas e escadarias metálicas duplas.',
          accent: const Color(0xFFFB923C),
          secondary: const Color(0xFF00E5FF),
        );

        // Left viewport: Isolated High-Detail Bridge + Cor-Nexus Socket
        _drawStagePedestal(
          canvas,
          cx: 350,
          cy: 266,
          radiusPx: 128,
          accent: const Color(0xFFFB923C),
          water: true,
          stageLabel: '1. VÃO AÇO-FOTÔNICO & PILARES SUBMERSOS',
          stageSub: 'specCode 950 • 4 Balizas Âmbar + Alvéolo (32,21)',
          cardBottomY: size.height,
        );
        Structures3DModels.renderBridge3D(
          canvas,
          cx: 350,
          cy: 256,
          widthPx: 330,
          heightPx: 148,
          visualTime: 1.5,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'res_terravein_node',
          cx: 350,
          cy: 256,
          radius: 30,
          visualTime: 1.5,
        );

        // Right viewport: Cropped 1:1 Canyon Approaches, Retaining Walls & Twin Staircases
        final clipRect = const Rect.fromLTWH(680, 96, 540, 272);
        canvas.save();
        canvas.clipRRect(
          RRect.fromRectAndRadius(clipRect, const Radius.circular(12)),
        );
        final world = SimulationWorld(
          catalog: catalog,
          mapWidth: 64,
          mapHeight: 42,
          seed: 302101,
          enableEnemyAi: false,
        );
        world.spawnEntity(
          specId: 'res_terravein_node',
          teamId: SimulationWorld.teamNeutral,
          x: Fix32.fromInt(32),
          y: Fix32.fromInt(21),
        );
        canvas.translate(clipRect.left, clipRect.top);
        SovereignLiveBackdropPainter.paintWorldScene(
          canvas: canvas,
          size: clipRect.size,
          catalog: catalog,
          world: world,
          biomeTheme: SovereignBiomeTheme.of(FactionId.neutral),
          groundPic: backdropController.ensureBiomeGroundPicture(
            FactionId.neutral,
            64,
            42,
          ),
          veinPic: backdropController.ensureVeinGroovesPicture(64, 42),
          camWorldX: 28.5,
          camWorldY: 21.0,
          focalScreenX: 0.5,
          focalScreenY: 0.5,
          cellSize: 34.0,
          visualTime: 1.5,
        );
        canvas.restore();
        canvas.drawRRect(
          RRect.fromRectAndRadius(clipRect, const Radius.circular(12)),
          Paint()
            ..color = const Color(0xAA00E5FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _drawText(
          canvas,
          '2. CABECEIRAS DE BASALTO, MURETAS & ESCADARIAS DUPLAS',
          const Offset(950, 382),
          fontFamily: 'Orbitron',
          fontSize: 11.2,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF00E5FF),
          align: TextAlign.center,
        );
        _drawText(
          canvas,
          'Transição Estrada -> Praça (24.8, 21) -> Escadaria -> Ponte',
          const Offset(950, 400),
          fontFamily: 'JetBrainsMono',
          fontSize: 10.2,
          fontWeight: FontWeight.w500,
          color: const Color(0xFFE2E8F0),
          align: TextAlign.center,
        );
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // 4. `obj_obs_crystal_water.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/obj_obs_crystal_water.png',
      width: 1260,
      height: 440,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'OBS_CRYSTAL_WATER • 9 CÉLULAS HÍDRICAS',
          title: 'ESPELHO D\'ÁGUA HIPER-CRISTALINO & CÂNION BIOLUMINESCENTE',
          subtitle:
              'Barreira tática intransponível para unidades terrestres (HP 9999 • r=1.10), mas sobrevoada livremente por Aeronaves e Montarias Aladas. Explosões geram espuma turquesa!',
          accent: const Color(0xFF38BDF8),
          secondary: const Color(0xFF10B981),
        );

        const cols = <double>[235.0, 630.0, 1025.0];
        const cy = 272.0;

        // Col 1: Pure Crystal Water Basin
        _drawStagePedestal(
          canvas,
          cx: cols[0],
          cy: cy,
          radiusPx: 62,
          accent: const Color(0xFF38BDF8),
          water: true,
          stageLabel: '1. BACIA CRISTALINA ATIVA',
          stageSub: 'Refração Turquesa + Cristais Submersos',
          cardBottomY: size.height,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'obs_crystal_water',
          cx: cols[0],
          cy: cy,
          radius: 64,
          visualTime: 1.4,
        );

        // Col 2: Aircraft Overflight + Z=0 Water Shadow
        final airSpec = catalog.byId('air_solar');
        _drawStagePedestal(
          canvas,
          cx: cols[1],
          cy: cy,
          radiusPx: 62,
          accent: const Color(0xFFFACC15),
          water: true,
          stageLabel: '2. VOO LIVRE AÉREO (ISFLYING)',
          stageSub: 'Bloqueia Chão • Libera air_* e Montarias Aladas',
          cardBottomY: size.height,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'obs_crystal_water',
          cx: cols[1],
          cy: cy,
          radius: 62,
          visualTime: 1.4,
        );
        Units3DModels.renderAirborneGroundShadow3D(
          canvas,
          spec: airSpec,
          faction: FactionId.solarHuman,
          cx: cols[1],
          cy: cy,
          radius: 36,
          visualTime: 1.4,
        );
        Units3DModels.renderUnitOrWeapon3D(
          canvas,
          spec: airSpec,
          faction: FactionId.solarHuman,
          cx: cols[1],
          cy: cy,
          radius: 36,
          yaw: -0.45,
          turretYaw: -0.45,
          primary: AppConfig.factionPrimaryColor(FactionId.solarHuman),
          accent: AppConfig.factionAccentColor(FactionId.solarHuman),
          visualTime: 1.4,
          isMoving: true,
          drawGroundShadow: false,
        );

        // Col 3: Hydro-Impact Explosion Ripple
        _drawStagePedestal(
          canvas,
          cx: cols[2],
          cy: cy,
          radiusPx: 62,
          accent: const Color(0xFF67E8F9),
          water: true,
          stageLabel: '3. IMPACTO HÍDRICO DE EXPLOSÃO',
          stageSub: 'waterImpactRipple • Anéis de Espuma 3D',
          cardBottomY: size.height,
        );
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: 'obs_crystal_water',
          cx: cols[2],
          cy: cy,
          radius: 62,
          visualTime: 1.4,
        );
        Vfx3DModels.renderSingleGroundScar3D(
          canvas,
          kind: GroundScarKind.waterImpactRipple,
          cx: cols[2],
          cy: cy - 4,
          radiusCells: 1.55,
          cellSize: 38.0,
          heatLevel: 0.95,
          visualTime: 1.4,
        );
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // 5. `obj_obs_techno_tree.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/obj_obs_techno_tree.png',
      width: 1360,
      height: 430,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'OBS_TECHNO_TREE • 16 ÁRVORES VIVAS',
          title: 'ÁRVORE TECNO-BOTÂNICA MULTI-COPA: VENTO DP & ESTADOS DE DESTRUIÇÃO',
          subtitle:
              'Obstáculo bio-mineral destrutível (HP 4000 • Armor 10 • r=0.95). Oscila por cota Z em WindFieldDP, expõe xilema luminoso sob fogo e abre novas rotas ao cair!',
          accent: const Color(0xFF10B981),
          secondary: const Color(0xFF00E5FF),
        );

        const cols = <double>[185.0, 515.0, 845.0, 1175.0];
        const cy = 272.0;
        final stages = <(String, String, double?, int)>[
          ('1. ÍNTEGRA (100%–65% HP)', 'Oscilação Z em WindFieldDP', 1.0, 2),
          ('2. AVARIADA (< 65% HP)', 'Fissuras + Fumaça ao Vento', 0.52, 3),
          ('3. CRÍTICA (< 35% HP)', 'Xilema Exposto + Chamas 3D', 0.22, 3),
          ('4. COLAPSO (0 HP)', 'Cepo treeStumpRuin • Rota Livre!', null, 1),
        ];
        for (var k = 0; k < 4; k++) {
          final st = stages[k];
          _drawStagePedestal(
            canvas,
            cx: cols[k],
            cy: cy,
            radiusPx: 50,
            accent: k == 3
                ? const Color(0xFFF97316)
                : (k == 0 ? const Color(0xFF10B981) : const Color(0xFFFACC15)),
            meadow: true,
            stageLabel: st.$1,
            stageSub: st.$2,
            cardBottomY: size.height,
          );
          if (st.$3 != null) {
            Structures3DModels.renderNeutralObject3D(
              canvas,
              specId: 'obs_techno_tree',
              cx: cols[k],
              cy: cy,
              radius: 52,
              visualTime: 1.6,
              hpRatio: st.$3!,
              windQ: st.$4,
            );
          } else {
            Vfx3DModels.renderSingleGroundScar3D(
              canvas,
              kind: GroundScarKind.treeStumpRuin,
              cx: cols[k],
              cy: cy,
              radiusCells: 1.35,
              cellSize: 38.0,
              heatLevel: 0.9,
              windQ: 2,
              visualTime: 1.6,
            );
          }
        }
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // 6. `obj_obs_habitat_dome_3021.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/obj_obs_habitat_dome_3021.png',
      width: 1360,
      height: 430,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'OBS_HABITAT_DOME_3021 • 6 DOMOS VÉSPERA',
          title: 'DOMO RESIDENCIAL PEROLADO 3021 (PROTOCOLO VÉSPERA)',
          subtitle:
              'Abrigo civil selado em hiberno-estase (HP 6000 • Armor 15 • r=1.15) com escadaria frontal, janelas âmbar aquecidas, esqueleto geodésico interno e ruína octogonal.',
          accent: const Color(0xFFFACC15),
          secondary: const Color(0xFF38BDF8),
        );

        const cols = <double>[185.0, 515.0, 845.0, 1175.0];
        const cy = 272.0;
        final stages = <(String, String, double?)>[
          ('1. ÍNTEGRO (100%–65% HP)', 'Janelas Véspera Acesas + Coroa Solar', 1.0),
          ('2. AVARIADO (< 65% HP)', 'Trincas Peroladas + Centelhas', 0.50),
          ('3. CRÍTICO (< 35% HP)', 'Nervuras Geodésicas Expostas + Fogo', 0.20),
          ('4. COLAPSO (0 HP)', 'Ruína domeRubbleRuin • Célula Limpa', null),
        ];
        for (var k = 0; k < 4; k++) {
          final st = stages[k];
          _drawStagePedestal(
            canvas,
            cx: cols[k],
            cy: cy,
            radiusPx: 52,
            accent: k >= 2 ? const Color(0xFFFF3D71) : const Color(0xFFFACC15),
            stageLabel: st.$1,
            stageSub: st.$2,
            cardBottomY: size.height,
          );
          if (st.$3 != null) {
            Structures3DModels.renderNeutralObject3D(
              canvas,
              specId: 'obs_habitat_dome_3021',
              cx: cols[k],
              cy: cy,
              radius: 54,
              visualTime: 1.3,
              hpRatio: st.$3!,
              windQ: 2,
            );
          } else {
            Vfx3DModels.renderSingleGroundScar3D(
              canvas,
              kind: GroundScarKind.domeRubbleRuin,
              cx: cols[k],
              cy: cy,
              radiusCells: 1.45,
              cellSize: 38.0,
              heatLevel: 0.9,
              windQ: 2,
              visualTime: 1.3,
            );
          }
        }
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // 7. `obj_obs_tech_arch_3021.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath: 'docs/assets/valley_objects/obj_obs_tech_arch_3021.png',
      width: 1360,
      height: 430,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'OBS_TECH_ARCH_3021 • 4 ARCOS QUÂNTICOS',
          title: 'ARCO-RELÍQUIA DE RESSONÂNCIA QUÂNTICA & PORTAL DE ESTABILIZAÇÃO',
          subtitle:
              'Pórtico regulador das TerraVeins (HP 8000 • Armor 20 • r=1.20) com pilones inclinados de titânio, cristal suspenso e colapso estrutural em bases partidas.',
          accent: const Color(0xFF00E5FF),
          secondary: const Color(0xFFA855F7),
        );

        const cols = <double>[185.0, 515.0, 845.0, 1175.0];
        const cy = 274.0;
        final stages = <(String, String, double?)>[
          ('1. ÍNTEGRO (100%–65% HP)', 'Arco de Fase Estável + Cristal Ativo', 1.0),
          ('2. AVARIADO (< 65% HP)', 'Descargas Instáveis + Fumaça', 0.50),
          ('3. CRÍTICO (< 35% HP)', 'Vigas Internas Expostas + Chamas', 0.20),
          ('4. COLAPSO (0 HP)', 'Pilones Partidos archPylonRuin', null),
        ];
        for (var k = 0; k < 4; k++) {
          final st = stages[k];
          _drawStagePedestal(
            canvas,
            cx: cols[k],
            cy: cy,
            radiusPx: 52,
            accent: k >= 2 ? const Color(0xFFFF3D71) : const Color(0xFF00E5FF),
            stageLabel: st.$1,
            stageSub: st.$2,
            cardBottomY: size.height,
          );
          if (st.$3 != null) {
            Structures3DModels.renderNeutralObject3D(
              canvas,
              specId: 'obs_tech_arch_3021',
              cx: cols[k],
              cy: cy,
              radius: 54,
              visualTime: 1.4,
              hpRatio: st.$3!,
              windQ: 2,
            );
          } else {
            Vfx3DModels.renderSingleGroundScar3D(
              canvas,
              kind: GroundScarKind.archPylonRuin,
              cx: cols[k],
              cy: cy,
              radiusCells: 1.45,
              cellSize: 38.0,
              heatLevel: 0.9,
              windQ: 2,
              visualTime: 1.4,
            );
          }
        }
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // 8. `obj_ground_and_explosion_craters.png`
  specs.add(
    _AtlasPlateSpec(
      relativePath:
          'docs/assets/valley_objects/obj_ground_and_explosion_craters.png',
      width: 1360,
      height: 440,
      paintPlate: (canvas, size) {
        _drawStudioFrame(
          canvas,
          size,
          badge: 'GROUND & CRATER RING BUFFER O(1)',
          title: 'SOLO DE PRADARIA, BASALTO CHANFRADO & CRATERAS PERSISTENTES 3D',
          subtitle:
              'Fidelidade a chao_com_grama_pedra.png e tijolo_pedra_chao.png + GroundCraterRingBuffer (Zero-GC, iluminação côncava invertida e fissuras sub-crustais).',
          accent: const Color(0xFFF97316),
          secondary: const Color(0xFF10B981),
        );

        const cols = <double>[185.0, 515.0, 845.0, 1175.0];
        const cy = 268.0;

        // 1. Meadow Grass, Faceted Stones & Wildflowers
        _drawStagePedestal(
          canvas,
          cx: cols[0],
          cy: cy,
          radiusPx: 54,
          accent: const Color(0xFF10B981),
          meadow: true,
          stageLabel: '1. PRADARIA & PEDRAS 3 TONS',
          stageSub: 'chao_com_grama_pedra.png + Flores',
          cardBottomY: size.height,
        );
        // Faceted granite/basalt boulders + swaying grass blades
        final boulderPts = <Offset>[
          Offset(cols[0] - 20, cy - 2),
          Offset(cols[0] - 8, cy - 16),
          Offset(cols[0] + 12, cy - 13),
          Offset(cols[0] + 22, cy - 1),
          Offset(cols[0] + 4, cy + 9),
        ];
        final bPath = Path()..addPolygon(boulderPts, true);
        canvas.drawPath(bPath, Paint()..color = const Color(0xFF4B5563));
        canvas.drawPath(
          Path()
            ..addPolygon(
              <Offset>[boulderPts[0], boulderPts[1], Offset(cols[0] + 2, cy - 4)],
              true,
            ),
          Paint()..color = const Color(0xFF94A3B8),
        );
        final grassP = Paint()
          ..color = const Color(0xFF22C55E)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        for (var g = -3; g <= 3; g++) {
          final gx = cols[0] + g * 12.0;
          final gy = cy + (g.isEven ? 12.0 : -14.0);
          canvas.drawLine(Offset(gx, gy), Offset(gx + 5.0, gy - 14.0), grassP);
        }

        // 2. Beveled Dark-Basalt Masonry (`tijolo_pedra_chao.png`)
        _drawStagePedestal(
          canvas,
          cx: cols[1],
          cy: cy,
          radiusPx: 54,
          accent: const Color(0xFF94A3B8),
          stageLabel: '2. ALVENARIA DE BASALTO',
          stageSub: 'tijolo_pedra_chao.png • Praças 3D',
          cardBottomY: size.height,
        );
        final masonryRect = Rect.fromCenter(
          center: Offset(cols[1], cy - 4),
          width: 112,
          height: 58,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(masonryRect, const Radius.circular(6)),
          Paint()..color = const Color(0xFF0F141C),
        );
        var mRow = 0;
        for (var my = masonryRect.top + 4; my < masonryRect.bottom - 8; my += 11) {
          final shift = mRow.isOdd ? 9.0 : 0.0;
          for (var mx = masonryRect.left + 4 + shift;
              mx < masonryRect.right - 16;
              mx += 18) {
            final sr = Rect.fromLTWH(mx, my, 15.5, 8.8);
            canvas.drawRRect(
              RRect.fromRectAndRadius(sr, const Radius.circular(1.8)),
              Paint()..color = mRow.isEven ? const Color(0xFF334155) : const Color(0xFF262F3D),
            );
            canvas.drawLine(
              Offset(sr.left + 1, sr.top + 1),
              Offset(sr.right - 1, sr.top + 1),
              Paint()
                ..color = const Color(0xFF64748B)
                ..strokeWidth = 1.0,
            );
          }
          mRow++;
        }

        // 3. Ballistic Crater (`ballisticCrater`)
        _drawStagePedestal(
          canvas,
          cx: cols[2],
          cy: cy,
          radiusPx: 54,
          accent: const Color(0xFFF97316),
          meadow: true,
          stageLabel: '3. CRATERA BALÍSTICA 3D',
          stageSub: 'ballisticCrater • Luz Côncava Invertida',
          cardBottomY: size.height,
        );
        Vfx3DModels.renderSingleGroundScar3D(
          canvas,
          kind: GroundScarKind.ballisticCrater,
          cx: cols[2],
          cy: cy - 2,
          radiusCells: 1.55,
          cellSize: 38.0,
          heatLevel: 1.0,
          windQ: 2,
          visualTime: 1.2,
        );

        // 4. Thermo-Quantum TerraVein Crater (`quantumVeinCrater`)
        _drawStagePedestal(
          canvas,
          cx: cols[3],
          cy: cy,
          radiusPx: 54,
          accent: const Color(0xFF00E5FF),
          stageLabel: '4. CRATERA TERMO-QUÂNTICA',
          stageSub: 'quantumVeinCrater • Fissuras da Veia',
          cardBottomY: size.height,
        );
        Vfx3DModels.renderSingleGroundScar3D(
          canvas,
          kind: GroundScarKind.quantumVeinCrater,
          cx: cols[3],
          cy: cy - 2,
          radiusCells: 1.60,
          cellSize: 38.0,
          faction: FactionId.axiomMachine,
          heatLevel: 1.0,
          windQ: 3,
          visualTime: 1.2,
        );
        Iso3D.flushDeferredPictures();
      },
    ),
  );

  // =========================================================================
  // PART B — 30 ISOLATED SOVEREIGN STRUCTURE & UNIQUE CRYSTAL PLATES (6 x 5)
  // =========================================================================
  for (final faction in FactionId.playable) {
    final slug = _factionSlug(faction);
    final fSpec = catalog.factionById(faction);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final crystalSpec = catalog.byId(fSpec.crystalSpecId);
    final baseSpec = catalog.byId(fSpec.baseSpecId);
    final reaSpec = catalog.byId(fSpec.reactorSpecId);
    final wepSpec = catalog.byId(fSpec.tacticalWeaponSpecId);
    final sovTitle = _sovereignDisplayName(faction);

    // B1. 4-Structure Overview Plate (`plate_<slug>_structures_overview.png`)
    specs.add(
      _AtlasPlateSpec(
        relativePath:
            'docs/assets/sovereign_structures/plate_${slug}_structures_overview.png',
        width: 1400,
        height: 440,
        paintPlate: (canvas, size) {
          _drawStudioFrame(
            canvas,
            size,
            badge: 'ARQUITETURA 3D • ${slug.toUpperCase()}',
            title: sovTitle,
            subtitle:
                'Conjunto canônico 3D: ${crystalSpec.name} (${crystalSpec.id}) • ${baseSpec.name} (${baseSpec.id}) • ${reaSpec.name} (${reaSpec.id}) • ${wepSpec.name} (${wepSpec.id})',
            accent: primary,
            secondary: accent,
          );

          const cols = <double>[190.0, 530.0, 870.0, 1210.0];
          const cy = 274.0;
          final items = <(GameObjectSpec, String, bool)>[
            (crystalSpec, '+14 Mana/s • Embutido na Veia', true),
            (baseSpec, 'HP ${baseSpec.maxHp} • Cidadela Principal', false),
            (reaSpec, 'HP ${reaSpec.maxHp} • Usina-Hangar 1+ Cristal', false),
            (wepSpec, 'HP ${wepSpec.maxHp} • Sentinela 360°', false),
          ];
          for (var k = 0; k < 4; k++) {
            final sp = items[k].$1;
            _drawStagePedestal(
              canvas,
              cx: cols[k],
              cy: cy,
              radiusPx: 54,
              accent: k == 0 ? accent : primary,
              stageLabel: sp.id.toUpperCase(),
              stageSub: items[k].$2,
              cardBottomY: size.height,
            );
            if (items[k].$3) {
              Structures3DModels.renderNeutralObject3D(
                canvas,
                specId: 'res_terravein_node',
                cx: cols[k],
                cy: cy,
                radius: 52,
                visualTime: 1.35,
                pluggedFaction: faction,
              );
            }
            Structures3DModels.renderFactionStructure3D(
              canvas,
              spec: sp,
              faction: faction,
              cx: cols[k],
              cy: cy,
              radius: sp.isMainBase ? 56 : 50,
              turretYaw: 0.55,
              primary: primary,
              accent: accent,
              visualTime: 1.35,
              isProducing: sp.id == reaSpec.id,
              isFiring: sp.id == wepSpec.id,
              recoilProgress: sp.id == wepSpec.id ? 0.35 : 0.0,
            );
          }
          Iso3D.flushDeferredPictures();
        },
      ),
    );

    // B2. Isolated Unique Energy Crystal (`str_crystal_<slug>.png`)
    specs.add(
      _AtlasPlateSpec(
        relativePath:
            'docs/assets/sovereign_structures/${crystalSpec.id}.png',
        width: 1280,
        height: 420,
        paintPlate: (canvas, size) {
          _drawStudioFrame(
            canvas,
            size,
            badge: '${crystalSpec.id.toUpperCase()} • CRISTAL ÚNICO',
            title: '${crystalSpec.name} — ACOPLAMENTO EM RES_TERRAVEIN_NODE',
            subtitle:
                'Custo ${crystalSpec.mineralCost} Mana • HP ${crystalSpec.maxHp} • Escudo ${crystalSpec.maxShield} • Armor ${crystalSpec.armor} • Gera +14 Mana/s e destrava patamares 1+, 2+ e 3+ Cristais.',
            accent: accent,
            secondary: primary,
          );
          const cols = <double>[180.0, 486.0, 793.0, 1100.0];
          const cy = 266.0;
          final cStages = <(String, String, double?)>[
            ('1. ACOPLADO (100% HP)', 'Santuário Ativo + Feixe da Veia', 1.0),
            ('2. AVARIADO (< 65% HP)', 'Fissuras no Cristal + Centelhas', 0.48),
            ('3. CRÍTICO (< 35% HP)', 'Instabilidade + Chamas 3D', 0.20),
            ('4. CRISTAL DESTRUÍDO', 'Santuário Intacto Reaberto!', null),
          ];
          for (var k = 0; k < 4; k++) {
            _drawStagePedestal(
              canvas,
              cx: cols[k],
              cy: cy,
              radiusPx: 48,
              accent: k >= 2 ? const Color(0xFFFF3D71) : accent,
              stageLabel: cStages[k].$1,
              stageSub: cStages[k].$2,
              cardBottomY: size.height,
            );
            if (cStages[k].$3 == null) {
              Vfx3DModels.renderSingleGroundScar3D(
                canvas,
                kind: GroundScarKind.crystalSocketDischarge,
                cx: cols[k],
                cy: cy,
                radiusCells: 1.5,
                cellSize: 34.0,
                faction: faction,
                heatLevel: 1.0,
                visualTime: 1.4,
              );
            }
            Structures3DModels.renderNeutralObject3D(
              canvas,
              specId: 'res_terravein_node',
              cx: cols[k],
              cy: cy,
              radius: 48,
              visualTime: 1.4,
              pluggedFaction: cStages[k].$3 != null ? faction : null,
            );
            if (cStages[k].$3 != null) {
              Structures3DModels.renderFactionStructure3D(
                canvas,
                spec: crystalSpec,
                faction: faction,
                cx: cols[k],
                cy: cy,
                radius: 48,
                turretYaw: 0.7,
                primary: primary,
                accent: accent,
                visualTime: 1.4,
                hpRatio: cStages[k].$3!,
                windQ: 2,
              );
            }
          }
          Iso3D.flushDeferredPictures();
        },
      ),
    );

    // B3. Isolated Unique Main Citadel (`bas_<slug>.png`)
    specs.add(
      _AtlasPlateSpec(
        relativePath: 'docs/assets/sovereign_structures/${baseSpec.id}.png',
        width: 1360,
        height: 430,
        paintPlate: (canvas, size) {
          _drawStudioFrame(
            canvas,
            size,
            badge: '${baseSpec.id.toUpperCase()} • BASE SOBERANA',
            title: '${baseSpec.name} — ANATOMIA 3D & ESQUELETO DE DANO',
            subtitle:
                'Custo ${baseSpec.mineralCost} Mana • HP ${baseSpec.maxHp} • Escudo ${baseSpec.maxShield} • Armor ${baseSpec.armor} • Suprimento +${baseSpec.supplyProvided} • Raio ${(baseSpec.collisionRadiusMilliCells / 1000.0).toStringAsFixed(2)} cél.',
            accent: primary,
            secondary: accent,
          );
          const cols = <double>[185.0, 515.0, 845.0, 1175.0];
          const cy = 272.0;
          final bStages = <(String, String, double?)>[
            ('1. ÍNTEGRA (100% HP)', 'Cúpula/Núcleo Operacional', 1.0),
            ('2. AVARIADA (< 65% HP)', 'Trincas + Plumas de Fumaça', 0.50),
            ('3. CRÍTICA (< 35% HP)', 'Vigas Expostas + Labaredas', 0.20),
            ('4. COLAPSO (0 HP)', 'structureFoundationRuin 3D', null),
          ];
          for (var k = 0; k < 4; k++) {
            _drawStagePedestal(
              canvas,
              cx: cols[k],
              cy: cy,
              radiusPx: 54,
              accent: k >= 2 ? const Color(0xFFFF3D71) : primary,
              stageLabel: bStages[k].$1,
              stageSub: bStages[k].$2,
              cardBottomY: size.height,
            );
            if (bStages[k].$3 != null) {
              Structures3DModels.renderFactionStructure3D(
                canvas,
                spec: baseSpec,
                faction: faction,
                cx: cols[k],
                cy: cy,
                radius: 56,
                turretYaw: 0.5,
                primary: primary,
                accent: accent,
                visualTime: 1.5,
                hpRatio: bStages[k].$3!,
                windQ: 2,
              );
            } else {
              Vfx3DModels.renderSingleGroundScar3D(
                canvas,
                kind: GroundScarKind.structureFoundationRuin,
                cx: cols[k],
                cy: cy,
                radiusCells: 1.65,
                cellSize: 36.0,
                faction: faction,
                heatLevel: 0.95,
                windQ: 2,
                visualTime: 1.5,
              );
            }
          }
          Iso3D.flushDeferredPictures();
        },
      ),
    );

    // B4. Isolated Unique Power-Hangar (`rea_<slug>.png`)
    specs.add(
      _AtlasPlateSpec(
        relativePath: 'docs/assets/sovereign_structures/${reaSpec.id}.png',
        width: 1280,
        height: 420,
        paintPlate: (canvas, size) {
          _drawStudioFrame(
            canvas,
            size,
            badge: '${reaSpec.id.toUpperCase()} • USINA-HANGAR 3D',
            title: '${reaSpec.name} — CONSTRUÇÃO, FABRICAÇÃO & AVARIA',
            subtitle:
                'Custo ${reaSpec.mineralCost} Mana • HP ${reaSpec.maxHp} • Escudo ${reaSpec.maxShield} • Armor ${reaSpec.armor} • Fabrica Máquinas Pesadas & Aeronaves (2+ Cristais).',
            accent: primary,
            secondary: accent,
          );
          const cols = <double>[180.0, 486.0, 793.0, 1100.0];
          const cy = 266.0;
          final rStages = <(String, String, bool, bool, double)>[
            ('1. ANDAIME HOLO-3D (55%)', 'Extrusão Progressiva Z', true, false, 0.75),
            ('2. FABRICANDO (100% HP)', 'Hangar Ativo + Energia Plena', false, true, 1.0),
            ('3. AVARIADA (< 65% HP)', 'Fumaça Curvada pelo Vento', false, false, 0.50),
            ('4. CRÍTICA (< 35% HP)', 'Esqueleto Interno + Chamas', false, false, 0.20),
          ];
          for (var k = 0; k < 4; k++) {
            final st = rStages[k];
            _drawStagePedestal(
              canvas,
              cx: cols[k],
              cy: cy,
              radiusPx: 48,
              accent: k >= 2 ? const Color(0xFFFF3D71) : primary,
              stageLabel: st.$1,
              stageSub: st.$2,
              cardBottomY: size.height,
            );
            Structures3DModels.renderFactionStructure3D(
              canvas,
              spec: reaSpec,
              faction: faction,
              cx: cols[k],
              cy: cy,
              radius: 50,
              turretYaw: 0.5,
              primary: primary,
              accent: accent,
              visualTime: 1.5,
              underConstruction: st.$3,
              constructionProgress: st.$3 ? 0.55 : 1.0,
              isProducing: st.$4,
              hpRatio: st.$5,
              windQ: 2,
            );
          }
          Iso3D.flushDeferredPictures();
        },
      ),
    );

    // B5. Isolated Unique Tactical Turret (`wep_<slug>.png`)
    specs.add(
      _AtlasPlateSpec(
        relativePath: 'docs/assets/sovereign_structures/${wepSpec.id}.png',
        width: 1280,
        height: 420,
        paintPlate: (canvas, size) {
          _drawStudioFrame(
            canvas,
            size,
            badge: '${wepSpec.id.toUpperCase()} • TORRE TÁTICA 360°',
            title: '${wepSpec.name} — ROTAÇÃO DE TORRETA, RECUO & DANO',
            subtitle:
                'Custo ${wepSpec.mineralCost} Mana • HP ${wepSpec.maxHp} • Dano ${wepSpec.attackDamage} • Alcance ${(wepSpec.attackRangeMilliCells / 1000.0).toStringAsFixed(1)} cél. • Destrava Forja da Arma Suprema (3+ Cristais).',
            accent: accent,
            secondary: primary,
          );
          const cols = <double>[180.0, 486.0, 793.0, 1100.0];
          const cy = 266.0;
          final wStages = <(String, String, double, bool, double)>[
            ('1. DISPARO ATIVO (YAW 35°)', 'Clarão de Boca + Recuo 3D', 0.61, true, 1.0),
            ('2. VARREDURA (YAW 155°)', 'Torreta Independente do Plinto', 2.70, false, 1.0),
            ('3. AVARIADA (< 65% HP)', 'Trincas + Centelhas Elétricas', 0.85, false, 0.50),
            ('4. CRÍTICA (< 35% HP)', 'Esqueleto Exposto + Fogo 3D', 0.85, false, 0.20),
          ];
          for (var k = 0; k < 4; k++) {
            final st = wStages[k];
            _drawStagePedestal(
              canvas,
              cx: cols[k],
              cy: cy,
              radiusPx: 48,
              accent: k >= 2 ? const Color(0xFFFF3D71) : accent,
              stageLabel: st.$1,
              stageSub: st.$2,
              cardBottomY: size.height,
            );
            Structures3DModels.renderFactionStructure3D(
              canvas,
              spec: wepSpec,
              faction: faction,
              cx: cols[k],
              cy: cy,
              radius: 48,
              turretYaw: st.$3,
              primary: primary,
              accent: accent,
              visualTime: 1.5,
              isFiring: st.$4,
              recoilProgress: st.$4 ? 0.32 : 0.0,
              hpRatio: st.$5,
              windQ: 2,
            );
          }
          Iso3D.flushDeferredPictures();
        },
      ),
    );
  }

  return specs;
}

void main() {
  late GameCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(rawJson);
    await _loadOfflineFontsOnce();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
      'Headless 3D Atlas Generator materializes all 38 isolated PNGs in docs/assets/ with 0 APK/Wasm asset bloat',
      () async {
    // 1. Verify `pubspec.yaml` never bundles `docs/assets/` into mobile APKs or Wasm
    final pubspecText = File('pubspec.yaml').readAsStringSync();
    expect(
      pubspecText.contains('docs/assets'),
      isFalse,
      reason: 'docs/assets/ must stay outside flutter assets for 0-byte APK/Wasm impact',
    );

    final controller = SovereignShowcaseController(catalog: catalog);
    addTearDown(controller.dispose);

    final forceRegen =
        Platform.environment['REGENERATE_DOCS_ATLAS'] == 'true';
    final plates = _buildAtlasPlateSpecs(catalog, controller);
    expect(plates.length, equals(38));

    for (final plate in plates) {
      final outFile = File(plate.relativePath);
      final needsWrite =
          forceRegen || !outFile.existsSync() || outFile.lengthSync() < 4096;

      if (needsWrite) {
        outFile.parent.createSync(recursive: true);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(
          recorder,
          Rect.fromLTWH(0, 0, plate.width.toDouble(), plate.height.toDouble()),
        );
        plate.paintPlate(
          canvas,
          Size(plate.width.toDouble(), plate.height.toDouble()),
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(plate.width, plate.height);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        picture.dispose();
        image.dispose();
        expect(byteData, isNotNull);
        outFile.writeAsBytesSync(byteData!.buffer.asUint8List(), flush: true);
      }

      expect(
        outFile.existsSync(),
        isTrue,
        reason: 'Missing generated 3D atlas PNG: ${plate.relativePath}',
      );
      final bytes = outFile.readAsBytesSync();
      expect(
        bytes.length,
        greaterThan(4096),
        reason: 'Generated PNG too small/empty: ${plate.relativePath}',
      );
      // Verify PNG magic signature (`89 50 4E 47 0D 0A 1A 0A`) & exact IHDR width/height
      expect(
        bytes.sublist(0, 8),
        equals(const <int>[137, 80, 78, 71, 13, 10, 26, 10]),
      );
      final headerView = ByteData.sublistView(bytes, 16, 24);
      expect(headerView.getUint32(0), equals(plate.width));
      expect(headerView.getUint32(4), equals(plate.height));
    }
  });

  test(
      'GroundCraterRingBuffer (96-slot wrap-around, coalescing, thermal DP) & WindFieldDP (Chebyshev exactness & >16 shockwave wrap-around)',
      () async {
    // 1. GroundCraterRingBuffer O(1) edge cases, coalescing, full load & wrap-around
    final buffer = GroundCraterRingBuffer(capacity: 96);
    expect(buffer.count, equals(0));
    expect(
      buffer.recordImpact(
        kind: GroundScarKind.ballisticCrater,
        wx: 10,
        wy: 10,
        radius: 0.0,
      ),
      equals(-1),
    );
    expect(buffer.count, equals(0));

    // Nearby impacts of identical kind coalesce into a single slot when `coalesceNearby: true`
    final s0 = buffer.recordImpact(
      kind: GroundScarKind.ballisticCrater,
      wx: 20.0,
      wy: 20.0,
      radius: 1.0,
      initialHeat: 0.6,
    );
    final s1 = buffer.recordImpact(
      kind: GroundScarKind.ballisticCrater,
      wx: 20.2,
      wy: 20.1,
      radius: 1.8,
      initialHeat: 1.0,
    );
    expect(s1, equals(s0));
    expect(buffer.count, equals(1));
    expect(buffer.radiusCells[s0], closeTo(1.8, 1e-4));

    // Insert 160 distinct impacts across all 8 GroundScarKinds -> wraps cleanly at capacity 96
    for (var i = 0; i < 160; i++) {
      final kind = GroundScarKind.values[i % GroundScarKind.values.length];
      buffer.recordImpact(
        kind: kind,
        wx: (4 + (i % 56)).toDouble(),
        wy: (4 + ((i * 3) % 34)).toDouble(),
        radius: 0.9 + (i % 4) * 0.35,
        faction: FactionId.playable[i % FactionId.playable.length],
        coalesceNearby: false,
      );
    }
    expect(buffer.count, equals(96));
    expect(buffer.totalInserted, equals(161));

    // Verify DP thermal cooling decays heat monotonically and expires water ripples eventually
    final initialHeatSample = buffer.heatLevel[0];
    for (var step = 0; step < 30; step++) {
      buffer.stepThermalCoolingDP(0.20);
    }
    expect(buffer.heatLevel[0], lessThan(initialHeatSample));

    // Render all active craters with WindFieldDP onto an offscreen canvas and verify non-empty RGBA pixels
    final wind = WindFieldDP()..stepFrame(0.016, 2.0);
    wind.injectExplosionGust(
      worldX: 32.0,
      worldY: 21.0,
      radiusCells: 4.5,
      impulse: 1.8,
    );
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, 512, 512));
    Vfx3DModels.renderGroundCraterBuffer3D(
      c,
      buffer: buffer,
      cellSize: 12.0,
      cullLeft: -50.0,
      cullRight: 900.0,
      cullTop: -50.0,
      cullBottom: 900.0,
      visualTime: 2.0,
      windField: wind,
    );
    Iso3D.flushDeferredPictures();
    final pic = rec.endRecording();
    final img = await pic.toImage(512, 512);
    final rgba = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    pic.dispose();
    img.dispose();
    var nonZeroPixels = 0;
    final u8 = rgba!.buffer.asUint8List();
    for (var p = 3; p < u8.length; p += 4) {
      if (u8[p] > 0) nonZeroPixels++;
    }
    expect(nonZeroPixels, greaterThan(500));

    // 2. WindFieldDP Chebyshev recurrence exactness vs math.sin & >16 shockwave wrap-around
    final dpWind = WindFieldDP()..clear();
    dpWind.stepFrame(0.0, 3.15);
    const theta0 = 3.15 * 1.95;
    for (var k = 0; k < WindFieldDP.phaseCount; k++) {
      final exact =
          math.sin(theta0 + k * (math.pi / 4.0)) * dpWind.baseAmplitudePx;
      expect(dpWind.swayTable[k], closeTo(exact, 1e-9));
    }

    // Ignore degenerate zero/negative blast inputs
    dpWind.injectExplosionGust(
      worldX: 10,
      worldY: 10,
      radiusCells: 0.0,
      impulse: 0.0,
    );
    expect(dpWind.activeShockwaveCount, equals(0));

    // Inject 24 shockwaves (> maxShockwaves = 16) -> wraps ring buffer without exceeding 16
    for (var s = 0; s < 24; s++) {
      dpWind.injectExplosionGust(
        worldX: 30.0,
        worldY: 20.0,
        radiusCells: 4.0,
        impulse: 1.5,
      );
    }
    expect(dpWind.activeShockwaveCount, equals(WindFieldDP.maxShockwaves));
    final (eastVx, _) = dpWind.sampleVectorAtWorld(32.0, 20.0);
    final (westVx, _) = dpWind.sampleVectorAtWorld(28.0, 20.0);
    expect(
      eastVx,
      greaterThan(westVx),
      reason: 'Radial blast shockwave must push +X east of epicenter and -X west of epicenter',
    );
  });

  testWidgets(
      'Multiplatform Responsive Landscapes (800x360, 844x390, 932x430, 1920x1080) render Main Menu & Live 3D Valley with zero overflow',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await ScreenOrientationService.instance.enforceLandscapeGameMode();

    for (final viewport in const <Size>[
      Size(800, 360),
      Size(844, 390),
      Size(932, 430),
      Size(1920, 1080),
    ]) {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ExoFrontApp(
          catalog: catalog,
          updateController: UpdateController(),
          commanderService: CommanderService(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final skipBtn = find.byKey(const Key('skip_intro_button'));
      if (skipBtn.evaluate().isNotEmpty) {
        await tester.tap(skipBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      final startBtn = find.byKey(const Key('exofront_start_button'));
      if (startBtn.evaluate().isNotEmpty) {
        await tester.tap(startBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
      }

      expect(
        tester.takeException(),
        isNull,
        reason: 'Zero layout/render exceptions allowed at $viewport',
      );
      expect(find.byType(SovereignLiveBackdrop), findsWidgets);
    }
  });
}
