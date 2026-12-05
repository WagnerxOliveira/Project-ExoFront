import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

class AppConfig {
  static const String appName = 'TERRAVEIN: SOVEREIGNS OF 3021';
  static const String appShortTitle = 'TERRAVEIN 3021';
  static const String appSubtitle =
      'Crônicas da Terra Pós-Singularidade • 6 Soberanos Jogáveis';
  static const String currentVersion = '4.2.0';
  static const int currentBuildNumber = 12;
  static const String webPlayUrl = 'https://project-exofront.vercel.app';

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

  // Official TERRAVEIN 3021 Design System Palette
  static const Color bgVoid = Color(0xFF060D16);
  static const Color bgPanel = Color(0xFF0B1726);
  static const Color bgCard = Color(0xFF112338);
  static const Color cyanTactical = Color(0xFF00E5FF);
  static const Color amberCore = Color(0xFFFACC15);
  static const Color synapseCrimson = Color(0xFFFF3D71);
  static const Color emeraldOk = Color(0xFF10B981);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);

  static Color factionPrimaryColor(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => const Color(0xFF00E5FF),
      FactionId.axiomMachine => const Color(0xFF38BDF8),
      FactionId.chromeCyborg => const Color(0xFFFF3D71),
      FactionId.astralAlien => const Color(0xFFA855F7),
      FactionId.gaiaMonster => const Color(0xFF10B981),
      FactionId.phageVirus => const Color(0xFFEC4899),
      FactionId.neutral => const Color(0xFF10B981),
    };
  }

  static Color factionAccentColor(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => const Color(0xFFFACC15),
      FactionId.axiomMachine => const Color(0xFFE2E8F0),
      FactionId.chromeCyborg => const Color(0xFFFB923C),
      FactionId.astralAlien => const Color(0xFF22D3EE),
      FactionId.gaiaMonster => const Color(0xFF84CC16),
      FactionId.phageVirus => const Color(0xFF14B8A6),
      FactionId.neutral => const Color(0xFF00E5FF),
    };
  }

  static IconData factionIcon(FactionId faction) {
    return switch (faction) {
      FactionId.solarHuman => Icons.wb_sunny_rounded,
      FactionId.axiomMachine => Icons.memory_rounded,
      FactionId.chromeCyborg => Icons.bolt_rounded,
      FactionId.astralAlien => Icons.auto_awesome_rounded,
      FactionId.gaiaMonster => Icons.pets_rounded,
      FactionId.phageVirus => Icons.coronavirus_rounded,
      FactionId.neutral => Icons.public_rounded,
    };
  }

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
          side: BorderSide(color: cyanTactical.withValues(alpha: 0.24)),
        ),
      ),
    );
  }
}
