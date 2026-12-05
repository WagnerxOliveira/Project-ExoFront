-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v3.0.0+5) — 6 Sovereign Factions, Earth 3021
-- Theater (`terra_3021_nexus`) & Authoritative 71-Object Catalog Checksum
-- =============================================================================

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS chk_profiles_faction;

ALTER TABLE public.profiles
  ADD CONSTRAINT chk_profiles_faction CHECK (
    preferred_faction IN (
      'solarHuman',
      'axiomMachine',
      'chromeCyborg',
      'astralAlien',
      'gaiaMonster',
      'phageVirus',
      'vanguard',
      'synapse'
    )
  );

ALTER TABLE public.matches
  DROP CONSTRAINT IF EXISTS chk_matches_map_id;

ALTER TABLE public.matches
  ADD CONSTRAINT chk_matches_map_id CHECK (
    map_id IN (
      'terra_3021_nexus',
      'sector_cinza_01',
      'fissura_nove_02',
      'cratera_helion_03'
    )
  );

ALTER TABLE public.match_players
  DROP CONSTRAINT IF EXISTS chk_match_players_faction;

ALTER TABLE public.match_players
  ADD CONSTRAINT chk_match_players_faction CHECK (
    faction IN (
      'solarHuman',
      'axiomMachine',
      'chromeCyborg',
      'astralAlien',
      'gaiaMonster',
      'phageVirus',
      'vanguard',
      'synapse'
    )
  );

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('3.0.0', 'ad40de83', 71, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
