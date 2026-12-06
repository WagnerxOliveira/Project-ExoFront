-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.0.1+26) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.0.1+26 & Catalog b1f361fa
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
  '5.0.1',
  26,
  'v5.0.1+26',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.0.1%2B26/terravein-v5.0.1-26-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.0.1%2B26/terravein-v5.0.1-26-universal.apk',
  '247c876bda716eb164ff76ddb2c7a92eaa7709290603c2f880f1af6ce2b19691',
  '79116b2a599637b2608ed008b18116df6594b314c16c94bf14bfaeaff13a417b',
  33112958,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.0.1%2B26/terravein-v5.0.1-26-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Polimento v5.0.1+26: Recorte RGBA cirurgico sem retangulos escuros, bordas ou legendas residuais nos Atlas HD (Solar, Astral, Phage e Vale), Canion Hidrico 256x168 continuo sob todas as 3 pontes sem grama sobre o tabuleiro, textura ambiental do Vale integrada nos chunks 32x32, despacho por arquetipo real nos 6 rigs DP + acentos 3D (turretYaw e Tesseract 4D), corredor O(1) do Menu Principal e prioridade de construtores ociosos na IA.',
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
