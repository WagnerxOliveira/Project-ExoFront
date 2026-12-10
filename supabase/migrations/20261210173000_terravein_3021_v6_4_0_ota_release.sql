-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.4.0+42) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v6.4.0+42 & Catalog 6.4.0|96a3dac7 (149 objects)
--   ARM64 APK     : fe5605af52510508a71b345f781a4fa9e2d0630f3b96d9475fd25ac4ae6d64e1 (51148042 bytes)
--   Universal APK : 908b727633af4a2eeb2bf343556fde2d7b894c59cff6c346d8c2812f08034a91 (91413356 bytes)
--   Unsigned IPA  : 7eaade2a224e8dcf10bdc96af3ce3ed35edb8157610638fbbd434dc229f03eca (40083824 bytes)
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
  '6.4.0',
  42,
  'v6.4.0+42',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.4.0%2B42/terravein-v6.4.0-42-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.4.0%2B42/terravein-v6.4.0-42-universal.apk',
  'fe5605af52510508a71b345f781a4fa9e2d0630f3b96d9475fd25ac4ae6d64e1',
  '908b727633af4a2eeb2bf343556fde2d7b894c59cff6c346d8c2812f08034a91',
  51148042,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.4.0%2B42/terravein-v6.4.0-42-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v6.4.0+42 (Catalogo 6.4.0 | #96a3dac7 | 149 objetos): 2 Montanhas Taticas 3D navegaveis e construiveis no Blender 3.6.23 (rampeamento suave, platos 12x8 e +2.2 visao High Ground), Fendas Geologicas 3D substituindo linhas coloridas em lote Zero-GC, 3+3 Bosques de Mato Alto Florido com furtividade mutua e icone de olho esmeralda, 18 estruturas 3D (6 Cristais defensivos com disparos unicos + reticulo holografico isométrico, 6 Cidadelas e 6 Torres 360 graus com alcance estendido 11.8-12.6 e inspecao LMB de alcance), crateras permanentes [Q] com risco residual 1 Hz e VFX celestiais de 2.4s, placares aereos Orbitron/Rajdhani, numeros de dano flutuantes Zero-GC e Dossie Pos-Partida Split-Screen com Ver Graficos interativo.',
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
