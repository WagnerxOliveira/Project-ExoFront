import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'tactical_audio_backend.dart';

enum TacticalSfx {
  orderAck,
  weaponShot,
  explosion,
  abilityNova,
  structureComplete,
  victory,
  defeat,
}

/// Procedural 16-bit PCM WAV synthesizer + tactile haptic feedback service.
/// Zero external binary assets required; rate-limited to prevent audio clipping in large battles.
class TacticalAudioService {
  bool muted = false;
  final Map<TacticalSfx, String> _wavCache = <TacticalSfx, String>{};
  final Map<TacticalSfx, int> _lastPlayedMs = <TacticalSfx, int>{};

  TacticalAudioService() {
    _wavCache[TacticalSfx.orderAck] = _buildToneDataUri(
      startHz: 660,
      endHz: 920,
      durationMs: 75,
      noiseMix: 0.0,
    );
    _wavCache[TacticalSfx.weaponShot] = _buildToneDataUri(
      startHz: 520,
      endHz: 150,
      durationMs: 65,
      noiseMix: 0.25,
    );
    _wavCache[TacticalSfx.explosion] = _buildToneDataUri(
      startHz: 170,
      endHz: 48,
      durationMs: 190,
      noiseMix: 0.55,
    );
    _wavCache[TacticalSfx.abilityNova] = _buildToneDataUri(
      startHz: 320,
      endHz: 1180,
      durationMs: 240,
      noiseMix: 0.12,
    );
    _wavCache[TacticalSfx.structureComplete] = _buildToneDataUri(
      startHz: 440,
      endHz: 880,
      durationMs: 160,
      noiseMix: 0.0,
    );
    _wavCache[TacticalSfx.victory] = _buildToneDataUri(
      startHz: 523,
      endHz: 1046,
      durationMs: 320,
      noiseMix: 0.0,
    );
    _wavCache[TacticalSfx.defeat] = _buildToneDataUri(
      startHz: 340,
      endHz: 130,
      durationMs: 320,
      noiseMix: 0.15,
    );
  }

  void play(TacticalSfx sfx) {
    if (muted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final minGapMs = sfx == TacticalSfx.weaponShot ? 130 : 75;
    final prev = _lastPlayedMs[sfx] ?? 0;
    if (now - prev < minGapMs) return;
    _lastPlayedMs[sfx] = now;

    final uri = _wavCache[sfx];
    if (uri == null) return;
    final heavy = sfx == TacticalSfx.explosion ||
        sfx == TacticalSfx.abilityNova ||
        sfx == TacticalSfx.victory ||
        sfx == TacticalSfx.defeat;
    playPlatformTone(uri, heavy: heavy);
  }

  static String _buildToneDataUri({
    required double startHz,
    required double endHz,
    required int durationMs,
    required double noiseMix,
  }) {
    const sampleRate = 11025;
    final numSamples = ((sampleRate * durationMs) / 1000).round();
    final dataSize = numSamples * 2;
    final buffer = ByteData(44 + dataSize);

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

    var phase = 0.0;
    var lfsr = 0xACE1;
    for (var i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final envelope = (1.0 - t) * (t < 0.08 ? (t / 0.08) : 1.0);
      final freq = startHz + (endHz - startHz) * t;
      phase += (2.0 * math.pi * freq) / sampleRate;
      var sample = math.sin(phase);
      if (noiseMix > 0) {
        lfsr = (lfsr >> 1) ^ (-(lfsr & 1) & 0xB400);
        final noise = ((lfsr & 0xFFFF) / 32768.0) - 1.0;
        sample = sample * (1.0 - noiseMix) + noise * noiseMix;
      }
      final pcm = (sample * envelope * 18000).round().clamp(-32767, 32767);
      buffer.setInt16(44 + i * 2, pcm, Endian.little);
    }

    final b64 = base64Encode(buffer.buffer.asUint8List());
    return 'data:audio/wav;base64,$b64';
  }
}
