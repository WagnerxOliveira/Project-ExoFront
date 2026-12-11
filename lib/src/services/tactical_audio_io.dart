import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

bool get _isHeadlessTest => Platform.environment.containsKey('FLUTTER_TEST');

FlutterTts? _tts;
bool _ttsInitialized = false;
AudioPlayer? _bgmPlayer;
AudioPlayer? _voicePlayer;
AudioPlayer? _ambiencePlayer;
bool _ambiencePlaying = false;
double _lastAmbVol = -1.0;
double _lastAmbPan = 0.0;
final List<AudioPlayer> _sfxPool = <AudioPlayer>[];
int _sfxCursor = 0;
int _sfxGeneration = 0;

Future<void> _ensureTts() async {
  if (_isHeadlessTest || _ttsInitialized) return;
  _ttsInitialized = true;
  final instance = FlutterTts();
  _tts = instance;
  try {
    await instance.setLanguage('pt-BR');
    await instance.setVolume(0.95);
  } on Object {
    // Ignore on platforms without TTS voice engine installed
  }
}

void playPlatformTone({
  required String wavDataUri,
  required Uint8List wavBytes,
  required bool heavy,
  double? volume,
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {
  if (_isHeadlessTest) return;
  final vol = (volume ?? (heavy ? 0.36 : 0.22)).clamp(0.0, 1.0);
  if (heavy && vol >= 0.14) {
    HapticFeedback.mediumImpact();
  } else if (vol >= 0.10) {
    HapticFeedback.selectionClick();
  }
  playPlatformAssetSfx(
    dataUri: wavDataUri,
    audioBytes: wavBytes,
    volume: vol,
    mimeType: 'audio/wav',
    pan: pan,
    cutoffHz: cutoffHz,
  );
}

void playPlatformAssetSfx({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.72,
  String mimeType = 'audio/mpeg',
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {
  if (_isHeadlessTest) return;
  final gen = _sfxGeneration;
  final vol = volume.clamp(0.0, 1.0);
  if (vol <= 0.001) return;
  final bal = pan.clamp(-1.0, 1.0);
  try {
    if (_sfxPool.length < 6) {
      final p = AudioPlayer();
      _sfxPool.add(p);
      p.setReleaseMode(ReleaseMode.stop);
      p.setBalance(bal).catchError((_) {});
      p.play(BytesSource(audioBytes, mimeType: mimeType), volume: vol);
    } else {
      final p = _sfxPool[_sfxCursor % _sfxPool.length];
      _sfxCursor++;
      p.stop().then((_) {
        if (gen != _sfxGeneration) return;
        p.setReleaseMode(ReleaseMode.stop);
        p.setBalance(bal).catchError((_) {});
        p.play(BytesSource(audioBytes, mimeType: mimeType), volume: vol);
      });
    }
  } on Object {
    // Ignore native audio device errors
  }
}

void updatePlatformBattleAmbience({
  required String wavDataUri,
  required Uint8List wavBytes,
  required double volume,
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {
  if (_isHeadlessTest) return;
  final vol = volume.clamp(0.0, 1.0);
  final bal = pan.clamp(-1.0, 1.0);
  if (vol < 0.003) {
    if (_ambiencePlaying) {
      stopPlatformBattleAmbience();
    }
    return;
  }
  if (!_ambiencePlaying) {
    _ambiencePlaying = true;
    _lastAmbVol = vol;
    _lastAmbPan = bal;
    () async {
      try {
        final p = _ambiencePlayer ??= AudioPlayer();
        await p.setReleaseMode(ReleaseMode.loop);
        await p.setVolume(vol);
        p.setBalance(bal).catchError((_) {});
        await p.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
      } on Object {
        _ambiencePlaying = false;
      }
    }();
    return;
  }
  if ((vol - _lastAmbVol).abs() >= 0.015 || (bal - _lastAmbPan).abs() >= 0.08) {
    _lastAmbVol = vol;
    _lastAmbPan = bal;
    final p = _ambiencePlayer;
    if (p != null) {
      p.setVolume(vol).catchError((_) {});
      p.setBalance(bal).catchError((_) {});
    }
  }
}

void stopPlatformBattleAmbience() {
  _ambiencePlaying = false;
  _lastAmbVol = -1.0;
  if (_isHeadlessTest) return;
  try {
    _ambiencePlayer?.stop();
  } on Object {
    // Ignore
  }
}

void stopAllPlatformSfx() {
  _sfxGeneration++;
  stopPlatformBattleAmbience();
  stopAllPlatformHelionovaVoices();
  if (_isHeadlessTest) return;
  for (final p in _sfxPool) {
    try {
      p.stop();
    } on Object {
      // Ignore
    }
  }
}

void playPlatformVoiceClip({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.96,
}) {
  if (_isHeadlessTest) return;
  () async {
    try {
      await _tts?.stop();
      final player = _voicePlayer ??= AudioPlayer();
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.play(BytesSource(audioBytes, mimeType: 'audio/mpeg'));
    } on Object {
      // Ignore native audio device errors
    }
  }();
}

void stopPlatformVoiceClip() {
  if (_isHeadlessTest) return;
  try {
    _voicePlayer?.stop();
    _tts?.stop();
  } on Object {
    // Ignore
  }
}

void speakPlatformPtBr({
  required String text,
  required double pitch,
  required double rate,
}) {
  if (_isHeadlessTest) return;
  () async {
    try {
      await _voicePlayer?.stop();
      await _ensureTts();
      final t = _tts;
      if (t == null) return;
      await t.stop();
      await t.setLanguage('pt-BR');
      await t.setPitch(pitch.clamp(0.55, 1.75));
      await t.setSpeechRate((rate * 0.52).clamp(0.35, 0.75));
      await t.speak(text);
    } on Object {
      // Ignore TTS runtime errors
    }
  }();
}

void startPlatformLoopMusic({
  required String wavDataUri,
  required Uint8List wavBytes,
}) {
  if (_isHeadlessTest) return;
  () async {
    try {
      _bgmPlayer ??= AudioPlayer();
      await _bgmPlayer!.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer!.setVolume(0.24);
      await _bgmPlayer!.play(BytesSource(wavBytes));
    } on Object {
      // Ignore audio backend initialization errors
    }
  }();
}

void stopPlatformLoopMusic() {
  if (_isHeadlessTest) return;
  try {
    _bgmPlayer?.stop();
  } on Object {
    // Ignore
  }
}

class _NativeHelionovaVoice {
  AudioPlayer? fullPlayer;
  AudioPlayer? subPlayer;
  int generation = -1;
  double lastFullVol = -1.0;
  double lastSubVol = -1.0;
  double lastPan = -99.0;
  double lastSubRate = -1.0;
}

final List<_NativeHelionovaVoice?> _nativeHelionovaVoices =
    List<_NativeHelionovaVoice?>.filled(4, null);
int _helionovaGeneration = 0;

void preloadPlatformHelionovaAudio({
  required String fullDataUri,
  required Uint8List fullBytes,
  required String subDataUri,
  required Uint8List subBytes,
}) {
  // Decoded lazily via BytesSource upon detonation; nothing needed on native platforms.
}

void startPlatformHelionovaVoice({
  required int slot,
  required String fullDataUri,
  required Uint8List fullBytes,
  required String subDataUri,
  required Uint8List subBytes,
  required double gainLinear,
  required double lpfCutoffHz,
  required double lowShelfDb,
  required double subMix,
  required double subRate,
  required double pan,
}) {
  if (_isHeadlessTest) return;
  if (slot < 0 || slot >= _nativeHelionovaVoices.length) return;
  final gen = _helionovaGeneration;
  final m = subMix.clamp(0.0, 1.0);
  final angle = m * (math.pi * 0.5);
  final vol = gainLinear.clamp(0.0, 1.0);
  final fullVol = (vol * math.cos(angle)).clamp(0.0, 1.0);
  final subVol = (vol * math.sin(angle)).clamp(0.0, 1.0);
  final bal = pan.clamp(-1.0, 1.0);
  final rate = subRate.clamp(0.94, 1.00);

  final voice = _nativeHelionovaVoices[slot] ??= _NativeHelionovaVoice();
  voice.generation = gen;
  voice.lastFullVol = fullVol;
  voice.lastSubVol = subVol;
  voice.lastPan = bal;
  voice.lastSubRate = rate;

  () async {
    try {
      final fp = voice.fullPlayer ??= AudioPlayer();
      final sp = voice.subPlayer ??= AudioPlayer();
      await fp.stop();
      await sp.stop();
      if (gen != _helionovaGeneration || voice.generation != gen) return;
      await fp.setReleaseMode(ReleaseMode.stop);
      await sp.setReleaseMode(ReleaseMode.stop);
      await fp.setVolume(fullVol);
      await sp.setVolume(subVol);
      fp.setBalance(bal).catchError((_) {});
      sp.setBalance(bal).catchError((_) {});
      sp.setPlaybackRate(rate).catchError((_) {});
      // Launch both synchronized layers back-to-back without awaiting completion
      fp.play(BytesSource(fullBytes, mimeType: 'audio/mpeg'), volume: fullVol)
          .catchError((_) {});
      sp.play(BytesSource(subBytes, mimeType: 'audio/mpeg'), volume: subVol)
          .catchError((_) {});
    } on Object {
      // Ignore native audio device errors
    }
  }();
}

void updatePlatformHelionovaVoice({
  required int slot,
  required double gainLinear,
  required double lpfCutoffHz,
  required double lowShelfDb,
  required double subMix,
  required double subRate,
  required double pan,
}) {
  if (_isHeadlessTest) return;
  if (slot < 0 || slot >= _nativeHelionovaVoices.length) return;
  final voice = _nativeHelionovaVoices[slot];
  if (voice == null || voice.generation != _helionovaGeneration) return;

  final m = subMix.clamp(0.0, 1.0);
  final angle = m * (math.pi * 0.5);
  final vol = gainLinear.clamp(0.0, 1.0);
  final fullVol = (vol * math.cos(angle)).clamp(0.0, 1.0);
  final subVol = (vol * math.sin(angle)).clamp(0.0, 1.0);
  final bal = pan.clamp(-1.0, 1.0);
  final rate = subRate.clamp(0.94, 1.00);

  if ((fullVol - voice.lastFullVol).abs() >= 0.01 ||
      (subVol - voice.lastSubVol).abs() >= 0.01) {
    voice.lastFullVol = fullVol;
    voice.lastSubVol = subVol;
    voice.fullPlayer?.setVolume(fullVol).catchError((_) {});
    voice.subPlayer?.setVolume(subVol).catchError((_) {});
  }
  if ((bal - voice.lastPan).abs() >= 0.025) {
    voice.lastPan = bal;
    voice.fullPlayer?.setBalance(bal).catchError((_) {});
    voice.subPlayer?.setBalance(bal).catchError((_) {});
  }
  if ((rate - voice.lastSubRate).abs() >= 0.008) {
    voice.lastSubRate = rate;
    voice.subPlayer?.setPlaybackRate(rate).catchError((_) {});
  }
}

void stopAllPlatformHelionovaVoices() {
  _helionovaGeneration++;
  if (_isHeadlessTest) return;
  for (final v in _nativeHelionovaVoices) {
    if (v == null) continue;
    try {
      v.fullPlayer?.stop();
    } on Object {
      // Ignore
    }
    try {
      v.subPlayer?.stop();
    } on Object {
      // Ignore
    }
  }
}
