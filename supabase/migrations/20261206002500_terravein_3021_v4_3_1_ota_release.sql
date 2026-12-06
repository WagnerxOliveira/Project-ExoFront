-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.3.1+14) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.3.1+14` & Catalog `212ebb38`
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
  '4.3.1',
  14,
  'v4.3.1+14',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.1%2B14/terravein-v4.3.1-14-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.1%2B14/terravein-v4.3.1-14-universal.apk',
  '4e1ec7370e5405e22742fb1c53f17fb64d8fdb4e86ce344d1acdaa74df9eee15',
  'b1b689316863db7786288138cbb5602509440fee76a0a1ba903b244db5b9fc17',
  24494385,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.1%2B14/terravein-v4.3.1-14-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Personagem 1 — Aurelio Vance & Ordem Noosferica Helioprisma + Console Soberano AAA (v4.3.1+14): ordenacao volumetrica Painter 3D em 360 graus nos 3 estados morfologicos de Aurelio Vance, Grifo Fotonico Aether-IX, Colosso Prisma-Tita, Interceptador Delta Helios-V, Engenheiro Lumen-4, Usina de Torres Gemeas e Obelisco Helio-Sentinela; vitrine 3D completa com 11 slots + 3 estados do Soberano; Codice 3D giratorio a 60-144 FPS; e blindagem anti-desync Lockstep de Sincronia Sinaptica + aura Sinapse Iluminada Zero-GC sem truncamento.',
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
