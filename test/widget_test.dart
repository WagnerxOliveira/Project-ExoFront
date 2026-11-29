import 'dart:io';

import 'package:exofront/main.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
      'ExoFront MainMenuScreen renders crest, discrete updater, campaign acts and 30-entity codex',
      (WidgetTester tester) async {
    final rawJson = File('assets/data/game_objects.json').readAsStringSync();
    final catalog = GameCatalog.fromJsonString(rawJson);

    await tester.pumpWidget(
      ExoFrontApp(
        catalog: catalog,
        updateController: UpdateController(),
        commanderService: CommanderService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('PROJECT EXOFRONT'), findsOneWidget);
    expect(find.text('INICIAR OPERACAO: SETOR CINZA'), findsOneWidget);
    expect(find.textContaining('Campanha (0/3 Atos)'), findsOneWidget);
    expect(find.textContaining('Codice de Objetos (30)'), findsOneWidget);

    // Open Campaign modal and verify all 3 story acts appear
    await tester.tap(find.textContaining('Campanha (0/3 Atos)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ato I —'), findsOneWidget);
    expect(find.textContaining('Ato II —'), findsOneWidget);
    expect(find.textContaining('Ato III —'), findsOneWidget);
  });
}
