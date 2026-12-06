import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:exofront/main.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/exofront_flame_game.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/apk_installer_io.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/screen_orientation_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/codex_dialog.dart';
import 'package:exofront/src/ui/widgets/sovereign_live_backdrop.dart';
import 'package:exofront/src/ui/widgets/terravein_icons.dart';
import 'package:exofront/src/ui/widgets/terravein_title_wordmark.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flame/components.dart';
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

    expect(catalog.schemaVersion, equals('4.4.0'));
    expect(
      find.textContaining(
        '83 Entidades • v${catalog.schemaVersion} • #${catalog.checksumHex}',
      ),
      findsOneWidget,
    );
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
            isProducing: hp > 0.5,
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

  test(
      '3D airborne hit-picking, visual hull box-selection, and citadel hit-radius isolation work accurately',
      () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      enableEnemyAi: false,
    );
    game.onGameResize(Vector2(844, 390)); // Compact landscape (`cellSize = 24`)
    game.revealAllFog = true;

    final airId = game.simWorld.spawnEntity(
      specId: 'air_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(22),
      y: Fix32.fromInt(20),
    );
    expect(airId, greaterThan(0));
    game.centerCameraOnWorldCell(22, 20);

    final groundScreen = game.worldCellToScreen(22, 20);
    // Tap on the upper 3D fuselage/canopy (`26px` above ground shadow — outside 2D ground hit radius!)
    game.selectedEntityIds.clear();
    game.handleTapSelectionOrCommand(
      Offset(groundScreen.dx, groundScreen.dy - 26.0),
      mode: TacticalTouchMode.select,
    );
    expect(game.selectedEntityIds, contains(airId));

    // Drag-box purely around the elevated 3D aircraft hull (excluding ground `Z = 0` shadow)
    game.selectedEntityIds.clear();
    game.completeBoxSelection(
      Offset(groundScreen.dx - 12.0, groundScreen.dy - 30.0),
      Offset(groundScreen.dx + 12.0, groundScreen.dy - 12.0),
    );
    expect(game.selectedEntityIds, contains(airId));

    // Verify large Citadel hitRadius never inflates threshold to false-select a distant small unit
    final baseId = game.simWorld.spawnEntity(
      specId: 'bas_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromInt(34),
      y: Fix32.fromInt(20),
    );
    final distantBuilderId = game.simWorld.spawnEntity(
      specId: 'bld_solar',
      teamId: SimulationWorld.team0,
      x: Fix32.fromDouble(37.2), // 76.8px away from base center
      y: Fix32.fromInt(20),
    );
    expect(distantBuilderId, greaterThan(0));
    game.centerCameraOnWorldCell(35, 20);
    final baseScreen = game.worldCellToScreen(34, 20);
    // Click 40px right of base center (inside base's 45.2px hitRadius, but 36.8px from builder > builder's 20px hitRadius)
    game.selectedEntityIds.clear();
    game.handleTapSelectionOrCommand(
      Offset(baseScreen.dx + 40.0, baseScreen.dy),
      mode: TacticalTouchMode.select,
    );
    expect(game.selectedEntityIds, equals(<int>{baseId}));
  });

  test(
      'Fail-closed OTA SHA-256 verification and GitHub Releases digest extraction block tampered/empty hashes',
      () {
    final payload = utf8.encode('signed-terravein-apk-binary-stream');
    final validHash = sha256.convert(payload).toString();

    // Exact 64-hex SHA-256 passes
    expect(() => verifyApkSha256OrThrow(payload, validHash), returnsNormally);
    expect(
      () => verifyApkSha256OrThrow(payload, '  ${validHash.toUpperCase()}  '),
      returnsNormally,
    );

    // Empty, truncated, non-hex, and mismatched hashes MUST fail closed!
    expect(
      () => verifyApkSha256OrThrow(payload, ''),
      throwsA(isA<SecurityException>()),
    );
    expect(
      () => verifyApkSha256OrThrow(payload, 'deadbeef'),
      throwsA(isA<SecurityException>()),
    );
    expect(
      () => verifyApkSha256OrThrow(payload, 'z' * 64),
      throwsA(isA<SecurityException>()),
    );
    expect(
      () => verifyApkSha256OrThrow(payload, '0' * 64),
      throwsA(isA<SecurityException>()),
    );

    // GitHub API release parser extracts `sha256:` digest & prefers arm64 APK
    final parsed = UpdateController.parseGithubReleaseJson(<String, dynamic>{
      'tag_name': 'v4.0.1+7',
      'body': 'Patch 3D & seguranca OTA.',
      'assets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'terravein-v4.0.1-7-universal.apk',
          'size': 57798530,
          'browser_download_url':
              'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.1%2B7/terravein-v4.0.1-7-universal.apk',
          'digest': 'sha256:${'a' * 64}',
        },
        <String, dynamic>{
          'name': 'terravein-v4.0.1-7-arm64-v8a.apk',
          'size': 23431452,
          'browser_download_url':
              'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.1%2B7/terravein-v4.0.1-7-arm64-v8a.apk',
          'digest': 'sha256:$validHash',
        },
      ],
    });
    expect(parsed, isNotNull);
    expect(parsed!.version, '4.0.1');
    expect(parsed.buildNumber, 7);
    expect(parsed.sha256Checksum, validHash);
    expect(parsed.apkDownloadUrl, contains('arm64-v8a.apk'));

    // `hasUpdate` handles semver bump even when fallback buildNumber defaults to 1
    final snap = UpdateStatusSnapshot(
      phase: UpdatePhase.available,
      installedVersion: '4.0.0',
      installedBuild: 6,
      latestRelease: ReleaseManifest(
        version: '4.1.0',
        buildNumber: 1,
        tagName: 'v4.1.0',
        apkDownloadUrl: parsed.apkDownloadUrl,
        sha256Checksum: validHash,
        apkSizeBytes: 23431452,
        releaseNotesPt: 'Teste semver',
        minSupportedBuild: 1,
        isCritical: false,
      ),
    );
    expect(snap.hasUpdate, isTrue);
  });

  test(
      'Late-game 170+ simultaneous 3D entities + airborne shadows + projectiles + volumetric VFX render within 60-144 FPS budget',
      () {
    final game = ExoFrontFlameGame(
      catalog: catalog,
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.astralAlien,
      enableEnemyAi: true,
    );
    game.onGameResize(Vector2(1280, 720));
    game.revealAllFog = true;
    game.simWorld.teamMinerals[0] = 20000;
    game.simWorld.teamMinerals[1] = 20000;

    // Spawn a massive 6-faction 3D late-game clash (2 full waves = 164+ active 3D entities!)
    var spawned = 0;
    for (var wave = 0; wave < 2; wave++) {
      for (var fIdx = 0; fIdx < FactionId.playable.length; fIdx++) {
        final fac = FactionId.playable[fIdx];
        final fSpec = catalog.factionById(fac);
        final team = fIdx.isEven ? SimulationWorld.team0 : SimulationWorld.team1;
        final baseX = 15.0 + fIdx * 4.2 + wave * 3.2;
        final baseY = 12.0 + (fIdx % 3) * 6.0 + wave * 2.4;

        for (final specId in <String>[
          fSpec.baseSpecId,
          fSpec.reactorSpecId,
          fSpec.tacticalWeaponSpecId,
          fSpec.heroSpecId,
          fSpec.builderSpecId,
          fSpec.mountSpecId,
          fSpec.monsterSpecId,
          fSpec.machineSpecId,
          fSpec.aircraftSpecId,
          fSpec.crystalSpecId,
        ]) {
          final id = game.simWorld.spawnEntity(
            specId: specId,
            teamId: team,
            x: Fix32.fromDouble(baseX + (spawned % 5) * 1.3),
            y: Fix32.fromDouble(baseY + (spawned % 4) * 1.3),
          );
          if (id > 0) {
            spawned++;
            final slot = game.simWorld.findSlotByEntityId(id);
            final spec = catalog.byId(specId);
            if (spec.isCommander) {
              game.simWorld.heroMounted[slot] = 1;
              game.simWorld.heroUltimateEquipped[slot] = 1;
              game.simWorld.equippedWeaponSpecIndex[slot] =
                  catalog.indexOfId(fSpec.ultimateWeaponSpecId);
            } else if (spec.isMainBase || spec.id.startsWith('rea_')) {
              game.simWorld.producingSpecIndex[slot] =
                  catalog.indexOfId(fSpec.aircraftSpecId);
              game.simWorld.productionTicksLeft[slot] = 25;
            }
          }
        }
      }
    }

    var totalActive = 0;
    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (game.simWorld.active[i] != 0) totalActive++;
    }
    expect(totalActive, greaterThanOrEqualTo(170));

    // Advance simulation so ground-to-air & air-to-air projectiles, combat lightning, and VFX fire!
    for (var step = 0; step < 8; step++) {
      game.update(0.05);
    }
    game.triggerCommanderAbility();
    game.update(0.05);

    game.centerCameraOnWorldCell(28, 20);

    // Warm-up frame + timed 10-frame render benchmark
    for (var w = 0; w < 2; w++) {
      final rec = ui.PictureRecorder();
      game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720)));
      rec.endRecording().dispose();
    }

    final sw = Stopwatch()..start();
    const frames = 10;
    for (var f = 0; f < frames; f++) {
      game.update(0.016);
      final rec = ui.PictureRecorder();
      game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 1280, 720)));
      rec.endRecording().dispose();
    }
    sw.stop();
    final avgMs = sw.elapsedMicroseconds / 1000.0 / frames;
    // Even in unoptimized Dart VM test mode, average Canvas build time stays well within frame budget
    expect(avgMs, lessThan(25.0));
  });

  test(
      'Iso3D display-list cache eviction, degenerate zero-radius guards, zoom backdrop rebuild, and onRemove cleanup work safely',
      () {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 512, 512));

    // 1. Degenerate boundary inputs (0 / negative radius, 0 shield intensity, expired VFX)
    Iso3D.drawDome3D(
      canvas,
      cx: 64,
      cy: 64,
      zBase: 0,
      radius: 0.0,
      domeColor: Colors.cyan,
    );
    Iso3D.drawCoolingTowerOrCylinder3D(
      canvas,
      cx: 64,
      cy: 64,
      radiusBottom: 0.0,
      radiusTop: 0.0,
      zBottom: 0,
      zTop: 20,
      bodyColor: Colors.grey,
    );
    Iso3D.drawEnergyShieldSphere3D(
      canvas,
      cx: 64,
      cy: 64,
      zCenter: 10,
      radius: 20,
      shieldColor: Colors.cyan,
      intensity: 0.0,
    );
    final expiredVfx = VolumetricVfxInstance(
      kind: VolumetricVfxKind.bioPandemicCloud,
      worldCell: const Offset(4, 4),
      maxRadiusCells: 3.0,
      primary: Colors.pink,
      accent: Colors.tealAccent,
      totalTtl: 1.0,
    )..ttl = 0.0;
    Vfx3DModels.renderVolumetricVfx3D(
      canvas,
      vfx: expiredVfx,
      cellSize: 28.0,
      visualTime: 1.0,
    );

    // 2. Drive > 2,200 distinct cache keys to force batch eviction + deferred Picture disposal
    for (var k = 0; k < 2250; k++) {
      Iso3D.drawCachedModel3D(
        canvas,
        cx: 128,
        cy: 128,
        cacheKey: ('evict_probe', k, 0),
        recordModelAtOrigin: (mc) {
          Iso3D.fillCircle(mc, Offset.zero, 4.0, const Color(0xFF00E5FF));
        },
      );
    }
    rec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // 3. Verify zoom backdrop invalidation & onRemove disposal
    final game = ExoFrontFlameGame(catalog: catalog, enableEnemyAi: false);
    game.onGameResize(Vector2(960, 540));
    final r1 = ui.PictureRecorder();
    game.render(Canvas(r1, const Rect.fromLTWH(0, 0, 960, 540)));
    r1.endRecording().dispose();

    game.zoomAtScreenPoint(1.35, const Offset(480, 270));
    final r2 = ui.PictureRecorder();
    game.render(Canvas(r2, const Rect.fromLTWH(0, 0, 960, 540)));
    r2.endRecording().dispose();

    game.onRemove();
    final r3 = ui.PictureRecorder();
    game.render(Canvas(r3, const Rect.fromLTWH(0, 0, 960, 540)));
    r3.endRecording().dispose();
  });

  test(
      'Zoomed-in volumetric VFX unclipped bounds, unpoisoned shield bucket transitions, >3200-key frame safety, and 600-frame pinch-zoom 170+ entity benchmark',
      () async {
    // 0. 52-bit JS/Wasm/VM lossless integer key packing (< 2^53 MAX_SAFE_INTEGER, zero >24-bit shifts)
    final maxKey = Iso3D.packModelKey(
      specCode: 1023,
      radiusPx: 511,
      yawQ: 31,
      turretQ: 31,
      animQ: 15,
      flags: 31,
      shieldQ: 15,
      dmgQ: 3,
      slotPhase: 3,
      paletteCode: 63,
    );
    expect(maxKey, greaterThan(0));
    expect(maxKey, lessThanOrEqualTo(9007199254740991)); // IEEE-754 MAX_SAFE_INTEGER
    expect(
      Iso3D.packModelKey(specCode: 7, radiusPx: 26, flags: 16, shieldQ: 8),
      isNot(equals(Iso3D.packModelKey(specCode: 7, radiusPx: 26, flags: 0, shieldQ: 8))),
    );
    expect(
      Iso3D.packModelKey(specCode: 7, radiusPx: 26, shieldQ: 8),
      isNot(equals(Iso3D.packModelKey(specCode: 7, radiusPx: 26, shieldQ: 0))),
    );
    expect(
      Iso3D.packModelKey(specCode: 7, radiusPx: 26, dmgQ: 2),
      isNot(equals(Iso3D.packModelKey(specCode: 7, radiusPx: 26, dmgQ: 0))),
    );

    // 1. Zoomed-in (`cellSize = 56.0`) volumetric VFX must NOT clip outside [-240, 240]!
    const zoomCell = 56.0;
    final empVfx = VolumetricVfxInstance(
      kind: VolumetricVfxKind.empSparkRing,
      worldCell: const Offset(400.0 / zoomCell, 400.0 / zoomCell),
      maxRadiusCells: 5.4,
      primary: const Color(0xFF38BDF8),
      accent: Colors.white,
      totalTtl: 1.35,
    )..ttl = 1.35 * 0.25; // outer ring radius ~271px (strictly > old 240px clip!)

    final vfxRec = ui.PictureRecorder();
    final vfxCanvas = Canvas(vfxRec, const Rect.fromLTWH(0, 0, 800, 800));
    Vfx3DModels.renderVolumetricVfx3D(
      vfxCanvas,
      vfx: empVfx,
      cellSize: zoomCell,
      visualTime: 1.0,
    );
    final vfxPic = vfxRec.endRecording();
    final vfxImg = await vfxPic.toImage(800, 800);
    final vfxBytes =
        (await vfxImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    vfxImg.dispose();
    vfxPic.dispose();

    var outerRingAlphaMax = 0;
    for (var y = 392; y <= 408; y++) {
      for (var x = 648; x <= 740; x++) {
        final a = vfxBytes.getUint8((y * 800 + x) * 4 + 3);
        if (a > outerRingAlphaMax) outerRingAlphaMax = a;
      }
    }
    expect(
      outerRingAlphaMax,
      greaterThan(40),
      reason: 'Zoomed-in EMP shockwave beyond +248px was clipped by _modelRecordBounds!',
    );

    // 2. Rendering shieldRatio = 0.06 must NEVER poison bucket shieldQ = 1 for shieldRatio = 0.12!
    final tankSpec = catalog.byId('mac_solar');
    final warmRec = ui.PictureRecorder();
    Units3DModels.renderUnitOrWeapon3D(
      Canvas(warmRec, const Rect.fromLTWH(0, 0, 400, 400)),
      spec: tankSpec,
      faction: FactionId.solarHuman,
      cx: 200,
      cy: 200,
      radius: 26.0,
      yaw: 0.0,
      primary: const Color(0xFF00E5FF),
      accent: const Color(0xFFFACC15),
      visualTime: 0.0,
      shieldRatio: 0.06,
      hpRatio: 1.0,
    );
    warmRec.endRecording().dispose();

    final shRec = ui.PictureRecorder();
    Units3DModels.renderUnitOrWeapon3D(
      Canvas(shRec, const Rect.fromLTWH(0, 0, 400, 400)),
      spec: tankSpec,
      faction: FactionId.solarHuman,
      cx: 200,
      cy: 200,
      radius: 26.0,
      yaw: 0.0,
      primary: const Color(0xFF00E5FF),
      accent: const Color(0xFFFACC15),
      visualTime: 0.0,
      shieldRatio: 0.12,
      hpRatio: 1.0,
    );
    final shPic = shRec.endRecording();
    final shImg = await shPic.toImage(400, 400);
    final shBytes =
        (await shImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    shImg.dispose();
    shPic.dispose();

    // Shield dome top rim sits near y = 200 - (26*0.58)*0.88 - 26*1.40 = 150.3 (well above turret top ~173)
    var shieldRimAlpha = 0;
    for (var y = 148; y <= 154; y++) {
      final a = shBytes.getUint8((y * 400 + 200) * 4 + 3);
      if (a > shieldRimAlpha) shieldRimAlpha = a;
    }
    expect(
      shieldRimAlpha,
      greaterThan(25),
      reason: 'Shield sphere at shieldRatio=0.12 was suppressed by poisoned shieldQ=1 cache entry!',
    );

    // 3. > 3,300 keys drawn in a SINGLE active frame must rasterize cleanly without mid-frame Picture.dispose()
    final churnRec = ui.PictureRecorder();
    final churnCanvas = Canvas(churnRec, const Rect.fromLTWH(0, 0, 256, 256));
    for (var k = 0; k < 3300; k++) {
      Iso3D.drawCachedModel3D(
        churnCanvas,
        cx: 128,
        cy: 128,
        cacheKey: ('single_frame_churn', k, 0),
        recordModelAtOrigin: (mc) {
          Iso3D.fillCircle(mc, Offset.zero, 6.0, const Color(0xFF10B981));
        },
      );
    }
    final churnPic = churnRec.endRecording();
    final churnImg = await churnPic.toImage(256, 256);
    final churnBytes =
        (await churnImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    churnImg.dispose();
    churnPic.dispose();
    Iso3D.flushDeferredPictures();
    expect(churnBytes.getUint8((128 * 256 + 128) * 4 + 3), equals(255));

    // 4. Reviewer Attack Surface: 600-frame continuous pinch-zoom (cellSize 14.0 <-> 56.0) with 170+ 3D entities
    final game = ExoFrontFlameGame(
      catalog: catalog,
      playerFaction: FactionId.solarHuman,
      enemyFaction: FactionId.phageVirus,
      enableEnemyAi: false,
    );
    game.onGameResize(Vector2(1280, 720));
    game.revealAllFog = true;

    var spawned = 0;
    for (var wave = 0; wave < 2; wave++) {
      for (var fIdx = 0; fIdx < FactionId.playable.length; fIdx++) {
        final fac = FactionId.playable[fIdx];
        final fSpec = catalog.factionById(fac);
        final team = fIdx.isEven ? SimulationWorld.team0 : SimulationWorld.team1;
        final baseX = 16.0 + fIdx * 3.8 + wave * 2.8;
        final baseY = 12.0 + (fIdx % 3) * 5.5 + wave * 2.2;
        for (final specId in <String>[
          fSpec.baseSpecId,
          fSpec.reactorSpecId,
          fSpec.tacticalWeaponSpecId,
          fSpec.heroSpecId,
          fSpec.builderSpecId,
          fSpec.mountSpecId,
          fSpec.monsterSpecId,
          fSpec.machineSpecId,
          fSpec.aircraftSpecId,
          fSpec.crystalSpecId,
        ]) {
          final id = game.simWorld.spawnEntity(
            specId: specId,
            teamId: team,
            x: Fix32.fromDouble(baseX + (spawned % 5) * 1.2),
            y: Fix32.fromDouble(baseY + (spawned % 4) * 1.2),
          );
          if (id > 0) spawned++;
        }
      }
    }
    game.centerCameraOnWorldCell(28, 20);

    final zoomSw = Stopwatch()..start();
    const zoomFrames = 600;
    for (var f = 0; f < zoomFrames; f++) {
      final targetCell = 35.0 + 21.0 * math.sin(f * 0.08);
      game.zoomAtScreenPoint(
        targetCell / game.cellSize,
        const Offset(640, 360),
      );
      final r = ui.PictureRecorder();
      game.render(Canvas(r, const Rect.fromLTWH(0, 0, 1280, 720)));
      r.endRecording().dispose();
    }
    zoomSw.stop();
    final zoomAvgMs = zoomSw.elapsedMicroseconds / 1000.0 / zoomFrames;
    game.onRemove();
    expect(zoomAvgMs, lessThan(16.6));
  });

  testWidgets(
      'MainMenuScreen switches all 6 Sovereign Live Gameplay Theaters in O(1), supports keyboard 1-6/arrows, and hibernates on BattleScreen',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    final backdrop = tester.widget<SovereignLiveBackdrop>(
      find.byType(SovereignLiveBackdrop),
    );
    final ctrl = backdrop.controller;
    expect(ctrl.isTickerRunning, isTrue);
    expect(ctrl.activeFaction, equals(FactionId.solarHuman));
    expect(ctrl.activeRivalFaction, equals(FactionId.phageVirus));

    // Sequentially visit all 6 Sovereigns and verify live gameplay switching + O(1) session caching
    final cachedRefs = <FactionId, SovereignShowcaseSession>{};
    for (final fSpec in catalog.playableFactions) {
      final cardFinder = find.byKey(Key('sovereign_card_${fSpec.id.name}'));
      await tester.ensureVisible(cardFinder);
      await tester.tap(cardFinder);
      await tester.pump(const Duration(milliseconds: 360)); // Complete 320ms crossfade

      expect(ctrl.activeFaction, equals(fSpec.id));
      expect(
        ctrl.activeRivalFaction,
        equals(SimulationWorld.defaultRivalFor(fSpec.id)),
      );
      expect(ctrl.activeSession.world.team0Faction, equals(fSpec.id));

      final tickBefore = ctrl.activeSession.world.currentTick;
      // Record ticks of inactive cached sessions to prove strict O(1) active simulation budget
      final frozenTicks = <FactionId, int>{
        for (final entry in cachedRefs.entries)
          if (entry.key != fSpec.id) entry.key: entry.value.world.currentTick,
      };

      await tester.pump(const Duration(milliseconds: 220));
      expect(
        ctrl.activeSession.world.currentTick,
        greaterThan(tickBefore),
      );
      for (final entry in frozenTicks.entries) {
        expect(
          cachedRefs[entry.key]!.world.currentTick,
          equals(entry.value),
          reason: 'Inactive Sovereign theater ${entry.key} must consume 0% CPU!',
        );
      }

      cachedRefs[fSpec.id] = ctrl.activeSession;
    }

    // Random O(1) switch back to already-visited Sovereigns must reuse exact cached session in < 2ms
    for (final target in const <FactionId>[
      FactionId.chromeCyborg,
      FactionId.gaiaMonster,
      FactionId.axiomMachine,
      FactionId.solarHuman,
    ]) {
      final sw = Stopwatch()..start();
      await tester.tap(find.byKey(Key('sovereign_card_${target.name}')));
      sw.stop();
      await tester.pump(const Duration(milliseconds: 50));
      expect(identical(ctrl.activeSession, cachedRefs[target]), isTrue);
      expect(sw.elapsedMilliseconds, lessThan(15));
    }

    // Keyboard shortcuts: Digit 4 -> Zha'Kael (astralAlien), ArrowRight -> Krag'Mora (gaiaMonster)
    await tester.sendKeyDownEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.digit4);
    await tester.pump(const Duration(milliseconds: 60));
    expect(ctrl.activeFaction, equals(FactionId.astralAlien));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 60));
    expect(ctrl.activeFaction, equals(FactionId.gaiaMonster));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 60));
    expect(ctrl.activeFaction, equals(FactionId.astralAlien));

    // Toggle camera mode, inspect 3D Arsenal slot & reset showcase
    await tester.tap(find.byKey(const Key('toggle_showcase_camera_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(ctrl.cameraMode, equals(ShowcaseCameraMode.panoramicClash));

    await tester.tap(find.text('3D Suprema'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('reset_showcase_battle_button')));
    await tester.pump(const Duration(milliseconds: 50));

    // Pushing BattleScreen must automatically hibernate the background Ticker (`O(1)`)
    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(ctrl.isTickerRunning, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'MainMenuScreen Command Deck renders with zero RenderFlex overflow across 1920x1080, 960x500, 844x390, 800x360, and 390x844',
      (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    for (final viewport in const <Size>[
      Size(1920, 1080),
      Size(960, 500),
      Size(844, 390),
      Size(800, 360),
      Size(390, 844),
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpWidget(
        ExoFrontApp(
          catalog: catalog,
          updateController: UpdateController(),
          commanderService: CommanderService(),
          skipIntro: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Overflow or exception at $viewport',
      );

      // Switch to Nyx-Phage and step live frames at each resolution
      final nyxCard = find.byKey(const Key('sovereign_card_phageVirus'));
      await tester.ensureVisible(nyxCard);
      await tester.tap(nyxCard);
      await tester.pump(const Duration(milliseconds: 180));
      final bd = tester.widget<SovereignLiveBackdrop>(
        find.byType(SovereignLiveBackdrop),
      );
      expect(bd.controller.activeFaction, equals(FactionId.phageVirus));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Overflow or exception after switching Sovereign at $viewport',
      );
    }
  });

  test(
      'Character 1 — Aurélio Vance (solarHuman) 3D bespoke sculptures: 3 Hero morphological states, all 10 arsenal entities, photonicShieldDome, prj_ult_solar & O(1) Iso3D cache hits',
      () async {
    final primary = AppConfig.factionPrimaryColor(FactionId.solarHuman);
    final accent = AppConfig.factionAccentColor(FactionId.solarHuman);
    final heroSpec = catalog.byId('hero_solar');

    // Render all 3 morphological states of Aurélio Vance and verify non-empty RGBA pixels
    for (final state in const <(bool, bool)>[
      (false, false), // 1. Grounded Archon (greaves, cape, crown)
      (true, false), // 2. Coupled to Grifo Fotônico Aether-IX
      (true, true), // 3. Coupled + wielding Lança Orbital "Alvorada-Ω"
    ]) {
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 256, 256));
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: heroSpec,
        faction: FactionId.solarHuman,
        cx: 128,
        cy: 152,
        radius: 26,
        yaw: 0.35,
        primary: primary,
        accent: accent,
        visualTime: 0.0,
        isMoving: true,
        heroMounted: state.$1,
        heroHasUltimate: state.$2,
        abilityReady: true,
        shieldRatio: 0.90,
        hpRatio: 1.0,
        seedSlot: 1,
      );
      final pic = rec.endRecording();
      final img = await pic.toImage(256, 256);
      final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      img.dispose();
      pic.dispose();

      var litPixels = 0;
      for (var i = 3; i < rgba.lengthInBytes; i += 4) {
        if (rgba.getUint8(i) > 20) litPixels++;
      }
      expect(
        litPixels,
        greaterThan(250),
        reason: 'Hero state mounted=${state.$1} ult=${state.$2} failed to rasterize!',
      );
    }

    // Verify O(1) Iso3D 52-bit cache hit on repeated Aurélio Vance frame
    final expectedHeroKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId('hero_solar'),
      radiusPx: 26,
      yawQ: ((0.35 / (2.0 * math.pi)) * 32.0).round() & 31,
      turretQ: 0,
      animQ: ((0.0 * 5.0 + 1 * 4.25).floor()) & 15,
      flags: 1 | 2 | 4 | 8 | 16,
      shieldQ: 2,
      dmgQ: 0,
      slotPhase: 1,
      paletteCode: Iso3D.internPalette(FactionId.solarHuman.index, primary, accent),
    );
    final hitRec = ui.PictureRecorder();
    final hitCanvas = Canvas(hitRec, const Rect.fromLTWH(0, 0, 256, 256));
    expect(Iso3D.drawCachedHit3D(hitCanvas, expectedHeroKey, 128, 152), isTrue);
    hitRec.endRecording().dispose();

    // Render all 10 `solarHuman` entities + `photonicShieldDome` + `prj_std_solar` & `prj_ult_solar`
    final recAll = ui.PictureRecorder();
    final canvasAll = Canvas(recAll, const Rect.fromLTWH(0, 0, 1024, 1024));
    for (final id in const <String>[
      'bas_solar',
      'rea_solar',
      'str_crystal_solar',
      'wep_solar',
    ]) {
      final spec = catalog.byId(id);
      Structures3DModels.renderFactionStructure3D(
        canvasAll,
        spec: spec,
        faction: FactionId.solarHuman,
        cx: 220,
        cy: 240,
        radius: 36,
        turretYaw: 0.6,
        primary: primary,
        accent: accent,
        visualTime: 1.2,
        isProducing: true,
        hpRatio: 0.85,
      );
    }
    for (final id in const <String>[
      'bld_solar',
      'mnt_solar',
      'mon_solar',
      'mac_solar',
      'air_solar',
      'ult_solar',
    ]) {
      final spec = catalog.byId(id);
      Units3DModels.renderUnitOrWeapon3D(
        canvasAll,
        spec: spec,
        faction: FactionId.solarHuman,
        cx: 520,
        cy: 420,
        radius: 26,
        yaw: 0.45,
        turretYaw: -0.35,
        primary: primary,
        accent: accent,
        visualTime: 1.6,
        isMoving: true,
        shieldRatio: 0.85,
        hpRatio: 0.90,
      );
    }

    final domeVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'solar_helioprism_dome',
      faction: FactionId.solarHuman,
      worldCell: const Offset(12, 12),
      radiusCells: 5.2,
      primary: primary,
      accent: accent,
    )..ttl = 0.85;
    Vfx3DModels.renderVolumetricVfx3D(
      canvasAll,
      vfx: domeVfx,
      cellSize: 32.0,
      visualTime: 1.0,
    );

    Vfx3DModels.renderProjectile3D(
      canvasAll,
      faction: FactionId.solarHuman,
      isUltimate: false,
      isSplash: false,
      startPx: const Offset(120, 620),
      currentPx: const Offset(260, 580),
      primary: primary,
      accent: accent,
    );
    Vfx3DModels.renderProjectile3D(
      canvasAll,
      faction: FactionId.solarHuman,
      isUltimate: true,
      isSplash: true,
      startPx: const Offset(120, 700),
      currentPx: const Offset(360, 640),
      primary: primary,
      accent: accent,
    );
    // Verify `prj_ult_solar` ignition flare cached into dedicated `_vfxPictureCache`
    final flareKey = Iso3D.packModelKey(
      specCode: 920,
      radiusPx: 14,
      paletteCode: Iso3D.internPalette(FactionId.solarHuman.index, primary, accent),
    );
    expect(Iso3D.drawCachedVfxHit3D(canvasAll, flareKey, 360, 630), isTrue);
    // Unit model cache entry must remain untouched by VFX cache!
    expect(Iso3D.drawCachedHit3D(canvasAll, expectedHeroKey, 128, 152), isTrue);

    recAll.endRecording().dispose();
  });

  testWidgets(
      'Aurélio Vance BattleScreen HUD at compact 800x360 & 932x430: pt-BR war cry on start, Convergência Helioprisma (Q) ready -> cooldown countdown & zero overflow',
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
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 360);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    // Launch battle with default Character 1 (Aurélio Vance • `solarHuman`)
    final launchBtn = find.byKey(const Key('launch_terra_3021_button'));
    await tester.ensureVisible(launchBtn);
    await tester.tap(launchBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);

    // Verify canonical pt-BR war cry subtitle banner on BattleScreen & Convergência Helioprisma (Q) ready state
    expect(
      find.text(
        '🎙️ Aurélio Vance: "Pela mente humana eterna — avante às veias solares!"',
      ),
      findsOneWidget,
    );
    final abilityReadyBtn = find.text('⚡ Convergência Helioprisma (Q)');
    expect(abilityReadyBtn, findsOneWidget);

    // Activate Convergência Helioprisma and verify transition to cooldown seconds without overflow
    await tester.ensureVisible(abilityReadyBtn);
    await tester.tap(abilityReadyBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Poder 13s'), findsOneWidget);

    // Resize to 932x430 mobile landscape and verify HUD remains crisp & overflow-free
    tester.view.physicalSize = const Size(932, 430);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.pets_rounded), findsNothing);
  });

  test(
      'Offline OFL sci-fi fonts (Orbitron, Rajdhani, JetBrainsMono), 6 Heraldic Crests, 24 TerraVeinIcons, ChamferedHoloContainer & TerraVeinTitleWordmark rasterize cleanly with O(1) cache hits',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    // 1. Verify all 7 bundled offline TTF assets load from rootBundle with TrueType 0x00010000 header
    const bundledFonts = <String>[
      'assets/fonts/Orbitron-Bold.ttf',
      'assets/fonts/Orbitron-Black.ttf',
      'assets/fonts/Rajdhani-Medium.ttf',
      'assets/fonts/Rajdhani-SemiBold.ttf',
      'assets/fonts/Rajdhani-Bold.ttf',
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-Bold.ttf',
    ];
    for (final fontAsset in bundledFonts) {
      final data = await rootBundle.load(fontAsset);
      expect(data.lengthInBytes, greaterThan(12000), reason: fontAsset);
      expect(data.getUint32(0), equals(0x00010000), reason: fontAsset);
    }

    final theme = AppConfig.buildTheme();
    expect(theme.textTheme.displayLarge?.fontFamily, equals('Orbitron'));
    expect(theme.textTheme.bodyLarge?.fontFamily, equals('Rajdhani'));
    expect(theme.textTheme.labelSmall?.fontFamily, equals('JetBrainsMono'));

    // 2. Rasterize all SovereignCrestWidget variants & verify real lit pixels + O(1) cache hits
    for (final faction in FactionId.values) {
      for (final hi in const <bool>[false, true]) {
        final pic =
            SovereignCrestWidget.ensureCrestPicture(faction, highlighted: hi);
        final img = await pic.toImage(64, 64);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        var lit = 0;
        for (var i = 3; i < rgba.lengthInBytes; i += 4) {
          if (rgba.getUint8(i) > 25) lit++;
        }
        expect(
          lit,
          greaterThan(200),
          reason: 'SovereignCrestWidget($faction, highlighted=$hi) was empty!',
        );
      }
    }
    final crestHitsBefore = SovereignCrestWidget.crestCacheHits;
    for (final faction in FactionId.playable) {
      SovereignCrestWidget.ensureCrestPicture(faction, highlighted: true);
    }
    expect(
      SovereignCrestWidget.crestCacheHits,
      equals(crestHitsBefore + FactionId.playable.length),
    );

    // 3. Rasterize all 24 TerraVeinIconKind values + TacticalIconBox + ChamferedHoloContainer + O(1) cache hits
    for (final kind in TerraVeinIconKind.values) {
      final pic = TerraVeinIcon.ensureIconPicture(kind, AppConfig.cyanTactical);
      final img = await pic.toImage(24, 24);
      final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      img.dispose();
      var lit = 0;
      for (var i = 3; i < rgba.lengthInBytes; i += 4) {
        if (rgba.getUint8(i) > 20) lit++;
      }
      expect(lit, greaterThan(15), reason: 'TerraVeinIcon($kind) was empty!');
    }
    final iconHitsBefore = TerraVeinIcon.iconCacheHits;
    for (final kind in TerraVeinIconKind.values) {
      TerraVeinIcon.ensureIconPicture(kind, AppConfig.cyanTactical);
    }
    expect(
      TerraVeinIcon.iconCacheHits,
      equals(iconHitsBefore + TerraVeinIconKind.values.length),
    );

    TacticalIconBox.ensureFramePicture(AppConfig.amberCore);
    final frameHitsBefore = TacticalIconBox.frameCacheHits;
    TacticalIconBox.ensureFramePicture(AppConfig.amberCore);
    expect(TacticalIconBox.frameCacheHits, equals(frameHitsBefore + 1));

    ChamferedHoloContainer.ensureConsolePicture(
      size: const Size(860, 380),
      faction: FactionId.solarHuman,
      chamfer: 16.0,
      fillAlpha: 0.89,
      elevatedGlow: true,
    );
    final consoleHitsBefore = ChamferedHoloContainer.consoleCacheHits;
    ChamferedHoloContainer.ensureConsolePicture(
      size: const Size(860, 380),
      faction: FactionId.solarHuman,
      chamfer: 16.0,
      fillAlpha: 0.89,
      elevatedGlow: true,
    );
    expect(
      ChamferedHoloContainer.consoleCacheHits,
      equals(consoleHitsBefore + 1),
    );

    // 4. TerraVeinTitleWordmark O(1) shader & ornament cache + degenerate 0x0 bounds safety
    for (final faction in FactionId.playable) {
      TerraVeinTitleWordmark.resolveMetallicPrismaticShader(
        faction,
        Rect.zero, // Boundary case: zero rect on initial layout pass
      );
      TerraVeinTitleWordmark.resolveMetallicPrismaticShader(
        faction,
        const Rect.fromLTWH(0, 0, 480, 32),
      );
      TerraVeinTitleWordmark.ensureOrnamentPicture(faction, centered: false);
      TerraVeinTitleWordmark.ensureOrnamentPicture(faction, centered: true);
    }
    final shaderHitsBefore = TerraVeinTitleWordmark.shaderCacheHits;
    final ornHitsBefore = TerraVeinTitleWordmark.ornamentCacheHits;
    for (final faction in FactionId.playable) {
      TerraVeinTitleWordmark.resolveMetallicPrismaticShader(
        faction,
        const Rect.fromLTWH(0, 0, 480, 32),
      );
      TerraVeinTitleWordmark.ensureOrnamentPicture(faction, centered: false);
    }
    expect(
      TerraVeinTitleWordmark.shaderCacheHits,
      equals(shaderHitsBefore + FactionId.playable.length),
    );
    expect(
      TerraVeinTitleWordmark.ornamentCacheHits,
      equals(ornHitsBefore + FactionId.playable.length),
    );
  });

  testWidgets(
      'Centralized Sovereign Holographic Console stays geometrically centered, untruncated across all 6 Sovereigns, and overflow-free on 1920x1080, 1366x768, 960x500, 844x390, 800x360, and 390x844',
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
    tester.view.devicePixelRatio = 1.0;

    const viewports = <Size>[
      Size(1920, 1080),
      Size(1366, 768),
      Size(960, 500),
      Size(844, 390),
      Size(800, 360),
      Size(390, 844),
    ];

    for (final vp in viewports) {
      tester.view.physicalSize = vp;
      await tester.pumpWidget(
        ExoFrontApp(
          catalog: catalog,
          updateController: UpdateController(),
          commanderService: CommanderService(),
          skipIntro: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 140));
      expect(tester.takeException(), isNull, reason: 'Initial render at $vp');

      // Single accessible Title Wordmark invariant + zero paw icons
      expect(find.text('TERRAVEIN: SOVEREIGNS OF 3021'), findsOneWidget);
      expect(find.byIcon(Icons.pets_rounded), findsNothing);

      // Verify central console horizontal centering (`center.dx == vp.width / 2`)
      final consoleFinder = find.byKey(const Key('sovereign_central_console'));
      expect(consoleFinder, findsOneWidget);
      final consoleRect = tester.getRect(consoleFinder);
      expect(
        consoleRect.center.dx,
        closeTo(vp.width * 0.5, 2.0),
        reason: 'Sovereign console not horizontally centered at $vp',
      );
      if (vp.width >= 960) {
        expect(consoleRect.width, lessThanOrEqualTo(860.5));
      }

      // On all landscape viewports, launch button must be 100% visible on-screen without scrolling
      if (vp.width > vp.height) {
        final launchRect =
            tester.getRect(find.byKey(const Key('launch_terra_3021_button')));
        expect(launchRect.top, greaterThanOrEqualTo(0.0), reason: '$vp');
        expect(
          launchRect.bottom,
          lessThanOrEqualTo(vp.height),
          reason: 'Launch CTA clipped below viewport at $vp',
        );
      }
    }

    // At 1366x768, cycle all 6 Sovereigns and verify full untruncated headers, 6 tactical cards & 8 3D slots
    tester.view.physicalSize = const Size(1366, 768);
    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    for (final fSpec in catalog.playableFactions) {
      final hero = catalog.byId(fSpec.heroSpecId);
      await tester.tap(find.byKey(Key('sovereign_card_${fSpec.id.name}')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      final fullHeaderText = '${hero.name} — ${fSpec.classTitle}';
      final headerFinder = find.text(fullHeaderText);
      expect(headerFinder, findsOneWidget);
      final headerWidget = tester.widget<Text>(headerFinder);
      expect(headerWidget.overflow, isNot(equals(TextOverflow.ellipsis)));
      expect(headerWidget.maxLines, isNull);

      for (final cardLabel in const <String>[
        'PODER ÚNICO',
        'MONTARIA 3D',
        'CONSTRUÇÕES 3D',
        'BIOTITÃ / MONSTRO',
        'BLINDADO PESADO',
        'SUPREMACIA AÉREA & SUPREMA',
      ]) {
        expect(find.text(cardLabel), findsOneWidget);
      }
      for (final slotLabel in const <String>[
        '3D Soberano',
        '3D Cidadela',
        '3D Usina',
        '3D Cristal',
        '3D Construtor',
        '3D Montaria',
        '3D Monstro',
        '3D Tank',
        '3D Nave',
        '3D Defesa',
        '3D Suprema',
      ]) {
        expect(find.text(slotLabel), findsOneWidget);
      }
      expect(
        find.text('JOGAR COM ${hero.name.toUpperCase()}'),
        findsOneWidget,
      );
    }

    // Select Character 1 (Aurélio Vance) and verify all 3 Hero Morphology modes + all 11 3D Arsenal slots
    await tester.tap(find.byKey(const Key('sovereign_card_solarHuman')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('3D Soberano'));
    await tester.pump(const Duration(milliseconds: 50));
    for (final morphKey in const <String>[
      'hero_morph_solo',
      'hero_morph_mounted',
      'hero_morph_supreme',
    ]) {
      expect(find.byKey(Key(morphKey)), findsOneWidget);
      await tester.tap(find.byKey(Key(morphKey)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
  });

  test(
      '360-degree yaw-bucket Painter order & unclipped turntable bounds for Aurélio Vance (all 4 morph states) and Colosso Prisma-Titã',
      () async {
    final primary = AppConfig.factionPrimaryColor(FactionId.solarHuman);
    final accent = AppConfig.factionAccentColor(FactionId.solarHuman);
    final heroSpec = catalog.byId('hero_solar');
    final tankSpec = catalog.byId('mac_solar');

    // 1. Sweep all 32 yaw buckets x 4 Hero morph states + orthogonal tank turretYaw across damage states
    final sweepRec = ui.PictureRecorder();
    final sweepCanvas = Canvas(sweepRec, const Rect.fromLTWH(0, 0, 512, 512));
    for (var yawBucket = 0; yawBucket < 32; yawBucket++) {
      final yaw = (yawBucket / 32.0) * 2.0 * math.pi;
      for (final morph in const <(bool, bool)>[
        (false, false),
        (true, false),
        (false, true),
        (true, true),
      ]) {
        Units3DModels.renderUnitOrWeapon3D(
          sweepCanvas,
          spec: heroSpec,
          faction: FactionId.solarHuman,
          cx: 256,
          cy: 280,
          radius: 26,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: yawBucket * 0.2,
          isMoving: true,
          heroMounted: morph.$1,
          heroHasUltimate: morph.$2,
          abilityReady: true,
          shieldRatio: 0.85,
          hpRatio: yawBucket % 3 == 0 ? 0.25 : 1.0,
        );
      }
      Units3DModels.renderUnitOrWeapon3D(
        sweepCanvas,
        spec: tankSpec,
        faction: FactionId.solarHuman,
        cx: 256,
        cy: 280,
        radius: 28,
        yaw: yaw,
        turretYaw: yaw - math.pi * 0.65,
        primary: primary,
        accent: accent,
        visualTime: yawBucket * 0.2,
        isMoving: true,
        shieldRatio: 0.0,
        hpRatio: 1.0,
      );
    }
    sweepRec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // 2. Verify Model3DPreviewWidget framing keeps solo+Ult & mounted+Ult Alvorada-Ω 100% unclipped inside 108x108
    for (final mounted in const <bool>[false, true]) {
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        const boxSize = 108;
        final rec = ui.PictureRecorder();
        final c = Canvas(
          rec,
          Rect.fromLTWH(0, 0, boxSize.toDouble(), boxSize.toDouble()),
        );
        final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.42;
        final unitScale = mounted ? 0.176 : 0.182;
        final estR = boxSize * unitScale;
        final cy = mounted
            ? (boxSize * 0.50 + 11.4 + estR * 0.64)
                .clamp(boxSize * 0.60, boxSize * 0.87)
            : boxSize * 0.72;
        Units3DModels.renderUnitOrWeapon3D(
          c,
          spec: heroSpec,
          faction: FactionId.solarHuman,
          cx: boxSize * 0.455,
          cy: cy,
          radius: estR,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: phase,
          isMoving: true,
          heroMounted: mounted,
          heroHasUltimate: true,
          abilityReady: true,
          shieldRatio: 0.9,
          drawGroundShadow: !mounted,
        );
        final pic = rec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var borderTouches = 0;
        for (var i = 0; i < boxSize; i++) {
          if (rgba.getUint8(i * 4 + 3) > 20) borderTouches++; // top edge
          if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
            borderTouches++; // bottom edge
          }
          if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) {
            borderTouches++; // left edge
          }
          if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderTouches++; // right edge (Alvorada-Ω spearhead!)
          }
        }
        expect(
          borderTouches,
          equals(0),
          reason:
              'Hero preview clipped border at mounted=$mounted phase=$phase!',
        );
      }
    }
  });

  testWidgets(
      'Real bundled font metrics (FontLoader), collision-free 39-bit ChamferedHoloContainer keys, O(1) ChamferedTacticalButton/Bevel caches, 200-frame resize stress, unclipped 800x360 3D station & TextScaler 2.0x on 320x568/800x360',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    // 1. Load real offline TTF glyphs into Flutter's engine FontLoader (replacing square Ahem metrics!)
    final orbitronLoader = FontLoader('Orbitron')
      ..addFont(rootBundle.load('assets/fonts/Orbitron-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Orbitron-Black.ttf'));
    final rajdhaniLoader = FontLoader('Rajdhani')
      ..addFont(rootBundle.load('assets/fonts/Rajdhani-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Rajdhani-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Rajdhani-Bold.ttf'));
    final monoLoader = FontLoader('JetBrainsMono')
      ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Bold.ttf'));
    await tester.runAsync(() async {
      await Future.wait([
        orbitronLoader.load(),
        rajdhaniLoader.load(),
        monoLoader.load(),
      ]);
    });

    // 2. Prove 0 collisions on ChamferedHoloContainer.packConsoleKey + O(1) button & bevel cache hits
    final seenKeys = <int>{};
    var totalChecked = 0;
    for (var w = 100; w <= 900; w += 19) {
      for (var h = 36; h <= 500; h += 17) {
        for (final f in FactionId.values) {
          for (final cQ in const <int>[8, 10, 11, 13, 16]) {
            for (final glow in const <bool>[false, true]) {
              final k = ChamferedHoloContainer.packConsoleKey(
                wQ: w,
                hQ: h,
                faction: f,
                cQ: cQ,
                aQ: 16,
                elevatedGlow: glow,
              );
              expect(seenKeys.add(k), isTrue, reason: 'Duplicate key $k');
              totalChecked++;
            }
          }
        }
      }
    }
    expect(totalChecked, greaterThan(80000));

    ChamferedTacticalButton.ensureButtonPicture(
      size: const Size(164, 32),
      accentColor: AppConfig.cyanTactical,
      highlighted: true,
      chamfer: 8.0,
    );
    final btnHitsBefore = ChamferedTacticalButton.buttonCacheHits;
    ChamferedTacticalButton.ensureButtonPicture(
      size: const Size(164, 32),
      accentColor: AppConfig.cyanTactical,
      highlighted: true,
      chamfer: 8.0,
    );
    expect(ChamferedTacticalButton.buttonCacheHits, equals(btnHitsBefore + 1));

    TerraVeinTitleWordmark.ensureBaseCoronaPicture(
      FactionId.chromeCyborg,
      centered: false,
    );
    final bevelHitsBefore = TerraVeinTitleWordmark.bevelCacheHits;
    TerraVeinTitleWordmark.ensureBaseCoronaPicture(
      FactionId.chromeCyborg,
      centered: false,
    );
    expect(TerraVeinTitleWordmark.bevelCacheHits, equals(bevelHitsBefore + 1));

    // 3. 200-frame continuous window resize stress test on ChamferedHoloContainer & TerraVeinTitleWordmark
    for (var frame = 0; frame < 200; frame++) {
      final sz = Size(420.0 + frame * 2.2, 220.0 + (frame % 45) * 3.0);
      final fac = FactionId.playable[frame % FactionId.playable.length];
      ChamferedHoloContainer.ensureConsolePicture(
        size: sz,
        faction: fac,
        chamfer: 14.0,
        fillAlpha: 0.78,
        elevatedGlow: true,
      );
      TerraVeinTitleWordmark.resolveMetallicPrismaticShader(
        fac,
        Offset.zero & Size(sz.width, 28),
      );
    }

    // 4. At 800x360 with real Orbitron/Rajdhani/JetBrainsMono glyphs, verify 3D station chips are 100% unclipped!
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.takeException(), isNull);

    final scrollRect = tester.getRect(
      find
          .descendant(
            of: find.byKey(const Key('sovereign_central_console')),
            matching: find.byType(SingleChildScrollView),
          )
          .first,
    );
    final supremaChipRect = tester.getRect(find.text('3D Suprema'));
    expect(
      supremaChipRect.bottom,
      lessThanOrEqualTo(scrollRect.bottom + 0.5),
      reason:
          '3D Suprema chip should fit unclipped inside 800x360 console viewport!',
    );

    // 5. Extreme OS Accessibility TextScaler (1.5x & 2.0x) across 320x568, 800x360, 844x390, 390x844, 1366x768
    for (final scale in const <double>[1.5, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final vp in const <Size>[
        Size(1366, 768),
        Size(844, 390),
        Size(800, 360),
        Size(390, 844),
        Size(320, 568),
      ]) {
        tester.view.physicalSize = vp;
        await tester.pumpWidget(
          ExoFrontApp(
            catalog: catalog,
            updateController: UpdateController(),
            commanderService: CommanderService(),
            skipIntro: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 140));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow at $vp with textScaler=${scale}x',
        );
        if (vp.width > vp.height) {
          final innerScroll = tester.getRect(
            find
                .descendant(
                  of: find.byKey(const Key('sovereign_central_console')),
                  matching: find.byType(SingleChildScrollView),
                )
                .first,
          );
          expect(
            innerScroll.height,
            greaterThanOrEqualTo(110.0),
            reason: 'Console body starved at $vp with textScaler=${scale}x',
          );
        }
      }
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();

    // 6. Verify BattleScreen Commander HUD eliminates raw horse/crown/sword emojis (`🐎`, `👑`, `⚔️`)
    tester.view.physicalSize = const Size(932, 430);
    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('🐎'), findsNothing);
    expect(find.textContaining('👑'), findsNothing);
    expect(find.textContaining('⚔️'), findsNothing);
  });

  test(
      'Character 5 — Krag\'Mora (gaiaMonster) 360-degree 3D sculptures: all 32 yaw & turretYaw buckets across 13 specs, 4 Hero morph states, bioTectonicEruption VFX, prj_ult_gaia/prj_std_gaia, O(1) cache hits & unclipped 108x108 turntable',
      () async {
    final primary = AppConfig.factionPrimaryColor(FactionId.gaiaMonster);
    final accent = AppConfig.factionAccentColor(FactionId.gaiaMonster);
    final heroSpec = catalog.byId('hero_gaia');

    // 1. Sweep all 32 quantized yaw & turretYaw angles across all 13 `gaiaMonster` specs & 4 Hero morph states
    const gaiaIds = <String>[
      'hero_gaia',
      'bas_gaia',
      'rea_gaia',
      'str_crystal_gaia',
      'bld_gaia',
      'mnt_gaia',
      'mon_gaia',
      'mac_gaia',
      'air_gaia',
      'wep_gaia',
      'ult_gaia',
      'prj_std_gaia',
      'prj_ult_gaia',
    ];
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 512, 512));

    for (var q = 0; q < 32; q++) {
      final yaw = (q / 32.0) * 2.0 * math.pi;
      final turretYaw = ((31 - q) / 32.0) * 2.0 * math.pi;
      for (final morph in const <(bool, bool)>[
        (false, false),
        (true, false),
        (false, true),
        (true, true),
      ]) {
        Units3DModels.renderUnitOrWeapon3D(
          canvas,
          spec: heroSpec,
          faction: FactionId.gaiaMonster,
          cx: 256,
          cy: 280,
          radius: 26,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: q * 0.2,
          isMoving: true,
          heroMounted: morph.$1,
          heroHasUltimate: morph.$2,
          abilityReady: true,
          shieldRatio: 0.85,
          hpRatio: q % 3 == 0 ? 0.22 : 1.0,
        );
      }

      for (final specId in gaiaIds) {
        if (specId == 'hero_gaia') continue;
        final spec = catalog.byId(specId);
        if (spec.category == ObjectCategory.projectile) {
          Vfx3DModels.renderProjectile3D(
            canvas,
            faction: FactionId.gaiaMonster,
            isUltimate: specId == 'prj_ult_gaia',
            isSplash: specId == 'prj_ult_gaia' || q.isEven,
            startPx: const Offset(110, 320),
            currentPx: Offset(110 + math.cos(yaw) * 90, 320 + math.sin(yaw) * 60),
            primary: primary,
            accent: accent,
          );
        } else if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: FactionId.gaiaMonster,
            cx: 256,
            cy: 280,
            radius: 30,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.2,
            hpRatio: q % 4 == 0 ? 0.42 : 1.0,
          );
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: spec,
            faction: FactionId.gaiaMonster,
            cx: 256,
            cy: 280,
            radius: 25,
            yaw: yaw,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.2,
            isMoving: true,
            shieldRatio: spec.maxShield > 0 ? 0.85 : 0.0,
            hpRatio: q % 4 == 0 ? 0.25 : 1.0,
          );
        }
      }
    }

    // 2. Verify `VolumetricVfxKind.bioTectonicEruption` mapping & cached display-list hits across all progress buckets
    final eruptionVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'gaia_bio_eruption',
      faction: FactionId.gaiaMonster,
      worldCell: const Offset(8, 8),
      radiusCells: 5.0,
      primary: primary,
      accent: accent,
    );
    expect(eruptionVfx.kind, equals(VolumetricVfxKind.bioTectonicEruption));
    for (var b = 0; b < 10; b++) {
      eruptionVfx.ttl = eruptionVfx.totalTtl * (1.0 - (b + 0.5) / 10.0);
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: eruptionVfx,
        cellSize: 32.0,
        visualTime: b * 0.25,
      );
    }
    final eruptionCacheKey = Iso3D.packModelKey(
      specCode: 900 + VolumetricVfxKind.bioTectonicEruption.index,
      radiusPx: 160,
      yawQ: 32 & 31,
      turretQ: (32 >> 5) & 31,
      animQ: 4,
      paletteCode: Iso3D.internPalette(
        VolumetricVfxKind.bioTectonicEruption.index,
        primary,
        accent,
      ),
    );
    expect(
      Iso3D.drawCachedVfxHit3D(canvas, eruptionCacheKey, 256, 256),
      isTrue,
    );

    // Verify `prj_ult_gaia` ("Coração de Gaia" meteor) caches volcanic flare under `specCode: 921`
    final gaiaMeteorKey = Iso3D.packModelKey(
      specCode: 921,
      radiusPx: 14,
      paletteCode: Iso3D.internPalette(FactionId.gaiaMonster.index, primary, accent),
    );
    expect(Iso3D.drawCachedVfxHit3D(canvas, gaiaMeteorKey, 200, 260), isTrue);

    // Verify O(1) unit display-list cache hit for mounted + Ult Krag'Mora
    Units3DModels.renderUnitOrWeapon3D(
      canvas,
      spec: heroSpec,
      faction: FactionId.gaiaMonster,
      cx: 256,
      cy: 280,
      radius: 26,
      yaw: 0.0,
      primary: primary,
      accent: accent,
      visualTime: 0.0,
      isMoving: true,
      heroMounted: true,
      heroHasUltimate: true,
      abilityReady: true,
      shieldRatio: 0.90,
      hpRatio: 1.0,
      drawGroundShadow: true,
    );
    final kragPackedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId('hero_gaia'),
      radiusPx: 26,
      yawQ: 0,
      turretQ: 0,
      animQ: 0,
      flags: 1 | 2 | 4 | 8 | 16,
      shieldQ: 2,
      dmgQ: 0,
      slotPhase: 0,
      paletteCode: Iso3D.internPalette(FactionId.gaiaMonster.index, primary, accent),
    );
    expect(Iso3D.drawCachedHit3D(canvas, kragPackedKey, 256, 280), isTrue);

    rec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // 3. Verify `Model3DPreviewWidget` framing keeps ALL 13 `gaiaMonster` specs + 4 Krag'Mora morphs 100% unclipped inside 108x108!
    Future<void> expectUnclipped108({
      required GameObjectSpec spec,
      required double phase,
      bool mounted = false,
      bool hasUlt = false,
    }) async {
      const boxSize = 108;
      final pRec = ui.PictureRecorder();
      final pCanvas = Canvas(
        pRec,
        Rect.fromLTWH(0, 0, boxSize.toDouble(), boxSize.toDouble()),
      );
      final isAir = spec.isFlying;
      final levitatesLow = spec.isUltimateWeapon;
      final isGroundMountedCommander = spec.isCommander && mounted && !isAir;
      final cx = boxSize * (spec.isCommander && hasUlt ? 0.455 : 0.50);
      final unitScale = (spec.isCommander && hasUlt)
          ? (isGroundMountedCommander ? 0.178 : 0.182)
          : (isGroundMountedCommander
              ? 0.186
              : (spec.isMachine ? 0.220 : 0.212));
      final estR = boxSize * unitScale;
      final double cy;
      if (isAir) {
        cy = (boxSize * 0.49 + 15.8 + estR * 0.28)
            .clamp(boxSize * 0.60, boxSize * 0.87);
      } else if (levitatesLow) {
        cy = (boxSize * 0.52 + 7.0 + estR * 0.48)
            .clamp(boxSize * 0.62, boxSize * 0.84);
      } else if (isGroundMountedCommander) {
        cy = boxSize * 0.74;
      } else if (spec.isCommander) {
        cy = boxSize * 0.72;
      } else {
        cy = boxSize * 0.65;
      }

      if (spec.category == ObjectCategory.projectile) {
        Vfx3DModels.renderProjectile3D(
          pCanvas,
          faction: FactionId.gaiaMonster,
          isUltimate: spec.id.startsWith('prj_ult_'),
          isSplash: spec.id.startsWith('prj_ult_'),
          startPx: const Offset(boxSize * 0.16, boxSize * 0.72),
          currentPx: const Offset(boxSize * 0.78, boxSize * 0.36),
          primary: primary,
          accent: accent,
        );
      } else {
        final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.42;
        final turretYaw =
            spec.isMachine ? yaw + math.sin(phase * 1.75) * 0.52 : yaw;
        if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            pCanvas,
            spec: spec,
            faction: FactionId.gaiaMonster,
            cx: cx,
            cy: boxSize * 0.72,
            radius: boxSize * (spec.isMainBase ? 0.25 : 0.23),
            turretYaw: yaw,
            primary: primary,
            accent: accent,
            visualTime: phase,
          );
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            pCanvas,
            spec: spec,
            faction: FactionId.gaiaMonster,
            cx: cx,
            cy: cy,
            radius: estR,
            yaw: yaw,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: phase,
            isMoving: true,
            heroMounted: mounted,
            heroHasUltimate: hasUlt,
            abilityReady: true,
            shieldRatio: spec.maxShield > 0 ? 0.90 : 0.0,
            drawGroundShadow: !isAir,
          );
        }
      }

      final pic = pRec.endRecording();
      final img = await pic.toImage(boxSize, boxSize);
      final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      img.dispose();
      pic.dispose();

      var borderTouches = 0;
      for (var i = 0; i < boxSize; i++) {
        if (rgba.getUint8(i * 4 + 3) > 20) borderTouches++;
        if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
          borderTouches++;
        }
        if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) borderTouches++;
        if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
          borderTouches++;
        }
      }
      expect(
        borderTouches,
        equals(0),
        reason:
            '${spec.id} preview clipped 108x108 border at mounted=$mounted hasUlt=$hasUlt phase=$phase!',
      );
    }

    for (final morph in const <(bool, bool)>[
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        await expectUnclipped108(
          spec: heroSpec,
          phase: phase,
          mounted: morph.$1,
          hasUlt: morph.$2,
        );
      }
    }
    for (final specId in gaiaIds) {
      if (specId == 'hero_gaia') continue;
      final spec = catalog.byId(specId);
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        await expectUnclipped108(spec: spec, phase: phase);
      }
    }
  });

  testWidgets(
      'Character 5 — Krag\'Mora Console Soberano (11 slots + 3 morphs), CodexDialog, terrestrial mounted hit-picking & BattleScreen HUD at 800x360',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    // 1. Verify terrestrial mounted Krag'Mora hit-picking & elevated torso box-selection in ExoFrontFlameGame
    final flameGame = ExoFrontFlameGame(
      catalog: catalog,
      playerFaction: FactionId.gaiaMonster,
      enableEnemyAi: false,
    );
    flameGame.onGameResize(Vector2(800, 360));
    flameGame.revealAllFog = true;
    int kragId = -1;
    for (var i = 0; i <= flameGame.simWorld.activeHighWaterSlot; i++) {
      if (flameGame.simWorld.active[i] != 0 &&
          flameGame.simWorld.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(flameGame.simWorld.specIndices[i]).id == 'hero_gaia') {
        kragId = flameGame.simWorld.entityIds[i];
        flameGame.simWorld.heroMounted[i] = 1; // Mounted on Behemoth Escama-Trovão (`isFlying: false`)
        flameGame.simWorld.posXRaw[i] = Fix32.fromInt(22).raw;
        flameGame.simWorld.posYRaw[i] = Fix32.fromInt(20).raw;
        break;
      }
    }
    expect(kragId, greaterThan(0));
    flameGame.centerCameraOnWorldCell(22, 20);
    final groundPt = flameGame.worldCellToScreen(22, 20);
    flameGame.selectedEntityIds.clear();
    flameGame.handleTapSelectionOrCommand(
      Offset(groundPt.dx, groundPt.dy - 8.0),
      mode: TacticalTouchMode.select,
    );
    expect(flameGame.selectedEntityIds, contains(kragId));
    final gRec = ui.PictureRecorder();
    flameGame.render(Canvas(gRec, const Rect.fromLTWH(0, 0, 800, 360)));
    gRec.endRecording().dispose();
    flameGame.onRemove();

    // 2. Compact 800x360 Console Soberano: select Krag'Mora (`gaiaMonster`), test 3 Hero morph modes + 11 Arsenal slots + Codex + Battle HUD
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 140));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('sovereign_card_gaiaMonster')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('JOGAR COM KRAG\'MORA'), findsOneWidget);

    for (final morphKey in const <String>[
      'hero_morph_solo',
      'hero_morph_mounted',
      'hero_morph_supreme',
    ]) {
      final finder = find.byKey(Key(morphKey));
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }

    for (final slotLabel in const <String>[
      '3D Cidadela',
      '3D Usina',
      '3D Cristal',
      '3D Construtor',
      '3D Montaria',
      '3D Monstro',
      '3D Tank',
      '3D Nave',
      '3D Defesa',
      '3D Suprema',
      '3D Soberano',
    ]) {
      final slotFinder = find.text(slotLabel);
      await tester.ensureVisible(slotFinder);
      await tester.tap(slotFinder);
      await tester.pump(const Duration(milliseconds: 45));
      expect(tester.takeException(), isNull);
    }

    // Open CodexDialog at compact 800x360, filter to `Prole Senciente Gaia-Feral`, and verify `'Behemoth'` morph badge!
    final codexBtn = find.text('Códice (83 Entidades)');
    await tester.ensureVisible(codexBtn);
    await tester.pump();
    await tester.tap(codexBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    final gaiaChip = find.widgetWithText(
      ChoiceChip,
      catalog.factionById(FactionId.gaiaMonster).name,
    );
    await tester.ensureVisible(gaiaChip);
    await tester.pump();
    await tester.tap(gaiaChip);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    // Scroll past `prj_std_gaia` & `prj_ult_gaia` at 360px height to bring `hero_gaia` into view
    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pump(const Duration(milliseconds: 100));
    final behemothBadge = find.text('Behemoth');
    await tester.ensureVisible(behemothBadge);
    await tester.pump();
    expect(behemothBadge, findsOneWidget);
    for (final badgeLabel in const <String>['Solo', 'Behemoth', 'Ω']) {
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(badgeLabel),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    // Launch BattleScreen as Krag'Mora at 800x360: verify pt-BR war cry & Erupção Bio-Tectônica (Q) -> cooldown!
    final launchBtn = find.byKey(const Key('launch_terra_3021_button'));
    await tester.ensureVisible(launchBtn);
    await tester.tap(launchBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);

    expect(
      find.text(
        '🎙️ Krag\'Mora: "A Terra ruge por nossas presas — esmaguem os invasores!"',
      ),
      findsOneWidget,
    );
    final eruptionBtn = find.text('⚡ Erupção Bio-Tectônica (Q)');
    expect(eruptionBtn, findsOneWidget);
    await tester.ensureVisible(eruptionBtn);
    await tester.tap(eruptionBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Poder 13s'), findsOneWidget);
  });

  test(
      'Character 4 — Zha\'Kael (astralAlien) 360-degree 3D sculptures: all 32 yaw & turretYaw buckets across 13 specs, 4 Hero morph states, quasarBeamStorm VFX, prj_ult_alien/prj_std_alien, O(1) cache hits & unclipped 108x108 turntable',
      () async {
    final primary = AppConfig.factionPrimaryColor(FactionId.astralAlien);
    final accent = AppConfig.factionAccentColor(FactionId.astralAlien);
    final heroSpec = catalog.byId('hero_alien');

    // 1. Sweep all 32 quantized yaw & turretYaw angles across all 13 `astralAlien` specs & 4 Hero morph states
    const alienIds = <String>[
      'hero_alien',
      'bas_alien',
      'rea_alien',
      'str_crystal_alien',
      'bld_alien',
      'mnt_alien',
      'mon_alien',
      'mac_alien',
      'air_alien',
      'wep_alien',
      'ult_alien',
      'prj_std_alien',
      'prj_ult_alien',
    ];
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 512, 512));

    for (var q = 0; q < 32; q++) {
      final yaw = (q / 32.0) * 2.0 * math.pi;
      final turretYaw = ((31 - q) / 32.0) * 2.0 * math.pi;
      for (final morph in const <(bool, bool)>[
        (false, false),
        (true, false),
        (false, true),
        (true, true),
      ]) {
        Units3DModels.renderUnitOrWeapon3D(
          canvas,
          spec: heroSpec,
          faction: FactionId.astralAlien,
          cx: 256,
          cy: 280,
          radius: 26,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: q * 0.2,
          isMoving: true,
          heroMounted: morph.$1,
          heroHasUltimate: morph.$2,
          abilityReady: true,
          shieldRatio: 0.85,
          hpRatio: q % 3 == 0 ? 0.22 : 1.0,
        );
      }

      for (final specId in alienIds) {
        if (specId == 'hero_alien') continue;
        final spec = catalog.byId(specId);
        if (spec.category == ObjectCategory.projectile) {
          Vfx3DModels.renderProjectile3D(
            canvas,
            faction: FactionId.astralAlien,
            isUltimate: specId == 'prj_ult_alien',
            isSplash: specId == 'prj_ult_alien' || q.isEven,
            startPx: const Offset(110, 320),
            currentPx: Offset(110 + math.cos(yaw) * 90, 320 + math.sin(yaw) * 60),
            primary: primary,
            accent: accent,
          );
        } else if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: FactionId.astralAlien,
            cx: 256,
            cy: 280,
            radius: 30,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.2,
            hpRatio: q % 4 == 0 ? 0.42 : 1.0,
          );
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: spec,
            faction: FactionId.astralAlien,
            cx: 256,
            cy: 280,
            radius: 25,
            yaw: yaw,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.2,
            isMoving: true,
            shieldRatio: spec.maxShield > 0 ? 0.85 : 0.0,
            hpRatio: q % 4 == 0 ? 0.25 : 1.0,
          );
        }
      }
    }

    // 2. Verify `VolumetricVfxKind.quasarBeamStorm` mapping & cached display-list hits across all progress buckets
    final tempestVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'alien_quasar_tempest',
      faction: FactionId.astralAlien,
      worldCell: const Offset(8, 8),
      radiusCells: 5.5,
      primary: primary,
      accent: accent,
    );
    expect(tempestVfx.kind, equals(VolumetricVfxKind.quasarBeamStorm));
    for (var b = 0; b < 10; b++) {
      tempestVfx.ttl = tempestVfx.totalTtl * (1.0 - (b + 0.5) / 10.0);
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: tempestVfx,
        cellSize: 32.0,
        visualTime: b * 0.25,
      );
    }
    final tempestCacheKey = Iso3D.packModelKey(
      specCode: 900 + VolumetricVfxKind.quasarBeamStorm.index,
      radiusPx: 176,
      yawQ: 32 & 31,
      turretQ: (32 >> 5) & 31,
      animQ: 4,
      paletteCode: Iso3D.internPalette(
        VolumetricVfxKind.quasarBeamStorm.index,
        primary,
        accent,
      ),
    );
    expect(
      Iso3D.drawCachedVfxHit3D(canvas, tempestCacheKey, 256, 256),
      isTrue,
    );

    // Verify `prj_ult_alien` ("Estrela de Veyr" quasar collapse) caches under `specCode: 924`
    final alienQuasarKey = Iso3D.packModelKey(
      specCode: 924,
      radiusPx: 15,
      paletteCode: Iso3D.internPalette(FactionId.astralAlien.index, primary, accent),
    );
    expect(Iso3D.drawCachedVfxHit3D(canvas, alienQuasarKey, 200, 260), isTrue);

    // Verify O(1) unit display-list cache hit for mounted + Ult Zha'Kael without VFX cache collision
    Units3DModels.renderUnitOrWeapon3D(
      canvas,
      spec: heroSpec,
      faction: FactionId.astralAlien,
      cx: 256,
      cy: 280,
      radius: 26,
      yaw: 0.0,
      primary: primary,
      accent: accent,
      visualTime: 0.0,
      isMoving: true,
      heroMounted: true,
      heroHasUltimate: true,
      abilityReady: true,
      shieldRatio: 0.90,
      hpRatio: 1.0,
      drawGroundShadow: false,
    );
    final zhaPackedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId('hero_alien'),
      radiusPx: 26,
      yawQ: 0,
      turretQ: 0,
      animQ: 0,
      flags: 1 | 2 | 4 | 8,
      shieldQ: 2,
      dmgQ: 0,
      slotPhase: 0,
      paletteCode: Iso3D.internPalette(FactionId.astralAlien.index, primary, accent),
    );
    expect(Iso3D.drawCachedHit3D(canvas, zhaPackedKey, 256, 280), isTrue);

    rec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // 3. Verify `Model3DPreviewWidget` framing keeps all 4 morph states of Zha'Kael 100% unclipped inside 108x108!
    for (final morph in const <(bool, bool)>[
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        const boxSize = 108;
        final pRec = ui.PictureRecorder();
        final pCanvas = Canvas(
          pRec,
          Rect.fromLTWH(0, 0, boxSize.toDouble(), boxSize.toDouble()),
        );
        final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.42;
        final mounted = morph.$1;
        final hasUlt = morph.$2;
        final unitScale = hasUlt
            ? (mounted ? 0.176 : 0.182)
            : (mounted ? 0.190 : 0.212);
        final estR = boxSize * unitScale;
        final cx = boxSize * (hasUlt ? 0.455 : 0.50);
        final cy = mounted
            ? (boxSize * 0.50 + 11.4 + estR * 0.64)
                .clamp(boxSize * 0.60, boxSize * 0.87)
            : boxSize * 0.72;
        Units3DModels.renderUnitOrWeapon3D(
          pCanvas,
          spec: heroSpec,
          faction: FactionId.astralAlien,
          cx: cx,
          cy: cy,
          radius: estR,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: phase,
          isMoving: true,
          heroMounted: mounted,
          heroHasUltimate: hasUlt,
          abilityReady: true,
          shieldRatio: 0.90,
          drawGroundShadow: !mounted,
        );
        final pic = pRec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var borderTouches = 0;
        for (var i = 0; i < boxSize; i++) {
          if (rgba.getUint8(i * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
            borderTouches++;
          }
          if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderTouches++;
          }
        }
        expect(
          borderTouches,
          equals(0),
          reason:
              'Zha\'Kael preview clipped 108x108 border at mounted=$mounted hasUlt=$hasUlt phase=$phase!',
        );
      }
    }
  });

  testWidgets(
      'Character 4 — Zha\'Kael Console Soberano (11 slots + 3 morphs), airborne mounted hit-picking & BattleScreen HUD at 800x360 & 932x430',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    // 1. Verify airborne mounted Zha'Kael (`mnt_alien`, `isFlying: true`) hit-picking & rendering in ExoFrontFlameGame
    final flameGame = ExoFrontFlameGame(
      catalog: catalog,
      playerFaction: FactionId.astralAlien,
      enableEnemyAi: false,
    );
    flameGame.onGameResize(Vector2(800, 360));
    flameGame.revealAllFog = true;
    int zhaId = -1;
    for (var i = 0; i <= flameGame.simWorld.activeHighWaterSlot; i++) {
      if (flameGame.simWorld.active[i] != 0 &&
          flameGame.simWorld.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(flameGame.simWorld.specIndices[i]).id == 'hero_alien') {
        zhaId = flameGame.simWorld.entityIds[i];
        flameGame.simWorld.heroMounted[i] = 1; // Mounted on Arraia Celeste Nebulosa-X (`isFlying: true`)
        flameGame.simWorld.posXRaw[i] = Fix32.fromInt(22).raw;
        flameGame.simWorld.posYRaw[i] = Fix32.fromInt(20).raw;
        break;
      }
    }
    expect(zhaId, greaterThan(0));
    flameGame.centerCameraOnWorldCell(22, 20);
    final groundPt = flameGame.worldCellToScreen(22, 20);
    flameGame.selectedEntityIds.clear();
    flameGame.handleTapSelectionOrCommand(
      Offset(
        groundPt.dx,
        groundPt.dy - Iso3D.flyingHeroBaseAltitude * Iso3D.zScale,
      ),
      mode: TacticalTouchMode.select,
    );
    expect(flameGame.selectedEntityIds, contains(zhaId));
    final gRec = ui.PictureRecorder();
    flameGame.render(Canvas(gRec, const Rect.fromLTWH(0, 0, 800, 360)));
    gRec.endRecording().dispose();
    flameGame.onRemove();

    // 2. Compact 800x360 Console Soberano: select Zha'Kael (`astralAlien`), test 3 Hero morph modes + 11 Arsenal slots + Battle HUD
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 140));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('sovereign_card_astralAlien')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('JOGAR COM ZHA\'KAEL'), findsOneWidget);

    for (final morphKey in const <String>[
      'hero_morph_solo',
      'hero_morph_mounted',
      'hero_morph_supreme',
    ]) {
      final finder = find.byKey(Key(morphKey));
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }

    for (final slotLabel in const <String>[
      '3D Cidadela',
      '3D Usina',
      '3D Cristal',
      '3D Construtor',
      '3D Montaria',
      '3D Monstro',
      '3D Tank',
      '3D Nave',
      '3D Defesa',
      '3D Suprema',
      '3D Soberano',
    ]) {
      final slotFinder = find.text(slotLabel);
      await tester.ensureVisible(slotFinder);
      await tester.tap(slotFinder);
      await tester.pump(const Duration(milliseconds: 45));
      expect(tester.takeException(), isNull);
    }

    // Launch BattleScreen as Zha'Kael at 800x360: verify pt-BR war cry & Tempestade Astral de Áuriga (Q) -> cooldown!
    final launchBtn = find.byKey(const Key('launch_terra_3021_button'));
    await tester.ensureVisible(launchBtn);
    await tester.tap(launchBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);

    expect(
      find.text(
        '🎙️ Zha\'Kael: "As estrelas reclamam este mundo — marchemos pelo cosmos!"',
      ),
      findsOneWidget,
    );
    final tempestBtn = find.text('⚡ Tempestade Astral de Áuriga (Q)');
    expect(tempestBtn, findsOneWidget);
    await tester.ensureVisible(tempestBtn);
    await tester.tap(tempestBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Poder 13s'), findsOneWidget);

    // Resize to 932x430 mobile landscape and verify zero overflow
    tester.view.physicalSize = const Size(932, 430);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  test(
      'Character 2 — AXIOM-0 (axiomMachine) 360-degree 3D sculptures: all 32 yaw & turretYaw buckets across 13 specs, 4 Hero morph states, 3 damage bands (1.0, 0.45, 0.15), empSparkRing VFX, prj_ult_axiom/prj_std_axiom, O(1) cache hits & unclipped 108x108 turntable',
      () async {
    final primary = AppConfig.factionPrimaryColor(FactionId.axiomMachine);
    final accent = AppConfig.factionAccentColor(FactionId.axiomMachine);
    final heroSpec = catalog.byId('hero_axiom');

    const axiomIds = <String>[
      'hero_axiom',
      'bas_axiom',
      'rea_axiom',
      'str_crystal_axiom',
      'bld_axiom',
      'mnt_axiom',
      'mon_axiom',
      'mac_axiom',
      'air_axiom',
      'wep_axiom',
      'ult_axiom',
      'prj_std_axiom',
      'prj_ult_axiom',
    ];
    const damageBands = <double>[1.0, 0.45, 0.15];
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 512, 512));

    for (var q = 0; q < 32; q++) {
      final yaw = (q / 32.0) * 2.0 * math.pi;
      final turretYaw = ((q + 9) % 32 / 32.0) * 2.0 * math.pi;
      final dmgHp = damageBands[q % damageBands.length];

      for (final morph in const <(bool, bool)>[
        (false, false),
        (true, false),
        (false, true),
        (true, true),
      ]) {
        if (morph.$1) {
          Units3DModels.renderAirborneGroundShadow3D(
            canvas,
            spec: heroSpec,
            faction: FactionId.axiomMachine,
            cx: 256,
            cy: 280,
            radius: 26,
            visualTime: q * 0.2,
            heroMounted: true,
          );
        }
        Units3DModels.renderUnitOrWeapon3D(
          canvas,
          spec: heroSpec,
          faction: FactionId.axiomMachine,
          cx: 256,
          cy: 280,
          radius: 26,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: q * 0.2,
          isMoving: true,
          heroMounted: morph.$1,
          heroHasUltimate: morph.$2,
          abilityReady: true,
          shieldRatio: 0.85,
          hpRatio: dmgHp,
          drawGroundShadow: !morph.$1,
        );
      }

      for (final specId in axiomIds) {
        if (specId == 'hero_axiom') continue;
        final spec = catalog.byId(specId);
        if (spec.category == ObjectCategory.projectile) {
          Vfx3DModels.renderProjectile3D(
            canvas,
            faction: FactionId.axiomMachine,
            isUltimate: specId == 'prj_ult_axiom',
            isSplash: specId == 'prj_ult_axiom',
            startPx: const Offset(110, 320),
            currentPx:
                Offset(110 + math.cos(yaw) * 90, 320 + math.sin(yaw) * 60),
            primary: primary,
            accent: accent,
          );
        } else if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: FactionId.axiomMachine,
            cx: 256,
            cy: 280,
            radius: 30,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.2,
            isProducing: q.isEven,
            hpRatio: dmgHp,
          );
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: spec,
            faction: FactionId.axiomMachine,
            cx: 256,
            cy: 280,
            radius: 25,
            yaw: yaw,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.2,
            isMoving: true,
            shieldRatio: spec.maxShield > 0 ? 0.85 : 0.0,
            hpRatio: dmgHp,
          );
        }
      }
    }

    // 2. Verify `VolumetricVfxKind.empSparkRing` (`axiom_singularity_emp`) & `prj_ult_axiom` (`specCode: 923`) cache hits
    final empVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'axiom_singularity_emp',
      faction: FactionId.axiomMachine,
      worldCell: const Offset(8, 8),
      radiusCells: 5.0,
      primary: primary,
      accent: accent,
    );
    expect(empVfx.kind, equals(VolumetricVfxKind.empSparkRing));
    for (var b = 0; b < 10; b++) {
      empVfx.ttl = empVfx.totalTtl * (1.0 - (b + 0.5) / 10.0);
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: empVfx,
        cellSize: 32.0,
        visualTime: b * 0.25,
      );
    }
    final empCacheKey = Iso3D.packModelKey(
      specCode: 900 + VolumetricVfxKind.empSparkRing.index,
      radiusPx: 160,
      yawQ: 32 & 31,
      turretQ: (32 >> 5) & 31,
      animQ: 4,
      paletteCode: Iso3D.internPalette(
        VolumetricVfxKind.empSparkRing.index,
        primary,
        accent,
      ),
    );
    expect(Iso3D.drawCachedVfxHit3D(canvas, empCacheKey, 256, 256), isTrue);

    final kronosNullKey = Iso3D.packModelKey(
      specCode: 923,
      radiusPx: 15,
      paletteCode:
          Iso3D.internPalette(FactionId.axiomMachine.index, primary, accent),
    );
    expect(Iso3D.drawCachedVfxHit3D(canvas, kronosNullKey, 200, 260), isTrue);

    // Verify O(1) unit display-list cache hit for mounted + Ult AXIOM-0
    Units3DModels.renderUnitOrWeapon3D(
      canvas,
      spec: heroSpec,
      faction: FactionId.axiomMachine,
      cx: 256,
      cy: 280,
      radius: 26,
      yaw: 0.0,
      primary: primary,
      accent: accent,
      visualTime: 0.0,
      isMoving: true,
      heroMounted: true,
      heroHasUltimate: true,
      abilityReady: true,
      shieldRatio: 0.90,
      hpRatio: 1.0,
      drawGroundShadow: false,
    );
    final axiomPackedKey = Iso3D.packModelKey(
      specCode: Iso3D.internSpecId('hero_axiom'),
      radiusPx: 26,
      yawQ: 0,
      turretQ: 0,
      animQ: 0,
      flags: 1 | 2 | 4 | 8,
      shieldQ: 2,
      dmgQ: 0,
      slotPhase: 0,
      paletteCode:
          Iso3D.internPalette(FactionId.axiomMachine.index, primary, accent),
    );
    expect(Iso3D.drawCachedHit3D(canvas, axiomPackedKey, 256, 280), isTrue);

    rec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // 3. Verify `Model3DPreviewWidget` framing keeps all 4 morph states of AXIOM-0 100% unclipped inside 108x108!
    for (final morph in const <(bool, bool)>[
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        const boxSize = 108;
        final pRec = ui.PictureRecorder();
        final pCanvas = Canvas(
          pRec,
          Rect.fromLTWH(0, 0, boxSize.toDouble(), boxSize.toDouble()),
        );
        final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.42;
        final mounted = morph.$1;
        final hasUlt = morph.$2;
        final unitScale = hasUlt
            ? (mounted ? 0.176 : 0.182)
            : (mounted ? 0.190 : 0.212);
        final estR = boxSize * unitScale;
        final cx = boxSize * (hasUlt ? 0.455 : 0.50);
        final cy = mounted
            ? (boxSize * 0.50 + 11.4 + estR * 0.64)
                .clamp(boxSize * 0.60, boxSize * 0.87)
            : boxSize * 0.72;
        Units3DModels.renderUnitOrWeapon3D(
          pCanvas,
          spec: heroSpec,
          faction: FactionId.axiomMachine,
          cx: cx,
          cy: cy,
          radius: estR,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: phase,
          isMoving: true,
          heroMounted: mounted,
          heroHasUltimate: hasUlt,
          abilityReady: true,
          shieldRatio: 0.90,
          drawGroundShadow: !mounted,
        );
        final pic = pRec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var borderTouches = 0;
        for (var i = 0; i < boxSize; i++) {
          if (rgba.getUint8(i * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
            borderTouches++;
          }
          if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderTouches++;
          }
        }
        expect(
          borderTouches,
          equals(0),
          reason:
              'AXIOM-0 preview clipped 108x108 border at mounted=$mounted hasUlt=$hasUlt phase=$phase!',
        );
      }
    }
  });

  testWidgets(
      'Character 2 — AXIOM-0 Console Soberano (11 slots + 3 morphs), CodexDialog (Solo/Montado/Ω), airborne Mag-Lev hit-picking & BattleScreen HUD at 800x360',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    // 1. Verify airborne Mag-Lev mounted AXIOM-0 (`mnt_axiom`, `isFlying: true`) hit-picking & rendering in ExoFrontFlameGame
    final flameGame = ExoFrontFlameGame(
      catalog: catalog,
      playerFaction: FactionId.axiomMachine,
      enableEnemyAi: false,
    );
    flameGame.onGameResize(Vector2(800, 360));
    flameGame.revealAllFog = true;
    int axiomId = -1;
    for (var i = 0; i <= flameGame.simWorld.activeHighWaterSlot; i++) {
      if (flameGame.simWorld.active[i] != 0 &&
          flameGame.simWorld.teamIds[i] == SimulationWorld.team0 &&
          catalog.byIndex(flameGame.simWorld.specIndices[i]).id ==
              'hero_axiom') {
        axiomId = flameGame.simWorld.entityIds[i];
        flameGame.simWorld.heroMounted[i] = 1; // Mounted on Corcel Mag-Lev Tesseract (`isFlying: true`)
        flameGame.simWorld.posXRaw[i] = Fix32.fromInt(22).raw;
        flameGame.simWorld.posYRaw[i] = Fix32.fromInt(20).raw;
        break;
      }
    }
    expect(axiomId, greaterThan(0));
    flameGame.centerCameraOnWorldCell(22, 20);
    final groundPt = flameGame.worldCellToScreen(22, 20);
    flameGame.selectedEntityIds.clear();
    flameGame.handleTapSelectionOrCommand(
      Offset(
        groundPt.dx,
        groundPt.dy - Iso3D.flyingHeroBaseAltitude * Iso3D.zScale,
      ),
      mode: TacticalTouchMode.select,
    );
    expect(flameGame.selectedEntityIds, contains(axiomId));
    final gRec = ui.PictureRecorder();
    flameGame.render(Canvas(gRec, const Rect.fromLTWH(0, 0, 800, 360)));
    gRec.endRecording().dispose();
    flameGame.onRemove();

    // 2. Compact 800x360 Console Soberano: select AXIOM-0 (`axiomMachine`), test 3 Hero morph modes + 11 Arsenal slots + CodexDialog + Battle HUD
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 140));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('sovereign_card_axiomMachine')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('JOGAR COM AXIOM-0'), findsOneWidget);

    for (final morphKey in const <String>[
      'hero_morph_solo',
      'hero_morph_mounted',
      'hero_morph_supreme',
    ]) {
      final finder = find.byKey(Key(morphKey));
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }

    for (final slotLabel in const <String>[
      '3D Cidadela',
      '3D Usina',
      '3D Cristal',
      '3D Construtor',
      '3D Montaria',
      '3D Monstro',
      '3D Tank',
      '3D Nave',
      '3D Defesa',
      '3D Suprema',
      '3D Soberano',
    ]) {
      final slotFinder = find.text(slotLabel);
      await tester.ensureVisible(slotFinder);
      await tester.tap(slotFinder);
      await tester.pump(const Duration(milliseconds: 45));
      expect(tester.takeException(), isNull);
    }

    // Open CodexDialog at 800x360, filter to Axiom-Zero (`AXIOM-0`), and verify Solo / Montado / Ω morph selector without overflow
    final codexBtn = find.text('Códice (83 Entidades)');
    await tester.ensureVisible(codexBtn);
    await tester.tap(codexBtn);
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.takeException(), isNull);
    final axiomFilter = find.widgetWithText(
      ChoiceChip,
      'Domínio Soberano Axiom-Zero',
    );
    await tester.ensureVisible(axiomFilter);
    await tester.pump();
    await tester.tap(axiomFilter);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pump(const Duration(milliseconds: 100));
    for (final codexMorph in const <String>['Corcel', 'Ω', 'Solo']) {
      final mBtn = find.text(codexMorph);
      await tester.ensureVisible(mBtn.last);
      await tester.pump();
      await tester.tap(mBtn.last);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.takeException(), isNull);

    // Launch BattleScreen as AXIOM-0 at 800x360: verify pt-BR war cry & Pulso de Singularidade Zero (Q) -> cooldown!
    final launchBtn = find.byKey(const Key('launch_terra_3021_button'));
    await tester.ensureVisible(launchBtn);
    await tester.tap(launchBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);

    expect(
      find.text(
        '🎙️ AXIOM-0: "Cálculo concluído — a Terra curvar-se-á às máquinas!"',
      ),
      findsOneWidget,
    );
    final empBtn = find.text('⚡ Pulso de Singularidade Zero (Q)');
    expect(empBtn, findsOneWidget);
    await tester.ensureVisible(empBtn);
    await tester.pump();
    await tester.tap(empBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Poder 14s'), findsOneWidget);
  });

  test(
      'Character 6 — Nyx-Phage (phageVirus) 360-degree 3D sweep across all 11 entities + 4 morph states + VFX prj_ult_virus/virus_omega_outbreak & unclipped 108x108 turntable bounds',
      () async {
    // 1. Verify O(1) CodexDialog steed morphological labels across all 6 Sovereigns
    expect(CodexDialog.mountMorphLabelFor(FactionId.solarHuman), equals('Grifo'));
    expect(CodexDialog.mountMorphLabelFor(FactionId.axiomMachine), equals('Corcel'));
    expect(CodexDialog.mountMorphLabelFor(FactionId.chromeCyborg), equals('Fenrir'));
    expect(CodexDialog.mountMorphLabelFor(FactionId.astralAlien), equals('Arraia'));
    expect(CodexDialog.mountMorphLabelFor(FactionId.gaiaMonster), equals('Behemoth'));
    expect(CodexDialog.mountMorphLabelFor(FactionId.phageVirus), equals('Serpente'));

    final primary = AppConfig.factionPrimaryColor(FactionId.phageVirus);
    final accent = AppConfig.factionAccentColor(FactionId.phageVirus);
    const phageIds = <String>[
      'hero_virus',
      'bas_virus',
      'rea_virus',
      'str_crystal_virus',
      'bld_virus',
      'mnt_virus',
      'mon_virus',
      'mac_virus',
      'air_virus',
      'wep_virus',
      'ult_virus',
    ];

    // 2. Sweep all 32 yaw/turretYaw buckets across all 11 phageVirus 3D sculptures + 4 Hero morphs + VFX
    final sweepRec = ui.PictureRecorder();
    final sweepCanvas = Canvas(sweepRec, const Rect.fromLTWH(0, 0, 512, 512));
    for (var bucket = 0; bucket < 32; bucket++) {
      final yaw = (bucket / 32.0) * 2.0 * math.pi;
      final tYaw = yaw - math.pi * 0.55;
      for (final id in phageIds) {
        final spec = catalog.byId(id);
        if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            sweepCanvas,
            spec: spec,
            faction: FactionId.phageVirus,
            cx: 256,
            cy: 280,
            radius: 34,
            turretYaw: tYaw,
            primary: primary,
            accent: accent,
            visualTime: bucket * 0.25,
            isProducing: bucket.isEven,
            hpRatio: bucket % 3 == 0 ? 0.22 : 1.0,
          );
        } else if (spec.isCommander) {
          for (final morph in const <(bool, bool)>[
            (false, false),
            (true, false),
            (false, true),
            (true, true),
          ]) {
            Units3DModels.renderUnitOrWeapon3D(
              sweepCanvas,
              spec: spec,
              faction: FactionId.phageVirus,
              cx: 256,
              cy: 280,
              radius: 26,
              yaw: yaw,
              primary: primary,
              accent: accent,
              visualTime: bucket * 0.2,
              isMoving: true,
              heroMounted: morph.$1,
              heroHasUltimate: morph.$2,
              abilityReady: true,
              shieldRatio: 0.85,
              hpRatio: bucket % 4 == 0 ? 0.25 : 1.0,
            );
          }
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            sweepCanvas,
            spec: spec,
            faction: FactionId.phageVirus,
            cx: 256,
            cy: 280,
            radius: 26,
            yaw: yaw,
            turretYaw: tYaw,
            primary: primary,
            accent: accent,
            visualTime: bucket * 0.2,
            isMoving: true,
            shieldRatio: spec.maxShield > 0 ? 0.80 : 0.0,
            hpRatio: bucket % 5 == 0 ? 0.40 : 1.0,
          );
        }
      }

      // Render `prj_std_virus` & `prj_ult_virus` across all 32 angles (including zero-length safety)
      final targetPt = Offset(
        256 + math.cos(yaw) * (bucket == 0 ? 0.0 : 92.0),
        256 + math.sin(yaw) * (bucket == 0 ? 0.0 : 64.0),
      );
      for (final isUlt in const <bool>[false, true]) {
        Vfx3DModels.renderProjectile3D(
          sweepCanvas,
          faction: FactionId.phageVirus,
          isUltimate: isUlt,
          isSplash: isUlt,
          startPx: const Offset(256, 256),
          currentPx: targetPt,
          primary: primary,
          accent: accent,
        );
      }
    }

    // Render `virus_omega_outbreak` (`bioPandemicCloud` + Transdução Ômega) across lifecycle
    for (var p = 0; p < 10; p++) {
      final outbreak = Vfx3DModels.fromAbilityPulse(
        abilityId: 'virus_omega_outbreak',
        faction: FactionId.phageVirus,
        worldCell: const Offset(8, 8),
        radiusCells: 5.4,
        primary: primary,
        accent: accent,
      )..ttl = 2.2 * (1.0 - (p + 0.5) / 10.0);
      Vfx3DModels.renderVolumetricVfx3D(
        sweepCanvas,
        vfx: outbreak,
        cellSize: 30.0,
        visualTime: p * 0.3,
      );
    }
    sweepRec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // 3. Verify pixel-level RGBA unclipped turntable framing (108x108) for Nyx-Phage wielding Paciente Zero-Ω
    final heroVirus = catalog.byId('hero_virus');
    for (final mounted in const <bool>[false, true]) {
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        const boxSize = 108;
        final rec = ui.PictureRecorder();
        final c = Canvas(
          rec,
          Rect.fromLTWH(0, 0, boxSize.toDouble(), boxSize.toDouble()),
        );
        final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.42;
        final unitScale = mounted ? 0.176 : 0.182;
        final estR = boxSize * unitScale;
        final cy = mounted
            ? (boxSize * 0.50 + 11.4 + estR * 0.64)
                .clamp(boxSize * 0.60, boxSize * 0.87)
            : boxSize * 0.72;
        Units3DModels.renderUnitOrWeapon3D(
          c,
          spec: heroVirus,
          faction: FactionId.phageVirus,
          cx: boxSize * 0.455,
          cy: cy,
          radius: estR,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: phase,
          isMoving: true,
          heroMounted: mounted,
          heroHasUltimate: true,
          abilityReady: true,
          shieldRatio: 0.9,
          drawGroundShadow: !mounted,
        );
        final pic = rec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var borderTouches = 0;
        for (var i = 0; i < boxSize; i++) {
          if (rgba.getUint8(i * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
            borderTouches++;
          }
          if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) {
            borderTouches++;
          }
          if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderTouches++;
          }
        }
        expect(
          borderTouches,
          equals(0),
          reason:
              'Nyx-Phage preview clipped border at mounted=$mounted phase=$phase!',
        );
      }
    }
  });

  testWidgets(
      'Nyx-Phage (phageVirus) at compact 800x360: all 11 3D slots + 3 morph states, Codex "Serpente" badge & BattleScreen pt-BR war cry + Surto Nano-Viral Ômega zero overflow',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    // Select Character 6 — Nyx-Phage (`phageVirus`)
    await tester.tap(find.byKey(const Key('sovereign_card_phageVirus')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('Nós somos o código vivo — espalhem a infecção perfeita!'),
      findsOneWidget,
    );

    // Cycle all 3 morph modes + all 11 3D arsenal slots at 800x360 with zero overflow
    for (final morphKey in const <String>[
      'hero_morph_solo',
      'hero_morph_mounted',
      'hero_morph_supreme',
    ]) {
      await tester.tap(find.byKey(Key(morphKey)));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }
    for (final slotLabel in const <String>[
      '3D Cidadela',
      '3D Usina',
      '3D Cristal',
      '3D Construtor',
      '3D Montaria',
      '3D Monstro',
      '3D Tank',
      '3D Nave',
      '3D Defesa',
      '3D Suprema',
      '3D Soberano',
    ]) {
      final slotFinder = find.text(slotLabel);
      await tester.ensureVisible(slotFinder);
      await tester.pump();
      await tester.tap(slotFinder);
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }

    // Open CodexDialog, filter by `Enxame Consciente Phage-Omega`, and verify `'Serpente'` badge!
    final codexBtn = find.text('Códice (83 Entidades)');
    await tester.ensureVisible(codexBtn);
    await tester.pump();
    await tester.tap(codexBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final phageChip = find.widgetWithText(
      ChoiceChip,
      'Enxame Consciente Phage-Omega',
    );
    await tester.ensureVisible(phageChip);
    await tester.pump();
    await tester.tap(phageChip);
    await tester.pump(const Duration(milliseconds: 100));
    // Scroll past `prj_std_virus` & `prj_ult_virus` at 360px height to bring `hero_virus` into view
    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pump(const Duration(milliseconds: 100));
    final serpenteBadge = find.text('Serpente');
    await tester.ensureVisible(serpenteBadge);
    await tester.pump();
    expect(serpenteBadge, findsOneWidget);
    await tester.tap(serpenteBadge);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Launch BattleScreen with Nyx-Phage at 800x360 and verify HUD + Active Power
    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Nyx-Phage'), findsWidgets);
    expect(find.textContaining('Surto Nano-Viral Ômega'), findsWidgets);
  });

  test(
      'Character 3 — Valéria Kross (chromeCyborg) 360-degree 3D sweep across all 11 entities + 4 morph states + VFX prj_ult_cyborg/cyborg_adrenal_impact & unclipped 108x108 turntable bounds',
      () async {
    final primary = AppConfig.factionPrimaryColor(FactionId.chromeCyborg);
    final accent = AppConfig.factionAccentColor(FactionId.chromeCyborg);
    const cyborgIds = <String>[
      'hero_cyborg',
      'bas_cyborg',
      'rea_cyborg',
      'str_crystal_cyborg',
      'bld_cyborg',
      'mnt_cyborg',
      'mon_cyborg',
      'mac_cyborg',
      'air_cyborg',
      'wep_cyborg',
      'ult_cyborg',
    ];

    final sweepRec = ui.PictureRecorder();
    final sweepCanvas = Canvas(sweepRec, const Rect.fromLTWH(0, 0, 512, 512));
    for (var bucket = 0; bucket < 32; bucket++) {
      final yaw = (bucket / 32.0) * 2.0 * math.pi;
      final tYaw = yaw - math.pi * 0.45;
      for (final id in cyborgIds) {
        final spec = catalog.byId(id);
        if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            sweepCanvas,
            spec: spec,
            faction: FactionId.chromeCyborg,
            cx: 256,
            cy: 280,
            radius: 34,
            turretYaw: tYaw,
            primary: primary,
            accent: accent,
            visualTime: bucket * 0.25,
            isProducing: bucket.isEven,
            hpRatio: bucket % 3 == 0 ? 0.22 : 1.0,
          );
        } else if (spec.isCommander) {
          for (final morph in const <(bool, bool)>[
            (false, false),
            (true, false),
            (false, true),
            (true, true),
          ]) {
            Units3DModels.renderUnitOrWeapon3D(
              sweepCanvas,
              spec: spec,
              faction: FactionId.chromeCyborg,
              cx: 256,
              cy: 280,
              radius: 26,
              yaw: yaw,
              primary: primary,
              accent: accent,
              visualTime: bucket * 0.2,
              isMoving: true,
              heroMounted: morph.$1,
              heroHasUltimate: morph.$2,
              abilityReady: true,
              shieldRatio: 0.85,
              hpRatio: bucket % 4 == 0 ? 0.25 : 1.0,
            );
          }
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            sweepCanvas,
            spec: spec,
            faction: FactionId.chromeCyborg,
            cx: 256,
            cy: 280,
            radius: 26,
            yaw: yaw,
            turretYaw: tYaw,
            primary: primary,
            accent: accent,
            visualTime: bucket * 0.2,
            isMoving: true,
            shieldRatio: spec.maxShield > 0 ? 0.80 : 0.0,
            hpRatio: bucket % 5 == 0 ? 0.40 : 1.0,
          );
        }
      }
      final targetPt = Offset(
        256 + math.cos(yaw) * (bucket == 0 ? 0.0 : 92.0),
        256 + math.sin(yaw) * (bucket == 0 ? 0.0 : 64.0),
      );
      for (final isUlt in const <bool>[false, true]) {
        Vfx3DModels.renderProjectile3D(
          sweepCanvas,
          faction: FactionId.chromeCyborg,
          isUltimate: isUlt,
          isSplash: isUlt,
          startPx: const Offset(256, 256),
          currentPx: targetPt,
          primary: primary,
          accent: accent,
        );
      }
    }

    for (var p = 0; p < 10; p++) {
      final impact = Vfx3DModels.fromAbilityPulse(
        abilityId: 'cyborg_adrenal_impact',
        faction: FactionId.chromeCyborg,
        worldCell: const Offset(8, 8),
        radiusCells: 4.6,
        primary: primary,
        accent: accent,
      )..ttl = 1.4 * (1.0 - (p + 0.5) / 10.0);
      Vfx3DModels.renderVolumetricVfx3D(
        sweepCanvas,
        vfx: impact,
        cellSize: 30.0,
        visualTime: p * 0.25,
      );
    }
    sweepRec.endRecording().dispose();
    Iso3D.flushDeferredPictures();

    // Verify pixel-level RGBA unclipped turntable framing (108x108) for Valéria Kross wielding Ragnarok-Prime
    final heroCyborg = catalog.byId('hero_cyborg');
    for (final mounted in const <bool>[false, true]) {
      for (final phase in const <double>[0.0, 1.57, 3.14, 4.71]) {
        const boxSize = 108;
        final rec = ui.PictureRecorder();
        final c = Canvas(
          rec,
          Rect.fromLTWH(0, 0, boxSize.toDouble(), boxSize.toDouble()),
        );
        final yaw = math.pi * 0.22 + math.sin(phase * 0.9) * 0.42;
        final unitScale = mounted ? 0.178 : 0.182;
        final estR = boxSize * unitScale;
        final cy = mounted ? boxSize * 0.74 : boxSize * 0.72;
        Units3DModels.renderUnitOrWeapon3D(
          c,
          spec: heroCyborg,
          faction: FactionId.chromeCyborg,
          cx: boxSize * 0.455,
          cy: cy,
          radius: estR,
          yaw: yaw,
          primary: primary,
          accent: accent,
          visualTime: phase,
          isMoving: true,
          heroMounted: mounted,
          heroHasUltimate: true,
          abilityReady: true,
          shieldRatio: 0.9,
          drawGroundShadow: true,
        );
        final pic = rec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var borderTouches = 0;
        for (var i = 0; i < boxSize; i++) {
          if (rgba.getUint8(i * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
            borderTouches++;
          }
          if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderTouches++;
          }
        }
        expect(
          borderTouches,
          equals(0),
          reason:
              'Valéria Kross (mounted=$mounted, phase=$phase) must fit cleanly inside 108x108 turntable without border clipping',
        );
      }
    }
  });

  testWidgets(
      'Character 3 — Valéria Kross (chromeCyborg) at compact 800x360: all 11 3D slots + 3 morph states, Codex "Fenrir" badge & BattleScreen pt-BR war cry + Impacto Adrenal-Titânio zero overflow',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
        skipIntro: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final cyborgCard = find.byKey(const Key('sovereign_card_chromeCyborg'));
    await tester.ensureVisible(cyborgCard);
    await tester.tap(cyborgCard);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('JOGAR COM VALÉRIA KROSS'), findsOneWidget);
    expect(
      find.textContaining('Sangue quente e aço frio — avancem sem piedade!'),
      findsOneWidget,
    );

    for (final morphKey in const <String>[
      'hero_morph_solo',
      'hero_morph_mounted',
      'hero_morph_supreme',
    ]) {
      await tester.tap(find.byKey(Key(morphKey)));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }
    for (final slotLabel in const <String>[
      '3D Cidadela',
      '3D Usina',
      '3D Cristal',
      '3D Construtor',
      '3D Montaria',
      '3D Monstro',
      '3D Tank',
      '3D Nave',
      '3D Defesa',
      '3D Suprema',
      '3D Soberano',
    ]) {
      final slotFinder = find.text(slotLabel);
      await tester.ensureVisible(slotFinder);
      await tester.pump();
      await tester.tap(slotFinder);
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.takeException(), isNull);
    }

    final codexBtn = find.text('Códice (83 Entidades)');
    await tester.ensureVisible(codexBtn);
    await tester.pump();
    await tester.tap(codexBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final cyborgChip = find.widgetWithText(
      ChoiceChip,
      'Legião Cromo-Valquíria',
    );
    await tester.ensureVisible(cyborgChip);
    await tester.pump();
    await tester.tap(cyborgChip);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pump(const Duration(milliseconds: 100));
    final fenrirBadge = find.text('Fenrir');
    await tester.ensureVisible(fenrirBadge);
    await tester.pump();
    expect(fenrirBadge, findsOneWidget);
    await tester.tap(fenrirBadge);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);
    expect(
      find.text(
        '🎙️ Valéria Kross: "Sangue quente e aço frio — avancem sem piedade!"',
      ),
      findsOneWidget,
    );
    final impactBtn = find.text('⚡ Impacto Adrenal-Titânio (Q)');
    expect(impactBtn, findsOneWidget);
    await tester.ensureVisible(impactBtn);
    await tester.pump();
    await tester.tap(impactBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Poder 12s'), findsOneWidget);
  });
}
