-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.7.1+20) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.7.1+20` & Catalog `b1f361fa`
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
  '4.7.1',
  20,
  'v4.7.1+20',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.1%2B20/terravein-v4.7.1-20-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.1%2B20/terravein-v4.7.1-20-universal.apk',
  '53b9fd837cc9aa8de77f80a3823bd46df11595c5f979853e036722783e89b35e',
  '726245c1a450b2f3d36a3c26cafa7a943668beb895d761f69d49ccb4c50204cc',
  24402806,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.1%2B20/terravein-v4.7.1-20-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Refinamento 3D 360° & Lockstep de Krag''Mora v4.7.1+20: ordenacao Painter 3D exata por profundidade projetada (cannonWy) do Canhao Simbiotico Coracao de Gaia, cranio draconico marfim-fossil, elevacao balistica de alto angulo no Morteiro Vivo Carapaca-Tita, isolamento por instancia dos buffers Zero-GC de aura em SimulationWorld e cobertura mirror-match Lockstep de gaiaMonster.',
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
