-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v7.1.0+49) - Official Game Catalog Version
-- Canonical Game Catalog : 7.1.0 | 748feb0c | 149 objects
-- Scope:
--   - ult_solar_vance_helionova becomes a hydrogen bomb: 26.0-cell blast radius
--     (2800 / 2800->950 / 950->260 by zone), 6.5-cell navigable deep crater (-3.2 m),
--     residual crater hazard 35 dmg / 20 ticks within 5.5 cells.
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('7.1.0', '748feb0c', 149, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
