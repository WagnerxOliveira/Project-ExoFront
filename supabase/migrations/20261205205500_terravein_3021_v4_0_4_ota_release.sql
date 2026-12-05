-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.0.4+10) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.0.4+10` & Catalog `9768c01e`
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.0.0', '9768c01e', 83, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;

INSERT INTO public.app_releases (
  version,
  build_number,
  tag_name,
  apk_arm64_url,
  apk_universal_url,
  sha256_arm64,
  sha256_universal,
  apk_size_bytes,
  ios_ipa_url,
  web_url,
  release_notes_pt,
  min_supported_build,
  is_critical
)
VALUES (
  '4.0.4',
  10,
  'v4.0.4+10',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.4%2B10/terravein-v4.0.4-10-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.4%2B10/terravein-v4.0.4-10-universal.apk',
  'a2a669934592caa9c7c54b0d5821b75b032c51c6f263af50c24ee3f1c0376913',
  '4230c733c7ba5256be56f1eb3a034fdb78a7154a15b060ec5b8c4979a1dcab59',
  23496988,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.4%2B10/terravein-v4.0.4-10-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Aceleracao O(1) ECS + 3D Zero-GC (v4.0.4+10): indice O(1) deterministico findSlotByEntityId em Int32List, chaves 52-bit sem truncamento em Web JS/Wasm/VM, ciclos harmonicos 2pi continuos, VFX volumetricos sem corte em zoom maximo, loteamento vetorial de polen/faiscas e descarte diferido frame-safe.',
  1,
  false
)
ON CONFLICT (version) DO UPDATE
SET build_number = EXCLUDED.build_number,
    tag_name = EXCLUDED.tag_name,
    apk_arm64_url = EXCLUDED.apk_arm64_url,
    apk_universal_url = EXCLUDED.apk_universal_url,
    sha256_arm64 = EXCLUDED.sha256_arm64,
    sha256_universal = EXCLUDED.sha256_universal,
    apk_size_bytes = EXCLUDED.apk_size_bytes,
    ios_ipa_url = EXCLUDED.ios_ipa_url,
    web_url = EXCLUDED.web_url,
    release_notes_pt = EXCLUDED.release_notes_pt;
