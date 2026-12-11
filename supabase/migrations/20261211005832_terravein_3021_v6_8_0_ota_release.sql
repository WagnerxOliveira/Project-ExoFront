-- v6.8.0+46 OTA Release Manifest (verified GitHub Releases artifacts + SHA-256)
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
  '6.8.0',
  46,
  'v6.8.0+46',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.8.0%2B46/terravein-v6.8.0-46-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.8.0%2B46/terravein-v6.8.0-46-universal.apk',
  '29637d13b7180f737e741eb9e9006c9e69003115232a6267b2c254c2126b39b2',
  'd3aa35292d3d5a6686dcf8baa9b6900ab031adaafce0fef254b8517a1b618329',
  55911556,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.8.0%2B46/terravein-v6.8.0-46-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'v6.8.0+46 — Cidadelas como Templos Soberanos únicos (1/1 MAX por partida, desbloqueados após o 1º Cristal com abertura expedicionária livre de soft-lock em todos os 6 Soberanos e IA), ajuste de estacionamento anti-drift em esquadrões pesados, e Motor de Áudio Espacial 2.5D psicoacústico adaptativo ao mega-mapa 512x336 com buffer de hotspots, filtro LPF e estéreo O(1) Zero-GC.',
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
