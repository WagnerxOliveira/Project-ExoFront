import 'dart:typed_data';

void playPlatformTone({
  required String wavDataUri,
  required Uint8List wavBytes,
  required bool heavy,
}) {}

void playPlatformAssetSfx({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.72,
  String mimeType = 'audio/mpeg',
}) {}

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
