typedef DownloadProgressCallback = void Function(double progress, String stage);

Future<void> downloadVerifyAndInstallUpdate({
  required String downloadUrl,
  required String expectedSha256,
  required DownloadProgressCallback onProgress,
}) async {
  throw UnsupportedError('Platform installer not configured.');
}
