import 'dart:js_interop';

@JS('Audio')
extension type _JsAudio._(JSObject _) implements JSObject {
  external factory _JsAudio(JSString src);
  external set volume(JSNumber value);
  external JSPromise<JSAny?> play();
}

void playPlatformTone(String wavDataUri, {required bool heavy}) {
  try {
    final audio = _JsAudio(wavDataUri.toJS);
    audio.volume = (heavy ? 0.34 : 0.20).toJS;
    audio.play();
  } on Object {
    // Ignore browser autoplay restrictions before first gesture
  }
}
