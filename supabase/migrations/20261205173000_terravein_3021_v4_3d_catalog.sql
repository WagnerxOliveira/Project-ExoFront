-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.0.0+6) — 83-Entity 3D Isometric Catalog,
-- Canonical Default Faction/Map & Authoritative Checksum (`9768c01e`)
-- =============================================================================

ALTER TABLE public.profiles
  ALTER COLUMN preferred_faction SET DEFAULT 'solarHuman';

ALTER TABLE public.matches
  ALTER COLUMN map_id SET DEFAULT 'terra_3021_nexus';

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
  VALUES (NEW.id, v_default_callsign, 'solarHuman')
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.handle_new_auth_user() FROM PUBLIC, anon, authenticated;

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.0.0', '9768c01e', 83, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
