-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.6.0+33) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.6.0+33 & Catalog 394b9955 (119 objects)
--   ARM64 APK     : 5feb792465031898d0864bb455bef20e98029bf8e375f041da1f0f7dac9dce71 (36730841 bytes)
--   Universal APK : e56dea80ab7722191bec1e206f2592b90a9b60ed3edf3e2d96f6c63798f7a838 (75275839 bytes)
--   Unsigned IPA  : d1f77789d4c91c30ac434ed93844a2055e530ed9845e0839fac16529a19d3145 (26107273 bytes)
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('4.4.0', 'b1f361fa', 83, true),
  ('5.1.0', 'cee1f8ec', 83, true),
  ('5.6.0', '394b9955', 119, true)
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
  '5.6.0',
  33,
  'v5.6.0+33',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.6.0%2B33/terravein-v5.6.0-33-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.6.0%2B33/terravein-v5.6.0-33-universal.apk',
  '5feb792465031898d0864bb455bef20e98029bf8e375f041da1f0f7dac9dce71',
  'e56dea80ab7722191bec1e206f2592b90a9b60ed3edf3e2d96f6c63798f7a838',
  36730841,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.6.0%2B33/terravein-v5.6.0-33-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.6.0+33: Fisica zero-tremor no contato entre tropas e Soberanos, circulos de selecao discretos, rodinhas e esteiras girando com rastros no chao que somem em 30s, crateras 2.5D PBR realistas por bioma (grama, terra e pedra), dano progressivo em 4 niveis de HP (fumaca, fogo e pecas faltando), explosao sonora em maquinas/tanks/cacas, sangue permanente com secagem/mudanca de cor (vermelho, verde, roxo claro, azul claro, astral) e pecas quebradas permanentes (AXIOM-0 sem sangue) inclusive dentro das crateras, tecla [B] global abrindo menu completo de construcoes e tropas, fila FIFO interativa com atalhos [1..6] ao selecionar construcoes produtoras, +18 novas construcoes geradoras (+3 por Soberano) + 18 novas tropas desbloqueadas por Cristais, poderes e 42+18 sons exclusivos por tropa, e aviso automatico de atualizacao no celular.',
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
