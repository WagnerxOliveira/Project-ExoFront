# Regras de Negócio e Regras Operacionais — TERRAVEIN: SOVEREIGNS OF 3021 (`v7.0.0+48`)

> Este documento define de forma clara, objetiva e numerada **todas as regras de negócio, mecânicas táticas 3D (`360°`), poderes táticos de teclado (`[Q]` + `[W]`, `[E]`, `[R]`) em `Fix32` determinístico, sistema multi-áudio Round-Robin `O(1)` (`12` clipes de estúdio + `24` falas em `pt-BR`), colisão física sólida `Fix32`, regra de Regicídio, construção fiel exclusiva por Construtores/Soberano, curva de dificuldade e IA estratégica em 3 Fases, mega-mapa `512×336`, regras de segurança, distribuição Web/Mobile e governança** de **TERRAVEIN: SOVEREIGNS OF 3021**.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Objetos 3D & Destruição (`MAP_OBJECTS_AND_DESTRUCTION.md`)](./MAP_OBJECTS_AND_DESTRUCTION.md) • [Construções & Cristais (`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`)](./SOVEREIGN_STRUCTURES_AND_CRYSTALS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Catálogo 3D (83 Entidades)](./GAME_OBJECTS_CATALOG.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Bíblia da Terra 3021](./EARTH_3021_LORE.md)

---

## 1. Simulação Determinística, Economia de Mana e Tropas 3D

### `RN-001` — Simulação Determinística em Ponto Fixo (20 Ticks/Segundo)
- Toda a simulação roda em ticks fixos de **20 ciclos por segundo** (`50ms` por tick), 100% isolada da renderização isométrica 3D (`60–144 FPS`).
- Posições, alcances e velocidades usam exclusivamente **`Fix32` (`Q16.16`)** e `DeterministicRng`.

### `RN-002` — Economia de Mana Primordial, Abertura Expedicionária & Desbloqueio do Templo (`0`, `1+`, `2+`, `3+`)
- Cada facção inicia no *Vale da Singularidade Viva* (`512×336` = `172.032` células) em **Abertura Expedicionária** (`520` Mana, seu **Soberano Construtor (`+4 Mana/s` e `+8` Suprimento basais)**, um **Construtor Especializado** e uma tropa inicial — sem Cidadela pré-erguida no Tick `0`, exceto nos dioramas ao vivo `forSovereignShowcase` do Menu Inicial).
- **Cristais de Energia (`str_crystal_*`)** só podem ser plugados em **Santuários das Veias (`res_terravein_node` — 37 alvéolos simétricos no Mega-Continente, coroados pelo `Cor-Nexus` central em `(256, 168)`)**, gerando **`+14 Mana/s`**, **`+5 Suprimento`** e elevando o Tier da facção:
  - **`0💎`:** Cristais de Energia (`str_crystal_*`) e Muralhas Contíguas Únicas (`wal_*`).
  - **`1+💎` (Consagração do Templo `1/1 MAX`):** Desbloqueia a **Cidadela / Templo Soberano Único (`bas_*` — `1/1` máximo por partida, independente do reator `ULTIMATE-Ω`)**. Assim que o Templo é concluído, libera Usina-Hangar 3D (`rea_*`), Quartel (`bar_*`), Torre/Artilharia Tática (`wep_*`), Construtor Secundário, Montaria Única (`mnt_*`) e Tropas Tier I.
  - **`2+💎` (+ Templo Consagrado):** Fábrica Pesada (`fac_*`), Tank/Mecha de Cerco (`mac_*`) e Veículo Blindado (`veh_*`).
  - **`3+💎` (+ Templo Consagrado):** Hangar Aéreo (`hng_*`), Nave/Colosso Apex (`air_*` / `spc_*`) e **Arma Suprema Lendária (`ult_*`)**.

### `RN-003` — Limite Logístico de Suprimento (*Supply*) até `99` Tropas
- Contingente máximo determinístico de **`99` tropas por equipe** (`maxProdQueue = 98` FIFO): inicia com **`+8`** da expedição soberana e expande por Cidadela-Templo (`+20` / `supplyProvided`), Usina (`+15`), Quartel/Fábrica/Hangar (`+6`) e Cristal (`+5`), com eficiência escalonada de Mana em 3 faixas (`01–35`: `100%`, `36–68`: `85%`, `69–99`: `70%`).

### `RN-004` — Construção Fiel Exclusiva por Construtores/Soberano, Filas Multi-Slot e Flow Fields (`v5.1.0+27`)
- Apenas o **Soberano (`hero_*`)** e os **Construtores (`bld_*`)** constroem estruturas (`str_crystal_*`, `bas_*`, `rea_*`, `wep_*`): toda fundação permanece estritamente em **`0%`** até a chegada física de um construtor aliado com feixe de solda 3D (com limite de até `2` construtores cooperando e ritmo tático de `9s` para Cristais, `12s` para Torres, `16s` para Usinas e `22s` para Bases).
- Estruturas produtoras comportam **1 item ativo + fila de até 5 itens** com reembolso de 100% ao cancelar e **Ponto de Encontro (*Rally Point*)**.
- A física de deslocamento aplica **colisão sólida estrita em `Fix32` (`O(1)`)**: nenhum Soberano ou tropa atravessa construções, obstáculos ou outras unidades terrestres.

### `RN-005` — Combate 3D Equilibrado (Lanchester `±3%`), Escudos Esféricos, Blindagem e Dano *Splash*
- Dano atinge primeiro o **Escudo (`shield`)** — visualizado por domos esféricos 3D translúcidos — e depois os **Pontos de Vida (`hp`)** mitigados por `armor` (mínimo `1` de dano).
- Todos os 6 Soberanos possuem **EHP de Chefe (`4.800–5.200`)** e todas as categorias de tropas são equilibradas sob paridade competitiva de Lanchester (`±3%`), com **7 animações únicas de ataque por categoria**.
- Tanks pesados, Naves especializadas e Armas Supremas aplicam dano em área (*Splash* com queda radial linear `60% -> 20%` no raio `splashRadiusMilliCells`) e disparam feixes duplos contínuos ou mísseis com rastro de fumaça.
- Estruturas e unidades avariadas exibem fumaça (`HP < 65%`) e labaredas 3D (`HP < 45%`).

### `RN-006` — Montarias Únicas e Travessia Aérea
- Ao invocar sua Montaria (`1+💎`), o Soberano recebe acoplamento imediato (`+45%` de velocidade, `+220` de escudo máximo e voo livre caso a montaria seja alada/flutuante) além de materializar a criatura/veículo em campo.
- Naves (`aircraft`) e montarias aladas sobrevoam livremente os Espelhos d'Água Hiper-Cristalinos projetando sombras deslocadas no solo.

### `RN-007` — Regicídio Imediato, Paridade PC/Mobile, Câmera Instantânea e Alertas com Raio (`⚡`)
- **Regra Primária de Regicídio (`v5.1.0+27`):** Quando o Personagem Principal (Soberano) de uma equipe morre em combate, **a partida encerra imediatamente** com vitória da equipe adversária (`winningCauseCode = 1`). Bases não recriam Soberanos eliminados.
- **Regra Secundária:** Destruição total das estruturas (`structure`) inimigas (`winningCauseCode = 2`).
- **Câmera Tática Instantânea:** Borda de tela com mouse (`36px`), arrasto com botão do meio, `WASD`/Setas, duplo-toque/`Alt+Clique`, Barra de Espaço/`H` para o Soberano e Minimapa Tático sincronizado a `0ms` (inclusive pausado).
- Combates ativos disparam alertas sonoros distintos para tropas vs. bases e exibem um **raio elétrico piscando (`⚡`)** tanto sobre o terreno 3D quanto no Minimapa Tático.

### `RN-007b` — Curva de Dificuldade da IA em 4 Níveis & Máquina de Estados Estratégica em 3 Fases (`v5.0.0+25`)
- **`AiDifficulty` (retrocompatível via `fromId`):**
  1. **`pacifist_sandbox` (*Construtor*):** `0` bônus de Mana, janela de paz de **`900s` (`18.000` ticks)**, foco em construção defensiva e exploração livre.
  2. **`recruit` (*Iniciado* — Novo Padrão Global):** `0` bônus de Mana, janela de paz de **`180s` (`3.600` ticks)** sem ataques além da linha central, cadência humana (`90` ticks = `4.5s`), intervalo de onda de `1.500` ticks (`75s`), ondas iniciais leves (`minWaveSize = 3`, sem enviar o Soberano inimigo nas primeiras ondas) e teto adaptativo de suprimento (*Dynamic Pacing Budget*).
  3. **`veteran` (*Soberano Veterano*):** `0` bônus inicial injusto, janela tática de **`105s` (`2.100` ticks)**, cadência de `50` ticks (`2.5s`), intervalo de onda de `1.000` ticks (`50s`), disputando Santuários centrais antes de atacar a base.
  4. **`archon` (*Demiurgo 3021*):** Desafio avançado com abertura justa mínima de **`55s` (`1.100` ticks)**, bônus moderado (`+120` Mana), intervalo de onda de `680` ticks (`34s`) e uso pleno da Arma Suprema.
- **Máquina de Estados em 3 Fases (`AiStrategicPhase`):**
  - **Fase 1 — *Protocolo de Fundação* (`currentTick < peaceGraceTicks`):** A IA jamais cruza a linha central do vale para atacar a base do jogador; expande Cristais com cadência limitada (`aiCrystalCooldownTicks`) e responde a invasões em seu próprio território apenas com **defesa local (*Provocation Override*)**.
  - **Fase 2 — *Disputa de Santuários*:** Patrulhas moderadas disputam os 25 Santuários centrais sem empenhar o Soberano inimigo prematuramente.
  - **Fase 3 — *Guerra Soberana*:** Ataques coordenados sob **Dynamic Pacing Budget** determinístico (`Fix32`) nos níveis `pacifist_sandbox` e `recruit`.

---

## 2. Soberanos, Contas, Multiplayer Lockstep e Anti-Cheat

### `RN-008` — 6 Classes Jogáveis, Poderes Volumétricos `[Q]`, Habilidades Táticas de Tropas `[W][E][R]` e Vozes Multi-Clipe Round-Robin em `pt-BR`
- Cada Soberano é único (máximo 1 ativo/em fila por equipe), possui poder ativo volumétrico **`[Q]`** acionável pelo teclado sempre que o Soberano estiver selecionado (solo ou em grupo via retângulo azul claro `RMB`, ou diretamente via clique no botão `[Q]` do HUD), passiva de facção e deck multi-clipe de 4 falas em português (`pt-BR`) com alternância Round-Robin `O(1)` anti-repetição (incluindo 12 gravações de estúdio masterizadas de `audios/personagens/` para Aurélio Vance, AXIOM-0 e Valéria Kross), alternando automaticamente a cada troca de personagem no Menu Inicial e a cada alternância **Soberano ↔ Tropa** em partida. Para **Aurélio Vance (`hero_solar`)**, cada disparo `[Q]` seleciona de modo determinístico sem repetição imediata (`abilityCraterVariant` em `computeStateHash()`) uma entre **4 variantes reais de áudio e geometria 3D Blender `3.6.23`**, abrindo lentamente uma cratera em 8 estágios e gravando riscos permanentes com descargas elétricas no solo por toda a partida.
- Todas as 6 categorias táticas de tropas e estruturas concluídas de todas as 6 facções possuem **habilidades determinísticas em `Fix32` (`CastTroopAbilityCommand` `'cast_troop_ability'`, arrays SoA `troopAbilityCd0..2`, `troopFireBuffTicks`, `troopSpeedBuffTicks` incluídos em `computeStateHash()` e `MatchReplay`)** acionadas pelas teclas **`[W]`**, **`[E]`** e **`[R]`** (com `T` mantido como alias opcional para o slot `2`):
  - **`machine` (Tanks/Mechas):** `[W]` *Rajada Concentrada* (tiro imediato + `-35%` intervalo por `5.0s`, CD `16s`) • `[E]` *Sobrecarga Motora* (`+35%` velocidade por `5.0s` + `+140` Escudo, CD `18s`) • `[R]` *Nano-Reparo* (`+240` Vida + `+120` Escudo, CD `21s`).
  - **`monster` (Tropas de Choque):** `[W]` *Surto de Assalto* (`-35%` recarga + `+30%` velocidade por `4.5s`, CD `14s`) • `[E]` *Égide Reativa* (`+180` Escudo, CD `16s`) • `[R]` *Regeneração Vital* (`+200` Vida, CD `19s`).
  - **`aircraft` (Naves Aéreas):** `[W]` *Salva de Precisão* (tiro imediato + `-35%` recarga por `4.0s`, CD `15s`) • `[E]` *Pós-Combustor* (`+45%` velocidade + `+130` Escudo, CD `17s`) • `[R]` *Contramedidas* (`+180` Escudo + `+120` Vida, CD `19s`).
  - **`mount` (Montarias em Campo):** `[W]` *Arrancada de Vanguarda* (`+45%` velocidade + `-25%` recarga por `4.5s`, CD `15s`) • `[E]` *Pulso Defletor* (`+200` Escudo, CD `16s`) • `[R]` *Revitalizar* (`+180` Vida, CD `18s`).
  - **`harvester` (Construtores):** `[W]` *Solda Turbo* (`+45%` velocidade por `5.0s` + `+12` ticks imediatos de obra adjacente, CD `16s`) • `[E]` *Campo Protetor* (`+160` Escudo, CD `16s`) • `[R]` *Auto-Manutenção* (`+160` Vida, CD `18s`).
  - **`structure` (Estruturas Concluídas):** `[W]` *Sobrecarga Defensiva* (`wep_*`: tiro imediato + `-35%` recarga por `6.0s`; demais: `+260` Escudo, CD `18s`) • `[E]` *Barreira Harmônica* (`+220` Escudo, CD `17s`) • `[R]` *Protocolo de Fortificação* (`+280` Vida + `+140` Escudo, CD `22s`).

### `RN-009` — Ranking ELO Autoritativo e Catálogo Verificado (`adc7834c`)
- Clientes jamais editam `elo_rating`, `matches_played` ou `matches_won` diretamente.
- [`assets/data/game_objects.json`](../assets/data/game_objects.json) (`v6.8.0`, **149 entidades**) possui checksum FNV-1a **`adc7834c`**, validado em `public.game_catalog_versions` pelas Edge Functions `submit-match-result` e `matchmaking-lobby`.
- O áudio de combate opera em **Motor Espacial 2.5D Psicoacústico (`v6.8.0+46` / `v7.0.0+48`)** acoplado à câmera, ao zoom e ao clique tático no mapa (`88c` / `145c` / piso `>= 0.26`), *panning* estéreo, LPF atmosférico (`950..20.000 Hz` geral e Biquad Low-Pass `18.000 Hz → 235 Hz` + `-18.5 dB` + Low-Shelf `85 Hz +3.5 dB` na detonação nuclear `ult_solar_vance_helionova`, cuja cratera profunda `-3.2 m` aplica `16` de dano térmico `1 Hz` determinístico em `Fix32` após `+36` ticks mantendo `terrainBlocked = 0`) sem alterar o catálogo `6.8.0|adc7834c|149`.

### `RN-010` — Arma Suprema Única (`3+💎`)
- Cada equipe pode forjar no máximo **1 Arma Suprema** por partida, equipada diretamente nas mãos/chassi 3D do Soberano com bônus vitalício de HP, Escudo, alcance e devastação em área.

### `RN-011` & `RN-012` — Isolamento Zero-Trust, Limites Anti-Cheat e Replays
- 100% das tabelas do Supabase operam com `ENABLE` + `FORCE ROW LEVEL SECURITY`.
- Partidas online 1v1 usam canais privados `match:<uuid>`, `idempotency_key` anti-replay e verificação de `stateHashHex` a cada 20 ticks.

---

## 3. Distribuição Web (Vercel), Mobile OTA em 1 Toque e Ergonomia

### `RN-013` a `RN-015` — Link Web na Vercel & Atualização Mobile `SHA-256` (`v5.5.0+32`)
- O jogo está disponível instantaneamente na Web em **[https://project-exofront.vercel.app](https://project-exofront.vercel.app)** (em destaque no `README.md`).
- No celular, o botão discreto no canto superior direito do Menu Principal consulta `public.app_releases` e GitHub Releases, baixa o APK assinado e aplica validação criptográfica *fail-closed* **`SHA-256`** de 64 caracteres antes de abrir o instalador nativo do Android.

### `RN-016` a `RN-018` — Zero Pay-to-Win, Modo Paisagem Automático e Documentação Viva
- Competição 100% justa (Zero Pay-to-Win), orientação horizontal automática (`sensorLandscape` + `immersiveSticky` + Guarda Tática iOS) e documentação 100% auditada por `dart run tool/verify_markdown_links.dart`.
