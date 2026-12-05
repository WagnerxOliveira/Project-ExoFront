# História do Projeto — Project ExoFront (Do Começo ao Fim)

> Este documento conta, em linguagem simples, cronológica e transparente, **toda a trajetória real do Project ExoFront**, desde o primeiro commit até a estruturação completa do jogo (`v1.0.0+2`).

**Navegação rápida:** [Voltar ao README](../README.md) • [História do Universo (Lore)](./GAME_LORE.md) • [Arquitetura](./ARCHITECTURE.md) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Como Tudo Começou (A Ideia Original)

O **Project ExoFront** nasceu da paixão pelos grandes clássicos da era de ouro dos jogos de Estratégia em Tempo Real (*RTS*), especialmente o brasileiro **Outlive** (2000) e **StarCraft**.

O objetivo desde o início foi criar um RTS de ficção científica tático, rápido, competitivo e acessível, onde o jogador administra economia dual, ergue sua base livremente, evolui sua árvore tecnológica e comanda esquadrões terrestres e aéreos sem travamentos.

---

## 2. Linha do Tempo Completa de Engenharia

### Etapa 1 — Concepção e Protótipo em Unity (Agosto a Novembro de 2026)

| Data | Marco / Commit | O que aconteceu |
| :--- | :--- | :--- |
| **04/08/2026** | Commit `d7f3d64` | Criação do repositório `WagnerxOliveira/Project-ExoFront` definindo os três pilares técnicos: **ECS**, **Flow Fields** e **Deterministic Lockstep**. |
| **2026** | Commit `e5ad822` | Inicialização de uma estrutura experimental em **Unity URP**. |
| **2026** | Commit `986c919` | Atualização do protótipo inicial para **Unity 6.5 (`6000.5.7f1`)**. |

### Etapa 2 — Pivô Estratégico Multiplataforma e Lançamento Fundacional `v0.1.0+1` (29/11/2026)

Para permitir que qualquer jogador acesse o jogo **instantaneamente pelo navegador Web (Vercel)** e também instale nativamente no **Android e iOS** com auto-atualização segura:
1. **Preservação Histórica:** O protótipo Unity foi preservado intacto na branch [`archive/unity-urp-prototype`](https://github.com/WagnerxOliveira/Project-ExoFront/tree/archive/unity-urp-prototype) (tag `v0.0.1-unity-archive`).
2. **Fundação `v0.1.0+1` (`0ce65c2` .. `a48f335`):** Criação do motor `packages/exofront_core` (`Fix32` Q16.16 + `FlowFieldGrid`), cliente Flutter + Flame, logo oficial **Exo-Vanguard Crest**, banco **Supabase Zero-Trust** em São Paulo (`sa-east-1`), deploy WebAssembly na **Vercel** e publicação da primeira Release mobile com botão discreto de atualização verificada por `SHA-256`.

### Etapa 3 — Estruturação Completa do Jogo Do Começo ao Fim: Lançamento `v1.0.0+2` (29/11/2026)

Com a infraestrutura validada em produção, todas as fases planejadas do jogo (Fases 1, 2 e 3) foram arquitetadas e implementadas de ponta a ponta:
1. **Expansão do Catálogo Oficial (`v2.0.0` — 30 Entidades, Checksum `ade2609a`):**
   - Inclusão de árvore tecnológica Tier 2 (*Hangar Aeroespacial Atlas* e *Pináculo de Mutação Aérea*), aviação que sobrevoa obstáculos e lava (*Interceptador Valkyrie MK-V* e *Manta Espectral*), artilharia de cerco com dano em área (*Colossus* e *Devastador Abissal*), estruturas completas do Synapse (*Pilar de Convergência* e *Torre Bio-Espinho*) e *Fendas Magmáticas*.
2. **Loop Estratégico RTS Completo em `exofront_core`:**
   - **Névoa de Guerra (*Fog of War*)** determinística em 3 estados por facção;
   - **Construção Livre de Estruturas no Mapa** com validação espacial `3x3`, progresso físico e aceleração 2x por operário;
   - **Fila de Produção Multi-Slot (até 5 unidades)** com cancelamento/reembolso e **Ponto de Encontro (*Rally Point*)**;
   - **Habilidades Ativas dos Comandantes** (*Sobrecarga Égide* de Kael Voss e *Tempestade Sináptica* de Nyx-09);
   - **IA Tática Assimétrica** em 3 níveis de dificuldade (*Recruta*, *Veterano* e *Comandante Arconte*) capaz de jogar com qualquer uma das facções.
3. **Campanha Canônica (3 Atos), Escaramuça Customizável, Áudio Procedural, Minimapa & Replays:**
   - Campanha completa cobrindo os 3 teatros de Kepler-442c (*Setor Cinza*, *Fissura Nove* e *Cratera Helion Prime*) jogando tanto com a Vanguarda Helion quanto com o Coletivo Synapse;
   - Sintetizador procedural de áudio PCM 16-bit em memória + feedback tátil mobile;
   - Minimapa tático interativo e Grupos de Controle (`G1..G4` / `Ctrl+1..4`);
   - Gravador e reprodutor de **Replays Determinísticos (`1x / 2x / 4x`)**.
4. **Multiplayer Online 1v1 Lockstep & Cloud Upgrade:**
   - Nova Edge Function autoritativa `matchmaking-lobby` para criação e entrada segura em salas 1v1 por código, sincronizando comandos e verificando `stateHashHex` sobre canais privados do Supabase Realtime (`match:<uuid>`).

### Etapa 4 — Ergonomia Mobile Paisagem Automática e Tela Cheia Imersiva `v1.1.0+3` (29/11/2026)

Para garantir experiência nativa de RTS panorâmico nos celulares desde o primeiro segundo:
1. **Rotação Horizontal Automática (`sensorLandscape` + `immersiveSticky`):** Configuração nativa no `AndroidManifest.xml`, `Info.plist` e `web/manifest.json`, somada ao novo [`ScreenOrientationService`](../lib/src/services/screen_orientation_service.dart) com suporte a `Fullscreen + Screen Orientation Lock API` em navegadores mobile e guarda tática automática para Safari iOS.
2. **Redesign Panorâmico sem Cortes (`360px–430px`):** Menu Principal em deck horizontal de 2 colunas, barras táticas compactas, auto-enquadramento da câmera após rotação e modais roláveis validados por testes automatizados em viewport Paisagem.

### Etapa 5 — Abertura Cinemática Contínua, Attract Mode ao Vivo e Tela `START` `v1.2.0+4` (29/11/2026)

1. **Handoff Sem Flash Branco (`0ms` ao `START`):** Unificação visual entre o splash nativo Android 12+/legado, iOS `LaunchScreen`, pré-carregador vetorial WebAssembly (`web/index.html` + `web/flutter_bootstrap.js`) e a cena procedural em Flutter.
2. **Cinemática Orbital 120 FPS + Attract Mode RTS ([`opening_intro_screen.dart`](../lib/src/ui/opening_intro_screen.dart)):** Aproximação orbital de *Kepler-442c* com estrelas em lote GPU (`drawPoints`), transição para duelo autônomo IA vs. IA em tempo real ao fundo, opção imediata de `PULAR INTRO`, suporte a acessibilidade (`disableAnimations`) e botão **`START`** conectado ao desbloqueio de áudio e tela cheia mobile.

---

## 3. Registro de Decisões Arquiteturais (ADRs)

| ID | Decisão | Motivo Simples e Objetivo | Status |
| :--- | :--- | :--- | :--- |
| **ADR-001** | Migrar de Unity 6.5 para **Flutter + Flame + WebAssembly** | Permitir jogo instantâneo no navegador (Vercel) e app leve Android/iOS com código único. | Implementada |
| **ADR-002** | Isolar a simulação em `packages/exofront_core` usando **`Fix32` (Q16.16)** | Garantir determinismo bit a bit entre ARM64 e WebAssembly para replays e Lockstep. | Implementada |
| **ADR-003** | Adotar **Supabase PostgreSQL 17** com blindagem *Zero-Trust* | Centralizar Auth, RLS forçado, Realtime privado e Edge Functions em `sa-east-1`. | Implementada |
| **ADR-004** | Auto-atualização discreta via `app_releases` + verificação `SHA-256` | Evitar rate-limit da API pública do GitHub e impedir instalação de pacotes adulterados. | Implementada |
| **ADR-005** | Síntese de Áudio PCM 16-bit em Memória + Renderização Vetorial Direcional | Eliminar megabytes de arquivos de áudio externos e garantir carregamento instantâneo na Web e no celular. | Implementada |
| **ADR-006** | Provisionamento de Salas 1v1 via Edge Function `matchmaking-lobby` | Manter `INSERT` direto bloqueado nas tabelas `matches` e `match_players`, preservando 100% do modelo Zero-Trust. | Implementada |
| **ADR-007** | Orientação Paisagem (`sensorLandscape`) em 3 Camadas (Nativo + Web Lock + Guarda) | Garantir que a tela vire automaticamente assim que o jogo começa no celular, mantendo visão panorâmica em APKs, PWAs e navegadores móveis. | Implementada |
| **ADR-008** | Abertura Procedural 120 FPS (`CustomPainter` Zero-GC) + Attract Mode RTS ao Vivo | Entregar abertura épica do boot ao botão `START` com 0 KB de vídeos pesados, carregamento instantâneo e demonstração real do motor determinístico. | Implementada |
