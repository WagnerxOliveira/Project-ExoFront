# Regras de Negócio e Regras Operacionais do Jogo — Project ExoFront

> Este documento define de forma clara, objetiva e numerada (`RN-001` a `RN-018`) **todas as regras de negócio, mecânicas de jogo, regras de segurança, atualização e governança** do **Project ExoFront**. Qualquer mudança no comportamento do sistema deve respeitar ou atualizar formalmente estas regras.

**Navegação rápida:** [Voltar ao README](../README.md) • [Catálogo de Objetos](./GAME_OBJECTS_CATALOG.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [História do Jogo (Lore)](./GAME_LORE.md)

---

## Índice Rápido de Regras

1. [Simulação e Gameplay RTS (`RN-001` a `RN-007`)](#1-simulacao-e-gameplay-rts)
2. [Contas, Ranking e Integridade Competitiva (`RN-008` a `RN-012`)](#2-contas-ranking-e-integridade-competitiva)
3. [Distribuição Mobile, Releases e Auto-Atualização (`RN-013` a `RN-015`)](#3-distribuicao-mobile-releases-e-auto-atualizacao)
4. [Produto, Ética e Documentação Viva (`RN-016` a `RN-018`)](#4-produto-etica-e-documentacao-viva)

---

## 1. Simulação e Gameplay RTS

### `RN-001` — Simulação Determinística em Ponto Fixo (20 Ticks/Segundo)
- Toda a lógica do mundo de batalha roda em ticks fixos de **20 ciclos por segundo** (`50ms` por tick), totalmente separada da taxa de quadros da tela (60, 120 ou 144 FPS).
- Posições, velocidades, alcances e distâncias utilizam obrigatoriamente **aritmética inteira de ponto fixo `Fix32` (`Q16.16`)** e o gerador `DeterministicRng`. É proibido usar `double` ou `math.Random()` dentro da simulação para garantir que Android, iOS e Navegador produzam exatamente o mesmo resultado.

### `RN-002` — Economia Dual: Exocristal e Íon-Plasma
- Existem dois recursos econômicos na partida:
  1. **Exocristal (Primário):** Coletado em *Veios de Exocristal Bruto*, usado em estruturas básicas, coletores e infantaria.
  2. **Íon-Plasma (Secundário/Avançado):** Coletado em *Fissuras de Gás Íon-Plasma*, exigido para veículos blindados, defesas pesadas e comandantes.
- Cada facção inicia uma operação padrão de escaramuça com **450 de Exocristal** e **150 de Íon-Plasma**.
- Quando a reserva (`resourceYield`) de um veio chega a `0`, as unidades coletoras migram automaticamente para o depósito disponível mais próximo.

### `RN-003` — Limite Logístico de Suprimento (*Supply*)
- Nenhuma unidade móvel pode iniciar produção se `suprimento_usado + custo_suprimento > suprimento_máximo` da facção.
- Estruturas sedes e logísticas expandem o teto de suprimento (`supplyProvided`). Caso uma estrutura seja destruída em combate, o teto de suprimento daquela facção é reduzido imediatamente pelo valor correspondente.

### `RN-004` — Produção de Tropas e Movimentação por Flow Fields
- Estruturas produtoras (*Bastião Orbital*, *Quartel de Exotrajados*, *Núcleo Sináptico* e *Câmara de Matriz Neural*) processam uma unidade por vez, descontando recursos apenas quando há saldo e suprimento suficientes.
- Ordens de movimento para grupos de unidades geram um **Flow Field** compartilhado, desviando de obstáculos físicos (*Monólitos Basálticos* e estruturas) sem cortar quinas bloqueadas e aplicando separação determinística entre unidades vizinhas para evitar sobreposição.

### `RN-005` — Sistema de Combate, Escudos Regenerativos e Blindagem
- Todo dano recebido atinge primeiro o **Escudo Energético (`shield`)** da entidade sem redução por blindagem.
- Apenas o dano excedente que ultrapassa o escudo atinge os **Pontos de Vida (`hp`)**, sendo reduzido pela **Blindagem (`armor`)** da vítima, respeitando sempre o **dano mínimo garantido de `1` ponto** por impacto válido.
- Entidades com `maxShield > 0` regeneram **2 pontos de escudo a cada 20 ticks (1 segundo)**.
- Ao atingir `hp <= 0`, a entidade é removida imediatamente do campo de batalha e libera seu suprimento consumido.

### `RN-006` — Condição de Vitória e Derrota da Operação
- Uma facção vence imediatamente a partida quando **todas as estruturas (`category == structure`) da facção adversária forem destruídas**, mantendo ao menos uma estrutura própria de pé.

### `RN-007` — Paridade de Controles Multiplataforma (Navegador e Celular)
- Todo comando disponível no navegador com mouse e teclado (seleção em caixa, mover, atacar-movendo, focar alvo, parar e produzir unidades) deve possuir equivalente direto e ergonômico por toque na interface mobile (Android e iOS), convertendo ambos para a mesma fila de `CommandIntent`.

---

## 2. Contas, Ranking e Integridade Competitiva

### `RN-008` — Acesso Sem Fricção e Identidade de Comandante
- O jogador pode iniciar partidas táticas imediatamente (modo local/visitante) sem obrigatoriedade de cadastro prévio.
- Para registrar histórico competitivo e figurar no Ranking Global, o jogador autentica-se via **Supabase Auth**, recebendo automaticamente um perfil em `public.profiles` com `callsign` único (3 a 24 caracteres alfanuméricos, `_` ou `-`) e rating inicial de **1000 ELO**.

### `RN-009` — Cálculo Autoritativo de Ranking ELO
- Clientes (celular ou navegador) **são bloqueados no nível de banco de dados** de alterar diretamente `elo_rating`, `matches_played` ou `matches_won`.
- Toda atualização de pontuação ocorre exclusivamente na Edge Function `submit-match-result` no servidor (+18 ELO por vitória validada, -8 ELO por derrota, respeitando piso de `100` e teto de `5000`).

### `RN-010` — Verificação de Integridade do Catálogo (`checksum`)
- O arquivo [`assets/data/game_objects.json`](../assets/data/game_objects.json) gera um hash FNV-1a de 8 dígitos hexadecimais (`8cadb5a5` na versão `1.0.0`).
- Partidas enviadas ao servidor com um `catalog_checksum` diferente das versões ativas em `public.game_catalog_versions` são recusadas com status `403 Forbidden` e registradas em auditoria de segurança.

### `RN-011` — Anti-Cheat, Limites Físicos, Idempotência e Rate Limiting
- Nenhuma partida com duração inferior a **100 ticks (5 segundos simulados)** é aceita para fins de pontuação.
- Cada submissão exige uma chave única `idempotency_key`; tentativas repetidas com a mesma chave (ataque de *replay*) retornam `409 Conflict`.
- Existe intervalo mínimo obrigatório de **15 segundos** entre submissões de partida de um mesmo usuário (`429 Too Many Requests`).

### `RN-012` — Isolamento Zero-Trust no Banco de Dados
- 100% das tabelas expostas no Supabase operam com `ENABLE ROW LEVEL SECURITY` e `FORCE ROW LEVEL SECURITY`.
- Canais multiplayer Realtime (`match:<uuid>`) exigem `private: true` e validam na tabela `public.match_players` se o usuário autenticado realmente pertence àquela sala.

---

## 3. Distribuição Mobile, Releases e Auto-Atualização

### `RN-013` — Versionamento Semântico e Publicação em GitHub Releases
- Toda versão segue o padrão `MAJOR.MINOR.PATCH+BUILD` (ex.: `0.1.0+1`), onde `BUILD` cresce de forma estritamente sequencial (`1, 2, 3...`).
- Toda versão mobile oficial deve disponibilizar nas **Releases do GitHub** os pacotes `.apk` acompanhados de seus hashes `.sha256` e notas de lançamento em português.

### `RN-014` — Política do Botão Discreto de Atualização
- A checagem de nova versão ocorre de forma silenciosa no Menu Principal (consultando `public.app_releases` no Supabase e, em fallback, a API do GitHub Releases).
- O aviso de nova versão deve ser exibido exclusivamente por um **botão discreto no canto superior direito do Menu Principal**, sendo **estritamente proibido interromper uma partida em andamento** com janelas de atualização.

### `RN-015` — Assinatura Persistente e Verificação `SHA-256` Antes de Instalar
- Todos os APKs de produção Android devem ser assinados com a **mesma Release Keystore oficial**, permitindo que o Android atualize o aplicativo por cima sem exigir desinstalação.
- O atualizador interno deve recalcular o `SHA-256` do arquivo baixado antes de abrir o instalador do sistema; se houver qualquer divergência ou URL fora do domínio oficial do GitHub, o arquivo temporário é apagado imediatamente e a instalação é bloqueada.

---

## 4. Produto, Ética e Documentação Viva

### `RN-016` — Fair Play Absoluto (Zero Pay-to-Win)
- Nenhuma vantagem mecânica de combate, velocidade de coleta, vida ou dano poderá jamais ser vendida ou condicionada a pagamento. Todas as facções são balanceadas exclusivamente por estratégia e habilidade tática.

### `RN-017` — Regra da Documentação Sempre Sincronizada
- Qualquer alteração em unidades, atributos, história do jogo, ferramentas, tabelas de banco ou fluxo de instalação obriga a atualização imediata dos documentos correspondentes (`README.md`, `GAME_OBJECTS_CATALOG.md`, `GAME_LORE.md`, `SETUP_AND_STACK.md`, `MOBILE_INSTALL_AND_UPDATES.md` e `PROJECT_HISTORY.md`) na mesma entrega.

### `RN-018` — Ícone Oficial Obrigatório em Todas as Plataformas
- É proibido distribuir builds com o ícone genérico do Flutter. O emblema oficial **Exo-Vanguard Crest** deve aparecer corretamente configurado em Android, iOS e Web/PWA.
