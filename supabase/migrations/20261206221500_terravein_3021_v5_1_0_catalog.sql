-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.1.0+27) - Canonical Catalog Version Sync
-- Registers v5.1.0 (FNV-1a checksum cee1f8ec, 83 entities) while keeping prior
-- versions active during zero-downtime OTA rollout.
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('4.4.0', 'b1f361fa', 83, true),
  ('5.1.0', 'cee1f8ec', 83, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
