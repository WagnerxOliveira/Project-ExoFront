-- =============================================================================
-- Project ExoFront — Initial Zero-Trust Database Schema & Extreme RLS Hardening
-- Database: Supabase PostgreSQL 17 (sa-east-1)
-- Security Model: Deny-by-default, FORCE RLS on 100% of tables, column-level
-- grants, private SECURITY DEFINER helpers with locked search_path, security_invoker views.
-- =============================================================================

-- 1. Isolated private schema for privileged internal helpers/triggers
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA private TO authenticated;

-- 2. Commander Profiles (linked 1:1 with auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  callsign text NOT NULL UNIQUE
    CONSTRAINT chk_profiles_callsign_format CHECK (
      char_length(callsign) BETWEEN 3 AND 24
      AND callsign ~ '^[A-Za-z0-9_-]+$'
    ),
  preferred_faction text NOT NULL DEFAULT 'vanguard'
    CONSTRAINT chk_profiles_faction CHECK (preferred_faction IN ('vanguard', 'synapse')),
  elo_rating integer NOT NULL DEFAULT 1000
    CONSTRAINT chk_profiles_elo_bounds CHECK (elo_rating BETWEEN 0 AND 5000),
  matches_played integer NOT NULL DEFAULT 0
    CONSTRAINT chk_profiles_matches_played CHECK (matches_played >= 0),
  matches_won integer NOT NULL DEFAULT 0
    CONSTRAINT chk_profiles_matches_won CHECK (matches_won >= 0 AND matches_won <= matches_played),
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_profiles_elo_rating_desc ON public.profiles (elo_rating DESC);

-- 3. Official Mobile & Web Releases Manifest (for Discrete In-App Updater)
CREATE TABLE IF NOT EXISTS public.app_releases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version text NOT NULL UNIQUE
    CONSTRAINT chk_app_releases_semver CHECK (version ~ '^[0-9]+\.[0-9]+\.[0-9]+$'),
  build_number integer NOT NULL UNIQUE
    CONSTRAINT chk_app_releases_build_positive CHECK (build_number > 0),
  tag_name text NOT NULL UNIQUE,
  apk_arm64_url text NOT NULL
    CONSTRAINT chk_app_releases_arm64_domain CHECK (
      apk_arm64_url LIKE 'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/%'
    ),
  apk_universal_url text NOT NULL
    CONSTRAINT chk_app_releases_univ_domain CHECK (
      apk_universal_url LIKE 'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/%'
    ),
  sha256_arm64 text NOT NULL
    CONSTRAINT chk_app_releases_sha256_arm64 CHECK (sha256_arm64 ~ '^[a-f0-9]{64}$'),
  sha256_universal text NOT NULL
    CONSTRAINT chk_app_releases_sha256_univ CHECK (sha256_universal ~ '^[a-f0-9]{64}$'),
  apk_size_bytes bigint NOT NULL
    CONSTRAINT chk_app_releases_size CHECK (apk_size_bytes > 0),
  ios_ipa_url text
    CONSTRAINT chk_app_releases_ios_domain CHECK (
      ios_ipa_url IS NULL
      OR ios_ipa_url LIKE 'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/%'
    ),
  web_url text NOT NULL
    CONSTRAINT chk_app_releases_web_https CHECK (web_url LIKE 'https://%'),
  release_notes_pt text NOT NULL,
  min_supported_build integer NOT NULL DEFAULT 1
    CONSTRAINT chk_app_releases_min_build CHECK (min_supported_build > 0),
  is_critical boolean NOT NULL DEFAULT false,
  published_at timestamptz NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_app_releases_build_desc ON public.app_releases (build_number DESC);

-- 4. Authoritative Game Object Catalog Checksums (Anti-Tampering Verification)
CREATE TABLE IF NOT EXISTS public.game_catalog_versions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  schema_version text NOT NULL UNIQUE,
  checksum_hex text NOT NULL
    CONSTRAINT chk_catalog_checksum_hex CHECK (checksum_hex ~ '^[a-f0-9]{8}$'),
  object_count integer NOT NULL
    CONSTRAINT chk_catalog_obj_count CHECK (object_count > 0),
  is_active boolean NOT NULL DEFAULT true,
  published_at timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- 5. Authoritative Matches Ledger
CREATE TABLE IF NOT EXISTS public.matches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  mode text NOT NULL
    CONSTRAINT chk_matches_mode CHECK (mode IN ('skirmish_ai', 'ranked_1v1', 'custom_lobby')),
  status text NOT NULL DEFAULT 'active'
    CONSTRAINT chk_matches_status CHECK (
      status IN ('lobby', 'active', 'completed', 'aborted', 'flagged_desync')
    ),
  map_id text NOT NULL DEFAULT 'sector_cinza_01',
  rng_seed integer NOT NULL,
  catalog_checksum text NOT NULL
    CONSTRAINT chk_matches_catalog_checksum CHECK (catalog_checksum ~ '^[a-f0-9]{8}$'),
  final_tick integer
    CONSTRAINT chk_matches_final_tick CHECK (final_tick IS NULL OR final_tick >= 0),
  final_state_hash text
    CONSTRAINT chk_matches_state_hash CHECK (
      final_state_hash IS NULL OR final_state_hash ~ '^[a-f0-9]{8}$'
    ),
  winner_user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  started_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  ended_at timestamptz
);

CREATE INDEX IF NOT EXISTS idx_matches_created_by ON public.matches (created_by);
CREATE INDEX IF NOT EXISTS idx_matches_winner_user_id ON public.matches (winner_user_id);
CREATE INDEX IF NOT EXISTS idx_matches_status ON public.matches (status);

-- 6. Match Participants (Realtime Lockstep Room Authorization)
CREATE TABLE IF NOT EXISTS public.match_players (
  match_id uuid NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  team_slot smallint NOT NULL
    CONSTRAINT chk_match_players_slot CHECK (team_slot IN (0, 1)),
  faction text NOT NULL
    CONSTRAINT chk_match_players_faction CHECK (faction IN ('vanguard', 'synapse')),
  units_trained integer NOT NULL DEFAULT 0
    CONSTRAINT chk_match_players_trained CHECK (units_trained >= 0),
  enemies_eliminated integer NOT NULL DEFAULT 0
    CONSTRAINT chk_match_players_eliminated CHECK (enemies_eliminated >= 0),
  joined_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  PRIMARY KEY (match_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_match_players_user_id ON public.match_players (user_id);

-- 7. Red Team Security Audit & Anti-Replay Idempotency Ledger (Server-Only)
CREATE TABLE IF NOT EXISTS public.security_audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  event_type text NOT NULL,
  severity text NOT NULL
    CONSTRAINT chk_audit_severity CHECK (severity IN ('info', 'warning', 'critical')),
  idempotency_key text UNIQUE,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_security_audit_user_id ON public.security_audit_logs (user_id);
CREATE INDEX IF NOT EXISTS idx_security_audit_created_at ON public.security_audit_logs (created_at DESC);

-- =============================================================================
-- PRIVILEGE LOCKDOWN (Principle of Least Privilege)
-- =============================================================================
REVOKE ALL ON public.profiles FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.app_releases FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.game_catalog_versions FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.matches FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.match_players FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.security_audit_logs FROM PUBLIC, anon, authenticated;

-- Explicit minimal grants (note: elo_rating, matches_played, matches_won CANNOT be updated by clients)
GRANT SELECT ON public.profiles TO anon, authenticated;
GRANT UPDATE (callsign, preferred_faction, updated_at) ON public.profiles TO authenticated;

GRANT SELECT ON public.app_releases TO anon, authenticated;
GRANT SELECT ON public.game_catalog_versions TO anon, authenticated;
GRANT SELECT ON public.matches TO authenticated;
GRANT SELECT ON public.match_players TO authenticated;

-- =============================================================================
-- ENABLE & FORCE ROW LEVEL SECURITY ON 100% OF TABLES
-- =============================================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;

ALTER TABLE public.app_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_releases FORCE ROW LEVEL SECURITY;

ALTER TABLE public.game_catalog_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.game_catalog_versions FORCE ROW LEVEL SECURITY;

ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches FORCE ROW LEVEL SECURITY;

ALTER TABLE public.match_players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.match_players FORCE ROW LEVEL SECURITY;

ALTER TABLE public.security_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.security_audit_logs FORCE ROW LEVEL SECURITY;

-- =============================================================================
-- PRIVATE SECURITY DEFINER HELPERS & TRIGGERS (Locked search_path = '')
-- =============================================================================
CREATE OR REPLACE FUNCTION private.is_current_user_in_match(p_match_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.match_players mp
    WHERE mp.match_id = p_match_id
      AND mp.user_id = (SELECT auth.uid())
  );
$$;

REVOKE ALL ON FUNCTION private.is_current_user_in_match(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.is_current_user_in_match(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION private.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_default_callsign text;
BEGIN
  v_default_callsign := 'CMD_' || upper(substr(replace(NEW.id::text, '-', ''), 1, 8));
  INSERT INTO public.profiles (id, callsign, preferred_faction)
  VALUES (NEW.id, v_default_callsign, 'vanguard')
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.handle_new_auth_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_exofront_on_auth_user_created ON auth.users;
CREATE TRIGGER trg_exofront_on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION private.handle_new_auth_user();

CREATE OR REPLACE FUNCTION private.touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := timezone('utc', now());
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_profiles_touch_updated_at ON public.profiles;
CREATE TRIGGER trg_profiles_touch_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION private.touch_updated_at();

-- =============================================================================
-- ROW LEVEL SECURITY POLICIES (Cached `(select auth.uid())`, explicit `TO`)
-- =============================================================================

-- profiles: public leaderboard read, strictly owner-scoped non-privileged update
CREATE POLICY "profiles_select_public"
  ON public.profiles
  FOR SELECT
  TO anon, authenticated
  USING (true);

CREATE POLICY "profiles_update_own"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = id)
  WITH CHECK ((SELECT auth.uid()) = id);

-- app_releases: strictly read-only public distribution manifest
CREATE POLICY "app_releases_select_all"
  ON public.app_releases
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- game_catalog_versions: strictly read-only active balance checksums
CREATE POLICY "catalog_versions_select_active"
  ON public.game_catalog_versions
  FOR SELECT
  TO anon, authenticated
  USING (is_active = true);

-- matches: readable by match participants or once match is completed
CREATE POLICY "matches_select_participant_or_completed"
  ON public.matches
  FOR SELECT
  TO authenticated
  USING (
    status = 'completed'
    OR created_by = (SELECT auth.uid())
    OR (SELECT private.is_current_user_in_match(id))
  );

-- match_players: readable by participants of that match
CREATE POLICY "match_players_select_participant"
  ON public.match_players
  FOR SELECT
  TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR (SELECT private.is_current_user_in_match(match_id))
  );

-- Note: security_audit_logs intentionally has ZERO policies for anon/authenticated (100% blocked).

-- =============================================================================
-- SECURITY INVOKER LEADERBOARD VIEW (Never bypasses RLS)
-- =============================================================================
CREATE OR REPLACE VIEW public.leaderboard_view
WITH (security_invoker = true)
AS
SELECT
  id,
  callsign,
  preferred_faction,
  elo_rating,
  matches_played,
  matches_won,
  CASE
    WHEN matches_played > 0 THEN round((matches_won::numeric / matches_played::numeric) * 100, 1)
    ELSE 0.0
  END AS win_rate_pct
FROM public.profiles
ORDER BY elo_rating DESC, matches_won DESC
LIMIT 100;

GRANT SELECT ON public.leaderboard_view TO anon, authenticated;

-- =============================================================================
-- REALTIME PRIVATE CHANNEL LOCKDOWN (Lockstep Room Isolation)
-- =============================================================================
DROP POLICY IF EXISTS "realtime_match_room_select" ON realtime.messages;
CREATE POLICY "realtime_match_room_select"
  ON realtime.messages
  FOR SELECT
  TO authenticated
  USING (
    realtime.topic() LIKE 'match:%'
    AND split_part(realtime.topic(), ':', 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    AND (SELECT private.is_current_user_in_match((split_part(realtime.topic(), ':', 2))::uuid))
  );

DROP POLICY IF EXISTS "realtime_match_room_insert" ON realtime.messages;
CREATE POLICY "realtime_match_room_insert"
  ON realtime.messages
  FOR INSERT
  TO authenticated
  WITH CHECK (
    realtime.topic() LIKE 'match:%'
    AND split_part(realtime.topic(), ':', 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    AND (SELECT private.is_current_user_in_match((split_part(realtime.topic(), ':', 2))::uuid))
  );
