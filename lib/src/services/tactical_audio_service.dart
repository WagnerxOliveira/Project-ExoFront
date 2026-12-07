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

class HeroVoiceTransmission {
  final FactionId faction;
  final String heroName;
  final String phrasePtBr;
  final int timestampMs;

  const HeroVoiceTransmission({
    required this.faction,
    required this.heroName,
    required this.phrasePtBr,
    required this.timestampMs,
  });
}

class _EncodedWav {
  final Uint8List bytes;
  final String dataUri;

  const _EncodedWav(this.bytes, this.dataUri);
}

/// Cross-platform Procedural 16-bit PCM WAV Synthesizer, Portuguese (`pt-BR`) Hero Voice Engine,
/// Adaptive Battle Music Sequencer, and Distinct Combat Alert System for TERRAVEIN: SOVEREIGNS OF 3021.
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
    } else if (_musicActive) {
      _ensureAndStartMusic();
    }
  }

  final ValueNotifier<HeroVoiceTransmission?> voiceNotifier =
      ValueNotifier<HeroVoiceTransmission?>(null);

  /// Bundled studio-mastered Portuguese (`pt-BR`) Sovereign voice assets (`O(1)` lookup).
  static const Map<FactionId, String> studioVoiceAssetPaths =
      <FactionId, String>{
    FactionId.solarHuman: 'assets/audio/voices/aurelio_vance_battle_cry.mp3',
  };

  static final List<_EncodedWav?> _studioVoiceCache =
      List<_EncodedWav?>.filled(FactionId.values.length, null, growable: false);
  static Future<void>? _studioVoicesLoadFuture;

  static final Map<TacticalSfx, _EncodedWav> _wavCache = <TacticalSfx, _EncodedWav>{};
  static final Map<FactionId, _EncodedWav> _heroSignatureCache =
      <FactionId, _EncodedWav>{};
  static bool _staticCachesBuilt = false;
  final Map<TacticalSfx, int> _lastPlayedMs = <TacticalSfx, int>{};
  int _lastHeroVoiceMs = 0;

  static _EncodedWav? _cachedBattleMusic;

  TacticalAudioService() {
    ensureStudioVoicesLoaded();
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

    // 6 Unique Sovereign Sonic Signatures accompanying each Hero's Portuguese war cry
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
  }

  void play(TacticalSfx sfx) {
    if (_muted) return;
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

  /// Returns `true` in `O(1)` when a studio-mastered voice clip is cached for [faction].
  bool hasStudioVoiceLoaded(FactionId faction) =>
      _studioVoiceCache[faction.index] != null;

  /// Preloads all bundled studio-mastered Sovereign voice clips into the `O(1)` static cache.
  /// Idempotent and non-blocking; safe in headless unit tests.
  Future<void> ensureStudioVoicesLoaded() {
    return _studioVoicesLoadFuture ??= _loadAllStudioVoices();
  }

  static Future<void> _loadAllStudioVoices() async {
    for (final entry in studioVoiceAssetPaths.entries) {
      final idx = entry.key.index;
      if (_studioVoiceCache[idx] != null) continue;
      try {
        final data = await rootBundle.load(entry.value);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        if (bytes.isEmpty) continue;
        final uri = 'data:audio/mpeg;base64,${base64Encode(bytes)}';
        _studioVoiceCache[idx] = _EncodedWav(bytes, uri);
      } on Object {
        // Fallback to platform TTS if bundle is unavailable in isolated unit tests
      }
    }
  }

  /// Speaks the unique Portuguese (`pt-BR`) battle cry of one of the 6 Main Playable Characters!
  /// Uses studio-mastered Helioprisma audio in `O(1)` whenever available, with seamless TTS fallback.
  void speakHeroBattleCry(
    FactionSpec factionSpec, {
    required String heroName,
    bool bypassCooldown = false,
  }) {
    if (factionSpec.battleCryPtBr.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!bypassCooldown && now - _lastHeroVoiceMs < 9000) {
      return;
    }
    _lastHeroVoiceMs = now;

    voiceNotifier.value = HeroVoiceTransmission(
      faction: factionSpec.id,
      heroName: heroName,
      phrasePtBr: factionSpec.battleCryPtBr,
      timestampMs: now,
    );

    if (_muted) return;

    final studioVoice = _studioVoiceCache[factionSpec.id.index];
    if (studioVoice != null) {
      playPlatformVoiceClip(
        dataUri: studioVoice.dataUri,
        audioBytes: studioVoice.bytes,
        volume: 0.96,
      );
      return;
    }

    if (studioVoiceAssetPaths.containsKey(factionSpec.id)) {
      ensureStudioVoicesLoaded().then((_) {
        if (_muted || _lastHeroVoiceMs != now) return;
        final loaded = _studioVoiceCache[factionSpec.id.index];
        if (loaded != null) {
          playPlatformVoiceClip(
            dataUri: loaded.dataUri,
            audioBytes: loaded.bytes,
            volume: 0.96,
          );
        } else {
          _speakFallbackTts(factionSpec);
        }
      });
      return;
    }

    _speakFallbackTts(factionSpec);
  }

  void _speakFallbackTts(FactionSpec factionSpec) {
    final sig = _heroSignatureCache[factionSpec.id];
    if (sig != null) {
      playPlatformTone(
        wavDataUri: sig.dataUri,
        wavBytes: sig.bytes,
        heavy: true,
      );
    }

    final ttsPhrase = factionSpec.battleCryPtBr.replaceAll(' — ', ', ');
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
      final bassEnv = (1.0 - eighthFrac * 0.78) * (eighthFrac < 0.04 ? eighthFrac / 0.04 : 1.0);
      final bassFreq = bassRoots[chordIdx] * ((eighthPos.floor() % 4 == 3) ? 1.5 : 1.0);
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
