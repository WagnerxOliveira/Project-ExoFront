-- v6.9.0+47 OTA Release Manifest (verified GitHub Releases artifacts + SHA-256)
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
  '6.9.0',
  47,
  'v6.9.0+47',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.9.0%2B47/terravein-v6.9.0-47-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.9.0%2B47/terravein-v6.9.0-47-universal.apk',
  'b8c116248c04b7f4f32a252820d75117b960fdf248b621e770b0a75d9bcdc823',
  '100fb938b1d67916131397bc19b3d57eeced4cceee1404cf1f19059be5248fee',
  57921050,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.9.0%2B47/terravein-v6.9.0-47-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'v6.9.0+47 — Seleção contínua em grupo por retângulo azul claro com botão direito (RMB Marquee Box para tropas e Soberano sem ordem de movimento durante o arraste), acionamento unificado do Poder Especial [Q] de Aurélio Vance (tecla Q com o Soberano selecionado + botão dourado do HUD), 4 áudios reais masterizados acoplados a LUTs RMS 64-bin e 3 folhas Blender 3.6.23 EEVEE PBR com 4 tempestades elétricas, abertura lenta da cratera em 8 estágios e riscos permanentes com raios sub-crustais.',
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
