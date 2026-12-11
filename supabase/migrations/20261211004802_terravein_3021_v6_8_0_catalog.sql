-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.8.0+46) - Official Game Catalog Version
-- Canonical Game Catalog : 6.8.0 | adc7834c | 149 objects
-- Scope:
--   - All 6 Citadel-Temples (bas_*) require 1st Crystal (requiredCrystals: 1)
--     and are strictly limited to 1/1 MAX per match (maxOnePerTeam: true),
--     independent of ULTIMATE-Ω reactors.
--   - Skirmish/AI/Replay open with Sovereign Expedition (520 Mana, +4/s, 8 cap).
--   - 2.5D spatial combat audio listener & psychoacoustic attenuation on 512x336.
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('6.8.0', 'adc7834c', 149, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
