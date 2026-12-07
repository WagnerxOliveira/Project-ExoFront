import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/config/app_config.dart';
import 'src/game/render3d/render3d.dart';
import 'src/services/commander_service.dart';
import 'src/services/screen_orientation_service.dart';
import 'src/services/tactical_cursor_service.dart';
import 'src/services/update_service.dart';
import 'src/ui/main_menu_screen.dart';
import 'src/ui/opening_intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  TacticalCursorService.instance.initDefault();
  await ScreenOrientationService.instance.enforceLandscapeGameMode();

  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  } catch (_) {
    // Offline fallback mode remains fully playable if network is unreachable
  }

  final rawCatalog = await rootBundle.loadString('assets/data/game_objects.json');
  final catalog = GameCatalog.fromJsonString(rawCatalog);

  // Preload HD 2.5D Sovereign Atlases, Intro Shader/Earth 3021, PBR Biomes, Botanical Flora & GPU Water Shader in parallel O(1) at boot
  await Future.wait<void>(<Future<void>>[
    HdIsometricAtlasRenderer.instance.preloadFromBundle(),
    IntroCinematicAssets.instance.preloadFromBundle(),
    BiomeTerrainRenderer.instance.preloadFromBundle(),
    WaterShaderRenderer.instance.preloadFromBundle(),
  ]);

  runApp(
    ExoFrontApp(
      catalog: catalog,
      updateController: UpdateController(),
      commanderService: CommanderService(),
    ),
  );
}

class ExoFrontApp extends StatefulWidget {
  final GameCatalog catalog;
  final UpdateController updateController;
  final CommanderService commanderService;
  final bool skipIntro;

  const ExoFrontApp({
    super.key,
    required this.catalog,
    required this.updateController,
    required this.commanderService,
    this.skipIntro = false,
  });

  @override
  State<ExoFrontApp> createState() => _ExoFrontAppState();
}

class _ExoFrontAppState extends State<ExoFrontApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ScreenOrientationService.instance.enforceLandscapeGameMode();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppConfig.buildTheme(),
      home: widget.skipIntro
          ? MainMenuScreen(
              catalog: widget.catalog,
              updateController: widget.updateController,
              commanderService: widget.commanderService,
            )
          : OpeningIntroScreen(
              catalog: widget.catalog,
              updateController: widget.updateController,
              commanderService: widget.commanderService,
            ),
    );
  }
}
