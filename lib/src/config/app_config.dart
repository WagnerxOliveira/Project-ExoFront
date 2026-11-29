import 'package:flutter/material.dart';

class AppConfig {
  static const String appName = 'Project ExoFront';
  static const String currentVersion = '1.1.0';
  static const int currentBuildNumber = 3;

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://zqwlnfrfaiiultejsoxp.supabase.co',
  );

  /// Public publishable key (maps to Postgres `anon` role and strictly obeys RLS).
  /// Never embed secret / service_role keys in client code.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_Sw9YODNnCTE9I0bZquD-6w_kJS5jdly',
  );

  static const String githubRepoSlug = 'WagnerxOliveira/Project-ExoFront';
  static const String githubRepoUrl =
      'https://github.com/WagnerxOliveira/Project-ExoFront';
  static const String githubReleasesUrl =
      'https://github.com/WagnerxOliveira/Project-ExoFront/releases';
  static const String githubLatestApiUrl =
      'https://api.github.com/repos/WagnerxOliveira/Project-ExoFront/releases/latest';
  static const String mobileInstallGuideUrl =
      'https://github.com/WagnerxOliveira/Project-ExoFront/blob/master/docs/MOBILE_INSTALL_AND_UPDATES.md';

  // Allowed trusted download prefixes for OTA security validation
  static const List<String> trustedDownloadPrefixes = <String>[
    'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/',
    'https://objects.githubusercontent.com/',
  ];

  // Official Exo-Vanguard Design System Colors
  static const Color bgVoid = Color(0xFF070B14);
  static const Color bgPanel = Color(0xFF0D1729);
  static const Color bgCard = Color(0xFF13223B);
  static const Color cyanTactical = Color(0xFF00E5FF);
  static const Color amberCore = Color(0xFFFFB800);
  static const Color synapseCrimson = Color(0xFFFF3D71);
  static const Color emeraldOk = Color(0xFF10B981);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);

  static ThemeData buildTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bgVoid,
      colorScheme: const ColorScheme.dark(
        primary: cyanTactical,
        secondary: amberCore,
        surface: bgPanel,
        error: synapseCrimson,
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: cyanTactical.withValues(alpha: 0.22)),
        ),
      ),
    );
  }
}
