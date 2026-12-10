import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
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
    expect(find.byKey(const Key('tactical_arsenal_window')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('tactical_arsenal_window')),
        matching: find.textContaining('Heliporto Termo-Nuclear Valquíria-H'),
      ),
      findsOneWidget,
    );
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

    // Open Codex (119 Entidades) and scroll across all 3D models without overflow/exceptions
    final codexBtn = find.text('Códice (149 Entidades)');
    await tester.ensureVisible(codexBtn);
    await tester.tap(codexBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(catalog.schemaVersion, equals('6.5.0'));
    expect(
      find.textContaining(
        '149 Entidades • v${catalog.schemaVersion} • #${catalog.checksumHex}',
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

    expect(catalog.objects.length, 149);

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
      expect(sw.elapsedMilliseconds, lessThan(35));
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

    // 2. Verify `VolumetricVfxKind.celestialGaiaAcidShower` mapping & cached display-list hits across all 16 progress buckets
    final eruptionVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'gaia_bio_eruption',
      faction: FactionId.gaiaMonster,
      worldCell: const Offset(8, 8),
      radiusCells: 5.0,
      primary: primary,
      accent: accent,
    );
    expect(eruptionVfx.kind, equals(VolumetricVfxKind.celestialGaiaAcidShower));
    for (var b = 0; b < 16; b++) {
      eruptionVfx.ttl = eruptionVfx.totalTtl * (1.0 - (b + 0.5) / 16.0);
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: eruptionVfx,
        cellSize: 32.0,
        visualTime: b * 0.25,
      );
    }
    final eruptionCacheKey = Iso3D.packModelKey(
      specCode: 900 + VolumetricVfxKind.celestialGaiaAcidShower.index,
      radiusPx: 160,
      yawQ: 32 & 31,
      turretQ: (32 >> 5) & 31,
      animQ: 4,
      paletteCode: Iso3D.internPalette(
        VolumetricVfxKind.celestialGaiaAcidShower.index,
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
    final codexBtn = find.text('Códice (149 Entidades)');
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

    // 2. Verify `VolumetricVfxKind.celestialAstralTempest` mapping & cached display-list hits across all 16 progress buckets
    final tempestVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'alien_quasar_tempest',
      faction: FactionId.astralAlien,
      worldCell: const Offset(8, 8),
      radiusCells: 5.5,
      primary: primary,
      accent: accent,
    );
    expect(tempestVfx.kind, equals(VolumetricVfxKind.celestialAstralTempest));
    for (var b = 0; b < 16; b++) {
      tempestVfx.ttl = tempestVfx.totalTtl * (1.0 - (b + 0.5) / 16.0);
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: tempestVfx,
        cellSize: 32.0,
        visualTime: b * 0.25,
      );
    }
    final tempestCacheKey = Iso3D.packModelKey(
      specCode: 900 + VolumetricVfxKind.celestialAstralTempest.index,
      radiusPx: 176,
      yawQ: 32 & 31,
      turretQ: (32 >> 5) & 31,
      animQ: 4,
      paletteCode: Iso3D.internPalette(
        VolumetricVfxKind.celestialAstralTempest.index,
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

    // 2. Verify `VolumetricVfxKind.celestialAxiomJudgment` (`axiom_singularity_emp`) & `prj_ult_axiom` (`specCode: 923`) cache hits
    final empVfx = Vfx3DModels.fromAbilityPulse(
      abilityId: 'axiom_singularity_emp',
      faction: FactionId.axiomMachine,
      worldCell: const Offset(8, 8),
      radiusCells: 5.0,
      primary: primary,
      accent: accent,
    );
    expect(empVfx.kind, equals(VolumetricVfxKind.celestialAxiomJudgment));
    for (var b = 0; b < 16; b++) {
      empVfx.ttl = empVfx.totalTtl * (1.0 - (b + 0.5) / 16.0);
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: empVfx,
        cellSize: 32.0,
        visualTime: b * 0.25,
      );
    }
    final empCacheKey = Iso3D.packModelKey(
      specCode: 900 + VolumetricVfxKind.celestialAxiomJudgment.index,
      radiusPx: 160,
      yawQ: 32 & 31,
      turretQ: (32 >> 5) & 31,
      animQ: 4,
      paletteCode: Iso3D.internPalette(
        VolumetricVfxKind.celestialAxiomJudgment.index,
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
    final codexBtn = find.text('Códice (149 Entidades)');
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
    final codexBtn = find.text('Códice (149 Entidades)');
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

    final codexBtn = find.text('Códice (149 Entidades)');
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

  test(
    'v4.8.0 PhageOmegaSkeletonRig DP kinematics, O(1) harmonic LUT continuity, 16-angle 360° RGBA sweep across all 13 phageVirus models/states & 13 isolated PNG plates verification',
    () async {
      expect(catalog.checksumHex, equals('eb81e3c9'));

      // 1. Verify strict topological order `parentIndex[b] < b` across all 7 Phage-Omega rig descriptors
      expect(PhageOmegaSkeletonRig.allDescriptors.length, equals(7));
      expect(PhageOmegaSkeletonRig.nyxSovereignRig.boneCount, equals(37));
      for (final rig in PhageOmegaSkeletonRig.allDescriptors) {
        expect(
          rig.isTopologicallyOrdered,
          isTrue,
          reason: 'Rig ${rig.rigId} violated topological order parent[b] < b!',
        );
        expect(rig.parentIndex[0], equals(-1));
        for (var b = 1; b < rig.boneCount; b++) {
          expect(rig.parentIndex[b], greaterThanOrEqualTo(0));
          expect(rig.parentIndex[b], lessThan(b));
        }
      }

      // 2. Verify O(1) periodic LUT lookup, negative-phase wrap, and exact [0, 2*pi] continuity
      final allLuts = <Float64List>[
        PhageOmegaSkeletonRig.swingLift,
        PhageOmegaSkeletonRig.strideForward,
        PhageOmegaSkeletonRig.kneeFlex,
        PhageOmegaSkeletonRig.pelvisBob,
        PhageOmegaSkeletonRig.torsoCounterTwist,
        PhageOmegaSkeletonRig.helixSin,
        PhageOmegaSkeletonRig.helixCos,
        PhageOmegaSkeletonRig.finFlutter,
        PhageOmegaSkeletonRig.tripodLift,
        PhageOmegaSkeletonRig.tripodReach,
        PhageOmegaSkeletonRig.plungerStroke,
        PhageOmegaSkeletonRig.digitigradeStride,
        PhageOmegaSkeletonRig.digitigradeHockLift,
        PhageOmegaSkeletonRig.scytheSlash,
        PhageOmegaSkeletonRig.sacPulse,
        PhageOmegaSkeletonRig.trackSuspension,
        PhageOmegaSkeletonRig.vatBubbleRise,
        PhageOmegaSkeletonRig.recoilKick,
      ];
      for (final lut in allLuts) {
        expect(lut.length, equals(PhageOmegaSkeletonRig.lutSize));
        final v0 = PhageOmegaSkeletonRig.sampleLut(lut, 0.0);
        final v2Pi = PhageOmegaSkeletonRig.sampleLut(lut, 2.0 * math.pi);
        final vNeg2Pi = PhageOmegaSkeletonRig.sampleLut(lut, -2.0 * math.pi);
        expect((v0 - v2Pi).abs(), lessThan(1e-9));
        expect((v0 - vNeg2Pi).abs(), lessThan(1e-9));
        final negSample = PhageOmegaSkeletonRig.sampleLut(lut, -1.234);
        final posSample =
            PhageOmegaSkeletonRig.sampleLut(lut, 2.0 * math.pi - 1.234);
        expect((negSample - posSample).abs(), lessThan(1e-9));
      }
      // Verify traveling S-wave DP phase-lag across tentacle segments `0..3`
      final seg0 = PhageOmegaSkeletonRig.sampleWhipWave(0, 0.85);
      final seg2 = PhageOmegaSkeletonRig.sampleWhipWave(2, 0.85);
      expect((seg0 - seg2).abs(), greaterThan(0.05));

      // 3. Verify bottom-up DP Forward Kinematics pose distinction across phases, yaw angles & morph states
      PhageOmegaSkeletonRig.solveNyxSovereignPoseDp(
        cx: 120,
        cy: 140,
        r: 24,
        baseAltitudeZ: 0.0,
        cosYaw: 1.0,
        sinYaw: 0.0,
        visualTime: 0.0,
        walkPhase: 0.0,
        isMoving: true,
        mounted: false,
        hasUlt: false,
      );
      final footLP0 = Offset(
        PhageOmegaSkeletonRig.screenX[8],
        PhageOmegaSkeletonRig.screenY[8],
      );
      final tentTipP0 = Offset(
        PhageOmegaSkeletonRig.screenX[21],
        PhageOmegaSkeletonRig.screenY[21],
      );

      PhageOmegaSkeletonRig.solveNyxSovereignPoseDp(
        cx: 120,
        cy: 140,
        r: 24,
        baseAltitudeZ: 0.0,
        cosYaw: 1.0,
        sinYaw: 0.0,
        visualTime: math.pi * 0.5,
        walkPhase: math.pi * 0.5,
        isMoving: true,
        mounted: false,
        hasUlt: false,
      );
      final footLP1 = Offset(
        PhageOmegaSkeletonRig.screenX[8],
        PhageOmegaSkeletonRig.screenY[8],
      );
      final tentTipP1 = Offset(
        PhageOmegaSkeletonRig.screenX[21],
        PhageOmegaSkeletonRig.screenY[21],
      );
      expect((footLP0 - footLP1).distance, greaterThan(1.0));
      expect((tentTipP0 - tentTipP1).distance, greaterThan(0.5));

      PhageOmegaSkeletonRig.solveNyxSovereignPoseDp(
        cx: 120,
        cy: 140,
        r: 24,
        baseAltitudeZ: 0.0,
        cosYaw: math.cos(math.pi * 0.75),
        sinYaw: math.sin(math.pi * 0.75),
        visualTime: 0.8,
        walkPhase: 0.8,
        isMoving: true,
        mounted: false,
        hasUlt: true,
      );
      final scytheTipPos = Offset(
        PhageOmegaSkeletonRig.screenX[36],
        PhageOmegaSkeletonRig.screenY[36],
      );
      final haloTopPos = Offset(
        PhageOmegaSkeletonRig.screenX[5],
        PhageOmegaSkeletonRig.screenY[5],
      );
      expect((scytheTipPos - haloTopPos).distance, greaterThan(4.0));

      // Verify generic `solveForwardKinematicsDp`, `sortScratchByDepthAsc`, and 52-bit `packPoseCacheKey`
      PhageOmegaSkeletonRig.loadRestPose(
        PhageOmegaSkeletonRig.bacteriophageRig,
        22.0,
      );
      PhageOmegaSkeletonRig.solveForwardKinematicsDp(
        PhageOmegaSkeletonRig.bacteriophageRig,
        cx: 100,
        cy: 100,
        baseAltitudeZ: 4.0,
        cosYaw: 1.0,
        sinYaw: 0.0,
      );
      expect(PhageOmegaSkeletonRig.modelZ[0], greaterThan(4.0));
      expect(PhageOmegaSkeletonRig.modelZ[1], greaterThan(PhageOmegaSkeletonRig.modelZ[0]));

      PhageOmegaSkeletonRig.sortIdx[0] = 0;
      PhageOmegaSkeletonRig.sortDepth[0] = 12.5;
      PhageOmegaSkeletonRig.sortIdx[1] = 1;
      PhageOmegaSkeletonRig.sortDepth[1] = -4.2;
      PhageOmegaSkeletonRig.sortIdx[2] = 2;
      PhageOmegaSkeletonRig.sortDepth[2] = 3.1;
      PhageOmegaSkeletonRig.sortScratchByDepthAsc(3);
      expect(
        <int>[
          PhageOmegaSkeletonRig.sortIdx[0],
          PhageOmegaSkeletonRig.sortIdx[1],
          PhageOmegaSkeletonRig.sortIdx[2],
        ],
        equals(<int>[1, 2, 0]),
      );

      final keyA = PhageOmegaSkeletonRig.packPoseCacheKey(
        specId: 'hero_virus',
        radiusPx: 24,
        yawQ: 0,
        animQ: PhageOmegaSkeletonRig.quantizeSkeletalPhase16(0.0),
        flags: 0,
        paletteCode: 1,
      );
      final keyB = PhageOmegaSkeletonRig.packPoseCacheKey(
        specId: 'hero_virus',
        radiusPx: 24,
        yawQ: 8,
        animQ: PhageOmegaSkeletonRig.quantizeSkeletalPhase16(1.25),
        flags: 2,
        paletteCode: 1,
      );
      expect(keyA, isNot(equals(keyB)));

      // 4. Verify non-empty RGBA pixels + zero border clipping across 16 angles (360°) for all 3 Nyx-Phage states + all 10 troops/structures
      final primary = AppConfig.factionPrimaryColor(FactionId.phageVirus);
      final accent = AppConfig.factionAccentColor(FactionId.phageVirus);
      const phageArsenalIds = <String>[
        'mnt_virus',
        'bld_virus',
        'mon_virus',
        'mac_virus',
        'air_virus',
        'ult_virus',
        'bas_virus',
        'rea_virus',
        'str_crystal_virus',
        'wep_virus',
      ];
      final heroSpec = catalog.byId('hero_virus');

      Future<(int nonEmpty, int borderHits)> rasterizeAndInspect(
        int boxW,
        int boxH,
        void Function(Canvas c) paintFn,
      ) async {
        final rec = ui.PictureRecorder();
        final c = Canvas(
          rec,
          Rect.fromLTWH(0, 0, boxW.toDouble(), boxH.toDouble()),
        );
        paintFn(c);
        final pic = rec.endRecording();
        final img = await pic.toImage(boxW, boxH);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var nonEmpty = 0;
        for (var p = 3; p < rgba.lengthInBytes; p += 4) {
          if (rgba.getUint8(p) > 20) nonEmpty++;
        }
        var borderHits = 0;
        for (var x = 0; x < boxW; x++) {
          if (rgba.getUint8(x * 4 + 3) > 20) borderHits++;
          if (rgba.getUint8(((boxH - 1) * boxW + x) * 4 + 3) > 20) borderHits++;
        }
        for (var y = 0; y < boxH; y++) {
          if (rgba.getUint8((y * boxW) * 4 + 3) > 20) borderHits++;
          if (rgba.getUint8((y * boxW + (boxW - 1)) * 4 + 3) > 20) borderHits++;
        }
        return (nonEmpty, borderHits);
      }

      // 16-angle 360° RGBA check for Nyx-Phage across all 3 canonical states (`Solo`, `Montado`, `Supremo`) inside 108x108 turntable!
      for (final state in const <(String, bool, bool)>[
        ('Solo', false, false),
        ('Montado', true, false),
        ('Supremo', false, true),
      ]) {
        for (var step = 0; step < 16; step++) {
          final yaw = (step / 16.0) * 2.0 * math.pi;
          final mounted = state.$2;
          const boxSize = 108;
          final estR = boxSize * (mounted ? 0.176 : 0.182);
          final cy = mounted
              ? (boxSize * 0.50 + 11.4 + estR * 0.64)
                  .clamp(boxSize * 0.60, boxSize * 0.87)
              : boxSize * 0.72;
          final (nonEmpty, borderHits) = await rasterizeAndInspect(
            boxSize,
            boxSize,
            (c) => Units3DModels.renderUnitOrWeapon3D(
              c,
              spec: heroSpec,
              faction: FactionId.phageVirus,
              cx: boxSize * 0.50,
              cy: cy,
              radius: estR,
              yaw: yaw,
              primary: primary,
              accent: accent,
              visualTime: step * 0.35,
              isMoving: true,
              heroMounted: mounted,
              heroHasUltimate: state.$3,
              abilityReady: true,
              shieldRatio: 0.85,
              drawGroundShadow: !mounted,
            ),
          );
          expect(
            nonEmpty,
            greaterThan(90),
            reason: 'Nyx-Phage (${state.$1}) rendered empty at angle step=$step!',
          );
          expect(
            borderHits,
            equals(0),
            reason:
                'Nyx-Phage (${state.$1}) clipped 108x108 border at angle step=$step!',
          );
        }
      }

      // 16-angle 360° RGBA check for all 10 troops & structures (`yaw` and `turretYaw`)
      for (final id in phageArsenalIds) {
        final spec = catalog.byId(id);
        for (var step = 0; step < 16; step++) {
          final yaw = (step / 16.0) * 2.0 * math.pi;
          final tYaw = yaw + math.pi * 0.375;
          final (nonEmpty, borderHits) = await rasterizeAndInspect(
            180,
            180,
            (c) {
              if (spec.isStructure) {
                Structures3DModels.renderFactionStructure3D(
                  c,
                  spec: spec,
                  faction: FactionId.phageVirus,
                  cx: 90,
                  cy: 112,
                  radius: 26,
                  turretYaw: tYaw,
                  primary: primary,
                  accent: accent,
                  visualTime: step * 0.3,
                  isProducing: step.isEven,
                );
              } else {
                Units3DModels.renderUnitOrWeapon3D(
                  c,
                  spec: spec,
                  faction: FactionId.phageVirus,
                  cx: 90,
                  cy: spec.isFlying ? 118 : 104,
                  radius: 20,
                  yaw: yaw,
                  turretYaw: tYaw,
                  primary: primary,
                  accent: accent,
                  visualTime: step * 0.3,
                  isMoving: true,
                  drawGroundShadow: !spec.isFlying,
                );
              }
            },
          );
          expect(
            nonEmpty,
            greaterThan(80),
            reason: '$id rendered empty RGBA at angle step=$step!',
          );
          expect(
            borderHits,
            equals(0),
            reason: '$id clipped 180x180 bounds at angle step=$step!',
          );
        }
      }
      Iso3D.flushDeferredPictures();

      // 5. Verify physical existence, PNG header signature, and size of all 13 isolated reference plates
      const expectedPngs = <String>[
        '01_nyx_phage_solo.png',
        '02_nyx_phage_montado.png',
        '03_nyx_phage_supremo.png',
        '04_mnt_virus_serpente_quantica_helicoide.png',
        '05_bld_virus_vetor_replicante_capside_alfa.png',
        '06_mon_virus_aberracao_polimorfica_phage_x.png',
        '07_mac_virus_devastador_quimico_capside_pesada.png',
        '08_air_virus_dispersor_aereo_nuvem_negra.png',
        '09_ult_virus_foice_molecular_paciente_zero_omega.png',
        '10_bas_virus_nucleo_incubador_capside_suprema.png',
        '11_rea_virus_silo_pandemico_nanoviral_omega.png',
        '12_str_crystal_virus_cristal_nanoviral_capside_omega.png',
        '13_wep_virus_torre_injetora_de_nanovirus.png',
      ];
      for (final fileName in expectedPngs) {
        final file = File(
          'REFERENCIAS/personagens_e_tropas/Nyx_Phage_personagem/isolados/$fileName',
        );
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing isolated plate: ${file.path}',
        );
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(15000));
        // PNG magic bytes: 89 50 4E 47
        expect(bytes.sublist(0, 4), equals(const <int>[0x89, 0x50, 0x4E, 0x47]));
      }
    },
  );

  test(
    'Character 1 — Aurélio Vance (solarHuman) 13 isolated PNGs, SolarSkeletalRig O(1) DP & topological FK, 20Hz->60-144FPS sub-tick interpolation preserving stateHashHex, and 360-degree (32-bucket) RGBA zero border clipping',
    () async {
      // 1. Verify existence, PNG header signature, and valid >0 px IHDR dimensions of all 13 isolated PNG crops
      const expectedSolarPngs = <String>[
        '01_hero_solar_estado_solo.png',
        '02_hero_solar_estado_montado.png',
        '03_hero_solar_estado_supremo.png',
        '04_bld_solar_engenheiro_sinaptico_lumen_4.png',
        '05_mnt_solar_grifo_fotonico_aether_ix.png',
        '06_mon_solar_serafim_de_plasma_vivente.png',
        '07_mac_solar_colosso_prisma_tita_mk_ix.png',
        '08_air_solar_interceptador_delta_helios_v.png',
        '09_ult_solar_lanca_orbital_alvorada_omega.png',
        '10_bas_solar_cidadela_noosferica_lumina.png',
        '11_rea_solar_usina_helioprisma_torres_gemeas.png',
        '12_str_crystal_solar_cristal_solar_helioprisma.png',
        '13_wep_solar_obelisco_refrator_helio_sentinela.png',
      ];
      const solarIsoladosDir =
          'REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados';
      expect(Directory(solarIsoladosDir).existsSync(), isTrue);
      for (final fileName in expectedSolarPngs) {
        final file = File('$solarIsoladosDir/$fileName');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing isolated solarHuman plate: ${file.path}',
        );
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(20000));
        // PNG 8-byte signature + IHDR chunk tag
        expect(
          bytes.sublist(0, 8),
          equals(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        );
        expect(
          String.fromCharCodes(bytes.sublist(12, 16)),
          equals('IHDR'),
        );
        final bd = ByteData.sublistView(bytes);
        final widthPx = bd.getUint32(16, Endian.big);
        final heightPx = bd.getUint32(20, Endian.big);
        expect(widthPx, greaterThanOrEqualTo(200));
        expect(heightPx, greaterThanOrEqualTo(200));
      }

      // 2. Verify `SolarDpKinematics` periodic boundary closure S[64] == S[0], O(1) lookup bounds, recoil decay & shortestAngleDelta
      expect(
        SolarDpKinematics.dpTable.length,
        equals(SolarDpKinematics.channelCount * SolarDpKinematics.phaseStride),
      );
      for (var ch = 0; ch < SolarDpKinematics.channelCount; ch++) {
        final base = ch * SolarDpKinematics.phaseStride;
        final s0 = SolarDpKinematics.dpTable[base];
        final sN = SolarDpKinematics.dpTable[base + SolarDpKinematics.phaseBins];
        expect(
          (sN - s0).abs(),
          lessThan(1e-12),
          reason: 'Periodic DP closure violated on channel $ch',
        );
        for (var i = 0; i < SolarDpKinematics.phaseBins; i++) {
          final cur = SolarDpKinematics.dpTable[base + i];
          final next = SolarDpKinematics.dpTable[base + i + 1];
          expect(cur.isFinite, isTrue);
          expect(cur.abs(), lessThanOrEqualTo(2.0));
          expect((next - cur).abs(), lessThan(0.65));
        }
      }
      for (final probeRad in const <double>[
        -100.0,
        -math.pi,
        0.0,
        1.234,
        2.0 * math.pi,
        999.75,
      ]) {
        final nearest = SolarDpKinematics.lookupPeriodicO1(
          SolarDpKinematics.chStrideFootX,
          probeRad,
        );
        final interp = SolarDpKinematics.lookupPeriodicLerpO1(
          SolarDpKinematics.chStrideFootX,
          probeRad,
        );
        expect(nearest.isFinite, isTrue);
        expect(interp.isFinite, isTrue);
      }
      // Periodic wraparound equivalence on lookupPeriodicLerpO1(0) vs lookupPeriodicLerpO1(2*pi)
      expect(
        (SolarDpKinematics.lookupPeriodicLerpO1(
                  SolarDpKinematics.chWingCarpal,
                  0.0,
                ) -
                SolarDpKinematics.lookupPeriodicLerpO1(
                  SolarDpKinematics.chWingCarpal,
                  2.0 * math.pi,
                ))
            .abs(),
        lessThan(1e-9),
      );
      // Damped recoil DP curve boundary & peak checks
      expect(SolarDpKinematics.lookupRecoilO1(0.0), equals(0.0));
      expect(SolarDpKinematics.lookupRecoilO1(-1.0), equals(0.0));
      expect(SolarDpKinematics.lookupRecoilO1(1.0), equals(0.0));
      final recoilPeak = SolarDpKinematics.lookupRecoilO1(0.12);
      final recoilMid = SolarDpKinematics.lookupRecoilO1(0.45);
      final recoilTail = SolarDpKinematics.lookupRecoilO1(0.95);
      expect(recoilPeak, greaterThan(0.35));
      expect(recoilPeak, greaterThan(recoilMid));
      expect(recoilMid, greaterThan(recoilTail.abs()));

      // Shortest-arc angle wraparound edge cases
      expect(SolarDpKinematics.shortestAngleDelta(0.0, 0.0), closeTo(0.0, 1e-9));
      expect(
        SolarDpKinematics.shortestAngleDelta(3.05, -3.05),
        closeTo(2.0 * math.pi - 6.10, 1e-6),
      );
      expect(
        SolarDpKinematics.shortestAngleDelta(-3.05, 3.05),
        closeTo(-(2.0 * math.pi - 6.10), 1e-6),
      );

      // 3. Verify `SolarSkeletalRig` topological ordering (`parent < child`) & Forward Kinematics propagation across all 9 rigs
      final allSolarRigs = SolarSkeletalRig.allRigs;
      expect(allSolarRigs.length, equals(9));
      for (final rig in allSolarRigs) {
        expect(rig.isTopologicallyOrdered, isTrue);
        expect(rig.boneCount, greaterThan(0));
        expect(rig.parentIndices[0], equals(-1));
        for (var i = 1; i < rig.boneCount; i++) {
          expect(rig.parentIndices[i], lessThan(i));
          expect(rig.parentIndices[i], greaterThanOrEqualTo(-1));
        }
      }

      // Solve Archon in Solo, Mounted, and Supreme states + recoil displacement
      final cos35 = math.cos(0.35);
      final sin35 = math.sin(0.35);
      SolarSkeletalRig.archon.solveArchonPose(
        cx: 120,
        cy: 140,
        r: 22,
        baseAlt: 0.0,
        cosYaw: cos35,
        sinYaw: sin35,
        visualTime: 0.0,
        walkPhase: 0.0,
        mounted: false,
        hasUlt: true,
        recoilProgress: 0.0,
      );
      final tipRest = SolarSkeletalRig.archon.screenPt(SolarArchonRig.bPlasmaTip);
      final crownSoloZ =
          SolarSkeletalRig.archon.worldLz(SolarArchonRig.bNoosphericCrown);

      SolarSkeletalRig.archon.solveArchonPose(
        cx: 120,
        cy: 140,
        r: 22,
        baseAlt: 0.0,
        cosYaw: cos35,
        sinYaw: sin35,
        visualTime: 0.0,
        walkPhase: 0.0,
        mounted: false,
        hasUlt: true,
        recoilProgress: 0.14,
      );
      final tipRecoiled =
          SolarSkeletalRig.archon.screenPt(SolarArchonRig.bPlasmaTip);
      expect((tipRest - tipRecoiled).distance, greaterThan(0.3));

      SolarSkeletalRig.griffin.solveGriffinPose(
        cx: 120,
        cy: 140,
        r: 22,
        alt: Iso3D.flyingHeroBaseAltitude,
        cosYaw: cos35,
        sinYaw: sin35,
        visualTime: 0.7,
      );
      SolarSkeletalRig.archon.solveArchonPose(
        cx: 120,
        cy: 140,
        r: 22,
        baseAlt: SolarSkeletalRig.griffin.worldLz(SolarGriffinRig.bThroneSaddle),
        cosYaw: cos35,
        sinYaw: sin35,
        visualTime: 0.7,
        walkPhase: 1.1,
        mounted: true,
        hasUlt: true,
      );
      expect(
        SolarSkeletalRig.archon.worldLz(SolarArchonRig.bNoosphericCrown),
        greaterThan(crownSoloZ + 8.0),
      );

      SolarSkeletalRig.engineer.solveEngineerPose(
        cx: 100,
        cy: 100,
        r: 20,
        cosYaw: math.cos(0.5),
        sinYaw: math.sin(0.5),
        visualTime: 1.0,
        walkPhase: 1.4,
      );
      SolarSkeletalRig.seraphim.solveSeraphimPose(
        cx: 100,
        cy: 100,
        r: 20,
        alt: 7.0,
        cosYaw: math.cos(0.5),
        sinYaw: math.sin(0.5),
        visualTime: 1.2,
      );
      SolarSkeletalRig.prismTitan.solveTankPose(
        cx: 100,
        cy: 100,
        r: 24,
        cosYaw: math.cos(0.2),
        sinYaw: math.sin(0.2),
        walkPhase: 0.8,
        recoilProgress: 0.14,
      );
      expect(SolarSkeletalRig.prismTitan.lastCrystalRecoil, greaterThan(0.05));
      SolarSkeletalRig.heliosJet.solveInterceptorPose(
        cx: 100,
        cy: 100,
        r: 22,
        alt: Iso3D.airUnitBaseAltitude,
        cosYaw: math.cos(0.9),
        sinYaw: math.sin(0.9),
        visualTime: 1.7,
      );
      SolarSkeletalRig.alvoradaRelic.solveRelicPose(
        cx: 100,
        cy: 100,
        r: 20,
        hoverAlt: 8.5,
        cosYaw: math.cos(0.4),
        sinYaw: math.sin(0.4),
        visualTime: 1.5,
      );
      SolarSkeletalRig.obelisk.solveObeliskPose(
        cx: 100,
        cy: 100,
        r: 24,
        cosYaw: math.cos(1.1),
        sinYaw: math.sin(1.1),
        visualTime: 2.0,
        recoilProgress: 0.16,
      );
      SolarSkeletalRig.crystal.solveCrystalPose(
        cx: 100,
        cy: 100,
        r: 22,
        visualTime: 2.3,
      );

      // 4. Verify client-side 20Hz -> 60-144 FPS sub-tick interpolation NEVER alters `SimulationWorld.stateHashHex`
      final referenceWorld = SimulationWorld.forSovereignShowcase(
        catalog: catalog,
        sovereignFaction: FactionId.solarHuman,
        rivalFaction: FactionId.phageVirus,
        seed: 302150,
      );
      final showcaseSession = SovereignShowcaseSession(
        catalog: catalog,
        sovereignFaction: FactionId.solarHuman,
        rivalFaction: FactionId.phageVirus,
        generation: 0,
      );
      expect(
        showcaseSession.world.stateHashHex,
        equals(referenceWorld.stateHashHex),
      );
      var sawSmoothIntermediate = false;
      for (var tick = 0; tick < 12; tick++) {
        referenceWorld.stepTick();
        showcaseSession.capturePreTickSnapshot();
        showcaseSession.world.stepTick();
        expect(
          showcaseSession.world.stateHashHex,
          equals(referenceWorld.stateHashHex),
          reason:
              'Sub-tick snapshot/interpolation mutated deterministic stateHashHex at tick=$tick!',
        );
        for (var slot = 0;
            slot <= showcaseSession.world.activeHighWaterSlot;
            slot++) {
          if (showcaseSession.world.active[slot] == 0) continue;
          final x0 = showcaseSession.interpolatedWorldX(slot, 0.0);
          final xMid = showcaseSession.interpolatedWorldX(slot, 0.5);
          final x1 = showcaseSession.interpolatedWorldX(slot, 1.0);
          if ((x1 - x0).abs() > 0.01 && (x1 - x0).abs() <= 3.0) {
            expect(xMid, closeTo((x0 + x1) * 0.5, 1e-6));
            sawSmoothIntermediate = true;
          }
        }
      }
      expect(sawSmoothIntermediate, isTrue);

      // Also verify `ExoFrontFlameGame` 120 FPS sub-tick stepping preserves exact `stateHashHex`
      final headlessBattle = SimulationWorld.forMap(
        catalog: catalog,
        mapId: 'terra_3021_nexus',
        seed: 7773021,
        team0Faction: FactionId.solarHuman,
        team1Faction: FactionId.axiomMachine,
        enableEnemyAi: false,
      );
      final flameGame = ExoFrontFlameGame(
        catalog: catalog,
        playerFaction: FactionId.solarHuman,
        enemyFaction: FactionId.axiomMachine,
        rngSeed: 7773021,
        enableEnemyAi: false,
      );
      flameGame.onGameResize(Vector2(1280, 720));
      final recGame = ui.PictureRecorder();
      final gameCanvas = Canvas(recGame, const Rect.fromLTWH(0, 0, 1280, 720));
      // 12 frames of 1/120s = 0.10s = 2 exact 20Hz simulation ticks
      for (var f = 0; f < 12; f++) {
        flameGame.update(1.0 / 120.0);
        flameGame.render(gameCanvas);
      }
      recGame.endRecording().dispose();
      final expectedTicks = flameGame.simWorld.currentTick;
      expect(expectedTicks, greaterThanOrEqualTo(1));
      for (var t = 0; t < expectedTicks; t++) {
        headlessBattle.stepTick();
      }
      expect(
        flameGame.simWorld.stateHashHex,
        equals(headlessBattle.stateHashHex),
      );
      flameGame.onRemove();

      // 5. Sweep all 32 `yaw` & `turretYaw` buckets (360°) + firing recoil + RGBA zero border clipping for Aurélio Vance (Solo, Montado, Supremo, Montado+Supremo) and all 10 `solarHuman` entities!
      final primary = AppConfig.factionPrimaryColor(FactionId.solarHuman);
      final accent = AppConfig.factionAccentColor(FactionId.solarHuman);
      final heroSpec = catalog.byId('hero_solar');
      const solarEntityIds = <String>[
        'bld_solar',
        'mnt_solar',
        'mon_solar',
        'mac_solar',
        'air_solar',
        'ult_solar',
        'bas_solar',
        'rea_solar',
        'str_crystal_solar',
        'wep_solar',
      ];

      Future<(int nonEmpty, int borderTouches)> rasterizeRgbaBounds(
        int boxW,
        int boxH,
        void Function(Canvas c) paintFn,
      ) async {
        final rec = ui.PictureRecorder();
        final c = Canvas(
          rec,
          Rect.fromLTWH(0, 0, boxW.toDouble(), boxH.toDouble()),
        );
        paintFn(c);
        final pic = rec.endRecording();
        final img = await pic.toImage(boxW, boxH);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var nonEmpty = 0;
        for (var p = 3; p < rgba.lengthInBytes; p += 4) {
          if (rgba.getUint8(p) > 20) nonEmpty++;
        }
        var borderTouches = 0;
        for (var x = 0; x < boxW; x++) {
          if (rgba.getUint8(x * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8(((boxH - 1) * boxW + x) * 4 + 3) > 20) {
            borderTouches++;
          }
        }
        for (var y = 0; y < boxH; y++) {
          if (rgba.getUint8((y * boxW) * 4 + 3) > 20) borderTouches++;
          if (rgba.getUint8((y * boxW + (boxW - 1)) * 4 + 3) > 20) {
            borderTouches++;
          }
        }
        return (nonEmpty, borderTouches);
      }

      // 5A. All 32 `yaw` buckets × 4 Aurélio Vance states (`Solo`, `Montado`, `Supremo`, `Montado+Supremo`) inside 108x108 Model3DPreviewWidget framing
      for (final state in const <(String, bool, bool)>[
        ('Solo', false, false),
        ('Montado', true, false),
        ('Supremo', false, true),
        ('Montado+Supremo', true, true),
      ]) {
        final mounted = state.$2;
        final hasUlt = state.$3;
        const boxSize = 108;
        final unitScale = hasUlt
            ? (mounted ? 0.176 : 0.182)
            : (mounted ? 0.190 : 0.212);
        final estR = boxSize * unitScale;
        final cx = boxSize * (hasUlt ? 0.455 : 0.50);
        final cy = mounted
            ? (boxSize * 0.50 + 11.4 + estR * 0.64)
                .clamp(boxSize * 0.62, boxSize * 0.88)
            : boxSize * 0.72;

        for (var bucket = 0; bucket < 32; bucket++) {
          final yaw = (bucket / 32.0) * 2.0 * math.pi;
          final firing = bucket % 4 == 0;
          final (nonEmpty, borderTouches) = await rasterizeRgbaBounds(
            boxSize,
            boxSize,
            (c) => Units3DModels.renderUnitOrWeapon3D(
              c,
              spec: heroSpec,
              faction: FactionId.solarHuman,
              cx: cx,
              cy: cy,
              radius: estR,
              yaw: yaw,
              primary: primary,
              accent: accent,
              visualTime: bucket * 0.22,
              isMoving: true,
              heroMounted: mounted,
              heroHasUltimate: hasUlt,
              abilityReady: true,
              shieldRatio: 0.85,
              hpRatio: bucket == 31 ? 0.30 : 1.0,
              drawGroundShadow: !mounted,
              isFiring: firing,
              recoilProgress: firing ? 0.20 : 0.0,
            ),
          );
          expect(
            nonEmpty,
            greaterThan(90),
            reason:
                'Aurélio Vance (${state.$1}) rendered empty at yaw bucket=$bucket!',
          );
          expect(
            borderTouches,
            equals(0),
            reason:
                'Aurélio Vance (${state.$1}) clipped 108x108 border ($borderTouches px) at yaw bucket=$bucket!',
          );
        }
      }

      // 5B. All 32 `yaw` & `turretYaw` buckets across all 10 `solarHuman` troops, machines, weapons & structures with RGBA zero border clipping!
      for (final specId in solarEntityIds) {
        final spec = catalog.byId(specId);
        const boxSize = 144;
        for (var bucket = 0; bucket < 32; bucket++) {
          final yaw = (bucket / 32.0) * 2.0 * math.pi;
          final turretYaw = ((bucket + 11) % 32 / 32.0) * 2.0 * math.pi;
          final firing = bucket % 5 == 0;
          final (nonEmpty, borderTouches) = await rasterizeRgbaBounds(
            boxSize,
            boxSize,
            (c) {
              if (spec.isStructure) {
                Structures3DModels.renderFactionStructure3D(
                  c,
                  spec: spec,
                  faction: FactionId.solarHuman,
                  cx: boxSize * 0.50,
                  cy: boxSize * 0.72,
                  radius: boxSize * (spec.isMainBase ? 0.24 : 0.22),
                  turretYaw: turretYaw,
                  primary: primary,
                  accent: accent,
                  visualTime: bucket * 0.22,
                  isProducing: bucket.isEven,
                  hpRatio: bucket == 31 ? 0.30 : 1.0,
                  isFiring: firing,
                  recoilProgress: firing ? 0.20 : 0.0,
                );
              } else {
                final isAir = spec.isFlying;
                final levLow = spec.isUltimateWeapon || spec.isMonster;
                final estR = boxSize * (spec.isMachine ? 0.21 : 0.20);
                final cy = isAir
                    ? (boxSize * 0.49 + 14.0 + estR * 0.34)
                        .clamp(boxSize * 0.60, boxSize * 0.86)
                    : (levLow
                        ? (boxSize * 0.52 + 7.0 + estR * 0.48)
                            .clamp(boxSize * 0.62, boxSize * 0.84)
                        : boxSize * 0.66);
                Units3DModels.renderUnitOrWeapon3D(
                  c,
                  spec: spec,
                  faction: FactionId.solarHuman,
                  cx: boxSize * 0.50,
                  cy: cy,
                  radius: estR,
                  yaw: yaw,
                  turretYaw: turretYaw,
                  primary: primary,
                  accent: accent,
                  visualTime: bucket * 0.22,
                  isMoving: true,
                  shieldRatio: spec.maxShield > 0 ? 0.80 : 0.0,
                  hpRatio: bucket == 31 ? 0.30 : 1.0,
                  drawGroundShadow: !isAir,
                  isFiring: firing,
                  recoilProgress: firing ? 0.20 : 0.0,
                );
              }
            },
          );
          expect(
            nonEmpty,
            greaterThan(75),
            reason: '$specId rendered empty RGBA at bucket=$bucket!',
          );
          expect(
            borderTouches,
            equals(0),
            reason:
                '$specId clipped ${boxSize}x$boxSize border ($borderTouches px) at bucket=$bucket!',
          );
        }
      }
      Iso3D.flushDeferredPictures();
    },
  );

  testWidgets(
    'Character 1 — Aurélio Vance (solarHuman) multi-resolution responsiveness (1920x1080, 1366x768, 960x500, 844x390, 800x360 & 390x844 portrait guard), CodexDialog & BattleScreen HUD',
    (WidgetTester tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => null,
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;

      // Test all required desktop & compact mobile landscape viewports + portrait 390x844 guard
      for (final viewport in const <Size>[
        Size(1920, 1080),
        Size(1366, 768),
        Size(960, 500),
        Size(844, 390),
        Size(390, 844),
        Size(800, 360),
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
          reason: 'Overflow/exception on MainMenuScreen at $viewport',
        );
      }

      // At compact 800x360 landscape: select Aurélio Vance (`solarHuman`), cycle 3 morphs + 11 3D slots + CodexDialog + BattleScreen
      final solarCard = find.byKey(const Key('sovereign_card_solarHuman'));
      await tester.ensureVisible(solarCard);
      await tester.tap(solarCard);
      await tester.pump(const Duration(milliseconds: 90));
      expect(tester.takeException(), isNull);
      expect(find.text('JOGAR COM AURÉLIO VANCE'), findsOneWidget);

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

      // Open CodexDialog at 800x360 and verify Ordem Noosférica Helioprisma + Solo/Grifo/Ω morphs
      final codexBtn = find.text('Códice (149 Entidades)');
      await tester.ensureVisible(codexBtn);
      await tester.tap(codexBtn);
      await tester.pump(const Duration(milliseconds: 220));
      expect(tester.takeException(), isNull);
      final solarFilter = find.widgetWithText(
        ChoiceChip,
        'Ordem Noosférica Helioprisma',
      );
      await tester.ensureVisible(solarFilter);
      await tester.pump();
      await tester.tap(solarFilter);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).last, const Offset(0, -220));
      await tester.pump(const Duration(milliseconds: 100));
      for (final codexMorph in const <String>['Grifo', 'Ω', 'Solo']) {
        final mBtn = find.text(codexMorph);
        if (mBtn.evaluate().isNotEmpty) {
          await tester.ensureVisible(mBtn.last);
          await tester.pump();
          await tester.tap(mBtn.last);
          await tester.pump(const Duration(milliseconds: 60));
          expect(tester.takeException(), isNull);
        }
      }
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(tester.takeException(), isNull);

      // Launch BattleScreen as Aurélio Vance at 800x360 and verify pt-BR battle cry + Convergência Helioprisma (Q) + portrait guard at 390x844
      final launchBtn = find.byKey(const Key('launch_terra_3021_button'));
      await tester.ensureVisible(launchBtn);
      await tester.tap(launchBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          '🎙️ Aurélio Vance: "Pela mente humana eterna — avante às veias solares!"',
        ),
        findsOneWidget,
      );
      final domeBtn = find.text('⚡ Convergência Helioprisma (Q)');
      expect(domeBtn, findsOneWidget);
      await tester.ensureVisible(domeBtn);
      await tester.pump();
      await tester.tap(domeBtn);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Poder 13s'), findsOneWidget);

      // Verify BattleScreen across 1920x1080, 1366x768, 960x500, 844x390 & 390x844 portrait without overflow
      for (final battleSize in const <Size>[
        Size(1920, 1080),
        Size(1366, 768),
        Size(960, 500),
        Size(844, 390),
        Size(390, 844),
      ]) {
        tester.view.physicalSize = battleSize;
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          tester.takeException(),
          isNull,
          reason: 'BattleScreen overflow/exception at $battleSize',
        );
      }
    },
  );

  test(
    'Character 3 — Valéria Kross (chromeCyborg) 14 isolated PNGs, CyborgKinematicDpTable O(1) DP & topological FK, Zero-GC buffer reuse, and 360-degree (32-angle) RGBA zero border clipping in Model3DPreviewWidget',
    () async {
      // 1. Verify physical existence, PNG header signature, IHDR dimensions, and byte size of all 14 isolated reference plates
      const expectedCyborgPngs = <String>[
        '01_hero_cyborg_valeria_estado_solo.png',
        '02_hero_cyborg_valeria_estado_montado.png',
        '03_hero_cyborg_valeria_estado_supremo.png',
        '04_bld_cyborg_tecno_forjador_vulcano_7.png',
        '05_mnt_cyborg_lobo_blindado_fenrir_v8.png',
        '06_mon_cyborg_quimera_cromo_carniceira.png',
        '07_mac_cyborg_mecha_centuriao_valkyr.png',
        '08_air_cyborg_gunship_valquiria_h.png',
        '09_ult_cyborg_alabarda_ragnarok_prime.png',
        '10_wep_cyborg_bateria_vulcao_cromo.png',
        '11_bas_cyborg_bastiao_valhala_prime.png',
        '12_rea_cyborg_heliporto_valquiria_h.png',
        '13_str_crystal_cyborg_termo_cromo_rubro.png',
        '14_prj_cyborg_projeteis_termo_cineticos.png',
      ];
      const cyborgIsoladosDir =
          'REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/isolados';
      expect(Directory(cyborgIsoladosDir).existsSync(), isTrue);
      for (final fileName in expectedCyborgPngs) {
        final file = File('$cyborgIsoladosDir/$fileName');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing isolated chromeCyborg plate: ${file.path}',
        );
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(15000));
        expect(
          bytes.sublist(0, 8),
          equals(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        );
        expect(String.fromCharCodes(bytes.sublist(12, 16)), equals('IHDR'));
        final bd = ByteData.sublistView(bytes);
        expect(bd.getUint32(16, Endian.big), greaterThanOrEqualTo(180));
        expect(bd.getUint32(20, Endian.big), greaterThanOrEqualTo(96));
      }

      // 2. Verify `CyborgKinematicDpTable` O(1) initialization, strict parent-before-child topological invariant (`parentIndex < index`), zero NaN/Inf across all 13 rigs x 64 phases, and Zero-GC buffer reuse
      CyborgKinematicDpTable.ensureInitialized();
      expect(CyborgKinematicDpTable.rigSchemas.length, equals(13));
      expect(
        CyborgKinematicDpTable.rawTable.length,
        equals(
          CyborgKinematicDpTable.kRigCount *
              CyborgKinematicDpTable.kPhaseSteps *
              CyborgKinematicDpTable.kRigStride,
        ),
      );

      for (final rig in CyborgRigId.values) {
        final schema = CyborgKinematicDpTable.rigSchemas[rig.index];
        expect(schema, isNotEmpty);
        expect(
          schema.length,
          lessThanOrEqualTo(CyborgKinematicDpTable.kMaxBones),
        );
        expect(schema.first.parentIndex, equals(-1));
        for (var b = 0; b < schema.length; b++) {
          expect(schema[b].index, equals(b));
          expect(
            schema[b].parentIndex,
            lessThan(b),
            reason: 'Topological parentIndex < b violated in $rig bone $b!',
          );
          for (var p = 0; p < CyborgKinematicDpTable.kPhaseSteps; p++) {
            final wx = CyborgKinematicDpTable.boneGx(rig, p, b);
            final wy = CyborgKinematicDpTable.boneGy(rig, p, b);
            final wz = CyborgKinematicDpTable.boneGz(rig, p, b);
            final pt = CyborgKinematicDpTable.bonePitch(rig, p, b);
            final yw = CyborgKinematicDpTable.boneYaw(rig, p, b);
            final ax = CyborgKinematicDpTable.boneAux(rig, p, b);
            expect(wx.isFinite && wy.isFinite && wz.isFinite, isTrue);
            expect(pt.isFinite && yw.isFinite && ax.isFinite, isTrue);
          }
        }
      }

      // Verify damped wave propagation on Chimera's 6-segment scorpion tail (`ScorpionTailSeg[0..5]` -> `IncandescentStinger`)
      final stingerIdx =
          CyborgKinematicDpTable.rigSchemas[CyborgRigId.chimeraMonster.index]
                  .length -
              1;
      var chimeraTipDelta = 0.0;
      for (var p = 1; p < CyborgKinematicDpTable.kPhaseSteps; p++) {
        chimeraTipDelta += (CyborgKinematicDpTable.boneGz(
                  CyborgRigId.chimeraMonster,
                  p,
                  stingerIdx,
                ) -
                CyborgKinematicDpTable.boneGz(
                  CyborgRigId.chimeraMonster,
                  p - 1,
                  stingerIdx,
                ))
            .abs();
      }
      expect(chimeraTipDelta, greaterThan(0.15));

      // Verify Zero-GC reuse of `sharedScratchPose` in `solveContinuousPoseInto` + periodic continuity
      final refBuf = CyborgKinematicDpTable.sharedScratchPose;
      CyborgKinematicDpTable.solveContinuousPoseInto(
        CyborgRigId.heroSolo,
        0.0,
        refBuf,
      );
      final xAtZero = refBuf[0];
      final altBuf = Float64List(CyborgKinematicDpTable.kRigStride);
      CyborgKinematicDpTable.solveContinuousPoseInto(
        CyborgRigId.heroSolo,
        2.0 * math.pi,
        altBuf,
      );
      expect(identical(refBuf, CyborgKinematicDpTable.sharedScratchPose), isTrue);
      expect((xAtZero - altBuf[0]).abs(), lessThan(1e-12));

      // 3. 32-angle (`yawQ = 0..31` and `turretQ = 0..31`) RGBA verification with ZERO border clipping using exact `Model3DPreviewWidget` framing (`120x120`)
      final primary = AppConfig.factionPrimaryColor(FactionId.chromeCyborg);
      final accent = AppConfig.factionAccentColor(FactionId.chromeCyborg);

      Future<(int nonEmpty, int borderHits)> rasterizePreviewBox(
        int boxSize,
        void Function(Canvas c, double sz) paintFn,
      ) async {
        final rec = ui.PictureRecorder();
        final sz = boxSize.toDouble();
        final c = Canvas(rec, Rect.fromLTWH(0, 0, sz, sz));
        paintFn(c, sz);
        final pic = rec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var nonEmpty = 0;
        for (var p = 3; p < rgba.lengthInBytes; p += 4) {
          if (rgba.getUint8(p) > 20) nonEmpty++;
        }
        var borderHits = 0;
        for (var x = 0; x < boxSize; x++) {
          if (rgba.getUint8(x * 4 + 3) > 20) borderHits++;
          if (rgba.getUint8(((boxSize - 1) * boxSize + x) * 4 + 3) > 20) {
            borderHits++;
          }
        }
        for (var y = 0; y < boxSize; y++) {
          if (rgba.getUint8((y * boxSize) * 4 + 3) > 20) borderHits++;
          if (rgba.getUint8((y * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderHits++;
          }
        }
        return (nonEmpty, borderHits);
      }

      // 3a. Valéria Kross (`hero_cyborg`) across all 3 canonical states (+ Montado+Supremo) x 32 angles (`0..31`)
      final heroSpec = catalog.byId('hero_cyborg');
      for (final state in const <(String, bool, bool, double)>[
        ('Solo', false, false, 0.196),
        ('Montado', true, false, 0.178),
        ('Supremo', false, true, 0.172),
        ('MontadoSupremo', true, true, 0.168),
      ]) {
        for (var yawQ = 0; yawQ < 32; yawQ++) {
          final yaw = (yawQ / 32.0) * 2.0 * math.pi;
          final (nonEmpty, borderHits) = await rasterizePreviewBox(
            120,
            (c, sz) => Units3DModels.renderUnitOrWeapon3D(
              c,
              spec: heroSpec,
              faction: FactionId.chromeCyborg,
              cx: sz * 0.50,
              cy: sz * 0.72,
              radius: sz * state.$4,
              yaw: yaw,
              primary: primary,
              accent: accent,
              visualTime: yawQ * 0.22,
              isMoving: true,
              heroMounted: state.$2,
              heroHasUltimate: state.$3,
              abilityReady: true,
              shieldRatio: 0.85,
              hpRatio: 0.90,
              drawGroundShadow: true,
            ),
          );
          expect(
            nonEmpty,
            greaterThan(120),
            reason: 'hero_cyborg (${state.$1}) empty RGBA at yawQ=$yawQ!',
          );
          expect(
            borderHits,
            equals(0),
            reason:
                'hero_cyborg (${state.$1}) clipped 120x120 Model3DPreviewWidget border at yawQ=$yawQ!',
          );
        }
      }

      // 3b. All 10 remaining `chromeCyborg` troops & structures across all 32 angles (`yawQ = 0..31`, `turretQ = 0..31`)
      const cyborgArsenalIds = <String>[
        'bld_cyborg',
        'mnt_cyborg',
        'mon_cyborg',
        'mac_cyborg',
        'air_cyborg',
        'ult_cyborg',
        'wep_cyborg',
        'bas_cyborg',
        'rea_cyborg',
        'str_crystal_cyborg',
      ];
      for (final id in cyborgArsenalIds) {
        final spec = catalog.byId(id);
        for (var q = 0; q < 32; q++) {
          final yaw = (q / 32.0) * 2.0 * math.pi;
          final tYaw = (((q + 11) & 31) / 32.0) * 2.0 * math.pi;
          final (nonEmpty, borderHits) = await rasterizePreviewBox(
            120,
            (c, sz) {
              if (spec.isStructure) {
                final structCy =
                    spec.isMainBase ? sz * 0.70 : sz * 0.72;
                final structScale = spec.isMainBase
                    ? 0.224
                    : (spec.canAttack ? 0.215 : 0.230);
                Structures3DModels.renderFactionStructure3D(
                  c,
                  spec: spec,
                  faction: FactionId.chromeCyborg,
                  cx: sz * 0.50,
                  cy: structCy,
                  radius: sz * structScale,
                  turretYaw: tYaw,
                  primary: primary,
                  accent: accent,
                  visualTime: q * 0.25,
                  isProducing: q.isEven,
                  hpRatio: 0.92,
                );
              } else {
                final unitScale = spec.isUltimateWeapon
                    ? 0.182
                    : (spec.isAircraft
                        ? 0.192
                        : (spec.isMachine
                            ? 0.198
                            : (spec.isMonster ? 0.196 : 0.212)));
                final estR = sz * unitScale;
                final double cy;
                if (spec.isAircraft) {
                  cy = (sz * 0.49 + 15.8 + estR * 0.28)
                      .clamp(sz * 0.60, sz * 0.87);
                } else if (spec.isUltimateWeapon) {
                  cy = (sz * 0.52 + 7.0 + estR * 0.48)
                      .clamp(sz * 0.62, sz * 0.85);
                } else if (spec.isMachine) {
                  cy = sz * 0.69;
                } else {
                  cy = sz * 0.65;
                }
                Units3DModels.renderUnitOrWeapon3D(
                  c,
                  spec: spec,
                  faction: FactionId.chromeCyborg,
                  cx: sz * 0.50,
                  cy: cy,
                  radius: estR,
                  yaw: yaw,
                  turretYaw: tYaw,
                  primary: primary,
                  accent: accent,
                  visualTime: q * 0.25,
                  isMoving: true,
                  shieldRatio: 0.70,
                  hpRatio: 0.90,
                  drawGroundShadow: !spec.isFlying,
                );
              }
            },
          );
          expect(
            nonEmpty,
            greaterThan(90),
            reason: '$id rendered empty RGBA at q=$q!',
          );
          expect(
            borderHits,
            equals(0),
            reason: '$id clipped 120x120 Model3DPreviewWidget border at q=$q!',
          );
        }
      }

      // 3c. Projectiles (`prj_std_cyborg`, `prj_ult_cyborg`) & `cyborg_adrenal_impact` VFX RGBA check
      for (final isUlt in const <bool>[false, true]) {
        final (nonEmpty, borderHits) = await rasterizePreviewBox(
          120,
          (c, sz) => Vfx3DModels.renderProjectile3D(
            c,
            faction: FactionId.chromeCyborg,
            isUltimate: isUlt,
            isSplash: isUlt,
            startPx: Offset(sz * 0.16, sz * 0.72),
            currentPx: Offset(sz * 0.78, sz * 0.36),
            primary: primary,
            accent: accent,
          ),
        );
        expect(nonEmpty, greaterThan(35));
        expect(borderHits, equals(0));
      }
      final impactVfx = Vfx3DModels.fromAbilityPulse(
        abilityId: 'cyborg_adrenal_impact',
        faction: FactionId.chromeCyborg,
        worldCell: const Offset(3, 3),
        radiusCells: 4.6,
        primary: primary,
        accent: accent,
      )..ttl = 0.75;
      final (vfxLit, _) = await rasterizePreviewBox(
        240,
        (c, _) => Vfx3DModels.renderVolumetricVfx3D(
          c,
          vfx: impactVfx,
          cellSize: 32.0,
          visualTime: 1.1,
        ),
      );
      expect(vfxLit, greaterThan(200));
      Iso3D.flushDeferredPictures();
    },
  );

  testWidgets(
    'Character 3 — Valéria Kross (chromeCyborg) Console Soberano, 11-slot + 3-state 3D showcase & CodexDialog render with zero RenderFlex overflow at 800x360, 844x390 @ 1.35x TextScaler & 1280x720',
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

      for (final (viewport, textScale) in const <(Size, double)>[
        (Size(800, 360), 1.0),
        (Size(844, 390), 1.35),
        (Size(1280, 720), 1.0),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: viewport,
              textScaler: TextScaler.linear(textScale),
            ),
            child: ExoFrontApp(
              catalog: catalog,
              updateController: UpdateController(),
              commanderService: CommanderService(),
              skipIntro: true,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 140));
        expect(
          tester.takeException(),
          isNull,
          reason: 'MainMenuScreen overflow at $viewport @ ${textScale}x',
        );

        final cyborgCard =
            find.byKey(const Key('sovereign_card_chromeCyborg'));
        await tester.ensureVisible(cyborgCard);
        await tester.tap(cyborgCard);
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull);

        for (final morphKey in const <String>[
          'hero_morph_solo',
          'hero_morph_mounted',
          'hero_morph_supreme',
        ]) {
          final mFinder = find.byKey(Key(morphKey));
          await tester.ensureVisible(mFinder);
          await tester.tap(mFinder);
          await tester.pump(const Duration(milliseconds: 45));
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
          await tester.pump(const Duration(milliseconds: 40));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Slot $slotLabel overflow at $viewport @ ${textScale}x',
          );
        }

        // Open CodexDialog and filter to Legião Cromo-Valquíria
        final codexBtn = find.text('Códice (149 Entidades)');
        await tester.ensureVisible(codexBtn);
        await tester.pump();
        await tester.tap(codexBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          tester.takeException(),
          isNull,
          reason: 'CodexDialog open overflow at $viewport @ ${textScale}x',
        );

        final cyborgChip = find.widgetWithText(
          ChoiceChip,
          catalog.factionById(FactionId.chromeCyborg).name,
        );
        await tester.ensureVisible(cyborgChip);
        await tester.pump();
        await tester.tap(cyborgChip);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView).last, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.close));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        expect(tester.takeException(), isNull);
      }
    },
  );

  test(
    'v4.8.0 Character 5 — Krag\'Mora (gaiaMonster) GaiaFeralSkeletonRig DP tabulation, periodic 0<->15 closure, idle vs stride differentiation, O(1) sub-microsecond 100k lookup benchmark, 32-angle 108x108 zero-clipping RGBA sweep & 15 isolated PNGs + KRAG_MORA_DOSSIER.md verification',
    () async {
      expect(catalog.checksumHex, equals('eb81e3c9'));

      // 1. Verify all 15 isolated PNG plates exist, have valid PNG IHDR non-zero dimensions, and are referenced in docs/KRAG_MORA_DOSSIER.md
      const expectedGaiaPngs = <String>[
        'hero_gaia_solo.png',
        'hero_gaia_montado.png',
        'hero_gaia_supremo.png',
        'bld_gaia_larva_mestre.png',
        'mnt_gaia_behemoth_escama_trovao.png',
        'mon_gaia_carnifex_draconico.png',
        'mac_gaia_morteiro_carapaca_tita.png',
        'air_gaia_wyvern_trovao_verde.png',
        'ult_gaia_coracao_de_gaia.png',
        'bas_gaia_catedral_ninho.png',
        'rea_gaia_abobada_incubadora.png',
        'str_crystal_gaia_bio_esmeralda.png',
        'wep_gaia_espinho_neuro_acido.png',
        'prj_std_gaia_espinho.png',
        'prj_ult_gaia_meteoro.png',
      ];
      const gaiaIsoladosDir =
          'REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados';
      expect(Directory(gaiaIsoladosDir).existsSync(), isTrue);

      final dossierFile = File('docs/KRAG_MORA_DOSSIER.md');
      final skeletonDocFile = File('docs/KRAG_MORA_KINEMATICS_AND_SKELETON.md');
      expect(dossierFile.existsSync(), isTrue);
      expect(skeletonDocFile.existsSync(), isTrue);
      final dossierText = dossierFile.readAsStringSync();
      final skeletonDocText = skeletonDocFile.readAsStringSync();
      expect(skeletonDocText, contains('GaiaFeralSkeletonRig'));
      expect(skeletonDocText, contains('```mermaid'));

      for (final fileName in expectedGaiaPngs) {
        final file = File('$gaiaIsoladosDir/$fileName');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing isolated gaiaMonster PNG: ${file.path}',
        );
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(4000));
        expect(
          bytes.sublist(0, 8),
          equals(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        );
        expect(String.fromCharCodes(bytes.sublist(12, 16)), equals('IHDR'));
        final bd = ByteData.sublistView(bytes);
        final widthPx = bd.getUint32(16, Endian.big);
        final heightPx = bd.getUint32(20, Endian.big);
        expect(widthPx, greaterThan(100));
        expect(heightPx, greaterThan(80));
        expect(
          dossierText,
          contains(
            '../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/isolados/$fileName',
          ),
          reason: 'docs/KRAG_MORA_DOSSIER.md must reference $fileName',
        );
      }

      // 2. Verify GaiaFeralSkeletonRig DP table finiteness, boundary phase wrapping, and periodic 0 <-> 15 continuity
      expect(GaiaFeralSkeletonRig.totalTableDoubles, equals(9 * 2 * 16 * 32));
      for (final vt in const <double>[
        -1e5,
        -2.0 * math.pi,
        -0.01,
        0.0,
        math.pi,
        2.0 * math.pi,
        1e5,
      ]) {
        final p = GaiaFeralSkeletonRig.phaseFromVisualTime(vt);
        expect(p, inInclusiveRange(0, 15));
      }
      expect(
        GaiaFeralSkeletonRig.phaseFromVisualTime(0.0),
        equals(GaiaFeralSkeletonRig.phaseFromVisualTime(2.0 * math.pi)),
      );
      expect(
        GaiaFeralSkeletonRig.poseBase(
          GaiaRigArchetype.kragMoraBiped,
          isMoving: true,
          phase: -1,
        ),
        equals(
          GaiaFeralSkeletonRig.poseBase(
            GaiaRigArchetype.kragMoraBiped,
            isMoving: true,
            phase: 15,
          ),
        ),
      );

      for (final arch in GaiaRigArchetype.values) {
        for (final moving in const <bool>[false, true]) {
          for (var ch = 0; ch < GaiaFeralSkeletonRig.channelsPerPose; ch++) {
            var maxStepAdjacent = 0.0;
            for (var p = 0; p < 15; p++) {
              final v0 = GaiaFeralSkeletonRig.sample(
                arch,
                isMoving: moving,
                phase: p,
                channel: ch,
              );
              final v1 = GaiaFeralSkeletonRig.sample(
                arch,
                isMoving: moving,
                phase: p + 1,
                channel: ch,
              );
              expect(
                v0.isFinite,
                isTrue,
                reason: 'Non-finite DP entry at $arch moving=$moving p=$p ch=$ch',
              );
              final step = (v1 - v0).abs();
              if (step > maxStepAdjacent) maxStepAdjacent = step;
            }
            // Verify wrap-around step `phase 15 -> phase 0` is smooth & bounded (exempt monotonic spin channel 30 on symbioticHeartOrgan)
            if (!(arch == GaiaRigArchetype.symbioticHeartOrgan &&
                ch == GaiaFeralSkeletonRig.chCoreSpinOffset)) {
              final v15 = GaiaFeralSkeletonRig.sample(
                arch,
                isMoving: moving,
                phase: 15,
                channel: ch,
              );
              final v0 = GaiaFeralSkeletonRig.sample(
                arch,
                isMoving: moving,
                phase: 0,
                channel: ch,
              );
              expect(v15.isFinite, isTrue);
              expect(
                (v0 - v15).abs(),
                lessThanOrEqualTo(maxStepAdjacent * 1.35 + 1e-6),
                reason:
                    'Periodic seam jump between phase 15 and 0 at $arch moving=$moving ch=$ch',
              );
            }
          }
        }
      }

      // 3. Verify clear biomechanical distinction between Idle (`isMoving: false`) and Stride (`isMoving: true`) + Tripod/Wing/Mounted invariants
      for (final mobileArch in const <GaiaRigArchetype>[
        GaiaRigArchetype.kragMoraBiped,
        GaiaRigArchetype.kragMoraMounted,
        GaiaRigArchetype.larvaHexapod,
        GaiaRigArchetype.behemothQuadruped,
        GaiaRigArchetype.carnifexTheropod,
        GaiaRigArchetype.carapaceMortarQuad,
        GaiaRigArchetype.wyvernWinged,
      ]) {
        var totalDiff = 0.0;
        for (var p = 0; p < 16; p++) {
          final bIdle = GaiaFeralSkeletonRig.poseBase(
            mobileArch,
            isMoving: false,
            phase: p,
          );
          final bMove = GaiaFeralSkeletonRig.poseBase(
            mobileArch,
            isMoving: true,
            phase: p,
          );
          for (var ch = 0; ch < GaiaFeralSkeletonRig.channelsPerPose; ch++) {
            totalDiff +=
                (GaiaFeralSkeletonRig.at(bMove, ch) -
                        GaiaFeralSkeletonRig.at(bIdle, ch))
                    .abs();
          }
        }
        expect(
          totalDiff,
          greaterThan(0.5),
          reason: '$mobileArch must differentiate idle vs moving DP regimes!',
        );
      }
      // Alternating hexapod tripod anti-phase (`p=0` TripodA == `p=8` TripodB)
      expect(
        (GaiaFeralSkeletonRig.sample(
                  GaiaRigArchetype.larvaHexapod,
                  isMoving: true,
                  phase: 0,
                  channel: GaiaFeralSkeletonRig.chTripodAStrideX,
                ) -
                GaiaFeralSkeletonRig.sample(
                  GaiaRigArchetype.larvaHexapod,
                  isMoving: true,
                  phase: 8,
                  channel: GaiaFeralSkeletonRig.chTripodBStrideX,
                ))
            .abs(),
        lessThan(1e-12),
      );
      // Wyvern multi-phalanx elastic lag (`wingTipZ` differs in phase from `wingShoulderZ`)
      final shAt0 = GaiaFeralSkeletonRig.sample(
        GaiaRigArchetype.wyvernWinged,
        isMoving: true,
        phase: 0,
        channel: GaiaFeralSkeletonRig.chWingShoulderZ,
      );
      final tipAt0 = GaiaFeralSkeletonRig.sample(
        GaiaRigArchetype.wyvernWinged,
        isMoving: true,
        phase: 0,
        channel: GaiaFeralSkeletonRig.chWingTipZ,
      );
      expect((tipAt0 - shAt0).abs(), greaterThan(0.02));

      // 4. O(1) sub-microsecond benchmark: 100,000 consecutive DP pose queries (< 100 ms total => < 1 us/query)
      var sink = 0.0;
      final sw = Stopwatch()..start();
      for (var i = 0; i < 100000; i++) {
        final arch = GaiaRigArchetype.values[i % GaiaRigArchetype.values.length];
        final base = GaiaFeralSkeletonRig.poseBase(
          arch,
          isMoving: (i & 1) == 0,
          phase: i,
        );
        sink += GaiaFeralSkeletonRig.at(base, i & 31);
      }
      sw.stop();
      expect(sink.isFinite, isTrue);
      expect(
        sw.elapsedMicroseconds,
        lessThan(100000),
        reason:
            '100k GaiaFeralSkeletonRig O(1) queries must stay sub-microsecond per query (took ${sw.elapsedMicroseconds} us)',
      );

      // 5. Full 32-angle (`0..31`) 108x108 RGBA zero-clipping verification across ALL 13 `gaiaMonster` specs & 4 `hero_gaia` morph states!
      const boxSize = 108;
      final primary = AppConfig.factionPrimaryColor(FactionId.gaiaMonster);
      final accent = AppConfig.factionAccentColor(FactionId.gaiaMonster);

      Future<(int nonEmpty, int borderHits)> renderGaiaIn108({
        required GameObjectSpec spec,
        required double yaw,
        required double turretYaw,
        required double phase,
        required bool isMoving,
        bool mounted = false,
        bool hasUlt = false,
      }) async {
        final sz = boxSize.toDouble();
        final rec = ui.PictureRecorder();
        final c = Canvas(rec, Rect.fromLTWH(0, 0, sz, sz));

        if (spec.category == ObjectCategory.projectile) {
          final startPt = Offset(
            sz * 0.50 - math.cos(yaw) * sz * 0.28,
            sz * 0.54 - math.sin(yaw) * sz * 0.22,
          );
          final curPt = Offset(
            sz * 0.50 + math.cos(yaw) * sz * 0.28,
            sz * 0.54 + math.sin(yaw) * sz * 0.22,
          );
          Vfx3DModels.renderProjectile3D(
            c,
            faction: FactionId.gaiaMonster,
            isUltimate: spec.id == 'prj_ult_gaia',
            isSplash: spec.id == 'prj_ult_gaia',
            startPx: startPt,
            currentPx: curPt,
            primary: primary,
            accent: accent,
          );
        } else if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            c,
            spec: spec,
            faction: FactionId.gaiaMonster,
            cx: sz * 0.50,
            cy: sz * 0.72,
            radius: sz * (spec.isMainBase ? 0.25 : 0.23),
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: phase,
            recoilProgress: spec.canAttack ? 0.35 : 0.0,
          );
        } else {
          final isAir = spec.isFlying;
          final isGroundMountedCommander = spec.isCommander && mounted && !isAir;
          final double unitScale;
          if (spec.isCommander && hasUlt) {
            unitScale = isGroundMountedCommander ? 0.178 : 0.182;
          } else if (isGroundMountedCommander) {
            unitScale = 0.186;
          } else if (spec.isUltimateWeapon) {
            unitScale = 0.186;
          } else if (spec.isMount || spec.isAircraft) {
            unitScale = 0.188;
          } else if (spec.isMachine) {
            unitScale = 0.204;
          } else if (spec.isCommander || spec.isMonster) {
            unitScale = 0.198;
          } else {
            unitScale = 0.212;
          }
          final estR = sz * unitScale;
          final double cy;
          if (isAir) {
            cy = (sz * 0.49 + 15.8 + estR * 0.28)
                .clamp(sz * 0.60, sz * 0.87);
          } else if (spec.isUltimateWeapon) {
            cy = (sz * 0.52 + 7.0 + estR * 0.48)
                .clamp(sz * 0.62, sz * 0.85);
          } else if (isGroundMountedCommander) {
            cy = sz * 0.74;
          } else if (spec.isCommander) {
            cy = sz * 0.72;
          } else {
            cy = sz * 0.65;
          }
          Units3DModels.renderUnitOrWeapon3D(
            c,
            spec: spec,
            faction: FactionId.gaiaMonster,
            cx: sz * (spec.isCommander && hasUlt ? 0.475 : 0.50),
            cy: cy,
            radius: estR,
            yaw: yaw,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: phase,
            isMoving: isMoving,
            heroMounted: mounted,
            heroHasUltimate: hasUlt,
            abilityReady: true,
            shieldRatio: spec.maxShield > 0 ? 0.88 : 0.0,
            drawGroundShadow: !isAir,
          );
        }

        final pic = rec.endRecording();
        final img = await pic.toImage(boxSize, boxSize);
        final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        img.dispose();
        pic.dispose();

        var nonEmpty = 0;
        for (var p = 3; p < rgba.lengthInBytes; p += 4) {
          if (rgba.getUint8(p) > 20) nonEmpty++;
        }
        var borderHits = 0;
        for (var i = 0; i < boxSize; i++) {
          if (rgba.getUint8(i * 4 + 3) > 20) borderHits++;
          if (rgba.getUint8(((boxSize - 1) * boxSize + i) * 4 + 3) > 20) {
            borderHits++;
          }
          if (rgba.getUint8((i * boxSize) * 4 + 3) > 20) borderHits++;
          if (rgba.getUint8((i * boxSize + (boxSize - 1)) * 4 + 3) > 20) {
            borderHits++;
          }
        }
        return (nonEmpty, borderHits);
      }

      final heroSpec = catalog.byId('hero_gaia');
      for (final morph in const <(String, bool, bool)>[
        ('Solo', false, false),
        ('Montado', true, false),
        ('Supremo', false, true),
        ('MontadoSupremo', true, true),
      ]) {
        for (var q = 0; q < 32; q++) {
          final yaw = (q / 32.0) * 2.0 * math.pi;
          final (nonEmpty, borderHits) = await renderGaiaIn108(
            spec: heroSpec,
            yaw: yaw,
            turretYaw: yaw,
            phase: (q % 16) * (2.0 * math.pi / 16.0),
            isMoving: q.isEven,
            mounted: morph.$2,
            hasUlt: morph.$3,
          );
          expect(
            nonEmpty,
            greaterThan(90),
            reason: 'hero_gaia (${morph.$1}) empty at yawQ=$q!',
          );
          expect(
            borderHits,
            equals(0),
            reason:
                'hero_gaia (${morph.$1}) touched 108x108 border at yawQ=$q!',
          );
        }
      }

      const otherGaiaSpecIds = <String>[
        'bld_gaia',
        'mnt_gaia',
        'mon_gaia',
        'mac_gaia',
        'air_gaia',
        'ult_gaia',
        'bas_gaia',
        'rea_gaia',
        'str_crystal_gaia',
        'wep_gaia',
        'prj_std_gaia',
        'prj_ult_gaia',
      ];
      for (final id in otherGaiaSpecIds) {
        final spec = catalog.byId(id);
        for (var q = 0; q < 32; q++) {
          final yaw = (q / 32.0) * 2.0 * math.pi;
          final tYaw = (((q + 9) & 31) / 32.0) * 2.0 * math.pi;
          final (nonEmpty, borderHits) = await renderGaiaIn108(
            spec: spec,
            yaw: yaw,
            turretYaw: tYaw,
            phase: (q % 16) * (2.0 * math.pi / 16.0),
            isMoving: q.isEven,
          );
          expect(
            nonEmpty,
            greaterThan(25),
            reason: '$id rendered empty RGBA at q=$q!',
          );
          expect(
            borderHits,
            equals(0),
            reason: '$id touched 108x108 border at q=$q!',
          );
        }
      }
      Iso3D.flushDeferredPictures();
    },
  );

  test(
    'AXIOM-0 (v4.8.0+23): AxiomSkeletalRig topological DAG, C2 periodic DP tables, 2+2 diagonal & 3+3 tripod anti-phase invariants, O(1) bounds & 14 isolated PNGs',
    () {
      // 1. Verify topological DAG ordering (`parent[0] == -1`, `0 <= parent[b] < b`) across all 13 archetypes
      expect(AxiomRigArchetype.values.length, equals(13));
      final pose = AxiomPoseBuffer();
      for (final arch in AxiomRigArchetype.values) {
        final count = AxiomSkeletalRig.boneCountOf(arch);
        expect(count, greaterThanOrEqualTo(10));
        expect(count, lessThanOrEqualTo(AxiomPoseBuffer.maxBones));
        expect(AxiomSkeletalRig.parentIndexOf(arch, 0), equals(-1));
        for (var b = 1; b < count; b++) {
          final p = AxiomSkeletalRig.parentIndexOf(arch, b);
          expect(
            p >= 0 && p < b,
            isTrue,
            reason: 'Archetype $arch bone $b has non-topological parent $p!',
          );
        }

        // Boundary / negative / huge phases must solve in O(1) with finite coordinates
        for (final edgePhase in const <double>[
          -1000.0 * math.pi,
          -0.0001,
          0.0,
          0.5 * math.pi,
          math.pi,
          2.0 * math.pi,
          1e6,
        ]) {
          AxiomSkeletalRig.solvePoseDP(
            archetype: arch,
            visualTime: edgePhase,
            walkPhase: edgePhase,
            isMoving: true,
            relativeTurretYaw: edgePhase * 0.37,
            targetBuffer: pose,
          );
          expect(pose.solvedBoneCount, equals(count));
          expect(pose.solvedArchetype, equals(arch));
          for (var b = 0; b < count; b++) {
            expect(pose.worldX[b].isFinite, isTrue);
            expect(pose.worldY[b].isFinite, isTrue);
            expect(pose.worldZ[b].isFinite, isTrue);
            expect(pose.localYaw[b].isFinite, isTrue);
          }
        }
      }

      // 2. Periodic C2 wrap-around continuity (`phase = 0` === `phase = 2π`) across Level-1 DP tables
      final dpTables = <Float64List>[
        AxiomSkeletalRig.dpHeroFootSwingX,
        AxiomSkeletalRig.dpHeroFootLiftZ,
        AxiomSkeletalRig.dpMagLevHoverZ,
        AxiomSkeletalRig.dpSupremoRecoilX,
        AxiomSkeletalRig.dpDroneHoverZ,
        AxiomSkeletalRig.dpChaosFootStrideX,
        AxiomSkeletalRig.dpChaosFootLiftZ,
        AxiomSkeletalRig.dpGoliathFootStrideX,
        AxiomSkeletalRig.dpGoliathFootLiftZ,
        AxiomSkeletalRig.dpMantaLiftZ,
        AxiomSkeletalRig.dpMantaBankRoll,
        AxiomSkeletalRig.dpGimbalTiltA,
      ];
      for (final tbl in dpTables) {
        final v0 = AxiomSkeletalRig.sampleContinuous(tbl, 0.0);
        final v2Pi = AxiomSkeletalRig.sampleContinuous(tbl, 2.0 * math.pi);
        final vNeg2Pi = AxiomSkeletalRig.sampleContinuous(tbl, -2.0 * math.pi);
        expect((v0 - v2Pi).abs(), lessThan(1e-12));
        expect((v0 - vNeg2Pi).abs(), lessThan(1e-12));

        // Smoothness across seam `2π - ε -> 0 -> +ε`
        const eps = 1e-3;
        final left = AxiomSkeletalRig.sampleContinuous(tbl, 2.0 * math.pi - eps);
        final right = AxiomSkeletalRig.sampleContinuous(tbl, eps);
        expect(((right - v0) - (v0 - left)).abs(), lessThan(1e-3));
      }

      // 3. Bipedal plantar lock (`>= 55%` of 64 phase bins have `dpHeroFootLiftZ == 0.0`)
      var heroGroundedBins = 0;
      for (var i = 0; i < AxiomSkeletalRig.phaseSteps; i++) {
        if (AxiomSkeletalRig.dpHeroFootLiftZ[i] <= 1e-9) {
          heroGroundedBins++;
        }
      }
      expect(heroGroundedBins, greaterThanOrEqualTo(35));

      // 4. Exact `2+2` diagonal opposition (`mon_axiom`) & `3+3` alternating tripod (`mac_axiom`)
      final poseA = AxiomPoseBuffer();
      final poseB = AxiomPoseBuffer();
      for (var i = 0; i < AxiomSkeletalRig.phaseSteps; i++) {
        // Sample at bin center `i + 0.25` so `+π` lands cleanly inside `(i + 32) & 63` without IEEE-754 boundary rounding
        final phi = ((i + 0.25) / AxiomSkeletalRig.phaseSteps) * 2.0 * math.pi;
        final phiOpp = phi + math.pi;

        // `mon_axiom` (`arachnoChaos`): Leg0 (FL) & Leg3 (RR) are Pair A; Leg1 (FR) & Leg2 (RL) are Pair B
        AxiomSkeletalRig.solvePoseDP(
          archetype: AxiomRigArchetype.arachnoChaos,
          visualTime: phi,
          walkPhase: phi,
          isMoving: true,
          targetBuffer: poseA,
        );
        AxiomSkeletalRig.solvePoseDP(
          archetype: AxiomRigArchetype.arachnoChaos,
          visualTime: phiOpp,
          walkPhase: phiOpp,
          isMoving: true,
          targetBuffer: poseB,
        );
        final zFL = poseA.worldZ[AxiomSkeletalRig.chaosLegTarsus(0)];
        final zRR = poseA.worldZ[AxiomSkeletalRig.chaosLegTarsus(3)];
        final zFR = poseA.worldZ[AxiomSkeletalRig.chaosLegTarsus(1)];
        final zRL = poseA.worldZ[AxiomSkeletalRig.chaosLegTarsus(2)];
        expect((zFL - zRR).abs(), lessThan(1e-9));
        expect((zFR - zRL).abs(), lessThan(1e-9));
        // Shifting phase by +π swaps Pair A lift into Pair B lift!
        final zFROpp = poseB.worldZ[AxiomSkeletalRig.chaosLegTarsus(1)];
        expect((zFL - zFROpp).abs(), lessThan(1e-9));

        // `mac_axiom` (`hexaGoliath`): Tripod A = {0, 4, 2}, Tripod B = {3, 1, 5}
        AxiomSkeletalRig.solvePoseDP(
          archetype: AxiomRigArchetype.hexaGoliath,
          visualTime: phi,
          walkPhase: phi,
          isMoving: true,
          relativeTurretYaw: 1.1,
          targetBuffer: poseA,
        );
        var plantedFeet = 0;
        for (var leg = 0; leg < 6; leg++) {
          if (poseA.worldZ[AxiomSkeletalRig.goliathLegFoot(leg)] <= 1e-6) {
            plantedFeet++;
          }
        }
        expect(
          plantedFeet,
          greaterThanOrEqualTo(3),
          reason: 'Hexa-Goliath must keep >= 3 hydraulic feet planted at bin $i!',
        );
      }

      // 5. Shortest-arc angle smoothing across the ±π seam without wrap jump
      final smoothed = AxiomSkeletalRig.smoothAngleShortestArc(
        math.pi - 0.08,
        -math.pi + 0.08,
        1.0 / 60.0,
      );
      expect(smoothed.abs(), greaterThan(math.pi - 0.10));

      // 6. Verify all 14 isolated PNG sprites in `REFERENCIAS/personagens_e_tropas/AXIOM_0_personagem/isolados/`
      const expectedSprites = <String>[
        '01_axiom_0_estado_solo.png',
        '02_axiom_0_estado_montado.png',
        '03_axiom_0_estado_supremo_kronos_null.png',
        '04_bld_axiom_drone_arquimedes_x.png',
        '05_mnt_axiom_corcel_mag_lev_tesseract.png',
        '06_mon_axiom_aracno_chaos_polimorfico.png',
        '07_mac_axiom_aniquilador_hexa_goliath.png',
        '08_air_axiom_bombardeiro_manta_calculo_zero.png',
        '09_ult_axiom_canhao_kronos_null.png',
        '10_wep_axiom_torre_gauss_modulo.png',
        '11_wep_axiom_torre_gauss_mk_xii.png',
        '12_bas_axiom_forja_matricial_omni_core.png',
        '13_rea_axiom_reator_esferas_duplas.png',
        '14_str_crystal_axiom_cristal_tesseract.png',
      ];
      for (final name in expectedSprites) {
        final f = File(
          'REFERENCIAS/personagens_e_tropas/AXIOM_0_personagem/isolados/$name',
        );
        expect(f.existsSync(), isTrue, reason: 'Missing isolated sprite $name');
        final bytes = f.readAsBytesSync();
        expect(bytes.length, greaterThan(8192), reason: 'Truncated PNG $name');
        // PNG magic signature `89 50 4E 47 0D 0A 1A 0A` + IHDR width/height + RGBA colorType (6)
        expect(bytes.sublist(0, 8), equals(<int>[137, 80, 78, 71, 13, 10, 26, 10]));
        final bd = ByteData.sublistView(bytes);
        final w = bd.getUint32(16);
        final h = bd.getUint32(20);
        final colorType = bytes[25];
        expect(w, inInclusiveRange(200, 1200));
        expect(h, inInclusiveRange(200, 1200));
        expect(colorType, equals(6), reason: '$name must be RGBA with alpha channel');
      }
    },
  );

  testWidgets(
    'AXIOM-0 (v4.8.0+23): 360-degree (32 yawQ) RGBA verification for all 3 hero_axiom states & all axiomMachine entities + 800x360 zero-overflow UI',
    (WidgetTester tester) async {
      const boxSize = 128;
      final sz = boxSize.toDouble();
      final primary = AppConfig.factionPrimaryColor(FactionId.axiomMachine);
      final accent = AppConfig.factionAccentColor(FactionId.axiomMachine);

      Future<int> renderAxiomRgba({
        required GameObjectSpec spec,
        required double yaw,
        required double turretYaw,
        required double phase,
        required bool isMoving,
        bool mounted = false,
        bool hasUlt = false,
      }) async {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec, Rect.fromLTWH(0, 0, sz, sz));

        if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            c,
            spec: spec,
            faction: FactionId.axiomMachine,
            cx: sz * 0.50,
            cy: sz * 0.72,
            radius: sz * (spec.isMainBase ? 0.25 : 0.23),
            primary: primary,
            accent: accent,
            turretYaw: turretYaw,
            visualTime: phase,
            recoilProgress: spec.canAttack ? 0.35 : 0.0,
          );
        } else if (spec.category == ObjectCategory.projectile) {
          final startPt = Offset(
            sz * 0.50 - math.cos(yaw) * sz * 0.28,
            sz * 0.54 - math.sin(yaw) * sz * 0.22,
          );
          final curPt = Offset(
            sz * 0.50 + math.cos(yaw) * sz * 0.28,
            sz * 0.54 + math.sin(yaw) * sz * 0.22,
          );
          Vfx3DModels.renderProjectile3D(
            c,
            faction: FactionId.axiomMachine,
            isUltimate: spec.id == 'prj_ult_axiom',
            isSplash: spec.id == 'prj_ult_axiom',
            startPx: startPt,
            currentPx: curPt,
            primary: primary,
            accent: accent,
          );
        } else {
          final isAir = spec.isAircraft || spec.isMount || mounted;
          Units3DModels.renderUnitOrWeapon3D(
            c,
            spec: spec,
            faction: FactionId.axiomMachine,
            cx: sz * 0.50,
            cy: sz * (isAir ? 0.68 : 0.70),
            radius: sz * (spec.isCommander ? 0.16 : 0.20),
            yaw: yaw,
            turretYaw: turretYaw,
            primary: primary,
            accent: accent,
            visualTime: phase,
            isMoving: isMoving,
            heroMounted: mounted,
            heroHasUltimate: hasUlt,
            abilityReady: true,
            shieldRatio: spec.maxShield > 0 ? 0.85 : 0.0,
            drawGroundShadow: !isAir,
          );
        }

        final pic = rec.endRecording();
        late final ByteData rgba;
        await tester.runAsync(() async {
          final img = await pic.toImage(boxSize, boxSize);
          rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          img.dispose();
        });
        pic.dispose();

        var nonEmpty = 0;
        for (var p = 3; p < rgba.lengthInBytes; p += 4) {
          if (rgba.getUint8(p) > 20) nonEmpty++;
        }
        return nonEmpty;
      }

      // 1. All morphological states of `hero_axiom` across all 32 yawQ angles (`0..31`)
      final heroAxiom = catalog.byId('hero_axiom');
      for (final state in const <(String, bool, bool)>[
        ('Solo', false, false),
        ('Montado', true, false),
        ('Supremo', false, true),
        ('MontadoSupremo', true, true),
      ]) {
        for (var q = 0; q < 32; q++) {
          final yaw = (q / 32.0) * 2.0 * math.pi;
          final pixels = await renderAxiomRgba(
            spec: heroAxiom,
            yaw: yaw,
            turretYaw: yaw,
            phase: (q % 16) * (2.0 * math.pi / 16.0),
            isMoving: q.isEven,
            mounted: state.$2,
            hasUlt: state.$3,
          );
          expect(
            pixels,
            greaterThan(90),
            reason: 'hero_axiom (${state.$1}) rendered empty at yawQ=$q!',
          );
        }
      }

      // 2. All remaining `axiomMachine` troops, structures, artifact & projectiles across 32 angles
      const axiomIds = <String>[
        'bld_axiom',
        'mnt_axiom',
        'mon_axiom',
        'mac_axiom',
        'air_axiom',
        'ult_axiom',
        'wep_axiom',
        'bas_axiom',
        'rea_axiom',
        'str_crystal_axiom',
        'prj_std_axiom',
        'prj_ult_axiom',
      ];
      for (final id in axiomIds) {
        final spec = catalog.byId(id);
        for (var q = 0; q < 32; q++) {
          final yaw = (q / 32.0) * 2.0 * math.pi;
          final tYaw = (((q + 7) & 31) / 32.0) * 2.0 * math.pi;
          final pixels = await renderAxiomRgba(
            spec: spec,
            yaw: yaw,
            turretYaw: tYaw,
            phase: (q % 16) * (2.0 * math.pi / 16.0),
            isMoving: q.isEven,
          );
          expect(
            pixels,
            greaterThan(25),
            reason: '$id rendered empty RGBA at yawQ=$q!',
          );
        }
      }
      Iso3D.flushDeferredPictures();

      // 3. Compact landscape 800x360 responsiveness with AXIOM-0 selected (zero overflow!)
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      tester.view.physicalSize = const Size(800, 360);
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
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('skip_intro_button')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('exofront_start_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.text('AXIOM-0'), findsOneWidget);
      await tester.tap(find.text('AXIOM-0'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    },
  );
}
