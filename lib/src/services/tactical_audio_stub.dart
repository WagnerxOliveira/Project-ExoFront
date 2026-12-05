import 'dart:typed_data';

void playPlatformTone({
  required String wavDataUri,
  required Uint8List wavBytes,
  required bool heavy,
}) {}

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
