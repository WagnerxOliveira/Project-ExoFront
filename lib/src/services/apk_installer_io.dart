import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

typedef DownloadProgressCallback = void Function(double progress, String stage);

bool _isTrustedUrl(String url) {
  return AppConfig.trustedDownloadPrefixes.any((prefix) => url.startsWith(prefix));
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
  final computedHash = sha256.convert(bytes).toString().toLowerCase();
  final cleanExpected = expectedSha256.trim().toLowerCase();

  if (cleanExpected.isNotEmpty && computedHash != cleanExpected) {
    await apkFile.delete();
    throw SecurityException(
      'Falha na verificacao SHA-256! O arquivo temporario foi removido por seguranca.\n'
      'Esperado: $cleanExpected\nCalculado: $computedHash',
    );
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
