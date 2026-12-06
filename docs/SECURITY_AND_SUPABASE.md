# Segurança Cibernética, Red Team e Blindagem Extrema do Supabase (`v4.8.1+24`)

> Documento técnico detalhando todas as camadas de proteção **Zero-Trust** aplicadas ao banco PostgreSQL 17 no **Supabase**, às **Edge Functions autoritativas** (`submit-match-result` e `matchmaking-lobby`), às salas privadas **Realtime Lockstep** e ao **auto-atualizador mobile OTA**.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Migração Inicial](../supabase/migrations/20261129130000_exofront_initial_schema.sql) • [Migração v4.0.0 3D](../supabase/migrations/20261205173000_terravein_3021_v4_3d_catalog.sql) • [Migração OTA v4.8.1+24](../supabase/migrations/20261206143000_terravein_3021_v4_8_0_ota_release.sql) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Princípio Fundamental (Mentalidade Red Team)

Todo aplicativo cliente (APK no Android, IPA no iOS ou WebAssembly no navegador) opera em ambiente não confiável. Por isso:
- **Zero segredos no cliente:** Apenas `SUPABASE_URL` e a chave pública `sb_publishable_...` são utilizadas no app, obedecendo estritamente ao RLS. A chave administrativa `service_role` existe exclusivamente no cofre interno das Edge Functions.
- **Deny-by-default:** 100% das tabelas operam com `ENABLE ROW LEVEL SECURITY` **e** `FORCE ROW LEVEL SECURITY`, além de `REVOKE ALL` explícito e concessão mínima por coluna.

---

## 2. Matriz de Blindagem por Tabela e Objeto SQL

| Objeto no Banco | RLS Ativo & Forçado | Acesso `anon` | Acesso `authenticated` | Proteções Especiais Aplicadas |
| :--- | :---: | :--- | :--- | :--- |
| `public.profiles` | Sim (`FORCE`) | `SELECT` | `SELECT` + `UPDATE (callsign, preferred_faction, updated_at)` | Bloqueio por coluna impede alteração direta de `elo_rating`, `matches_played` ou `matches_won`. Políticas `UPDATE` validam `USING` e `WITH CHECK` com `(SELECT auth.uid()) = id`. |
| `public.app_releases` | Sim (`FORCE`) | `SELECT` | `SELECT` | Somente leitura. *Constraints* `CHECK` exigem URLs oficiais `https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/%` e hashes `SHA-256` de 64 hexadecimais. |
| `public.game_catalog_versions` | Sim (`FORCE`) | `SELECT` (ativos) | `SELECT` (ativos) | Somente leitura. Registra o checksum canônico (`b1f361fa` na `v4.4.0` com 83 entidades, mantendo retrocompatibilidade controlada durante transição) contra adulteração de atributos JSON. |
| `public.matches` | Sim (`FORCE`) | Bloqueado | `SELECT` (participantes ou concluídas) | Zero escrita direta pelo cliente. Criação de salas e encerramento ocorrem apenas nas Edge Functions com validação estrita de modos e mapas oficiais (`terra_3021_nexus`). |
| `public.match_players` | Sim (`FORCE`) | Bloqueado | `SELECT` (participantes) | Zero escrita direta. Autoriza participantes legítimos das 6 facções soberanas em salas privadas Realtime. |
| `public.security_audit_logs` | Sim (`FORCE`) | Bloqueado (`false`) | Bloqueado (`false`) | 100% inacessível a clientes. Registra auditoria anti-cheat, rate limiting e chaves únicas `idempotency_key`. |
| `public.leaderboard_view` | `security_invoker = true` | `SELECT` | `SELECT` | Criada com `WITH (security_invoker = true)` para respeitar integralmente o RLS das tabelas base. |
| `realtime.messages` | Sim | Bloqueado | `SELECT` / `INSERT` apenas em `match:<uuid>` | Exige `private: true` e confirma participação real via `private.is_current_user_in_match(uuid)` (`SET search_path = ''`). |

---

## 3. Edge Functions Autoritativas (`verify_jwt: true`)

### 3.1. [`submit-match-result/index.ts`](../supabase/functions/submit-match-result/index.ts)
Executa 5 barreiras antes de registrar resultado e atualizar ELO:
1. Validação real do token JWT via `auth.getUser()` (sem confiar em `user_metadata`);
2. Rate limiting pré-inserção de `15 segundos` por usuário (`429`) abrangendo `match_submitted`, `rejected_match_bounds` e `tampered_catalog_checksum` para impedir inundação de `public.security_audit_logs`;
3. Sanidade matemática (`final_tick >= 100`, limites físicos de tropas/abates e validação estrita de `mode`, `faction` e `map_id`, retornando `UNSUPPORTED_THEATER_MAP` em mapas não autorizados);
4. Verificação do `catalog_checksum` ativo em `public.game_catalog_versions` (`403`);
5. Chave criptográfica única `idempotency_key` contra ataques de *replay* (`409`).

### 3.2. [`matchmaking-lobby/index.ts`](../supabase/functions/matchmaking-lobby/index.ts)
Provisiona e conecta salas PvP 1v1 sem expor permissões de escrita nas tabelas:
1. Valida sessão JWT, facção soberana e `catalog_checksum` idêntico entre os dois oponentes;
2. Aplica rate limiting de `5 segundos` por comandante contra spam de salas e sondagens de `map_id` inválidos (`429`), rejeitando mapas não autorizados com `422` (`UNSUPPORTED_THEATER_MAP`);
3. Gera `rng_seed` criptográfico no servidor (`crypto.getRandomValues`) e registra os slots `0` e `1` em `public.match_players`, habilitando imediatamente o canal privado `match:<uuid>`.

---

## 4. Segurança OTA Mobile e Status do Auditor

- [`apk_installer_io.dart`](../lib/src/services/apk_installer_io.dart) restringe downloads exclusivamente aos domínios oficiais do GitHub e aplica validação criptográfica *fail-closed* `SHA-256` de 64 hexadecimais (incluindo extração do `digest: sha256:...` oficial da API do GitHub em [`update_service.dart`](../lib/src/services/update_service.dart)) antes de acionar o instalador do Android.
- **Status do Auditor Oficial Supabase (`db advisors` — Segurança & Performance):** Auditado em `v4.8.1+24` com **`0` vulnerabilidades e `0` alertas (`results: []`)**.
