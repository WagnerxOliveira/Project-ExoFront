-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.5.0+43) - Official Game Catalog Version
-- Canonical Game Catalog : 6.5.0 | eb81e3c9 | 149 objects
-- Scope: Exclusive upgrade to Sovereign Aurelio Vance's Citadel (`bas_solar`):
--   - Blender 3.6.23 Filmic PBR 3D remodel & 6-frame RGBA atlas (`assets/atlases/v650/`)
--   - Active 4-sphere simultaneous voltaic defense (11.5 cell range, 13.0 sight, 20 ticks CD)
--   - Deterministic Fix32 damage: 120 base, 135 CRIT (1.125x), 145 CRIT (1.2083x)
--   - All 6 `producesIds` preserved; other 5 Sovereign Citadels untouched
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('6.5.0', 'eb81e3c9', 149, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
