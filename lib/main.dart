import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/config/app_config.dart';
import 'src/services/commander_service.dart';
import 'src/services/update_service.dart';
import 'src/ui/main_menu_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  runApp(
    ExoFrontApp(
      catalog: catalog,
      updateController: UpdateController(),
      commanderService: CommanderService(),
    ),
  );
}

class ExoFrontApp extends StatelessWidget {
  final GameCatalog catalog;
  final UpdateController updateController;
  final CommanderService commanderService;

  const ExoFrontApp({
    super.key,
    required this.catalog,
    required this.updateController,
    required this.commanderService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppConfig.buildTheme(),
      home: MainMenuScreen(
        catalog: catalog,
        updateController: updateController,
        commanderService: commanderService,
      ),
    );
  }
}
