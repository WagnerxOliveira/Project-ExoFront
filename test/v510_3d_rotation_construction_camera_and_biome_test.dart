import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/battle_screen.dart';
import 'package:exofront/src/ui/opening_intro_screen.dart';
import 'package:exofront/src/ui/widgets/tactical_minimap.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _rasterizeBytes(
  int width,
  int height,
  void Function(Canvas canvas, Size size) draw,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );
  draw(canvas, Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  return byteData!.buffer.asUint8List();
}

int _pixelDiffCount(Uint8List a, Uint8List b) {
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
  late GameCatalog catalog;

  setUpAll(() {
    final jsonText =
        File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(jsonText);
  });

  testWidgets(
    'v5.1.0 True 360° 3D Physical Rotation: All 6 Sovereigns and all troop categories visibly rotate across N / S / E / W',
    (tester) async {
      await tester.runAsync(() async {
        for (final faction in catalog.playableFactions) {
          final unitIds = <String>[
            faction.heroSpecId,
            faction.builderSpecId,
            faction.monsterSpecId,
            faction.machineSpecId,
            faction.aircraftSpecId,
          ];
          for (final specId in unitIds) {
            final spec = catalog.byId(specId);
            final east = await _rasterizeBytes(96, 96, (canvas, size) {
              Units3DModels.renderUnitOrWeapon3D(
                canvas,
                spec: spec,
                faction: faction.id,
                cx: 48,
                cy: 54,
                radius: 20,
                yaw: 0.0,
                primary: const Color(0xFF00E5FF),
                accent: const Color(0xFFFACC15),
                visualTime: 1.0,
                isMoving: true,
              );
            });
            final west = await _rasterizeBytes(96, 96, (canvas, size) {
              Units3DModels.renderUnitOrWeapon3D(
                canvas,
                spec: spec,
                faction: faction.id,
                cx: 48,
                cy: 54,
                radius: 20,
                yaw: math.pi,
                primary: const Color(0xFF00E5FF),
                accent: const Color(0xFFFACC15),
                visualTime: 1.0,
                isMoving: true,
              );
            });
            final north = await _rasterizeBytes(96, 96, (canvas, size) {
              Units3DModels.renderUnitOrWeapon3D(
                canvas,
                spec: spec,
                faction: faction.id,
                cx: 48,
                cy: 54,
                radius: 20,
                yaw: -math.pi * 0.5,
                primary: const Color(0xFF00E5FF),
                accent: const Color(0xFFFACC15),
                visualTime: 1.0,
                isMoving: true,
              );
            });
            final south = await _rasterizeBytes(96, 96, (canvas, size) {
              Units3DModels.renderUnitOrWeapon3D(
                canvas,
                spec: spec,
                faction: faction.id,
                cx: 48,
                cy: 54,
                radius: 20,
                yaw: math.pi * 0.5,
                primary: const Color(0xFF00E5FF),
                accent: const Color(0xFFFACC15),
                visualTime: 1.0,
                isMoving: true,
              );
            });

            expect(
              _pixelDiffCount(east, west),
              greaterThan(45),
              reason: '$specId failed East vs West 3D rotation!',
            );
            expect(
              _pixelDiffCount(north, south),
              greaterThan(45),
              reason: '$specId failed North vs South 3D rotation!',
            );
          }
        }
      });
    },
  );

  testWidgets(
    'v5.1.0 Faithful 3D Construction Animation, 7 Unique Category Attack Projectile Visuals & Living Biome',
    (tester) async {
      await tester.runAsync(() async {
        // 1. Faithful Construction: Distinct structures render distinct silhouettes at 50% progress
        //    and evolve progressively from 0% -> 50% -> 100%!
        final crystal50 = await _rasterizeBytes(120, 120, (canvas, size) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: catalog.byId('str_crystal_solar'),
            faction: FactionId.solarHuman,
            cx: 60,
            cy: 74,
            radius: 24,
            turretYaw: 0.0,
            primary: const Color(0xFF00E5FF),
            accent: const Color(0xFFFACC15),
            visualTime: 2.0,
            hpRatio: 0.5,
            underConstruction: true,
            constructionProgress: 0.5,
          );
        });
        final base50 = await _rasterizeBytes(120, 120, (canvas, size) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: catalog.byId('bas_solar'),
            faction: FactionId.solarHuman,
            cx: 60,
            cy: 74,
            radius: 24,
            turretYaw: 0.0,
            primary: const Color(0xFF00E5FF),
            accent: const Color(0xFFFACC15),
            visualTime: 2.0,
            hpRatio: 0.5,
            underConstruction: true,
            constructionProgress: 0.5,
          );
        });
        final crystal0 = await _rasterizeBytes(120, 120, (canvas, size) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: catalog.byId('str_crystal_solar'),
            faction: FactionId.solarHuman,
            cx: 60,
            cy: 74,
            radius: 24,
            turretYaw: 0.0,
            primary: const Color(0xFF00E5FF),
            accent: const Color(0xFFFACC15),
            visualTime: 2.0,
            hpRatio: 0.15,
            underConstruction: true,
            constructionProgress: 0.0,
          );
        });
        final crystal100 = await _rasterizeBytes(120, 120, (canvas, size) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: catalog.byId('str_crystal_solar'),
            faction: FactionId.solarHuman,
            cx: 60,
            cy: 74,
            radius: 24,
            turretYaw: 0.0,
            primary: const Color(0xFF00E5FF),
            accent: const Color(0xFFFACC15),
            visualTime: 2.0,
            hpRatio: 1.0,
            underConstruction: false,
            constructionProgress: 1.0,
          );
        });

        expect(_pixelDiffCount(crystal50, base50), greaterThan(120));
        expect(_pixelDiffCount(crystal0, crystal50), greaterThan(80));
        expect(_pixelDiffCount(crystal50, crystal100), greaterThan(80));

        // 2. 7 Distinct Category Attack Projectile Animations render unique silhouettes
        final categories = <ObjectCategory>[
          ObjectCategory.commander,
          ObjectCategory.harvester,
          ObjectCategory.mount,
          ObjectCategory.monster,
          ObjectCategory.machine,
          ObjectCategory.aircraft,
          ObjectCategory.structure,
        ];
        final renderedShots = <Uint8List>[];
        for (final cat in categories) {
          renderedShots.add(
            await _rasterizeBytes(120, 120, (canvas, size) {
              Vfx3DModels.renderProjectile3D(
                canvas,
                faction: FactionId.solarHuman,
                isUltimate: false,
                isSplash: false,
                startPx: const Offset(20, 64),
                currentPx: const Offset(82, 64),
                primary: const Color(0xFF00E5FF),
                accent: const Color(0xFFFACC15),
                attackerCategory: cat,
                flightProgress: 0.55,
              );
            }),
          );
        }
        for (var i = 0; i < renderedShots.length; i++) {
          for (var j = i + 1; j < renderedShots.length; j++) {
            expect(
              _pixelDiffCount(renderedShots[i], renderedShots[j]),
              greaterThan(20),
              reason:
                  'Attack animation ${categories[i].name} vs ${categories[j].name} too similar!',
            );
          }
        }

        // 3. Living Water Overlay & Sculpted 3D Tree render non-empty distinct living pixels
        final waterA = await _rasterizeBytes(128, 128, (canvas, size) {
          canvas.save();
          canvas.translate(-128.0 * 32.0 + 64.0, -54.0 * 32.0 + 64.0);
          Structures3DModels.renderLivingWaterOverlay3D(
            canvas,
            mapW: 256,
            mapH: 168,
            cellSize: 32.0,
            cullLeft: 120.0 * 32.0,
            cullRight: 136.0 * 32.0,
            cullTop: 46.0 * 32.0,
            cullBottom: 62.0 * 32.0,
            visualTime: 0.5,
            windDirX: 0.4,
          );
          canvas.restore();
        });
        final waterB = await _rasterizeBytes(128, 128, (canvas, size) {
          canvas.save();
          canvas.translate(-128.0 * 32.0 + 64.0, -54.0 * 32.0 + 64.0);
          Structures3DModels.renderLivingWaterOverlay3D(
            canvas,
            mapW: 256,
            mapH: 168,
            cellSize: 32.0,
            cullLeft: 120.0 * 32.0,
            cullRight: 136.0 * 32.0,
            cullTop: 46.0 * 32.0,
            cullBottom: 62.0 * 32.0,
            visualTime: 2.3,
            windDirX: 0.4,
          );
          canvas.restore();
        });
        expect(_pixelDiffCount(waterA, waterB), greaterThan(30));

        final treeImg = await _rasterizeBytes(96, 96, (canvas, size) {
          Structures3DModels.renderNeutralObject3D(
            canvas,
            specId: 'obs_techno_tree',
            cx: 48,
            cy: 62,
            radius: 22,
            visualTime: 1.5,
            hpRatio: 1.0,
          );
        });
        final blank = Uint8List(96 * 96 * 4);
        expect(_pixelDiffCount(treeImg, blank), greaterThan(180));
      });
    },
  );

  testWidgets(
    'v5.1.0 Instant Camera Jump (Minimap even while Paused + 36px Mouse Edge-Scroll + Spacebar) & 3-Act OpeningIntroScreen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final commanderService = CommanderService();
      final updateController = UpdateController();

      // 1. 3-Act Cinematic Opening Intro advances through Act I (Globe), Act II (Crystal Dive), Act III (Live Clash)
      await tester.pumpWidget(
        MaterialApp(
          home: OpeningIntroScreen(
            catalog: catalog,
            updateController: updateController,
            commanderService: commanderService,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 2800));
      await tester.pump(const Duration(milliseconds: 2500));
      expect(tester.takeException(), isNull);

      // 2. BattleScreen instant Minimap jump (even while paused) & 36px Mouse Edge-Scroll
      await tester.pumpWidget(
        MaterialApp(
          home: BattleScreen(
            catalog: catalog,
            commanderService: commanderService,
            config: const BattleLaunchConfig(
              playerFaction: FactionId.solarHuman,
              enemyFaction: FactionId.axiomMachine,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);

      final minimapFinder = find.byType(TacticalMinimap);
      expect(minimapFinder, findsOneWidget);
      final minimapWidget = tester.widget<TacticalMinimap>(minimapFinder);
      final ExoFrontFlameGame game = minimapWidget.game;

      // Pause game and click far-east side of minimap -> camera MUST jump instantly!
      game.isPaused = true;
      final beforeCam = game.cameraOriginPx;
      final minimapRect = tester.getRect(minimapFinder);
      await tester.tapAt(
        Offset(
          minimapRect.left + minimapRect.width * 0.85,
          minimapRect.top + minimapRect.height * 0.50,
        ),
      );
      await tester.pump();
      expect(
        (game.cameraOriginPx - beforeCam).distance,
        greaterThan(250.0),
        reason: 'Minimap click must move camera instantly even when paused!',
      );

      // Hover near right screen edge (within 36px margin) -> mouseEdgePanVelocityPx activates!
      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await pointer.addPointer(location: const Offset(640, 360));
      await tester.pump();
      await pointer.moveTo(const Offset(1274, 360));
      await tester.pump();
      expect(
        game.mouseEdgePanVelocityPx.dx,
        greaterThan(900.0),
        reason: 'Hovering within 36px of right edge must engage edge-pan!',
      );
      await pointer.moveTo(const Offset(640, 360));
      await tester.pump();
      expect(game.mouseEdgePanVelocityPx, equals(Offset.zero));
      await pointer.removePointer();

      // Press Spacebar (or H) after focusing BattleScreen -> camera jumps back to Sovereign Hero immediately!
      final focusFinder = find.descendant(
        of: find.byType(BattleScreen),
        matching: find.byType(Focus),
      );
      final focusWidget = tester.widget<Focus>(focusFinder.first);
      focusWidget.focusNode?.requestFocus();
      await tester.pump();

      final camBeforeSpace = game.cameraOriginPx;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(
        (game.cameraOriginPx - camBeforeSpace).distance,
        greaterThan(200.0),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
