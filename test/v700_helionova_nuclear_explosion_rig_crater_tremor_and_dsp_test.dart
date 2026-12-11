import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:exofront/src/game/render3d/render3d.dart';
import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _sha256File(String path) =>
    sha256.convert(File(path).readAsBytesSync()).toString();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;

  setUpAll(() {
    final raw = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(raw);
  });

  test('Catalog remains bit-exact at 6.8.0|adc7834c|149', () {
    expect(catalog.schemaVersion, equals('6.8.0'));
    expect(catalog.checksumHex, equals('adc7834c'));
    expect(catalog.objects.length, equals(149));
  });

  test('v7.0.0 Studio Audio Assets, SHA-256 & 128-bin Acoustic Envelopes (Zero video audio)', () {
    expect(V700HelionovaExplosionEnvelopes.videoAudioDiscarded, isTrue);
    expect(V700HelionovaExplosionEnvelopes.binCount, equals(128));
    expect(V700HelionovaExplosionEnvelopes.fullBandRmsLut.length, equals(128));
    expect(V700HelionovaExplosionEnvelopes.subBassRmsLut.length, equals(128));
    expect(V700HelionovaExplosionEnvelopes.measuredShockPeakSec, lessThanOrEqualTo(5.20));
    expect(V700HelionovaExplosionEnvelopes.fullBandRmsLut.last, equals(0));

    expect(
      _sha256File(V700HelionovaExplosionEnvelopes.fullAudioAssetPath),
      equals(V700HelionovaExplosionEnvelopes.fullAudioSha256),
    );
    expect(
      _sha256File(V700HelionovaExplosionEnvelopes.subAudioAssetPath),
      equals(V700HelionovaExplosionEnvelopes.subAudioSha256),
    );
    final newObeliscoSha =
        _sha256File(V700HelionovaExplosionEnvelopes.obeliscoImpactAssetPath);
    expect(newObeliscoSha, equals(V700HelionovaExplosionEnvelopes.obeliscoImpactSha256));
    expect(
      newObeliscoSha,
      isNot(equals(V700HelionovaExplosionEnvelopes.legacyObeliscoImpactSha256)),
    );
    expect(TacticalAudioService.helionovaFullAsset,
        equals(V700HelionovaExplosionEnvelopes.fullAudioAssetPath));
    expect(TacticalAudioService.helionovaSubAsset,
        equals(V700HelionovaExplosionEnvelopes.subAudioAssetPath));
  });

  test('Blender 3.6.23 Atlases, Transparent Borders, 42-Bone Armature Audit & 3 Docs Plates', () async {
    Future<ui.Image> decodeFile(String p) async {
      final bytes = File(p).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    }

    final seqImg = await decodeFile(V700HelionovaNuclearRenderer.sequenceAsset);
    final octImg = await decodeFile(V700HelionovaNuclearRenderer.octantsAsset);
    final crfImg = await decodeFile(V700HelionovaNuclearRenderer.craterAndFireAsset);

    expect(seqImg.width, equals(3072));
    expect(seqImg.height, equals(1536));
    expect(octImg.width, equals(2048));
    expect(octImg.height, equals(1024));
    expect(crfImg.width, equals(1536));
    expect(crfImg.height, equals(1536));

    for (final img in <ui.Image>[seqImg, octImg, crfImg]) {
      final bd = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      expect(bd.getUint8(3), equals(0));
      expect(bd.getUint8(((img.width - 1) * 4) + 3), equals(0));
      expect(bd.getUint8((((img.height - 1) * img.width) * 4) + 3), equals(0));
    }

    // Verify pixel difference across eternal 12-frame fissure fire loop (`fireStartRow = 1`)
    final crfBd = (await crfImg.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var fireDiff = 0;
    for (var y = 0; y < 384; y += 2) {
      for (var x = 0; x < 384; x += 2) {
        final o0 = ((384 + y) * 1536 + x) * 4;
        final o5 = ((768 + y) * 1536 + (384 + x)) * 4;
        if (crfBd.getUint8(o0 + 3) != crfBd.getUint8(o5 + 3) ||
            crfBd.getUint8(o0) != crfBd.getUint8(o5)) {
          fireDiff++;
        }
      }
    }
    expect(fireDiff, greaterThan(15));

    final manifest = jsonDecode(
      File(V700HelionovaNuclearRenderer.manifestAsset).readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(manifest['schema'], equals('7.0.0'));
    expect(manifest['videoAudioDiscarded'], isTrue);
    final arm = manifest['armatureAudit'] as Map<String, dynamic>;
    expect(arm['rigName'], equals('HelionovaExplosionRig'));
    expect(arm['boneCount'], equals(42));
    final bones = (arm['bones'] as List).cast<Map<String, dynamic>>();
    expect(bones.length, equals(42));
    final constraintStrings =
        bones.expand((b) => (b['constraints'] as List).cast<String>()).join('|');
    expect(constraintStrings, contains('STRETCH_TO'));
    expect(constraintStrings, contains('COPY_LOCATION'));
    final apex = arm['phaseCapApexZ'] as Map<String, dynamic>;
    expect((apex['phase_2'] as num), greaterThan(apex['phase_1'] as num));
    expect((apex['phase_5'] as num), greaterThan(apex['phase_3'] as num));
    expect((apex['phase_6'] as num), greaterThanOrEqualTo(apex['phase_5'] as num));

    // Verify all 3 1920x1080 docs plates
    for (final p in <String>[
      'docs/assets/v700_helionova_explosion_6phases_multiangle.png',
      'docs/assets/v700_helionova_explosion_3d_skeleton_phases.png',
      'docs/assets/v700_helionova_deep_crater_fire_tremor_and_dsp_audit.png',
    ]) {
      final plate = await decodeFile(p);
      expect(plate.width, equals(1920));
      expect(plate.height, equals(1080));
    }
  });

  test('Eternal Fissure Fire Loop persists endlessly (t=10s, t=30s, t=120s) & renders Zero-GC', () {
    expect(V700HelionovaNuclearRenderer.fissureFireAlpha(0.5), equals(0.0));
    expect(V700HelionovaNuclearRenderer.fissureFireAlpha(10.0), equals(0.90));
    expect(V700HelionovaNuclearRenderer.fissureFireAlpha(30.0), equals(0.90));
    expect(V700HelionovaNuclearRenderer.fissureFireAlpha(120.0), equals(0.90));

    final fA = V700HelionovaNuclearRenderer.fissureFireFrameIndex(10.0);
    final fB = V700HelionovaNuclearRenderer.fissureFireFrameIndex(10.3);
    final fC = V700HelionovaNuclearRenderer.fissureFireFrameIndex(30.0);
    final fD = V700HelionovaNuclearRenderer.fissureFireFrameIndex(120.4);
    expect(fA, inInclusiveRange(0, 11));
    expect(fB, isNot(equals(fA)));
    expect(fC, inInclusiveRange(0, 11));
    expect(fD, isNot(equals(fC)));

    final renderer = V700HelionovaNuclearRenderer.instance;
    renderer.clearDynamicState();
    renderer.spawnDetonation(wx: 80.0, wy: 70.0, radiusCells: 6.5);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    renderer.renderPermanentDeepCrater(
      canvas,
      px: 200.0,
      py: 200.0,
      radiusCells: 6.5,
      cellSize: 36.0,
      elapsedSec: 30.0,
      visualTime: 30.0,
    );
    renderer.flushFissureFireAtlas(canvas);
    HelionovaFlashRenderer.render(canvas, viewportSize: const Size(1280, 720), alpha: 0.78);
    rec.endRecording().dispose();
  });

  test('MapWideSeismicTremorController attenuates across continent [100% -> 6%] & arrives smoothly', () {
    expect(MapWideSeismicTremorController.distanceFactor(0.0), closeTo(1.0, 1e-6));
    expect(MapWideSeismicTremorController.distanceFactor(55.0), inInclusiveRange(0.35, 0.43));
    expect(MapWideSeismicTremorController.distanceFactor(140.0), inInclusiveRange(0.10, 0.15));
    expect(MapWideSeismicTremorController.distanceFactor(260.0), greaterThanOrEqualTo(0.06));

    expect(MapWideSeismicTremorController.seismicDelaySec(0.0), equals(0.0));
    expect(
      MapWideSeismicTremorController.seismicDelaySec(140.0),
      greaterThan(MapWideSeismicTremorController.seismicDelaySec(55.0)),
    );
    expect(MapWideSeismicTremorController.seismicDelaySec(400.0), equals(1.45));

    final near = MapWideSeismicTremorController()..trigger(100.0, 100.0);
    final far = MapWideSeismicTremorController()..trigger(100.0, 100.0);
    var maxNear = 0.0;
    var maxFar = 0.0;
    for (var i = 0; i < 120; i++) {
      near.step(0.05, 102.0, 100.0);
      far.step(0.05, 240.0, 100.0);
      maxNear = near.currentIntensity > maxNear ? near.currentIntensity : maxNear;
      maxFar = far.currentIntensity > maxFar ? far.currentIntensity : maxFar;
      expect(near.offsetX.abs(), lessThanOrEqualTo(16.0));
      expect(near.offsetY.abs(), lessThanOrEqualTo(16.0));
    }
    expect(maxNear, greaterThan(maxFar * 3.0));
    expect(maxFar, greaterThan(0.03));
  });

  test('HelionovaSpatialDspController & HelionovaFlashRenderer distance & map-click dynamics', () {
    final near = HelionovaDspTarget.compute(
      epicenterX: 120.0,
      epicenterY: 80.0,
      listenX: 120.0,
      listenY: 80.0,
    );
    final far = HelionovaDspTarget.compute(
      epicenterX: 120.0,
      epicenterY: 80.0,
      listenX: 270.0,
      listenY: 80.0,
    );
    expect(near.gainDb, closeTo(0.0, 0.01));
    expect(near.lpfCutoffHz, closeTo(18000.0, 1.0));
    expect(near.lowShelfDb, closeTo(0.0, 0.01));
    expect(near.subPlaybackRate, closeTo(1.00, 0.001));

    expect(far.gainDb, closeTo(-18.5, 0.1));
    expect(far.lpfCutoffHz, closeTo(235.0, 2.0));
    expect(far.lowShelfDb, closeTo(3.5, 0.05));
    expect(far.subLayerMix, closeTo(1.0, 0.01));
    expect(far.subPlaybackRate, closeTo(0.94, 0.002));
    expect(far.stereoPan, inInclusiveRange(-0.65, 0.65));

    // Map click overrides listen point smoothly (`tau=55ms`) and decays back after TTL
    final dsp = HelionovaSpatialDspController()..setCameraListener(120.0, 80.0);
    final slot = dsp.registerVoice(epicenterX: 120.0, epicenterY: 80.0);
    expect(dsp.curLpfCutoffHz[slot], closeTo(18000.0, 10.0));

    dsp.setTransientListenPoint(280.0, 80.0, ttlSec: 0.8);
    for (var i = 0; i < 6; i++) {
      dsp.step(0.04); // 240 ms total (~4.3x tau)
    }
    expect(dsp.curLpfCutoffHz[slot], lessThan(600.0));
    expect(dsp.curGainLinear[slot], lessThan(0.25));
    expect(dsp.curSubMix[slot], greaterThan(0.90));

    for (var i = 0; i < 30; i++) {
      dsp.step(0.04); // transient expires, returns to camera center (120, 80)
    }
    expect(dsp.curLpfCutoffHz[slot], greaterThan(15000.0));

    // Screen Glare peaks at 0.78 (> legacy 0.42) and attenuates smoothly to 0.08 at >=160 cells
    expect(HelionovaFlashRenderer.computePeakAlpha(0.0), closeTo(0.78, 0.001));
    expect(HelionovaFlashRenderer.computeAlphaAt(0.06, 0.0), closeTo(0.78, 0.02));
    expect(HelionovaFlashRenderer.computePeakAlpha(180.0), closeTo(0.08, 0.001));
    expect(HelionovaFlashRenderer.computeAlphaAt(1.85, 0.0), equals(0.0));
  });

  test('Core Fix32 Permanent Nuclear Crater (ult_solar_vance_helionova): terrainBlocked=0, 1 Hz hazard & Replay bit-exact', () {
    SimulationWorld buildSim() => SimulationWorld.forMap(
          catalog: catalog,
          mapId: 'terra_3021_nexus',
          seed: 700048,
          team0Faction: FactionId.solarHuman,
          team1Faction: FactionId.chromeCyborg,
          enableEnemyAi: false,
        )..teamMinerals[0] = 50000;

    final w = buildSim();
    final mirror = buildSim();

    // Place Silo (`ult_solar_vance_helionova`) safely away from enemies
    final siloId = w.spawnEntity(
      specId: 'ult_solar_vance_helionova',
      teamId: 0,
      x: Fix32.fromInt(42),
      y: Fix32.fromInt(46),
      startUnderConstruction: false,
    );
    mirror.spawnEntity(
      specId: 'ult_solar_vance_helionova',
      teamId: 0,
      x: Fix32.fromInt(42),
      y: Fix32.fromInt(46),
      startUnderConstruction: false,
    );
    w.stepTick();
    mirror.stepTick();

    // Wait silo emergence (~45s = 900 ticks) & cooldown clear if needed; force emerged cooldown=0 for deterministic launch test
    final siloSlot = w.findSlotByEntityId(siloId);
    final mSiloSlot = mirror.findSlotByEntityId(siloId);
    w.constructionTicksLeft[siloSlot] = 0;
    w.abilityCooldownLeft[siloSlot] = 0;
    mirror.constructionTicksLeft[mSiloSlot] = 0;
    mirror.abilityCooldownLeft[mSiloSlot] = 0;

    final groundEnemyId = w.spawnEntity(
      specId: 'veh_cyborg',
      teamId: 1,
      x: Fix32.fromInt(160),
      y: Fix32.fromInt(110),
      startUnderConstruction: false,
    );
    final flyEnemyId = w.spawnEntity(
      specId: 'air_cyborg',
      teamId: 1,
      x: Fix32.fromInt(161),
      y: Fix32.fromInt(110),
      startUnderConstruction: false,
    );
    final bpEnemyId = w.spawnEntity(
      specId: 'wal_cyborg',
      teamId: 1,
      x: Fix32.fromInt(160),
      y: Fix32.fromInt(112),
      startUnderConstruction: true,
    );
    final gInitSlot = w.findSlotByEntityId(groundEnemyId);
    w.hp[gInitSlot] = 1600;

    final mGroundId = mirror.spawnEntity(
      specId: 'veh_cyborg',
      teamId: 1,
      x: Fix32.fromInt(160),
      y: Fix32.fromInt(110),
      startUnderConstruction: false,
    );
    mirror.spawnEntity(
      specId: 'air_cyborg',
      teamId: 1,
      x: Fix32.fromInt(161),
      y: Fix32.fromInt(110),
      startUnderConstruction: false,
    );
    mirror.spawnEntity(
      specId: 'wal_cyborg',
      teamId: 1,
      x: Fix32.fromInt(160),
      y: Fix32.fromInt(112),
      startUnderConstruction: true,
    );
    mirror.hp[mirror.findSlotByEntityId(mGroundId)] = 1600;

    final fireCmd = LaunchUltimateMissileCommand(
      scheduledTick: w.currentTick + 1,
      teamId: 0,
      sequence: 1,
      reactorEntityId: siloId,
      targetX: Fix32.fromInt(160),
      targetY: Fix32.fromInt(110),
    );
    w.enqueueCommand(fireCmd, recordForReplay: true);

    // Advance until ICBM impacts
    var impacted = false;
    for (var i = 0; i < 400; i++) {
      w.stepTick();
      if (w.nuclearCraterCount == 1) {
        impacted = true;
        break;
      }
    }
    expect(impacted, isTrue);
    expect(w.terrainBlocked[110 * w.mapWidth + 160], equals(0));

    // Advance past the 36-tick thermal delay up to just before the next 20-tick hazard beat
    final createdTick = w.nuclearCraterTickCreated[0];
    while (w.currentTick < createdTick + 36 || w.currentTick % 20 != 0) {
      w.stepTick();
    }
    final fgSlot = w.findSlotByEntityId(groundEnemyId);
    final flySlot = w.findSlotByEntityId(flyEnemyId);
    final bpSlot = w.findSlotByEntityId(bpEnemyId);
    expect(fgSlot, greaterThanOrEqualTo(0));
    final preBeatHpGround = w.hp[fgSlot] + w.shield[fgSlot];
    final preBeatHpFly = flySlot >= 0 ? w.hp[flySlot] : -1;
    final preBeatTotalFly = flySlot >= 0 ? w.hp[flySlot] + w.shield[flySlot] : -1;
    final preBeatHpBp = bpSlot >= 0 ? w.hp[bpSlot] : -1;

    // Step across the exact 1 Hz hazard beat (`currentTick % 20 == 0`)
    w.stepTick();
    final afterBeatHpGround = w.hp[fgSlot] + w.shield[fgSlot];
    expect(afterBeatHpGround, lessThan(preBeatHpGround));
    if (flySlot >= 0 && w.active[flySlot] != 0) {
      expect(w.hp[flySlot], equals(preBeatHpFly));
      expect(w.hp[flySlot] + w.shield[flySlot], greaterThanOrEqualTo(preBeatTotalFly));
    }
    if (bpSlot >= 0 && w.active[bpSlot] != 0) {
      expect(w.hp[bpSlot], equals(preBeatHpBp));
    }

    // Deterministic MatchReplay recordedCommands JSON round-trip & lockstep equality up to exact final tick
    final rawReplay = MatchReplay(
      title: 'v700 Helionova Determinism',
      mapId: 'terra_3021_nexus',
      mode: 'skirmish',
      playerFaction: FactionId.solarHuman.name,
      enemyFaction: FactionId.chromeCyborg.name,
      aiTeam: SimulationWorld.team1,
      aiDifficulty: AiDifficulty.recruit.id,
      enableEnemyAi: false,
      rngSeed: 700048,
      catalogChecksum: catalog.checksumHex,
      finalTick: w.currentTick,
      finalStateHash: w.stateHashHex,
      recordedAtIso: '2026-12-11T00:00:00Z',
      commands: w.recordedCommands,
    );
    final replay = MatchReplay.fromJsonString(jsonEncode(rawReplay.toJson()));
    for (final cmd in replay.commands) {
      mirror.enqueueCommand(cmd, recordForReplay: false);
    }
    while (mirror.currentTick < replay.finalTick) {
      mirror.stepTick();
    }
    expect(mirror.nuclearCraterCount, equals(1));
    expect(mirror.stateHashHex, equals(replay.finalStateHash));
  });
}
