# 🧬 Prancha Oficial & 13 Recortes Isolados — Nyx-Phage (`FactionId.phageVirus`)

Este diretório armazena a prancha enciclopédica oficial de **Nyx-Phage & Enxame Consciente Phage-Omega** (`Nyx_Phage_personagem_e_tropas.jpg`, `2752 × 1536 px`) e os **13 recortes isolados determinísticos (`.png`)** gerados por [`tool/extract_nyx_phage_crops.py`](../../../tool/extract_nyx_phage_crops.py).

> **Documentação Técnica & Lore Completa:**
> - 📖 **[Enciclopédia Oficial: Nyx-Phage & Enxame Consciente Phage-Omega (`docs/NYX_PHAGE_CHARACTER_AND_TROOPS.md`)](../../../docs/NYX_PHAGE_CHARACTER_AND_TROOPS.md)**
> - 🦴 **[Engenharia de Esqueleto 3D, Movimentação Procedural e Programação Dinâmica `O(1)` (`docs/NYX_PHAGE_KINEMATICS_AND_RIGGING.md`)](../../../docs/NYX_PHAGE_KINEMATICS_AND_RIGGING.md)**

---

## 🖼️ Índice dos 13 Recortes Isolados (`isolados/*.png`)

| # | Arquivo Isolado (`.png`) | ID no Catálogo | Nome Oficial | Miniatura |
| :---: | :--- | :---: | :--- | :---: |
| `01` | [`isolados/01_nyx_phage_solo.png`](./isolados/01_nyx_phage_solo.png) | `hero_virus` | **Nyx-Phage (Estado Solo)** | <img src="./isolados/01_nyx_phage_solo.png" width="140" /> |
| `02` | [`isolados/02_nyx_phage_montado.png`](./isolados/02_nyx_phage_montado.png) | `hero_virus` + `mnt_virus` | **Nyx-Phage (Estado Montado)** | <img src="./isolados/02_nyx_phage_montado.png" width="180" /> |
| `03` | [`isolados/03_nyx_phage_supremo.png`](./isolados/03_nyx_phage_supremo.png) | `hero_virus` + `ult_virus` | **Nyx-Phage (Estado Supremo — Halo Ω & Foice)** | <img src="./isolados/03_nyx_phage_supremo.png" width="180" /> |
| `04` | [`isolados/04_mnt_virus_serpente_quantica_helicoide.png`](./isolados/04_mnt_virus_serpente_quantica_helicoide.png) | `mnt_virus` | **Serpente Quântica Helicoide** | <img src="./isolados/04_mnt_virus_serpente_quantica_helicoide.png" width="180" /> |
| `05` | [`isolados/05_bld_virus_vetor_replicante_capside_alfa.png`](./isolados/05_bld_virus_vetor_replicante_capside_alfa.png) | `bld_virus` | **Vetor Replicante Cápside-Alfa** | <img src="./isolados/05_bld_virus_vetor_replicante_capside_alfa.png" width="140" /> |
| `06` | [`isolados/06_mon_virus_aberracao_polimorfica_phage_x.png`](./isolados/06_mon_virus_aberracao_polimorfica_phage_x.png) | `mon_virus` | **Aberração Polimórfica Phage-X** | <img src="./isolados/06_mon_virus_aberracao_polimorfica_phage_x.png" width="140" /> |
| `07` | [`isolados/07_mac_virus_devastador_quimico_capside_pesada.png`](./isolados/07_mac_virus_devastador_quimico_capside_pesada.png) | `mac_virus` | **Devastador Químico Cápside-Pesada** | <img src="./isolados/07_mac_virus_devastador_quimico_capside_pesada.png" width="140" /> |
| `08` | [`isolados/08_air_virus_dispersor_aereo_nuvem_negra.png`](./isolados/08_air_virus_dispersor_aereo_nuvem_negra.png) | `air_virus` | **Dispersor Aéreo Nuvem-Negra** | <img src="./isolados/08_air_virus_dispersor_aereo_nuvem_negra.png" width="140" /> |
| `09` | [`isolados/09_ult_virus_foice_molecular_paciente_zero_omega.png`](./isolados/09_ult_virus_foice_molecular_paciente_zero_omega.png) | `ult_virus` | **Foice Molecular "Paciente Zero-Ω"** | <img src="./isolados/09_ult_virus_foice_molecular_paciente_zero_omega.png" width="140" /> |
| `10` | [`isolados/10_bas_virus_nucleo_incubador_capside_suprema.png`](./isolados/10_bas_virus_nucleo_incubador_capside_suprema.png) | `bas_virus` | **Núcleo Incubador Cápside-Suprema** | <img src="./isolados/10_bas_virus_nucleo_incubador_capside_suprema.png" width="140" /> |
| `11` | [`isolados/11_rea_virus_silo_pandemico_nanoviral_omega.png`](./isolados/11_rea_virus_silo_pandemico_nanoviral_omega.png) | `rea_virus` | **Silo Pandêmico Nanoviral-Ω** | <img src="./isolados/11_rea_virus_silo_pandemico_nanoviral_omega.png" width="140" /> |
| `12` | [`isolados/12_str_crystal_virus_cristal_nanoviral_capside_omega.png`](./isolados/12_str_crystal_virus_cristal_nanoviral_capside_omega.png) | `str_crystal_virus` | **Cristal Nanoviral Cápside-Ω** | <img src="./isolados/12_str_crystal_virus_cristal_nanoviral_capside_omega.png" width="140" /> |
| `13` | [`isolados/13_wep_virus_torre_injetora_de_nanovirus.png`](./isolados/13_wep_virus_torre_injetora_de_nanovirus.png) | `wep_virus` | **Torre Injetora de Nanovírus** | <img src="./isolados/13_wep_virus_torre_injetora_de_nanovirus.png" width="140" /> |

---

## 🔁 Reprodução Determinística

```powershell
python tool/extract_nyx_phage_crops.py
```

> **Nota de Engenharia:** Os arquivos em `REFERENCIAS/` servem exclusivamente à documentação visual no GitHub e auditoria de arte; **não** são incluídos na seção `assets:` do `pubspec.yaml`, mantendo os binários WebAssembly, Android APK e iOS IPA ultra-enxutos.
