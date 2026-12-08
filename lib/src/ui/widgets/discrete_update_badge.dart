import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../services/update_service.dart';
import 'terravein_icons.dart';

/// Subtle, non-intrusive update badge placed in the corner of the Main Menu.
/// Never interrupts an active RTS match.
class DiscreteUpdateBadge extends StatefulWidget {
  final UpdateController controller;
  final bool compact;

  const DiscreteUpdateBadge({
    super.key,
    required this.controller,
    this.compact = false,
  });

  /// Opens the verified 1-tap SHA-256 OTA update bottom sheet (used both by user tap
  /// and automatically on mobile startup/resume when a newer release is published).
  static Future<void> showUpdateDrawer(
    BuildContext context,
    UpdateController controller,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppConfig.bgPanel,
      constraints: BoxConstraints(
        maxWidth: 640,
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _TacticalUpdateDrawer(controller: controller),
    );
  }

  @override
  State<DiscreteUpdateBadge> createState() => _DiscreteUpdateBadgeState();
}

class _DiscreteUpdateBadgeState extends State<DiscreteUpdateBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  int _pulseCount = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _pulseController.reverse();
        } else if (status == AnimationStatus.dismissed) {
          _pulseCount++;
          // Settle calmly after 3 subtle pulses so it never distracts the player
          if (_pulseCount < 3) {
            _pulseController.forward();
          }
        }
      });
    _pulseController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _openUpdateDrawer(BuildContext context) {
    DiscreteUpdateBadge.showUpdateDrawer(context, widget.controller);
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    return ValueListenableBuilder<UpdateStatusSnapshot>(
      valueListenable: widget.controller,
      builder: (context, state, _) {
        final hasUpdate = state.hasUpdate;
        final accent =
            hasUpdate ? AppConfig.amberCore : AppConfig.cyanTactical;

        return AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final glow =
                hasUpdate ? (0.25 + _pulseController.value * 0.45) : 0.16;
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _openUpdateDrawer(context),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 12,
                  vertical: compact ? 4 : 6,
                ),
                decoration: BoxDecoration(
                  color: AppConfig.bgCard.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: accent.withValues(alpha: hasUpdate ? 0.85 : 0.35),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: glow),
                      blurRadius: hasUpdate ? 12 : 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TerraVeinIcon(
                      kind: hasUpdate
                          ? TerraVeinIconKind.mobileDownload
                          : TerraVeinIconKind.connectSovereign,
                      size: compact ? 13 : 14.5,
                      color: accent,
                    ),
                    SizedBox(width: compact ? 4.5 : 6),
                    Text(
                      hasUpdate
                          ? 'Atualizar v${state.latestRelease!.version}'
                          : 'v${state.installedVersion}+${state.installedBuild}',
                      style: AppConfig.monoStyle(
                        fontSize: compact ? 9.8 : 11.2,
                        fontWeight:
                            hasUpdate ? FontWeight.w700 : FontWeight.w500,
                        color: hasUpdate ? accent : AppConfig.textMuted,
                        letterSpacing: compact ? 0.32 : 0.45,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TacticalUpdateDrawer extends StatelessWidget {
  final UpdateController controller;

  const _TacticalUpdateDrawer({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        child: ValueListenableBuilder<UpdateStatusSnapshot>(
          valueListenable: controller,
          builder: (context, state, _) {
            final release = state.latestRelease;
            final hasUpdate = state.hasUpdate;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const TacticalIconBox(
                      kind: TerraVeinIconKind.mobileDownload,
                      color: AppConfig.cyanTactical,
                      boxSize: 28,
                      iconSize: 15,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hasUpdate
                            ? 'Nova Atualização Oficial Disponível'
                            : 'Central de Versão & Download Mobile',
                        style: AppConfig.displayStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.85,
                          color: AppConfig.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: state.phase == UpdatePhase.checking
                          ? null
                          : controller.checkForUpdates,
                      icon: const TerraVeinIcon(
                        kind: TerraVeinIconKind.resetClimax,
                        size: 15,
                        color: AppConfig.cyanTactical,
                      ),
                      label: const Text('Verificar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Instalada: v${state.installedVersion} (Build ${state.installedBuild})'
                  '${release != null ? '  •  Remota: v${release.version} (Build ${release.buildNumber})' : ''}',
                  style: AppConfig.monoStyle(
                    fontSize: 11.4,
                    color: AppConfig.textMuted,
                  ),
                ),
                if (release != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConfig.bgVoid,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppConfig.cyanTactical.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Novidades (${release.tagName} • ~${release.formattedSizeMb} MB):',
                          style: AppConfig.uiStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: AppConfig.amberCore,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          release.releaseNotesPt,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: AppConfig.uiStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            height: 1.42,
                            color: AppConfig.textPrimary,
                          ),
                        ),
                        if (release.sha256Checksum.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            release.sha256Checksum.length >= 28
                                ? 'SHA-256: ${release.sha256Checksum.substring(0, 16)}...${release.sha256Checksum.substring(release.sha256Checksum.length - 12)}'
                                : 'SHA-256: ${release.sha256Checksum}',
                            style: AppConfig.monoStyle(
                              fontSize: 10.8,
                              color: AppConfig.emeraldOk,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (state.phase == UpdatePhase.updating) ...[
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: state.downloadProgress,
                    backgroundColor: AppConfig.bgVoid,
                    color: AppConfig.cyanTactical,
                  ),
                ],
                if (state.statusMessage.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.statusMessage,
                    style: AppConfig.uiStyle(
                      fontSize: 12.8,
                      color: state.phase == UpdatePhase.error
                          ? AppConfig.synapseCrimson
                          : AppConfig.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (hasUpdate)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppConfig.amberCore,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: state.phase == UpdatePhase.updating
                            ? null
                            : controller.triggerOneTapUpdate,
                        icon: const TerraVeinIcon(
                          kind: TerraVeinIconKind.mobileDownload,
                          size: 16,
                          color: Colors.black,
                        ),
                        label: Text(
                          kIsWeb
                              ? 'Aplicar Nova Versão Web'
                              : 'Baixar e Atualizar no Celular',
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(AppConfig.githubReleasesUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const TerraVeinIcon(
                        kind: TerraVeinIconKind.mobileDownload,
                        size: 15,
                        color: AppConfig.cyanTactical,
                      ),
                      label: const Text('GitHub Releases (APK)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(AppConfig.mobileInstallGuideUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const TerraVeinIcon(
                        kind: TerraVeinIconKind.chronicles3021,
                        size: 15,
                        color: AppConfig.cyanTactical,
                      ),
                      label: const Text('Tutorial de Instalação'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
