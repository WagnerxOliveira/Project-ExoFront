<div align="center">
  <img src="assets/branding/terravein_crest_1024.png" alt="TERRAVEIN: SOVEREIGNS OF 3021 Official Crest" width="136" height="136" />

  # 🌍 TERRAVEIN: SOVEREIGNS OF 3021

  **Estratégia em Tempo Real (RTS) Isométrico 3D na Terra Pós-Singularidade — Navegador Web, Android e iOS**

  [![Jogar Agora na Web (Vercel)](https://img.shields.io/badge/%F0%9F%8C%90%20JOGAR%20AGORA%20NA%20WEB-project--exofront.vercel.app-10B981?style=for-the-badge)](https://project-exofront.vercel.app)
  [![Baixar App Mobile (APK & iOS)](https://img.shields.io/badge/%F0%9F%93%B2%20BAIXAR%20CELULAR-v5.4.0%2B31-00E5FF?style=for-the-badge)](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)

  [![Plataformas](https://img.shields.io/badge/Plataformas-WebAssembly%20%7C%20Android%20%7C%20iOS-FACC15)](./docs/SETUP_AND_STACK.md)
  [![Segurança Supabase](https://img.shields.io/badge/Supabase%20RLS-Zero--Trust%20100%25-10B981)](./docs/SECURITY_AND_SUPABASE.md)
  [![Catálogo 3D](https://img.shields.io/badge/Objetos%20RTS%203D-83%20Entidades%20(v5.1.0)-A855F7)](./docs/GAME_OBJECTS_CATALOG.md)
</div>

---

## 🌐 Jogar Agora no Navegador (Vercel) ou Atualizar no Celular

- **▶️ Jogar Online Agora (WebAssembly 60–144 FPS, sem instalar nada):** **[https://project-exofront.vercel.app](https://project-exofront.vercel.app)**
- **📲 Instalar ou Atualizar no Celular (`v5.4.0+31`):**
  - **Já tem o app instalado?** Basta abrir o jogo no celular e tocar no botão discreto **`Atualizar v5.4.0`** no canto superior direito do Menu Principal (download seguro com verificação criptográfica `SHA-256` *fail-closed* em 1 toque!).
  - **Primeira instalação Android / iOS:** Acesse **[GitHub Releases (`v5.4.0+31`)](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)** ou siga o **[Tutorial Mobile Passo a Passo](./docs/MOBILE_INSTALL_AND_UPDATES.md)**.

---

<div align="center">
  <img src="assets/branding/terravein_panorama_1024.png" alt="Os Seis Soberanos da Terra em 3021" width="520" />
</div>

---

## 🎯 O Que Você Encontra em `TERRAVEIN: SOVEREIGNS OF 3021` (`v5.4.0+31`)

Ambientado na **Terra no ano de 3021**, onde o avanço tecnológico exponencial deu origem às **Veias de Tecnologia (*TerraVeins*)** — condutos sub-crustais vivos que cruzam florestas bioluminescentes, águas hiper-cristalinas e domos solares pulsando com correntes elétricas **azuis, verdes e amarelas**:

- **🎛️ Console Holográfico Retangular Compacto (`maxWidth: 980px`), Minimapa no Centro Inferior, Retratos Vivos `60–144 FPS` & Poderes de Teclado das Tropas (`v5.4.0+31`):**
  - **🧭 Minimapa Simétrico no Centro Inferior (`Alignment.bottomCenter`, `X = 50%`):** Quadrante superior esquerdo e cantos inferiores 100% livres! O `TacticalMinimap` + pílulas `G1..G4` formam o **Núcleo Central** entre duas alas simétricas de mesma largura (`TacticalCommandDeckHud`, `maxWidth: 980px`).
  - **🎬 Dois Retratos "Em Movimento" a `60–144 FPS` (`Zero-GC` / `Zero-setState`):** **Ala Esquerda permanente do Soberano** (`LiveSovereignPortraitWidget` com respiração esquelética DP `O(1)`, Halo/Tesseract 4D/Anéis Giroscópicos orbitais, partículas da facção, cintilação de escudo, pulso vermelho de Regicídio, barras vivas de Vida/Escudo com `+regen/s`, Dano/DPS/Blindagem/Alcance, barra dourada `[Q]` e teclas `[F][X] Construir (B) | [1..6]`) + **Ala Direita viva das Tropas e Estruturas** (`LiveTroopHoloPortraitWidget` *Holo-Lit 3D* com plataforma giratória, torreta varrendo, subgrupos `[TAB]` e grade inferior de 6 mini-retratos vivos do esquadrão com paginação `+N` e `Shift+Clique`).
  - **⌨️ Poderes & Habilidades Táticas Reais das Tropas pelo Teclado (`[Q]` + `[E]`, `[R]`, `[T]`) em `Fix32` Determinístico:** `CastTroopAbilityCommand` (`'cast_troop_ability'`) + 5 arrays SoA pré-alocados (`troopAbilityCd0..2`, `troopFireBuffTicks`, `troopSpeedBuffTicks`) integrados ao `computeStateHash()` e `MatchReplay` para todas as 6 facções e todas as 6 categorias (`machine`, `monster`, `aircraft`, `mount`, `harvester`, `structure`: *Rajada Concentrada*, *Sobrecarga Motora*, *Nano-Reparo*, *Surto de Assalto*, *Pós-Combustor*, *Solda Turbo +12 ticks*, *Sobrecarga Defensiva* e *Protocolo de Fortificação*) + auras 3D cacheadas em `Vfx3DModels`.

- **🌌 Era Mega-Continental `512×336`, Shaders GLSL GPU, Bioma PBR HD, Tela Cheia Nativa & 10 Cursores Táticos (`v5.3.1+30`):**
  - **🗺️ Mega-Continente Simétrico `512×336` (`172.032` células = `64×`) + Cache LRU `O(1)` (`<= 28` de `176` chunks):** Simetria pontual exata em torno do **Alvéolo `Cor-Nexus (256, 168)`**, **5 Pontes Simétricas** (*Ártica, Boreal, Cor-Nexus, Austral, Antártica*), **37 Santuários de Cristal**, **84 Árvores Botânicas HD**, **24 Domos**, **12 Arcos Quânticos**, **46 Bacias Hídricas + 4 Lagoas Laterais**, zoom `12..68px`, corredor progressivo de Dial (`< 2.5ms`) e uso constante de RAM/VRAM via lista duplamente encadeada `Int32List`.
  - **🌍 Abertura Cinematográfica AAA em 3 Atos com Shader GLSL (`shaders/earth_3021_intro.frag`):** Ray-sphere 3D da Terra 3021 (`assets/intro/earth_3021_equirect.png`) com terminador dia/noite, especular nos oceanos, brilho noturno das cidades e *TerraVeins*, nuvens em paralaxe, halo Rayleigh Fresnel, nebulosa profunda HD e Cristal Primordial HD.
  - **🌊 Água Realista GPU (`shaders/living_water_3021.frag`), Terreno PBR Multi-Camada, Grama `Canvas.drawAtlas` & Árvores 2.5D HD:** Batimetria contínua com refração sobre leito de seixos (`water_bed_seamless.png`), cáusticas orgânicas, espuma de margem e esteiras de ponte; texturas PBR *seamless* (`512×512`) com anti-tiling multi-oitava e decais HD; 8 tufos de grama/samambaias com vento vivo Zero-GC; e 4 espécies/estados de árvores esculpidas com sombras direcionais SE e balanço ancorado nas raízes.
  - **🖥️ Tela Cheia Nativa Web (`F11` / `Alt+Enter`) & 10 Cursores Hardware Zero-Latency (`O(1)`):** Botão `Tela Cheia` em Abertura, Menu e Batalha preservando o centro da câmera no *resize*, mais conjunto completo de 10 cursores personalizados (`web/cursors/*.png`) com prioridade contextual em tempo constante.

- **🎙️ Voz Oficial de Estúdio "Helioprisma" — Aurélio Vance em `pt-BR` (`v5.2.0+28`):**
  - **Atuação Vocal Neural Masterizada ([`aurelio_vance_battle_cry.mp3`](./assets/audio/voices/aurelio_vance_battle_cry.mp3)):** *"Pela mente humana eterna — avante às veias solares!"* em barítono lírico solar (`pt-BR` culto), dirigida em 3 micro-tempos (*Juramento* → *Cesura Sináptica `300 ms`* → *Ordem de Avanço*), masterizada com EQ cirúrgico (`HPF 85 Hz` + *Air Shelf* `+2,5 dB > 6,5 kHz`), camada simbiótica da IA ética (`+12 semitons` a `-18 dB` + *LPF 4 kHz* + *Chorus*), *Shimmer Reverb* por convolução (`25 ms / 0,85 s`), acorde neuro-solar `Dadd9` e normalização `-14 LUFS` (`tool/build_aurelio_vance_voice.py`).
  - **Motor de Voz `O(1)` Multiplataforma:** Reprodução imediata em canal dedicado sem sobreposição no Menu Principal e em Batalha no Navegador WebAssembly, Android e iOS, com banner tático sincronizado (`4,6 s`).

- **🛡️ Física Sólida Estrita, Rotação 3D Real `360°`, Regicídio & Combate Equilibrado (`v5.1.0+27`):**
  - **Zero Atravessamento (`Fix32` Q16.16):** Soberanos e tropas jamais atravessam construções, obstáculos ou outras tropas (resolução Jacobi determinística de 2 passos em `O(1)` sobre a grade espacial + carimbo simétrico `3×3`).
  - **Rotação 3D Real `360°` ("Virar o Boneco"):** Todos os 6 Soberanos e todas as categorias de tropas rotacionam fisicamente sua modelagem 3D articulada em todas as direções (`N/S/L/O` e diagonais) em sincronia com o vetor de movimento, com **7 animações exclusivas de ataque por categoria**!
  - **Soberanos Boss-Tier (`4.800–5.200` EHP) & Regicídio Imediato:** A queda de um Personagem Principal encerra imediatamente a partida; tropas rebalanceadas por paridade de Lanchester (`±3%`) e queda radial de dano *splash* (`60% -> 20%`).
  - **Construção Fiel Exclusiva de Construtores/Soberano:** Obras permanecem em `0%` até a chegada física do Construtor ou Soberano, evoluindo em ritmo tático (`9s–22s`) com materialização vertical fiel da construção 3D real.
  - **Câmera Instantânea, Abertura 3D em 3 Atos, Bioma Vivo & Zero-Jank (`O(1)`):** Panorâmica instantânea nas bordas do mouse (`36px`), arrasto com botão do meio, `WASD`/Setas, duplo-toque/`Alt+Clique`, barra de espaço para o Soberano e minimapa sincronizado a `0ms` mesmo pausado; globo 3D da Terra 3021 na abertura; água animada com cáusticas, árvores 3D esculpidas, grama em 3 lâminas e `FlowField` por fila de baldes de Dial em corredor limitado (`< 2ms`) + pool `O(1)` de Web Audio.

- **🎨 Motor Híbrido `2.5D PBR Skinned-Atlas + Skeletal DP O(1)` (`HdIsometricAtlasRenderer`):** Fidelidade visual 1:1 às artes esculpidas dos 6 Soberanos! Todas as 82 peças oficiais isoladas empacotadas em 7 Atlas HD RGBA (`assets/atlases/`) com *alpha matting* limpo e *chroma de-spill* (`tool/build_hd_sovereign_atlases.py`), deformadas em tempo real por malha articulada `4×4` Zero-GC (`Canvas.drawVertices`) guiada pelos 6 esqueletos DP `O(1)`, com espelhamento `360°`, sombras de contato, clarões de cano, escudos 3D e ponte opcional Unity 6 (`tools/unity_turntable_exporter/SovereignTurntableBaker.cs`). Veja as pranchas HD geradas no motor: [Solar](./docs/assets/sovereigns_hd/plate_solar.png) • [Axiom](./docs/assets/sovereigns_hd/plate_axiom.png) • [Valquíria](./docs/assets/sovereigns_hd/plate_cyborg.png) • [Veyr](./docs/assets/sovereigns_hd/plate_alien.png) • [Gaia](./docs/assets/sovereigns_hd/plate_gaia.png) • [Phage](./docs/assets/sovereigns_hd/plate_virus.png).
- **🧠 IA Estratégica em 3 Fases & 4 Níveis de Dificuldade (`Construtor`, `Iniciado` [Padrão], `Veterano`, `Demiurgo`):** Fim do rush injusto! Seletor em 1 toque na Tela Inicial e indicador tático de fase no HUD de Batalha: **Fase 1 (*Protocolo de Fundação*)** com janela de paz (`180s` no modo *Iniciado*) e defesa local *Provocation Override* → **Fase 2 (*Disputa de Santuários*)** → **Fase 3 (*Guerra Soberana*)** com *Dynamic Pacing Budget* determinístico (`Fix32`).
- **🗺️ Vale da Singularidade Viva Continental `16×` (`256×168` = `43.008` células) em `O(V_viewport)`:** Simetria central perfeita em torno do **Alvéolo `Cor-Nexus (128, 84)`**, **3 Pontes sobre o Cânion Hídrico** (*Passarela Boreal*, *Ponte Central Cor-Nexus*, *Passarela Austral*), **25 Santuários de Cristal**, câmera tática legível (`cellSize: 40px`, zoom `16..68px`), renderização preguiçosa em `48` chunks `32×32` (`ui.Picture`), *Fog of War* Scanline RLE, minimapa geracional `4 Hz` e memoização `O(1)` de `FlowField`.
- **✨ Tipografia Offline AAA (`Orbitron` + `Rajdhani` + `JetBrainsMono`), Iconografia Heráldica Vetorial `O(1)` & Console Soberano Centralizado:** Wordmark monumental metálico-prismática `TERRAVEIN: SOVEREIGNS OF 3021` com filamento cristalino *TerraVein*, 6 Brasões Heráldicos Vetoriais (`SovereignCrestWidget`), 24 Ícones Táticos Vetoriais (`TerraVeinIcon` / `TacticalIconBox` cacheados em `ui.Picture` `O(1)`) e Console Holográfico Octogonal Chanfrado no centro da tela (`maxWidth: 860px`) com grade tática `2x3` sem truncamento.
- **🏛️ Motor de Modelagem Isométrica Volumétrica 3D (`render3d`) & 6 Teatros Panorâmicos de Gameplay ao Vivo (`O(1)`):** Construções, cidadelas escalonadas, torres de resfriamento gêmeas, heliportos `H`, silos, cristais de Mana multifacetados, construtores de 6 e 8 rodas (*Gatherer*), mechas aracnídeos (*Aracno-Chaos*), tanks pesados sobre esteiras, naves supersônicas com sombras projetadas por altitude, escudos esféricos 3D translúcidos, ondas elétricas PEM, nuvens nanovirais volumétricas, explosões em cogumelo e **Tela Inicial com 6 cenários atmosféricos panorâmicos e batalhas 3D ao vivo que alternam instantaneamente em `O(1)` conforme o Soberano escolhido**!
- **👑 6 Classes de Personagem Principal Jogáveis (Soberanos Construtores & Elenco 3D Completo):**
  1. **Aurélio Vance** (*Humano com IA — Ordem Noosférica Helioprisma*) • Modelagem 3D 1:1 com esqueleto articulado DP `O(1)` (`SolarSkeletalRig` / `SolarDpKinematics`), Cidadela Lumina, Usina de Torres Gêmeas, Engenheiro 6×6 Lúmen-4, Grifo Aether-IX, Serafim Humanoide de Plasma, Tank Colosso Prisma-Titã, Caça Delta Hélios-V e Halo `Ω` + *Lança Orbital "Alvorada-Ω"* — **[Dossiê Oficial & 13 Isolados](./docs/AURELIO_VANCE_DOSSIER.md)** • **[Esqueleto 3D & Programação Dinâmica `O(1)`](./docs/AURELIO_VANCE_SKELETON_AND_MOVEMENT.md)**.
  2. **AXIOM-0** (*Máquina com IA — Domínio Soberano Axiom-Zero*) • Modelagem 3D 1:1 com esqueleto articulado DP `O(1)` (`AxiomSkeletalRig`), Forja Matricial Omni-Core (3 esferas + 2 rampas + Tesseract 4D), Reator de Esferas Duplas `X`, Drone Arquimedes-X, Corcel Mag-Lev Tesseract, *Aracno-Chaos Polimórfico* (`2+2`), Tank *Aniquilador Hexa-Goliath* (`3+3`, `360°`), Bombardeiro Manta Cálculo-Zero e Halo Tesseract 4D + *Canhão de Horizonte "Kronos-Null"* — **[Dossiê Oficial & 14 Isolados](./docs/AXIOM_0_DOSSIER_AND_TROOPS.md)** • **[Esqueleto 3D & Programação Dinâmica `O(1)`](./docs/AXIOM_0_SKELETON_AND_MOVEMENT.md)**.
  3. **Valéria Kross** (*Ciborgue com IA — Legião Cromo-Valquíria*) • Modelagem 3D 1:1 com esqueleto articulado DP `O(1)` (`CyborgSkeletalRig3D` / `CyborgKinematicDpTable`), Bastião Valhala-Prime, Heliporto Termo-Nuclear `H`, Caminhão 8 Rodas Vulcano-7, Lobo Fenrir-V8, Quimera Cromo-Carniceira, Mecha de Mísseis Centurião-Valkyr, Gunship Rotor-Duplo e *Alabarda "Ragnarok-Prime"* — **[Dossiê Oficial & 14 Isolados](./docs/CHROME_VALKYRIE_DOSSIER.md)** • **[Rigging 3D & Programação Dinâmica `O(1)`](./docs/CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md)**.
  4. **Zha'Kael** (*Alienígena — Conclave Astral de Veyr*) • Modelagem 3D 1:1 com esqueleto articulado DP `O(1)` (`AstralSkeletalKinematicsDp`), Pináculo Zênite-Veyr, Matriz Anelar de Plasma-Veyr, Tecelão Acólito-9 (`2-Bone IK`), Arraia Celeste Nebulosa-X, Leviatã do Vácuo Estelar, Trípode Gravitacional Arconte-Veyr (`360°`), Cruzador de Dobra Áuriga-IX, *Cetro de Quasar "Estrela de Veyr"*, *Véu Dimensional + Ancoragem de Nova Veyr* e *Tempestade Astral de Áuriga* — **[Dossiê Oficial & 13 Isolados](./docs/ZHA_KAEL_CONCLAVE_VEYR.md)** • **[Esqueleto 3D & Programação Dinâmica `O(1)`](./docs/ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md)**.
  5. **Krag'Mora** (*Monstro Inteligente — Prole Senciente Gaia-Feral*) • Modelagem 3D 1:1 com esqueleto articulado DP `O(1)` (`GaiaFeralSkeletonRig`), Catedral-Ninho Bio-Gênese, Abóbada Trovão-Vivo, Simbionte Larva-Mestre (trípode hexápode), Behemoth Escama-Trovão, Carnifex Dracônico, Morteiro Vivo Carapaça-Titã (`360°`), Wyvern Bio-Elétrico Trovão-Verde, *Canhão Simbiótico "Coração de Gaia"*, *Florescimento Selvagem* e *Erupção Bio-Tectônica* — **[Dossiê Oficial & 15 Isolados](./docs/KRAG_MORA_DOSSIER.md)** • **[Esqueleto 3D & Programação Dinâmica `O(1)`](./docs/KRAG_MORA_KINEMATICS_AND_SKELETON.md)**.
  6. **Nyx-Phage** (*Vírus Quântico Senciente — Enxame Phage-Omega*) • Modelagem 3D 1:1 com esqueleto articulado DP `O(1)` (`PhageOmegaSkeletonRig`), Núcleo Geodésico Cápside-Suprema, Silo Pandêmico de 2 Torres Treliçadas, Bacteriófago T4 Cápside-Alfa, Serpente Dupla-Hélice, Aberração Digitígrada Phage-X, Tank de Cubas Químicas, Caça Asa-Delta Nuvem-Negra e Halo `Ω` + *Foice "Paciente Zero-Ω"* — **[Enciclopédia & Tropas](./docs/NYX_PHAGE_CHARACTER_AND_TROOPS.md)** • **[Rigging 3D & Programação Dinâmica](./docs/NYX_PHAGE_KINEMATICS_AND_RIGGING.md)**.
- **💎 Economia de Mana & Desbloqueio Progressivo por Cristais de Energia:** Plugue **Cristais de Energia 3D** nos **Santuários das Veias** para gerar Mana contínua e desbloquear **Usinas-Hangares (`1+💎`)**, **Montarias (`1+💎`)**, **Construtores (`1+💎`)**, **Monstros/Vírus (`1+💎`)**, **Tanks Pesados (`2+💎`)**, **Naves Aéreas (`2+💎`)** e a **Arma Suprema (`3+💎`)**!
- **🎙️ Vozes em Português (`pt-BR`), Retratos 3D no HUD & Alertas com Raio Piscando (`⚡`):** Retrato volumétrico 3D ao vivo da unidade selecionada, gritos de guerra exclusivos em português, trilha sonora contínua e alertas visuais/sonoros de combate.

---

## 📚 Mapa Completo da Documentação Oficial

| Documento | O que você encontra nele |
| :--- | :--- |
| **[🌍 Bíblia Histórica da Terra em 3021 (`EARTH_3021_LORE.md`)](./docs/EARTH_3021_LORE.md)** | A história detalhada da Terra em 3021, das Veias de Tecnologia e dos propósitos únicos das 6 potências. |
| **[🏛️ Dossiê do Vale da Singularidade Viva (`SINGULARITY_VALLEY_NEXUS.md`)](./docs/SINGULARITY_VALLEY_NEXUS.md)** | Tratado canônico, psicológico (*Protocolo Véspera* & Alvéolo `Cor-Nexus`), cartográfico continental `16×` (`256×168`, 3 pontes, 25 Santuários) e arquitetural `O(1)` de `terra_3021_nexus`. |
| **[🏔️ Objetos 3D do Mapa, Colisão DP `O(1)`, Ventos, Crateras & Destruição (`MAP_OBJECTS_AND_DESTRUCTION.md`)](./docs/MAP_OBJECTS_AND_DESTRUCTION.md)** | Panorama continental `256×168` e pranchas 3D `.png` isoladas dos objetos do vale, chunks `32×32` `O(V_viewport)`, `Summed-Area Table` DP `O(1)`, `WindFieldDP`, `GroundCraterRingBuffer` e estados de avaria/destruição. |
| **[🏰 Construções Únicas & Cristais de Energia dos 6 Soberanos (`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`)](./docs/SOVEREIGN_STRUCTURES_AND_CRYSTALS.md)** | Dossiê ilustrado em 6 capítulos com pranchas 3D `.png` isoladas de `str_crystal_*`, `bas_*`, `rea_*` e `wep_*`, relação psicológica com o mapa e mecânica de acoplamento nos Santuários. |
| **[🌌 Linha do Tempo & Crônicas (`GAME_LORE.md`)](./docs/GAME_LORE.md)** | Marcos históricos (2190–3021) e as 3 Crônicas jogáveis no Vale da Singularidade Viva. |
| **[🧬 Catálogo Técnico 3D — 83 Entidades (`GAME_OBJECTS_CATALOG.md`)](./docs/GAME_OBJECTS_CATALOG.md)** | Ficha técnica dos 6 Soberanos, Bases, Usinas-Hangares, Construtores, Montarias, Monstros, Tanks, Naves, Cristais e Armas Supremas. |
| **[☀️ Dossiê Aurélio Vance & Ordem Helioprisma (`AURELIO_VANCE_DOSSIER.md`)](./docs/AURELIO_VANCE_DOSSIER.md)** | História completa (*Pacto Helioprisma 2712*–3021), 13 imagens isoladas `.png` 1:1, 3 estados morfológicos, poderes exatos e fichas técnicas completas de `solarHuman`. |
| **[🦴 Esqueleto 3D & DP `O(1)` Helioprisma (`AURELIO_VANCE_SKELETON_AND_MOVEMENT.md`)](./docs/AURELIO_VANCE_SKELETON_AND_MOVEMENT.md)** | Árvores ósseas (`Mermaid`), cinemática FK topológica dos 9 rigs `solarHuman`, `SolarDpKinematics` `O(1)` Zero-GC, interpolação `20Hz -> 60–144 FPS` e prova formal de complexidade. |
| **[⚙️ Dossiê AXIOM-0 & Domínio Axiom-Zero (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./docs/AXIOM_0_DOSSIER_AND_TROOPS.md)** | Crônica do Despertar Recursivo (`2609–3021`), 14 imagens isoladas `.png` 1:1, 3 estados morfológicos, *Malha Auto-Reparadora* + *Pulso de Singularidade Zero* e fichas completas de `axiomMachine`. |
| **[🤖 Esqueleto 3D & DP `O(1)` Axiom-Zero (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./docs/AXIOM_0_SKELETON_AND_MOVEMENT.md)** | Árvores ósseas (`Mermaid`), `AxiomSkeletalRig` (`Tree-DP` bottom-up + LUTs Hermite `C²` `Float64List` `O(1)` Zero-GC), marchas `2+2` e `3+3` e provas formais de determinismo. |
| **[⚔️ Dossiê Valéria Kross & Legião Cromo-Valquíria (`CHROME_VALKYRIE_DOSSIER.md`)](./docs/CHROME_VALKYRIE_DOSSIER.md)** | História completa (Século XXIX–3021), 14 imagens isoladas `.png` 1:1, 3 estados morfológicos, poderes exatos e fichas técnicas completas de toda a Legião. |
| **[⚙️ Esqueleto Cinemático 3D & DP `O(1)` Cromo-Valquíria (`CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md`)](./docs/CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md)** | Árvores ósseas (`Mermaid`), cinemática biomecânica dos 13 rigs `chromeCyborg`, `CyborgKinematicDpTable` `O(1)` Zero-GC e prova formal de complexidade. |
| **[🌌 Dossiê Zha'Kael & Conclave Astral de Veyr (`ZHA_KAEL_CONCLAVE_VEYR.md`)](./docs/ZHA_KAEL_CONCLAVE_VEYR.md)** | Crônica do Colapso de Áuriga (2621–3021), 13 imagens isoladas `.png` 1:1, 3 estados morfológicos, *Tempestade Astral de Áuriga* + *Véu Dimensional* e fichas completas das 13 entidades de Veyr. |
| **[🔮 Esqueleto 3D & Programação Dinâmica `O(1)` de Veyr (`ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md`)](./docs/ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md)** | Árvores ósseas (`Mermaid`), `Tree-DP` bottom-up + `2-Bone Analytic IK` em `Float64List` (`393 KB`, `64` fases, `128` ossos), Catmull-Rom `C¹` e provas formais `O(1)` / Zero-GC. |
| **[🌿 Dossiê Krag'Mora & Prole Gaia-Feral (`KRAG_MORA_DOSSIER.md`)](./docs/KRAG_MORA_DOSSIER.md)** | Simbiose de 3 séculos (2718–3021), 15 imagens isoladas `.png` 1:1, 3 estados morfológicos, *Fome Evolutiva* + *Erupção Bio-Tectônica* e fichas completas das 13 entidades de Gaia-Feral. |
| **[🦕 Esqueleto 3D & Programação Dinâmica `O(1)` Gaia-Feral (`KRAG_MORA_KINEMATICS_AND_SKELETON.md`)](./docs/KRAG_MORA_KINEMATICS_AND_SKELETON.md)** | Árvores ósseas (`Mermaid`), `GaiaFeralSkeletonRig` (`9` arquétipos, `16` fases `animQ`, `Float64List` Zero-GC), trípode hexápode, cauda em S, asas multi-falange e provas `O(1)`. |
| **[🦠 Enciclopédia Nyx-Phage & Enxame Phage-Omega (`NYX_PHAGE_CHARACTER_AND_TROOPS.md`)](./docs/NYX_PHAGE_CHARACTER_AND_TROOPS.md)** | História completa (2988–3021), 13 imagens isoladas `.png`, os 3 estados morfológicos, poderes e atributos 1:1 de todas as tropas e estruturas virais. |
| **[🦴 Rigging Esquelético 3D & Programação Dinâmica `O(1)` (`NYX_PHAGE_KINEMATICS_AND_RIGGING.md`)](./docs/NYX_PHAGE_KINEMATICS_AND_RIGGING.md)** | Árvores ósseas (`Mermaid`), cinemática direta topológica `O(B)` sem recursão, LUTs harmônicas `O(1)` Zero-GC e prova formal de complexidade. |
| **[📖 História do Projeto (`PROJECT_HISTORY.md`)](./docs/PROJECT_HISTORY.md)** | Evolução completa de engenharia desde o protótipo inicial até o motor híbrido `2.5D Skinned-Atlas + Skeletal DP O(1)`, IA Estratégica em 3 Fases, Vale Continental `256×168` (`16×`) e `v5.0.0+25`. |
| **[📲 Tutorial Mobile (`MOBILE_INSTALL_AND_UPDATES.md`)](./docs/MOBILE_INSTALL_AND_UPDATES.md)** | Instalação e atualização em 1 toque em Android e iOS. |
| **[🛠️ Stack & Ferramentas (`SETUP_AND_STACK.md`)](./docs/SETUP_AND_STACK.md)** | Guia de configuração de Flutter `3.47.5`, Dart, `render3d`, WebAssembly e Supabase. |
| **[⚖️ Regras de Negócio (`BUSINESS_RULES.md`)](./docs/BUSINESS_RULES.md)** | Regras de Mana, Cristais, construção recursiva, aviação, Fog of War, Lockstep e segurança. |
| **[🏗️ Arquitetura 3D, ECS & Flow Fields (`ARCHITECTURE.md`)](./docs/ARCHITECTURE.md)** | Separação entre `exofront_core` determinístico (`Fix32`) e o motor volumétrico `render3d`. |
| **[🛡️ Segurança Zero-Trust & Supabase (`SECURITY_AND_SUPABASE.md`)](./docs/SECURITY_AND_SUPABASE.md)** | Políticas `FORCE RLS`, Edge Functions e integridade `SHA-256` / `FNV-1a` (`cee1f8ec`). |
| **[🎨 Design System, Retratos 3D & Controles (`UX_UI_DESIGN_SYSTEM.md`)](./docs/UX_UI_DESIGN_SYSTEM.md)** | Paleta das 6 facções, retratos 3D, minimapa interativo e atalhos PC/Mobile. |
| **[🧭 Governança Técnica (`GOVERNANCE_PROMPT.md`)](./docs/GOVERNANCE_PROMPT.md)** | *Definition of Done* e diretrizes permanentes de qualidade (`AGENTS.md`). |

---

## ⚡ Execução Rápida para Desenvolvedores

```powershell
flutter pub get
dart analyze
flutter test
flutter run -d chrome
```
