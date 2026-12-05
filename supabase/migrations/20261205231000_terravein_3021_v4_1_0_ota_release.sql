-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.1.0+11) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.1.0+11` & Catalog `9768c01e`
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
  '4.1.0',
  11,
  'v4.1.0+11',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.1.0%2B11/terravein-v4.1.0-11-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.1.0%2B11/terravein-v4.1.0-11-universal.apk',
  'cb50ed7a8718d00e6d9d54c52da027fd9a2ce62189cf98a63710f4fa7f518ce7',
  '5ec0696792036481443f0e7cebb59e7bc9a647652ae84b1beb58133196c00f97',
  23562816,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.1.0%2B11/terravein-v4.1.0-11-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Command Deck AAA & 6 Teatros Ao Vivo O(1) (v4.1.0+11): nova Tela Inicial com 6 cenarios atmosfericos e gameplays 3D em tempo real que alternam em O(1) conforme o Soberano escolhido, vitrine 3D rotativa Zero-GC de 8 slots, atalhos 1-6/setas e Grade Espacial Uniforme O(1) deterministica.',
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
