-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.1.0+39) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v6.1.0+39 & Catalog 6.0.0|c0c621d8 (149 objects)
--   ARM64 APK     : 2f88933210258f432c96b56b95df2024abba35ba49e39962c2c54fabab7df12b (47709194 bytes)
--   Universal APK : a40a39c6d1d2b589f32bb82674c440eeb8019fb45d47fb86790ede8954694add (87138924 bytes)
--   Unsigned IPA  : 421aff91a1df80f6adacbbfa9491433ecbfa9df9cb8099a308ebb6ca57709640 (36823307 bytes)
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
  '6.1.0',
  39,
  'v6.1.0+39',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.1.0%2B39/terravein-v6.1.0-39-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.1.0%2B39/terravein-v6.1.0-39-universal.apk',
  '2f88933210258f432c96b56b95df2024abba35ba49e39962c2c54fabab7df12b',
  'a40a39c6d1d2b589f32bb82674c440eeb8019fb45d47fb86790ede8954694add',
  47709194,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.1.0%2B39/terravein-v6.1.0-39-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v6.1.0+39: Muralhas contiguas 1x1 sem vaos (adjacencia 0.92 celula, mascara O(1) em 8 direcoes, conectores 3D sem costura e pincel continuo por arraste Bresenham), mecanica momentanea Hold-[B] (segure B no teclado para abrir a matriz, clique de mouse em Construir (B) inerte no desktop e auto-fechamento imediato ao escolher construcao), nova Matriz Holografica AAA em 6 setores simetricos (zero corte e zero orfaos) e remodelagem 3D PBR no Blender 3.6.23 de todos os 18 Quarteis, Fabricas e Hangares (36 frames Idle/Active RGBA).',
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
