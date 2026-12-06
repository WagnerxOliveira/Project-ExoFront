-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.3.2+15) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.3.2+15` & Catalog `212ebb38`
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
  '4.3.2',
  15,
  'v4.3.2+15',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.2%2B15/terravein-v4.3.2-15-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.2%2B15/terravein-v4.3.2-15-universal.apk',
  '87f14480007e2aea47d12cf5c6310ab65f76858102e856bc572acfdde2b9864e',
  '4e94b9f3ee7fb2c547c0572463697e1c3c01cb5debb34490eb9a740711dd1778',
  24491841,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.2%2B15/terravein-v4.3.2-15-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Refinamento AAA v4.3.2+15: chave posicional O(1) de 39 bits livre de colisoes em ChamferedHoloContainer, cache ui.Picture Zero-GC em ChamferedTacticalButton, Wordmark single-shaper com corona luminosa pura e zero FOIT, estacao 3D sem corte em 800x360, suporte total a TextScaler 2.0x, iconografia vetorial completa no Intro/HUD/OTA e gameplay 3D panoramico em 360 graus.',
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
