import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

typedef DownloadProgressCallback = void Function(double progress, String stage);

final RegExp _sha256HexPattern = RegExp(r'^[a-f0-9]{64}$');

bool _isTrustedUrl(String url) {
  return AppConfig.trustedDownloadPrefixes.any((prefix) => url.startsWith(prefix));
}

/// Fail-closed Zero-Trust cryptographic verification for OTA mobile binaries.
/// Throws [SecurityException] if [expectedSha256] is empty, not a 64-character
/// lowercase hexadecimal SHA-256 digest, or does not match `sha256(bytes)`.
void verifyApkSha256OrThrow(List<int> bytes, String expectedSha256) {
  final cleanExpected = expectedSha256.trim().toLowerCase();
  if (!_sha256HexPattern.hasMatch(cleanExpected)) {
    throw const SecurityException(
      'Manifesto de atualizacao rejeitado: hash SHA-256 de 64 caracteres ausente ou invalido.',
    );
  }
  final computedHash = sha256.convert(bytes).toString().toLowerCase();
  if (computedHash != cleanExpected) {
    throw SecurityException(
      'Falha na verificacao SHA-256! O arquivo temporario foi removido por seguranca.\n'
      'Esperado: $cleanExpected\nCalculado: $computedHash',
    );
  }
}

Future<void> downloadVerifyAndInstallUpdate({
  required String downloadUrl,
  required String expectedSha256,
  required DownloadProgressCallback onProgress,
}) async {
  if (!_isTrustedUrl(downloadUrl)) {
    throw const SecurityException(
      'URL de atualizacao bloqueada pela politica Zero-Trust de dominio.',
    );
  }

  // On iOS or Desktop, open the official GitHub Releases page safely
  if (!Platform.isAndroid) {
    final uri = Uri.parse(AppConfig.githubReleasesUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    return;
  }

  final cleanExpected = expectedSha256.trim().toLowerCase();
  if (!_sha256HexPattern.hasMatch(cleanExpected)) {
    throw const SecurityException(
      'Atualizacao bloqueada: manifesto sem assinatura SHA-256 valida de 64 caracteres.',
    );
  }

  final tempDir = await getTemporaryDirectory();
  final apkFile = File('${tempDir.path}/exofront_verified_update.apk');
  if (await apkFile.exists()) {
    await apkFile.delete();
  }

  onProgress(0.02, 'Baixando pacote assinado via HTTPS...');
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 5),
      followRedirects: true,
    ),
  );

  await dio.download(
    downloadUrl,
    apkFile.path,
    onReceiveProgress: (received, total) {
      if (total > 0) {
        onProgress((received / total).clamp(0.0, 0.92), 'Baixando pacote APK...');
      }
    },
  );

  onProgress(0.95, 'Verificando integridade criptografica SHA-256...');
  final bytes = await apkFile.readAsBytes();
  try {
    verifyApkSha256OrThrow(bytes, cleanExpected);
  } on SecurityException {
    if (await apkFile.exists()) {
      await apkFile.delete();
    }
    rethrow;
  }

  onProgress(1.0, 'Abrindo instalador nativo do Android...');
  final result = await OpenFilex.open(
    apkFile.path,
    type: 'application/vnd.android.package-archive',
  );
  if (result.type != ResultType.done) {
    throw SecurityException(
      'Nao foi possivel abrir o instalador (${result.message}). '
      'Verifique a permissao de instalar apps desta fonte.',
    );
  }
}

class SecurityException implements Exception {
  final String message;
  const SecurityException(this.message);

  @override
  String toString() => message;
}
