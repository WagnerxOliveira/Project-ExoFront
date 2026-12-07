import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

final ValueNotifier<bool> platformIsFullscreenNotifier = ValueNotifier<bool>(false);

void platformInitFullscreenListener() {}

bool platformSupportsFullscreen() => false;

Future<void> platformToggleFullscreen() async {
  await platformEnforceLandscape();
}

Future<void> platformEnforceLandscape() async {
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      systemNavigationBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
}

Future<void> platformEnterLandscapeFromUserGesture() async {
  await platformEnforceLandscape();
}
