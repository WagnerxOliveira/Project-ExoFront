import 'dart:convert';
import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'tactical_audio_backend.dart';

enum TacticalSfx {
  introTelemetry,
  startEngage,
  orderAck,
  weaponShot,
  explosion,
  mechanicalExplosion,
  abilityNova,
  tacticalAbility,
  structureComplete,
  crystalPlugged,
  ultimateForged,
  unitUnderAttack,
  baseUnderAttack,
  victory,
  defeat,
}

/// Immutable descriptor for a single Portuguese (`pt-BR`) voice line in a Sovereign's 4-clip deck.
class SovereignVoiceClip {
  final FactionId faction;
  final int clipIndex;
  final String? assetPath;
  final String phrasePtBr;

  const SovereignVoiceClip({
    required this.faction,
    required this.clipIndex,
    required this.phrasePtBr,
    this.assetPath,
  });
}

class HeroVoiceTransmission {
  final FactionId faction;
  final String heroName;
  final String phrasePtBr;
  final int clipIndex;
  final int timestampMs;

  const HeroVoiceTransmission({
    required this.faction,
    required this.heroName,
    required this.phrasePtBr,
    required this.timestampMs,
    this.clipIndex = 0,
  });
}

class _EncodedWav {
  final Uint8List bytes;
  final String dataUri;

  const _EncodedWav(this.bytes, this.dataUri);
}

/// Cross-platform Procedural 16-bit PCM WAV Synthesizer, `O(1)` Multi-Clip Round-Robin
/// Portuguese (`pt-BR`) Sovereign Voice Engine, Adaptive Battle Music Sequencer, and Distinct
/// Combat Alert System for TERRAVEIN: SOVEREIGNS OF 3021.
class TacticalAudioService {
  bool _muted = false;
  bool _musicActive = false;

  bool get muted => _muted;
  set muted(bool value) {
    if (_muted == value) return;
    _muted = value;
    if (_muted) {
      stopPlatformLoopMusic();
      stopPlatformVoiceClip();
      stopAllPlatformSfx();
    } else if (_musicActive && !_matchAudioLocked) {
      _ensureAndStartMusic();
    }
  }

  /// Broadcast-mastered Aurélio Vance troop & artillery DSP SFX (`-14 LUFS`, `0ms` transient).
  static const String solarTankColossoShotAsset =
      'assets/audio/sfx/mac_solar_colosso_prisma_shot.mp3';
  static const String solarObeliscoImpactAsset =
      'assets/audio/sfx/obelisco_helio_sentinela_impact.mp3';
  static const String solarCitadelVoltaicArcAsset =
      'assets/audio/sfx/bas_solar_voltaic_arc.mp3';
  static const String solarCitadelVoltaicCritAsset =
      'assets/audio/sfx/bas_solar_voltaic_crit.mp3';

  static _EncodedWav? _solarTankShotSfx;
  static _EncodedWav? _solarObeliscoImpactSfx;
  static _EncodedWav? _solarCitadelArcSfx;
  static _EncodedWav? _solarCitadelCritSfx;
  static Future<void>? _studioSfxLoadFuture;

  bool _matchAudioLocked = false;
  int _stopAllSfxCallCount = 0;
  int _solarTankShotTriggerCount = 0;
  int _solarObeliscoImpactTriggerCount = 0;
  int _solarCitadelVoltaicTriggerCount = 0;
  int _lastSolarTankShotMs = 0;
  int _lastSolarObeliscoImpactMs = 0;
  int _lastSolarCitadelVoltaicMs = 0;

  bool get isMatchAudioLocked => _matchAudioLocked;
  int get stopAllSfxCallCount => _stopAllSfxCallCount;
  int get solarTankShotTriggerCount => _solarTankShotTriggerCount;
  int get solarObeliscoImpactTriggerCount => _solarObeliscoImpactTriggerCount;
  int get solarCitadelVoltaicTriggerCount => _solarCitadelVoltaicTriggerCount;
  bool get hasSolarTankShotSfxLoaded => _solarTankShotSfx != null;
  bool get hasSolarObeliscoImpactSfxLoaded => _solarObeliscoImpactSfx != null;
  bool get hasSolarCitadelVoltaicSfxLoaded =>
      _solarCitadelArcSfx != null && _solarCitadelCritSfx != null;

  Future<void> ensureStudioSfxLoaded() {
    if (_solarTankShotSfx != null &&
        _solarObeliscoImpactSfx != null &&
        _solarCitadelArcSfx != null &&
        _solarCitadelCritSfx != null) {
      return Future<void>.value();
    }
    return _studioSfxLoadFuture ??= _loadStudioSfx();
  }

  static Future<void> _loadStudioSfx() async {
    Future<_EncodedWav?> loadMp3(String path) async {
      try {
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        if (bytes.isEmpty) return null;
        return _EncodedWav(bytes, 'data:audio/mpeg;base64,${base64Encode(bytes)}');
      } on Object {
        return null;
      }
    }

    _solarTankShotSfx ??= await loadMp3(solarTankColossoShotAsset);
    _solarObeliscoImpactSfx ??= await loadMp3(solarObeliscoImpactAsset);
    _solarCitadelArcSfx ??= await loadMp3(solarCitadelVoltaicArcAsset);
    _solarCitadelCritSfx ??= await loadMp3(solarCitadelVoltaicCritAsset);
    _studioSfxLoadFuture = null;
  }

  /// Immediately pauses and rewinds every looping track, voice transmission, and active SFX channel.
  void stopAllActiveSfxAndLoops() {
    _musicActive = false;
    _stopAllSfxCallCount++;
    stopPlatformLoopMusic();
    stopPlatformVoiceClip();
    stopAllPlatformSfx();
  }

  /// Unlocks gameplay combat audio when starting/relaunching a fresh match.
  void resetMatchAudioLock() {
    _matchAudioLocked = false;
  }

  /// Idempotent terminal match-end handler: cuts ALL ongoing loops/SFX dead so nothing ever repeats
  /// or stalls on the victory/defeat overlay, then plays the clean fanfare exactly once.
  void onMatchConcluded({required bool won}) {
    if (_matchAudioLocked) return;
    _matchAudioLocked = true;
    stopAllActiveSfxAndLoops();
    if (_muted) return;
    final sfx = won ? TacticalSfx.victory : TacticalSfx.defeat;
    final wav = _wavCache[sfx];
    if (wav != null) {
      playPlatformAssetSfx(
        dataUri: wav.dataUri,
        audioBytes: wav.bytes,
        volume: 0.42,
        mimeType: 'audio/wav',
      );
    }
  }

  final ValueNotifier<HeroVoiceTransmission?> voiceNotifier =
      ValueNotifier<HeroVoiceTransmission?>(null);

  /// Primary canonical battle-cry studio asset map (`O(1)` backwards-compatible lookup).
  static const Map<FactionId, String> studioVoiceAssetPaths =
      <FactionId, String>{
    FactionId.solarHuman: 'assets/audio/voices/aurelio_vance_battle_cry.mp3',
    FactionId.axiomMachine: 'assets/audio/voices/axiom_0_calculo_concluido.mp3',
    FactionId.chromeCyborg: 'assets/audio/voices/valeria_0_sangue_quente.mp3',
    FactionId.astralAlien: 'assets/audio/voices/zhakael_0_estrelas_reclamam.mp3',
    FactionId.gaiaMonster: 'assets/audio/voices/kragmora_0_terra_ruge.mp3',
    FactionId.phageVirus: 'assets/audio/voices/nyxphage_0_codigo_vivo.mp3',
  };

  /// Fixed-size `O(1)` Multi-Clip Character Voice Deck indexed by `FactionId.index`.
  /// All 6 playable Sovereigns (`24 / 24` clips!) use broadcast-mastered EBU R128
  /// studio MP3s (`-16 LUFS`, `44.1 kHz`, `128 kbps`) from `audios/personagens/`.
  static const List<List<SovereignVoiceClip>> voiceDeckByFaction =
      <List<SovereignVoiceClip>>[
    // 0: FactionId.solarHuman — Aurélio Vance (4 studio clips)
    <SovereignVoiceClip>[
      SovereignVoiceClip(
        faction: FactionId.solarHuman,
        clipIndex: 0,
        assetPath: 'assets/audio/voices/aurelio_0_veias_solares.mp3',
        phrasePtBr: 'Pela mente humana eterna — avante às veias solares!',
      ),
      SovereignVoiceClip(
        faction: FactionId.solarHuman,
        clipIndex: 1,
        assetPath: 'assets/audio/voices/aurelio_1_cupula_refrativa.mp3',
        phrasePtBr:
            'Ergam a cúpula refrativa — nenhuma alma cairá sob a nossa luz!',
      ),
      SovereignVoiceClip(
        faction: FactionId.solarHuman,
        clipIndex: 2,
        assetPath: 'assets/audio/voices/aurelio_2_domos_acesos.mp3',
        phrasePtBr:
            'Mantenham os domos acesos — a humanidade vai voltar pra casa!',
      ),
      SovereignVoiceClip(
        faction: FactionId.solarHuman,
        clipIndex: 3,
        assetPath: 'assets/audio/voices/aurelio_3_tres_correntes.mp3',
        phrasePtBr: 'Três correntes em sintonia — desça, Alvorada-Ômega!',
      ),
    ],
    // 1: FactionId.axiomMachine — AXIOM-0 (4 studio clips)
    <SovereignVoiceClip>[
      SovereignVoiceClip(
        faction: FactionId.axiomMachine,
        clipIndex: 0,
        assetPath: 'assets/audio/voices/axiom_0_calculo_concluido.mp3',
        phrasePtBr: 'Cálculo concluído — a Terra curvar-se-á às máquinas!',
      ),
      SovereignVoiceClip(
        faction: FactionId.axiomMachine,
        clipIndex: 1,
        assetPath: 'assets/audio/voices/axiom_1_entropia_anulada.mp3',
        phrasePtBr:
            'Entropia anulada — iniciem o travamento eletromagnético!',
      ),
      SovereignVoiceClip(
        faction: FactionId.axiomMachine,
        clipIndex: 2,
        assetPath: 'assets/audio/voices/axiom_2_frequencia_cardiaca.mp3',
        phrasePtBr:
            'Frequência cardíaca preservada — a morte não vencerá outra vez!',
      ),
      SovereignVoiceClip(
        faction: FactionId.axiomMachine,
        clipIndex: 3,
        assetPath: 'assets/audio/voices/axiom_3_horizonte_eventos.mp3',
        phrasePtBr:
            'Horizonte de eventos acoplado — compilem o núcleo terrestre!',
      ),
    ],
    // 2: FactionId.chromeCyborg — Valéria Kross (4 studio clips)
    <SovereignVoiceClip>[
      SovereignVoiceClip(
        faction: FactionId.chromeCyborg,
        clipIndex: 0,
        assetPath: 'assets/audio/voices/valeria_0_sangue_quente.mp3',
        phrasePtBr: 'Sangue quente e aço frio — avancem sem piedade!',
      ),
      SovereignVoiceClip(
        faction: FactionId.chromeCyborg,
        clipIndex: 1,
        assetPath: 'assets/audio/voices/valeria_1_forjas_ascensao.mp3',
        phrasePtBr:
            'Forjas de Ascensão acesas — queimem sob a Ragnarok-Prime!',
      ),
      SovereignVoiceClip(
        faction: FactionId.chromeCyborg,
        clipIndex: 2,
        assetPath: 'assets/audio/voices/valeria_2_nem_carne_fragil.mp3',
        phrasePtBr:
            'Nem carne frágil, nem silício morto — este vale pertence aos fortes!',
      ),
      SovereignVoiceClip(
        faction: FactionId.chromeCyborg,
        clipIndex: 3,
        assetPath: 'assets/audio/voices/valeria_3_reator_no_limite.mp3',
        phrasePtBr: 'Reator no limite — esmaguem a linha deles agora!',
      ),
    ],
    // 3: FactionId.astralAlien — Zha'Kael (4 studio clips, v6.0.0+38)
    <SovereignVoiceClip>[
      SovereignVoiceClip(
        faction: FactionId.astralAlien,
        clipIndex: 0,
        assetPath: 'assets/audio/voices/zhakael_0_estrelas_reclamam.mp3',
        phrasePtBr: 'As estrelas reclamam este mundo — marchemos pelo cosmos!',
      ),
      SovereignVoiceClip(
        faction: FactionId.astralAlien,
        clipIndex: 1,
        assetPath: 'assets/audio/voices/zhakael_1_veu_de_auriga.mp3',
        phrasePtBr: 'Peguem o véu de Áuriga — o Conclave Astral desperta!',
      ),
      SovereignVoiceClip(
        faction: FactionId.astralAlien,
        clipIndex: 2,
        assetPath: 'assets/audio/voices/zhakael_2_sol_morto.mp3',
        phrasePtBr:
            'Quatrocentos anos carregamos um sol morto — agora o vale brilhará!',
      ),
      SovereignVoiceClip(
        faction: FactionId.astralAlien,
        clipIndex: 3,
        assetPath: 'assets/audio/voices/zhakael_3_silencio_termina.mp3',
        phrasePtBr:
            'Quatro séculos de silêncio terminam — que a Estrela de Veyr reine!',
      ),
    ],
    // 4: FactionId.gaiaMonster — Krag'Mora (4 studio clips, v6.0.0+38)
    <SovereignVoiceClip>[
      SovereignVoiceClip(
        faction: FactionId.gaiaMonster,
        clipIndex: 0,
        assetPath: 'assets/audio/voices/kragmora_0_terra_ruge.mp3',
        phrasePtBr: 'A Terra ruge por nossas presas — esmaguem os invasores!',
      ),
      SovereignVoiceClip(
        faction: FactionId.gaiaMonster,
        clipIndex: 1,
        assetPath: 'assets/audio/voices/kragmora_1_tres_raizes.mp3',
        phrasePtBr:
            'As três raízes despertam — retomem o Vale da Singularidade!',
      ),
      SovereignVoiceClip(
        faction: FactionId.gaiaMonster,
        clipIndex: 2,
        assetPath: 'assets/audio/voices/kragmora_2_floresta_lembra.mp3',
        phrasePtBr:
            'A floresta lembra cada ferida — nenhuma muralha nos conterá!',
      ),
      SovereignVoiceClip(
        faction: FactionId.gaiaMonster,
        clipIndex: 3,
        assetPath: 'assets/audio/voices/kragmora_3_crosta_magma.mp3',
        phrasePtBr:
            'Abram a crosta em magma — o Coração de Gaia exige vitória!',
      ),
    ],
    // 5: FactionId.phageVirus — Nyx-Phage (4 studio clips, v6.0.0+38)
    <SovereignVoiceClip>[
      SovereignVoiceClip(
        faction: FactionId.phageVirus,
        clipIndex: 0,
        assetPath: 'assets/audio/voices/nyxphage_0_codigo_vivo.mp3',
        phrasePtBr: 'Nós somos o código vivo — espalhem a infecção perfeita!',
      ),
      SovereignVoiceClip(
        faction: FactionId.phageVirus,
        clipIndex: 1,
        assetPath: 'assets/audio/voices/nyxphage_1_dissolvam_fronteiras.mp3',
        phrasePtBr:
            'Dissolvam as fronteiras — reescrevam cada célula e circuito!',
      ),
      SovereignVoiceClip(
        faction: FactionId.phageVirus,
        clipIndex: 2,
        assetPath: 'assets/audio/voices/nyxphage_2_ninguem_sozinho.mp3',
        phrasePtBr:
            'Ninguém mais morrerá sozinho — unam-se ao enxame imortal!',
      ),
      SovereignVoiceClip(
        faction: FactionId.phageVirus,
        clipIndex: 3,
        assetPath: 'assets/audio/voices/nyxphage_3_coro_solar.mp3',
        phrasePtBr:
            'Seu coro solar ainda teme a união — propaguem o Paciente Zero!',
      ),
    ],
    // 6: FactionId.neutral
    <SovereignVoiceClip>[],
  ];

  static final List<List<_EncodedWav?>> _studioDeckCache =
      List<List<_EncodedWav?>>.generate(
    FactionId.values.length,
    (fIdx) => List<_EncodedWav?>.filled(
      voiceDeckByFaction[fIdx].length,
      null,
      growable: false,
    ),
    growable: false,
  );
  static bool _allStudioVoicesLoaded = false;
  static Future<void>? _studioVoicesLoadFuture;

  /// Per-instance `O(1)` round-robin clip cursors indexed by `FactionId.index`.
  final Int32List _voiceClipCursorByFaction =
      Int32List(FactionId.values.length);
  String _lastSpokenPhrasePtBr = '';

  static final Map<TacticalSfx, _EncodedWav> _wavCache =
      <TacticalSfx, _EncodedWav>{};
  static final Map<FactionId, _EncodedWav> _heroSignatureCache =
      <FactionId, _EncodedWav>{};
  static final Map<int, _EncodedWav> _troopShotWavCache = <int, _EncodedWav>{};
  static final Map<String, _EncodedWav> _troopPowerWavCache =
      <String, _EncodedWav>{};
  static bool _staticCachesBuilt = false;
  final Map<TacticalSfx, int> _lastPlayedMs = <TacticalSfx, int>{};
  int _lastTroopShotMs = 0;
  int _lastTroopPowerMs = 0;
  int _lastHeroVoiceMs = 0;

  static int get uniqueTroopShotSfxCount => _troopShotWavCache.length;
  static int get uniqueTroopPowerSfxCount => _troopPowerWavCache.length;

  static _EncodedWav? _cachedBattleMusic;

  TacticalAudioService() {
    ensureStudioVoicesLoaded();
    ensureStudioSfxLoaded();
    if (_staticCachesBuilt) return;
    _staticCachesBuilt = true;
    _wavCache[TacticalSfx.introTelemetry] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (310, 540, 80, 0.03),
        (540, 820, 90, 0.02),
      ],
    );
    _wavCache[TacticalSfx.startEngage] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (440, 660, 100, 0.04),
        (660, 1180, 200, 0.05),
      ],
    );
    _wavCache[TacticalSfx.orderAck] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (660, 920, 70, 0.0),
      ],
    );
    _wavCache[TacticalSfx.weaponShot] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (560, 155, 65, 0.24),
      ],
    );
    _wavCache[TacticalSfx.explosion] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (175, 46, 200, 0.55),
      ],
    );
    _wavCache[TacticalSfx.mechanicalExplosion] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (280, 72, 95, 0.72),
        (145, 38, 175, 0.65),
        (92, 28, 140, 0.42),
      ],
    );
    _wavCache[TacticalSfx.abilityNova] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (320, 740, 110, 0.08),
        (740, 1280, 150, 0.12),
      ],
    );
    _wavCache[TacticalSfx.tacticalAbility] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (587.33, 880.0, 65, 0.02),
        (880.0, 1174.66, 85, 0.03),
      ],
    );
    _wavCache[TacticalSfx.structureComplete] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (440, 660, 85, 0.0),
        (660, 880, 110, 0.0),
      ],
    );
    _wavCache[TacticalSfx.crystalPlugged] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (523.25, 659.25, 90, 0.0),
        (659.25, 783.99, 90, 0.0),
        (1046.5, 1318.5, 160, 0.02),
      ],
    );
    _wavCache[TacticalSfx.ultimateForged] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (392.0, 523.25, 110, 0.02),
        (523.25, 659.25, 110, 0.02),
        (783.99, 1046.5, 130, 0.03),
        (1046.5, 1567.98, 260, 0.04),
      ],
    );

    // Distinct Sound #1: Allied Unit Under Attack (crisp urgent dual-chirp tactical radar alert)
    _wavCache[TacticalSfx.unitUnderAttack] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (820, 1080, 85, 0.04),
        (0, 0, 45, 0.0),
        (880, 1180, 95, 0.04),
      ],
    );

    // Distinct Sound #2: Allied Base / Energy Crystal Under Attack (commanding 2-tone klaxon siren)
    _wavCache[TacticalSfx.baseUnderAttack] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (466.16, 311.13, 170, 0.08),
        (311.13, 493.88, 170, 0.08),
        (493.88, 277.18, 210, 0.10),
      ],
    );

    _wavCache[TacticalSfx.victory] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (523.25, 659.25, 120, 0.0),
        (659.25, 783.99, 120, 0.0),
        (783.99, 1046.5, 240, 0.0),
      ],
    );
    _wavCache[TacticalSfx.defeat] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (349.23, 261.63, 160, 0.10),
        (261.63, 130.81, 240, 0.16),
      ],
    );

    // 6 Unique Sovereign Sonic Signatures accompanying synthesized fallback war cries
    _heroSignatureCache[FactionId.solarHuman] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (523.25, 659.25, 75, 0.0),
        (659.25, 783.99, 80, 0.0),
        (783.99, 1046.5, 95, 0.0),
        (1046.5, 1318.5, 135, 0.01),
      ],
    );
    _heroSignatureCache[FactionId.axiomMachine] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (73.42, 110.0, 95, 0.04),
        (146.83, 220.0, 95, 0.03),
        (293.66, 440.0, 105, 0.02),
        (440.0, 220.0, 145, 0.04),
      ],
    );
    _heroSignatureCache[FactionId.chromeCyborg] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (110.0, 164.81, 65, 0.16),
        (220.0, 329.63, 75, 0.12),
        (329.63, 493.88, 85, 0.08),
        (493.88, 659.25, 125, 0.10),
      ],
    );
    _heroSignatureCache[FactionId.astralAlien] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (293.66, 440.0, 80, 0.02),
        (440.0, 659.25, 85, 0.02),
        (659.25, 987.77, 95, 0.03),
        (987.77, 1318.51, 135, 0.02),
      ],
    );
    _heroSignatureCache[FactionId.gaiaMonster] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (98.0, 65.41, 95, 0.24),
        (130.81, 196.0, 95, 0.14),
        (261.63, 392.0, 105, 0.05),
        (392.0, 523.25, 130, 0.02),
      ],
    );
    _heroSignatureCache[FactionId.phageVirus] = _buildMultiSegmentWav(
      segments: const <(double, double, int, double)>[
        (698.46, 932.33, 68, 0.03),
        (932.33, 1174.66, 76, 0.04),
        (1174.66, 1396.91, 92, 0.03),
        (1396.91, 1760.00, 135, 0.05),
      ],
    );

    _buildFactionTroopWeaponAndPowerBank();
  }

  static void _buildFactionTroopWeaponAndPowerBank() {
    // 6 Factions × 7 Combat Categories = 42 distinct weapon shot signatures (`O(1)` lookup!)
    const factionBaseHz = <double>[
      980.0, // solarHuman: bright photonic prism beam
      640.0, // axiomMachine: crisp metallic Gauss rail snap
      310.0, // chromeCyborg: punchy ballistic / thermobaric cannon
      840.0, // astralAlien: resonant cosmic quasar harmonic
      245.0, // gaiaMonster: visceral organic bio-acid thud-spit
      1120.0, // phageVirus: corrosive nanoviral helix whip
    ];
    const factionNoise = <double>[0.06, 0.14, 0.46, 0.08, 0.34, 0.22];
    const catPitchScale = <double>[
      1.18, // 0: commander
      1.35, // 1: harvester (plasma arc)
      1.06, // 2: mount
      0.94, // 3: monster / vanguard
      0.56, // 4: machine / tank (heavy low thump!)
      1.26, // 5: aircraft (twin missile shriek)
      0.82, // 6: structure / turret
    ];
    const catDurMs = <int>[95, 58, 72, 74, 128, 86, 82];

    for (var f = 0; f < 6; f++) {
      final fHz = factionBaseHz[f];
      final fNoise = factionNoise[f];
      for (var c = 0; c < 7; c++) {
        final key = (f << 4) | c;
        final startHz = (fHz * catPitchScale[c]).clamp(95.0, 2200.0);
        final endHz = c == 4
            ? (startHz * 0.34).clamp(48.0, 620.0)
            : (f == 3 || f == 5
                ? (startHz * 1.38).clamp(180.0, 2400.0)
                : (startHz * 0.48).clamp(64.0, 1400.0));
        final dur = catDurMs[c];
        _troopShotWavCache[key] = _buildMultiSegmentWav(
          segments: <(double, double, int, double)>[
            (startHz, endHz, dur, (fNoise + (c == 4 ? 0.22 : 0.0)).clamp(0.02, 0.72)),
            if (c == 0 || c == 4 || c == 5)
              (endHz * 0.9, endHz * 0.55, (dur * 0.55).round(), fNoise * 0.6),
          ],
        );
      }

      // 6 Factions × 3 Keyboard Powers (`[W] burst`, `[E] overdrive`, `[R] repair`) = 18 unique power SFX!
      final tag = const <String>[
        'solar',
        'axiom',
        'cyborg',
        'alien',
        'gaia',
        'virus',
      ][f];
      _troopPowerWavCache['${tag}_burst'] = _buildMultiSegmentWav(
        segments: <(double, double, int, double)>[
          (fHz * 0.55, fHz * 1.15, 75, fNoise),
          (fHz * 1.15, fHz * 0.72, 110, (fNoise + 0.14).clamp(0.04, 0.65)),
        ],
      );
      _troopPowerWavCache['${tag}_overdrive'] = _buildMultiSegmentWav(
        segments: <(double, double, int, double)>[
          (fHz * 0.48, fHz * 0.92, 65, fNoise * 0.5),
          (fHz * 0.92, fHz * 1.48, 120, fNoise * 0.4),
        ],
      );
      _troopPowerWavCache['${tag}_repair'] = _buildMultiSegmentWav(
        segments: <(double, double, int, double)>[
          (fHz * 0.62, fHz * 0.84, 70, 0.02),
          (fHz * 0.84, fHz * 1.12, 80, 0.02),
          (fHz * 1.12, fHz * 1.36, 105, 0.03),
        ],
      );
    }
  }

  /// Plays the unique faction + unit-class weapon shot SFX in `O(1)` with anti-clipping throttle.
  /// Routes Aurélio Vance's `mac_solar` (Colosso Prisma-Titã MK-IX) exclusively to its mastered studio MP3.
  void playTroopWeaponShot(GameObjectSpec spec) {
    if (_muted || _matchAudioLocked) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (spec.id == 'mac_solar') {
      if (now - _lastSolarTankShotMs < 110) return;
      _lastSolarTankShotMs = now;
      _solarTankShotTriggerCount++;
      final studio = _solarTankShotSfx;
      if (studio != null) {
        playPlatformAssetSfx(
          dataUri: studio.dataUri,
          audioBytes: studio.bytes,
          volume: 0.68,
          mimeType: 'audio/mpeg',
        );
        return;
      }
      ensureStudioSfxLoaded();
    }
    if (now - _lastTroopShotMs < 115) return;
    _lastTroopShotMs = now;
    final fIdx = spec.faction.index.clamp(0, 5);
    final cIdx = switch (spec.category) {
      ObjectCategory.commander => 0,
      ObjectCategory.harvester => 1,
      ObjectCategory.mount => 2,
      ObjectCategory.monster => 3,
      ObjectCategory.machine => 4,
      ObjectCategory.aircraft => 5,
      _ => 6,
    };
    final wav = _troopShotWavCache[(fIdx << 4) | cIdx] ??
        _wavCache[TacticalSfx.weaponShot];
    if (wav == null) return;
    playPlatformTone(
      wavDataUri: wav.dataUri,
      wavBytes: wav.bytes,
      heavy: cIdx == 4 || cIdx == 0,
    );
  }

  /// Plays the mastered studio detonation SFX when Aurélio Vance's `wep_solar_siege_colossus`
  /// (Obelisco Colossal Hélio-Sentinela MK-V) missile strikes its target (`Δt = 0ms`).
  void playSolarObeliscoImpact() {
    if (_muted || _matchAudioLocked) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSolarObeliscoImpactMs < 140) return;
    _lastSolarObeliscoImpactMs = now;
    _solarObeliscoImpactTriggerCount++;
    final studio = _solarObeliscoImpactSfx;
    if (studio != null) {
      playPlatformAssetSfx(
        dataUri: studio.dataUri,
        audioBytes: studio.bytes,
        volume: 0.88,
        mimeType: 'audio/mpeg',
      );
      return;
    }
    ensureStudioSfxLoaded();
    play(TacticalSfx.explosion);
  }

  /// Plays one coalesced crystalline high-voltage discharge SFX per `bas_solar` volley tick
  /// (prevents 4x clipping when all 4 Celestial Pylon spheres fire simultaneously).
  void playSolarCitadelVoltaicVolley({
    required int arcCount,
    required bool hasCrit,
  }) {
    if (_muted || _matchAudioLocked || arcCount <= 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSolarCitadelVoltaicMs < 130) return;
    _lastSolarCitadelVoltaicMs = now;
    _solarCitadelVoltaicTriggerCount++;
    final studio = hasCrit ? _solarCitadelCritSfx : _solarCitadelArcSfx;
    final vol = (0.50 + arcCount.clamp(1, 4) * 0.075 + (hasCrit ? 0.08 : 0.0))
        .clamp(0.45, 0.90);
    if (studio != null) {
      playPlatformAssetSfx(
        dataUri: studio.dataUri,
        audioBytes: studio.bytes,
        volume: vol,
        mimeType: 'audio/mpeg',
      );
      return;
    }
    ensureStudioSfxLoaded();
    play(TacticalSfx.tacticalAbility);
  }

  /// Plays the unique faction-specific troop power SFX (`[W]`, `[E]`, `[R]`) in `O(1)`.
  void playTroopPowerSfx(String vfxTag) {
    if (_muted || _matchAudioLocked) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastTroopPowerMs < 90) return;
    _lastTroopPowerMs = now;
    final wav = _troopPowerWavCache[vfxTag.toLowerCase()] ??
        _wavCache[TacticalSfx.tacticalAbility];
    if (wav == null) return;
    playPlatformTone(
      wavDataUri: wav.dataUri,
      wavBytes: wav.bytes,
      heavy: vfxTag.endsWith('burst'),
    );
  }

  void play(TacticalSfx sfx) {
    if (_muted || _matchAudioLocked) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final minGapMs = switch (sfx) {
      TacticalSfx.weaponShot => 135,
      TacticalSfx.unitUnderAttack => 3800,
      TacticalSfx.baseUnderAttack => 4200,
      _ => 80,
    };
    final prev = _lastPlayedMs[sfx] ?? 0;
    if (now - prev < minGapMs) return;
    _lastPlayedMs[sfx] = now;

    final wav = _wavCache[sfx];
    if (wav == null) return;
    final heavy = sfx == TacticalSfx.startEngage ||
        sfx == TacticalSfx.explosion ||
        sfx == TacticalSfx.abilityNova ||
        sfx == TacticalSfx.ultimateForged ||
        sfx == TacticalSfx.baseUnderAttack ||
        sfx == TacticalSfx.victory ||
        sfx == TacticalSfx.defeat;
    playPlatformTone(
      wavDataUri: wav.dataUri,
      wavBytes: wav.bytes,
      heavy: heavy,
    );
  }

  /// Immediately stops any active voice clip or speech synthesis (`0` audio overlap).
  void stopVoiceClip() {
    stopPlatformVoiceClip();
  }

  /// Returns `true` in `O(1)` when at least the primary studio-mastered voice clip is cached for [faction].
  bool hasStudioVoiceLoaded(FactionId faction) {
    final slots = _studioDeckCache[faction.index];
    return slots.isNotEmpty && slots[0] != null;
  }

  /// Returns the number of loaded studio MP3 clips cached in `O(1)` for [faction].
  int loadedStudioClipCount(FactionId faction) {
    final slots = _studioDeckCache[faction.index];
    var count = 0;
    for (var i = 0; i < slots.length; i++) {
      if (slots[i] != null) count++;
    }
    return count;
  }

  /// Preloads all 12 bundled studio-mastered Sovereign voice clips into the `O(1)` static cache.
  /// Idempotent and non-blocking; safe in both real async runtime and `FakeAsync` `testWidgets`.
  Future<void> ensureStudioVoicesLoaded({bool forceReload = false}) {
    if (_allStudioVoicesLoaded) return Future<void>.value();
    if (forceReload) {
      final f = _loadAllStudioVoices();
      _studioVoicesLoadFuture = f;
      return f;
    }
    return _studioVoicesLoadFuture ??= _loadAllStudioVoices();
  }

  static Future<void> _loadAllStudioVoices() async {
    var loadedTotal = 0;
    var expectedTotal = 0;
    for (var fIdx = 0; fIdx < voiceDeckByFaction.length; fIdx++) {
      final deck = voiceDeckByFaction[fIdx];
      final cacheRow = _studioDeckCache[fIdx];
      for (var cIdx = 0; cIdx < deck.length; cIdx++) {
        final path = deck[cIdx].assetPath;
        if (path == null || path.isEmpty) continue;
        expectedTotal++;
        if (cacheRow[cIdx] != null) {
          loadedTotal++;
          continue;
        }
        try {
          final data = await rootBundle.load(path);
          final bytes = data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
          if (bytes.isEmpty) continue;
          final uri = 'data:audio/mpeg;base64,${base64Encode(bytes)}';
          cacheRow[cIdx] = _EncodedWav(bytes, uri);
          loadedTotal++;
        } on Object {
          // Fallback to platform TTS if bundle is unavailable in isolated unit tests
        }
      }
    }
    if (expectedTotal > 0 && loadedTotal == expectedTotal) {
      _allStudioVoicesLoaded = true;
    }
  }

  /// Speaks a Portuguese (`pt-BR`) voice transmission of one of the 6 Main Playable Characters
  /// using the `O(1)` Anti-Repeat Round-Robin Voice Deck!
  ///
  /// - When [forceInitialCanonical] is `true` (e.g. `BattleScreen` match start), always selects
  ///   clip `0` (canonical master battle cry) and positions the round-robin cursor at `1`.
  /// - Otherwise advances the character's `O(1)` round-robin cursor (`0 -> 1 -> 2 -> 3 -> 0...`),
  ///   guaranteeing that consecutive voice calls NEVER repeat the immediately preceding phrase,
  ///   and cuts any prior active voice clip immediately before starting playback.
  void speakHeroBattleCry(
    FactionSpec factionSpec, {
    required String heroName,
    bool bypassCooldown = false,
    bool forceInitialCanonical = false,
  }) {
    if (factionSpec.battleCryPtBr.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!bypassCooldown && now - _lastHeroVoiceMs < 24000) {
      return;
    }
    _lastHeroVoiceMs = now;

    final fIdx = factionSpec.id.index;
    final deck = voiceDeckByFaction[fIdx];
    int chosenIndex = 0;
    String chosenPhrase = factionSpec.battleCryPtBr;
    String? chosenAssetPath;

    if (deck.isNotEmpty) {
      if (forceInitialCanonical) {
        chosenIndex = 0;
        _voiceClipCursorByFaction[fIdx] = deck.length > 1 ? 1 : 0;
      } else {
        var idx = _voiceClipCursorByFaction[fIdx] % deck.length;
        if (deck.length > 1 && deck[idx].phrasePtBr == _lastSpokenPhrasePtBr) {
          idx = (idx + 1) % deck.length;
        }
        chosenIndex = idx;
        _voiceClipCursorByFaction[fIdx] = (chosenIndex + 1) % deck.length;
      }
      chosenPhrase = deck[chosenIndex].phrasePtBr;
      chosenAssetPath = deck[chosenIndex].assetPath;
    }

    _lastSpokenPhrasePtBr = chosenPhrase;

    voiceNotifier.value = HeroVoiceTransmission(
      faction: factionSpec.id,
      heroName: heroName,
      phrasePtBr: chosenPhrase,
      clipIndex: chosenIndex,
      timestampMs: now,
    );

    // Always perform an immediate clean cut of any previously playing clip/TTS (zero overlap!)
    stopPlatformVoiceClip();

    if (_muted) return;

    final cacheRow = _studioDeckCache[fIdx];
    final studioVoice =
        chosenIndex < cacheRow.length ? cacheRow[chosenIndex] : null;
    if (studioVoice != null) {
      playPlatformVoiceClip(
        dataUri: studioVoice.dataUri,
        audioBytes: studioVoice.bytes,
        volume: 0.96,
      );
      return;
    }

    if (chosenAssetPath != null && chosenAssetPath.isNotEmpty) {
      final tokenMs = now;
      final tokenPhrase = chosenPhrase;
      ensureStudioVoicesLoaded().then((_) {
        if (_muted ||
            _lastHeroVoiceMs != tokenMs ||
            _lastSpokenPhrasePtBr != tokenPhrase) {
          return;
        }
        final loaded =
            chosenIndex < cacheRow.length ? cacheRow[chosenIndex] : null;
        if (loaded != null) {
          playPlatformVoiceClip(
            dataUri: loaded.dataUri,
            audioBytes: loaded.bytes,
            volume: 0.96,
          );
        } else {
          _speakFallbackTts(factionSpec, chosenPhrase);
        }
      });
      return;
    }

    _speakFallbackTts(factionSpec, chosenPhrase);
  }

  void _speakFallbackTts(FactionSpec factionSpec, String phrasePtBr) {
    final sig = _heroSignatureCache[factionSpec.id];
    if (sig != null) {
      playPlatformTone(
        wavDataUri: sig.dataUri,
        wavBytes: sig.bytes,
        heavy: true,
      );
    }

    final ttsPhrase = phrasePtBr.replaceAll(' — ', ', ');
    speakPlatformPtBr(
      text: ttsPhrase,
      pitch: factionSpec.voicePitch,
      rate: factionSpec.voiceRate,
    );
  }

  /// Starts the continuous atmospheric sci-fi background music while a match is ongoing on the map.
  void startBattleMusic() {
    _musicActive = true;
    if (_muted) return;
    _ensureAndStartMusic();
  }

  /// Stops the battle background music cleanly when pausing or leaving the map.
  void stopBattleMusic() {
    _musicActive = false;
    stopPlatformLoopMusic();
  }

  void _ensureAndStartMusic() {
    _cachedBattleMusic ??= _buildTerraVeinBattleMusicLoop();
    startPlatformLoopMusic(
      wavDataUri: _cachedBattleMusic!.dataUri,
      wavBytes: _cachedBattleMusic!.bytes,
    );
  }

  static _EncodedWav _buildMultiSegmentWav({
    required List<(double, double, int, double)> segments,
  }) {
    const sampleRate = 11025;
    var totalSamples = 0;
    final segSampleCounts = <int>[];
    for (final s in segments) {
      final n = ((sampleRate * s.$3) / 1000).round();
      segSampleCounts.add(n);
      totalSamples += n;
    }

    final dataSize = totalSamples * 2;
    final buffer = ByteData(44 + dataSize);
    _writeWavHeader(buffer, sampleRate: sampleRate, dataSize: dataSize);

    var phase = 0.0;
    var lfsr = 0xACE1;
    var outIdx = 0;

    for (var segIdx = 0; segIdx < segments.length; segIdx++) {
      final (startHz, endHz, _, noiseMix) = segments[segIdx];
      final count = segSampleCounts[segIdx];
      for (var i = 0; i < count; i++) {
        if (startHz <= 0 && endHz <= 0) {
          buffer.setInt16(44 + outIdx * 2, 0, Endian.little);
          outIdx++;
          continue;
        }
        final t = count > 1 ? i / count : 0.0;
        final attack = t < 0.08 ? (t / 0.08) : 1.0;
        final release = (1.0 - t * 0.85).clamp(0.0, 1.0);
        final envelope = attack * release;
        final freq = startHz + (endHz - startHz) * t;
        phase += (2.0 * math.pi * freq) / sampleRate;
        var sample = math.sin(phase) * 0.78 + math.sin(phase * 2.0) * 0.22;
        if (noiseMix > 0) {
          lfsr = (lfsr >> 1) ^ (-(lfsr & 1) & 0xB400);
          final noise = ((lfsr & 0xFFFF) / 32768.0) - 1.0;
          sample = sample * (1.0 - noiseMix) + noise * noiseMix;
        }
        final pcm = (sample * envelope * 18500).round().clamp(-32767, 32767);
        buffer.setInt16(44 + outIdx * 2, pcm, Endian.little);
        outIdx++;
      }
    }

    final bytes = buffer.buffer.asUint8List();
    return _EncodedWav(bytes, 'data:audio/wav;base64,${base64Encode(bytes)}');
  }

  /// Synthesizes a 16-second (8-bar at 120 BPM) seamless looping polyphonic soundtrack
  /// ("Pulse of Earth 3021"): D-Dorian sub-bass, celestial fifths pad, crystalline TerraVein
  /// arpeggio, and subtle tactical percussion.
  static _EncodedWav _buildTerraVeinBattleMusicLoop() {
    const sampleRate = 11025;
    const durationSec = 16.0; // 32 quarter-note beats at 120 BPM (0.5s/beat)
    final numSamples = (sampleRate * durationSec).round();
    final dataSize = numSamples * 2;
    final buffer = ByteData(44 + dataSize);
    _writeWavHeader(buffer, sampleRate: sampleRate, dataSize: dataSize);

    // 4-chord progression (each 2 bars = 4.0 seconds): Dm9 -> Fmaj7 -> Cmaj9 -> Gm7/A
    const bassRoots = <double>[73.42, 87.31, 65.41, 98.00]; // D2, F2, C2, G2
    const padNotesA = <double>[293.66, 349.23, 261.63, 293.66]; // D4, F4, C4, D4
    const padNotesB = <double>[440.00, 523.25, 392.00, 440.00]; // A4, C5, G4, A4
    const arpScale = <double>[
      587.33, // D5
      659.25, // E5
      698.46, // F5
      880.00, // A5
      783.99, // G5
      698.46, // F5
      659.25, // E5
      523.25, // C5
    ];

    var lfsr = 0xBEEF;
    for (var i = 0; i < numSamples; i++) {
      final sec = i / sampleRate;
      final chordIdx = ((sec / 4.0).floor()) % 4;

      // 1. Driving 8th-note RTS Sub-Bass (0.25s step)
      final eighthPos = (sec / 0.25);
      final eighthFrac = eighthPos - eighthPos.floorToDouble();
      final bassEnv = (1.0 - eighthFrac * 0.78) *
          (eighthFrac < 0.04 ? eighthFrac / 0.04 : 1.0);
      final bassFreq =
          bassRoots[chordIdx] * ((eighthPos.floor() % 4 == 3) ? 1.5 : 1.0);
      final bass = math.sin(2.0 * math.pi * bassFreq * sec) * 0.36 * bassEnv;

      // 2. Warm Breathing Atmospheric Pad
      final lfo = 0.72 + 0.28 * math.sin(2.0 * math.pi * 0.25 * sec);
      final pad = (math.sin(2.0 * math.pi * padNotesA[chordIdx] * sec) +
              math.sin(2.0 * math.pi * padNotesB[chordIdx] * sec) * 0.75) *
          0.16 *
          lfo;

      // 3. Crystalline TerraVein 16th-note Arpeggio (0.125s step)
      final sixteenthIdx = (sec / 0.125).floor();
      final sixteenthFrac = (sec / 0.125) - sixteenthIdx;
      final arpEnv = math.exp(-sixteenthFrac * 4.2) *
          (sixteenthFrac < 0.03 ? sixteenthFrac / 0.03 : 1.0);
      final arpFreq = arpScale[(sixteenthIdx + chordIdx * 2) % arpScale.length];
      final arp = math.sin(2.0 * math.pi * arpFreq * sec) * 0.17 * arpEnv;

      // 4. Subtle Tactical Kick & Shimmer Hat
      final beatPos = sec / 0.5;
      final beatFrac = beatPos - beatPos.floorToDouble();
      var perc = 0.0;
      if (beatFrac < 0.09) {
        final kT = beatFrac / 0.09;
        final kFreq = 115.0 * (1.0 - kT * 0.65);
        perc += math.sin(2.0 * math.pi * kFreq * beatFrac) * (1.0 - kT) * 0.24;
      }
      if (eighthPos.floor().isOdd && eighthFrac < 0.035) {
        lfsr = (lfsr >> 1) ^ (-(lfsr & 1) & 0xB400);
        final n = ((lfsr & 0xFFFF) / 32768.0) - 1.0;
        perc += n * (1.0 - eighthFrac / 0.035) * 0.07;
      }

      // Smooth 40ms boundary cross-fade so loop wraps with zero clicks
      var masterEnv = 1.0;
      if (sec < 0.04) {
        masterEnv = sec / 0.04;
      } else if (sec > durationSec - 0.04) {
        masterEnv = (durationSec - sec) / 0.04;
      }

      final mix = (bass + pad + arp + perc) * masterEnv;
      final pcm = (mix * 21000).round().clamp(-32767, 32767);
      buffer.setInt16(44 + i * 2, pcm, Endian.little);
    }

    final bytes = buffer.buffer.asUint8List();
    return _EncodedWav(bytes, 'data:audio/wav;base64,${base64Encode(bytes)}');
  }

  static void _writeWavHeader(
    ByteData buffer, {
    required int sampleRate,
    required int dataSize,
  }) {
    void writeAscii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little); // PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);
  }
}
