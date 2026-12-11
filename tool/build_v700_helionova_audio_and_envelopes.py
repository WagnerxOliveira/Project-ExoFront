"""
TERRAVEIN: SOVEREIGNS OF 3021 (v7.0.0+48)
Step 1 — Helionova Nuclear Detonation Audio Mastering & Real 128-Bin PCM LUT Extractor:
  - Uses EXCLUSIVELY the new official audio `obelisco_colossal_helio_sentinela_mk_v_som.mp3`
    (zero audio extracted from `explosao_da_ULTIMATE HELIONOVA_video.mp4`).
  - Completely overwrites legacy `assets/audio/sfx/obelisco_helio_sentinela_impact.mp3`
    from `_mk_v_som.mp3` (SHA-256 strictly different from legacy `7d9c78c8...`).
  - Produces `16.00s` full-band + sub-bass companion MP3s for live Web Audio Biquad / Native Dual-Layer DSP.
  - Decodes real PCM to generate `lib/src/game/render3d/v700_helionova_explosion_envelopes.dart`
    and `scratch/v700_helionova_frames/audio_meta.json`.
"""

import array
import hashlib
import json
import math
import os
import subprocess
import sys

REPO_ROOT = r"d:\Exo_game"
SCRATCH_DIR = (
    r"C:\Users\Wagner Oliveira\.gemini\antigravity\brain"
    r"\c0327cae-294a-44f2-b705-e7cd63c7a1dc\scratch\v700_helionova_frames"
)

CANDIDATE_SOURCES = [
    os.path.join(REPO_ROOT, "audios", "tropas", "aurelio_vance", "obelisco_colossal_helio_sentinela_mk_v_som.mp3"),
    os.path.join(REPO_ROOT, "áudios", "tropas", "aurelio_vance", "obelisco_colossal_helio_sentinela_mk_v_som.mp3"),
]

OUT_FULL = os.path.join(REPO_ROOT, "assets", "audio", "sfx", "helionova_nuclear_detonation_som.mp3")
OUT_SUB = os.path.join(REPO_ROOT, "assets", "audio", "sfx", "helionova_nuclear_detonation_sub_som.mp3")
OUT_IMPACT = os.path.join(REPO_ROOT, "assets", "audio", "sfx", "obelisco_helio_sentinela_impact.mp3")
OUT_DART = os.path.join(REPO_ROOT, "lib", "src", "game", "render3d", "v700_helionova_explosion_envelopes.dart")
OUT_META = os.path.join(SCRATCH_DIR, "audio_meta.json")

LEGACY_OBELISCO_IMPACT_SHA256 = "7d9c78c8a409c902e4828298bcd6d9df96bf72d036dd0dde7bee051674a0a2bc"


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def run_ffmpeg(args: list[str]) -> None:
    proc = subprocess.run(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *args],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed ({proc.returncode}): {proc.stderr}")


def probe_audio_duration(path: str) -> float:
    out = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "a:0",
            "-show_entries",
            "stream=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            path,
        ],
        text=True,
    ).strip()
    return float(out)


def decode_mono_pcm(path: str, sample_rate: int = 4000, af: str | None = None) -> array.array:
    cmd = ["ffmpeg", "-v", "error", "-i", path]
    if af:
        cmd.extend(["-af", af])
    cmd.extend(["-f", "f32le", "-ac", "1", "-ar", str(sample_rate), "-"])
    raw = subprocess.check_output(cmd)
    arr = array.array("f")
    arr.frombytes(raw)
    return arr


def find_source() -> str:
    for p in CANDIDATE_SOURCES:
        if os.path.isfile(p):
            return p
    for folder in ("audios", "áudios"):
        base = os.path.join(REPO_ROOT, folder)
        if os.path.isdir(base):
            for root, _, files in os.walk(base):
                for fn in files:
                    if fn == "obelisco_colossal_helio_sentinela_mk_v_som.mp3":
                        return os.path.join(root, fn)
    raise FileNotFoundError("Could not locate obelisco_colossal_helio_sentinela_mk_v_som.mp3 under audios/ or áudios/")


def main() -> int:
    os.makedirs(os.path.dirname(OUT_FULL), exist_ok=True)
    os.makedirs(SCRATCH_DIR, exist_ok=True)

    src_mp3 = find_source()
    print(f"SOURCE_AUDIO={src_mp3}")

    # 1. Mastered 16.00s full-band nuclear detonation (real ignition -> valley -> peak @ ~4.80s -> roar -> log fade)
    #    Crossfade between Slice A [1.72..6.53] (4.81s) and Slice B [11.50..22.78] (11.28s) with d=0.09s => 16.00s
    filter_full = (
        "[0:a]atrim=start=1.72:end=6.53,asetpts=PTS-STARTPTS[a];"
        "[0:a]atrim=start=11.50:end=22.90,asetpts=PTS-STARTPTS[b];"
        "[a][b]acrossfade=d=0.09:c1=tri:c2=tri,"
        "volume='if(between(t,4.58,5.18),1.28,if(between(t,1.60,4.55),0.82,1.0))':eval=frame,"
        "atrim=start=0:end=16.00,asetpts=PTS-STARTPTS,"
        "alimiter=limit=0.78:level=false:attack=2.0:release=60,"
        "volume=0.82,"
        "afade=t=in:st=0:d=0.012,"
        "afade=t=out:st=11.50:d=4.50:curve=hsin[outa]"
    )
    run_ffmpeg([
        "-i", src_mp3,
        "-filter_complex", filter_full,
        "-map", "[outa]",
        "-ar", "44100",
        "-ac", "2",
        "-b:a", "160k",
        OUT_FULL,
    ])

    # 2. Companion 16.00s pre-filtered deep sub-bass layer derived strictly from OUT_FULL
    run_ffmpeg([
        "-i", OUT_FULL,
        "-af", "lowpass=f=235:poles=2,lowpass=f=260:poles=2,bass=g=4.0:f=75:w=0.65,atrim=start=0:end=16.00,alimiter=limit=0.74:level=false:attack=1.0:release=50,afade=t=out:st=12.00:d=4.00:curve=hsin",
        "-ar", "44100",
        "-ac", "1",
        "-b:a", "80k",
        OUT_SUB,
    ])

    # 3. Complete byte-for-byte replacement of tactical `obelisco_helio_sentinela_impact.mp3` (4.40s) from new _mk_v_som.mp3
    run_ffmpeg([
        "-i", src_mp3,
        "-af", (
            "atrim=start=11.50:end=15.90,asetpts=PTS-STARTPTS,"
            "alimiter=limit=0.74:level=false:attack=1.0:release=50,"
            "afade=t=in:st=0:d=0.010,afade=t=out:st=3.10:d=1.30:curve=hsin"
        ),
        "-ar", "44100",
        "-ac", "2",
        "-b:a", "128k",
        OUT_IMPACT,
    ])

    dur_full = probe_audio_duration(OUT_FULL)
    dur_sub = probe_audio_duration(OUT_SUB)
    dur_impact = probe_audio_duration(OUT_IMPACT)

    sha_full = sha256_file(OUT_FULL)
    sha_sub = sha256_file(OUT_SUB)
    sha_impact = sha256_file(OUT_IMPACT)
    if sha_impact == LEGACY_OBELISCO_IMPACT_SHA256:
        raise AssertionError("obelisco_helio_sentinela_impact.mp3 matches legacy SHA-256!")

    # 4. Decode real PCM at 4000 Hz to build exact 128-bin Full-Band & Sub-Bass (<180 Hz) RMS LUTs
    sr = 4000
    pcm_native = decode_mono_pcm(OUT_FULL, sample_rate=44100)
    abs_peak = max(abs(x) for x in pcm_native)
    peak_dbfs = 20.0 * math.log10(max(abs_peak, 1e-9))
    pcm_full = decode_mono_pcm(OUT_FULL, sample_rate=sr)
    pcm_sub = decode_mono_pcm(OUT_FULL, sample_rate=sr, af="lowpass=f=180")
    total_samples = min(len(pcm_full), len(pcm_sub))
    actual_dur = total_samples / sr

    bin_count = 128
    full_rms_raw = []
    sub_rms_raw = []
    for b in range(bin_count):
        i0 = int(b * total_samples / bin_count)
        i1 = int((b + 1) * total_samples / bin_count)
        if i1 <= i0:
            i1 = min(total_samples, i0 + 1)
        seg_f = pcm_full[i0:i1]
        seg_s = pcm_sub[i0:i1]
        rf = math.sqrt(sum(v * v for v in seg_f) / len(seg_f))
        rs = math.sqrt(sum(v * v for v in seg_s) / len(seg_s))
        full_rms_raw.append(rf)
        sub_rms_raw.append(rs)

    max_f = max(full_rms_raw) or 1.0
    max_s = max(sub_rms_raw) or 1.0
    full_lut = [max(0, min(255, round((v / max_f) * 255.0))) for v in full_rms_raw]
    sub_lut = [max(0, min(255, round((v / max_s) * 255.0))) for v in sub_rms_raw]

    peak_bin = max(range(bin_count), key=lambda i: full_rms_raw[i])
    measured_shock_peak_sec = ((peak_bin + 0.5) / bin_count) * actual_dur
    max_sub_bin = max(range(bin_count), key=lambda i: sub_rms_raw[i])
    measured_sub_peak_sec = ((max_sub_bin + 0.5) / bin_count) * actual_dur

    print(f"OUT_FULL dur={dur_full:.3f}s bytes={os.path.getsize(OUT_FULL)} sha256={sha_full}")
    print(f"OUT_SUB  dur={dur_sub:.3f}s bytes={os.path.getsize(OUT_SUB)} sha256={sha_sub}")
    print(f"OUT_IMP  dur={dur_impact:.3f}s bytes={os.path.getsize(OUT_IMPACT)} sha256={sha_impact}")
    print(f"ABS_PEAK={abs_peak:.4f} ({peak_dbfs:.2f} dBFS), shockPeak={measured_shock_peak_sec:.3f}s, subPeak={measured_sub_peak_sec:.3f}s, tailLastBin={full_lut[-1]}")
    print(f"video_audio_used=false")

    if not (4.55 <= measured_shock_peak_sec <= 5.20):
        raise AssertionError(f"Expected measuredShockPeakSec in [4.55, 5.20], got {measured_shock_peak_sec:.3f}")
    if full_lut[-1] >= 18:
        raise AssertionError(f"Expected decay tail bin < 18/255, got {full_lut[-1]}")
    if peak_dbfs > -0.6:
        raise AssertionError(f"Decoded peak {peak_dbfs:.2f} dBFS too hot")

    def format_rows(vals: list[int], label: str) -> str:
        lines = [f"    // {label}"]
        for i in range(0, len(vals), 16):
            row = ", ".join(f"{v:3d}" for v in vals[i : i + 16])
            lines.append(f"    {row},")
        return "\n".join(lines)

    dart_src = f"""// GENERATED CODE — DO NOT EDIT BY HAND.
// Generated by tool/build_v700_helionova_audio_and_envelopes.py
// Source Audio: audios/tropas/aurelio_vance/obelisco_colossal_helio_sentinela_mk_v_som.mp3
// Video Audio Used: false

import 'dart:typed_data';

/// Pre-computed `O(1)` Zero-GC 128-bin RMS & Sub-Bass (`< 180 Hz`) acoustic LUTs
/// plus monotonic progressive crater excavation curve for **ULTIMATE: Reator Helionova Vance-Ω**.
class V700HelionovaExplosionEnvelopes {{
  V700HelionovaExplosionEnvelopes._();

  static const double durationSec = 16.0;
  static const int binCount = 128;
  static const double measuredShockPeakSec = {measured_shock_peak_sec:.4f};
  static const bool videoAudioDiscarded = true;

  static const String fullAudioAssetPath =
      'assets/audio/sfx/helionova_nuclear_detonation_som.mp3';
  static const String subAudioAssetPath =
      'assets/audio/sfx/helionova_nuclear_detonation_sub_som.mp3';
  static const String obeliscoImpactAssetPath =
      'assets/audio/sfx/obelisco_helio_sentinela_impact.mp3';

  static const String fullAudioSha256 = '{sha_full}';
  static const String subAudioSha256 = '{sha_sub}';
  static const String obeliscoImpactSha256 = '{sha_impact}';
  static const String legacyObeliscoImpactSha256 =
      '{LEGACY_OBELISCO_IMPACT_SHA256}';

  static final Uint8List fullBandRmsLut = Uint8List.fromList(<int>[
{format_rows(full_lut, '128-bin Full-Band RMS Energy (0..255)')}
  ]);

  static final Uint8List subBassRmsLut = Uint8List.fromList(<int>[
{format_rows(sub_lut, '128-bin Sub-Bass (< 180 Hz) RMS Energy (0..255)')}
  ]);

  static double _sampleLut(Uint8List lut, double elapsedSec) {{
    if (elapsedSec <= 0.0 || elapsedSec >= durationSec) return 0.0;
    final pos = (elapsedSec / durationSec) * (binCount - 1);
    final idx0 = pos.floor();
    final idx1 = idx0 + 1 < binCount ? idx0 + 1 : binCount - 1;
    final frac = pos - idx0;
    final v0 = lut[idx0] / 255.0;
    final v1 = lut[idx1] / 255.0;
    return v0 + (v1 - v0) * frac;
  }}

  /// Normalized `[0.0, 1.0]` full-band acoustic RMS amplitude at [elapsedSec] in `O(1)`.
  static double sampleFullBand(double elapsedSec) =>
      _sampleLut(fullBandRmsLut, elapsedSec);

  /// Normalized `[0.0, 1.0]` sub-bass (`< 180 Hz`) RMS amplitude at [elapsedSec] in `O(1)`.
  static double sampleSubBass(double elapsedSec) =>
      _sampleLut(subBassRmsLut, elapsedSec);

  /// Strictly non-decreasing progressive crater excavation `[0.0, 1.0]` spanning
  /// Phase 2 plasma dome (`1.80s`) through post-shock reveal (`4.85s`).
  static double sampleCraterExcavation(double elapsedSec) {{
    if (elapsedSec <= 1.80) return 0.0;
    if (elapsedSec >= 4.85) return 1.0;
    final u = (elapsedSec - 1.80) / (4.85 - 1.80);
    // Smoothstep + subtle surge acceleration through shockwave arrival
    final smooth = u * u * (3.0 - 2.0 * u);
    return (0.82 * smooth + 0.18 * (u * u)).clamp(0.0, 1.0);
  }}
}}
"""
    with open(OUT_DART, "w", encoding="utf-8", newline="\n") as f:
        f.write(dart_src)

    meta = {
        "sourceAudio": src_mp3,
        "videoAudioUsed": False,
        "durationSec": round(actual_dur, 4),
        "fullDurationSec": round(dur_full, 4),
        "subDurationSec": round(dur_sub, 4),
        "obeliscoImpactDurationSec": round(dur_impact, 4),
        "peakDbfs": round(peak_dbfs, 3),
        "measuredShockPeakSec": round(measured_shock_peak_sec, 4),
        "measuredSubPeakSec": round(measured_sub_peak_sec, 4),
        "fullAudioSha256": sha_full,
        "subAudioSha256": sha_sub,
        "obeliscoImpactSha256": sha_impact,
        "legacyObeliscoImpactSha256": LEGACY_OBELISCO_IMPACT_SHA256,
        "fullBandRmsLut": full_lut,
        "subBassRmsLut": sub_lut,
    }
    with open(OUT_META, "w", encoding="utf-8", newline="\n") as f:
        json.dump(meta, f, indent=2)

    print(f"WROTE_DART={OUT_DART}")
    print(f"WROTE_META={OUT_META}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
