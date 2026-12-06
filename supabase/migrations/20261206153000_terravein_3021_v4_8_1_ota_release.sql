-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.8.1+24) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v4.8.1+24 & Catalog b1f361fa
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
  '4.8.1',
  24,
  'v4.8.1+24',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.8.1%2B24/terravein-v4.8.1-24-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.8.1%2B24/terravein-v4.8.1-24-universal.apk',
  'ca6722ee5a41bdf431c6a3dbf5944b047e7fc88a20f7901cb3ce0c8dec6eedce',
  'd8445bd10e0b13ac74d9087580811a7022a2c15eb2ea5263efd9827b8523b720',
  24927090,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.8.1%2B24/terravein-v4.8.1-24-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v4.8.1+24: estabilizacao da suite de testes do nucleo deterministico (warm-up de JIT no teste forSovereignShowcase) sem alteracao de simulacao, catalogo (b1f361fa) ou stateHashHex. Mantem a Modelagem 3D 1:1, esqueletos articulados em Programacao Dinamica O(1) e dossies enciclopedicos de AXIOM-0 e dos 6 Soberanos da v4.8.0+23.',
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
