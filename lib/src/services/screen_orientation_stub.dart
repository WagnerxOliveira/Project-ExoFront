import 'package:flutter/foundation.dart';

final ValueNotifier<bool> platformIsFullscreenNotifier = ValueNotifier<bool>(false);

void platformInitFullscreenListener() {}

bool platformSupportsFullscreen() => false;

Future<void> platformToggleFullscreen() async {}

Future<void> platformEnforceLandscape() async {}

Future<void> platformEnterLandscapeFromUserGesture() async {}
