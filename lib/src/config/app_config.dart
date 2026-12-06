import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

class AppConfig {
  static const String appName = 'TERRAVEIN: SOVEREIGNS OF 3021';
  static const String appShortTitle = 'TERRAVEIN 3021';
  static const String appSubtitle =
      'Crônicas da Terra Pós-Singularidade • 6 Soberanos Jogáveis';
  static const String currentVersion = '4.6.0';
  static const int currentBuildNumber = 18;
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

  // Offline Bundled Sci-Fi Typography Tokens (OFL — Zero Network Latency, Zero FOUT)
  static const String fontDisplay = 'Orbitron';
  static const String fontUi = 'Rajdhani';
  static const String fontMono = 'JetBrainsMono';
  static const List<String> fontFallbacks = <String>[fontMono];

  static TextStyle displayStyle({
    double fontSize = 20.0,
    FontWeight fontWeight = FontWeight.w900,
    double letterSpacing = 1.8,
    double height = 1.35,
    Color color = textPrimary,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: fontDisplay,
      fontFamilyFallback: fontFallbacks,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
      shadows: shadows,
    );
  }

  static TextStyle uiStyle({
    double fontSize = 13.5,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.42,
    double height = 1.40,
    Color color = textPrimary,
    FontStyle? fontStyle,
  }) {
    return TextStyle(
      fontFamily: fontUi,
      fontFamilyFallback: fontFallbacks,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
      fontStyle: fontStyle,
    );
  }

  static TextStyle monoStyle({
    double fontSize = 11.0,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.55,
    double height = 1.36,
    Color color = textMuted,
  }) {
    return TextStyle(
      fontFamily: fontMono,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
  }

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
      FactionId.gaiaMonster => Icons.eco_rounded,
      FactionId.phageVirus => Icons.coronavirus_rounded,
      FactionId.neutral => Icons.public_rounded,
    };
  }

  static ThemeData buildTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = TextTheme(
      displayLarge: displayStyle(
        fontSize: 34,
        fontWeight: FontWeight.w900,
        letterSpacing: 2.6,
        height: 1.35,
      ),
      displayMedium: displayStyle(
        fontSize: 26,
        fontWeight: FontWeight.w900,
        letterSpacing: 2.2,
        height: 1.35,
      ),
      displaySmall: displayStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
        height: 1.36,
      ),
      headlineMedium: displayStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.3,
        height: 1.36,
      ),
      titleLarge: displayStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        height: 1.38,
      ),
      titleMedium: uiStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.55,
        height: 1.40,
      ),
      titleSmall: uiStyle(
        fontSize: 13.8,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.45,
        height: 1.38,
      ),
      bodyLarge: uiStyle(
        fontSize: 14.8,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.40,
        height: 1.44,
      ),
      bodyMedium: uiStyle(
        fontSize: 13.6,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.35,
        height: 1.44,
      ),
      bodySmall: uiStyle(
        fontSize: 12.2,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.32,
        height: 1.40,
        color: textMuted,
      ),
      labelLarge: uiStyle(
        fontSize: 13.6,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.65,
        height: 1.35,
      ),
      labelMedium: uiStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.50,
        height: 1.35,
      ),
      labelSmall: monoStyle(
        fontSize: 10.6,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.65,
        height: 1.35,
      ),
    );

    return base.copyWith(
      splashFactory: InkRipple.splashFactory,
      scaffoldBackgroundColor: bgVoid,
      colorScheme: const ColorScheme.dark(
        primary: cyanTactical,
        secondary: amberCore,
        surface: bgPanel,
        error: synapseCrimson,
      ),
      textTheme: textTheme,
      dialogTheme: DialogThemeData(
        backgroundColor: bgPanel,
        titleTextStyle: displayStyle(
          fontSize: 16.0,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          height: 1.38,
        ),
        contentTextStyle: uiStyle(
          fontSize: 13.8,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.35,
          height: 1.44,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: bgCard,
        selectedColor: cyanTactical.withValues(alpha: 0.24),
        side: BorderSide(color: cyanTactical.withValues(alpha: 0.28)),
        labelStyle: uiStyle(
          fontSize: 12.8,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.40,
          height: 1.35,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: uiStyle(
            fontSize: 13.8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.65,
            height: 1.35,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: uiStyle(
            fontSize: 13.4,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.55,
            height: 1.35,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: uiStyle(
            fontSize: 13.2,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.50,
            height: 1.35,
          ),
        ),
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
