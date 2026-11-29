import 'dart:js_interop';

@JS('window.location.reload')
external void _reloadWindow();

typedef DownloadProgressCallback = void Function(double progress, String stage);

Future<void> downloadVerifyAndInstallUpdate({
  required String downloadUrl,
  required String expectedSha256,
  required DownloadProgressCallback onProgress,
}) async {
  onProgress(0.5, 'Atualizando cache do navegador / PWA...');
  await Future<void>.delayed(const Duration(milliseconds: 350));
  onProgress(1.0, 'Recarregando nova versao...');
  _reloadWindow();
}
