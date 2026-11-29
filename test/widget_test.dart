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
      'Mobile Landscape viewport (844x390) enforces landscape orientations and renders 2-column Menu + Battle HUD cleanly',
      (WidgetTester tester) async {
    final platformCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    tester.view.physicalSize = const Size(844, 390);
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
    await tester.pump(const Duration(milliseconds: 250));

    // Verify SystemChrome received landscapeLeft & landscapeRight
    final orientCalls = platformCalls.where(
      (c) => c.method == 'SystemChrome.setPreferredOrientations',
    );
    expect(orientCalls, isNotEmpty);
    expect(
      orientCalls.last.arguments,
      equals(<String>[
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]),
    );

    expect(find.text('PROJECT EXOFRONT'), findsOneWidget);
    expect(find.text('INICIAR OPERACAO: SETOR CINZA'), findsOneWidget);
    expect(find.textContaining('Campanha (0/3 Atos)'), findsOneWidget);
    expect(find.textContaining('Codice de Objetos (30)'), findsOneWidget);

    // Open Campaign modal in 390px height Landscape without overflow and scroll through all 3 acts
    await tester.tap(find.textContaining('Campanha (0/3 Atos)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ato I —'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ato III —'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Launch BattleScreen in 844x390 Landscape and verify HUD renders without Portrait Guard
    await tester.tap(find.text('INICIAR OPERACAO: SETOR CINZA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
    expect(find.text('Construir (B)'), findsOneWidget);
  });

  testWidgets(
      'Mobile browser Portrait fallback shows rotation guard until device rotates to Landscape',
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
    await tester.pump(const Duration(milliseconds: 200));

    await tester.ensureVisible(find.text('INICIAR OPERACAO: SETOR CINZA'));
    await tester.tap(find.text('INICIAR OPERACAO: SETOR CINZA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // While still vertical on a narrow mobile browser, rotation guard appears
    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsOneWidget);

    // As soon as screen flips to 844x390 Landscape, guard vanishes automatically
    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('VIRE O CELULAR NA HORIZONTAL'), findsNothing);
  });
}
