# Segurança Cibernética, Red Team e Blindagem Extrema do Supabase

> Documento técnico detalhando todas as camadas de proteção **Zero-Trust** aplicadas ao banco de dados PostgreSQL no **Supabase**, à **Edge Function anti-cheat** e ao **auto-atualizador mobile OTA**.

**Navegação rápida:** [Voltar ao README](../README.md) • [Migração SQL Oficial](../supabase/migrations/20261129130000_exofront_initial_schema.sql) • [Edge Function Anti-Cheat](../supabase/functions/submit-match-result/index.ts) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Princípio Fundamental (Mentalidade Red Team)

Todo aplicativo que roda no dispositivo do usuário (APK no Android, IPA no iOS ou JavaScript/WebAssembly no navegador) opera em **ambiente não confiável**. Por isso:
- **Zero segredos no cliente:** Apenas a URL do projeto e a chave pública `sb_publishable_...` são usadas no cliente, mapeadas para o papel restrito `anon`/`authenticated`. A chave administrativa `service_role` existe exclusivamente no cofre interno das Edge Functions no servidor.
- **Deny-by-default:** Todas as tabelas possuem `ENABLE ROW LEVEL SECURITY` **e** `FORCE ROW LEVEL SECURITY`, além de `REVOKE ALL` explícito seguido apenas das permissões estritamente necessárias.

---

## 2. Matriz de Blindagem por Tabela e Objeto SQL

| Objeto no Banco | RLS Ativo & Forçado | Acesso `anon` | Acesso `authenticated` | Proteções Especiais Aplicadas |
| :--- | :---: | :--- | :--- | :--- |
| `public.profiles` | Sim (`FORCE`) | `SELECT` | `SELECT` + `UPDATE` restrito às colunas `(callsign, preferred_faction, updated_at)` | Bloqueio em nível de coluna impede que um jogador tente alterar seu próprio `elo_rating`, `matches_played` ou `matches_won` via API REST. Políticas `UPDATE` exigem `USING` e `WITH CHECK` com `(SELECT auth.uid()) = id`. |
| `public.app_releases` | Sim (`FORCE`) | `SELECT` | `SELECT` | Somente leitura para clientes. *Constraints* `CHECK` no banco exigem que URLs comecem obrigatoriamente com `https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/` e que hashes `SHA-256` tenham exatos 64 caracteres hexadecimais. |
| `public.game_catalog_versions` | Sim (`FORCE`) | `SELECT` (ativos) | `SELECT` (ativos) | Somente leitura. Armazena o hash oficial (`8cadb5a5`) usado para detectar APKs com catálogo `game_objects.json` adulterado. |
| `public.matches` | Sim (`FORCE`) | Bloqueado | `SELECT` (participantes ou finalizadas) | Zero escrita direta pelo cliente. Criação e encerramento ocorrem apenas via Edge Function `submit-match-result`. |
| `public.match_players` | Sim (`FORCE`) | Bloqueado | `SELECT` (participantes) | Zero escrita direta. Usada também para autorizar salas privadas no Supabase Realtime. |
| `public.security_audit_logs` | Sim (`FORCE`) | Bloqueado (`false`) | Bloqueado (`false`) | Inacessível a qualquer cliente (`USING (false)`). Registra tentativas de fraude, rate limiting e chaves únicas `idempotency_key` contra ataques de *replay*. |
| `public.leaderboard_view` | `security_invoker = true` | `SELECT` | `SELECT` | Configurada explicitamente com `WITH (security_invoker = true)` (PostgreSQL 15+) para nunca contornar o RLS das tabelas base. |
| `realtime.messages` | Sim | Bloqueado | `SELECT` / `INSERT` apenas em `match:<uuid>` | Exige canais privados (`private: true`) e valida participação real na partida via `private.is_current_user_in_match(uuid)`. |

---

## 3. Funções Privilegiadas Isoladas (`schema private`)

Para evitar o risco clássico de funções `SECURITY DEFINER` expostas no schema `public`:
1. Todas as funções internas (`private.is_current_user_in_match` e `private.handle_new_auth_user`) residem no schema não exposto `private`.
2. Todas declaram `SET search_path = ''`, eliminando vetores de sequestro de *search path*.
3. `private.is_current_user_in_match(uuid)` nunca recebe um ID de usuário externo: ela valida internamente `(SELECT auth.uid())`, impedindo enumeração de terceiros e evitando recursão infinita de RLS entre `matches` e `match_players`.

---

## 4. Camadas Anti-Cheat na Edge Function (`submit-match-result`)

Quando uma operação tática termina, [`submit-match-result/index.ts`](../supabase/functions/submit-match-result/index.ts) executa 5 verificações antes de gravar qualquer ponto ELO:
1. **Autenticação Real de Sessão:** Valida o JWT diretamente em `auth.getUser()` (jamais confiando em `user_metadata`).
2. **Sanidade Física/Matemática:** Recusa partidas com menos de `100 ticks` (`5s`) ou contagens impossíveis (`422 Unprocessable Entity`), gravando alerta em `security_audit_logs`.
3. **Rate Limiting:** Bloqueia submissões com intervalo menor que `15 segundos` para o mesmo usuário (`429 Too Many Requests`).
4. **Integridade do Catálogo:** Compara `catalog_checksum` contra `public.game_catalog_versions` (`403 Forbidden` em caso de modificação local de atributos).
5. **Idempotência Criptográfica:** Grava `idempotency_key` com restrição `UNIQUE`, bloqueando reenvios repetidos do mesmo pacote (`409 Conflict`).

---

## 5. Segurança da Cadeia de Atualização Mobile (OTA)

1. **Domínio Estrito:** [`apk_installer_io.dart`](../lib/src/services/apk_installer_io.dart) rejeita qualquer URL fora de `github.com/WagnerxOliveira/Project-ExoFront/releases/download/` ou `objects.githubusercontent.com/`.
2. **Verificação `SHA-256` Pré-Instalação:** Antes de abrir o instalador do Android, o app recalcula o hash `SHA-256` completo do binário baixado; qualquer divergência apaga imediatamente o arquivo temporário.
3. **Assinatura Criptográfica Contínua:** Todas as releases oficiais são assinadas pela mesma Release Keystore RSA-2048 armazenada em segredo criptografado no GitHub Actions, garantindo validação nativa de integridade pelo sistema Android.
4. **Status do Auditor Oficial Supabase (`get_advisors`):** Auditado com **`0` vulnerabilidades e `0` avisos (`lints: []`)**.
