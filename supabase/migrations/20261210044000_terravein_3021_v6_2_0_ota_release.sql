-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.2.0+40) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v6.2.0+40 & Catalog 6.0.0|c0c621d8 (149 objects)
--   ARM64 APK     : 98d466369e15ff9abc57e55847729435497fcdd983248128f62e634052d1c667 (49170674 bytes)
--   Universal APK : cd6912888e5cf2eb415384360eda47787eedb44ac14a8c4f7c7582db0b342fe8 (88993624 bytes)
--   Unsigned IPA  : 17574aee9b2e281313921ae387f267b553e9a93554f177f0d2d8a1db6536cce2 (38155784 bytes)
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
  '6.2.0',
  40,
  'v6.2.0+40',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.2.0%2B40/terravein-v6.2.0-40-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.2.0%2B40/terravein-v6.2.0-40-universal.apk',
  '98d466369e15ff9abc57e55847729435497fcdd983248128f62e634052d1c667',
  'cd6912888e5cf2eb415384360eda47787eedb44ac14a8c4f7c7582db0b342fe8',
  49170674,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.2.0%2B40/terravein-v6.2.0-40-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v6.2.0+40: Escalonamento estrategico ate 99 tropas (fila FIFO 98+1=99, Shift+Clique +-5, teto inicial 20 expandindo via Cidadelas/Usinas/Produtores/Cristais e manutencao de Mana em 3 faixas 100%/85%/70%), relogio analogico circular discreto em tempo real no canto superior direito (1 Hz isolado), selecao pura por clique esquerdo + Hold-[B] estritamente contextual e cooperativo (multi-construtores + Soberano com aceleracao de forja ate +60%) e correcao definitiva do travamento de selecao apos cancelar construcao, SFX masterizados em -14 LUFS para Aurelio Vance (mac_solar e impacto do Obelisco MK-V), missil balistico teleguiado 3D (44 ticks) e explosao volumetrica 4-estagios Helionova-Omega modelados no Blender 3.6.23, correcao do audio travado ao fim da partida e novo Dossie Pos-Partida AAA com telemetria completa e download de replay .terravein.json.',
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
