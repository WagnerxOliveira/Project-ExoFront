import 'dart:typed_data';

void playPlatformTone({
  required String wavDataUri,
  required Uint8List wavBytes,
  required bool heavy,
  double? volume,
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {}

void playPlatformAssetSfx({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.72,
  String mimeType = 'audio/mpeg',
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {}

void updatePlatformBattleAmbience({
  required String wavDataUri,
  required Uint8List wavBytes,
  required double volume,
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {}

void stopPlatformBattleAmbience() {}

void stopAllPlatformSfx() {}

void playPlatformVoiceClip({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.96,
}) {}

void stopPlatformVoiceClip() {}

void speakPlatformPtBr({
  required String text,
  required double pitch,
  required double rate,
}) {}

void startPlatformLoopMusic({
  required String wavDataUri,
  required Uint8List wavBytes,
}) {}

void stopPlatformLoopMusic() {}

void preloadPlatformHelionovaAudio({
  required String fullDataUri,
  required Uint8List fullBytes,
  required String subDataUri,
  required Uint8List subBytes,
}) {}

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
}) {}

void updatePlatformHelionovaVoice({
  required int slot,
  required double gainLinear,
  required double lpfCutoffHz,
  required double lowShelfDb,
  required double subMix,
  required double subRate,
  required double pan,
}) {}

void stopAllPlatformHelionovaVoices() {}
