import 'package:flutter/services.dart';

void playPlatformTone(String wavDataUri, {required bool heavy}) {
  if (heavy) {
    HapticFeedback.mediumImpact();
  } else {
    HapticFeedback.selectionClick();
  }
}
