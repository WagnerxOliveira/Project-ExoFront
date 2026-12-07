import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

@JS('navigator.maxTouchPoints')
external int get _maxTouchPoints;

@JS('window.innerWidth')
external int get _innerWidth;

@JS('window.innerHeight')
external int get _innerHeight;

@JS()
extension type _JsElement._(JSObject _) implements JSObject {
  @JS('requestFullscreen')
  external JSFunction? get requestFullscreenFn;
  @JS('webkitRequestFullscreen')
  external JSFunction? get webkitRequestFullscreenFn;
  external JSPromise<JSAny?>? requestFullscreen();
  external JSPromise<JSAny?>? webkitRequestFullscreen();
}

@JS()
extension type _JsDocument._(JSObject _) implements JSObject {
  external JSObject? get fullscreenElement;
  external JSObject? get webkitFullscreenElement;
  external bool? get fullscreenEnabled;
  external bool? get webkitFullscreenEnabled;
  external _JsElement? get documentElement;
  @JS('exitFullscreen')
  external JSFunction? get exitFullscreenFn;
  @JS('webkitExitFullscreen')
  external JSFunction? get webkitExitFullscreenFn;
  external JSPromise<JSAny?>? exitFullscreen();
  external JSPromise<JSAny?>? webkitExitFullscreen();
  external void addEventListener(JSString type, JSFunction listener);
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

final ValueNotifier<bool> platformIsFullscreenNotifier = ValueNotifier<bool>(false);
bool _listenerRegistered = false;

bool _readIsFullscreen() {
  try {
    return _document.fullscreenElement != null ||
        _document.webkitFullscreenElement != null;
  } on Object {
    return false;
  }
}

void _syncFullscreenState() {
  final active = _readIsFullscreen();
  if (platformIsFullscreenNotifier.value != active) {
    platformIsFullscreenNotifier.value = active;
  }
}

void platformInitFullscreenListener() {
  if (_listenerRegistered) return;
  _listenerRegistered = true;
  _syncFullscreenState();
  try {
    final cb = ((JSAny? _) {
      _syncFullscreenState();
    }).toJS;
    _document.addEventListener('fullscreenchange'.toJS, cb);
    _document.addEventListener('webkitfullscreenchange'.toJS, cb);
  } on Object {
    // Ignore in restricted webviews
  }
}

bool platformSupportsFullscreen() {
  try {
    return (_document.fullscreenEnabled ?? false) ||
        (_document.webkitFullscreenEnabled ?? false);
  } on Object {
    return false;
  }
}

bool get _isMobileTouchBrowser {
  try {
    return _maxTouchPoints > 0 && math.min(_innerWidth, _innerHeight) < 920;
  } on Object {
    return false;
  }
}

Future<void> _requestElementFullscreen(_JsElement root) async {
  if (root.requestFullscreenFn != null) {
    final p = root.requestFullscreen();
    if (p != null) await p.toDart;
  } else if (root.webkitRequestFullscreenFn != null) {
    final wp = root.webkitRequestFullscreen();
    if (wp != null) await wp.toDart;
  }
}

Future<void> _exitDocumentFullscreen() async {
  if (_document.exitFullscreenFn != null) {
    final p = _document.exitFullscreen();
    if (p != null) await p.toDart;
  } else if (_document.webkitExitFullscreenFn != null) {
    final wp = _document.webkitExitFullscreen();
    if (wp != null) await wp.toDart;
  }
}

Future<void> platformToggleFullscreen() async {
  platformInitFullscreenListener();
  if (_readIsFullscreen()) {
    try {
      await _exitDocumentFullscreen();
    } on Object {
      // Silently ignore browser policy rejection
    }
  } else {
    try {
      final root = _document.documentElement;
      if (root != null) {
        await _requestElementFullscreen(root);
      }
    } on Object {
      // Silently ignore browser policy rejection
    }
  }
  _syncFullscreenState();
}

Future<void> platformEnforceLandscape() async {
  platformInitFullscreenListener();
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
  platformInitFullscreenListener();
  if (!_isMobileTouchBrowser) return;
  try {
    if (!_readIsFullscreen()) {
      final root = _document.documentElement;
      if (root != null) {
        await _requestElementFullscreen(root);
      }
    }
  } on Object {
    // Ignore on browsers without Fullscreen API (e.g. iOS Safari tab)
  }
  _syncFullscreenState();

  try {
    final orient = _screen.orientation;
    if (orient != null) {
      await orient.lock('landscape'.toJS).toDart;
    }
  } on Object {
    // Fallback handled visually by Mobile Portrait Guard overlay in BattleScreen
  }
}
