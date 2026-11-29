import 'screen_orientation_backend.dart';

/// Orchestrates automatic horizontal (Landscape) screen rotation and immersive fullscreen
/// across Android (`sensorLandscape` + `immersiveSticky`), iOS, PWA, and Mobile Web browsers.
class ScreenOrientationService {
  ScreenOrientationService._();

  static final ScreenOrientationService instance = ScreenOrientationService._();

  /// Called at app startup and whenever the app resumes to foreground.
  Future<void> enforceLandscapeGameMode() async {
    await platformEnforceLandscape();
  }

  /// Called synchronously inside user tap handlers when launching a battle so
  /// Mobile Web browsers receive the user-activation token required for Fullscreen + Orientation Lock.
  void enterBattleLandscapeFromGesture() {
    platformEnterLandscapeFromUserGesture();
  }
}
