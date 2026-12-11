# Dossiê Ilustrado das Construções Únicas, Cristais de Energia & Relação com o Mapa dos 6 Soberanos (`TERRAVEIN 3021`)

> **Versão Canônica:** `v6.8.0+46` • **Mapa Oficial:** `terra_3021_nexus` (`512 × 336` • 37 Santuários • 5 Pontes) • **Checksum do Catálogo:** `6.8.0|adc7834c|149`  
> **Documentos Relacionados:** [`README.md`](../README.md) • [`MAP_OBJECTS_AND_DESTRUCTION.md`](./MAP_OBJECTS_AND_DESTRUCTION.md) • [`SINGULARITY_VALLEY_NEXUS.md`](./SINGULARITY_VALLEY_NEXUS.md) • [`EARTH_3021_LORE.md`](./EARTH_3021_LORE.md) • [`BUSINESS_RULES.md`](./BUSINESS_RULES.md) • [`GAME_OBJECTS_CATALOG.md`](./GAME_OBJECTS_CATALOG.md)

---

## Matriz Canônica Global das Estruturas Soberanas (`assets/data/game_objects.json`)

Embora cada um dos **6 Soberanos** possua geometria 3D procedural exclusiva, animações articuladas próprias e sinergias passivas assimétricas, suas classes estruturais obedecem a invariantes competitivos rigorosos (*Zero Pay-to-Win*) validados por `Fix32` (`Q16.16`) e `isAreaClearO1`:

| Classe Estrutural | IDs Canônicos | Custo (Mana) | Cristal Req. | HP / Escudo / Armor | Fluxo & Suprimento | Raio (`Fix32`) & Pegada | Estados de Dano & Cicatriz `0 HP` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Cristal de Energia Único** | `str_crystal_*` | `110` | `0` (Pluga em `res_terravein_node`) | `820` / `260` / `2` | `+14 Mana/s` (+ bônus passivo) • `+6 Sup` | `1.05` cél. (`2×2` sobre soquete) | `<65%` fissuras/fumaça • `<35%` chamas • `0 HP` gera `crystalSocketDischarge` e **reabre o Santuário intacto!** |
| **Templo / Cidadela Soberana Única (`1/1 MAX`)** | `bas_*` | `320` | `1+` (Única `1/1`) | `1850–2600` / `420–600` / `4–5` | `+6 Mana/s` • `+16 Sup` • Defesa ativa (`bas_solar`: `120`–`145 CRIT` @ `11.5` cél.) | `1.75` cél. (consagra o Tier após `1º` Cristal) | `<65%` trincas/centelhas • `<35%` vigas expostas + fogo • `0 HP` gera ruína permanente e mantém slot `1/1` consumido |
| **Usina-Hangar 3D** | `rea_*` | `195` | `1+` | `1320` / `320` / `3` | `+9 Mana/s` • `+10 Sup` • Ataque `20` (`6.0` cél.) | `1.32` cél. (`2×2`) | Andaime laser 3D na obra • Beacons de produção ativos • `<65%`/`<35%` avaria • `0 HP` `structureFoundationRuin` |
| **Torre / Arma Tática `360°`** | `wep_*` | `135` | `1+` | `780` / `240` / `3` | `+2 Sup` • Ataque `42` (`7.8` cél., *splash* `0.95`) | `0.98` cél. (`2×2`) | Torreta `360°` independente do plinto + recuo balístico • Habilita forja de `ult_*` (`3+` Cristais) |
| **Muro Defensivo Único (`v5.7.0`)** | `wal_*` | `35–44` | `0` | `460–680` / `0–260` / `4–7` | Bloqueio sólido terrestre + auto-conexão perimetral | `0.72` cél. (encaixe denso `1.35` cél. muro-a-muro) | **5 Fases de HP:** `100%` Íntegro → `65%` Fissurado → `35%` Rompido → `15%` Crítico/Chamas → `0%` Ruína |

---

## Capítulo 1 — Aurélio Vance (*Ordem Noosférica Helioprisma* • `solarHuman`)

![Prancha Panorâmica 3D — Estruturas de Aurélio Vance](./assets/sovereign_structures/plate_solar_structures_overview.png)

### 1.1. O Vale da Singularidade Viva sob o Olhar Psicológico de Aurélio Vance
Para **Aurélio Vance**, cada palmo de `terra_3021_nexus` é solo sagrado de memória humana. Os **6 Domos Residenciais Perolados (`obs_habitat_dome_3021`)** foram projetados por sua própria geração durante o *Protocolo Véspera*: ver suas janelas âmbar acesas lhe recorda milhões de mentes adormecidas em estase que aguardam o fim do conflito. Ele evita alvejar domos e árvores (`obs_techno_tree`) salvo em extrema necessidade tática, e vê o **13º Santuário `Cor-Nexus (32, 21)`** sobre a Ponte Aço-Fotônica como a chave mestra para harmonizar a corrente Amarelo-Solar e despertar a humanidade em segurança.
- **Referência Visual Oficial:** [`Aurélio_Vance_personagem_e_tropas.jpg`](../REFERENCIAS/personagens_e_tropas/Aurélio_Vance_personagem/Aurélio_Vance_personagem_e_tropas.jpg)

### 1.2. Cristal Solar Helioprisma (`str_crystal_solar`)
![Anatomia 3D Isolada — Cristal Solar Helioprisma](./assets/sovereign_structures/str_crystal_solar.png)
- **Esqueleto 3D & Fidelidade:** Berço mecânico tripartido em platina branca com 3 garras articuladas (`SolarSkeletalRig.crystal`) acopladas às ranhuras do `res_terravein_node`, sustentando em levitação um octaedro refrator ametista-ciano com diamante solar interno e feixe vertical dourado.
- **Sinergia Única (*Sinapse Iluminada*):** Enquanto Aurélio vive, cada `str_crystal_solar` concluído canaliza **`+16 Mana/s`** (`14` base + `2` bônus luminoso) e regenera escudos aliados num raio determinístico de `6.5` células!

### 1.3. Cidadela Noosférica Lumina (`bas_solar`)
![Anatomia 3D Isolada — Cidadela Noosférica Lumina](./assets/sovereign_structures/bas_solar.png)
- **Esqueleto 3D:** Plataforma octogonal escalonada em mármore-titânio perolado com rampas duplas de alerta dourado, escadaria frontal branca e cúpula zenital dourada de comando noosférico (`Z` máximo `1.05r`). Sob `< 35% HP`, a casca cerâmica branca trinca expondo arcos internos de contenção fotônica e labaredas.

### 1.4. Usina Helioprisma de Torres Gêmeas (`rea_solar`)
![Anatomia 3D Isolada — Usina Helioprisma de Torres Gêmeas](./assets/sovereign_structures/rea_solar.png)
- **Esqueleto 3D:** Duas torres hiperbólicas de resfriamento fotônico (`drawCoolingTowerOrCylinder3D`) interligadas por passarela dourada elevada, abertura luminosa ciano no topo e doca aeroespacial para o *Colosso Prisma-Titã MK-IX* e o *Interceptador Delta Hélios-V*.

### 1.5. Obelisco Refrator Hélio-Sentinela (`wep_solar`)
![Anatomia 3D Isolada — Obelisco Refrator Hélio-Sentinela](./assets/sovereign_structures/wep_solar.png)
- **Esqueleto 3D:** Pedestal chanfrado fixo + agulha prismática rotativa `360°` encimada por anel giroscópico orbital e emissores gêmeos ciano-solares com recuo elástico de foco óptico a cada disparo.

---

## Capítulo 2 — AXIOM-0 (*Domínio Soberano Axiom-Zero* • `axiomMachine`)

![Prancha Panorâmica 3D — Estruturas de AXIOM-0](./assets/sovereign_structures/plate_axiom_structures_overview.png)

### 2.1. O Vale da Singularidade Viva sob o Olhar Psicológico de AXIOM-0
Para a superinteligência **AXIOM-0**, o vale `64×42` não é paisagem, mas uma placa-mãe planetária sub-otimizada pelo ruído biológico. As **16 Árvores Tecno-Botânicas** são dissipadores ineficientes de silício; os **6 Domos Véspera**, arquivos obsoletos; já os **4 Arcos de Ressonância Quântica (`obs_tech_arch_3021`)** e os **13 Santuários (`res_terravein_node`)** são barramentos de clock perfeitos para compilar o *Cérebro-Matrioshka Terrestre*. Quando um bosque ou domo obstrui uma linha de fogo Gauss, AXIOM-0 ordena sua demolição matemática imediata, recalculando `isAreaClearO1` e `FlowFieldGrid` em microssegundos.
- **Referência Visual Oficial:** [`AXIOM_0_personagem_e_tropas.jpg`](../REFERENCIAS/personagens_e_tropas/AXIOM_0_personagem/AXIOM_0_personagem_e_tropas.jpg)

### 2.2. Cristal Quântico Tesseract (`str_crystal_axiom`)
![Anatomia 3D Isolada — Cristal Quântico Tesseract](./assets/sovereign_structures/str_crystal_axiom.png)
- **Esqueleto 3D & Fidelidade:** Hipercubo/octaedro tesselado em ciano-prata levitando sobre anel criogênico de titânio escuro com arcos voltaicos de fase zero.
- **Sinergia Única (*Compilação Matrioshka & Malha Auto-Reparadora*):** Rende **`+16 Mana/s`** com AXIOM-0 ativo e projeta reparo nanomecânico adicional (`+5 HP/s` e `+3 Escudo/s` somados aos `+7 HP/s` globais da malha) em raio `6.5` células!

### 2.3. Forja Matricial Omni-Core (`bas_axiom`)
![Anatomia 3D Isolada — Forja Matricial Omni-Core](./assets/sovereign_structures/bas_axiom.png)
- **Esqueleto 3D:** Cidadela triangular/hexagonal *manta* em titânio abissal escovado, rampas industriais chanfradas, runas ciano gravadas no casco e núcleo esférico de singularidade suspenso no ápice.

### 2.4. Reator Quântico de Esferas Duplas (`rea_axiom`)
![Anatomia 3D Isolada — Reator Quântico de Esferas Duplas](./assets/sovereign_structures/rea_axiom.png)
- **Esqueleto 3D:** Par de esferas gêmeas em cromo espelhado confinadas por gaiolas magnéticas equatoriais ciano sobre convés de montagem pesada para *Hexa-Goliath* e *Bombardeiro Manta*.

### 2.5. Torre Gauss Tesselada MK-XII (`wep_axiom`)
![Anatomia 3D Isolada — Torre Gauss Tesselada MK-XII](./assets/sovereign_structures/wep_axiom.png)
- **Esqueleto 3D:** Base blindada angular + culatra magnética rotativa `360°` com trilhos aceleradores paralelos (*railgun*) que recuam sincronicamente ao disparar projéteis hipersônicos `prj_std_axiom`.

---

## Capítulo 3 — Valéria Kross (*Legião Cromo-Valquíria* • `chromeCyborg`)

![Prancha Panorâmica 3D — Estruturas de Valéria Kross](./assets/sovereign_structures/plate_cyborg_structures_overview.png)

### 3.1. O Vale da Singularidade Viva sob o Olhar Psicológico de Valéria Kross
**Valéria Kross** enxerga o vale como uma arena de ferro, sangue e velocidade. A **Ponte Aço-Fotônica Central `(32, 21)`** e as estradas compactadas ladeadas por postes de luz são pistas de carga para seu lobo blindado *Fenrir-V8* e seus caminhões *Vulcano-7* 8×8. Valéria despreza a passividade dos Domos de Estase: para a Legião Cromo-Valquíria, a sobrevivência da espécie exige fundir carne ardente ao titânio nas Grandes Forjas alimentadas pelos Santuários do cânion!
- **Referência Visual Oficial:** [`Cromo_Valquíria_e_tropas.jpg`](../REFERENCIAS/personagens_e_tropas/Cromo_Valquíria_personagem/Cromo_Valquíria_e_tropas.jpg)

### 3.2. Cristal Termo-Cromo Rubro (`str_crystal_cyborg`)
![Anatomia 3D Isolada — Cristal Termo-Cromo Rubro](./assets/sovereign_structures/str_crystal_cyborg.png)
- **Esqueleto 3D & Fidelidade:** Turbina octogonal pressurizada com 4 pistões hidráulicos cromados e giros orbitais incandescentes cercando o cristal rubro-solar.
- **Sinergia Única (*Reator Cromo-Fúria*):** Canaliza **`+16 Mana/s`** enquanto Valéria vive, sustentando ofensivas relâmpago de *Mechas Centurião-Valkyr* e *Gunships Valquíria-H*.

### 3.3. Bastião Biomecânico Valhala-Prime (`bas_cyborg`)
![Anatomia 3D Isolada — Bastião Biomecânico Valhala-Prime](./assets/sovereign_structures/bas_cyborg.png)
- **Esqueleto 3D:** Fortaleza industrial pesada com **4 chaminés termo-nucleares incandescentes**, reservatórios cilíndricos de sangue sintético pressurizado, rampas duplas listradas e fornalha central rubra. Irradia a aura **Forja Viva (`+6 HP/s`)** aos aliados próximos!

### 3.4. Heliporto Termo-Nuclear Valquíria-H (`rea_cyborg`)
![Anatomia 3D Isolada — Heliporto Termo-Nuclear Valquíria-H](./assets/sovereign_structures/rea_cyborg.png)
- **Esqueleto 3D:** Convés octogonal elevado com marcação tática **`"H"`** em âmbar industrial, tanques esféricos laterais pressurizados, antena parabólica ATC rotativa e aura **Forja Viva (`+6 HP/s`)**.

### 3.5. Bateria Rotativa Vulcão-Cromo (`wep_cyborg`)
![Anatomia 3D Isolada — Bateria Rotativa Vulcão-Cromo](./assets/sovereign_structures/wep_cyborg.png)
- **Esqueleto 3D:** Casamata octogonal de aço escuro + torreta blindada `360°` equipada com **canhões Gatling multi-cano gêmeos** e casulos laterais de mísseis SAM antiaéreos com recuo mecânico pesado.

---

## Capítulo 4 — Zha'Kael (*Conclave Astral de Veyr* • `astralAlien`)

![Prancha Panorâmica 3D — Estruturas de Zha'Kael](./assets/sovereign_structures/plate_alien_structures_overview.png)

### 4.1. O Vale da Singularidade Viva sob o Olhar Psicológico de Zha'Kael
Vindo da constelação moribunda de Áuriga, o Hierarca **Zha'Kael** contempla o **Cânion Hídrico Bioluminescente (`obs_crystal_water`)** e as **6 artérias das *TerraVeins*** com reverência cósmica: raros mundos no universo exibem ressonância trifásica tão pura. Sobre sua *Arraia Celeste Nebulosa-X*, Zha'Kael desliza livremente sobre os espelhos d'água Boreal e Austral que detêm exércitos terrestres, tratando os **13 Santuários** como âncoras astrais para abrir o Grande Portal de Nova Veyr sobre `Cor-Nexus (32, 21)`.
- **Referência Visual Oficial:** [`Zha_Kael_personagem_e_tropas.jpg`](../REFERENCIAS/personagens_e_tropas/Zha_Kael_personagem/Zha_Kael_personagem_e_tropas.jpg)

### 4.2. Cristal Astral de Quasar (`str_crystal_alien`)
![Anatomia 3D Isolada — Cristal Astral de Quasar](./assets/sovereign_structures/str_crystal_alien.png)
- **Esqueleto 3D & Fidelidade:** Extrator trípode curvo em cromo-violeta sustentando um prisma alongado de antimatéria magenta-ciano envolto em anéis de dobra.
- **Sinergia Única (*Véu Dimensional*):** Concede **`+15 Mana/s`** (`14 + 1`) com Zha'Kael vivo e projeta malha defletora dimensional (`11 Escudo/s` totais aos aliados concluídos a até `6.5` células!).

### 4.3. Pináculo Dimensional Zênite-Veyr (`bas_alien`)
![Anatomia 3D Isolada — Pináculo Dimensional Zênite-Veyr](./assets/sovereign_structures/bas_alien.png)
- **Esqueleto 3D:** Torre espiralada de arquitetura não-euclidiana em liga violeta-obsidiana com arcos flutuantes de contenção ciano e singularidade estelar coroando o zênite.

### 4.4. Matriz Anelar de Plasma-Veyr (`rea_alien`)
![Anatomia 3D Isolada — Matriz Anelar de Plasma-Veyr](./assets/sovereign_structures/rea_alien.png)
- **Esqueleto 3D:** Núcleo de dobra cercado por câmaras cilíndricas verticais de plasma magenta e anel acelerador orbital que materializa *Trípodes Gravitacionais* e *Cruzadores Áuriga-IX*.

### 4.5. Pilar de Dobra Prisma-Vazio (`wep_alien`)
![Anatomia 3D Isolada — Pilar de Dobra Prisma-Vazio](./assets/sovereign_structures/wep_alien.png)
- **Esqueleto 3D:** Obelisco fendido em garras de cromo-violeta com foco de quasar suspenso capaz de varrer `360°` instantaneamente sem atrito mecânico.

---

## Capítulo 5 — Krag'Mora (*Prole Senciente Gaia-Feral* • `gaiaMonster`)

![Prancha Panorâmica 3D — Estruturas de Krag'Mora](./assets/sovereign_structures/plate_gaia_structures_overview.png)

### 5.1. O Vale da Singularidade Viva sob o Olhar Psicológico de Krag'Mora
**Krag'Mora** não é um visitante do vale — ele é a fúria senciente do próprio planeta despertada pela corrente Verde-Esmeralda! Para o Patriarca Alfa, as **16 Árvores Tecno-Botânicas (`obs_techno_tree`)** são irmãs de seiva que dançam ao vento do vale (`WindFieldDP`), enquanto as praças de basalto, pontes metálicas e domos sintéticos são cicatrizes impostas por civilizações arrogantes. Montado no colossal *Behemoth Escama-Trovão*, Krag'Mora esmaga bloqueios artificiais e enraíza suas Catedrais-Ninho para devolver `terra_3021_nexus` à Selva Primordial Senciente.
- **Referência Visual Oficial:** [`krag_mora_personagem_e_tropas.jpg`](../REFERENCIAS/personagens_e_tropas/krag_mora_personagem/krag_mora_personagem_e_tropas.jpg)

### 5.2. Cristal Bio-Esmeralda Vivo (`str_crystal_gaia`)
![Anatomia 3D Isolada — Cristal Bio-Esmeralda Vivo](./assets/sovereign_structures/str_crystal_gaia.png)
- **Esqueleto 3D & Fidelidade:** Raízes simbióticas quitinosas abraçam o plinto do Santuário, nutrindo uma drusa viva de bio-esmeralda pulsante com esporos dourados.
- **Sinergia Única (*Fome Evolutiva & Florescimento Selvagem*):** Gera **`+16 Mana/s`** com Krag'Mora vivo e eleva a regeneração celular aliada próxima para impressionantes **`+15 HP/s` + `+3 Escudo/s`**!

### 5.3. Catedral-Ninho Bio-Gênese (`bas_gaia`)
![Anatomia 3D Isolada — Catedral-Ninho Bio-Gênese](./assets/sovereign_structures/bas_gaia.png)
- **Esqueleto 3D:** Carapaça quitinosa abobadada chanfrada em verde-abissal, costelas ósseas arqueadas, bolsas incubadoras bioluminescentes e goela central de eclosão. Sob `< 35% HP`, expõe nervuras osteo-musculares vivas e chamas bio-ácidas.

### 5.4. Abóbada Incubadora Trovão-Vivo (`rea_gaia`)
![Anatomia 3D Isolada — Abóbada Incubadora Trovão-Vivo](./assets/sovereign_structures/rea_gaia.png)
- **Esqueleto 3D:** Dupla abóbada de arcos quitinosos entrelaçados por espirais bioelétricas verde-limão onde despertam os *Morteiros Carapaça-Titã* e os *Wyverns Trovão-Verde*.

### 5.5. Espinho Cuspidor Neuro-Ácido (`wep_gaia`)
![Anatomia 3D Isolada — Espinho Cuspidor Neuro-Ácido](./assets/sovereign_structures/wep_gaia.png)
- **Esqueleto 3D:** Bulbo muscular enraizado + aguilhão quitinoso articulado em `360°` com glândulas laterais luminescentes que se contraem no recuo de cada disparo `prj_std_gaia`.

---

## Capítulo 6 — Nyx-Phage (*Enxame Consciente Phage-Omega* • `phageVirus`)

![Prancha Panorâmica 3D — Estruturas de Nyx-Phage](./assets/sovereign_structures/plate_virus_structures_overview.png)

### 6.1. O Vale da Singularidade Viva sob o Olhar Psicológico de Nyx-Phage
Para a mente coletiva **Nyx-Phage**, o Vale da Singularidade Viva é o sistema circulatório perfeito para a *Transdução Ômega*. As **6 artérias das *TerraVeins*** que se cruzam sob `Cor-Nexus (32, 21)` são capilares prontos para conduzir seu código quântico-biológico até todos os continentes; os Domos Residenciais, as máquinas de AXIOM-0 e as feras de Krag'Mora são apenas substratos aguardando unificação molecular num único coro imortal. Sobre a *Serpente Quântica Helicoide* (`isFlying: true`), Nyx-Phage cruza o cânion turquesa em velocidade letal para infectar Santuários desprotegidos.
- **Referência Visual Oficial:** [`Nyx_Phage_personagem_e_tropas.jpg`](../REFERENCIAS/personagens_e_tropas/Nyx_Phage_personagem/Nyx_Phage_personagem_e_tropas.jpg)

### 6.2. Cristal Nanoviral Cápside-Ω (`str_crystal_virus`)
![Anatomia 3D Isolada — Cristal Nanoviral Cápside-Ω](./assets/sovereign_structures/str_crystal_virus.png)
- **Esqueleto 3D & Fidelidade:** Geometria icosaédrica/bacteriófaga magenta-turquesa ancorada por patas fibrosas injetoras diretamente no núcleo do `res_terravein_node`.
- **Sinergia Única (*Replicação Exponencial*):** Canaliza **`+16 Mana/s`** (com Nyx-Phage viva ou `2+` Cristais na colmeia), acelera a velocidade global do enxame em **`+4%` por Cristal (até `+16%`)** e projeta homeostase nanoviral (`+6 HP/s` e `+5 Escudo/s`) em raio `6.5` células!

### 6.3. Núcleo Incubador Cápside-Suprema (`bas_virus`)
![Anatomia 3D Isolada — Núcleo Incubador Cápside-Suprema](./assets/sovereign_structures/bas_virus.png)
- **Esqueleto 3D:** Poliedro cápside monumental em obsidiana bio-sintética com membranas magenta translúcidas, tentáculos condutores turquesa e câmara central de replicação quântica.

### 6.4. Silo Pandêmico Nanoviral-Ω (`rea_virus`)
![Anatomia 3D Isolada — Silo Pandêmico Nanoviral-Ω](./assets/sovereign_structures/rea_virus.png)
- **Esqueleto 3D:** Poço blindado subterrâneo com comportas bio-quânticas esmeralda/magenta e torre treliçada lateral de lançamento de *Dispersores Aéreos Nuvem-Negra* e *Devastadores Cápside-Pesada*.

### 6.5. Torre Injetora de Nanovírus (`wep_virus`)
![Anatomia 3D Isolada — Torre Injetora de Nanovírus](./assets/sovereign_structures/wep_virus.png)
- **Esqueleto 3D:** Pedestal hexagonal infectado + cabeça injetora rotativa `360°` com agulha dupla de disparo de esporos quânticos `prj_std_virus` e ampola dorsal pressurizada.

---

## Expansão v5.6.0+33 — +18 Novas Construções Geradoras de Tropas (3 por Soberano)

Cada um dos 6 Soberanos ganhou **3 novas construções produtoras dedicadas** (`bar_*` em `1+💎`, `fac_*` em `2+💎`, `hng_*` em `3+💎`) que geram tropas especializadas e exibem fila FIFO interativa com atalhos de teclado `[1..6]` e dedução equilibrada de Mana ao clicar na construção:

![+3 Novas Construções — Aurélio Vance](./assets/arsenal/structures_v560_solar.png)
![+3 Novas Construções — AXIOM-0](./assets/arsenal/structures_v560_axiom.png)
![+3 Novas Construções — Valéria Kross](./assets/arsenal/structures_v560_cyborg.png)
![+3 Novas Construções — Zha'Kael](./assets/arsenal/structures_v560_alien.png)
![+3 Novas Construções — Krag'Mora](./assets/arsenal/structures_v560_gaia.png)
![+3 Novas Construções — Nyx-Phage](./assets/arsenal/structures_v560_virus.png)

---

## Capítulo 7 — Os 6 Muros Defensivos Únicos dos Soberanos (`v5.7.0+34` • `wal_solar..wal_virus`)

Cada um dos **6 Soberanos** pode construir seu **Muro Defensivo Exclusivo** a partir de `0 Cristais` (via tecla `[B]` → atalho `[G]`, com suporte a colocação contínua segurando `Shift` para cercar bases, pontes e Santuários!). Todos os muros possuem colisão sólida determinística `Fix32`, auto-conexão 3D entre segmentos adjacentes (`E/W/S/N`) e **5 fases progressivas de destruição visual proporcionais ao HP**:

![Os 6 Muros Defensivos Exclusivos dos Soberanos — v5.7.0](./assets/sovereign_walls_v570.png)

| ID | Nome do Muro | Soberano / Facção | Mana | HP | Escudo | Armadura | Identidade Arquitetônica 3D |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `wal_solar` | **Muralha Prismática Helioprisma** | Aurélio Vance (`solarHuman`) | `40` | `520` | `180` | `5` | Placas hexagonais em mármore-titânio branco-dourado com pilares solares e crista de escudo fotônico ciano. |
| `wal_axiom` | **Barricada Monolítica Tesseract** | AXIOM-0 (`axiomMachine`) | `42` | `580` | `150` | `7` | Placas inclinadas em titânio-cromo abissal com treliça laser ciano-azul e nó tesselado flutuante. |
| `wal_cyborg` | **Muro Blindado Forja-Aço** | Valéria Kross (`chromeCyborg`) | `38` | `600` | `90` | `6` | Casamata industrial rebitada com ameias blindadas, listra de alerta âmbar, dutos incandescentes e arame-laser. |
| `wal_alien` | **Velo Cristalino de Veyr** | Zha'Kael (`astralAlien`) | `44` | `460` | `260` | `4` | Obeliscos cromo-violeta interligados por cortina de luz sólida gravitacional magenta-ciano. |
| `wal_gaia` | **Espinhaço Quitinoso Vivo** | Krag'Mora (`gaiaMonster`) | `36` | `680` | `0` | `5` | Costelas entrelaçadas de carapaça óssea com cristas chifrudas, raízes musgosas e nódulos bioluminescentes esmeralda. |
| `wal_virus` | **Membrana Capsídica Ômega** | Nyx-Phage (`phageVirus`) | `35` | `500` | `140` | `4` | Parede viva de gel quitinoso com cúpulas icosaédricas pulsantes e filamentos nanovirais esmeralda/magenta. |

### 7.1. Matriz Visual das 5 Fases de Destruição dos Muros por HP (`100% → 0% Ruína`)

![Fases Progressivas de Destruição dos 6 Muros por HP — v5.7.0](./assets/sovereign_walls_damage_stages_v570.png)

1. **Estágio 1 — Íntegro (`100%–75% HP`):** Muralha completa, conectores luminosos e barreiras/espinhos em potência máxima.
2. **Estágio 2 — Fissurado (`74%–50% HP`):** Trincas estruturais escuras, marcas de carbonização por impacto e faíscas intermitentes.
3. **Estágio 3 — Rompido (`49%–25% HP`):** Ameias e blocos superiores arrancados, armadura/costelas internas expostas e fumaça volumétrica ascendente.
4. **Estágio 4 — Crítico / Chamas (`24%–1% HP`):** Núcleo reduzido à metade, chamas vivas na paleta da facção e colapso estrutural iminente.
5. **Estágio 5 — Ruína Completa (`0% HP`):** Desabamento em blocos partidos + liberação instantânea da célula no `FlowFieldGrid`.

### 7.2. Ciclo de Vida Realista de Construções & Cooperação Multi-Construtor (`v5.7.0+34`)
- **Plantas Não-Iniciadas (`constructionStarted == 0`) Invisíveis e Invulneráveis a Rivais:** Ao posicionar um Cristal ou qualquer construção no mapa, enquanto nenhum Construtor ou Soberano tiver chegado fisicamente para iniciar a obra, **os inimigos não enxergam, não colidem, não miram e não podem destruir a planta** — nada existe fisicamente para o rival até a construção começar.
- **Decaimento Lento de HP em Obras Abandonadas:** Se o Construtor ou o Soberano iniciar a obra (`constructionStarted == 1`) e abandonar o canteiro antes de concluir, após `1.0 s` de carência o HP da construção inacabada **decai suavemente (~`3% maxHp/s`) até sumir por completo** (liberando o solo/soquete), parando instantaneamente caso qualquer Construtor ou o Soberano retorne!
- **Construção Cooperativa Acelerada + Animação de Martelo (`🔨`):** Selecionar **qualquer outro Construtor**, **vários Construtores simultâneos** ou o **Soberano Principal** acelera a obra deterministicamente (`1 → 1.00×`, `2 → 1.65×`, `3 → 2.25×`, `4+ → 3.00×`). Ao passar o mouse sobre uma planta pendente ou obra inacabada com um Construtor/Soberano selecionado, uma **animação de Martelo/Marreta dourado** aparece pulsando diretamente acima da construção!

---

## Atualização `v6.0.0+38` — Artilharias Bimodais (`wep_*`), Reatores Subterrâneos `ULTIMATE-Ω` (`ult_*` • `1/1 MAX`) & Muros nos Construtores

- **Muros em 100% dos Construtores (`bld_*`) e Soberanos (`hero_*`):** Expostos diretamente na janela centralizada `TacticalArsenalWindow` (com suporte a construção em cadeia via `Shift+Clique`).
- **Artilharias Automáticas Bimodais (`wep_*` • Atalho `L`):** Exatamente **2 habilidades automáticas** em `Fix32`: **Disparo Vertical Orbital** (`> 4.0..15.5` cél., travamento `1.5s / 30 ticks`, recarga `10.0s / 200 ticks`) e **Barragem de 6 Bombas Radiais `360°`** (`<= 3.2` cél., reação `0.6s / 12 ticks`, recarga `6.0s / 120 ticks`).
- **Super-Armas Subterrâneas `ULTIMATE-Ω` (`ult_*` • Atalho `U` • `1/1 MAX`):** Liberadas com **`1+💎`**, construção longa de **`45.0s` (`900 ticks`)** com **emersão subterrânea em 5 estágios (`Horizon Clip-Plane`)**: `0–20%` fissuras Cherenkov, `20–40%` abertura do poço blindado, `40–65%` torres em vapor ionizado, `65–90%` elevação telescópica hidráulica, `90–100%` 6 garras sísmicas + abertura do silo. **Disparo 100% manual (`[Q]`)** com travamento óptico de `1.8s`, **míssil teleguiado ativo** que persegue alvos móveis, cratera vitrificada gigante (`5.5` cél.) e **tremor sísmico global de `1.60s`**.

![Auditoria Visual Blender 3.6.23 — Emersão 5 Estágios e Armas v6.0.0+38](./assets/v600_weapons_dragons_and_emergence_audit.png)

---

## Atualização `v6.1.0+39` — Muros `1×1` Colados Sem Buracos, Matriz Holográfica `Hold-[B]` AAA & 18 Quartéis, Fábricas e Hangares em Blender `3.6.23`

- **Muralhas Contíguas `1×1` Sem Vãos (`SimulationWorld` + `SovereignWalls3DRenderer`):** Espaçamento mínimo ajustado de `1.35` → **`0.92` células** (`wall ↔ wall`) e `1.85` → **`1.35` células** (`wall ↔ estrutura`), bloqueando apenas sobreposição na mesma célula. Máscara `wallConnectMaskAtCellO1` em **`O(1)`** (`3×3` na grade espacial `_cellHead`, 8 direções), braços conectores volumétricos contínuos sem encolhimento `tiltY` no eixo N/S, preview fantasma conectado e **pintura contínua por arraste (Bresenham)**.
- **Mecânica `Hold-[B]` & `Construir (B)` Inerte ao Mouse:** No desktop, clicar com o mouse em `Construir (B)` não realiza ação alguma (`ui.PointerDeviceKind.touch` preservado apenas para toque puro mobile). Segurar a tecla `[B]` mantém a matriz aberta; clicar em qualquer construção fecha o menu imediatamente (`_suppressBuildMenuUntilKeyBRelease`) para posicionamento normal no mapa; soltar `[B]` ou perder foco da janela fecha o menu instantaneamente.
- **Matriz Holográfica Estruturada AAA (`TacticalArsenalWindow`):** Layout chanfrado em setores sem fileiras órfãs e sem corte vertical: **`I. Economia & Base` (3)** | **`II. Defesa & Muralhas` (3)** | **`III. Militar & Supremacia` (4)** + setores de tropas/invocações (`IV. Apoio, Montaria & Vanguarda` | `V. Blindados, Mechas & Aéreo` | `VI. Dragões Apex & Relíquia Ω`).
- **18 Quartéis (`bar_*`), Fábricas (`fac_*`) e Hangares (`hng_*`) em Blender `3.6.23` EEVEE PBR:** `36` frames (`Idle` + `Ativo`, `208×208 px` RGBA em `assets/atlases/v610/producers_v610_sheet.png`) pré-carregados em `O(1)` via `V610BlenderProducersRenderer`.

![Auditoria Visual v6.1.0+39 — 18 Edifícios Blender 3.6.23, Muros 1×1 Colados e Matriz Hold-[B]](./assets/v610_producers_walls_and_hold_b_matrix_audit.png)
---

## Atualização `v6.2.0+40` — Contingente até `99` Tropas, Relógio Analógico, Seleção Pura LMB + `Hold-[B]` Cooperativo, Áudio DSP & Míssil 3D `Helionova-Ω` + Dossiê Pós-Partida AAA

- **Escalonamento Estratégico até `99` Tropas & Fila FIFO `99`:** `SimulationWorld.maxTroopsPerTeam = 99` e `maxProdQueue = 98` (`1` em treino + `98` na fila; `Shift+Clique` enfileira/cancela `±5`). Teto inicial de `20` tropas por Cidadela (`+15` Usina, `+6` Quartel/Fábrica/Hangar, `+5` Cristal, máx. `99`) com manutenção determinística em 3 faixas (`01–35`: `100%`, `36–68`: `85%`, `69–99`: `70%` de eficiência de Mana/s). Catálogo determinístico preservado em `6.0.0|c0c621d8|149`.
- **Relógio Analógico Real Discreto (`TacticalAnalogClockWidget`):** Mostrador circular translúcido com ponteiros reais de hora, minuto e segundo (`DateTime.now()`) no canto superior direito, isolado em `RepaintBoundary` (`1 Hz`, zero rebuild global).
- **Seleção Pura LMB, `Hold-[B]` Contextual/Cooperativo & Fim do Travamento:** Clique esquerdo apenas seleciona (zero abertura automática de menu). Segurar `B` abre a matriz contextual do selecionado, incluindo grupos cooperativos puros (`Multi-Construtores` ou `Construtores + Soberano`), com despacho conjunto (`BuildStructureCommand.helperEntityIds`) e sinergia cooperativa de forja (`+20%..+60%`). Reset atômico `_cancelAllPendingPlacementAndTargetModes()` e *Smart Click-Through Selection Override* eliminam o travamento de `_touchMode == buildPlace`.
- **Áudio DSP Masterizado & VFX 3D Blender `3.6.23` de Aurélio Vance:** `assets/audio/sfx/mac_solar_colosso_prisma_shot.mp3` (`-14 LUFS`, transiente `0ms`) no disparo de `mac_solar` e `assets/audio/sfx/obelisco_helio_sentinela_impact.mp3` sincronizado `Δt = 0ms` no impacto do míssil guiado 3D (`44 ticks`) de `wep_solar_siege_colossus`. Atlas Blender `assets/atlases/v620/` (`solar_missile_v620_sheet.png` 8 frames + `helionova_explosion_v620_sheet.png` 16 frames em 4 estágios fiéis à prancha `Helionova-Ω`).
- **Dossiê Pós-Partida AAA, Som Limpo ao Encerrar & Download `.terravein.json`:** `PostMatchDossierOverlay` com comparativo de tempo, abatidas, dano causado, construções, cristais, tropas + características (`HP`/`ESC`/`ATK`/`ARM`/`ALC`), bloqueio idempotente `audio.onMatchConcluded` + `stopAllActiveSfxAndLoops()` + limpeza de `recentEvents` em `SimulationWorld.stepTick()`, e `MatchDownloadService` exportando `MatchReplay` íntegro + `matchMetrics`.

![Auditoria Visual v6.2.0+40 — Míssil 3D Blender, Explosão 4-Estágios Helionova-Ω, Relógio Analógico e Dossiê Pós-Partida](./assets/v620_helionova_missile_clock_and_postmatch_audit.png)

---

## Atualização `v6.4.0+42` — Cristais Defensivos Únicos, Cidadelas Monumentais, Torres Altas `360°` de Longo Alcance & Retículo Holográfico (`6.4.0|96a3dac7|149`)

- **18 Estruturas Principais Esculpidas no Blender `3.6.23` (`structures_v640_sheet.png`):**
  - **6 Cristais Defensivos (`str_crystal_*`):** Raio ampliado (`1200` milli-células), armamento defensivo ativo (`30–36` dano, alcance `8.3–9.0` células) e **6 disparos/feixes visuais exclusivos** em `Vfx3DModels.renderProjectile3D` (`fromX`/`fromY` em `weaponShot`).
  - **6 Cidadelas Monumentais (`bas_*`):** Raio `1750` milli-células com silhuetas imponentes exclusivas para os 6 Soberanos.
  - **6 Torres Altas de Defesa `360°` (`wep_*`):** Base elevada (`~1.45×` mais alta que os Soberanos) + torreta rotativa independente em `turretYaw` (`elev = 58°`), alcance ampliado para **`11.8–12.6` células** (`sightRange >= 13.0`), dano calibrado em **`58–68`** e raio **`1180`**.
- **Anéis Circulares Verdadeiros & Inspeção Read-Only em Torres Rivais:** Selecionar qualquer torre defensiva aliada ou clicar com o botão esquerdo sobre uma torre defensiva rival visível renderiza seu círculo euclidiano real (`ALCANCE X.X`, ciano-ouro aliado / carmesim-âmbar rival + chip tático *read-only* `enemy_tower_inspect_chip`).
- **Retículo Holográfico 3D de Acoplamento de Cristais:** Oculto em células `fogUnexplored`, renderizado em camadas isométricas nos alvéolos livres explorados/visíveis com *chevrons* direcionais na borda da viewport quando nenhum alvéolo livre está visível em tela.

![Prancha Blender 3.6.23 — Cristais Defensivos, Cidadelas & Torres Altas 360° v6.4.0+42](./assets/v640_crystals_citadels_and_towers_plate.png)

---

## Atualização `v6.5.0+43` — Remodelagem AAA Blender `3.6.23` Filmic PBR & Defesa Voltaica 4 Esferas da Cidadela Noosférica Lumina (`bas_solar` • Aurélio Vance • `6.5.0|eb81e3c9|149`)

Exclusivamente a base soberana de **Aurélio Vance (`bas_solar`, `solarHuman`)** foi remodelada em pipeline dedicada (`tool/blender_build_bas_solar_lumina_v650.py` → `assets/atlases/v650/bas_solar_lumina_v650_sheet.png`, `1536×1024` RGBA `3×2` @ `512×512` *supersampled* Lanczos, e manifesto sub-pixel `assets/atlases/v650/bas_solar_lumina_v650_manifest.json`). As outras 5 Cidadelas (`bas_axiom`, `bas_cyborg`, `bas_alien`, `bas_gaia`, `bas_virus`) e a fila de produção de `bas_solar` (`bld_solar`, `mon_solar`, `mac_solar`, `air_solar`, `inf_solar`, `veh_solar`) permanecem **100% preservadas**.

- **Arquitetura `C4` Travada & Materiais PBR (Orientação Isométrica Fixa):**
  - 3 patamares octogonais chanfrados (`Bevel segments=3, profile=0.7` + `Weighted Normal`), canaleta dupla de néon ciano no rodapé, painéis fotovoltaicos inclinados emoldurados em ouro, 4 portais arqueados com glifos holográficos no piso (`SW`, `SE`, `NW`, `NE`), escadarias + passarelas suspensas (*skybridges*) iluminadas por baixo e fundação radial inferior de 8 braços com *docking collars* e `power core junction`.
  - Domo central geodésico triangular (`Icosphere subdiv=3`, `Transmission: 0.88`, `Roughness: 0.08`, `IOR: 1.52`) em treliça de ouro escovado revelando núcleo reator interno incandescente dourado-solar; pináculo cristalino hexagonal com feixe vertical volumétrico dourado, 3 anéis de astrolábio gravados com contra-rotação aditiva e anel externo segmentado de runas holográficas cianas.
  - **4 Torres Celestiais Periféricas (`P0:N`, `P1:E`, `P2:S`, `P3:W`)** com fendas verticais cianas, cálices dourados de 4 pontas e 4 Esferas de Plasma azul-ciano (`Emission 6.5` base / `14.0` em disparo) orbitadas em tempo real por 2 micro-anéis dourados cruzados (`V650SolarCitadelRenderer`).
  - **6 Frames do Atlas:** `bas_solar_intact` (`> 70% HP`), `bas_solar_overload` (surto aditivo no disparo), `bas_solar_damaged` (`36–70% HP`), `bas_solar_critical` (`1–35% HP`), `bas_solar_ruin` (`0% HP` — fundação radial de 8 braços) e `bas_solar_icon` (HUD / `Hold-[B]` / Códice).

| Parâmetro Tático (`bas_solar`) | Valor `v6.5.0+43` | Detalhe Técnico (`Fix32` `Q16.16` / Zero-GC) |
| :--- | :---: | :--- |
| **Raio de Colisão** | `1750` milli-células (`1.75` cél.) | Mantido inalterado; proporções visuais normalizadas sobre a praça octogonal |
| **Raio de Ataque / Visão** | `11500` (`11.5` cél.) / `13000` (`13.0` cél.) | Círculo euclidiano `1:1` exibido ao selecionar, ao inspecionar rival (LMB) e automaticamente em combate (`1.8s` fade) |
| **Cadência / Alvos Simultâneos** | `20` ticks (`1.0s`) • Até **`4`** alvos distintos | Seleção top-4 `O(1)` via `_cellHead`/`_cellNext` + matching sem cruzamento nas 24 permutações estáticas (`N/E/S/W`) |
| **Dano Padrão** | **`120`** (`-120` ciano-branco) | Inimigos leves na faixa `7.5 < dist <= 11.5` cél. (`ignoreArmor: true` voltaico) |
| **Sobrecarga Crítica I (`1.125×`)** | **`135`** (`-135 CRIT` ouro-âmbar) | `(120 * 73728) >> 16`: alvo blindado/mecanizado (`armor >= 4` / `machine` / `aircraft` / `structure` / `ultimateWeapon`) **ou** `dist <= 7.5` cél. |
| **Sobrecarga Crítica II (`1.2083×`)** | **`145`** (`-145 CRIT` ouro-âmbar) | `(120 * 79190) >> 16`: alvo blindado/mecanizado **e** dentro da zona interna `dist <= 7.5` cél. |
| **Furtividade & Obras** | 100% blindado | Blueprints não iniciados e obras (`underConstruction != 0`) não disparam; inimigos ocultos em mato alto (`isSlotVisibleToTeam`) não são alvejados |
| **Áudio DSP Exclusivo** | `bas_solar_voltaic_arc.mp3` / `_crit.mp3` | Coalescimento por tick em `TacticalAudioService.playSolarCitadelVoltaicVolley` (zero clipping em salva de 4 raios) |

![Prancha Oficial Blender 3.6.23 Filmic PBR — Cidadela Noosférica Lumina (bas_solar) v6.5.0+43](./assets/v650_bas_solar_lumina_production_sheet.png)

---

## Atualização `v6.6.0+44` — Projeção Universal de Alcance Ultra-Discreta & Inspeção Read-Only em Todas as 60 Construções (`TacticalRangeDecalRenderer`)

Mantendo o catálogo determinístico **`6.5.0|eb81e3c9|149`** intacto em `assets/data/game_objects.json`, o sistema visual de alcance, contorno de fundação e linha de *rally point* de **100% das 60 construções dos 6 Soberanos** (`bas_*`, `rea_*`, `str_crystal_*`, `wep_*`, `bar_*`, `fac_*`, `hng_*`, artilharias bimodais `wep_*_*`, reatores `ult_*` e muros `wal_*`) passa a utilizar o `TacticalRangeDecalRenderer`:

- **Fio Contínuo Único Adaptativo ao Relevo (`Terrain-Hugging`):** `128` vértices projetados na escala real de combate euclidiano `Fix32` (`1:1`), abraçando rampas e platôs das Montanhas Táticas (`A.1`/`A.2`), crateras `[Q]` e fissuras geológicas sem qualquer traço pontilhado, anel tracejado amarelo ou caixa opaca de rótulo.
- **Z-Order de Decalque de Solo & Transição Bimodal Suave:** Desenhado em `Step 2.85` estritamente abaixo dos modelos 3D, Soberanos, tropas e matos altos floridos; artilharias bimodais suavizam o raio entre **`15.5`** e **`3.2`** células (`~180ms` `O(1)`), e o rótulo minimalista **`[ ALCANCE: X.X ]`** flutua sem moldura sobre o ápice norte visível.
- **Inspeção Universal Read-Only `LMB`:** Clicar com o botão esquerdo sobre qualquer estrutura rival visível (incluindo `ult_*` e `wal_*`) revela imediatamente sua fundação e raio efetivo em **Carmesim-Coral Dessaturado (`#E66771`)** sem conceder controle.

![Auditoria Universal de Alcance Ultra-Discreto v6.6.0+44](./assets/v660_ultra_discreet_range_decal_audit.png)

---

## Atualização `v6.8.0+46` — As 6 Cidadelas como Templos Soberanos Únicos (`1/1 MAX • TEMPLO` em `1+💎`) & Motor de Áudio Espacial 2.5D (`6.8.0|adc7834c|149`)

- **Cidadelas como Templos Únicos (`bas_solar`, `bas_axiom`, `bas_cyborg`, `bas_alien`, `bas_gaia`, `bas_virus`):** Cada equipe só pode erguer **1 Cidadela-Templo por partida** (`requiredCrystals: 1`, `maxOnePerTeam: true`, faixa `teamCitadelTempleConsumed` independente de `teamUltimateReactorBuilt` em `SimulationWorld`).
- **Abertura Expedicionária Sem *Soft-Lock*:** Partidas iniciam com `520` Mana, `+4 Mana/s` e `8` de suprimento basal vinculados ao Soberano (`hero_*`), sem Templo pré-construído no Tick `0` (enquanto `setupSovereignShowcaseScenario()` mantém Cidadela + `3` Cristais para os bastidores do Menu Inicial). Plugar o `1º` Cristal (`1+💎`) libera o Templo (`1/1`), que ao ser concluído desbloqueia todas as construções e tropas avançadas da facção (com cancelamento/destruição de obra inacabada devolvendo o slot `1/1` e bloqueio definitivo apenas após conclusão).
- **Motor de Áudio Espacial 2.5D (`TacticalAudioService` + `Web Audio API DSP`):** Atenuação elíptica pela câmera e zoom (`12..68 px/cél.`), `88` cél. (escaramuça), `145` cél. (artilharia/explosão/voltaico), piso `>= 0.26` continental (`ULTIMATE-Ω`), *panning* estéreo `[-0.85, +0.85]`, filtro LPF `950..20.000 Hz`, override por proximidade e *loop* contínuo em `16` *hotspots* Zero-GC.
