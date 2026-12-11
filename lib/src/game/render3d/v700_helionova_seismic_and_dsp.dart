import 'dart:math' as math;
import 'dart:typed_data';

import 'v700_helionova_explosion_envelopes.dart';

/// Deterministic / Zero-GC map-wide seismic camera tremor controller for
/// `ult_solar_vance_helionova` across the 512x336 battlefield.
class MapWideSeismicTremorController {
  static const int maxActiveEvents = 4;
  static const double maxPeakAmplitudePx = 16.0;
  static const double defaultDurationSec = 16.0;

  final Uint8List _active = Uint8List(maxActiveEvents);
  final Float64List _epicenterX = Float64List(maxActiveEvents);
  final Float64List _epicenterY = Float64List(maxActiveEvents);
  final Float64List _elapsedSec = Float64List(maxActiveEvents);
  final Float64List _durationSec = Float64List(maxActiveEvents);
  int _head = 0;

  /// Latest zero-GC visual offsets computed by [step].
  double offsetX = 0.0;
  double offsetY = 0.0;
  double rotationRad = 0.0;
  double currentIntensity = 0.0;

  /// Distance attenuation factor in `[0.06, 1.0]`:
  /// - `d = 0`: `100%` (`1.00`)
  /// - `d = 55`: `~39%` (`~0.391`)
  /// - `d = 140`: `~12%` (`~0.120`)
  /// - `d >= 200`: `>= 6%` (`0.06` floor across whole continent)
  static double distanceFactor(double distanceCells) {
    final d = distanceCells.clamp(0.0, 600.0);
    final val = 1.0 / (1.0 + math.pow(d / 42.0, 1.65));
    return val.clamp(0.06, 1.0).toDouble();
  }

  /// Seismic P/S-wave arrival delay in `[0.0, 1.45]` seconds.
  static double seismicDelaySec(double distanceCells) {
    return (distanceCells / 190.0).clamp(0.0, 1.45).toDouble();
  }

  void trigger(double worldX, double worldY, {double durationSec = defaultDurationSec}) {
    var slot = -1;
    for (var i = 0; i < maxActiveEvents; i++) {
      if (_active[i] == 0) {
        slot = i;
        break;
      }
    }
    if (slot < 0) {
      slot = _head;
      _head = (_head + 1) % maxActiveEvents;
    }
    _active[slot] = 1;
    _epicenterX[slot] = worldX;
    _epicenterY[slot] = worldY;
    _elapsedSec[slot] = 0.0;
    _durationSec[slot] = durationSec;
  }

  void clear() {
    _active.fillRange(0, maxActiveEvents, 0);
    offsetX = 0.0;
    offsetY = 0.0;
    rotationRad = 0.0;
    currentIntensity = 0.0;
  }

  /// Advances active tremors by [dtSec] relative to camera/listener center ([listenX], [listenY]).
  void step(double dtSec, double listenX, double listenY) {
    final dt = dtSec.clamp(0.0, 0.10);
    var accX = 0.0;
    var accY = 0.0;
    var accRot = 0.0;
    var maxInt = 0.0;

    for (var i = 0; i < maxActiveEvents; i++) {
      if (_active[i] == 0) continue;
      final nextT = _elapsedSec[i] + dt;
      _elapsedSec[i] = nextT;
      if (nextT >= _durationSec[i]) {
        _active[i] = 0;
        continue;
      }

      final dx = listenX - _epicenterX[i];
      final dy = listenY - _epicenterY[i];
      final dist = math.sqrt(dx * dx + dy * dy);
      final factor = distanceFactor(dist);
      final delay = seismicDelaySec(dist);
      final localT = nextT - delay;
      if (localT < 0.0) continue;

      final ignitionPulse = math.exp(-localT * 3.4) * 0.72;
      final subRms = V700HelionovaExplosionEnvelopes.sampleSubBass(localT);
      final shockDelta = localT - V700HelionovaExplosionEnvelopes.measuredShockPeakSec;
      final shockGauss = math.exp(-(shockDelta * shockDelta) / (1.35 * 1.35));
      final envelope = (ignitionPulse + subRms * (0.45 + 0.65 * shockGauss)).clamp(0.0, 1.12);
      final intensity = (factor * envelope).clamp(0.0, 1.0);
      if (intensity > maxInt) maxInt = intensity;

      final ampPx = (maxPeakAmplitudePx * intensity).clamp(0.0, maxPeakAmplitudePx);
      final n1 = math.sin(localT * 43.0 + i * 1.7) * 0.64 + math.cos(localT * 73.0 + i) * 0.36;
      final n2 = math.cos(localT * 49.0 + i * 2.3) * 0.64 + math.sin(localT * 67.0) * 0.36;
      accX += n1 * ampPx;
      accY += n2 * ampPx;
      accRot += math.sin(localT * 29.0 + i * 0.9) * 0.0042 * intensity;
    }

    offsetX = accX.clamp(-maxPeakAmplitudePx, maxPeakAmplitudePx);
    offsetY = accY.clamp(-maxPeakAmplitudePx, maxPeakAmplitudePx);
    rotationRad = accRot.clamp(-0.005, 0.005);
    currentIntensity = maxInt;
  }

  /// Zero-GC minimap accessors for expanding seismic shockwave rings.
  int get slotCapacity => maxActiveEvents;
  bool isSlotActive(int i) => i >= 0 && i < maxActiveEvents && _active[i] != 0;
  double slotX(int i) => _epicenterX[i];
  double slotY(int i) => _epicenterY[i];
  double slotElapsedSec(int i) => _elapsedSec[i];
}

/// Instantaneous target DSP configuration for a single spatial distance.
class HelionovaDspTarget {
  final double distanceCells;
  final double gainDb;
  final double gainLinear;
  final double lpfCutoffHz;
  final double lowShelfDb;
  final double subLayerMix;
  final double subPlaybackRate;
  final double stereoPan;

  const HelionovaDspTarget({
    required this.distanceCells,
    required this.gainDb,
    required this.gainLinear,
    required this.lpfCutoffHz,
    required this.lowShelfDb,
    required this.subLayerMix,
    required this.subPlaybackRate,
    required this.stereoPan,
  });

  /// Computes distance-coupled spatial acoustic curves matching:
  /// - Volume gain: `0 dB` (`1.0`) at `d=0` -> `-18.5 dB` (`~0.119`) at `d>=145`
  /// - Biquad LPF cutoff: `18000 Hz` at `d=0` -> `235 Hz` at `d>=145`
  /// - Low-Shelf boost (`85 Hz`): `0 dB` -> `+3.5 dB`
  /// - Sub-Bass companion crossfade: `0.0 -> 1.0`, pitch rate `1.00 -> 0.94`
  /// - Stereo pan clamped in `[-0.65, +0.65]`
  static HelionovaDspTarget compute({
    required double epicenterX,
    required double epicenterY,
    required double listenX,
    required double listenY,
    double masterVolume = 1.0,
  }) {
    final dx = epicenterX - listenX;
    final dy = epicenterY - listenY;
    final dist = math.sqrt(dx * dx + dy * dy);
    final u = (dist / 145.0).clamp(0.0, 1.0).toDouble();

    final gainDb = -18.5 * math.pow(u, 1.12);
    final gainLin = (masterVolume * math.pow(10.0, gainDb / 20.0)).clamp(0.0, 1.5).toDouble();
    final lpfHz = (18000.0 * math.pow(235.0 / 18000.0, math.pow(u, 0.88)))
        .clamp(235.0, 18000.0)
        .toDouble();
    final shelfDb = (3.5 * math.pow(u, 1.05)).clamp(0.0, 3.5).toDouble();
    final subMix = math.pow(u, 0.92).clamp(0.0, 1.0).toDouble();
    final subRate = (1.00 - 0.06 * math.pow(u, 0.95)).clamp(0.94, 1.00).toDouble();
    final pan = (dx / 56.0).clamp(-0.65, 0.65).toDouble();

    return HelionovaDspTarget(
      distanceCells: dist,
      gainDb: gainDb,
      gainLinear: gainLin,
      lpfCutoffHz: lpfHz,
      lowShelfDb: shelfDb,
      subLayerMix: subMix,
      subPlaybackRate: subRate,
      stereoPan: pan,
    );
  }
}

/// Real-time spatial audio state manager with `55 ms` exponential smoothing
/// (`tau = 0.055s`) for click/minimap-focus & camera panning without zipper noise.
class HelionovaSpatialDspController {
  static const int maxVoices = 4;
  static const double smoothingTauSec = 0.055;
  static const double defaultTransientFocusSec = 2.60;

  final Uint8List active = Uint8List(maxVoices);
  final Int32List voiceId = Int32List(maxVoices);
  final Float64List srcX = Float64List(maxVoices);
  final Float64List srcY = Float64List(maxVoices);
  final Float64List elapsedSec = Float64List(maxVoices);
  final Float64List durationSec = Float64List(maxVoices);

  final Float64List curGainLinear = Float64List(maxVoices);
  final Float64List curLpfCutoffHz = Float64List(maxVoices);
  final Float64List curLowShelfDb = Float64List(maxVoices);
  final Float64List curSubMix = Float64List(maxVoices);
  final Float64List curSubRate = Float64List(maxVoices);
  final Float64List curStereoPan = Float64List(maxVoices);

  int _nextVoiceId = 1;
  int _head = 0;

  double cameraListenX = 128.0;
  double cameraListenY = 84.0;
  double transientListenX = 128.0;
  double transientListenY = 84.0;
  double transientTtlSec = 0.0;

  double get effectiveListenX => transientTtlSec > 0.0 ? transientListenX : cameraListenX;
  double get effectiveListenY => transientTtlSec > 0.0 ? transientListenY : cameraListenY;
  bool get hasActiveVoices {
    for (var i = 0; i < maxVoices; i++) {
      if (active[i] != 0) return true;
    }
    return false;
  }

  void setCameraListener(double x, double y, {bool clearTransientOnLargePan = false}) {
    if (clearTransientOnLargePan && transientTtlSec > 0.0) {
      if ((x - cameraListenX).abs() + (y - cameraListenY).abs() > 8.0) {
        transientTtlSec = 0.0;
      }
    }
    cameraListenX = x;
    cameraListenY = y;
  }

  /// Overrides active listening focus immediately when the player clicks a map region or minimap.
  void setTransientListenPoint(double worldX, double worldY, {double ttlSec = defaultTransientFocusSec}) {
    transientListenX = worldX;
    transientListenY = worldY;
    transientTtlSec = ttlSec;
  }

  void clearTransientFocus() {
    transientTtlSec = 0.0;
  }

  /// Registers a new spatial detonation voice initialized at exact initial DSP parameters.
  /// Returns slot index `[0..3]`.
  int registerVoice({
    required double epicenterX,
    required double epicenterY,
    double masterVolume = 1.0,
    double duration = 16.0,
  }) {
    var slot = -1;
    for (var i = 0; i < maxVoices; i++) {
      if (active[i] == 0) {
        slot = i;
        break;
      }
    }
    if (slot < 0) {
      slot = _head;
      _head = (_head + 1) % maxVoices;
    }

    final initial = HelionovaDspTarget.compute(
      epicenterX: epicenterX,
      epicenterY: epicenterY,
      listenX: effectiveListenX,
      listenY: effectiveListenY,
      masterVolume: masterVolume,
    );
    active[slot] = 1;
    voiceId[slot] = _nextVoiceId++;
    srcX[slot] = epicenterX;
    srcY[slot] = epicenterY;
    elapsedSec[slot] = 0.0;
    durationSec[slot] = duration;

    curGainLinear[slot] = initial.gainLinear;
    curLpfCutoffHz[slot] = initial.lpfCutoffHz;
    curLowShelfDb[slot] = initial.lowShelfDb;
    curSubMix[slot] = initial.subLayerMix;
    curSubRate[slot] = initial.subPlaybackRate;
    curStereoPan[slot] = initial.stereoPan;
    return slot;
  }

  void stopAll() {
    active.fillRange(0, maxVoices, 0);
    transientTtlSec = 0.0;
  }

  /// Steps all active voices with `tau = 55 ms` exponential smoothing (`O(1)` per voice, zero GC).
  void step(double dtSec, {double masterVolume = 1.0}) {
    final dt = dtSec.clamp(0.0, 0.25);
    if (transientTtlSec > 0.0) {
      transientTtlSec = math.max(0.0, transientTtlSec - dt);
    }

    final lx = effectiveListenX;
    final ly = effectiveListenY;
    final smoothAlpha = dt <= 0.0 ? 0.0 : (1.0 - math.exp(-dt / smoothingTauSec)).clamp(0.0, 1.0);

    for (var i = 0; i < maxVoices; i++) {
      if (active[i] == 0) continue;
      final t = elapsedSec[i] + dt;
      elapsedSec[i] = t;
      if (t >= durationSec[i]) {
        active[i] = 0;
        continue;
      }
      final target = HelionovaDspTarget.compute(
        epicenterX: srcX[i],
        epicenterY: srcY[i],
        listenX: lx,
        listenY: ly,
        masterVolume: masterVolume,
      );
      if (smoothAlpha > 0.0) {
        curGainLinear[i] += (target.gainLinear - curGainLinear[i]) * smoothAlpha;
        // Exponential log-Hz smoothing sounds linear to the human ear!
        final logCur = math.log(curLpfCutoffHz[i].clamp(120.0, 20000.0));
        final logTgt = math.log(target.lpfCutoffHz.clamp(120.0, 20000.0));
        curLpfCutoffHz[i] = math.exp(logCur + (logTgt - logCur) * smoothAlpha);
        curLowShelfDb[i] += (target.lowShelfDb - curLowShelfDb[i]) * smoothAlpha;
        curSubMix[i] += (target.subLayerMix - curSubMix[i]) * smoothAlpha;
        curSubRate[i] += (target.subPlaybackRate - curSubRate[i]) * smoothAlpha;
        curStereoPan[i] += (target.stereoPan - curStereoPan[i]) * smoothAlpha;
      }
    }
  }
}
