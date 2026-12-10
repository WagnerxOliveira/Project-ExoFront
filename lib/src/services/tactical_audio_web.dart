import 'dart:js_interop';
import 'dart:typed_data';

@JS('Audio')
extension type _JsAudio._(JSObject _) implements JSObject {
  external factory _JsAudio(JSString src);
  external set volume(JSNumber value);
  external set loop(JSBoolean value);
  external set currentTime(JSNumber value);
  external JSPromise<JSAny?> play();
  external void pause();
}

@JS('SpeechSynthesisUtterance')
extension type _JsUtterance._(JSObject _) implements JSObject {
  external factory _JsUtterance(JSString text);
  external set lang(JSString value);
  external set pitch(JSNumber value);
  external set rate(JSNumber value);
  external set volume(JSNumber value);
  external set voice(JSObject? value);
}

@JS('speechSynthesis')
external _JsSpeechSynthesis? get _speechSynthesis;

extension type _JsSpeechSynthesis._(JSObject _) implements JSObject {
  external void cancel();
  external void speak(_JsUtterance utterance);
  external JSArray<_JsVoice> getVoices();
}

extension type _JsVoice._(JSObject _) implements JSObject {
  external String get lang;
  external String get name;
}

_JsAudio? _bgmAudio;
String? _pendingBgmUri;
bool _bgmShouldBePlaying = false;

/// Pre-allocated `O(1)` studio voice channel cache (avoids DOM reallocation and prevents overlap).
final Map<String, _JsAudio> _voiceClipCache = <String, _JsAudio>{};
_JsAudio? _activeVoiceClip;

/// Pre-allocated `O(1)` ring pool (`4` channels per WAV Data URI) to eliminate DOM `new Audio()`
/// allocation & decode jank during intense RTS firefights in WebAssembly browsers.
const int _sfxPoolChannels = 6;
final Map<String, List<_JsAudio>> _sfxRingPool = <String, List<_JsAudio>>{};
final Map<String, int> _sfxRingCursor = <String, int>{};

void playPlatformTone({
  required String wavDataUri,
  required Uint8List wavBytes,
  required bool heavy,
}) {
  playPlatformAssetSfx(
    dataUri: wavDataUri,
    audioBytes: wavBytes,
    volume: heavy ? 0.36 : 0.22,
    mimeType: 'audio/wav',
  );
}

void playPlatformAssetSfx({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.72,
  String mimeType = 'audio/mpeg',
}) {
  // Opportunistically resume background music if browser blocked initial autoplay before gesture
  if (_bgmShouldBePlaying && _bgmAudio == null && _pendingBgmUri != null) {
    startPlatformLoopMusic(wavDataUri: _pendingBgmUri!, wavBytes: audioBytes);
  }
  try {
    var pool = _sfxRingPool[dataUri];
    if (pool == null) {
      pool = List<_JsAudio>.generate(
        _sfxPoolChannels,
        (_) => _JsAudio(dataUri.toJS),
        growable: false,
      );
      _sfxRingPool[dataUri] = pool;
      _sfxRingCursor[dataUri] = 0;
    }
    final cursor = _sfxRingCursor[dataUri] ?? 0;
    _sfxRingCursor[dataUri] = (cursor + 1) % _sfxPoolChannels;
    final audio = pool[cursor];
    audio.currentTime = 0.0.toJS;
    audio.volume = volume.clamp(0.0, 1.0).toJS;
    audio.play();
  } on Object {
    // Ignore browser autoplay restrictions before first gesture
  }
}

/// Immediately halts and rewinds every pooled Web SFX channel (prevents any lingering/looping sound at match end).
void stopAllPlatformSfx() {
  try {
    for (final pool in _sfxRingPool.values) {
      for (var i = 0; i < pool.length; i++) {
        try {
          pool[i].pause();
          pool[i].currentTime = 0.0.toJS;
        } on Object {
          // Ignore individual media element stop errors
        }
      }
    }
  } on Object {
    // Ignore
  }
}

void playPlatformVoiceClip({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.96,
}) {
  try {
    _speechSynthesis?.cancel();
    if (_activeVoiceClip != null) {
      _activeVoiceClip!.pause();
      _activeVoiceClip!.currentTime = 0.0.toJS;
    }
    var audio = _voiceClipCache[dataUri];
    if (audio == null) {
      audio = _JsAudio(dataUri.toJS);
      _voiceClipCache[dataUri] = audio;
    }
    _activeVoiceClip = audio;
    audio.currentTime = 0.0.toJS;
    audio.volume = volume.clamp(0.0, 1.0).toJS;
    audio.play();
  } on Object {
    // Ignore browser autoplay restrictions before first gesture
  }
}

void stopPlatformVoiceClip() {
  try {
    _speechSynthesis?.cancel();
    if (_activeVoiceClip != null) {
      _activeVoiceClip!.pause();
      _activeVoiceClip!.currentTime = 0.0.toJS;
      _activeVoiceClip = null;
    }
  } on Object {
    _activeVoiceClip = null;
  }
}

void speakPlatformPtBr({
  required String text,
  required double pitch,
  required double rate,
}) {
  try {
    if (_activeVoiceClip != null) {
      _activeVoiceClip!.pause();
      _activeVoiceClip!.currentTime = 0.0.toJS;
      _activeVoiceClip = null;
    }
    final synth = _speechSynthesis;
    if (synth == null) return;
    synth.cancel();
    final u = _JsUtterance(text.toJS);
    u.lang = 'pt-BR'.toJS;
    u.pitch = pitch.clamp(0.5, 1.8).toJS;
    u.rate = rate.clamp(0.75, 1.35).toJS;
    u.volume = 0.95.toJS;

    final voices = synth.getVoices().toDart;
    _JsVoice? chosen;
    for (final v in voices) {
      final l = v.lang.toLowerCase();
      if (l.startsWith('pt-br')) {
        chosen = v;
        break;
      }
      if (chosen == null && l.startsWith('pt')) {
        chosen = v;
      }
    }
    if (chosen != null) {
      u.voice = chosen;
    }
    synth.speak(u);
  } on Object {
    // Ignore if browser SpeechSynthesis is unavailable
  }
}

void startPlatformLoopMusic({
  required String wavDataUri,
  required Uint8List wavBytes,
}) {
  _bgmShouldBePlaying = true;
  _pendingBgmUri = wavDataUri;
  try {
    _bgmAudio?.pause();
    final audio = _JsAudio(wavDataUri.toJS);
    audio.loop = true.toJS;
    audio.volume = 0.24.toJS;
    _bgmAudio = audio;
    audio.play();
  } on Object {
    // Will retry automatically on next user gesture
  }
}

void stopPlatformLoopMusic() {
  _bgmShouldBePlaying = false;
  try {
    _bgmAudio?.pause();
    if (_bgmAudio != null) {
      _bgmAudio!.currentTime = 0.0.toJS;
    }
    _bgmAudio = null;
  } on Object {
    _bgmAudio = null;
  }
}
