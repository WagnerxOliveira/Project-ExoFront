# 🧬 Catálogo Técnico Completo — TERRAVEIN: SOVEREIGNS OF 3021 (`v5.1.0`)

> Catálogo determinístico oficial ([`assets/data/game_objects.json`](../assets/data/game_objects.json), checksum FNV-1a `#cee1f8ec`) contendo **83 entidades modeladas em 3D** distribuídas entre as **6 Classes Jogáveis de Soberano** e o **Ecossistema da Terra 3021**.

---

## 👑 Matriz 3D das 6 Classes Jogáveis (Soberanos da Terra 3021)

| Classe / Facção | Soberano | Base 3D & Usina-Hangar 3D | Construtor 3D | Montaria 3D | Monstro / Vírus 3D | Tank Pesado 3D | Nave Aérea 3D | Arma Suprema (3+💎) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Arconte Neuro-Solar (Humano com IA)** | **[Aurélio Vance](./AURELIO_VANCE_DOSSIER.md)** ([Rig 3D DP](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md)) | Cidadela Noosférica Lumina / Usina Helioprisma de Torres Gêmeas | Engenheiro Sináptico Lúmen-4 | Grifo Fotônico Aether-IX | Serafim de Plasma Vivente | Colosso Prisma-Titã MK-IX | Interceptador Delta Hélios-V | **Lança Orbital "Alvorada-Ω"** |
| **Demiurgo Sintético (Máquina com IA)** | **[AXIOM-0](./AXIOM_0_DOSSIER_AND_TROOPS.md)** ([Rig 3D DP](./AXIOM_0_SKELETON_AND_MOVEMENT.md)) | Forja Matricial Omni-Core / Reator Quântico de Esferas Duplas | Drone Arquimedes-X | Corcel Mag-Lev Tesseract | Aracno-Chaos Polimórfico | Aniquilador Hexa-Goliath | Bombardeiro Manta Cálculo-Zero | **Canhão de Horizonte "Kronos-Null"** |
| **Valquíria Biomecânica (Ciborgue com IA)** | **[Valéria Kross](./CHROME_VALKYRIE_DOSSIER.md)** ([Rig 3D DP](./CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md)) | Bastião Biomecânico Valhala-Prime / Heliporto Termo-Nuclear Valquíria-H | Tecno-Forjador Vulcano-7 | Lobo Blindado Fenrir-V8 | Quimera Cromo-Carniceira | Mecha Assaltante Centurião-Valkyr | Gunship Rotor-Duplo Valquíria-H | **Alabarda Termo-Cinética "Ragnarok-Prime"** |
| **Soberano Dimensional (Alienígena)** | **[Zha'Kael](./ZHA_KAEL_CONCLAVE_VEYR.md)** ([Rig 3D DP](./ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md)) | Pináculo Dimensional Zênite-Veyr / Matriz Anelar de Plasma-Veyr | Tecelão Astral Acólito-9 | Arraia Celeste Nebulosa-X | Leviatã do Vácuo Estelar | Trípode Gravitacional Arconte-Veyr | Cruzador de Dobra Áuriga-IX | **Cetro de Quasar "Estrela de Veyr"** |
| **Titã Bio-Senciente (Monstro Inteligente)** | **[Krag'Mora](./KRAG_MORA_DOSSIER.md)** ([Rig 3D DP](./KRAG_MORA_KINEMATICS_AND_SKELETON.md)) | Catedral-Ninho Bio-Gênese / Abóbada Incubadora Trovão-Vivo | Simbionte Construtor Larva-Mestre | Behemoth Escama-Trovão | Carnifex Dracônico Esmeralda | Morteiro Vivo Carapaça-Titã | Wyvern Bio-Elétrico Trovão-Verde | **Canhão Simbiótico "Coração de Gaia"** |
| **Consciência Pandêmica (Vírus Quântico)** | **[Nyx-Phage](./NYX_PHAGE_CHARACTER_AND_TROOPS.md)** ([Rig 3D DP](./NYX_PHAGE_KINEMATICS_AND_RIGGING.md)) | Núcleo Incubador Cápside-Suprema / Silo Pandêmico Nanoviral-Ω | Vetor Replicante Cápside-Alfa | Serpente Quântica Helicoide | Aberração Polimórfica Phage-X | Devastador Químico Cápside-Pesada | Dispersor Aéreo Nuvem-Negra | **Foice Molecular "Paciente Zero-Ω"** |

---

## 🎙️ Gritos de Guerra em Português (`pt-BR`)

- **Aurélio Vance** (*Ordem Noosférica Helioprisma*): *"Pela mente humana eterna — avante às veias solares!"*
- **AXIOM-0** (*Domínio Soberano Axiom-Zero*): *"Cálculo concluído — a Terra curvar-se-á às máquinas!"*
- **Valéria Kross** (*Legião Cromo-Valquíria*): *"Sangue quente e aço frio — avancem sem piedade!"*
- **Zha'Kael** (*Conclave Astral de Veyr*): *"As estrelas reclamam este mundo — marchemos pelo cosmos!"*
- **Krag'Mora** (*Prole Senciente Gaia-Feral*): *"A Terra ruge por nossas presas — esmaguem os invasores!"*
- **Nyx-Phage** (*Enxame Consciente Phage-Omega*): *"Nós somos o código vivo — espalhem a infecção perfeita!"*

---

## 📋 Lista Técnica Completa (83 Objetos • Checksum `#cee1f8ec`)

| ID | Nome | Facção | Categoria | Mana | Cristais Req. | HP / Escudo | Dano | Build Ticks |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `prj_std_solar` | **Pulso Energético Solar** | `solarHuman` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_ult_solar` | **Disparo Supremo Orbital "Alvorada-Ω"** | `solarHuman` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_std_axiom` | **Pulso Gauss-Quântico Axiom** | `axiomMachine` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_ult_axiom` | **Disparo Supremo Orbital/Horizonte "Kronos-Null"** | `axiomMachine` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_std_cyborg` | **Pulso Termo-Cinético Cromo** | `chromeCyborg` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_ult_cyborg` | **Disparo Supremo — Alabarda Termo-Cinética "Ragnarok-Prime"** | `chromeCyborg` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_std_alien` | **Pulso de Antimatéria Astral** | `astralAlien` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_ult_alien` | **Disparo Supremo Quasar "Estrela de Veyr"** | `astralAlien` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_std_gaia` | **Espinho Bio-Elétrico Neuro-Ácido** | `gaiaMonster` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_ult_gaia` | **Meteoro Bio-Vulcânico "Coração de Gaia"** | `gaiaMonster` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_std_virus` | **Esporo Quântico Nanoviral** | `phageVirus` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `prj_ult_virus` | **Rasgo Molecular "Paciente Zero-Ω"** | `phageVirus` | `projectile` | 0 | 0 | 1 / 0 | 0 | 0 |
| `res_terravein_node` | **Santuário de Cristal da Veia (TerraVein Socket)** | `neutral` | `resourceNode` | 0 | 0 | 9999 / 0 | 0 | 0 |
| `obs_techno_tree` | **Árvore Tecno-Botânica Bioluminescente** | `neutral` | `obstacle` | 0 | 0 | 4000 / 0 | 0 | 0 |
| `obs_crystal_water` | **Espelho d'Água Hiper-Cristalino** | `neutral` | `obstacle` | 0 | 0 | 9999 / 0 | 0 | 0 |
| `obs_habitat_dome_3021` | **Domo Residencial Solar-3021** | `neutral` | `obstacle` | 0 | 0 | 6000 / 0 | 0 | 0 |
| `obs_tech_arch_3021` | **Arco Relíquia de Ressonância Quântica** | `neutral` | `obstacle` | 0 | 0 | 8000 / 0 | 0 | 0 |
| `hero_solar` | **Aurélio Vance** | `solarHuman` | `commander` | 300 | 0 | 3500 / 1450 | 50 | 80 |
| `bas_solar` | **Cidadela Noosférica Lumina** | `solarHuman` | `structure` | 320 | 0 | 2600 / 600 | 26 | 440 |
| `rea_solar` | **Usina Helioprisma de Torres Gêmeas** | `solarHuman` | `structure` | 195 | 1 | 1800 / 450 | 20 | 320 |
| `str_crystal_solar` | **Cristal Solar Helioprisma** | `solarHuman` | `structure` | 110 | 0 | 1150 / 350 | 0 | 180 |
| `bld_solar` | **Engenheiro Sináptico Lúmen-4** | `solarHuman` | `harvester` | 100 | 1 | 580 / 220 | 14 | 48 |
| `mnt_solar` | **Grifo Fotônico Aether-IX** | `solarHuman` | `mount` | 155 | 1 | 900 / 480 | 32 | 58 |
| `mon_solar` | **Serafim de Plasma Vivente** | `solarHuman` | `monster` | 145 | 1 | 780 / 440 | 33 | 52 |
| `mac_solar` | **Colosso Prisma-Titã MK-IX** | `solarHuman` | `machine` | 240 | 2 | 1540 / 660 | 76 | 80 |
| `air_solar` | **Interceptador Delta Hélios-V** | `solarHuman` | `aircraft` | 215 | 2 | 1020 / 540 | 52 | 70 |
| `wep_solar` | **Obelisco Refrator Hélio-Sentinela** | `solarHuman` | `structure` | 135 | 1 | 1100 / 340 | 40 | 240 |
| `ult_solar` | **Lança Orbital "Alvorada-Ω"** | `solarHuman` | `ultimateWeapon` | 380 | 3 | 600 / 400 | 82 | 110 |
| `hero_axiom` | **AXIOM-0** | `axiomMachine` | `commander` | 300 | 0 | 4100 / 950 | 56 | 80 |
| `bas_axiom` | **Forja Matricial Omni-Core** | `axiomMachine` | `structure` | 320 | 0 | 2600 / 600 | 26 | 440 |
| `rea_axiom` | **Reator Quântico de Esferas Duplas** | `axiomMachine` | `structure` | 195 | 1 | 1800 / 450 | 20 | 320 |
| `str_crystal_axiom` | **Cristal Quântico Tesseract** | `axiomMachine` | `structure` | 110 | 0 | 1150 / 350 | 0 | 180 |
| `bld_axiom` | **Drone Arquimedes-X** | `axiomMachine` | `harvester` | 100 | 1 | 620 / 180 | 14 | 48 |
| `mnt_axiom` | **Corcel Mag-Lev Tesseract** | `axiomMachine` | `mount` | 155 | 1 | 1040 / 360 | 32 | 58 |
| `mon_axiom` | **Aracno-Chaos Polimórfico** | `axiomMachine` | `monster` | 145 | 1 | 960 / 300 | 32 | 52 |
| `mac_axiom` | **Aniquilador Hexa-Goliath** | `axiomMachine` | `machine` | 240 | 2 | 1800 / 520 | 72 | 80 |
| `air_axiom` | **Bombardeiro Manta Cálculo-Zero** | `axiomMachine` | `aircraft` | 215 | 2 | 1180 / 440 | 57 | 70 |
| `wep_axiom` | **Torre Gauss Tesselada MK-XII** | `axiomMachine` | `structure` | 135 | 1 | 1100 / 340 | 40 | 240 |
| `ult_axiom` | **Canhão de Horizonte "Kronos-Null"** | `axiomMachine` | `ultimateWeapon` | 380 | 3 | 600 / 400 | 85 | 110 |
| `hero_cyborg` | **Valéria Kross** | `chromeCyborg` | `commander` | 300 | 0 | 3900 / 900 | 44 | 80 |
| `bas_cyborg` | **Bastião Biomecânico Valhala-Prime** | `chromeCyborg` | `structure` | 320 | 0 | 2600 / 600 | 26 | 440 |
| `rea_cyborg` | **Heliporto Termo-Nuclear Valquíria-H** | `chromeCyborg` | `structure` | 195 | 1 | 1800 / 450 | 20 | 320 |
| `str_crystal_cyborg` | **Cristal Termo-Cromo Rubro** | `chromeCyborg` | `structure` | 110 | 0 | 1150 / 350 | 0 | 180 |
| `bld_cyborg` | **Tecno-Forjador Vulcano-7** | `chromeCyborg` | `harvester` | 100 | 1 | 620 / 180 | 14 | 48 |
| `mnt_cyborg` | **Lobo Blindado Fenrir-V8** | `chromeCyborg` | `mount` | 155 | 1 | 1020 / 320 | 33 | 58 |
| `mon_cyborg` | **Quimera Cromo-Carniceira** | `chromeCyborg` | `monster` | 145 | 1 | 880 / 300 | 34 | 52 |
| `mac_cyborg` | **Mecha Assaltante Centurião-Valkyr** | `chromeCyborg` | `machine` | 240 | 2 | 1620 / 520 | 78 | 80 |
| `air_cyborg` | **Gunship Rotor-Duplo Valquíria-H** | `chromeCyborg` | `aircraft` | 215 | 2 | 1080 / 420 | 51 | 70 |
| `wep_cyborg` | **Bateria Rotativa Vulcão-Cromo** | `chromeCyborg` | `structure` | 135 | 1 | 1100 / 340 | 40 | 240 |
| `ult_cyborg` | **Alabarda Termo-Cinética "Ragnarok-Prime"** | `chromeCyborg` | `ultimateWeapon` | 380 | 3 | 600 / 400 | 86 | 110 |
| `hero_alien` | **Zha'Kael** | `astralAlien` | `commander` | 300 | 0 | 3200 / 1850 | 49 | 80 |
| `bas_alien` | **Pináculo Dimensional Zênite-Veyr** | `astralAlien` | `structure` | 320 | 0 | 2600 / 600 | 26 | 440 |
| `rea_alien` | **Matriz Anelar de Plasma-Veyr** | `astralAlien` | `structure` | 195 | 1 | 1800 / 450 | 20 | 320 |
| `str_crystal_alien` | **Cristal Astral de Quasar** | `astralAlien` | `structure` | 110 | 0 | 1150 / 350 | 0 | 180 |
| `bld_alien` | **Tecelão Astral Acólito-9** | `astralAlien` | `harvester` | 100 | 1 | 560 / 240 | 14 | 48 |
| `mnt_alien` | **Arraia Celeste Nebulosa-X** | `astralAlien` | `mount` | 155 | 1 | 820 / 560 | 32 | 58 |
| `mon_alien` | **Leviatã do Vácuo Estelar** | `astralAlien` | `monster` | 145 | 1 | 720 / 520 | 33 | 52 |
| `mac_alien` | **Trípode Gravitacional Arconte-Veyr** | `astralAlien` | `machine` | 240 | 2 | 1360 / 860 | 75 | 80 |
| `air_alien` | **Cruzador de Dobra Áuriga-IX** | `astralAlien` | `aircraft` | 215 | 2 | 940 / 640 | 52 | 70 |
| `wep_alien` | **Pilar de Dobra Prisma-Vazio** | `astralAlien` | `structure` | 135 | 1 | 1100 / 340 | 40 | 240 |
| `ult_alien` | **Cetro de Quasar "Estrela de Veyr"** | `astralAlien` | `ultimateWeapon` | 380 | 3 | 600 / 400 | 83 | 110 |
| `hero_gaia` | **Krag'Mora** | `gaiaMonster` | `commander` | 300 | 0 | 4550 / 650 | 52 | 80 |
| `bas_gaia` | **Catedral-Ninho Bio-Gênese** | `gaiaMonster` | `structure` | 320 | 0 | 2600 / 600 | 26 | 440 |
| `rea_gaia` | **Abóbada Incubadora Trovão-Vivo** | `gaiaMonster` | `structure` | 195 | 1 | 1800 / 450 | 20 | 320 |
| `str_crystal_gaia` | **Cristal Bio-Esmeralda Vivo** | `gaiaMonster` | `structure` | 110 | 0 | 1150 / 350 | 0 | 180 |
| `bld_gaia` | **Simbionte Construtor Larva-Mestre** | `gaiaMonster` | `harvester` | 100 | 1 | 660 / 140 | 14 | 48 |
| `mnt_gaia` | **Behemoth Escama-Trovão** | `gaiaMonster` | `mount` | 155 | 1 | 1220 / 220 | 31 | 58 |
| `mon_gaia` | **Carnifex Dracônico Esmeralda** | `gaiaMonster` | `monster` | 145 | 1 | 1080 / 180 | 32 | 52 |
| `mac_gaia` | **Morteiro Vivo Carapaça-Titã** | `gaiaMonster` | `machine` | 240 | 2 | 1960 / 320 | 73 | 80 |
| `air_gaia` | **Wyvern Bio-Elétrico Trovão-Verde** | `gaiaMonster` | `aircraft` | 215 | 2 | 1320 / 280 | 51 | 70 |
| `wep_gaia` | **Espinho Cuspidor Neuro-Ácido** | `gaiaMonster` | `structure` | 135 | 1 | 1100 / 340 | 40 | 240 |
| `ult_gaia` | **Canhão Simbiótico "Coração de Gaia"** | `gaiaMonster` | `ultimateWeapon` | 380 | 3 | 600 / 400 | 87 | 110 |
| `hero_virus` | **Nyx-Phage** | `phageVirus` | `commander` | 300 | 0 | 3550 / 1350 | 43 | 80 |
| `bas_virus` | **Núcleo Incubador Cápside-Suprema** | `phageVirus` | `structure` | 320 | 0 | 2600 / 600 | 26 | 440 |
| `rea_virus` | **Silo Pandêmico Nanoviral-Ω** | `phageVirus` | `structure` | 195 | 1 | 1800 / 450 | 20 | 320 |
| `str_crystal_virus` | **Cristal Nanoviral Cápside-Ω** | `phageVirus` | `structure` | 110 | 0 | 1150 / 350 | 0 | 180 |
| `bld_virus` | **Vetor Replicante Cápside-Alfa** | `phageVirus` | `harvester` | 100 | 1 | 600 / 200 | 14 | 48 |
| `mnt_virus` | **Serpente Quântica Helicoide** | `phageVirus` | `mount` | 155 | 1 | 880 / 460 | 33 | 58 |
| `mon_virus` | **Aberração Polimórfica Phage-X** | `phageVirus` | `monster` | 145 | 1 | 820 / 380 | 34 | 52 |
| `mac_virus` | **Devastador Químico Cápside-Pesada** | `phageVirus` | `machine` | 240 | 2 | 1620 / 580 | 76 | 80 |
| `air_virus` | **Dispersor Aéreo Nuvem-Negra** | `phageVirus` | `aircraft` | 215 | 2 | 1040 / 500 | 53 | 70 |
| `wep_virus` | **Torre Injetora de Nanovírus** | `phageVirus` | `structure` | 135 | 1 | 1100 / 340 | 40 | 240 |
| `ult_virus` | **Foice Molecular "Paciente Zero-Ω"** | `phageVirus` | `ultimateWeapon` | 380 | 3 | 600 / 400 | 84 | 110 |

---

## 🔗 Navegação
- [Portal Principal (`README.md`)](../README.md)
- [Dossiê Aurélio Vance & Ordem Helioprisma (`AURELIO_VANCE_DOSSIER.md`)](./AURELIO_VANCE_DOSSIER.md)
- [Esqueleto 3D & Programação Dinâmica Helioprisma (`AURELIO_VANCE_SKELETON_AND_MOVEMENT.md`)](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md)
- [Bíblia da Terra 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md)
- [Dossiê Canônico do Vale da Singularidade Viva (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md)
- [Regras de Negócio (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md)
