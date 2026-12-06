-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.4.0+16) — Character 6 Nyx-Phage Catalog
-- Registers Authoritative Checksum `b1f361fa` (`schema_version = 4.4.0`, 83 entities)
-- while keeping prior active catalog versions enabled during controlled OTA transition.
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.4.0', 'b1f361fa', 83, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
