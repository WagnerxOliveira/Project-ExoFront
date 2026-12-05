import 'dart:io';

import 'package:exofront/main.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/screen_orientation_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late GameCatalog catalog;

  setUpAll(() {
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    catalog = GameCatalog.fromJsonString(rawJson);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
      'TERRAVEIN: SOVEREIGNS OF 3021 Intro progresses through Earth 3021 to Main Menu 6-Class Roster & Battle HUD',
      (WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    tester.view.physicalSize = const Size(960, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await ScreenOrientationService.instance.enforceLandscapeGameMode();

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Act 1: Earth 3021 Uplink & Skip Intro pill visible
    expect(find.text('UPLINK PLANETÁRIO // TERRA 3021'), findsOneWidget);
    expect(find.byKey(const Key('skip_intro_button')), findsOneWidget);

    // Advance into Act 2 (Earth 3021 Singularity Valley)
    await tester.pump(const Duration(milliseconds: 2100));
    expect(find.textContaining('VALE DA SINGULARIDADE VIVA'), findsWidgets);

    // Advance past 6.0s into Title + Live Attract Mode + START button
    await tester.pump(const Duration(milliseconds: 4100));
    expect(find.text('ATTRACT MODE AO VIVO • TERRA 3021'), findsOneWidget);
    expect(find.text('TERRAVEIN: SOVEREIGNS OF 3021'), findsOneWidget);
    expect(find.byKey(const Key('exofront_start_button')), findsOneWidget);

    // Tap START -> transitions into Landscape MainMenuScreen with 6 Sovereign Classes!
    await tester.tap(find.byKey(const Key('exofront_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('TERRAVEIN: SOVEREIGNS OF 3021'), findsOneWidget);
    expect(find.text('Aurélio Vance'), findsOneWidget);
    expect(find.text('AXIOM-0'), findsOneWidget);
    expect(find.text('Valéria Kross'), findsOneWidget);

    // Select Valéria Kross (Cyborg class) and launch battle on Earth 3021!
    await tester.tap(find.text('Valéria Kross'));
    await tester.pump();

    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
    expect(find.text('Construir (B)'), findsOneWidget);
    expect(find.textContaining('Valéria Kross'), findsWidgets);
  });

  testWidgets(
      'PULAR INTRO jumps straight to START button, and Portrait browser shows rotation guard until rotated',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.byKey(const Key('skip_intro_button')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('exofront_start_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('exofront_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.ensureVisible(find.byKey(const Key('launch_terra_3021_button')));
    await tester.tap(find.byKey(const Key('launch_terra_3021_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsOneWidget);

    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
  });
}
