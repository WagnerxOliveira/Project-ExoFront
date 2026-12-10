#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 (v6.5.0+43)
Pure-stdlib DSP synthesizer + ffmpeg MP3 encoder for the exclusive active defense
voltaic arc discharge sounds of Aurélio Vance's Cidadela Noosférica Lumina (`bas_solar`):
  - `assets/audio/sfx/bas_solar_voltaic_arc.mp3`  (standard `-120` crystalline arc crack)
  - `assets/audio/sfx/bas_solar_voltaic_crit.mp3` (overcharged `-135/-145 CRIT` radiant volley)
"""

import math
import os
import random
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "audio" / "sfx"
SR = 44100


def clamp(x: float, lo: float = -1.0, hi: float = 1.0) -> float:
    return lo if x < lo else (hi if x > hi else x)


def synth_voltaic(duration: float, crit: bool, seed: int) -> list[float]:
    rng = random.Random(seed)
    n = int(SR * duration)
    out = [0.0] * n
    lp1 = 0.0
    hp_prev = 0.0
    hp_out = 0.0

    # Helioprism crystalline harmonic signature (D major / suspended luminous fifths)
    freqs = (587.33, 880.00, 1174.66, 1760.00, 2637.02) if crit else (523.25, 783.99, 1046.50, 1567.98)
    crackle_times = [0.0, 0.014, 0.032, 0.056, 0.088, 0.126]
    if crit:
        crackle_times += [0.008, 0.024, 0.044, 0.072, 0.108, 0.155, 0.195]

    for i in range(n):
        t = i / SR
        white = rng.uniform(-1.0, 1.0)

        # Band-pass filtered crisp electrical spark texture
        hp_out = 0.86 * (hp_out + white - hp_prev)
        hp_prev = white
        lp1 += 0.34 * (hp_out - lp1)

        # Instant 0ms ionization snap transient
        snap = math.exp(-t * (68.0 if crit else 82.0)) * (white * 0.92 + math.sin(math.tau * (1900.0 * math.exp(-t * 28.0)) * t) * 0.65)

        # Sub-electric plasma thump (warm weight without muddiness)
        sub_f = (165.0 if crit else 142.0) * math.exp(-t * 15.0) + 46.0
        sub = math.sin(math.tau * sub_f * t) * math.exp(-t * (14.5 if crit else 18.5)) * (0.58 if crit else 0.42)

        # Discrete high-voltage zig-zag crackle micro-bursts
        burst_env = math.exp(-t * (7.8 if crit else 10.5)) * 0.45
        for ct in crackle_times:
            dt = t - ct
            if 0.0 <= dt < 0.024:
                burst_env += math.exp(-dt * 190.0) * (0.78 if crit else 0.58)
        buzz = math.tanh(math.sin(math.tau * (120.0 + 40.0 * math.sin(t * 70.0)) * t) * 2.8) * 0.18
        arc = (lp1 * 1.65 + buzz) * burst_env

        # Radiant Helioprism golden-crystal overtone resonance
        shimmer = 0.0
        for fi, f0 in enumerate(freqs):
            f = f0 * (1.0 + 0.012 * math.sin(math.tau * (11.0 + fi * 3.1) * t) + (0.04 * math.exp(-t * 32.0) if crit else 0.0))
            env = math.exp(-t * (5.2 + fi * 1.45)) * (0.20 / (1.0 + fi * 0.42))
            shimmer += math.sin(math.tau * f * t) * env

        # Soft high-frequency sweep glide
        sweep_f = (3200.0 if crit else 2500.0) * math.exp(-t * 9.5) + 420.0
        sweep = math.sin(math.tau * sweep_f * t) * math.exp(-t * 16.0) * (0.28 if crit else 0.20)

        sample = snap * (0.78 if crit else 0.68) + sub + arc + shimmer * (1.42 if crit else 1.0) + sweep
        # Gentle tail fade to absolute zero (click-free loop/stop)
        if t > duration - 0.045:
            sample *= max(0.0, (duration - t) / 0.045)
        out[i] = math.tanh(sample * (1.45 if crit else 1.25))

    peak = max(abs(v) for v in out) or 1.0
    target_peak = 0.90 if crit else 0.80
    scale = target_peak / peak
    return [clamp(v * scale) for v in out]


def write_mp3(samples: list[float], out_path: Path):
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav_path = os.path.join(td, "tmp.wav")
        with wave.open(wav_path, "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            raw = struct.pack(f"<{len(samples)}h", *(int(s * 32767.0) for s in samples))
            wf.writeframes(raw)
        cmd = [
            "ffmpeg",
            "-y",
            "-loglevel",
            "error",
            "-i",
            wav_path,
            "-af",
            "loudnorm=I=-14:TP=-1.5:LRA=7",
            "-c:a",
            "libmp3lame",
            "-b:a",
            "128k",
            str(out_path),
        ]
        subprocess.run(cmd, check=True)


def main():
    arc = synth_voltaic(duration=0.40, crit=False, seed=65001)
    crit = synth_voltaic(duration=0.52, crit=True, seed=65002)
    p_arc = OUT_DIR / "bas_solar_voltaic_arc.mp3"
    p_crit = OUT_DIR / "bas_solar_voltaic_crit.mp3"
    write_mp3(arc, p_arc)
    write_mp3(crit, p_crit)
    print(f"Generated {p_arc.name} ({p_arc.stat().st_size} bytes)")
    print(f"Generated {p_crit.name} ({p_crit.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
