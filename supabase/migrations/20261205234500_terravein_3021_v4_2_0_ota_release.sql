-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.2.0+12) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.2.0+12` & Catalog `212ebb38`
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
  '4.2.0',
  12,
  'v4.2.0+12',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.2.0%2B12/terravein-v4.2.0-12-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.2.0%2B12/terravein-v4.2.0-12-universal.apk',
  'b5c6853321c1d61ea5da4752b208cf42559dab5d91864d94bdbf5176e50f89c0',
  '87a08f1583a8d06223a812d59f125cc01012e5221b3cf43b07e71844c2cdc6b0',
  23562996,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.2.0%2B12/terravein-v4.2.0-12-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Personagem 1 — Aurelio Vance & Ordem Noosferica Helioprisma (v4.2.0+12): escultura 3D volumetrica exclusiva Zero-GC O(1) do Arconte Neuro-Solar (solo com Coroa Noosferica 3D, montado no Grifo Fotonico Aether-IX de 4 asas e empunhando a Lanca Orbital Alvorada-Omega), 10 entidades 3D dedicadas de solarHuman, passiva deterministica Sinapse Iluminada (+Mana/s e regeneracao luminosa de escudos em 1Hz), Convergencia Helioprisma escalonada por Cristais com Sincronia Sinaptica e voz tatica em pt-BR.',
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
