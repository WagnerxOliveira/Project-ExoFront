#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — Automated Character Voice Mastering Pipeline (v5.5.0+32)

Ingests raw studio `.wav` recordings from `audios/personagens/<character>/`, applies
broadcast EBU R128 loudness normalization (`loudnorm=I=-16:TP=-1.5:LRA=11`) and gentle
dead-air edge trimming without clipping consonant attacks or natural breaths, and exports
crisp `44.1 kHz` `128 kbps` MP3 voice clips to `assets/audio/voices/`.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "audios" / "personagens"
OUT_DIR = ROOT / "assets" / "audio" / "voices"

CANONICAL_CLIP_MAP: list[tuple[str, str]] = [
    # Aurélio Vance (FactionId.solarHuman — 4 studio WAVs)
    ("aurelio_vance/aurelio_vance_veias_solares_master.wav", "aurelio_0_veias_solares.mp3"),
    ("aurelio_vance/aurelio_vance_egam_a_cupula_refrativa.wav", "aurelio_1_cupula_refrativa.mp3"),
    ("aurelio_vance/aurelio_vance_mantenham_os_domos_acesos.wav", "aurelio_2_domos_acesos.mp3"),
    ("aurelio_vance/aurelio_vance_tres_correntes_em_sintonia.wav", "aurelio_3_tres_correntes.mp3"),
    # AXIOM-0 (FactionId.axiomMachine — 4 studio WAVs)
    ("axiom_0/axiom_0_calculo_concluido_master.wav", "axiom_0_calculo_concluido.mp3"),
    ("axiom_0/axiom_0_entropia_anulada.wav", "axiom_1_entropia_anulada.mp3"),
    ("axiom_0/axiom_0_frequencia_cardiaca_preservada.wav", "axiom_2_frequencia_cardiaca.mp3"),
    ("axiom_0/axiom_0_horizonte_de_eventos_acoplado.wav", "axiom_3_horizonte_eventos.mp3"),
    # Valéria Kross (FactionId.chromeCyborg — 4 studio WAVs)
    ("valeria_kross/valeria_kross_sangue_quente_master.wav", "valeria_0_sangue_quente.mp3"),
    ("valeria_kross/valeria_kross_forjas_de_ascensão_acesas.wav", "valeria_1_forjas_ascensao.mp3"),
    ("valeria_kross/valeria_kross_nem_carne_fragil.wav", "valeria_2_nem_carne_fragil.mp3"),
    ("valeria_kross/valeria_kross_reator_no_limite.wav", "valeria_3_reator_no_limite.mp3"),
    # Zha'Kael (FactionId.astralAlien — 4 studio WAVs, v6.0.0+38)
    ("zha_kael/zha_kael_estrelas_reclamam_master.wav", "zhakael_0_estrelas_reclamam.mp3"),
    ("zha_kael/zha_kael_peguem_o_veu_de_auriga.wav", "zhakael_1_veu_de_auriga.mp3"),
    ("zha_kael/zha_kael_quatrocentos_anos_carregamos_um_sol_morto.wav", "zhakael_2_sol_morto.mp3"),
    ("zha_kael/zha_kael_quatro_seculos_de_silencio_terminam.wav", "zhakael_3_silencio_termina.mp3"),
    # Krag'Mora (FactionId.gaiaMonster — 4 studio WAVs, v6.0.0+38)
    ("krag_mora/krag_mora_terra_ruge.wav", "kragmora_0_terra_ruge.mp3"),
    ("krag_mora/krag_mora_tres_raizes_despertam.wav", "kragmora_1_tres_raizes.mp3"),
    ("krag_mora/krag_mora_a_floresta_lembra.wav", "kragmora_2_floresta_lembra.mp3"),
    ("krag_mora/krag_mora_abram_a_crosta_em_magma.wav", "kragmora_3_crosta_magma.mp3"),
    # Nyx-Phage (FactionId.phageVirus — 4 studio WAVs, v6.0.0+38)
    ("Nyx_Phage/nyx_phage_codigo_vivo_master.wav", "nyxphage_0_codigo_vivo.mp3"),
    ("Nyx_Phage/nyx_phage_dissolvam_as_fronteiras.wav", "nyxphage_1_dissolvam_fronteiras.mp3"),
    ("Nyx_Phage/nyx_phage_ninguem_mais_morrera_sozinho.wav", "nyxphage_2_ninguem_sozinho.mp3"),
    ("Nyx_Phage/nyx_phage_seu_coro_solar_ainda_teme_a_uniao.wav", "nyxphage_3_coro_solar.mp3"),
]

# All 6 playable Sovereigns now have explicit canonical studio WAV mappings above!
FUTURE_FOLDERS: dict[str, str] = {}


def resolve_ffmpeg() -> str:
    found = shutil.which("ffmpeg")
    if found:
        return found
    winget_link = Path(os.environ.get("LOCALAPPDATA", "")) / "Microsoft" / "WinGet" / "Links" / "ffmpeg.exe"
    if winget_link.exists():
        return str(winget_link)
    raise RuntimeError("ffmpeg executable not found on PATH or WinGet Links.")


def master_wav_to_mp3(ffmpeg_bin: str, src_wav: Path, dst_mp3: Path) -> None:
    dst_mp3.parent.mkdir(parents=True, exist_ok=True)
    # Gentle edge dead-silence trim (-52dB threshold with 45ms cushion) + EBU R128 broadcast normalization
    af_chain = (
        "silenceremove=start_periods=1:start_silence=0.045:start_threshold=-52dB,"
        "areverse,"
        "silenceremove=start_periods=1:start_silence=0.065:start_threshold=-52dB,"
        "areverse,"
        "loudnorm=I=-16:TP=-1.5:LRA=11"
    )
    cmd = [
        ffmpeg_bin,
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(src_wav),
        "-af",
        af_chain,
        "-ar",
        "44100",
        "-ac",
        "1",
        "-c:a",
        "libmp3lame",
        "-b:a",
        "128k",
        str(dst_mp3),
    ]
    subprocess.run(cmd, check=True)


def main() -> int:
    ffmpeg_bin = resolve_ffmpeg()
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    processed = 0
    for rel_src, out_name in CANONICAL_CLIP_MAP:
        src_path = SRC_DIR / rel_src
        if not src_path.exists():
            print(f"[WARN] Missing expected WAV: {src_path}", file=sys.stderr)
            continue
        dst_path = OUT_DIR / out_name
        master_wav_to_mp3(ffmpeg_bin, src_path, dst_path)
        size_kb = dst_path.stat().st_size / 1024.0
        print(f"[OK] {rel_src} -> {out_name} ({size_kb:.1f} KB)")
        processed += 1

    # Auto-ingest any new WAV drops inside future character directories
    for folder_name, prefix in FUTURE_FOLDERS.items():
        char_dir = SRC_DIR / folder_name
        if not char_dir.exists():
            continue
        wavs = sorted(char_dir.glob("*.wav"))
        for idx, wav_path in enumerate(wavs):
            stem_slug = wav_path.stem.lower().replace(" ", "_")
            out_name = f"{prefix}_{idx}_{stem_slug}.mp3"
            dst_path = OUT_DIR / out_name
            master_wav_to_mp3(ffmpeg_bin, wav_path, dst_path)
            size_kb = dst_path.stat().st_size / 1024.0
            print(f"[AUTO-OK] {wav_path.name} -> {out_name} ({size_kb:.1f} KB)")
            processed += 1

    print(f"Done. Mastered {processed} studio character voice clip(s) into {OUT_DIR}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
