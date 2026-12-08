-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.5.0+32) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.5.0+32 & Catalog cee1f8ec
--   ARM64 APK     : 077577ed20cff308d09aa74d6061a088cd2160be12d0166b8bde5f92219d82d0 (36660769 bytes)
--   Universal APK : 9796ce581e37dab2b6e3d4617f1c9fd6cf9dfbc06f26016dd0690e4566deb6bc (74943623 bytes)
--   Unsigned IPA  : 9d8c21af575f9229059c95d5cb3128c482b403ffee17a0782b5b001890391bf4 (26055555 bytes)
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
  '5.5.0',
  32,
  'v5.5.0+32',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.5.0%2B32/terravein-v5.5.0-32-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.5.0%2B32/terravein-v5.5.0-32-universal.apk',
  '077577ed20cff308d09aa74d6061a088cd2160be12d0166b8bde5f92219d82d0',
  '9796ce581e37dab2b6e3d4617f1c9fd6cf9dfbc06f26016dd0690e4566deb6bc',
  36660769,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.5.0%2B32/terravein-v5.5.0-32-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.5.0+32: Inversao ergonomica vertical do Console Tatico ([A] Atacar, [S] Parar, [B] Construir, [1..6] e 6 quadradinhos vivos das tropas no topo do retangulo), Escudo O(1) anti-edge-scroll sobre o HUD, controles fluidos de teclado (Setas para camera, 1..6 producao direta, Q poder do Soberano, W/E/R poderes das tropas, H e Tab com flash tatil Zero-GC), desenhos e animacoes HD exclusivas das tropas nos 6 quadradinhos e na camara holografica com bussola N-E-S-W, capsulas esculpidas ATK/DMG, ARMOR e RANGE, e 12 vozes reais de estudio com alternancia Round-Robin O(1) no Menu Inicial e nas trocas Soberano <-> Tropa.',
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
