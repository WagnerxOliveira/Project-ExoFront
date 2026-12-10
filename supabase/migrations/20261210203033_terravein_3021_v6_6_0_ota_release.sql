-- v6.6.0+44 OTA Release Manifest (verified GitHub Releases artifacts + SHA-256)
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
  '6.6.0',
  44,
  'v6.6.0+44',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.6.0%2B44/terravein-v6.6.0-44-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.6.0%2B44/terravein-v6.6.0-44-universal.apk',
  '9e25f06a50d757b20487776f4b97a1da480d78b9c1e5b9e8ef00f4d2d3f05e13',
  'f5d598eddfc2fd6652883d30bb4573b08cccb8c8bb33706308bd55132236c55f',
  52913913,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.6.0%2B44/terravein-v6.6.0-44-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'v6.6.0+44 — Seleção contínua por arraste com botão direito (RMB) em área vazia para tropas e Soberano, destravamento instantâneo da câmera [H] ao clicar LMB no vazio e projeção universal ultra-discreta adaptativa ao relevo (TacticalRangeDecalRenderer, zero linhas pontilhadas) para 100% das 60 construções dos 6 Soberanos.',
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
