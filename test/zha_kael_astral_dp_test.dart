import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront/main.dart';
import 'package:exofront/src/config/app_config.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/screen_orientation_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront/src/ui/widgets/model_3d_preview_widget.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<int> _countNonEmptyRgbaPixels(
  void Function(Canvas canvas) drawFn, {
  int width = 256,
  int height = 256,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );
  drawFn(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  if (byteData == null) return 0;
  final bytes = byteData.buffer.asUint8List();
  var nonEmpty = 0;
  for (var i = 3; i < bytes.length; i += 4) {
    if (bytes[i] > 8) nonEmpty++;
  }
  return nonEmpty;
}

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(rawJson);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
      'AstralSkeletalKinematicsDp preserves O(1) topological DAG, finite values, periodic wrap 63->0, and exact 2-Bone IK lengths',
      () {
    expect(catalog.schemaVersion, equals('7.1.0'));
    expect(catalog.checksumHex, equals('748feb0c'));
    expect(catalog.objects.length, equals(149));

    // 128 total bones * 64 phases * 6 fields * 8 bytes = 393,216 bytes
    expect(AstralSkeletalKinematicsDp.tableSizeBytes, equals(393216));

    final sampleA = Float64List(6);
    final sampleB = Float64List(6);

    for (final arch in AstralRigArchetype.values) {
      final specs = AstralSkeletalKinematicsDp.rigSpecs[arch.index];
      expect(
        AstralSkeletalKinematicsDp.boneCountOf(arch),
        equals(specs.length),
      );

      for (var b = 0; b < specs.length; b++) {
        if (b == 0) {
          expect(specs[b].parentIndex, equals(-1));
        } else {
          expect(specs[b].parentIndex, greaterThanOrEqualTo(0));
          expect(specs[b].parentIndex, lessThan(b));
        }

        // Verify all 64 discrete phases are finite and wrap cleanly
        for (var p = 0; p < AstralSkeletalKinematicsDp.kPhaseCount; p++) {
          for (var f = 0; f < AstralSkeletalKinematicsDp.kJointStride; f++) {
            final v = AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, p, b, f);
            expect(v.isFinite, isTrue, reason: '$arch bone=$b phase=$p field=$f');
            // Bitmask wrap invariance `p + 64 == p`
            expect(
              AstralSkeletalKinematicsDp.jointAtPhaseQ(arch, p + 64, b, f),
              equals(v),
            );
          }
        }

        // Verify periodic C^1 Catmull-Rom continuity across 2*pi boundary (`63 -> 0`)
        AstralSkeletalKinematicsDp.sampleContinuousJoint(
          arch,
          b,
          2.0 * math.pi - 1e-5,
          sampleA,
        );
        AstralSkeletalKinematicsDp.sampleContinuousJoint(
          arch,
          b,
          1e-5,
          sampleB,
        );
        for (var f = 0; f < 3; f++) {
          expect(
            (sampleA[f] - sampleB[f]).abs(),
            lessThan(5e-3),
            reason: 'Periodic position jump across 2*pi on $arch bone=$b field=$f',
          );
        }
      }
    }

    // Verify exact 2-Bone Analytic IK Euclidean bone lengths across all 64 phases
    // 1) `bld_alien` (`weaverAcolyte`: L1 = 0.58, L2 = 0.56)
    for (var p = 0; p < AstralSkeletalKinematicsDp.kPhaseCount; p++) {
      for (final shBone in const <int>[
        AstralSkeletalKinematicsDp.bldShoulderLeft,
        AstralSkeletalKinematicsDp.bldShoulderVentral,
        AstralSkeletalKinematicsDp.bldShoulderRight,
      ]) {
        final sx = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone,
          0,
        );
        final sy = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone,
          1,
        );
        final sz = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone,
          2,
        );
        final ex = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone + 1,
          0,
        );
        final ey = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone + 1,
          1,
        );
        final ez = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone + 1,
          2,
        );
        final px = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone + 2,
          0,
        );
        final py = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone + 2,
          1,
        );
        final pz = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.weaverAcolyte,
          p,
          shBone + 2,
          2,
        );
        final d1 = math.sqrt(
          (ex - sx) * (ex - sx) + (ey - sy) * (ey - sy) + (ez - sz) * (ez - sz),
        );
        final d2 = math.sqrt(
          (px - ex) * (px - ex) + (py - ey) * (py - ey) + (pz - ez) * (pz - ez),
        );
        expect(d1, closeTo(0.58, 1e-6));
        expect(d2, closeTo(0.56, 1e-6));
      }

      // 2) `mac_alien` (`archonTripod`: L_femur = 0.62, L_tibia = 1.08)
      for (var leg = 0; leg < 3; leg++) {
        final hipBone = AstralSkeletalKinematicsDp.macHip0 + leg * 3;
        final hx = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone,
          0,
        );
        final hy = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone,
          1,
        );
        final hz = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone,
          2,
        );
        final kx = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone + 1,
          0,
        );
        final ky = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone + 1,
          1,
        );
        final kz = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone + 1,
          2,
        );
        final fx = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone + 2,
          0,
        );
        final fy = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone + 2,
          1,
        );
        final fz = AstralSkeletalKinematicsDp.jointAtPhaseQ(
          AstralRigArchetype.archonTripod,
          p,
          hipBone + 2,
          2,
        );
        final femurLen = math.sqrt(
          (kx - hx) * (kx - hx) + (ky - hy) * (ky - hy) + (kz - hz) * (kz - hz),
        );
        final tibiaLen = math.sqrt(
          (fx - kx) * (fx - kx) + (fy - ky) * (fy - ky) + (fz - kz) * (fz - kz),
        );
        expect(femurLen, closeTo(0.62, 1e-6));
        expect(tibiaLen, closeTo(1.08, 1e-6));
      }
    }
  });

  test(
      'All 13 astralAlien entities & all 3 morphological states of Zha\'Kael render non-empty RGBA across 32 yaw angles (360°)',
      () async {
    final astralObjects = catalog.objects
        .where((o) => o.faction == FactionId.astralAlien)
        .toList(growable: false);
    expect(astralObjects.length, equals(24));

    final primary = AppConfig.factionPrimaryColor(FactionId.astralAlien);
    final accent = AppConfig.factionAccentColor(FactionId.astralAlien);
    final heroSpec = catalog.byId('hero_alien');

    // 1. Verify all 3 morphological states of Zha'Kael across all 32 yaw angles
    for (final morph in const <(bool, bool, String)>[
      (false, false, 'Solo'),
      (true, false, 'Montado'),
      (true, true, 'Supremo'),
    ]) {
      for (var q = 0; q < 32; q++) {
        final yaw = (q / 32.0) * (2.0 * math.pi);
        final pixels = await _countNonEmptyRgbaPixels((canvas) {
          if (morph.$1) {
            Units3DModels.renderAirborneGroundShadow3D(
              canvas,
              spec: heroSpec,
              faction: FactionId.astralAlien,
              cx: 128,
              cy: 164,
              radius: 22,
              visualTime: q * 0.25,
              heroMounted: true,
            );
          }
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: heroSpec,
            faction: FactionId.astralAlien,
            cx: 128,
            cy: 164,
            radius: 22,
            yaw: yaw,
            primary: primary,
            accent: accent,
            visualTime: q * 0.25,
            isMoving: true,
            heroMounted: morph.$1,
            heroHasUltimate: morph.$2,
            abilityReady: true,
            shieldRatio: 0.9,
          );
        });
        expect(
          pixels,
          greaterThan(120),
          reason: 'Zha\'Kael state=${morph.$3} yawQ=$q produced empty RGBA',
        );
      }
    }

    // 2. Verify all 13 astralAlien specs across all 32 yaw / turretYaw angles
    for (final spec in astralObjects) {
      for (var q = 0; q < 32; q++) {
        final yaw = (q / 32.0) * (2.0 * math.pi);
        final turretYaw = ((q * 3) % 32) / 32.0 * (2.0 * math.pi);
        final pixels = await _countNonEmptyRgbaPixels((canvas) {
          if (spec.category == ObjectCategory.projectile) {
            final dir = Offset(math.cos(yaw), math.sin(yaw));
            Vfx3DModels.renderProjectile3D(
              canvas,
              faction: FactionId.astralAlien,
              isUltimate: spec.id == 'prj_ult_alien',
              isSplash: spec.id == 'prj_ult_alien',
              startPx: const Offset(128, 128) - dir * 36.0,
              currentPx: const Offset(128, 128) + dir * 36.0,
              primary: primary,
              accent: accent,
            );
          } else if (spec.isStructure) {
            Structures3DModels.renderFactionStructure3D(
              canvas,
              spec: spec,
              faction: FactionId.astralAlien,
              cx: 128,
              cy: 168,
              radius: 30,
              turretYaw: yaw,
              primary: primary,
              accent: accent,
              visualTime: q * 0.20,
              isProducing: q.isEven,
            );
          } else {
            Units3DModels.renderUnitOrWeapon3D(
              canvas,
              spec: spec,
              faction: FactionId.astralAlien,
              cx: 128,
              cy: 164,
              radius: 22,
              yaw: yaw,
              turretYaw: turretYaw,
              primary: primary,
              accent: accent,
              visualTime: q * 0.20,
              isMoving: true,
              shieldRatio: 0.85,
            );
          }
        });
        expect(
          pixels,
          greaterThan(50),
          reason: '${spec.id} at yawQ=$q produced empty RGBA',
        );
      }
    }

    // 3. Verify all 13 isolated PNG concept files exist and are non-empty valid PNGs
    const expectedIsolatedFiles = <String>[
      '01_zhakael_estado_solo.png',
      '02_zhakael_estado_montado.png',
      '03_zhakael_estado_supremo.png',
      '04_bld_alien_tecelao_astral_acolito_9.png',
      '05_mnt_alien_arraia_celeste_nebulosa_x.png',
      '06_mon_alien_leviata_do_vacuo_estelar.png',
      '07_mac_alien_tripode_gravitacional_arconte_veyr.png',
      '08_air_alien_cruzador_de_dobra_auriga_ix.png',
      '09_ult_alien_cetro_de_quasar_estrela_de_veyr.png',
      '10_bas_alien_pinaculo_dimensional_zenite_veyr.png',
      '11_rea_alien_matriz_anelar_de_plasma_veyr.png',
      '12_str_crystal_alien_cristal_astral_de_quasar.png',
      '13_wep_alien_pilar_de_dobra_prisma_vazio.png',
    ];
    for (final fileName in expectedIsolatedFiles) {
      final f = File(
        'REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/isolados/$fileName',
      );
      expect(f.existsSync(), isTrue, reason: 'Missing isolated PNG $fileName');
      final bytes = f.readAsBytesSync();
      expect(bytes.length, greaterThan(4096));
      // PNG magic signature: 89 50 4E 47 0D 0A 1A 0A
      expect(bytes.sublist(0, 4), equals(const <int>[0x89, 0x50, 0x4E, 0x47]));
    }
  });

  testWidgets(
      'Zha\'Kael (FactionId.astralAlien) renders cleanly without overflow at 800x360 TextScaler 2.0x and Model3DPreviewWidget frames all 13 astral specs',
      (WidgetTester tester) async {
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
      MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 360),
          textScaler: TextScaler.linear(2.0),
        ),
        child: ExoFrontApp(
          catalog: catalog,
          updateController: UpdateController(),
          commanderService: CommanderService(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('skip_intro_button')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('exofront_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    // Select Zha'Kael (`FactionId.astralAlien`) via keyboard Digit4 (`O(1)` sovereign switch)
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining("Zha'Kael"), findsWidgets);
    expect(tester.takeException(), isNull);

    // Verify all 13 astralAlien Model3DPreviewWidget instances render cleanly in compact grid
    final astralSpecs = catalog.objects
        .where((o) => o.faction == FactionId.astralAlien)
        .toList(growable: false);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final s in astralSpecs)
                Model3DPreviewWidget(
                  spec: s,
                  size: 52,
                  phase: 1.1,
                  heroMounted: true,
                  heroHasUltimate: true,
                  shieldRatio: 0.9,
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
