-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.2.0+12) — Character 1 Aurélio Vance Catalog
-- Registers Authoritative Checksum `212ebb38` (`schema_version = 4.2.0`, 83 entities)
-- while keeping `4.0.0` (`9768c01e`) active during controlled OTA client transition.
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.2.0', '212ebb38', 83, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
