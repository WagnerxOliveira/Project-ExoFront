#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — Studio Voice Pipeline for Aurelio Vance (solarHuman)
====================================================================================
Synthesizes and masters the canonical Portuguese (pt-BR) battle cry of Aurelio Vance
("Pela mente humana eterna — avante às veias solares!") following the official
Helioprisma vocal architecture:
  - Voice base: pt-BR-AntonioNeural (2-act direction: noble empathetic oath ->
    300ms synaptic caesura -> radiant tactical advance command)
  - Surgical EQ: 85 Hz HPF, baritone warmth (+1.4 dB @ 190 Hz), mud trim (-1.3 dB @ 420 Hz),
    presence (+1.8 dB @ 2.9 kHz), solar air shelf (+2.5 dB > 6.5 kHz)
  - Symbiotic Ethical AI Layer: duplicate @ -18 dB, +12 semitones (formant-preserved),
    280 Hz HPF + 4 kHz LPF, slow stereo chorus (92% organic human / 8% crystalline halo)
  - Crystalline Shimmer Reverb: stereo convolution IR (25ms pre-delay, 0.85s T60 decay, ~12% wet)
  - Neuro-Solar Dadd9 Harmonic Bed + luminous chime bloom on the final word "solares!"
  - Broadcast loudness mastering: -14 LUFS / -1.0 dBTP (EBU R128)

Outputs:
  - assets/audio/voices/aurelio_vance_battle_cry.mp3  (44.1 kHz stereo 128 kbps, game asset)
  - Optional studio master WAV (48 kHz 16-bit PCM) via --master-wav <path>
"""

import argparse
import asyncio
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

import edge_tts

SR = 48000
VOICE = "pt-BR-AntonioNeural"
ACT1_TEXT = "Pela mente humana eterna!"
ACT2_TEXT = "Avante às veias solares!"
CAESURA_MS = 300


async def _synthesize_acts(act1_path: str, act2_path: str) -> None:
    c1 = edge_tts.Communicate(
        ACT1_TEXT, VOICE, rate="-3%", pitch="-1Hz", volume="+0%"
    )
    await c1.save(act1_path)

    c2 = edge_tts.Communicate(
        ACT2_TEXT, VOICE, rate="+3%", pitch="+3Hz", volume="+12%"
    )
    await c2.save(act2_path)


def _write_stereo_wav(path: str, left: list[float], right: list[float], sr: int = SR) -> None:
    n = min(len(left), len(right))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray(n * 4)
        for i in range(n):
            lv = max(-1.0, min(1.0, left[i]))
            rv = max(-1.0, min(1.0, right[i]))
            struct.pack_into("<hh", frames, i * 4, int(lv * 32767), int(rv * 32767))
        wf.writeframes(frames)


def _build_shimmer_ir(path: str) -> None:
    """Stereo crystalline convolution IR: 25ms pre-delay, 0.85s T60 decay."""
    dur = 1.15
    n = int(SR * dur)
    pre = int(SR * 0.025)
    tau = 0.85 / 6.907755
    rng = random.Random(302101)
    left = [0.0] * n
    right = [0.0] * n

    early = [
        (0.025, 0.45, 0.30),
        (0.033, 0.28, 0.42),
        (0.044, 0.32, 0.24),
        (0.058, 0.22, 0.29),
    ]
    for t_s, gl, gr in early:
        idx = int(t_s * SR)
        if idx < n:
            left[idx] += gl
            right[idx] += gr

    lp_l = 0.0
    lp_r = 0.0
    for i in range(pre, n):
        t = (i - pre) / SR
        env = math.exp(-t / tau)
        fade = min(1.0, t / 0.020)
        wl = rng.random() * 2.0 - 1.0
        wr = rng.random() * 2.0 - 1.0
        alpha = 0.35 * math.exp(-t * 1.4) + 0.12
        lp_l += alpha * (wl - lp_l)
        lp_r += alpha * (wr - lp_r)
        left[i] += lp_l * env * fade * 0.28
        right[i] += lp_r * env * fade * 0.28

    peak = max(max(abs(x) for x in left), max(abs(x) for x in right), 1e-6)
    scale = 0.65 / peak
    _write_stereo_wav(path, [x * scale for x in left], [x * scale for x in right])


def _build_dadd9_bed(path: str, total_dur: float, climax_sec: float) -> None:
    """Subtle Neuro-Solar Dadd9 chord pad + final luminous chime on 'solares!'."""
    n = int(SR * total_dur)
    left = [0.0] * n
    right = [0.0] * n

    chord_freqs = [
        (146.83, 0.26, 0.0),    # D3
        (220.00, 0.22, -0.15),  # A3
        (293.66, 0.24, 0.15),   # D4
        (329.63, 0.18, -0.35),  # E4 (add9)
        (369.99, 0.17, 0.35),   # F#4
        (440.00, 0.13, -0.45),  # A4
        (659.25, 0.08, 0.45),   # E5
    ]
    chime_freqs = [
        (440.00, 0.12, -0.25),  # A4
        (587.33, 0.16, 0.25),   # D5
        (659.25, 0.14, -0.40),  # E5
        (739.99, 0.11, 0.40),   # F#5
        (880.00, 0.08, 0.0),    # A5
    ]

    two_pi = 2.0 * math.pi
    for i in range(n):
        t = i / SR
        pad_env = (t / 0.085) if t < 0.085 else math.exp(-(t - 0.085) / 1.32)
        shimmer_mod = 0.88 + 0.12 * math.sin(two_pi * 1.8 * t)

        sl = 0.0
        sr_v = 0.0
        for f, amp, pan in chord_freqs:
            v_l = math.sin(two_pi * (f - 0.18 * pan) * t) + 0.16 * math.sin(two_pi * (f * 2.0) * t)
            v_r = math.sin(two_pi * (f + 0.18 * pan) * t) + 0.16 * math.sin(two_pi * (f * 2.0) * t)
            sl += v_l * amp * (0.5 - 0.5 * pan) * pad_env * shimmer_mod
            sr_v += v_r * amp * (0.5 + 0.5 * pan) * pad_env * shimmer_mod

        if t >= climax_sec:
            tc = t - climax_sec
            chime_env = min(1.0, tc / 0.055) * math.exp(-tc / 0.65)
            for f, amp, pan in chime_freqs:
                v_l = math.sin(two_pi * (f - 0.25 * pan) * tc)
                v_r = math.sin(two_pi * (f + 0.25 * pan) * tc)
                sl += v_l * amp * (0.5 - 0.5 * pan) * chime_env
                sr_v += v_r * amp * (0.5 + 0.5 * pan) * chime_env

        if t > total_dur - 0.18:
            tail = max(0.0, (total_dur - t) / 0.18)
            sl *= tail
            sr_v *= tail

        left[i] = sl * 0.42
        right[i] = sr_v * 0.42

    _write_stereo_wav(path, left, right)


def _probe_duration(path: str) -> float:
    res = subprocess.run(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            path,
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    return float(res.stdout.strip())


def build_voice(out_mp3: str, master_wav: str | None = None) -> None:
    os.makedirs(os.path.dirname(os.path.abspath(out_mp3)), exist_ok=True)
    if master_wav:
        os.makedirs(os.path.dirname(os.path.abspath(master_wav)), exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="aurelio_voice_") as tmp:
        act1 = os.path.join(tmp, "act1.mp3")
        act2 = os.path.join(tmp, "act2.mp3")
        dry_wav = os.path.join(tmp, "dry_stitched.wav")
        ir_wav = os.path.join(tmp, "shimmer_ir.wav")
        bed_wav = os.path.join(tmp, "dadd9_bed.wav")
        wav_target = master_wav or os.path.join(tmp, "master.wav")

        asyncio.run(_synthesize_acts(act1, act2))

        fc_stitch = (
            f"[0:a]aresample={SR},aformat=channel_layouts=stereo,"
            f"silenceremove=start_periods=1:start_silence=0.015:start_threshold=-46dB,"
            f"areverse,silenceremove=start_periods=1:start_silence=0.015:start_threshold=-46dB,areverse,"
            f"adelay=70|70,apad=pad_dur={CAESURA_MS / 1000.0}[a1];"
            f"[1:a]aresample={SR},aformat=channel_layouts=stereo,"
            f"silenceremove=start_periods=1:start_silence=0.015:start_threshold=-46dB,"
            f"areverse,silenceremove=start_periods=1:start_silence=0.015:start_threshold=-46dB,areverse,"
            f"volume=1.12,apad=pad_dur=0.82[a2];"
            f"[a1][a2]concat=n=2:v=0:a=1[out]"
        )
        subprocess.run(
            ["ffmpeg", "-y", "-i", act1, "-i", act2, "-filter_complex", fc_stitch, "-map", "[out]", dry_wav],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

        total_dur = _probe_duration(dry_wav)
        climax_sec = max(1.85, total_dur - 1.18)
        _build_shimmer_ir(ir_wav)
        _build_dadd9_bed(bed_wav, total_dur, climax_sec)

        fc_master = (
            "[0:a]highpass=f=85:poles=2,"
            "equalizer=f=190:t=q:w=1.2:g=1.4,"
            "equalizer=f=420:t=q:w=1.6:g=-1.3,"
            "equalizer=f=2900:t=q:w=1.4:g=1.8,"
            "treble=g=2.5:f=6500:t=q:w=0.7,"
            "acompressor=threshold=-18dB:ratio=2.8:attack=8:release=90:makeup=2,"
            "asplit=3[v_main][v_ai_in][v_rev_in];"

            "[v_ai_in]rubberband=pitch=2.0:formant=preserved,"
            "highpass=f=280:poles=2,lowpass=f=4000:poles=2,"
            "chorus=0.55:0.85:42|58:0.35|0.25:0.22|0.17:1.8|2.2,"
            "volume=-18dB,asplit=2[v_ai_mix][v_ai_rev];"

            "[v_rev_in][v_ai_rev]amix=inputs=2:duration=first:normalize=0[rev_src];"
            "[rev_src][1:a]afir=dry=0:wet=10,highpass=f=220,lowpass=f=9500,volume=0.14[v_shimmer];"

            "[2:a]volume=-19.5dB[bed];"

            "[v_main][v_ai_mix][v_shimmer][bed]amix=inputs=4:duration=first:normalize=0,"
            "alimiter=limit=0.92:attack=3:release=40,"
            "loudnorm=I=-14:TP=-1.0:LRA=9[master]"
        )
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-i",
                dry_wav,
                "-i",
                ir_wav,
                "-i",
                bed_wav,
                "-filter_complex",
                fc_master,
                "-map",
                "[master]",
                "-ar",
                str(SR),
                "-c:a",
                "pcm_s16le",
                wav_target,
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        subprocess.run(
            ["ffmpeg", "-y", "-i", wav_target, "-ar", "44100", "-ac", "2", "-b:a", "128k", out_mp3],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        print(
            f"Built Aurelio Vance voice: {out_mp3} ({total_dur:.2f}s, {os.path.getsize(out_mp3)} bytes)"
        )
        if master_wav:
            print(f"Studio Master WAV: {master_wav} ({os.path.getsize(master_wav)} bytes)")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Aurelio Vance studio battle cry voice.")
    parser.add_argument(
        "--out-mp3",
        default=os.path.join("assets", "audio", "voices", "aurelio_vance_battle_cry.mp3"),
        help="Output game asset MP3 path.",
    )
    parser.add_argument(
        "--master-wav",
        default=None,
        help="Optional 48 kHz 16-bit PCM WAV studio master output path.",
    )
    args = parser.parse_args()
    build_voice(args.out_mp3, args.master_wav)


if __name__ == "__main__":
    main()
