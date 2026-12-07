-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.4.0+31) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.4.0+31 & Catalog cee1f8ec
--   ARM64 APK     : d79cee5fec03ae3644e8a8d8eac8685378c885ac6864bd6af75848e95c72aae9 (35160753 bytes)
--   Universal APK : bde186bf053775ef01b1318b8131a568fdb0bd4e6cc3c6a01a0cec2d123c754c (73378071 bytes)
--   Unsigned IPA  : af5da63e40786befca338c07de8318acb5ee5e48c7cc01c80af633b679f6f079 (24618419 bytes)
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('4.4.0', 'b1f361fa', 83, true),
  ('5.1.0', 'cee1f8ec', 83, true)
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
  '5.4.0',
  31,
  'v5.4.0+31',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.4.0%2B31/terravein-v5.4.0-31-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.4.0%2B31/terravein-v5.4.0-31-universal.apk',
  'd79cee5fec03ae3644e8a8d8eac8685378c885ac6864bd6af75848e95c72aae9',
  'bde186bf053775ef01b1318b8131a568fdb0bd4e6cc3c6a01a0cec2d123c754c',
  35160753,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.4.0%2B31/terravein-v5.4.0-31-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.4.0+31: Minimapa reposicionado para o Centro Inferior Exato (Alignment.bottomCenter), novo Console Holografico Retangular Compacto (TacticalCommandDeckHud, maxWidth 980px), dois Retratos Vivos em Movimento a 60-144 FPS Zero-GC (Soberano permanente na Ala Esquerda + Tropa/Estrutura Holo-Lit 3D na Ala Direita com subgrupos TAB e grade de 6 mini-retratos do esquadrao) e Poderes/Habilidades Taticas Reais das Tropas disparados por Teclado (E, R, T) em Fix32 deterministico para todas as 6 faccoes e 6 categorias.',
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
