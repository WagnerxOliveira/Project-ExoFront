"""TERRAVEIN: SOVEREIGNS OF 3021 (v6.9.0+47)
Audio Mastering & Real Acoustic Envelope Extraction for Aurelio Vance Special [Q].

Reads the 4 raw audio clips in:
  d:/Exo_game/audios/personagens/aurelio_vance/efeitos_poder_especial/
Encodes true-peak-limited stereo MP3s (-1.5 dBTP limiter, 44.1 kHz, 192 kbps) into:
  d:/Exo_game/assets/audio/sfx/aurelio_vance/special_q/
And generates the O(1) Zero-GC Dart lookup table:
  d:/Exo_game/lib/src/game/render3d/v690_aurelio_special_q_envelopes.dart
"""

import array
import math
import os
import subprocess

REPO_ROOT = r"d:\Exo_game"
RAW_DIR = os.path.join(
    REPO_ROOT,
    "audios",
    "personagens",
    "aurelio_vance",
    "efeitos_poder_especial",
)
OUT_AUDIO_DIR = os.path.join(
    REPO_ROOT,
    "assets",
    "audio",
    "sfx",
    "aurelio_vance",
    "special_q",
)
OUT_DART_PATH = os.path.join(
    REPO_ROOT,
    "lib",
    "src",
    "game",
    "render3d",
    "v690_aurelio_special_q_envelopes.dart",
)

VARIANTS = [
    {
        "index": 0,
        "src": "efeito_poder_especial_1.mp3",
        "dst": "aurelio_q_lightning_01.mp3",
        "title": "SOM 01 — Pilar Helicoidal Cataclismico",
        "crater_open_sec": 3.85,
        "scar_reveal_sec": 1.85,
    },
    {
        "index": 1,
        "src": "efeito_poder_especial_2.mp3",
        "dst": "aurelio_q_lightning_02.mp3",
        "title": "SOM 02 — Lanca Hipervoltaica Focada",
        "crater_open_sec": 2.20,
        "scar_reveal_sec": 1.15,
    },
    {
        "index": 2,
        "src": "efeito_poder_especial_3.mp3",
        "dst": "aurelio_q_lightning_03.mp3",
        "title": "SOM 03 — Pilar Monolitico Sismico",
        "crater_open_sec": 4.40,
        "scar_reveal_sec": 2.25,
    },
    {
        "index": 3,
        "src": "efeito_poder_especial_4.mp3",
        "dst": "aurelio_q_lightning_04.mp3",
        "title": "SOM 04 — Tempestade Multi-Pulso Bifurcada",
        "crater_open_sec": 3.95,
        "scar_reveal_sec": 2.10,
    },
]

BIN_COUNT = 64
ANALYSIS_SR = 8000


def master_mp3(src_path: str, dst_path: str) -> None:
    if not os.path.isfile(src_path):
        raise FileNotFoundError(f"Missing raw SFX file: {src_path}")
    cmd = [
        "ffmpeg",
        "-y",
        "-v",
        "error",
        "-i",
        src_path,
        "-af",
        "alimiter=limit=0.841:attack=1.5:release=60",
        "-ar",
        "44100",
        "-ac",
        "2",
        "-c:a",
        "libmp3lame",
        "-b:a",
        "192k",
        dst_path,
    ]
    subprocess.run(cmd, check=True)


def extract_envelope_and_peaks(mp3_path: str):
    cmd = [
        "ffmpeg",
        "-v",
        "error",
        "-i",
        mp3_path,
        "-ac",
        "1",
        "-ar",
        str(ANALYSIS_SR),
        "-f",
        "f32le",
        "-",
    ]
    res = subprocess.run(cmd, capture_output=True, check=True)
    samples = array.array("f")
    samples.frombytes(res.stdout)
    n = len(samples)
    if n <= 0:
        raise RuntimeError(f"Empty decoded PCM stream from {mp3_path}")

    duration_sec = n / float(ANALYSIS_SR)
    rms_bins = []
    peak_bins = []
    for b in range(BIN_COUNT):
        i0 = (b * n) // BIN_COUNT
        i1 = ((b + 1) * n) // BIN_COUNT
        if i1 <= i0:
            i1 = min(n, i0 + 1)
        seg = samples[i0:i1]
        s2 = 0.0
        p = 0.0
        for v in seg:
            av = abs(v)
            s2 += v * v
            if av > p:
                p = av
        rms_bins.append(math.sqrt(s2 / max(1, len(seg))))
        peak_bins.append(p)

    max_rms = max(rms_bins) or 1e-6
    max_peak = max(peak_bins) or 1e-6
    lut = []
    for b in range(BIN_COUNT):
        hybrid = 0.65 * (rms_bins[b] / max_rms) + 0.35 * (peak_bins[b] / max_peak)
        val = int(round(max(0.0, min(1.0, hybrid)) * 255.0))
        lut.append(val)

    # Rescale so global peak bin hits 255 for uniform downstream scaling.
    lut_max = max(lut) or 1
    if lut_max < 255:
        lut = [min(255, int(round(v * 255.0 / lut_max))) for v in lut]

    # Pick top 4 separated short-window transient peaks (>= 0.40s apart).
    win = max(1, int(0.06 * ANALYSIS_SR))
    hop = max(1, int(0.03 * ANALYSIS_SR))
    win_peaks = []
    for start in range(0, max(1, n - win), hop):
        end = min(n, start + win)
        e = 0.0
        for k in range(start, end):
            av = abs(samples[k])
            if av > e:
                e = av
        t_center = (start + (end - start) * 0.5) / float(ANALYSIS_SR)
        win_peaks.append((e, t_center))
    win_peaks.sort(key=lambda item: item[0], reverse=True)
    chosen = []
    for _, t_sec in win_peaks:
        if all(abs(t_sec - prev) >= 0.40 for prev in chosen):
            chosen.append(t_sec)
            if len(chosen) == 4:
                break
    while len(chosen) < 4:
        chosen.append(round((len(chosen) + 0.5) * duration_sec * 0.2, 3))
    chosen.sort()

    return duration_sec, lut, [round(t, 3) for t in chosen]


def emit_dart_file(records) -> None:
    os.makedirs(os.path.dirname(OUT_DART_PATH), exist_ok=True)
    lines = [
        "// GENERATED CODE — DO NOT EDIT BY HAND.",
        "// Generated by tool/build_aurelio_special_q_audio_envelopes.py",
        "",
        "import 'dart:math' as math;",
        "import 'dart:typed_data';",
        "",
        "/// Pre-computed `O(1)` Zero-GC acoustic RMS + transient LUTs and progressive",
        "/// crater/scar timing curves for the 4 Aurélio Vance Special `[Q]` audio variants.",
        "class V690AurelioSpecialQEnvelopes {",
        "  V690AurelioSpecialQEnvelopes._();",
        "",
        "  static const int variantCount = 4;",
        f"  static const int binCount = {BIN_COUNT};",
        "",
        "  static const List<String> assetPaths = <String>[",
    ]
    for rec in records:
        asset_path = f"assets/audio/sfx/aurelio_vance/special_q/{rec['dst']}"
        lines.append(f"    '{asset_path}',")
    lines.extend([
        "  ];",
        "",
        "  static const List<String> variantTitles = <String>[",
    ])
    for rec in records:
        lines.append(f"    '{rec['title']}',")
    lines.extend([
        "  ];",
        "",
        "  static final Float32List _durationsSec = Float32List.fromList(<double>[",
    ])
    for rec in records:
        lines.append(f"    {rec['duration_sec']:.3f},")
    lines.extend([
        "  ]);",
        "",
        "  static final Float32List _craterOpenDurationsSec = Float32List.fromList(<double>[",
    ])
    for rec in records:
        lines.append(f"    {rec['crater_open_sec']:.2f},")
    lines.extend([
        "  ]);",
        "",
        "  static final Float32List _scarRevealDurationsSec = Float32List.fromList(<double>[",
    ])
    for rec in records:
        lines.append(f"    {rec['scar_reveal_sec']:.2f},")
    lines.extend([
        "  ]);",
        "",
        "  static final Float32List _peakTimesSec = Float32List.fromList(<double>[",
    ])
    for rec in records:
        pts = ", ".join(f"{p:.3f}" for p in rec["peaks"])
        lines.append(f"    {pts},")
    lines.extend([
        "  ]);",
        "",
        f"  static final Uint8List _envelopes = Uint8List.fromList(<int>[",
    ])
    for rec in records:
        lines.append(f"    // Variant {rec['index']}: {rec['title']}")
        lut = rec["lut"]
        for row_start in range(0, BIN_COUNT, 16):
            chunk = ", ".join(f"{v:3d}" for v in lut[row_start : row_start + 16])
            lines.append(f"    {chunk},")
    lines.extend([
        "  ]);",
        "",
        "  static int _clampVariant(int variant) =>",
        "      variant < 0 ? 0 : (variant >= variantCount ? variantCount - 1 : variant);",
        "",
        "  static double durationSec(int variant) =>",
        "      _durationsSec[_clampVariant(variant)].toDouble();",
        "",
        "  static double craterOpenDurationSec(int variant) =>",
        "      _craterOpenDurationsSec[_clampVariant(variant)].toDouble();",
        "",
        "  static double scarRevealDurationSec(int variant) =>",
        "      _scarRevealDurationsSec[_clampVariant(variant)].toDouble();",
        "",
        "  static double peakTimeSec(int variant, int peakIndex) {",
        "    final v = _clampVariant(variant);",
        "    final p = peakIndex < 0 ? 0 : (peakIndex > 3 ? 3 : peakIndex);",
        "    return _peakTimesSec[v * 4 + p].toDouble();",
        "  }",
        "",
        "  /// O(1) linearly interpolated acoustic intensity `[0.0, 1.0]` at `elapsedSec`.",
        "  static double sampleNormalized(int variant, double elapsedSec) {",
        "    final v = _clampVariant(variant);",
        "    final dur = _durationsSec[v];",
        "    if (elapsedSec <= 0.0 || elapsedSec >= dur || dur <= 0.0) {",
        "      return 0.0;",
        "    }",
        "    final scaled = (elapsedSec / dur) * (binCount - 1);",
        "    final i0 = scaled.floor().clamp(0, binCount - 1);",
        "    final i1 = (i0 + 1).clamp(0, binCount - 1);",
        "    final frac = scaled - i0;",
        "    final base = v * binCount;",
        "    final s0 = _envelopes[base + i0] / 255.0;",
        "    final s1 = _envelopes[base + i1] / 255.0;",
        "    return s0 + (s1 - s0) * frac;",
        "  }",
        "",
        "  static double _smoothstep01(double t) {",
        "    final c = t.clamp(0.0, 1.0);",
        "    return c * c * (3.0 - 2.0 * c);",
        "  }",
        "",
        "  /// Strictly monotonic progressive crater excavation `[0.0, 1.0]` synced",
        "  /// to each audio archetype (`0`: heavy continuous, `1`: fast pierce,",
        "  /// `2`: terraced seismic subsidence, `3`: 4-pulse cascade).",
        "  static double craterProgress(int variant, double elapsedSec) {",
        "    final v = _clampVariant(variant);",
        "    final openDur = _craterOpenDurationsSec[v];",
        "    if (elapsedSec <= 0.0) return 0.0;",
        "    if (elapsedSec >= openDur || openDur <= 0.0) return 1.0;",
        "    final u = (elapsedSec / openDur).clamp(0.0, 1.0);",
        "    switch (v) {",
        "      case 0:",
        "        final cubic = u < 0.5",
        "            ? 4.0 * u * u * u",
        "            : 1.0 - math.pow(-2.0 * u + 2.0, 3) / 2.0;",
        "        return (0.06 * u + 0.94 * cubic).clamp(0.0, 1.0);",
        "      case 1:",
        "        if (elapsedSec <= 0.45) {",
        "          final s = (elapsedSec / 0.45).clamp(0.0, 1.0);",
        "          return (0.36 * (1.0 - (1.0 - s) * (1.0 - s)) + 0.02 * s)",
        "              .clamp(0.0, 0.38);",
        "        }",
        "        final w = ((elapsedSec - 0.45) / (openDur - 0.45)).clamp(0.0, 1.0);",
        "        final rem = 1.0 - w;",
        "        final easeOut = 0.25 * w + 0.75 * (1.0 - rem * rem * rem);",
        "        return (0.38 + 0.62 * easeOut).clamp(0.38, 1.0);",
        "      case 2:",
        "        final terraced = u -",
        "            0.68 * math.sin(2.0 * math.pi * 3.0 * u) / (2.0 * math.pi * 3.0);",
        "        return terraced.clamp(0.0, 1.0);",
        "      default:",
        "        final p0 = _smoothstep01(u / 0.18);",
        "        final p1 = _smoothstep01((u - 0.20) / 0.18);",
        "        final p2 = _smoothstep01((u - 0.44) / 0.20);",
        "        final p3 = _smoothstep01((u - 0.70) / 0.28);",
        "        return (0.12 * u + 0.22 * (p0 + p1 + p2 + p3)).clamp(0.0, 1.0);",
        "    }",
        "  }",
        "}",
        "",
    ])
    with open(OUT_DART_PATH, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines))


def main() -> None:
    os.makedirs(OUT_AUDIO_DIR, exist_ok=True)
    records = []
    for item in VARIANTS:
        src_path = os.path.join(RAW_DIR, item["src"])
        dst_path = os.path.join(OUT_AUDIO_DIR, item["dst"])
        master_mp3(src_path, dst_path)
        dur, lut, peaks = extract_envelope_and_peaks(dst_path)
        size_bytes = os.path.getsize(dst_path)
        print(
            f"[v690-audio] v={item['index']} {item['dst']} size={size_bytes}B "
            f"dur={dur:.3f}s peaks={peaks} lut_min={min(lut)} lut_max={max(lut)}"
        )
        rec = dict(item)
        rec["duration_sec"] = dur
        rec["lut"] = lut
        rec["peaks"] = peaks
        records.append(rec)
    emit_dart_file(records)
    print(f"[v690-audio] Generated {OUT_DART_PATH}")


if __name__ == "__main__":
    main()
