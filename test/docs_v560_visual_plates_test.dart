import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadRealFontsForHeadlessPlates() async {
  Future<void> tryLoad(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var any = false;
    for (final p in paths) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        any = true;
      }
    }
    if (any) await loader.load();
  }

  await tryLoad('PlateSans', <String>[
    r'C:\Windows\Fonts\segoeui.ttf',
    r'C:\Windows\Fonts\segoeuib.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
  ]);
  await tryLoad('PlateMono', <String>[
    r'C:\Windows\Fonts\consola.ttf',
    r'C:\Windows\Fonts\consolab.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',
  ]);
}

void _drawText(
  Canvas canvas,
  String text,
  Offset pos, {
  double fontSize = 13.0,
  Color color = Colors.white,
  FontWeight weight = FontWeight.w600,
  String family = 'PlateSans',
  double maxWidth = 600.0,
  int maxLines = 2,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family,
        fontSize: fontSize,
        fontWeight: weight,
        color: color,
        height: 1.18,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  tp.paint(canvas, pos);
}

Future<void> _savePicturePng(ui.Picture pic, int w, int h, String outPath) async {
  final img = await pic.toImage(w, h);
  final bd = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  pic.dispose();
  final file = File(outPath);
  file.parent.createSync(recursive: true);
  await file.writeAsBytes(bd!.buffer.asUint8List());
}

String _factionShortTag(FactionId f) => switch (f) {
      FactionId.solarHuman => 'solar',
      FactionId.axiomMachine => 'axiom',
      FactionId.chromeCyborg => 'cyborg',
      FactionId.astralAlien => 'alien',
      FactionId.gaiaMonster => 'gaia',
      FactionId.phageVirus => 'virus',
      FactionId.neutral => 'neutral',
    };

String _shotDescriptor(GameObjectSpec spec) {
  final base = switch (spec.faction) {
    FactionId.solarHuman => 'Lança/Feixe Fotônico Solar',
    FactionId.axiomMachine => 'Trilho Gauss-Quântico Tesselado',
    FactionId.chromeCyborg => 'Salva Balística/Termobárica',
    FactionId.astralAlien => 'Pulso Quasar / Antimatéria',
    FactionId.gaiaMonster => 'Espinho & Salva Neuro-Ácida',
    FactionId.phageVirus => 'Filamento Helicoidal Nanoviral',
    FactionId.neutral => 'Energia Geodésica',
  };
  final splash = spec.splashRadiusMilliCells > 0
      ? ' (Área ${(spec.splashRadiusMilliCells / 1000.0).toStringAsFixed(1)}c)'
      : ' (Precisão Direta)';
  return '$base$splash';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Generate v5.6.0 HD PNG visual plates for damage states, craters, +18 structures & annotated troop stat cards', () async {
    if (Platform.environment['REGENERATE_V560_PLATES'] != 'true') {
      return;
    }

    await _loadRealFontsForHeadlessPlates();
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    final catalog = GameCatalog.fromJsonString(rawJson);
    CyborgKinematicDpTable.ensureInitialized();

    // Load bundled HD sovereign atlases for crisp in-engine troop rendering
    final manifestFile = File('assets/atlases/hd_atlas_manifest.json');
    if (manifestFile.existsSync()) {
      final pngMap = <String, Uint8List>{};
      final dir = Directory('assets/atlases');
      for (final ent in dir.listSync()) {
        if (ent is File && ent.path.endsWith('.png')) {
          pngMap[ent.uri.pathSegments.last] = ent.readAsBytesSync();
        }
      }
      await HdIsometricAtlasRenderer.instance.preloadFromRawData(
        manifestJsonString: manifestFile.readAsStringSync(),
        atlasPngBytes: pngMap,
      );
    }

    // 1. Comparative Plate: Realistic 2.5D PBR Craters (Grass, Dirt, Stone) + Inside-Crater Dried Blood/Wreckage + 30s Tread Trails
    {
      const w = 1320;
      const h = 620;
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        Paint()..color = const Color(0xFF07111C),
      );
      _drawText(
        canvas,
        'TERRAVEIN 3021 (v5.6.0) — CRATERAS REALISTAS POR BIOMA, SANGUE/DESTROÇOS EM CRATERAS & TRILHAS DE RODAS (30s)',
        const Offset(24, 16),
        fontSize: 17,
        weight: FontWeight.w800,
        color: const Color(0xFF00E5FF),
        maxWidth: 1260,
      );

      final biomes = <(CraterBiomeSurface, String, Color, AftermathKind, String)>[
        (
          CraterBiomeSurface.grass,
          'CRATERA NA GRAMA (Terra + Rachaduras + Sangue Seco Humano)',
          const Color(0xFF335425),
          AftermathKind.humanRedBlood,
          'Sangue Vermelho -> Seco Permanente',
        ),
        (
          CraterBiomeSurface.dirt,
          'CRATERA NA TERRA (Relevo Terroso + Sangue Verde Monstro)',
          const Color(0xFF835B34),
          AftermathKind.monsterGreenBlood,
          'Sangue Verde -> Musgo Seco Permanente',
        ),
        (
          CraterBiomeSurface.stone,
          'CRATERA NA PEDRA / BASALTO (Pedra+Terra + Peças Máquina)',
          const Color(0xFF475569),
          AftermathKind.machineBrokenParts,
          'AXIOM-0: Zero Sangue, Peças Quebradas Permanentes',
        ),
      ];

      for (var i = 0; i < 3; i++) {
        final b = biomes[i];
        final bx = 24.0 + i * 428.0;
        final by = 58.0;
        final rect = Rect.fromLTWH(bx, by, 412, 265);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          Paint()..color = b.$3,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          Paint()
            ..color = const Color(0x8800E5FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _drawText(canvas, b.$2, Offset(bx + 12, by + 10), fontSize: 11.5, maxWidth: 388);

        // Clean crater on left half of tile
        Vfx3DModels.renderSingleGroundScar3D(
          canvas,
          kind: GroundScarKind.ballisticCrater,
          cx: bx + 115,
          cy: by + 150,
          radiusCells: 1.75,
          cellSize: 32,
          surfaceBiome: b.$1,
          heatLevel: 0.0,
          variant: i,
        );
        _drawText(canvas, 'Cratera Limpa', Offset(bx + 68, by + 228), fontSize: 11, color: Colors.white70);

        // Crater + permanent dried blood / broken wreckage INSIDE crater on right half
        Vfx3DModels.renderSingleGroundScar3D(
          canvas,
          kind: GroundScarKind.quantumVeinCrater,
          cx: bx + 300,
          cy: by + 150,
          radiusCells: 1.85,
          cellSize: 32,
          surfaceBiome: b.$1,
          heatLevel: 0.0,
          variant: (i + 1) & 3,
        );
        PersistentBattlefieldAftermathLayer.renderSingleAftermath(
          canvas,
          kind: b.$4,
          cx: bx + 300,
          cy: by + 152,
          radiusCells: 1.35,
          cellSize: 32,
          maturation: 1.0,
          variant: i,
          inCrater: true,
        );
        _drawText(canvas, b.$5, Offset(bx + 195, by + 228), fontSize: 10.5, color: const Color(0xFFFACC15), maxWidth: 210);
      }

      // Bottom Strip: All 6 Faction Fresh -> Dried Aftermath + 30s Tank/Wheel Trails
      final bottomRect = const Rect.fromLTWH(24, 340, 1268, 256);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bottomRect, const Radius.circular(10)),
        Paint()..color = const Color(0xFF2E3B25),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bottomRect, const Radius.circular(10)),
        Paint()
          ..color = const Color(0x8838BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      _drawText(
        canvas,
        'TRANSIÇÃO PERMANENTE DE TONALIDADE (FRESCO 0s -> SECO/RESFRIADO 7s+) & TRILHAS DE ESTEIRAS/RODAS (DESAPARECEM EM 30s)',
        const Offset(38, 350),
        fontSize: 12.5,
        weight: FontWeight.w800,
        color: const Color(0xFFFACC15),
        maxWidth: 1240,
      );

      final allAftermaths = <(AftermathKind, String)>[
        (AftermathKind.humanRedBlood, 'Humanos (Vermelho)'),
        (AftermathKind.monsterGreenBlood, 'Monstros (Verde)'),
        (AftermathKind.virusPurpleBlood, 'Vírus (Roxo Claro)'),
        (AftermathKind.cyborgBlueBlood, 'Cyborgs (Azul Claro)'),
        (AftermathKind.alienAstralIchor, 'Aliens (Astral)'),
        (AftermathKind.machineBrokenParts, 'Máquinas (Peças)'),
      ];
      for (var k = 0; k < allAftermaths.length; k++) {
        final cx = 128.0 + k * 206.0;
        _drawText(canvas, allAftermaths[k].$2, Offset(cx - 72, 378), fontSize: 11.5, maxWidth: 165);
        PersistentBattlefieldAftermathLayer.renderSingleAftermath(
          canvas,
          kind: allAftermaths[k].$1,
          cx: cx - 36,
          cy: 432,
          radiusCells: 1.05,
          cellSize: 28,
          maturation: 0.0,
          variant: k & 3,
        );
        PersistentBattlefieldAftermathLayer.renderSingleAftermath(
          canvas,
          kind: allAftermaths[k].$1,
          cx: cx + 38,
          cy: 432,
          radiusCells: 1.05,
          cellSize: 28,
          maturation: 1.0,
          variant: k & 3,
        );
        _drawText(canvas, '0s -> 7s+ (Perm.)', Offset(cx - 52, 468), fontSize: 10, color: Colors.white70);
      }

      // 30-second wheel & tank tread fade showcase along bottom lane
      final trailBuf = GroundTreadTrailRingBuffer(capacity: 128);
      for (var s = 0; s < 22; s++) {
        final slot = trailBuf.recordTrackMark(
          wx: 3.5 + s * 1.45,
          wy: 19.2,
          yawRad: 0.0,
          halfGauge: 0.36,
          tankTread: true,
          surface: CraterBiomeSurface.grass,
        );
        trailBuf.ageSec[slot] = (s / 21.0) * 28.5;
        final wSlot = trailBuf.recordTrackMark(
          wx: 3.5 + s * 1.45,
          wy: 20.6,
          yawRad: 0.0,
          halfGauge: 0.28,
          tankTread: false,
          surface: CraterBiomeSurface.dirt,
        );
        trailBuf.ageSec[wSlot] = (s / 21.0) * 28.5;
      }
      trailBuf.renderVisible(
        canvas,
        cellSize: 28.0,
        cullLeft: 0,
        cullRight: w.toDouble(),
        cullTop: 0,
        cullBottom: h.toDouble(),
      );
      _drawText(
        canvas,
        'Trilhas de Tank (lagarta) e Tropas com Rodinhas: 0s (nítido à esquerda) -------------------> 30s (desaparece completamente à direita)',
        const Offset(42, 504),
        fontSize: 11,
        color: Colors.white,
        maxWidth: 1220,
      );

      await _savePicturePng(
        rec.endRecording(),
        w,
        h,
        'docs/assets/destruction/craters_and_treads_v560.png',
      );
    }

    // 2. Per-Sovereign Plates (6 × 3 = 18 high-res PNG plates):
    //    A. HP Damage Progression & 0-HP Aftermath Matrix (`docs/assets/destruction/hp_damage_matrix_<tag>.png`)
    //    B. +3 New Crystal-Tier Producer Structures (`docs/assets/arsenal/structures_v560_<tag>.png`)
    //    C. Full Annotated Troop Arsenal & Combat Stat Cards (`docs/assets/arsenal/troop_cards_v560_<tag>.png`)
    for (final fSpec in catalog.playableFactions) {
      final tag = _factionShortTag(fSpec.id);
      final primary = AppConfig.factionPrimaryColor(fSpec.id);
      final accent = AppConfig.factionAccentColor(fSpec.id);
      final troopIds = <String>[
        fSpec.builderSpecId,
        fSpec.mountSpecId,
        fSpec.monsterSpecId,
        fSpec.vanguardSpecId,
        fSpec.machineSpecId,
        fSpec.vehicleSpecId,
        fSpec.aircraftSpecId,
        fSpec.eliteSpecId,
      ].where((id) => id.isNotEmpty).toList(growable: false);

      // --- A. HP Damage Progression Matrix for ALL Troops of this Sovereign ---
      {
        const w = 1320;
        final rowH = 122;
        final h = 92 + troopIds.length * rowH;
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          Paint()..color = const Color(0xFF07111C),
        );
        _drawText(
          canvas,
          '${fSpec.name.toUpperCase()} — MATRIZ DE DANOS PROGRESSIVOS POR HP & DESTRUIÇÃO NO MAPA (v5.6.0)',
          const Offset(24, 16),
          fontSize: 17,
          weight: FontWeight.w800,
          color: primary,
          maxWidth: 1260,
        );
        const colLabels = <String>[
          '100% HP (Íntegra)',
          '65% HP (Chamuscado)',
          '40% HP (Fumaça + Peça Faltando)',
          '15% HP (Pegando Fogo + Crítico)',
          '0 HP (Mapa Permanente / Cratera)',
        ];
        for (var c = 0; c < 5; c++) {
          _drawText(
            canvas,
            colLabels[c],
            Offset(250.0 + c * 212.0, 52),
            fontSize: 11.5,
            weight: FontWeight.w700,
            color: accent,
            maxWidth: 205,
          );
        }

        const hpLevels = <double>[1.0, 0.62, 0.38, 0.16];
        for (var rIdx = 0; rIdx < troopIds.length; rIdx++) {
          final spec = catalog.byId(troopIds[rIdx]);
          final ry = 82.0 + rIdx * rowH;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(20, ry, w - 40.0, rowH - 8.0),
              const Radius.circular(8),
            ),
            Paint()..color = const Color(0xFF0E1D2F),
          );
          _drawText(
            canvas,
            spec.name,
            Offset(32, ry + 26),
            fontSize: 12.5,
            weight: FontWeight.w800,
            color: Colors.white,
            maxWidth: 206,
          );
          _drawText(
            canvas,
            'HP ${spec.maxHp} • Esc ${spec.maxShield}\n${spec.leavesBloodOnDeath ? "Deixa Sangue Perm." : "Explode -> Peças Perm."}',
            Offset(32, ry + 60),
            fontSize: 10.5,
            color: Colors.white70,
            maxWidth: 206,
            maxLines: 3,
          );

          for (var c = 0; c < 4; c++) {
            final cx = 344.0 + c * 212.0;
            final cy = ry + rowH * 0.56;
            final drewHd = HdIsometricAtlasRenderer.instance.renderUnitOrWeapon(
              canvas,
              spec: spec,
              faction: fSpec.id,
              cx: cx,
              cy: cy,
              radius: 26,
              yaw: 0.35,
              turretYaw: 0.35,
              primary: primary,
              accent: accent,
              visualTime: 1.4 + c * 0.4,
              isMoving: spec.leavesGroundWheelTrail,
              heroMounted: false,
              heroHasUltimate: false,
              abilityReady: true,
              shieldRatio: c == 0 ? 0.85 : 0.0,
              hpRatio: hpLevels[c],
              seedSlot: rIdx + c,
              drawGroundShadow: true,
              isFiring: false,
              recoilProgress: 0.0,
              wheelPhase: c * 0.85,
            );
            if (!drewHd) {
              Units3DModels.renderUnitOrWeapon3D(
                canvas,
                spec: spec,
                faction: fSpec.id,
                cx: cx,
                cy: cy,
                radius: 26,
                yaw: 0.35,
                turretYaw: 0.35,
                primary: primary,
                accent: accent,
                visualTime: 1.4 + c * 0.4,
                isMoving: spec.leavesGroundWheelTrail,
                shieldRatio: c == 0 ? 0.85 : 0.0,
                hpRatio: hpLevels[c],
                seedSlot: rIdx + c,
                wheelPhase: c * 0.85,
              );
            }
          }

          // Column 5: 0 HP Permanent Aftermath inside a realistic Crater!
          final cx5 = 344.0 + 4 * 212.0;
          final cy5 = ry + rowH * 0.54;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx5, cy5), width: 174, height: 88),
              const Radius.circular(6),
            ),
            Paint()..color = const Color(0xFF344B27),
          );
          Vfx3DModels.renderSingleGroundScar3D(
            canvas,
            kind: GroundScarKind.ballisticCrater,
            cx: cx5,
            cy: cy5,
            radiusCells: 1.15,
            cellSize: 28,
            surfaceBiome: CraterBiomeSurface.grass,
            heatLevel: 0.0,
            variant: rIdx & 3,
          );
          final kind = PersistentBattlefieldAftermathLayer.resolveKindForSpec(spec);
          PersistentBattlefieldAftermathLayer.renderSingleAftermath(
            canvas,
            kind: kind,
            cx: cx5,
            cy: cy5,
            radiusCells: 1.05,
            cellSize: 28,
            maturation: 1.0,
            variant: rIdx & 3,
            inCrater: true,
          );
        }

        await _savePicturePng(
          rec.endRecording(),
          w,
          h,
          'docs/assets/destruction/hp_damage_matrix_$tag.png',
        );
      }

      // --- B. +3 New Crystal-Tier Producer Structures Showcase ---
      {
        const w = 1260;
        const h = 420;
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          Paint()..color = const Color(0xFF07111C),
        );
        _drawText(
          canvas,
          '${fSpec.name.toUpperCase()} — +3 NOVAS CONSTRUÇÕES GERADORAS DE TROPAS DESBLOQUEADAS POR CRISTAIS (v5.6.0)',
          const Offset(24, 16),
          fontSize: 16.5,
          weight: FontWeight.w800,
          color: primary,
          maxWidth: 1210,
        );
        final newStructIds = <String>[
          fSpec.barracksSpecId,
          fSpec.factorySpecId,
          fSpec.hangarSpecId,
        ];
        for (var i = 0; i < newStructIds.length; i++) {
          final sSpec = catalog.byId(newStructIds[i]);
          final sx = 24.0 + i * 408.0;
          final sy = 56.0;
          final card = Rect.fromLTWH(sx, sy, 392, 344);
          canvas.drawRRect(
            RRect.fromRectAndRadius(card, const Radius.circular(10)),
            Paint()..color = const Color(0xFF0F2034),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(card, const Radius.circular(10)),
            Paint()
              ..color = primary.withValues(alpha: 0.72)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: sSpec,
            faction: fSpec.id,
            cx: sx + 196,
            cy: sy + 148,
            radius: 62,
            turretYaw: 0.4,
            primary: primary,
            accent: accent,
            visualTime: 1.6,
            isProducing: true,
          );
          _drawText(
            canvas,
            '${sSpec.name}  [${sSpec.requiredCrystals}+ CRISTAIS]',
            Offset(sx + 14, sy + 216),
            fontSize: 13,
            weight: FontWeight.w800,
            color: accent,
            maxWidth: 364,
          );
          final prodNames = sSpec.producesIds
              .map((id) => '${catalog.byId(id).name} (${catalog.byId(id).manaCost}M)')
              .join(' • ');
          _drawText(
            canvas,
            'Custo: ${sSpec.manaCost} Mana • HP ${sSpec.maxHp} • Esc ${sSpec.maxShield} • Sup +${sSpec.supplyProvided}\nGera: $prodNames',
            Offset(sx + 14, sy + 244),
            fontSize: 10.8,
            color: Colors.white,
            maxWidth: 364,
            maxLines: 5,
          );
        }

        await _savePicturePng(
          rec.endRecording(),
          w,
          h,
          'docs/assets/arsenal/structures_v560_$tag.png',
        );
      }

      // --- C. Full Annotated Troop Arsenal & Combat Stat Cards (Name, Powers, ATK/DMG, HP, Shield, Shot Type ON IMAGE!) ---
      {
        const cols = 2;
        final rows = (troopIds.length / cols).ceil();
        const cardW = 636.0;
        const cardH = 228.0;
        const w = 1320;
        final h = (84 + rows * (cardH + 14)).round();
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          Paint()..color = const Color(0xFF060F19),
        );
        _drawText(
          canvas,
          '${fSpec.name.toUpperCase()} — FICHAS ILUSTRADAS DE TODAS AS TROPAS (HP, ESCUDO, DANO, DISPARO & PODERES [W][E][R])',
          const Offset(24, 16),
          fontSize: 16.5,
          weight: FontWeight.w800,
          color: primary,
          maxWidth: 1270,
        );

        for (var idx = 0; idx < troopIds.length; idx++) {
          final spec = catalog.byId(troopIds[idx]);
          final col = idx % cols;
          final row = idx ~/ cols;
          final cx0 = 20.0 + col * (cardW + 14.0);
          final cy0 = 60.0 + row * (cardH + 14.0);
          final rect = Rect.fromLTWH(cx0, cy0, cardW, cardH);

          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()..color = const Color(0xFF0D1D30),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = primary.withValues(alpha: 0.65)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );

          // Left Portrait Bay with Live HD/3D Troop + Weapon Shot Preview
          final bayRect = Rect.fromLTWH(cx0 + 10, cy0 + 10, 164, cardH - 20);
          canvas.drawRRect(
            RRect.fromRectAndRadius(bayRect, const Radius.circular(8)),
            Paint()..color = const Color(0xFF06101B),
          );
          final drewHd = HdIsometricAtlasRenderer.instance.renderUnitOrWeapon(
            canvas,
            spec: spec,
            faction: fSpec.id,
            cx: bayRect.center.dx,
            cy: bayRect.center.dy + 16,
            radius: 34,
            yaw: 0.25,
            turretYaw: 0.25,
            primary: primary,
            accent: accent,
            visualTime: 1.5,
            isMoving: true,
            heroMounted: false,
            heroHasUltimate: false,
            abilityReady: true,
            shieldRatio: 0.9,
            hpRatio: 1.0,
            seedSlot: idx,
            drawGroundShadow: true,
            isFiring: false,
            recoilProgress: 0.0,
            wheelPhase: 0.7,
          );
          if (!drewHd) {
            Units3DModels.renderUnitOrWeapon3D(
              canvas,
              spec: spec,
              faction: fSpec.id,
              cx: bayRect.center.dx,
              cy: bayRect.center.dy + 16,
              radius: 34,
              yaw: 0.25,
              turretYaw: 0.25,
              primary: primary,
              accent: accent,
              visualTime: 1.5,
              isMoving: true,
              shieldRatio: 0.9,
              hpRatio: 1.0,
              seedSlot: idx,
              isFiring: false,
              wheelPhase: 0.7,
            );
          }
          // Shot preview vector inside bottom of bay
          Vfx3DModels.renderProjectile3D(
            canvas,
            faction: fSpec.id,
            isUltimate: false,
            isSplash: spec.splashRadiusMilliCells > 0,
            startPx: Offset(bayRect.left + 16, bayRect.bottom - 14),
            currentPx: Offset(bayRect.right - 16, bayRect.bottom - 14),
            primary: primary,
            accent: accent,
            attackerCategory: spec.category,
            flightProgress: 0.65,
          );

          // Right Annotated Technical Telemetry & Powers Block
          final tx = cx0 + 186;
          final dps = spec.attackCooldownTicks > 0
              ? ((spec.attackDamage * SimulationWorld.ticksPerSecond) /
                      spec.attackCooldownTicks)
                  .round()
              : 0;
          _drawText(
            canvas,
            '${spec.name.toUpperCase()}  (${spec.manaCost} MANA • ${spec.requiredCrystals}+ CRISTAIS)',
            Offset(tx, cy0 + 12),
            fontSize: 12.2,
            weight: FontWeight.w800,
            color: accent,
            maxWidth: 438,
            maxLines: 1,
          );
          _drawText(
            canvas,
            'HP: ${spec.maxHp}   |   ESCUDO: ${spec.maxShield}   |   ARMOR: ${spec.armor}\nDANO (ATK): ${spec.attackDamage} DMG ($dps DPS)   |   ALCANCE: ${(spec.attackRangeMilliCells / 1000.0).toStringAsFixed(1)}c',
            Offset(tx, cy0 + 34),
            fontSize: 11.0,
            weight: FontWeight.w700,
            family: 'PlateMono',
            color: const Color(0xFF34D399),
            maxWidth: 438,
            maxLines: 2,
          );
          _drawText(
            canvas,
            'TIPO DE DISPARO: ${_shotDescriptor(spec)}',
            Offset(tx, cy0 + 68),
            fontSize: 10.6,
            weight: FontWeight.w700,
            color: const Color(0xFF38BDF8),
            maxWidth: 438,
            maxLines: 1,
          );

          final ab0 = TroopTacticalAbilitySpec.resolveForSpec(spec, 0);
          final ab1 = TroopTacticalAbilitySpec.resolveForSpec(spec, 1);
          final ab2 = TroopTacticalAbilitySpec.resolveForSpec(spec, 2);
          final powersText = [
            if (ab0 != null) '[W] ${ab0.fullTitlePtBr}: ${ab0.summaryPtBr}',
            if (ab1 != null) '[E] ${ab1.fullTitlePtBr}: ${ab1.summaryPtBr}',
            if (ab2 != null) '[R] ${ab2.fullTitlePtBr}: ${ab2.summaryPtBr}',
          ].join('\n');
          _drawText(
            canvas,
            powersText,
            Offset(tx, cy0 + 90),
            fontSize: 9.8,
            color: Colors.white,
            maxWidth: 438,
            maxLines: 7,
          );
        }

        await _savePicturePng(
          rec.endRecording(),
          w,
          h,
          'docs/assets/arsenal/troop_cards_v560_$tag.png',
        );
      }
    }

    // Verify all 19 generated PNG files exist and are non-empty
    expect(File('docs/assets/destruction/craters_and_treads_v560.png').lengthSync(),
        greaterThan(10000));
    for (final tag in const ['solar', 'axiom', 'cyborg', 'alien', 'gaia', 'virus']) {
      expect(File('docs/assets/destruction/hp_damage_matrix_$tag.png').lengthSync(),
          greaterThan(10000));
      expect(File('docs/assets/arsenal/structures_v560_$tag.png').lengthSync(),
          greaterThan(10000));
      expect(File('docs/assets/arsenal/troop_cards_v560_$tag.png').lengthSync(),
          greaterThan(10000));
    }
  });
}
