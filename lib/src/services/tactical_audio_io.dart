import 'dart:io';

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
