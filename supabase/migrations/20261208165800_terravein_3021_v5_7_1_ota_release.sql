-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.7.1+35) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.7.1+35 & Catalog fa0f5136 (125 objects)
--   ARM64 APK     : 5bd40a76753dfbba8bde9d110eccad499c9b01ab27247ed88585cc60d6b61fd3 (37189913 bytes)
--   Universal APK : 0f9cb884fdc407ded2e92feb8b442f0693aa98960e17ac54423bfe00d2dcf3b9 (76144507 bytes)
--   Unsigned IPA  : a55178a4c16de4afdafe7c7e8bd6889ada4ddd897c7ae75e40dacf512cc06d4c (26440246 bytes)
-- =============================================================================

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
  '5.7.1',
  35,
  'v5.7.1+35',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.7.1%2B35/terravein-v5.7.1-35-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.7.1%2B35/terravein-v5.7.1-35-universal.apk',
  '5bd40a76753dfbba8bde9d110eccad499c9b01ab27247ed88585cc60d6b61fd3',
  '0f9cb884fdc407ded2e92feb8b442f0693aa98960e17ac54423bfe00d2dcf3b9',
  37189913,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.7.1%2B35/terravein-v5.7.1-35-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Hotfix v5.7.1+35: Correcao cirurgica do cache imutavel antigo no navegador (Vercel Cache-Control must-revalidate + cache-buster automatico ?v=5.7.1-35 garantindo catalogo de 125 entidades e novas texturas PBR na primeira carga), blindagem tryById no Menu Inicial contra catalogos legados e ErrorWidget tatico personalizado.',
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
