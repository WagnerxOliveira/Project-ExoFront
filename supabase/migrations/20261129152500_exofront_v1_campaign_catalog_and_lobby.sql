-- =============================================================================
-- Project ExoFront v1.0.0 — Campaign Modes, 30-Object Catalog v2.0.0 & Lobby Index
-- =============================================================================

ALTER TABLE public.matches
  DROP CONSTRAINT IF EXISTS chk_matches_mode;

ALTER TABLE public.matches
  ADD CONSTRAINT chk_matches_mode CHECK (
    mode IN ('campaign', 'skirmish_ai', 'ranked_1v1', 'custom_lobby')
  );

ALTER TABLE public.matches
  DROP CONSTRAINT IF EXISTS chk_matches_map_id;

ALTER TABLE public.matches
  ADD CONSTRAINT chk_matches_map_id CHECK (
    map_id IN ('sector_cinza_01', 'fissura_nove_02', 'cratera_helion_03')
  );

CREATE INDEX IF NOT EXISTS idx_matches_lobby_lookup
  ON public.matches (status, started_at DESC)
  WHERE status = 'lobby';

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('2.0.0', 'ade2609a', 30, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
