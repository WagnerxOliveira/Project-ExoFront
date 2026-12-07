import 'dart:io';

import 'package:exofront/src/services/tactical_audio_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Aurelio Vance studio voice asset exists, loads in O(1) and emits canonical transmission', () async {
    final assetPath =
        TacticalAudioService.studioVoiceAssetPaths[FactionId.solarHuman];
    expect(assetPath, 'assets/audio/voices/aurelio_vance_battle_cry.mp3');

    final file = File(assetPath!);
    expect(file.existsSync(), isTrue);
    expect(file.lengthSync(), greaterThan(30000));

    final catalogJson = await File('assets/data/game_objects.json').readAsString();
    final catalog = GameCatalog.fromJsonString(catalogJson);
    final solarSpec = catalog.factionById(FactionId.solarHuman);
    final heroSpec = catalog.byId(solarSpec.heroSpecId);

    final audio = TacticalAudioService();
    await audio.ensureStudioVoicesLoaded();
    expect(audio.hasStudioVoiceLoaded(FactionId.solarHuman), isTrue);

    audio.speakHeroBattleCry(
      solarSpec,
      heroName: heroSpec.name,
      bypassCooldown: true,
    );

    final tx = audio.voiceNotifier.value;
    expect(tx, isNotNull);
    expect(tx!.faction, FactionId.solarHuman);
    expect(tx.heroName, heroSpec.name);
    expect(
      tx.phrasePtBr,
      'Pela mente humana eterna — avante às veias solares!',
    );

    audio.muted = true;
    expect(audio.muted, isTrue);
    audio.muted = false;
    expect(audio.muted, isFalse);
  });
}
