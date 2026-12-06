-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.5.0+17) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.5.0+17` & Catalog `b1f361fa`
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
  '4.5.0',
  17,
  'v4.5.0+17',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.5.0%2B17/terravein-v4.5.0-17-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.5.0%2B17/terravein-v4.5.0-17-universal.apk',
  'ac481be243269634f103c57b9fe59264556528533b38c2c83372b4368b65b98f',
  '7f74950744d7560f021aff0cda3dbb2cc9a4431ac722d91469e794d578fdbb3f',
  24623509,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.5.0%2B17/terravein-v4.5.0-17-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Personagem 5 Completo v4.5.0+17 — Krag''Mora & Prole Senciente de Gaia-Feral: 11 esculturas isometricas volumetricas 3D 360 graus (Painter''s Algorithm Zero-GC), 3 estados morfologicos de Krag''Mora (Solo, montado no Behemoth Escama-Trovao terrestre e fundido ao Canhao Simbiotico Coracao de Gaia), passiva Ressonancia da Mae Feral (+2 Mana/s por Cristal + Florescimento Selvagem +15 HP/s e +6 escudo/s), poder Erupcao Bio-Tectonica com Instinto Alfa, entorpecimento Lockstep-safe e sifao de biomassa, além de Nyx-Phage completa.',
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
