import 'dart:js_interop';
import 'dart:math' as math;

@JS('navigator.maxTouchPoints')
external int get _maxTouchPoints;

@JS('window.innerWidth')
external int get _innerWidth;

@JS('window.innerHeight')
external int get _innerHeight;

@JS()
extension type _JsElement._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> requestFullscreen();
}

@JS()
extension type _JsDocument._(JSObject _) implements JSObject {
  external JSObject? get fullscreenElement;
  external _JsElement? get documentElement;
}

@JS()
extension type _JsScreenOrientation._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> lock(JSString orientation);
}

@JS()
extension type _JsScreen._(JSObject _) implements JSObject {
  external _JsScreenOrientation? get orientation;
}

@JS('document')
external _JsDocument get _document;

@JS('window.screen')
external _JsScreen get _screen;

bool get _isMobileTouchBrowser {
  try {
    return _maxTouchPoints > 0 && math.min(_innerWidth, _innerHeight) < 920;
  } on Object {
    return false;
  }
}

Future<void> platformEnforceLandscape() async {
  if (!_isMobileTouchBrowser) return;
  try {
    final orient = _screen.orientation;
    if (orient != null) {
      await orient.lock('landscape'.toJS).toDart;
    }
  } on Object {
    // Browser requires user gesture + fullscreen first; handled on match start gesture
  }
}

Future<void> platformEnterLandscapeFromUserGesture() async {
  if (!_isMobileTouchBrowser) return;
  try {
    if (_document.fullscreenElement == null) {
      final root = _document.documentElement;
      if (root != null) {
        await root.requestFullscreen().toDart;
      }
    }
  } on Object {
    // Ignore on browsers without Fullscreen API (e.g. iOS Safari tab)
  }

  try {
    final orient = _screen.orientation;
    if (orient != null) {
      await orient.lock('landscape'.toJS).toDart;
    }
  } on Object {
    // Fallback handled visually by Mobile Portrait Guard overlay in BattleScreen
  }
}
