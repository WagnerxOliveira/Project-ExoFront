-- TERRAVEIN: SOVEREIGNS OF 3021 — Register v5.6.0 Game Catalog Checksum (119 objects: +18 producer structures & +18 specialized troops)
INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('4.4.0', 'b1f361fa', 83, true),
  ('5.1.0', 'cee1f8ec', 83, true),
  ('5.6.0', '394b9955', 119, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;
