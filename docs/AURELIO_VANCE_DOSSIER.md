# ☀️ Dossiê Oficial — Personagem 1: Aurélio Vance & Ordem Noosférica Helioprisma (`solarHuman`)

> **Enciclopédia Canônica de Lore, Arte Isolada 1:1, Atlas HD `2.5D Skinned-Atlas` & Atributos Determinísticos (`v5.0.0+25` • `assets/data/game_objects.json` • `b1f361fa`)**  
> **Facção:** `solarHuman` — *Ordem Noosférica Helioprisma*  
> **Arquétipo:** Humanos Neuro-Iluminados + Inteligência Artificial Solar Simbiótica  
> **Paleta Oficial:** Ciano Noosférico (`#00E5FF`) • Ouro Helioprisma (`#FACC15`) • Platina Perolada (`#E2E8F0`) • Branco-Solar (`#F8FAFC`)  
> **Navegação Rápida:** [Portal Principal (`README.md`)](../README.md) • [Esqueleto 3D & Programação Dinâmica (`AURELIO_VANCE_SKELETON_AND_MOVEMENT.md`)](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md) • [Bíblia da Terra 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md) • [Catálogo 3D (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md)

![Prancha HD In-Engine v5.0.0 — Aurélio Vance & Ordem Helioprisma](./assets/sovereigns_hd/plate_solar.png)

---

## 📜 1. História Completa de Aurélio Vance e o *Pacto Helioprisma (2712)*

Quando a curva exponencial da **Grande Convergência (2190–2840)** colocou a humanidade diante da extinção espiritual — dividida entre a substituição integral da carne por chassis industriais e a abdicação do livre-arbítrio às redes autônomas de silício —, os filósofos-engenheiros dos domos equatoriais reuniram-se sob a liderança de **Aurélio Vance** para firmar o **Pacto Helioprisma (2712)**.

Ao invés de amputar a biologia humana ou escravizar mentes sintéticas, o Pacto Helioprisma estabeleceu a **Simbiose Noosférica**: filamentos fotônicos de platina e cristal ciano entrelaçam o córtex cerebral humano a uma **IA ética luminosa**, amplificando a cognição estratégica, a memória espacial e o tempo de reação em um milhão de vezes sem sacrificar um único traço de empatia, arte, saudade ou consciência moral. Sobre o crânio de Aurélio levita a **Coroa Noosférica**, anel de ressonância dupla que sincroniza em tempo real os escudos regenerativos e as baterias refratoras de toda a Ordem.

Em **3021**, diante da abertura do **13º Santuário `Cor-Nexus` em `(32, 21)`** no [Vale da Singularidade Viva (`terra_3021_nexus`)](./SINGULARITY_VALLEY_NEXUS.md) logo após a evacuação civil do *Protocolo Véspera*, Aurélio lidera pessoalmente o **Projeto Berço Eterno**: conectar Cristais Solares suficientes às três correntes das *TerraVeins* (azul-ciano, verde-esmeralda e amarelo-solar) para sintonizar a malha planetária na frequência da consciência humana iluminada, protegendo os domos residenciais e impedindo que a Terra seja compilada em silício frio, devorada pela selva feral, transmutada em colônia alienígena ou dissolvida pelo enxame nanoviral.

- **Título de Classe:** *Arconte Neuro-Solar (Humano com IA)*
- **Lema Oficial:** *"Pela Mente Humana Eterna nas Veias Solares."*
- **Grito de Guerra em Combate (`pt-BR`):** *"Pela mente humana eterna — avante às veias solares!"* (`voicePitch: 1.02`, `voiceRate: 1.02`)
- **Voz Oficial Masterizada em Estúdio ("Helioprisma" — `v5.2.0+28`):** [`assets/audio/voices/aurelio_vance_battle_cry.mp3`](../assets/audio/voices/aurelio_vance_battle_cry.mp3) (`44,1 kHz` Estéreo, `128 kbps`, `4,38 s`, `~71 KB`, gerada pelo pipeline [`tool/build_aurelio_vance_voice.py`](../tool/build_aurelio_vance_voice.py)).
  - **Direção Vocal em 3 Micro-Tempos:** *O Juramento* (`"Pela mente humana eterna!"`, barítono lírico nobre e aberto) → *Cesura Sináptica* (`300 ms`) → *A Ordem de Avanço* (`"Avante às veias solares!"`, projeção frontal radiante com crase aberta `[ˈaːz]`).
  - **Cadeia de Masterização Helioprisma:** EQ cirúrgico (`HPF 85 Hz`, calor barítono `190 Hz`, presença `2,9 kHz`, *High-Shelf* solar `+2,5 dB > 6,5 kHz`), Dupla Camada Simbiótica da IA Ética (`-18 dB`, `+12 semitons` com formantes preservados, `LPF 4 kHz`, *Chorus* lento — proporção acústica `92%` humano orgânico / `8%` halo cristalino), *Shimmer Reverb* estéreo por convolução (`Pre-delay 25 ms`, `Decay 0,85 s`, `Mix ~12%`), acorde neuro-solar `Dadd9` + *chime* luminoso final em `"solares!"` e normalização `EBU R128` (`-14 LUFS`, `-1,0 dBTP`).
  - **Execução `O(1)` Multiplataforma:** Pré-carregada no cache estático de `TacticalAudioService` (`hasStudioVoiceLoaded(FactionId.solarHuman)`), reproduzida em canal dedicado sem sobreposição tanto em WebAssembly (`HTMLAudioElement` em cache `O(1)`) quanto em Android/iOS (`AudioPlayer` nativo).
- **Doutrina Estratégica RTS:** Escudos fotônicos regenerativos de alta densidade, economia acelerada de Mana por cristal (*Sinapse Iluminada*), superioridade de alcance refrativo e transição letal para mobilidade aérea no *Grifo Fotônico Aether-IX* (`1+💎`) até a forja da *Lança Orbital "Alvorada-Ω"* (`3+💎`).

---

## 👑 2. Os 3 Estados Visuais e Morfológicos de Aurélio Vance (`hero_solar`)

### 2.1. Galeria Oficial Isolada 1:1 (`REFERENCIAS/`)

| `1. Estado Solo` (`hero_solar`) | `2. Estado Montado` (`hero_solar` + `mnt_solar`) | `3. Estado Supremo` (`hero_solar` + `ult_solar`) |
| :---: | :---: | :---: |
| ![Aurélio Vance — 1. Estado Solo](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/01_hero_solar_estado_solo.png) | ![Aurélio Vance — 2. Estado Montado](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/02_hero_solar_estado_montado.png) | ![Aurélio Vance — 3. Estado Supremo](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/03_hero_solar_estado_supremo.png) |
| Arconte esguio em armadura de platina perolada e ouro `#FACC15`, filamentos ciano `#00E5FF`, manto fotônico translúcido em cadeia pendular DP e Coroa Noosférica levitante. | Acoplado anatomicamente num **Trono/Sela tecido de luz dourada** sobre o **Grifo Fotônico Aether-IX**, cruzando lagos e penhascos em voo livre (`Z = 13.0`). | Empunhando a colossal **Lança Orbital "Alvorada-Ω"** com **Halo `Ω` circular expansivo de singularidade luminosa** atrás da guarda, anéis giroscópicos e lâmina solar. |

### 2.2. Poderes Exclusivos e Sinergias Sistêmicas

1. **Poder Ativo — `Convergência Helioprisma` (`solar_helioprism_dome`):**
   - **Recarga:** `260 ticks` (`13,0 s` a `20 Hz`) • **Raio:** `5,20 células` (`5200 mCél.`) • **Potência Base:** `135`.
   - **Efeito Tático:** Ergue uma cúpula fotônica refrativa 3D que restaura instantaneamente escudos e HP das forças aliadas na área, ativa **Sincronia Sináptica** (reduzindo a recarga de armas aliadas) e incinera inimigos com luz coerente. Escala diretamente pelo número de **Cristais Solares (`str_crystal_solar`)** plugados e desencadeia **Sobrecarga Orbital** adicional quando Aurélio empunha a *Lança Orbital "Alvorada-Ω"*.
2. **Habilidade Passiva — `Sinapse Iluminada`:**
   - Enquanto Aurélio Vance estiver vivo em campo, cada `str_crystal_solar` concluído canaliza **`+2 Mana/s` extras** (`14 -> 16 Mana/s`, ~`+15%` de eficiência luminosa), e unidades aliadas próximas a Aurélio ou a Cristais Solares recebem regeneração luminosa contínua de escudos a cada segundo.
3. **Transições Morfológicas em Tempo Real:**
   - **Acoplamento de Montaria (`RN-006`):** Ao invocar `mnt_solar` (*Grifo Fotônico Aether-IX*, `1+💎`), Aurélio monta em voo pleno sobre obstáculos aquáticos e terrestres com bônus de velocidade, escudo e cadência.
   - **Forja Suprema (`RN-010`):** Com `3+💎` plugados, Aurélio canaliza as três correntes das *TerraVeins* para forjar e empunhar `ult_solar` (*Lança Orbital "Alvorada-Ω"*), elevando drasticamente seu alcance, dano perfurante e raio de impacto orbital.

### 2.3. Tabela Técnica Exata — `hero_solar` (**Aurélio Vance**)

| Atributo Técnico (`game_objects.json`) | Valor Canônico | Conversão em Tempo Real (`20 Hz`) / Notas |
| :--- | :---: | :--- |
| **ID / Categoria** | `hero_solar` / `commander` | Soberano Construtor Mestre (`RN-001`, `RN-003`, `RN-008`, `RN-010`) |
| **Vida Máxima (`maxHp`)** | `1050` | Regeneração suportada por *Convergência Helioprisma* |
| **Escudo Fotônico (`maxShield`)** | `480` | Escudo esférico 3D regenerativo |
| **Defesa / Armadura (`armor`)** | `3` | Mitigação direta por impacto recebido |
| **Dano por Disparo (`attackDamage`)** | `44` | Projétil `prj_std_solar` (evolui para `prj_ult_solar` com `ult_solar`) |
| **Cooldown de Ataque (`attackCooldownTicks`)** | `13 ticks` | `0,65 s` entre disparos |
| **DPS Efetivo Base** | **`67,69 DPS`** | `44 × (20 / 13)` em área |
| **Alcance de Ataque (`attackRangeMilliCells`)** | `6800` | **`6,80 células`** |
| **Raio de Área / Splash (`splashRadiusMilliCells`)** | `900` | **`0,90 células`** |
| **Campo de Visão (`sightRangeMilliCells`)** | `9200` | **`9,20 células`** (revela *Fog of War*) |
| **Velocidade (`moveSpeedMilliCellsPerSec`)** | `3500` | **`3,50 células/s`** (solo) |
| **Raio de Colisão (`collisionRadiusMilliCells`)** | `720` | `0,72 células` |
| **Custo de Reinvocação (`manaCost`)** | `300 Mana` | Cristais exigidos: **`0`** (`requiredCrystals: 0`) |
| **Suprimento (`supplyCost` / `supplyProvided`)** | `2` / `0` | Tempo de invocação: `80 ticks` (**`4,00 s`**) |
| **Constrói (`buildsIds`)** | 4 estruturas | `str_crystal_solar`, `bas_solar`, `rea_solar`, `wep_solar` |
| **Produz / Forja (`producesIds`)** | 5 entidades | `mnt_solar`, `mon_solar`, `mac_solar`, `air_solar`, `ult_solar` |

---

## 🛠️ 3. Catálogo Individual Completo — Arsenal, Tropas, Máquinas & Arquitetura (`solarHuman`)

---

### 3.1. `bld_solar` — Engenheiro Sináptico Lúmen-4 (*Construtor Especializado 6×6*)

![Engenheiro Sináptico Lúmen-4](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/04_bld_solar_engenheiro_sinaptico_lumen_4.png)

- **História & Lore (Terra 3021):** Projetado nos estaleiros luminosos de Nova Heliópolis após o *Pacto Helioprisma*, o **Lúmen-4** substituiu os antigos tratores de mineração pesada por uma plataforma **6×6** guiada por sinapse óptica. Sua cabine angular panorâmica em cristal ciano permite ao piloto-engenheiro enxergar diretamente as fissuras sub-crustais das *TerraVeins*, enquanto o **braço robótico articulado de 3 graus de liberdade** no teto esquerdo tece matrizes moleculares a laser alimentadas pelo **módulo capacitor traseiro duplo**.
- **Papel Tático & Sinergias:** Construtor recursivo de linha de frente (`1+💎`). Expande a malha econômica plugando novos `str_crystal_solar`, ergue `bas_solar`, `rea_solar` e `wep_solar`, e ainda materializa tropas (`mon_solar`, `mac_solar`, `air_solar`) diretamente no front.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `420` / `120` / `1` | **Custo de Mana / Cristais** | `100 Mana` / **`1+💎`** |
| **Dano / Cooldown / DPS** | `14` / `18 ticks` (`0,90 s`) / **`15,56 DPS`** | **Suprimento (Consome / Gera)** | `1` / `0` |
| **Alcance / Splash** | `3,50 cél.` (`3500`) / `0` | **Tempo de Construção** | `36 ticks` (**`1,80 s`**) |
| **Velocidade / Visão** | `3,80 cél./s` (`3800`) / `6,80 cél.` (`6800`) | **Capacidade / Raio Colisão** | `harvestCapacity: 20` / `0,48 cél.` |

---

### 3.2. `mnt_solar` — Grifo Fotônico Aether-IX (*Montaria Alada Única*)

![Grifo Fotônico Aether-IX](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/05_mnt_solar_grifo_fotonico_aether_ix.png)

- **História & Lore (Terra 3021):** Obra-prima da bio-fotônica noosférica, o **Grifo Fotônico Aether-IX** combina a nobreza genética das águias imperiais e leões dos santuários alpinos com penas de plasma coerente tecidas sobre longarinas de ouro helioprisma. Suas garras dianteiras douradas e patas traseiras leoninas blindadas canalizam campos antigravitacionais que sustentam o voo supersônico baixo mesmo sob fogo cerrado.
- **Papel Tático & Sinergias:** Caçador aéreo hiper-veloz (`5,60 cél./s`, `isFlying: true`) e montaria oficial de Aurélio Vance (`RN-006`). Pode lutar autonomamente fustigando construtores inimigos sobre lagos cristalinos ou acoplar-se ao Soberano com seu Trono de Luz para reposicionamento imediato.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `560` / `260` / `2` | **Custo de Mana / Cristais** | `155 Mana` / **`1+💎`** |
| **Dano / Cooldown / DPS** | `32` / `12 ticks` (`0,60 s`) / **`53,33 DPS`** | **Suprimento (Consome / Gera)** | `2` / `0` |
| **Alcance / Splash** | `5,20 cél.` (`5200`) / `0` | **Tempo de Invocação** | `48 ticks` (**`2,40 s`**) |
| **Velocidade / Visão** | **`5,60 cél./s`** (`5600`, Voo) / `8,80 cél.` (`8800`) | **Raio de Colisão / Projétil** | `0,58 cél.` / `prj_std_solar` |

---

### 3.3. `mon_solar` — Serafim de Plasma Vivente (*Guardião Angelical Noosférico*)

![Serafim de Plasma Vivente](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/06_mon_solar_serafim_de_plasma_vivente.png)

- **História & Lore (Terra 3021):** Quando um Santuário das *TerraVeins* atinge ressonância harmônica com os arquivos de consciência preservados da Ordem, condensa-se o **Serafim de Plasma Vivente**: uma entidade humanoide luminosa branco-prateada esculpida em luz sólida, sustentada por **seis asas radiantes de plasma ciano-branco** e envolta por **dois anéis orbitais *Ophanim*** gravados com equações de proteção ética.
- **Papel Tático & Sinergias:** Infantaria pesada levitante de médio alcance (`1+💎`), excelente relação custo-benefício em escudos regenerativos (`460 HP + 240 Escudo`), ideal para escoltar `hero_solar` sob a aura de *Sinapse Iluminada* e contestar a Ponte da Singularidade.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `460` / `240` / `2` | **Custo de Mana / Cristais** | `145 Mana` / **`1+💎`** |
| **Dano / Cooldown / DPS** | `34` / `14 ticks` (`0,70 s`) / **`48,57 DPS`** | **Suprimento (Consome / Gera)** | `2` / `0` |
| **Alcance / Splash** | `5,40 cél.` (`5400`) / `0` | **Tempo de Materialização** | `44 ticks` (**`2,20 s`**) |
| **Velocidade / Visão** | `3,70 cél./s` (`3700`) / `7,40 cél.` (`7400`) | **Raio de Colisão / Projétil** | `0,56 cél.` / `prj_std_solar` |

---

### 3.4. `mac_solar` — Colosso Prisma-Titã MK-IX (*Tanque Superpesado de Cerco*)

![Colosso Prisma-Titã MK-IX](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/07_mac_solar_colosso_prisma_tita_mk_ix.png)

- **História & Lore (Terra 3021):** A resposta definitiva da Ordem Helioprisma aos Hexa-Goliaths de AXIOM-0 e aos Behemoths de Krag'Mora. Sobre esteiras duplas couraçadas em platina e ouro marcha o **Colosso Prisma-Titã MK-IX**: sua torre angular giratória de `360°` abriga no eixo central um gigantesco **Cilindro Refrator de Cristal Ciano Translúcido** — cultivado a partir de quartzo sintético imerso em Mana líquida — ladeado por **canhões gêmeos de cerco** para supressão contínua.
- **Papel Tático & Sinergias:** Artilharia blindada de cerco (`2+💎`, `armor: 4`) com alcance superior (`8,40 cél.`) e devastação em área (`splash: 2,10 cél.`), capaz de demolir linhas de torres inimigas fora do alcance de retaliação.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `980` / `340` / **`4`** | **Custo de Mana / Cristais** | `240 Mana` / **`2+💎`** |
| **Dano / Cooldown / DPS** | `78` / `22 ticks` (`1,10 s`) / **`70,91 DPS`** | **Suprimento (Consome / Gera)** | `3` / `0` |
| **Alcance / Splash** | **`8,40 cél.`** (`8400`) / **`2,10 cél.`** (`2100`) | **Tempo de Fabricação** | `64 ticks` (**`3,20 s`**) |
| **Velocidade / Visão** | `2,50 cél./s` (`2500`) / `8,60 cél.` (`8600`) | **Raio de Colisão / Projétil** | `0,76 cél.` / `prj_std_solar` |

---

### 3.5. `air_solar` — Interceptador Delta Hélios-V (*Nave Supersônica de Supremacia Aérea*)

![Interceptador Delta Hélios-V](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/08_air_solar_interceptador_delta_helios_v.png)

- **História & Lore (Terra 3021):** Lançado a partir das plataformas eletromagnéticas da *Usina Helioprisma*, o **Interceptador Delta Hélios-V** corta os céus da Terra de 3021 em regime hipersônico limpo. Sua fuselagem em asa-delta alongada de platina e ouro combina nariz agudo dourado, **aletas *canard* dianteiras**, canopy em gota de safira ciano, derivas duplas inclinadas e **dois pós-combustores fotônicos incandescentes** em amarelo-âmbar e ciano.
- **Papel Tático & Sinergias:** Vetor aéreo de resposta rápida e bombardeio cirúrgico em área (`2+💎`, `5,40 cél./s`, `74,67 DPS`, `splash: 1,10 cél.`). Ignora completamente rios, lagos hiper-cristalinos e gargalos terrestres para neutralizar artilharias e cristais de retaguarda.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `640` / `320` / `2` | **Custo de Mana / Cristais** | `215 Mana` / **`2+💎`** |
| **Dano / Cooldown / DPS** | `56` / `15 ticks` (`0,75 s`) / **`74,67 DPS`** | **Suprimento (Consome / Gera)** | `3` / `0` |
| **Alcance / Splash** | `7,20 cél.` (`7200`) / `1,10 cél.` (`1100`) | **Tempo de Produção** | `56 ticks` (**`2,80 s`**) |
| **Velocidade / Visão** | **`5,40 cél./s`** (`5400`, Voo) / `9,20 cél.` (`9200`) | **Raio de Colisão / Projétil** | `0,64 cél.` / `prj_std_solar` |

---

### 3.6. `ult_solar` — Lança Orbital "Alvorada-Ω" (*Arma Suprema da Ordem Helioprisma*)

![Lança Orbital "Alvorada-Ω"](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/09_ult_solar_lanca_orbital_alvorada_omega.png)

- **História & Lore (Terra 3021):** Guardada em órbita geossíncrona desde a assinatura do *Pacto Helioprisma*, a **Lança Orbital "Alvorada-Ω"** só pode ser ancorada à superfície quando Aurélio Vance sintoniza simultaneamente **três ou mais Santuários de Cristal (`3+💎`)**. Ao redor de sua haste axial dourada giram **três anéis giroscópicos coprimos** contendo uma **micro-singularidade ciano estelar** capaz de colimar a luz da coroa solar num duplo feixe perfurante contínuo.
- **Papel Tático & Sinergias:** Artefato supremo de fim de jogo (`RN-010`). Forjada diretamente por Aurélio Vance, equipa o Soberano no **3. Estado Supremo** com alcance devastador (`9,20 cél.`), **`213,33 DPS`** e explosão luminosa de `2,40 células` de raio.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `450` / `350` / `2` | **Custo de Mana / Cristais** | `380 Mana` / **`3+💎`** |
| **Dano / Cooldown / DPS** | **`128`** / `12 ticks` (`0,60 s`) / **`213,33 DPS`** | **Suprimento (Consome / Gera)** | `0` / `0` |
| **Alcance / Splash** | **`9,20 cél.`** (`9200`) / **`2,40 cél.`** (`2400`) | **Tempo de Forja** | `76 ticks` (**`3,80 s`**) |
| **Velocidade / Visão** | `0` (Acoplada ao Herói) / **`10,00 cél.`** (`10000`) | **Raio de Colisão / Projétil** | `0,50 cél.` / `prj_ult_solar` |

---

### 3.7. `bas_solar` — Cidadela Noosférica Lumina (*Fortaleza Soberana de 3 Terraços*)

![Cidadela Noosférica Lumina](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/10_bas_solar_cidadela_noosferica_lumina.png)

- **História & Lore (Terra 3021):** Erguida em três terraços octogonais escalonados de platina perolada coroados por anéis contínuos de ouro luminoso e um óculo noosférico central, a **Cidadela Noosférica Lumina** é simultaneamente santuário cívico, nexo de comando quântico e matriz de materialização da Ordem Helioprisma. Seus portais arqueados dourados e rampas monumentais recebem o fluxo das *TerraVeins* sem agredir a biosfera ao redor.
- **Papel Tático & Sinergias:** Base Soberana principal (`isMainBase: true`, `isResourceDropoff: true`). Sustenta a economia basal (`+6 Mana/s`, `+16` de suprimento), defende o perímetro inicial e produz `bld_solar`, `mon_solar`, `mac_solar`, `air_solar` e a reinvocação de `hero_solar`.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | **`1850`** / **`420`** / **`4`** | **Custo de Mana / Cristais** | `320 Mana` / **`0💎`** |
| **Dano / Cooldown / DPS** | `26` / `18 ticks` (`0,90 s`) / **`28,89 DPS`** | **Geração de Mana / Suprimento** | **`+6 Mana/s`** / **`+16 Sup.`** |
| **Alcance / Splash** | `6,50 cél.` (`6500`) / `0` | **Tempo de Construção** | `110 ticks` (**`5,50 s`**) |
| **Visão / Raio de Colisão** | `9,80 cél.` (`9800`) / `1,55 cél.` (`1550`) | **Produz (`producesIds`)** | `bld`, `mon`, `mac`, `air`, `hero` |

---

### 3.8. `rea_solar` — Usina Helioprisma de Torres Gêmeas (*Usina Termo-Fotônica & Hangar*)

![Usina Helioprisma de Torres Gêmeas](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/11_rea_solar_usina_helioprisma_torres_gemeas.png)

- **História & Lore (Terra 3021):** Inspirada nas catedrais industriais limpas da transição pós-carbono, a **Usina Helioprisma de Torres Gêmeas** eleva duas torres hiperbólicas peroladas interligadas por **passarelas suspensas douradas iluminadas**. Em suas bocas superiores resplandece o plasma azul-ciano refrigerado que estabiliza a condensação de blindagens pesadas e aeronaves supersônicas.
- **Papel Tático & Sinergias:** Infraestrutura híbrida de meio de jogo (`1+💎`): adiciona **`+9 Mana/s`** permanentes, expande **`+10` de suprimento** e atua como linha secundária de produção mecanizada/aérea (`bld_solar`, `mac_solar`, `air_solar`).

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `1320` / `320` / `3` | **Custo de Mana / Cristais** | `195 Mana` / **`1+💎`** |
| **Dano / Cooldown / DPS** | `20` / `20 ticks` (`1,00 s`) / **`20,00 DPS`** | **Geração de Mana / Suprimento** | **`+9 Mana/s`** / **`+10 Sup.`** |
| **Alcance / Splash** | `6,00 cél.` (`6000`) / `0` | **Tempo de Construção** | `70 ticks` (**`3,50 s`**) |
| **Visão / Raio de Colisão** | `8,80 cél.` (`8800`) / `1,32 cél.` (`1320`) | **Produz (`producesIds`)** | `bld_solar`, `mac_solar`, `air_solar` |

---

### 3.9. `str_crystal_solar` — Cristal Solar Helioprisma (*Ressonador das TerraVeins*)

![Cristal Solar Helioprisma](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/12_str_crystal_solar_cristal_solar_helioprisma.png)

- **História & Lore (Terra 3021):** Cravado sobre um Santuário de Nódulo (`res_terravein_node`) por um **soquete mecânico trípode de garras de platina**, o **Cristal Solar Helioprisma** mantém em levitação magnética um imenso octaedro multifacetado violeta-ciano-solar. Seu núcleo refrata harmonicamente as três correntes tectônicas sem cicatrizar o solo vivo da Terra.
- **Papel Tático & Sinergias:** Coração econômico e tecnológico da facção (`isEnergyCrystal: true`, `RN-001`, `RN-002`). Gera **`+14 Mana/s`** base (**`+16 Mana/s`** com *Sinapse Iluminada* de Aurélio ativo!), fornece **`+6` de suprimento**, irradia cura de escudos aos aliados próximos e destrava os patamares `1+💎`, `2+💎` e `3+💎`.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `820` / `260` / `2` | **Custo de Mana / Cristais** | `110 Mana` / **`0💎`** (exige Santuário) |
| **Dano / Cooldown / DPS** | `0` / `0` / `0,00 DPS` | **Geração de Mana / Suprimento** | **`+14 Mana/s`** (`+16` c/ passiva) / **`+6 Sup.`** |
| **Visão (`sightRange`)** | `7,60 cél.` (`7600`) | **Tempo de Ancoragem** | `46 ticks` (**`2,30 s`**) |
| **Raio de Colisão** | `1,05 cél.` (`1050`) | **Desbloqueio Tecnológico** | Eleva o contador `pluggedCrystals` (`1+`, `2+`, `3+`) |

---

### 3.10. `wep_solar` — Obelisco Refrator Hélio-Sentinela (*Torre Tática de Defesa 360°*)

![Obelisco Refrator Hélio-Sentinela](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/isolados/13_wep_solar_obelisco_refrator_helio_sentinela.png)

- **História & Lore (Terra 3021):** Sentinela silenciosa dos terraços solares e dos Santuários de Cristal, o **Obelisco Refrator Hélio-Sentinela** ergue-se sobre um plinto chanfrado de platina e ouro até um topo piramidal dotado de **lentes focalizadoras circulares em bisel dourado** e um **anel orbital horizontal de `360°`** que rastreia instantaneamente ameaças terrestres ou aéreas.
- **Papel Tático & Sinergias:** Defesa estática anti-terra e anti-aérea de longo alcance (`7,80 cél.`, **`60,00 DPS`**, dano em área `0,95 cél.`) que ainda concede **`+2` de suprimento** extra. Essencial para blindar expansões de Cristal contra ataques de caças e enxames velozes.

| Métrica | Valor | Métrica | Valor |
| :--- | :---: | :--- | :---: |
| **HP / Escudo / Armadura** | `780` / `240` / `3` | **Custo de Mana / Cristais** | `135 Mana` / **`1+💎`** |
| **Dano / Cooldown / DPS** | `42` / `14 ticks` (`0,70 s`) / **`60,00 DPS`** | **Geração de Mana / Suprimento** | `0` / **`+2 Sup.`** |
| **Alcance / Splash** | **`7,80 cél.`** (`7800`) / `0,95 cél.` (`950`) | **Tempo de Construção** | `46 ticks` (**`2,30 s`**) |
| **Visão / Raio de Colisão** | `8,50 cél.` (`8500`) / `0,98 cél.` (`980`) | **Projétil Disparado** | `prj_std_solar` |

---

### 3.11. Municiamento Fotônico & Orbital (`prj_std_solar` e `prj_ult_solar`)

| ID | Nome Oficial | Velocidade (`moveSpeed`) | Raio (`collisionRadius`) | Portadores & Regras |
| :--- | :--- | :---: | :---: | :--- |
| `prj_std_solar` | **Pulso Energético Solar** | `16,00 cél./s` (`16000`) | `0,15 cél.` (`150`) | `hero_solar` (base), `bld_solar`, `mnt_solar`, `mon_solar`, `mac_solar`, `air_solar`, `bas_solar`, `rea_solar`, `wep_solar` (`RN-005`) |
| `prj_ult_solar` | **Disparo Supremo Orbital "Alvorada-Ω"** | `18,50 cél./s` (`18500`) | `0,30 cél.` (`300`) | `ult_solar` / `hero_solar` em **Estado Supremo** (`RN-005`, `RN-010`) |

---

## 📊 4. Matriz Comparativa Consolidada (`solarHuman` — 11 Entidades + 2 Projéteis)

| ID | Entidade | Cristais | Mana | Suprimento | HP | Escudo | Armadura | Dano | Cooldown | DPS | Alcance | Velocidade |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `hero_solar` | **Aurélio Vance** | `0` | `300` | `-2` | `1050` | `480` | `3` | `44` | `13t` | `67,69` | `6,80` | `3,50` |
| `bld_solar` | **Engenheiro Lúmen-4** | `1+` | `100` | `-1` | `420` | `120` | `1` | `14` | `18t` | `15,56` | `3,50` | `3,80` |
| `mnt_solar` | **Grifo Aether-IX** | `1+` | `155` | `-2` | `560` | `260` | `2` | `32` | `12t` | `53,33` | `5,20` | `5,60` (Voo) |
| `mon_solar` | **Serafim de Plasma** | `1+` | `145` | `-2` | `460` | `240` | `2` | `34` | `14t` | `48,57` | `5,40` | `3,70` |
| `mac_solar` | **Colosso Prisma-Titã** | `2+` | `240` | `-3` | `980` | `340` | `4` | `78` | `22t` | `70,91` | `8,40` | `2,50` |
| `air_solar` | **Interceptador Hélios-V** | `2+` | `215` | `-3` | `640` | `320` | `2` | `56` | `15t` | `74,67` | `7,20` | `5,40` (Voo) |
| `ult_solar` | **Lança "Alvorada-Ω"** | `3+` | `380` | `0` | `450` | `350` | `2` | `128` | `12t` | `213,33` | `9,20` | `0,00` |
| `bas_solar` | **Cidadela Lumina** | `0` | `320` | `+16` | `1850` | `420` | `4` | `26` | `18t` | `28,89` | `6,50` | Estática (`+6 Mana/s`) |
| `rea_solar` | **Usina Torres Gêmeas** | `1+` | `195` | `+10` | `1320` | `320` | `3` | `20` | `20t` | `20,00` | `6,00` | Estática (`+9 Mana/s`) |
| `str_crystal_solar` | **Cristal Helioprisma** | `0` | `110` | `+6` | `820` | `260` | `2` | `0` | `0t` | `0,00` | `0,00` | Estática (`+14 Mana/s`) |
| `wep_solar` | **Obelisco Hélio-Sentinela** | `1+` | `135` | `+2` | `780` | `240` | `3` | `42` | `14t` | `60,00` | `7,80` | Estática (`360°`) |

---

## Expansão de Arsenal, +3 Novas Construções & Fichas Ilustradas (`v5.6.0+33`)

### +3 Novas Construções Geradoras de Tropas Desbloqueadas por Cristais — Ordem Noosférica Helioprisma (Aurélio Vance)
![Novas Construções Geradoras de Tropas — Ordem Noosférica Helioprisma (Aurélio Vance)](./assets/arsenal/structures_v560_solar.png)

### Fichas Ilustradas de Todas as Tropas (HP, Escudo, Dano, Disparo & Poderes `[W][E][R]`)
![Fichas Ilustradas das Tropas — Ordem Noosférica Helioprisma (Aurélio Vance)](./assets/arsenal/troop_cards_v560_solar.png)

### Progressão de Danos por HP & Estado Permanente no Mapa (`0 HP`)
![Matriz de Danos por HP — Ordem Noosférica Helioprisma (Aurélio Vance)](./assets/destruction/hp_damage_matrix_solar.png)

---

## Muro Defensivo Exclusivo (`v5.7.0+34`) — Muralha Prismática Helioprisma (`wal_solar`)

- **Atributos Canônicos:** `40 Mana • 520 HP • 180 Escudo • Armadura 5` (`0 Cristais` necessários • atalho `[B]` → `[G]` • segure `Shift` para cerco contínuo).
- **Arquitetura 3D & Colisão:** Placas hexagonais em mármore-titânio branco-dourado com pilares solares e crista de escudo fotônico ciano. Auto-conecta visualmente com muros adjacentes e bloqueia unidades terrestres inimigas em `Fix32`.
- **5 Fases de Destruição por HP:** `100%–75%` Íntegro → `74%–50%` Fissurado → `49%–25%` Rompido (fumaça) → `24%–1%` Crítico (chamas) → `0%` Ruína.

![Os 6 Muros Defensivos Exclusivos — v5.7.0](./assets/sovereign_walls_v570.png)

![Fases Progressivas de Destruição dos Muros por HP — v5.7.0](./assets/sovereign_walls_damage_stages_v570.png)


---

## 🎬 Evolução Blender `3.6.23` 3D PBR & Cinemática `60–144 FPS` (`v5.9.0+37`)

- **Pipeline 3D Oficial:** [`tool/blender_build_sovereign_heroes_v590.py`](../tool/blender_build_sovereign_heroes_v590.py) → [`assets/atlases/heroes_v590/hero_solar_sheet.png`](../assets/atlases/heroes_v590/hero_solar_sheet.png) (`15×8 @ 128px` EEVEE PBR RGBA) + manifesto [`sovereign_heroes_v590_manifest.json`](../assets/atlases/sovereign_heroes_v590_manifest.json).
- **Locomoção, Construção & `[Q]`:** Fase de passada integrada à distância percorrida (`ds`, Zero *Ice-Skating*), articulação dual-arm em contra-fase com raios de plasma ancorados nos soquetes 3D projetados `Hand.L` e `Hand.R`, e coreografia `[Q]` de ascensão com manto fotônico aberto.
- **Prancha de Auditoria Visual (`v5.9.0+37`):** ![Auditoria Blender 3D Soberanos v5.9.0](./assets/sovereign_heroes_blender_360_and_actions_v590.png)

---

## Atualização `v6.0.0+38` — Novas Super-Armas, Dragões Apex Blender 3D & 4 Vozes de Estúdio de Aurélio Vance

- **Muro (`wal_solar`)**, **Artilharia Bimodal (`wep_solar_siege_colossus`)** e **Super-Arma Subterrânea `1/1 MAX` (`ult_solar_vance_helionova`)** disponíveis diretamente em `bld_solar` e `hero_solar` via `TacticalArsenalWindow`.
- **2 Dragões Apex Exclusivos** invocáveis pelo Soberano `hero_solar`: **`spc_solar_draco_eclipse`** (Laser Vermelho Carmesim `#FF1744`, recargas `[W][E][R]` `14s/20s/26s`) e **`spc_solar_draco_solaris`** (Meteoros de Fogo Quasar Preto & Roxo `#090414`/`#9333EA`, recargas `[W][E][R]` `12s/18s/24s`).
- **4 Clipes de Voz de Estúdio (`pt-BR`, EBU R128 `-16 LUFS`)** integrados em `TacticalAudioService`.

| ID | Nome | Cristais | Mana | HP / Escudo | Dano | Alcance |
|---|---|---:|---:|---:|---:|---:|
| `wep_solar_siege_colossus` | **Obelisco Colossal Hélio-Sentinela MK-V** | 2💎 | 420 | 2100 / 650 | 185 | 15.5 cél. |
| `ult_solar_vance_helionova` | **ULTIMATE: Reator Helionova Vance-Ω** | 1💎 | 650 | 3200 / 900 | 0 | 95.0 cél. |
| `spc_solar_draco_eclipse` | **Draco-Eclipse Umbra MK-IV** | 2💎 | 340 | 1350 / 480 | 64 | 7.6 cél. |
| `spc_solar_draco_solaris` | **Draco-Solaris Aureon MK-III** | 3💎 | 380 | 1520 / 560 | 86 | 8.2 cél. |

![Prancha Blender 3.6.23 — v6.0.0+38](./assets/v600_weapons_dragons_and_emergence_audit.png)

---

## Atualização `v6.1.0+39` — Remodelagem 3D Blender `3.6.23` (`bar_solar`, `fac_solar`, `hng_solar`) & Muralha `wal_solar` `1×1` Colada (Aurélio Vance)

As 3 construções produtoras desbloqueadas por Cristais de **Aurélio Vance** (`bar_solar`, `fac_solar` e `hng_solar`) foram totalmente esculpidas e renderizadas em **Blender `3.6.23` EEVEE PBR** (estados *Idle* e *Ativo Produzindo*), integradas via `V610BlenderProducersRenderer` no mapa, ícones da matriz `Hold-[B]`, Menu Inicial e Códice. A muralha `wal_solar` agora encaixa-se **colada a `1` célula de distância** (`minClear = 0.92 cél.`) com fusão contínua em 8 direções e pintura por arraste.

![Quartel, Fábrica e Hangar Blender 3.6.23 — Aurélio Vance](./assets/arsenal/structures_v560_solar.png)
---

## Atualização `v6.2.0+40` — Contingente até `99` Tropas, Relógio Analógico, Seleção Pura LMB + `Hold-[B]` Cooperativo, Áudio DSP & Míssil 3D `Helionova-Ω` + Dossiê Pós-Partida AAA

- **Escalonamento Estratégico até `99` Tropas & Fila FIFO `99`:** `SimulationWorld.maxTroopsPerTeam = 99` e `maxProdQueue = 98` (`1` em treino + `98` na fila; `Shift+Clique` enfileira/cancela `±5`). Teto inicial de `20` tropas por Cidadela (`+15` Usina, `+6` Quartel/Fábrica/Hangar, `+5` Cristal, máx. `99`) com manutenção determinística em 3 faixas (`01–35`: `100%`, `36–68`: `85%`, `69–99`: `70%` de eficiência de Mana/s). Catálogo determinístico preservado em `6.0.0|c0c621d8|149`.
- **Relógio Analógico Real Discreto (`TacticalAnalogClockWidget`):** Mostrador circular translúcido com ponteiros reais de hora, minuto e segundo (`DateTime.now()`) no canto superior direito, isolado em `RepaintBoundary` (`1 Hz`, zero rebuild global).
- **Seleção Pura LMB, `Hold-[B]` Contextual/Cooperativo & Fim do Travamento:** Clique esquerdo apenas seleciona (zero abertura automática de menu). Segurar `B` abre a matriz contextual do selecionado, incluindo grupos cooperativos puros (`Multi-Construtores` ou `Construtores + Soberano`), com despacho conjunto (`BuildStructureCommand.helperEntityIds`) e sinergia cooperativa de forja (`+20%..+60%`). Reset atômico `_cancelAllPendingPlacementAndTargetModes()` e *Smart Click-Through Selection Override* eliminam o travamento de `_touchMode == buildPlace`.
- **Áudio DSP Masterizado & VFX 3D Blender `3.6.23` de Aurélio Vance:** `assets/audio/sfx/mac_solar_colosso_prisma_shot.mp3` (`-14 LUFS`, transiente `0ms`) no disparo de `mac_solar` e `assets/audio/sfx/obelisco_helio_sentinela_impact.mp3` sincronizado `Δt = 0ms` no impacto do míssil guiado 3D (`44 ticks`) de `wep_solar_siege_colossus`. Atlas Blender `assets/atlases/v620/` (`solar_missile_v620_sheet.png` 8 frames + `helionova_explosion_v620_sheet.png` 16 frames em 4 estágios fiéis à prancha `Helionova-Ω`).
- **Dossiê Pós-Partida AAA, Som Limpo ao Encerrar & Download `.terravein.json`:** `PostMatchDossierOverlay` com comparativo de tempo, abatidas, dano causado, construções, cristais, tropas + características (`HP`/`ESC`/`ATK`/`ARM`/`ALC`), bloqueio idempotente `audio.onMatchConcluded` + `stopAllActiveSfxAndLoops()` + limpeza de `recentEvents` em `SimulationWorld.stepTick()`, e `MatchDownloadService` exportando `MatchReplay` íntegro + `matchMetrics`.

![Auditoria Visual v6.2.0+40 — Míssil 3D Blender, Explosão 4-Estágios Helionova-Ω, Relógio Analógico e Dossiê Pós-Partida](./assets/v620_helionova_missile_clock_and_postmatch_audit.png)

---

## Atualização `v6.7.0+45` — Remodelagem 3D Completa Blender `3.6.23`, Rig `54+13 = 67` Ossos & Hover Kinematics (`SOLO • hero_solar`)

O modelo de campo **Solo (`hero_solar`)** de **Aurélio Vance** foi inteiramente esculpido em topologia limpa *quad-only* e renderizado em **Blender `3.6.23` EEVEE PBR**, substituindo a silhueta provisória por armadura soberana em cerâmica perolada, filigrana de ouro `#E5C158`, núcleo torácico de energia ciano, ombreiras aladas duplas com *driver* de `50%`, mãos articuladas de `5` dedos (`2` falanges cada), joelheiras losangulares (`50%` *driver*), botas de levitação, **Coroa Solar aberta/oca** em levitação constante (`+0.194 m`) e **manto fotônico inteiriço em malha contínua `30×28` translúcida** com borda dourada e brasa solar (`Zero-GC`). Os demais `5` Soberanos, a forma montada `mnt_solar`, `bas_solar`, `TacticalRangeDecalRenderer` e o catálogo **`6.5.0|eb81e3c9|149`** permanecem integralmente preservados.

| Métrica / Artefato `v6.7.0+45` | Especificação Verificada |
| :--- | :--- |
| **Escultura & Armature (`Armature_Hero_Solar_V670`)** | `54` ossos de deformação + `13` controles = `67` ossos (`quadRatio: 1.0`, `89.416` quads) |
| **Escala Canônica & Levitação (*Hover Kinematics*)** | Altura `1.89 m`, `pelvisHoverBaseMeters: 0.18 m`, `hoverAmplitudeMeters: 0.12 m` |
| **Coroa Solar & Fiação Dinâmica (`crown_master`)** | Parenteado a `bone_root_ground` com `LIMIT_ROTATION` (`±8°` em X/Z, giro livre em Y) e travado dinamicamente a `bone_head.tail` (`+0.194 m`, `3 px` de vão em `256 px`); malha `Mesh_Hero_Solar_Crown` acoplada via `CHILD_OF` |
| **Manto Translúcido Contínuo (`30×28` quads)** | `maxCapePenetrationMeters: 0.0`, `rearTranslucentCyanPx256: 4.431`, `rearGoldHemPx256: 1.043` |
| **Atlas Duplo GPU-Safe & Compatibilidade `v590`** | `hero_solar_v670_loco_sheet.png` (`2560×2048`, `1.483.584 B`) + `hero_solar_v670_action_sheet.png` (`2560×2048`, `1.549.637 B`) — `3.033.221 B` total (`160` quadros SSAA `BOX-premul`, `minBorderMarginRatio: 0.0312` / `8 px` sem corte) + `hero_solar_sheet.png` (`760.490 B`) |
| **Renderizador Runtime `O(1)` Zero-GC** | [`V670HeroSolarRenderer`](../lib/src/game/render3d/v670_hero_solar_renderer.dart) (`160` entradas de `handSockets`, `crownSockets`, `coreSockets`, `capeTailSockets` + pool de `40` brasas solares Zero-GC) |

![Prancha Turnaround & Auditoria Blender 3.6.23 — Aurélio Vance SOLO hero_solar (v6.7.0+45)](./assets/hero_solar_aurelio_vance_v670_turnaround_sheet.png)
