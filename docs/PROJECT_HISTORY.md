# História do Projeto — Project ExoFront (Do Começo ao Fim)

> Este documento conta, em linguagem simples, cronológica e transparente, **toda a trajetória real do Project ExoFront**, desde a ideia inicial até cada entrega técnica realizada. Ele é atualizado continuamente em todas as evoluções do jogo.

**Navegação rápida:** [Voltar ao README](../README.md) • [História do Universo (Lore)](./GAME_LORE.md) • [Arquitetura](./ARCHITECTURE.md) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Como Tudo Começou (A Ideia Original)

O **Project ExoFront** nasceu da paixão pelos grandes clássicos da era de ouro dos jogos de Estratégia em Tempo Real (*RTS*), especialmente o brasileiro **Outlive** (2000) e **StarCraft**.

O objetivo desde o primeiro rascunho foi claro: criar um RTS de ficção científica tático, rápido, competitivo e acessível, onde o jogador administra coleta de recursos, constrói sua base e comanda esquadrões em batalhas intensas sem travamentos.

---

## 2. Linha do Tempo Completa de Engenharia

### Fase Inicial — Concepção e Protótipo em Unity (Agosto a Novembro de 2026)

| Data | Marco / Commit | O que aconteceu |
| :--- | :--- | :--- |
| **04/08/2026** | Commit `d7f3d64` | Criação do repositório `WagnerxOliveira/Project-ExoFront` com o primeiro documento macro de visão do jogo, definindo os três pilares técnicos de um RTS moderno: **ECS (Entity Component System)**, **Flow Fields** para movimentação em massa e **Deterministic Lockstep** para multiplayer. |
| **2026** | Commit `e5ad822` | Inicialização de uma estrutura base em **Unity URP** para primeiros estudos de motor gráfico. |
| **2026** | Commit `986c919` | Atualização do protótipo experimental para **Unity 6.5 (`6000.5.7f1`)**, limpeza de cache e ajuste de dependências de pacotes. |

### O Grande Pivô Estratégico — Transição para Flutter Multiplataforma + Web + Cloud (29/11/2026)

Ao revisar a estratégia de produto e alcance do jogo, foi tomada uma decisão arquitetural decisiva (**ADR-001**):
- Em vez de restringir o acesso a instalações pesadas de desktop, o **Project ExoFront** precisava rodar **ao mesmo tempo no celular (Android e iOS) e instantaneamente no navegador Web**, com distribuição ágil, auto-atualização simples para os jogadores e infraestrutura em nuvem segura.

Para executar essa transição com rigor cirúrgico e sem apagar o passado:
1. **Preservação Histórica Integral:** Todo o protótipo em Unity 6.5 foi arquivado de forma intacta na branch [`archive/unity-urp-prototype`](https://github.com/WagnerxOliveira/Project-ExoFront/tree/archive/unity-urp-prototype) e marcado com a tag [`v0.0.1-unity-archive`](https://github.com/WagnerxOliveira/Project-ExoFront/releases/tag/v0.0.1-unity-archive).
2. **Constituição Multidisciplinar (v2.0):** Foi estabelecida a [Constituição Técnica do Projeto](./GOVERNANCE_PROMPT.md), unificando engenharia de games, arquitetura limpa, UX multiplataforma, segurança cibernética *Red Team* no Supabase, entrega contínua no Vercel e documentação viva.

### Fundação Multiplataforma e Lançamento da Versão `v0.1.0+1` (29/11/2026)

Na sequência imediata do pivô, toda a fundação produtiva foi construída do zero:
1. **Motor Determinístico em Dart Puro (`packages/exofront_core`):**
   - Implementação da aritmética de ponto fixo **`Fix32` (Q16.16)** e vetores **`FixVec2`**, eliminando diferenças de arredondamento entre celulares ARM64 e navegadores WebAssembly/JS.
   - Implementação do gerador pseudoaleatório determinístico **`DeterministicRng`**.
   - Implementação do algoritmo de **`FlowFieldGrid`** (campo de integração de Dijkstra + vetores direcionais de 8 direções sem corte de quinas em obstáculos).
   - Implementação do mundo **`SimulationWorld`** em formato *Struct-of-Arrays* (arrays contíguos `Int32List`/`Uint8List`) rodando a **20 ticks fixos por segundo**, com economia dual (*Exocristal* e *Íon-Plasma*), produção em quartéis/sedes, combate com escudos regenerativos, IA tática inimiga (*Coletivo Synapse*) e hash criptográfico determinístico FNV-1a (`computeStateHash`) a cada tick.
2. **Catálogo Data-Driven JSON (`assets/data/game_objects.json`):**
   - Modelagem técnica dos **19 objetos iniciais** do jogo (estruturas, coletores, infantaria, veículos blindados, comandantes/heróis, veios de recursos, obstáculos basálticos e projéteis) com validação automática de integridade (`checksumHex: 8cadb5a5`).
3. **Cliente Visual Flutter + Flame (`lib/`):**
   - Renderizador tático de alta taxa de quadros desacoplado da simulação, controles híbridos nativos (**Mouse/Teclado no navegador** + **Toque/Pinça/Barra Tática no Android e iOS**), Códice Técnico interativo dentro do jogo e integração com conta de comandante.
4. **Identidade Visual Oficial ("Exo-Vanguard Crest"):**
   - Criação vetorial e renderização em `1024x1024` do emblema oficial do jogo, aplicado nativamente na grade de aplicativos de **Android** (incluindo ícone adaptativo e monocromático Android 13+), **iOS** (padrão opaco + variantes Dark/Tinted iOS 18+) e **Web/PWA**.
5. **Infraestrutura Supabase Zero-Trust (`sa-east-1`):**
   - Provisionamento do banco PostgreSQL 17 no projeto `project-exofront`, com **100% das tabelas blindadas por `ENABLE` e `FORCE ROW LEVEL SECURITY`**, permissões mínimas por coluna, view `leaderboard_view` com `security_invoker = true`, canais Realtime privados e deploy da Edge Function anti-cheat `submit-match-result` (auditada com **zero alertas de segurança**).
6. **Distribuição Web (Vercel) + Releases Mobile + Botão Discreto de Atualização:**
   - Publicação da edição Web compilada com **WebAssembly (`--wasm`)** no Vercel e publicação da primeira Release mobile (`v0.1.0`) no **GitHub Releases** com APK assinado por Keystore persistente, verificação `SHA-256` e botão discreto de auto-atualização integrado ao Menu Principal.

---

## 3. Registro de Decisões Arquiteturais (ADRs)

| ID | Decisão | Motivo Simples e Objetivo | Status |
| :--- | :--- | :--- | :--- |
| **ADR-001** | Migrar de Unity 6.5 para **Flutter + Flame + WebAssembly** | Permitir acesso instantâneo pelo navegador (Vercel) e aplicativo leve para Android e iOS a partir de um único código-fonte. | Aceita e Implementada |
| **ADR-002** | Isolar a simulação em `packages/exofront_core` usando **`Fix32` (Q16.16)** | Garantir que uma partida rode de forma idêntica (bit a bit) no celular e no navegador, viabilizando *Lockstep* e validação anti-cheat. | Aceita e Implementada |
| **ADR-003** | Adotar **Supabase PostgreSQL** único com blindagem *Zero-Trust* | Centralizar autenticação, banco relacional, Realtime e Edge Functions em São Paulo (`sa-east-1`) com RLS forçado em 100% das tabelas. | Aceita e Implementada |
| **ADR-004** | Descoberta híbrida de atualização (`Supabase app_releases` + fallback GitHub) + verificação `SHA-256` | Evitar o limite de 60 requisições/hora por IP da API pública do GitHub e impedir instalação de APKs corrompidos ou adulterados. | Aceita e Implementada |

---

## 4. Próximos Capítulos Planejados (Roadmap Vivo)

- **Fase 1 (Expansão Tática):** Névoa de Guerra (*Fog of War*), construção livre de novas estruturas no mapa por sondas/operários, grupos de controle numerados e efeitos sonoros táticos.
- **Fase 2 (Árvore Tecnológica & Novos Mapas):** Novas unidades aéreas, habilidades ativas dos comandantes Kael Voss e Nyx-09, novos biomas de Kepler-442c e replays gravados em JSON compacto.
- **Fase 3 (Multiplayer Online em Tempo Real):** Salas PvP 1v1 sincronizadas via canais privados do Supabase Realtime (*Deterministic Lockstep*) e temporadas competitivas de ranking ELO.
