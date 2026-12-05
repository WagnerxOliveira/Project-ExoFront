import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront/main.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/screen_orientation_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(rawJson);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
      'TERRAVEIN: SOVEREIGNS OF 3021 Intro progresses through Earth 3021 to Main Menu 6-Class Roster & Battle HUD',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    tester.view.physicalSize = const Size(960, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await ScreenOrientationService.instance.enforceLandscapeGameMode();

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Act 1: Earth 3021 Uplink & Skip Intro pill visible
    expect(find.text('UPLINK PLANETÁRIO // TERRA 3021'), findsOneWidget);
    expect(find.byKey(const Key('skip_intro_button')), findsOneWidget);

    // Advance into Act 2 (Earth 3021 Singularity Valley)
    await tester.pump(const Duration(milliseconds: 2100));
    expect(find.textContaining('VALE DA SINGULARIDADE VIVA'), findsWidgets);

    // Advance past 6.0s into Title + Live Attract Mode + START button
    await tester.pump(const Duration(milliseconds: 4100));
    expect(find.text('ATTRACT MODE AO VIVO • TERRA 3021'), findsOneWidget);
    expect(find.text('TERRAVEIN: SOVEREIGNS OF 3021'), findsOneWidget);
    expect(find.byKey(const Key('exofront_start_button')), findsOneWidget);

    // Tap START -> transitions into Landscape MainMenuScreen with 6 Sovereign Classes!
    await tester.tap(find.byKey(const Key('exofront_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('TERRAVEIN: SOVEREIGNS OF 3021'), findsOneWidget);
    expect(find.text('Aurélio Vance'), findsOneWidget);
    expect(find.text('AXIOM-0'), findsOneWidget);
    expect(find.text('Valéria Kross'), findsOneWidget);

    // Select Valéria Kross (Cyborg class) and launch battle on Earth 3021!
    await tester.tap(find.text('Valéria Kross'));
    await tester.pump();

    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
    expect(find.text('Construir (B)'), findsOneWidget);
    expect(find.textContaining('Valéria Kross'), findsWidgets);

    // Open 3D Build Menu (`Construir (B)`) and verify new Usina-Hangar 3D structure button
    await tester.tap(find.text('Construir (B)'));
    await tester.pump();
    expect(find.text('🔒 Heliporto Termo-Nuclear Valquíria-H [1💎]'), findsOneWidget);
  });

  testWidgets(
      'All 83 GameCatalog v4.0.0 entities render 3D previews and CodexDialog cleanly in compact landscape',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.byKey(const Key('skip_intro_button')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('exofront_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Open Codex (83 Entidades) and scroll across all 3D models without overflow/exceptions
    final codexBtn = find.text('Códice (83 Entidades)');
    await tester.ensureVisible(codexBtn);
    await tester.tap(codexBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.textContaining('83 Entidades • v4.0.0 • #9768c01e'), findsOneWidget);
    for (var s = 0; s < 14; s++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -420));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'PULAR INTRO jumps straight to START button, and Portrait browser shows rotation guard until rotated',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.byKey(const Key('skip_intro_button')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('exofront_start_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('exofront_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.ensureVisible(find.byKey(const Key('launch_terra_3021_button')));
    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsOneWidget);

    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
  });

  test(
      'render3d boundary stress test: all 83 entities, 6 volumetric powers, bridge, and zero-length projectiles render cleanly',
      () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 1024, 1024));

    Structures3DModels.renderBridge3D(
      canvas,
      cx: 256,
      cy: 256,
      widthPx: 96,
      heightPx: 42,
      visualTime: 1.75,
    );

    // Unknown neutral fallback boundary check
    Structures3DModels.renderNeutralObject3D(
      canvas,
      specId: 'obs_unknown_boundary_case',
      cx: 120,
      cy: 120,
      radius: 22,
      visualTime: 0.0,
    );

    expect(catalog.objects.length, 83);

    for (final spec in catalog.objects) {
      if (spec.faction == FactionId.neutral) {
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: spec.id,
          cx: 200,
          cy: 200,
          radius: 24,
          visualTime: 3.1,
        );
        continue;
      }

      final primary = AppConfig.factionPrimaryColor(spec.faction);
      final accent = AppConfig.factionAccentColor(spec.faction);

      if (spec.isStructure) {
        for (final prog in const <double>[0.0, 0.5, 1.0]) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: spec.faction,
            cx: 320,
            cy: 320,
            radius: 36,
            turretYaw: -math.pi * 0.75,
            primary: primary,
            accent: accent,
            visualTime: 2.4,
            underConstruction: true,
            constructionProgress: prog,
          );
        }
        for (final hp in const <double>[1.0, 0.55, 0.15, 0.0]) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: spec.faction,
            cx: 320,
            cy: 320,
            radius: 36,
            turretYaw: math.pi * 0.5,
            primary: primary,
            accent: accent,
            visualTime: 4.2,
            hpRatio: hp,
            seedSlot: 3,
          );
        }
      } else {
        for (final hp in const <double>[1.0, 0.2, 0.0]) {
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: spec,
            faction: spec.faction,
            cx: 480,
            cy: 480,
            radius: 24,
            yaw: hp > 0.5 ? -math.pi : math.pi * 0.35,
            primary: primary,
            accent: accent,
            visualTime: 5.3,
            isMoving: hp < 0.5,
            heroMounted: hp < 1.0,
            heroHasUltimate: hp < 1.0,
            abilityReady: true,
            shieldRatio: hp == 1.0 ? 1.0 : 0.0,
            hpRatio: hp,
            seedSlot: 7,
          );
        }
      }
    }

    // All 6 Sovereign Active Powers at progress boundaries (0.0, 0.5, 1.0, and negative TTL)
    const abilityIds = <String>[
      'solar_helioprism_dome',
      'axiom_singularity_emp',
      'chrome_valkyrie_salvo',
      'alien_quasar_tempest',
      'gaia_bio_eruption',
      'virus_omega_outbreak',
    ];
    for (var i = 0; i < abilityIds.length; i++) {
      final faction = FactionId.values[i];
      final vfx = Vfx3DModels.fromAbilityPulse(
        abilityId: abilityIds[i],
        faction: faction,
        worldCell: const Offset(10, 10),
        radiusCells: 4.5,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
      );
      for (final ttlRatio in const <double>[1.0, 0.5, 0.0, -0.25]) {
        vfx.ttl = vfx.totalTtl * ttlRatio;
        Vfx3DModels.renderVolumetricVfx3D(
          canvas,
          vfx: vfx,
          cellSize: 36.0,
          visualTime: 2.0,
        );
      }
    }

    // Projectiles including zero-distance edge case (startPx == currentPx)
    for (final faction in FactionId.values) {
      if (faction == FactionId.neutral) continue;
      for (final isUlt in const <bool>[false, true]) {
        for (final isSplash in const <bool>[false, true]) {
          Vfx3DModels.renderProjectile3D(
            canvas,
            faction: faction,
            isUltimate: isUlt,
            isSplash: isSplash,
            startPx: const Offset(100, 100),
            currentPx: const Offset(100, 100),
            primary: const Color(0xFF38BDF8),
            accent: const Color(0xFFFACC15),
          );
          Vfx3DModels.renderProjectile3D(
            canvas,
            faction: faction,
            isUltimate: isUlt,
            isSplash: isSplash,
            startPx: const Offset(100, 100),
            currentPx: const Offset(240, 165),
            primary: const Color(0xFF38BDF8),
            accent: const Color(0xFFFACC15),
          );
        }
      }
    }

    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });
}
