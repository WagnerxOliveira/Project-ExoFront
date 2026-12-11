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

@JS('AudioContext')
extension type _JsAudioContext._(JSObject _) implements JSObject {
  external factory _JsAudioContext();
  external String get state;
  external JSNumber get currentTime;
  external _JsAudioDestinationNode get destination;
  external JSPromise<JSAny?> resume();
  external JSPromise<_JsAudioBuffer> decodeAudioData(JSArrayBuffer audioData);
  external _JsAudioBufferSourceNode createBufferSource();
  external _JsBiquadFilterNode createBiquadFilter();
  external _JsStereoPannerNode createStereoPanner();
  external _JsGainNode createGain();
}

extension type _JsAudioParam._(JSObject _) implements JSObject {
  external set value(JSNumber val);
  external void setTargetAtTime(
    JSNumber target,
    JSNumber startTime,
    JSNumber timeConstant,
  );
}

extension type _JsAudioNode._(JSObject _) implements JSObject {
  external void connect(_JsAudioNode destination);
  external void disconnect();
}

extension type _JsAudioDestinationNode._(JSObject _) implements _JsAudioNode {}

extension type _JsAudioBuffer._(JSObject _) implements JSObject {}

extension type _JsAudioBufferSourceNode._(JSObject _) implements _JsAudioNode {
  external set buffer(_JsAudioBuffer? val);
  external set loop(JSBoolean val);
  external _JsAudioParam get playbackRate;
  external void start();
  external void stop();
}

extension type _JsBiquadFilterNode._(JSObject _) implements _JsAudioNode {
  external set type(JSString val);
  external _JsAudioParam get frequency;
  external _JsAudioParam get gain;
}

extension type _JsStereoPannerNode._(JSObject _) implements _JsAudioNode {
  external _JsAudioParam get pan;
}

extension type _JsGainNode._(JSObject _) implements _JsAudioNode {
  external _JsAudioParam get gain;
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

/// Pre-allocated `O(1)` ring pool (`6` channels per Data URI) fallback when Web Audio API is suspended.
const int _sfxPoolChannels = 6;
final Map<String, List<_JsAudio>> _sfxRingPool = <String, List<_JsAudio>>{};
final Map<String, int> _sfxRingCursor = <String, int>{};

/// Spatial 2.5D Web Audio DSP graph (`AudioContext` + `BiquadFilterNode` LPF + `StereoPannerNode`).
_JsAudioContext? _webAudioCtx;
final Map<String, _JsAudioBuffer> _decodedBuffers = <String, _JsAudioBuffer>{};
final Set<String> _decodingUris = <String>{};

_JsAudioBufferSourceNode? _ambSrcNode;
_JsBiquadFilterNode? _ambLpfNode;
_JsStereoPannerNode? _ambPanNode;
_JsGainNode? _ambGainNode;
_JsAudio? _ambFallbackAudio;

_JsAudioContext? _ensureWebAudioContext() {
  try {
    final ctx = _webAudioCtx ??= _JsAudioContext();
    if (ctx.state == 'suspended') {
      ctx.resume();
    }
    return ctx;
  } on Object {
    return null;
  }
}

void _scheduleBufferDecode(_JsAudioContext ctx, String key, Uint8List bytes) {
  if (_decodedBuffers.containsKey(key) || _decodingUris.contains(key)) return;
  _decodingUris.add(key);
  try {
    final freshCopy = Uint8List.fromList(bytes);
    ctx.decodeAudioData(freshCopy.buffer.toJS).toDart.then(
      (decoded) {
        _decodedBuffers[key] = decoded;
        _decodingUris.remove(key);
      },
      onError: (_) {
        _decodingUris.remove(key);
      },
    );
  } on Object {
    _decodingUris.remove(key);
  }
}

void playPlatformTone({
  required String wavDataUri,
  required Uint8List wavBytes,
  required bool heavy,
  double? volume,
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {
  playPlatformAssetSfx(
    dataUri: wavDataUri,
    audioBytes: wavBytes,
    volume: volume ?? (heavy ? 0.36 : 0.22),
    mimeType: 'audio/wav',
    pan: pan,
    cutoffHz: cutoffHz,
  );
}

void playPlatformAssetSfx({
  required String dataUri,
  required Uint8List audioBytes,
  double volume = 0.72,
  String mimeType = 'audio/mpeg',
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {
  final vol = volume.clamp(0.0, 1.0);
  if (vol <= 0.001) return;

  // Opportunistically resume background music if browser blocked initial autoplay before gesture
  if (_bgmShouldBePlaying && _bgmAudio == null && _pendingBgmUri != null) {
    startPlatformLoopMusic(wavDataUri: _pendingBgmUri!, wavBytes: audioBytes);
  }

  try {
    final ctx = _ensureWebAudioContext();
    if (ctx != null) {
      final cachedBuf = _decodedBuffers[dataUri];
      if (cachedBuf != null && ctx.state == 'running') {
        final src = ctx.createBufferSource();
        src.buffer = cachedBuf;
        final lpf = ctx.createBiquadFilter();
        lpf.type = 'lowpass'.toJS;
        lpf.frequency.value = cutoffHz.clamp(120.0, 20000.0).toJS;
        final panner = ctx.createStereoPanner();
        panner.pan.value = pan.clamp(-1.0, 1.0).toJS;
        final gainNode = ctx.createGain();
        gainNode.gain.value = vol.toJS;

        src.connect(lpf);
        lpf.connect(panner);
        panner.connect(gainNode);
        gainNode.connect(ctx.destination);
        src.start();
        return;
      }
      _scheduleBufferDecode(ctx, dataUri, audioBytes);
    }

    // Fallback DOM Audio ring pool while buffer decodes or before Web Audio unlocks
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
    audio.volume = vol.toJS;
    audio.play();
  } on Object {
    // Ignore browser autoplay restrictions before first gesture
  }
}

void updatePlatformBattleAmbience({
  required String wavDataUri,
  required Uint8List wavBytes,
  required double volume,
  double pan = 0.0,
  double cutoffHz = 20000.0,
}) {
  final vol = volume.clamp(0.0, 1.0);
  if (vol < 0.003) {
    stopPlatformBattleAmbience();
    return;
  }
  try {
    final ctx = _ensureWebAudioContext();
    if (ctx != null) {
      final ambBuf = _decodedBuffers[wavDataUri];
      if (ambBuf != null && ctx.state == 'running') {
        // Stop DOM fallback if transitioning cleanly to Web Audio DSP graph
        if (_ambFallbackAudio != null) {
          _ambFallbackAudio!.pause();
          _ambFallbackAudio!.currentTime = 0.0.toJS;
          _ambFallbackAudio = null;
        }
        if (_ambSrcNode == null) {
          final src = ctx.createBufferSource();
          src.buffer = ambBuf;
          src.loop = true.toJS;
          final lpf = ctx.createBiquadFilter();
          lpf.type = 'lowpass'.toJS;
          final panner = ctx.createStereoPanner();
          final gainNode = ctx.createGain();
          src.connect(lpf);
          lpf.connect(panner);
          panner.connect(gainNode);
          gainNode.connect(ctx.destination);
          _ambSrcNode = src;
          _ambLpfNode = lpf;
          _ambPanNode = panner;
          _ambGainNode = gainNode;
          src.start();
        }
        _ambLpfNode?.frequency.value = cutoffHz.clamp(120.0, 20000.0).toJS;
        _ambPanNode?.pan.value = pan.clamp(-1.0, 1.0).toJS;
        _ambGainNode?.gain.value = vol.toJS;
        return;
      }
      _scheduleBufferDecode(ctx, wavDataUri, wavBytes);
    }

    if (_ambFallbackAudio == null) {
      final a = _JsAudio(wavDataUri.toJS);
      a.loop = true.toJS;
      a.volume = vol.toJS;
      _ambFallbackAudio = a;
      a.play();
    } else {
      _ambFallbackAudio!.volume = vol.toJS;
    }
  } on Object {
    // Ignore browser autoplay restrictions before first gesture
  }
}

void stopPlatformBattleAmbience() {
  try {
    if (_ambSrcNode != null) {
      try {
        _ambSrcNode!.stop();
      } on Object {
        // Ignore already stopped
      }
      _ambSrcNode!.disconnect();
      _ambSrcNode = null;
    }
    _ambLpfNode?.disconnect();
    _ambPanNode?.disconnect();
    _ambGainNode?.disconnect();
    _ambLpfNode = null;
    _ambPanNode = null;
    _ambGainNode = null;
  } on Object {
    _ambSrcNode = null;
  }
  try {
    if (_ambFallbackAudio != null) {
      _ambFallbackAudio!.pause();
      _ambFallbackAudio!.currentTime = 0.0.toJS;
      _ambFallbackAudio = null;
    }
  } on Object {
    _ambFallbackAudio = null;
  }
}

/// Immediately halts and rewinds every pooled Web SFX channel (prevents any lingering/looping sound at match end).
void stopAllPlatformSfx() {
  stopPlatformBattleAmbience();
  stopAllPlatformHelionovaVoices();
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

class _HelionovaWebVoice {
  _JsAudioBufferSourceNode? fullSrc;
  _JsAudioBufferSourceNode? subSrc;
  _JsBiquadFilterNode? lpf;
  _JsBiquadFilterNode? lowShelf;
  _JsStereoPannerNode? panner;
  _JsGainNode? fullGain;
  _JsGainNode? subGain;
  _JsGainNode? masterGain;
  _JsAudio? fallbackDomAudio;

  void dispose() {
    try {
      fullSrc?.stop();
    } on Object {
      // Ignore already stopped
    }
    try {
      subSrc?.stop();
    } on Object {
      // Ignore already stopped
    }
    try {
      fullSrc?.disconnect();
      subSrc?.disconnect();
      fullGain?.disconnect();
      subGain?.disconnect();
      lpf?.disconnect();
      lowShelf?.disconnect();
      panner?.disconnect();
      masterGain?.disconnect();
    } on Object {
      // Ignore
    }
    try {
      fallbackDomAudio?.pause();
      if (fallbackDomAudio != null) {
        fallbackDomAudio!.currentTime = 0.0.toJS;
      }
    } on Object {
      // Ignore
    }
    fullSrc = null;
    subSrc = null;
    lpf = null;
    lowShelf = null;
    panner = null;
    fullGain = null;
    subGain = null;
    masterGain = null;
    fallbackDomAudio = null;
  }
}

final List<_HelionovaWebVoice?> _helionovaVoices =
    List<_HelionovaWebVoice?>.filled(4, null);

void preloadPlatformHelionovaAudio({
  required String fullDataUri,
  required Uint8List fullBytes,
  required String subDataUri,
  required Uint8List subBytes,
}) {
  try {
    final ctx = _ensureWebAudioContext();
    if (ctx == null) return;
    _scheduleBufferDecode(ctx, fullDataUri, fullBytes);
    _scheduleBufferDecode(ctx, subDataUri, subBytes);
  } on Object {
    // Ignore predecode errors before first gesture
  }
}

void startPlatformHelionovaVoice({
  required int slot,
  required String fullDataUri,
  required Uint8List fullBytes,
  required String subDataUri,
  required Uint8List subBytes,
  required double gainLinear,
  required double lpfCutoffHz,
  required double lowShelfDb,
  required double subMix,
  required double subRate,
  required double pan,
}) {
  if (slot < 0 || slot >= _helionovaVoices.length) return;
  _helionovaVoices[slot]?.dispose();
  _helionovaVoices[slot] = null;

  final voice = _HelionovaWebVoice();
  _helionovaVoices[slot] = voice;

  final fullWeight = _cosEqualPower(subMix);
  final subWeight = _sinEqualPower(subMix);
  final vol = gainLinear.clamp(0.0, 1.0);

  try {
    final ctx = _ensureWebAudioContext();
    if (ctx != null) {
      final fullBuf = _decodedBuffers[fullDataUri];
      final subBuf = _decodedBuffers[subDataUri];
      if (fullBuf != null && ctx.state == 'running') {
        final fullSrc = ctx.createBufferSource();
        fullSrc.buffer = fullBuf;

        final fullGain = ctx.createGain();
        fullGain.gain.value = fullWeight.toJS;

        final lpf = ctx.createBiquadFilter();
        lpf.type = 'lowpass'.toJS;
        lpf.frequency.value = lpfCutoffHz.clamp(120.0, 20000.0).toJS;

        final lowShelf = ctx.createBiquadFilter();
        lowShelf.type = 'lowshelf'.toJS;
        lowShelf.frequency.value = 85.0.toJS;
        lowShelf.gain.value = lowShelfDb.clamp(0.0, 6.0).toJS;

        final panner = ctx.createStereoPanner();
        panner.pan.value = pan.clamp(-1.0, 1.0).toJS;

        final masterGain = ctx.createGain();
        masterGain.gain.value = vol.toJS;

        fullSrc.connect(fullGain);
        fullGain.connect(lpf);
        lpf.connect(lowShelf);
        lowShelf.connect(panner);
        panner.connect(masterGain);
        masterGain.connect(ctx.destination);

        _JsAudioBufferSourceNode? subSrc;
        _JsGainNode? subGain;
        if (subBuf != null) {
          subSrc = ctx.createBufferSource();
          subSrc.buffer = subBuf;
          subSrc.playbackRate.value = subRate.clamp(0.90, 1.05).toJS;
          subGain = ctx.createGain();
          subGain.gain.value = subWeight.toJS;
          subSrc.connect(subGain);
          subGain.connect(lowShelf);
          subSrc.start();
        }
        fullSrc.start();

        voice.fullSrc = fullSrc;
        voice.subSrc = subSrc;
        voice.fullGain = fullGain;
        voice.subGain = subGain;
        voice.lpf = lpf;
        voice.lowShelf = lowShelf;
        voice.panner = panner;
        voice.masterGain = masterGain;
        return;
      }
      _scheduleBufferDecode(ctx, fullDataUri, fullBytes);
      _scheduleBufferDecode(ctx, subDataUri, subBytes);
    }

    if (vol > 0.002) {
      final dom = _JsAudio(fullDataUri.toJS);
      dom.currentTime = 0.0.toJS;
      dom.volume = vol.toJS;
      voice.fallbackDomAudio = dom;
      dom.play();
    }
  } on Object {
    // Ignore browser autoplay restrictions before first gesture
  }
}

void updatePlatformHelionovaVoice({
  required int slot,
  required double gainLinear,
  required double lpfCutoffHz,
  required double lowShelfDb,
  required double subMix,
  required double subRate,
  required double pan,
}) {
  if (slot < 0 || slot >= _helionovaVoices.length) return;
  final voice = _helionovaVoices[slot];
  if (voice == null) return;
  final vol = gainLinear.clamp(0.0, 1.0);
  try {
    final ctx = _webAudioCtx;
    if (ctx != null && voice.masterGain != null) {
      final t = ctx.currentTime;
      const tau = 0.055;
      voice.masterGain!.gain.setTargetAtTime(vol.toJS, t, tau.toJS);
      voice.lpf?.frequency
          .setTargetAtTime(lpfCutoffHz.clamp(120.0, 20000.0).toJS, t, tau.toJS);
      voice.lowShelf?.gain
          .setTargetAtTime(lowShelfDb.clamp(0.0, 6.0).toJS, t, tau.toJS);
      voice.panner?.pan.setTargetAtTime(pan.clamp(-1.0, 1.0).toJS, t, tau.toJS);
      voice.fullGain?.gain
          .setTargetAtTime(_cosEqualPower(subMix).toJS, t, tau.toJS);
      voice.subGain?.gain
          .setTargetAtTime(_sinEqualPower(subMix).toJS, t, tau.toJS);
      voice.subSrc?.playbackRate
          .setTargetAtTime(subRate.clamp(0.90, 1.05).toJS, t, tau.toJS);
      return;
    }
    voice.fallbackDomAudio?.volume = vol.toJS;
  } on Object {
    // Ignore live Web Audio update errors
  }
}

void stopAllPlatformHelionovaVoices() {
  for (var i = 0; i < _helionovaVoices.length; i++) {
    _helionovaVoices[i]?.dispose();
    _helionovaVoices[i] = null;
  }
}

double _cosEqualPower(double mix01) {
  final m = mix01.clamp(0.0, 1.0);
  // Smooth polynomial approximation of cos(m * pi / 2) without extra dart:math import overhead
  final x = m * 1.5707963267948966;
  final x2 = x * x;
  return (1.0 - x2 * 0.5 + (x2 * x2) * 0.04166667).clamp(0.0, 1.0);
}

double _sinEqualPower(double mix01) {
  final m = mix01.clamp(0.0, 1.0);
  final x = m * 1.5707963267948966;
  final x2 = x * x;
  return (x - (x * x2) * 0.16666667 + (x * x2 * x2) * 0.00833333)
      .clamp(0.0, 1.0);
}
