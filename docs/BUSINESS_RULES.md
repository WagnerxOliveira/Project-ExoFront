# Regras de Negócio e Regras Operacionais do Jogo — Project ExoFront

> Este documento define de forma clara, objetiva e numerada (`RN-001` a `RN-026`) **todas as regras de negócio, mecânicas táticas, regras de segurança, atualização e governança** do **Project ExoFront**. Qualquer mudança no comportamento do sistema deve respeitar ou atualizar formalmente estas regras.

**Navegação rápida:** [Voltar ao README](../README.md) • [Catálogo de Objetos (30 Entidades)](./GAME_OBJECTS_CATALOG.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [História do Jogo (Lore)](./GAME_LORE.md)

---

## Índice Rápido de Regras

1. [Simulação e Gameplay RTS (`RN-001` a `RN-007` e `RN-019` a `RN-026`)](#1-simulacao-e-gameplay-rts)
2. [Contas, Ranking, Multiplayer e Integridade Competitiva (`RN-008` a `RN-012`)](#2-contas-ranking-e-integridade-competitiva)
3. [Distribuição Mobile, Releases e Auto-Atualização (`RN-013` a `RN-015`)](#3-distribuicao-mobile-releases-e-auto-atualizacao)
4. [Produto, Ética e Documentação Viva (`RN-016` a `RN-018`)](#4-produto-etica-e-documentacao-viva)

---

## 1. Simulação e Gameplay RTS

### `RN-001` — Simulação Determinística em Ponto Fixo (20 Ticks/Segundo)
- Toda a lógica do mundo de batalha roda em ticks fixos de **20 ciclos por segundo** (`50ms` por tick), totalmente separada da taxa de quadros da tela (60, 120 ou 144 FPS).
- Posições, velocidades, alcances e distâncias utilizam obrigatoriamente **aritmética inteira de ponto fixo `Fix32` (`Q16.16`)** e o gerador `DeterministicRng`. É proibido usar `double` ou `math.Random()` dentro da simulação para garantir que Android, iOS e Navegador produzam exatamente o mesmo resultado bit a bit.

### `RN-002` — Economia Dual: Exocristal e Íon-Plasma
- Existem dois recursos econômicos na partida:
  1. **Exocristal (Primário):** Coletado em *Veios de Exocristal Bruto* (`2600` por veio), usado em estruturas básicas, coletores e infantaria.
  2. **Íon-Plasma (Secundário/Avançado):** Coletado em *Fissuras de Gás Íon-Plasma* (`2000` por fissura), exigido para veículos blindados, aviação, artilharia de cerco, defesas e comandantes.
- Cada facção inicia uma operação padrão com **450 de Exocristal** e **150 de Íon-Plasma** (com bônus tático adicional no mapa de larga escala *Cratera Helion Prime*).
- Entregas de recursos ocorrem nas sedes centrais ou nos entrepostos avançados (`str_refinery_vanguard` e `str_conduit_synapse`). Quando um veio zera, o coletor migra automaticamente para o depósito mais próximo.

### `RN-003` — Limite Logístico de Suprimento (*Supply*)
- Nenhuma unidade móvel pode ser concluída se `suprimento_usado + custo_suprimento > suprimento_máximo` da facção.
- Estruturas fornecem suprimento apenas **após concluírem 100% da sua construção**. Caso uma estrutura concluída seja destruída, seu suprimento fornecido é subtraído imediatamente do teto da facção.

### `RN-004` — Fila de Produção Multi-Slot, Ponto de Encontro e Flow Fields
- Cada estrutura produtora comporta **1 unidade em treinamento ativo + fila de até 5 unidades adicionais** (`maxProdQueue = 5`), permitindo cancelamento com **reembolso integral (100%)** dos recursos.
- Toda estrutura produtora possui um **Ponto de Encontro (*Rally Point*)** configurável: tropas recém-formadas avançam automaticamente em *Attack-Move* até o ponto definido.
- Ordens terrestres em grupo compartilham um **Flow Field** determinístico de 8 direções sem corte de quinas e com separação física entre vizinhos.

### `RN-005` — Combate, Escudos Regenerativos, Blindagem e Dano em Área (*Splash*)
- Todo dano recebido atinge primeiro o **Escudo Energético (`shield`)** sem mitigação por blindagem.
- O dano excedente atinge os **Pontos de Vida (`hp`)** reduzido pela **Blindagem (`armor`)**, respeitando sempre o **dano mínimo garantido de `1` ponto**.
- Entidades concluídas com `maxShield > 0` regeneram **2 pontos de escudo por segundo (20 ticks)**.
- Artilharias de cerco (`unt_colossus_artillery` e `unt_abyssal_ravager`) aplicam **100% do dano** no alvo principal e **60% de dano em área (*Splash*)** em todos os inimigos dentro do raio `splashRadiusMilliCells`.

### `RN-006` — Condição de Vitória e Derrota da Operação
- Uma facção vence imediatamente quando **todas as estruturas (`category == structure`) da facção adversária forem destruídas**, mantendo ao menos uma estrutura própria no campo de batalha.

### `RN-007` — Paridade de Controles Multiplataforma e Grupos de Controle
- Todo comando disponível no navegador (caixa de seleção, clique direito contextual, construção `B`, habilidade `Q`, parada `S` e **Grupos de Controle `1–4`**) possui equivalente ergonômico por toque no celular (barra inferior, minimapa interativo e pílulas `G1..G4`), gerando os mesmos objetos `CommandIntent`.

### `RN-019` — Construção Livre de Estruturas no Mapa (*Base Building*)
- Coletores/engenheiros (`unt_harvester_mule` e `unt_drone_worker`) constroem novas estruturas diretamente em qualquer área `3x3` livre do terreno (`canPlaceStructure == true`).
- A estrutura inicia em estado `underConstruction` com `20%` da vida máxima e sem escudo; quando um operário aliado permanece próximo (`<= 2,8 células`), a velocidade de montagem é **dobrada (2x)**.

### `RN-020` — Árvore Tecnológica Tier 2 e Travessia Aérea
- Estruturas e unidades avançadas exigem pré-requisito tecnológico ativo (`requiresTechId`):
  - **Vanguarda Helion:** `Quartel de Exotrajados` habilita o `Hangar Aeroespacial Atlas`, que por sua vez habilita o caça `Interceptador Valkyrie MK-V` e a `Artilharia Gauss Colossus`.
  - **Coletivo Synapse:** `Câmara de Matriz Neural` habilita o `Pináculo de Mutação Aérea`, que habilita a `Manta Espectral` e o `Devastador Abissal`.
- Unidades da categoria `airUnit` ignoram bloqueios terrestres (`Monólitos Basálticos` e `Fendas Magmáticas`), permitindo flanqueamento aéreo estratégico.

### `RN-021` — Comandantes Únicos e Habilidades Ativas Táticas
- Cada facção pode manter **no máximo 1 Comandante Herói** vivo ou em fila de produção por vez (`hero_commander_kael` ou `hero_matriarch_nyx`).
- Comandantes possuem uma **Habilidade Ativa** determinística com tempo de recarga de **300 ticks (15 segundos)**:
  - *Sobrecarga Égide (Kael Voss):* Restaura `+110` de escudo nos aliados próximos e causa `85` de dano cinético em área aos inimigos.
  - *Tempestade Sináptica (Nyx-09):* Causa `95` de dano iônico em área aos inimigos e recarrega `+90` de escudo nas unidades Synapse vizinhas.

### `RN-022` — Névoa de Guerra Determinística em 3 Estados (*Fog of War*)
- O mapa de cada facção mantém 3 estados por célula: **Inexplorado (`0`)**, **Explorado / Memória Tática (`1`)** e **Visão Ativa (`2`)**.
- Unidades móveis inimigas só são visíveis e selecionáveis quando estão dentro da **Visão Ativa (`2`)** de uma unidade ou estrutura aliada.

### `RN-023` — Campanha Canônica em 3 Atos e Facções Assimétricas Jogáveis
- O jogador pode comandar tanto a **Vanguarda Helion** quanto o **Coletivo Synapse** em Escaramuça, Multiplayer 1v1 e ao longo dos **3 Atos sequenciais da Campanha Oficial** (*Setor Cinza*, *Fissura Nove* e *Cratera Helion Prime*).

### `RN-024` — Replays Determinísticos Compactos
- Toda partida registra a semente `rngSeed`, o mapa, o `catalogChecksum` e a lista ordenada de `CommandIntent`s em JSON compacto (`MatchReplay`), permitindo reprodução idêntica em `1x`, `2x` ou `4x`.

### `RN-025` — Modo Paisagem (Horizontal) Automático e Tela Cheia Imersiva no Celular
- No celular, o jogo opera obrigatoriamente com a **tela virada na horizontal (Modo Paisagem)**:
  1. **Aplicativo Nativo (Android & iOS) e PWA:** Assim que o jogo inicia, o sistema força automaticamente `sensorLandscape` (`landscapeLeft` / `landscapeRight` — funcionando mesmo se a rotação automática do celular estiver desligada) e ativa `SystemUiMode.immersiveSticky` (ocultando barras de status e navegação).
  2. **Navegador Mobile (WebAssembly):** Ao iniciar qualquer operação, o jogo solicita `requestFullscreen()` + `screen.orientation.lock('landscape')` dentro do gesto de toque do usuário; em navegadores que bloqueiam trava via script (como abas do Safari iOS), exibe uma **Guarda Tática de Rotação** pausando os ticks até que o jogador vire o aparelho na horizontal.
  3. **Ergonomia Horizontal sem Cortes:** O Menu Principal adapta-se para um deck panorâmico de 2 colunas e todos os modais e barras táticas respeitam `SafeArea` lateral (recortes de câmera) sem estouro visual em telas de `360px` a `430px` de altura.

### `RN-026` — Sequência de Abertura Cinemática Contínua, Attract Mode e Botão `START`
- Do instante zero da inicialização (Splash nativo Android/iOS e pré-carregador HTML/SVG WebAssembly) até o botão **`START`**, não pode haver flash branco nem corte abrupto (`#070B14` contínuo).
- A abertura apresenta em até `6 segundos` a aproximação orbital de *Kepler-442c*, seguida de **Attract Mode ao vivo** (duelo autônomo IA vs. IA entre *Vanguarda Helion* e *Coletivo Synapse*) sob a tela de título com o botão pulsante **`START`**.
- **Regra de Respeito ao Jogador e Acessibilidade:** O jogador pode pular a abertura a qualquer momento com 1 toque (`PULAR INTRO`, clique na tela ou teclas `ESC`/`Enter`/`Espaço`), e dispositivos com preferência de acessibilidade *Reduzir Movimento* (`MediaQuery.disableAnimations`) saltam automaticamente para o estágio **`START`**.

---

## 2. Contas, Ranking e Integridade Competitiva

### `RN-008` — Acesso Sem Fricção e Identidade de Comandante
- O jogador pode jogar Campanha, Escaramuça e Replays imediatamente sem cadastro obrigatório.
- Para pontuar no Ranking Global e criar/entrar em salas **Multiplayer 1v1**, autentica-se via **Supabase Auth**, recebendo perfil automático com `callsign` único e **1000 ELO** inicial.

### `RN-009` — Cálculo Autoritativo de Ranking ELO
- Clientes são bloqueados em nível de coluna SQL de editar `elo_rating`, `matches_played` ou `matches_won`. Apenas a Edge Function `submit-match-result` atualiza o ELO (+18 vitória, -8 derrota, limites `100..5000`).

### `RN-010` — Verificação de Integridade do Catálogo (`checksum`)
- O arquivo [`assets/data/game_objects.json`](../assets/data/game_objects.json) (`v2.0.0`) possui hash FNV-1a `ade2609a` validado contra `public.game_catalog_versions` tanto em `submit-match-result` quanto em `matchmaking-lobby`.

### `RN-011` — Anti-Cheat, Limites Físicos, Idempotência e Rate Limiting
- Partidas com menos de **100 ticks (5s)** são recusadas (`422`), submissões duplicadas de `idempotency_key` retornam `409 Conflict` e ações repetidas sofrem *rate limiting* (`429`).

### `RN-012` — Isolamento Zero-Trust e Salas Lockstep 1v1
- 100% das tabelas do Supabase possuem `ENABLE` + `FORCE ROW LEVEL SECURITY`.
- Salas PvP 1v1 são provisionadas exclusivamente pela Edge Function `matchmaking-lobby` e sincronizadas via canais privados `match:<uuid>` (`private: true`) com verificação de `stateHashHex` a cada 20 ticks.

---

## 3. Distribuição Mobile, Releases e Auto-Atualização

### `RN-013` — Versionamento Semântico e Publicação em GitHub Releases
- Toda versão segue `MAJOR.MINOR.PATCH+BUILD` (atual: `1.2.0+4`), disponibilizando nas **Releases do GitHub** os pacotes `.apk` assinados, pacote `.ipa` e arquivos `.sha256`.

### `RN-014` — Política do Botão Discreto de Atualização
- A checagem ocorre silenciosamente no Menu Principal via `public.app_releases` (com fallback GitHub) e exibe um **botão discreto no canto superior direito**, jamais interrompendo partidas em andamento.

### `RN-015` — Assinatura Persistente e Verificação `SHA-256` Antes de Instalar
- Todos os APKs são assinados com a mesma Release Keystore oficial e têm seu `SHA-256` recalculado localmente antes de abrir o instalador do Android.

---

## 4. Produto, Ética e Documentação Viva

### `RN-016` — Fair Play Absoluto (Zero Pay-to-Win)
- Nenhuma vantagem mecânica de combate, coleta ou construção jamais será comercializada.

### `RN-017` — Regra da Documentação Sempre Sincronizada
- Toda evolução no código, objetos, lore, banco ou releases exige atualização sincronizada dos arquivos `.md` e validação automática de links (`verify_markdown_links.dart`).

### `RN-018` — Ícone Oficial Obrigatório em Todas as Plataformas
- O emblema oficial **Exo-Vanguard Crest** é obrigatório na grade de apps do Android, iOS e Web/PWA.
