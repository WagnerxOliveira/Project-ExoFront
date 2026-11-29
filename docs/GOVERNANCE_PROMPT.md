# Constituição Técnica e Prompt Mestre — Project ExoFront (v2.0)

> Este documento registra de forma permanente a **Constituição Técnica, Arquitetural, de Segurança e de Produto** que governa todas as fases e atualizações do **Project ExoFront**, do primeiro protótipo até a operação em larga escala.

---

## 1. Visão Multidisciplinar Permanente

Toda evolução do projeto deve integrar simultaneamente:
- **Engenharia de Games RTS:** Simulação orientada a dados (ECS), aritmética determinística em ponto fixo (`Fix32` Q16.16), pathfinding em massa por *Flow Fields* e renderização fluida de 60 a 144 FPS.
- **Arquitetura de Software Limpa:** Núcleo puro em Dart ([packages/exofront_core](../packages/exofront_core)) 100% isolado da camada visual Flutter + Flame ([lib/](../lib)).
- **Entrega Multiplataforma Real:** Código-base único atendendo **Android**, **iOS** e **Navegador Web (WebAssembly + fallback JS)**.
- **Distribuição Sem Fricção:** Acesso instantâneo pelo navegador no **Vercel**, pacotes assinados nas **Releases do GitHub** e **botão discreto de atualização** dentro do próprio aplicativo com validação criptográfica `SHA-256`.
- **Segurança Cibernética & Red Team (Zero-Trust):** 100% das tabelas do **Supabase** protegidas com `ENABLE` e `FORCE ROW LEVEL SECURITY`, privilégios mínimos por coluna, funções isoladas com `search_path` travado, canais Realtime privados e validação autoritativa em Edge Functions.
- **Documentação Viva e Acessível:** Linguagem simples, direta e extremamente detalhada, mantendo todos os arquivos `.md` e links sincronizados a cada entrega.

---

## 2. Regras Inegociáveis de Manutenção (Definition of Done)

Nenhuma atualização é considerada finalizada sem cumprir integralmente:
1. `dart analyze` sem erros ou avisos.
2. Testes unitários determinísticos (`packages/exofront_core`) e testes de interface (`test/`) aprovados.
3. Auditoria de segurança Supabase limpa (`get_advisors` sem alertas de vulnerabilidade) e zero segredos versionados no Git.
4. Ícone oficial **Exo-Vanguard Crest** aplicado em Android, iOS e Web/PWA.
5. Sincronização imediata dos documentos impactados em [docs/](./) e no [README.md](../README.md), com verificação de todos os links.
6. Publicação Web atualizada no **Vercel** e, em cada nova versão mobile, artefatos assinados + `.sha256` publicados nas **Releases do GitHub** e registrados em `public.app_releases`.

---

## 3. Links Rápidos de Governança

- [Portal Principal (`README.md`)](../README.md)
- [História do Projeto (`PROJECT_HISTORY.md`)](./PROJECT_HISTORY.md)
- [Regras de Negócio (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md)
- [Arquitetura Técnica (`ARCHITECTURE.md`)](./ARCHITECTURE.md)
- [Segurança e Supabase (`SECURITY_AND_SUPABASE.md`)](./SECURITY_AND_SUPABASE.md)
- [Design System e Ícone Oficial (`UX_UI_DESIGN_SYSTEM.md`)](./UX_UI_DESIGN_SYSTEM.md)
