# Constituição Técnica e Prompt Mestre — Project ExoFront (v2.1)

> Este documento registra de forma permanente a **Constituição Técnica, Arquitetural, de Segurança e de Produto** que governa todas as fases e evoluções do **Project ExoFront**, da fundação à versão completa `v1.0.0+2` e além.

---

## 1. Visão Multidisciplinar Permanente

Toda evolução do projeto integra simultaneamente:
- **Engenharia de Games RTS Completa:** Simulação orientada a dados (ECS), aritmética determinística em ponto fixo (`Fix32` Q16.16), *Flow Fields*, *Fog of War* em 3 estados, construção livre no mapa, árvore tecnológica Tier 2, aviação, artilharia *splash*, habilidades de comandantes, áudio procedural e replays determinísticos.
- **Arquitetura de Software Limpa:** Núcleo puro em Dart ([`packages/exofront_core`](../packages/exofront_core)) 100% isolado da camada visual Flutter + Flame ([`lib/`](../lib)).
- **Entrega Multiplataforma Real:** Código-base único atendendo **Android**, **iOS** e **Navegador Web (WebAssembly + fallback JS)**.
- **Distribuição Sem Fricção:** Acesso instantâneo no **Vercel**, pacotes assinados nas **Releases do GitHub** e **botão discreto de atualização** dentro do app com validação `SHA-256`.
- **Segurança Cibernética & Red Team (Zero-Trust):** 100% das tabelas do **Supabase** com `ENABLE` e `FORCE ROW LEVEL SECURITY`, privilégios mínimos por coluna, funções privadas com `search_path = ''`, canais Realtime Lockstep privados e Edge Functions autoritativas (`submit-match-result` e `matchmaking-lobby`).
- **Documentação Viva e Acessível:** Linguagem simples, objetiva e detalhada, mantendo todos os arquivos `.md` e links sincronizados e verificados automaticamente.

---

## 2. Regras Inegociáveis de Manutenção (Definition of Done)

Nenhuma atualização é considerada concluída sem cumprir integralmente:
1. `dart analyze` sem erros ou avisos no app raiz e em `packages/exofront_core`.
2. Testes unitários determinísticos (`packages/exofront_core`) e testes de interface (`test/`) aprovados.
3. Auditoria de segurança Supabase limpa (`get_advisors` `security` com `lints: []`) e zero segredos no Git.
4. Ícone oficial **Exo-Vanguard Crest** preservado em Android, iOS e Web/PWA.
5. Sincronização imediata de todos os documentos em [`docs/`](./) e [`README.md`](../README.md), aprovada por `dart run tool/verify_markdown_links.dart`.
6. Publicação Web atualizada no **Vercel** e, em cada nova release mobile, artefatos assinados + `.sha256` publicados nas **Releases do GitHub** e registrados em `public.app_releases`.

---

## 3. Links Rápidos de Governança

- [Portal Principal (`README.md`)](../README.md)
- [História do Projeto (`PROJECT_HISTORY.md`)](./PROJECT_HISTORY.md)
- [Regras de Negócio (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md)
- [Arquitetura Técnica (`ARCHITECTURE.md`)](./ARCHITECTURE.md)
- [Segurança e Supabase (`SECURITY_AND_SUPABASE.md`)](./SECURITY_AND_SUPABASE.md)
- [Design System e Controles (`UX_UI_DESIGN_SYSTEM.md`)](./UX_UI_DESIGN_SYSTEM.md)
