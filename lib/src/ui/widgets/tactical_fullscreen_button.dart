import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../services/screen_orientation_service.dart';
import '../../services/tactical_cursor_service.dart';

/// Reactive holographic Fullscreen toggle button (`Tela Cheia` / `Sair da Tela Cheia`).
/// Visible on Web browsers supporting the native Fullscreen API (`fullscreenEnabled`),
/// cleanly hidden on platforms without browser fullscreen (e.g. iOS Safari tab / native mobile).
class TacticalFullscreenButton extends StatelessWidget {
  final bool compact;
  final bool iconOnly;
  final Color? accentColor;

  const TacticalFullscreenButton({
    super.key = const Key('tactical_fullscreen_button'),
    this.compact = false,
    this.iconOnly = false,
    this.accentColor,
  });

  static bool get shouldShow =>
      ScreenOrientationService.instance.supportsFullscreen;

  @override
  Widget build(BuildContext context) {
    if (!shouldShow) return const SizedBox.shrink();

    final color = accentColor ?? AppConfig.cyanTactical;
    return ValueListenableBuilder<bool>(
      valueListenable: ScreenOrientationService.instance.isFullscreenNotifier,
      builder: (context, isFullscreen, _) {
        final tooltip = isFullscreen
            ? 'Sair da Tela Cheia (F11)'
            : 'Tela Cheia (F11)';
        final icon = isFullscreen
            ? Icons.fullscreen_exit_rounded
            : Icons.fullscreen_rounded;

        if (iconOnly) {
          return MouseRegion(
            onEnter: (_) => TacticalCursorService.instance
                .setCursor(TacticalCursorKind.pointer),
            onExit: (_) => TacticalCursorService.instance.resetToDefault(),
            child: Tooltip(
              message: tooltip,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    ScreenOrientationService.instance.toggleFullscreen(),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    icon,
                    size: compact ? 18 : 20,
                    color: isFullscreen ? AppConfig.amberCore : color,
                  ),
                ),
              ),
            ),
          );
        }

        return MouseRegion(
          onEnter: (_) => TacticalCursorService.instance
              .setCursor(TacticalCursorKind.pointer),
          onExit: (_) => TacticalCursorService.instance.resetToDefault(),
          child: Tooltip(
            message: tooltip,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => ScreenOrientationService.instance.toggleFullscreen(),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 11,
                  vertical: compact ? 4 : 6,
                ),
                decoration: BoxDecoration(
                  color: AppConfig.bgPanel.withValues(alpha: 0.80),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (isFullscreen ? AppConfig.amberCore : color)
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: compact ? 15 : 17,
                      color: isFullscreen ? AppConfig.amberCore : color,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 5),
                      Text(
                        isFullscreen ? 'SAIR TELA CHEIA' : 'TELA CHEIA',
                        style: AppConfig.uiStyle(
                          fontSize: 11.4,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppConfig.textPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
