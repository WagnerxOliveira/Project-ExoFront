import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'apk_installer.dart';

class ReleaseManifest {
  final String version;
  final int buildNumber;
  final String tagName;
  final String apkDownloadUrl;
  final String sha256Checksum;
  final int apkSizeBytes;
  final String releaseNotesPt;
  final int minSupportedBuild;
  final bool isCritical;

  const ReleaseManifest({
    required this.version,
    required this.buildNumber,
    required this.tagName,
    required this.apkDownloadUrl,
    required this.sha256Checksum,
    required this.apkSizeBytes,
    required this.releaseNotesPt,
    required this.minSupportedBuild,
    required this.isCritical,
  });

  String get formattedSizeMb =>
      (apkSizeBytes / (1024 * 1024)).toStringAsFixed(1);
}

enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  updating,
  error,
}

class UpdateStatusSnapshot {
  final UpdatePhase phase;
  final String installedVersion;
  final int installedBuild;
  final ReleaseManifest? latestRelease;
  final double downloadProgress;
  final String statusMessage;

  const UpdateStatusSnapshot({
    this.phase = UpdatePhase.idle,
    this.installedVersion = AppConfig.currentVersion,
    this.installedBuild = AppConfig.currentBuildNumber,
    this.latestRelease,
    this.downloadProgress = 0.0,
    this.statusMessage = '',
  });

  bool get hasUpdate =>
      latestRelease != null && latestRelease!.buildNumber > installedBuild;

  UpdateStatusSnapshot copyWith({
    UpdatePhase? phase,
    String? installedVersion,
    int? installedBuild,
    ReleaseManifest? latestRelease,
    double? downloadProgress,
    String? statusMessage,
  }) {
    return UpdateStatusSnapshot(
      phase: phase ?? this.phase,
      installedVersion: installedVersion ?? this.installedVersion,
      installedBuild: installedBuild ?? this.installedBuild,
      latestRelease: latestRelease ?? this.latestRelease,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class UpdateController extends ValueNotifier<UpdateStatusSnapshot> {
  UpdateController() : super(const UpdateStatusSnapshot());

  Future<void> checkForUpdates() async {
    value = value.copyWith(
      phase: UpdatePhase.checking,
      statusMessage: 'Consultando manifesto oficial...',
    );

    String currentVersion = AppConfig.currentVersion;
    int currentBuild = AppConfig.currentBuildNumber;
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) currentVersion = info.version;
      final parsedBuild = int.tryParse(info.buildNumber);
      if (parsedBuild != null && parsedBuild > 0) currentBuild = parsedBuild;
    } catch (_) {
      // Keep compile-time fallback version
    }

    ReleaseManifest? remote = await _fetchFromSupabase();
    remote ??= await _fetchFromGithubFallback();

    if (remote == null) {
      value = value.copyWith(
        phase: UpdatePhase.upToDate,
        installedVersion: currentVersion,
        installedBuild: currentBuild,
        statusMessage: 'Versao atual verificada.',
      );
      return;
    }

    final isNewer = remote.buildNumber > currentBuild ||
        _compareSemver(remote.version, currentVersion) > 0;

    value = value.copyWith(
      phase: isNewer ? UpdatePhase.available : UpdatePhase.upToDate,
      installedVersion: currentVersion,
      installedBuild: currentBuild,
      latestRelease: remote,
      statusMessage: isNewer
          ? 'Nova versao v${remote.version} disponivel!'
          : 'Voce ja esta na versao mais recente (v$currentVersion).',
    );
  }

  Future<ReleaseManifest?> _fetchFromSupabase() async {
    try {
      final row = await Supabase.instance.client
          .from('app_releases')
          .select()
          .order('build_number', ascending: false)
          .limit(1)
          .maybeSingle();
      if (row == null) return null;
      return ReleaseManifest(
        version: row['version'] as String,
        buildNumber: row['build_number'] as int,
        tagName: row['tag_name'] as String,
        apkDownloadUrl: (row['apk_arm64_url'] as String?) ??
            (row['apk_universal_url'] as String),
        sha256Checksum: (row['sha256_arm64'] as String?) ??
            (row['sha256_universal'] as String),
        apkSizeBytes: (row['apk_size_bytes'] as num).toInt(),
        releaseNotesPt: row['release_notes_pt'] as String,
        minSupportedBuild: (row['min_supported_build'] as int?) ?? 1,
        isCritical: (row['is_critical'] as bool?) ?? false,
      );
    } on Object {
      return null;
    }
  }

  Future<ReleaseManifest?> _fetchFromGithubFallback() async {
    try {
      final dio = Dio(
        BaseOptions(connectTimeout: const Duration(seconds: 10)),
      );
      final resp = await dio.get<Map<String, dynamic>>(
        AppConfig.githubLatestApiUrl,
      );
      final data = resp.data;
      if (data == null) return null;

      final tagName = (data['tag_name'] as String? ?? '').trim();
      final cleanVer = tagName.startsWith('v') ? tagName.substring(1) : tagName;
      final parts = cleanVer.split('+');
      final semver = parts.first;
      final buildNum = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1;

      final assets = (data['assets'] as List<dynamic>? ?? const []);
      Map<String, dynamic>? apkAsset;
      for (final item in assets) {
        final map = item as Map<String, dynamic>;
        final name = (map['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkAsset = map;
          if (name.contains('arm64')) break;
        }
      }
      if (apkAsset == null) return null;

      return ReleaseManifest(
        version: semver,
        buildNumber: buildNum,
        tagName: tagName,
        apkDownloadUrl: apkAsset['browser_download_url'] as String,
        sha256Checksum: '',
        apkSizeBytes: (apkAsset['size'] as num?)?.toInt() ?? 24000000,
        releaseNotesPt:
            (data['body'] as String?) ?? 'Melhorias taticas e de estabilidade.',
        minSupportedBuild: 1,
        isCritical: false,
      );
    } on Object {
      return null;
    }
  }

  Future<void> triggerOneTapUpdate() async {
    final release = value.latestRelease;
    if (release == null) return;

    value = value.copyWith(
      phase: UpdatePhase.updating,
      downloadProgress: 0.01,
      statusMessage: kIsWeb
          ? 'Preparando atualizacao instantanea Web...'
          : 'Iniciando download seguro...',
    );

    try {
      await downloadVerifyAndInstallUpdate(
        downloadUrl: release.apkDownloadUrl,
        expectedSha256: release.sha256Checksum,
        onProgress: (progress, stage) {
          value = value.copyWith(
            phase: UpdatePhase.updating,
            downloadProgress: progress,
            statusMessage: stage,
          );
        },
      );
      value = value.copyWith(
        phase: UpdatePhase.available,
        downloadProgress: 1.0,
        statusMessage: 'Instalador acionado com sucesso.',
      );
    } catch (err) {
      value = value.copyWith(
        phase: UpdatePhase.error,
        statusMessage: err.toString(),
      );
    }
  }

  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
