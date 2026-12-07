import 'package:flutter/foundation.dart';

import 'screen_orientation_backend.dart';

/// Orchestrates automatic horizontal (Landscape) screen rotation and reactive native Fullscreen
/// across Web browsers (Desktop + Mobile Web), Android (`sensorLandscape` + `immersiveSticky`),
/// iOS, and PWA standalone installs.
class ScreenOrientationService {
  ScreenOrientationService._();

  static final ScreenOrientationService instance = ScreenOrientationService._();

  /// Optional test hook allowing headless Flutter widget tests to exercise Fullscreen UI controls.
  @visibleForTesting
  bool? debugOverrideSupportsFullscreen;

  /// Reactive `O(1)` notifier updated instantaneously on `fullscreenchange` / `webkitfullscreenchange`.
  ValueNotifier<bool> get isFullscreenNotifier => platformIsFullscreenNotifier;

  bool get isFullscreen => platformIsFullscreenNotifier.value;

  /// Returns `true` when the active platform/browser exposes native Fullscreen API (`fullscreenEnabled`).
  bool get supportsFullscreen =>
      debugOverrideSupportsFullscreen ?? (kIsWeb && platformSupportsFullscreen());

  /// Called at app startup and whenever the app resumes to foreground.
  Future<void> enforceLandscapeGameMode() async {
    platformInitFullscreenListener();
    await platformEnforceLandscape();
  }

  /// Called synchronously inside user tap handlers when launching a battle so
  /// Mobile Web browsers receive the user-activation token required for Fullscreen + Orientation Lock.
  void enterBattleLandscapeFromGesture() {
    platformEnterLandscapeFromUserGesture();
  }

  /// Toggles native browser Fullscreen inside a user gesture or keyboard shortcut (`F11` / `Alt+Enter`).
  /// Silently degrades on browsers without Fullscreen API (e.g. iOS Safari tab).
  Future<void> toggleFullscreen() async {
    if (debugOverrideSupportsFullscreen == true && !platformSupportsFullscreen()) {
      platformIsFullscreenNotifier.value = !platformIsFullscreenNotifier.value;
      return;
    }
    await platformToggleFullscreen();
  }
}
