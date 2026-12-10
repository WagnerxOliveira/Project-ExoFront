-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.4.0+42) - Official Game Catalog Version
-- Canonical Game Catalog : 6.4.0 | 96a3dac7 | 149 objects
-- Includes: 2 Blender 3.6.23 Tactical Mountains, 3+3 Mutual Stealth Tall Brushes,
--           Long-Range Defense Towers (wep_* 11.8-12.6), Defensive Crystals,
--           Permanent [Q] Residual Hazard Craters & Match Analytics Telemetry
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('6.4.0', '96a3dac7', 149, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
