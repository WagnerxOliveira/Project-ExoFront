# Regras de Negócio e Regras Operacionais — TERRAVEIN: SOVEREIGNS OF 3021 (`v4.8.0+23`)

> Este documento define de forma clara, objetiva e numerada **todas as regras de negócio, mecânicas táticas 3D, regras de segurança, distribuição Web/Mobile e governança** de **TERRAVEIN: SOVEREIGNS OF 3021**.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Objetos 3D & Destruição (`MAP_OBJECTS_AND_DESTRUCTION.md`)](./MAP_OBJECTS_AND_DESTRUCTION.md) • [Construções & Cristais (`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`)](./SOVEREIGN_STRUCTURES_AND_CRYSTALS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Catálogo 3D (83 Entidades)](./GAME_OBJECTS_CATALOG.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Bíblia da Terra 3021](./EARTH_3021_LORE.md)

---

## 1. Simulação Determinística, Economia de Mana e Tropas 3D

### `RN-001` — Simulação Determinística em Ponto Fixo (20 Ticks/Segundo)
- Toda a simulação roda em ticks fixos de **20 ciclos por segundo** (`50ms` por tick), 100% isolada da renderização isométrica 3D (`60–144 FPS`).
- Posições, alcances e velocidades usam exclusivamente **`Fix32` (`Q16.16`)** e `DeterministicRng`.

### `RN-002` — Economia de Mana Primordial & Desbloqueio por Cristais (`0`, `1+`, `2+`, `3+`)
- Cada facção inicia no *Vale da Singularidade Viva* com **480 Mana**, sua **Base Soberana 3D (`+6 Mana/s`)**, seu **Soberano Construtor**, um **Construtor Especializado** e uma tropa inicial.
- **Cristais de Energia (`str_crystal_*`)** só podem ser plugados em **Santuários das Veias (`res_terravein_node` — 13 alvéolos no Vale, incluindo o `Cor-Nexus` central em `(32, 21)`)**, gerando **`+14 Mana/s`**, **`+6 Suprimento`** e elevando o Tier da facção:
  - **`0💎`:** Base Soberana e Cristais de Energia.
  - **`1+💎`:** Usina-Hangar 3D (`+9 Mana/s`, `+10 Suprimento`), Arma Tática de Defesa, Construtor Secundário, Montaria Única e Monstro/Vírus Único.
  - **`2+💎`:** Tank Pesado / Mecha de Cerco (`mac_*`) e Nave de Supremacia Aérea (`air_*`).
  - **`3+💎`:** Forja exclusiva da **Arma Suprema Lendária (`ult_*`)** pelo Soberano!

### `RN-003` — Limite Logístico de Suprimento (*Supply*)
- Unidades móveis respeitam o teto de suprimento provido pelas Bases (`+16`), Usinas-Hangares (`+10`), Cristais (`+6`) e Torres Táticas (`+2`) concluídos.

### `RN-004` — Construção Recursiva, Filas Multi-Slot e Flow Fields
- Tanto o **Soberano (`hero_*`)** quanto o **Construtor (`bld_*`)** erguem Cristais, Bases, Usinas-Hangares e Torres Táticas (acelerando a obra em **2x** quando próximos com feixe de solda 3D) e materializam tropas em campo.
- Estruturas produtoras comportam **1 item ativo + fila de até 5 itens** com reembolso de 100% ao cancelar e **Ponto de Encontro (*Rally Point*)**.

### `RN-005` — Combate 3D, Escudos Esféricos, Blindagem e Dano *Splash*
- Dano atinge primeiro o **Escudo (`shield`)** — visualizado por domos esféricos 3D translúcidos — e depois os **Pontos de Vida (`hp`)** mitigados por `armor` (mínimo `1` de dano).
- Tanks pesados, Naves especializadas e Armas Supremas aplicam dano em área (*Splash* de 60% no raio `splashRadiusMilliCells`) e disparam feixes duplos contínuos ou mísseis com rastro de fumaça.
- Estruturas e unidades avariadas exibem fumaça (`HP < 65%`) e labaredas 3D (`HP < 45%`).

### `RN-006` — Montarias Únicas e Travessia Aérea
- Ao invocar sua Montaria (`1+💎`), o Soberano recebe acoplamento imediato (`+45%` de velocidade, `+220` de escudo máximo e voo livre caso a montaria seja alada/flutuante) além de materializar a criatura/veículo em campo.
- Naves (`aircraft`) e montarias aladas sobrevoam livremente os Espelhos d'Água Hiper-Cristalinos projetando sombras deslocadas no solo.

### `RN-007` — Vitória, Paridade PC/Mobile e Alertas com Raio (`⚡`)
- Vence imediatamente a facção que destruir todas as estruturas (`structure`) adversárias mantendo ao menos uma própria.
- Combates ativos disparam alertas sonoros distintos para tropas vs. bases e exibem um **raio elétrico piscando (`⚡`)** tanto sobre o terreno 3D quanto no Minimapa Tático.

---

## 2. Soberanos, Contas, Multiplayer Lockstep e Anti-Cheat

### `RN-008` — 6 Classes Jogáveis, Poderes Volumétricos e Vozes em `pt-BR`
- Cada Soberano é único (máximo 1 ativo/em fila por equipe), possui poder ativo volumétrico (Domo Helioprisma, Anel PEM, Impacto Termobárico, Tempestade de Quasar, Erupção Bio-Ácida ou Nuvem Pandêmica Ômega), passiva de facção e grito de guerra falado em português (`pt-BR`).

### `RN-009` — Ranking ELO Autoritativo e Catálogo Verificado (`b1f361fa`)
- Clientes jamais editam `elo_rating`, `matches_played` ou `matches_won` diretamente.
- [`assets/data/game_objects.json`](../assets/data/game_objects.json) (`v4.4.0`, **83 entidades**) possui checksum FNV-1a **`b1f361fa`**, validado em `public.game_catalog_versions` pelas Edge Functions `submit-match-result` e `matchmaking-lobby`.

### `RN-010` — Arma Suprema Única (`3+💎`)
- Cada equipe pode forjar no máximo **1 Arma Suprema** por partida, equipada diretamente nas mãos/chassi 3D do Soberano com bônus vitalício de HP, Escudo, alcance e devastação em área.

### `RN-011` & `RN-012` — Isolamento Zero-Trust, Limites Anti-Cheat e Replays
- 100% das tabelas do Supabase operam com `ENABLE` + `FORCE ROW LEVEL SECURITY`.
- Partidas online 1v1 usam canais privados `match:<uuid>`, `idempotency_key` anti-replay e verificação de `stateHashHex` a cada 20 ticks.

---

## 3. Distribuição Web (Vercel), Mobile OTA em 1 Toque e Ergonomia

### `RN-013` a `RN-015` — Link Web na Vercel & Atualização Mobile `SHA-256` (`v4.8.0+23`)
- O jogo está disponível instantaneamente na Web em **[https://project-exofront.vercel.app](https://project-exofront.vercel.app)** (em destaque no `README.md`).
- No celular, o botão discreto no canto superior direito do Menu Principal consulta `public.app_releases` e GitHub Releases, baixa o APK assinado e aplica validação criptográfica *fail-closed* **`SHA-256`** de 64 caracteres antes de abrir o instalador nativo do Android.

### `RN-016` a `RN-018` — Zero Pay-to-Win, Modo Paisagem Automático e Documentação Viva
- Competição 100% justa (Zero Pay-to-Win), orientação horizontal automática (`sensorLandscape` + `immersiveSticky` + Guarda Tática iOS) e documentação 100% auditada por `dart run tool/verify_markdown_links.dart`.
