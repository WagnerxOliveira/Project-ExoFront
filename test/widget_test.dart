import 'dart:io';

import 'package:exofront/main.dart';
import 'package:exofront/src/services/commander_service.dart';
import 'package:exofront/src/services/update_service.dart';
import 'package:exofront_core/exofront_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ExoFront MainMenuScreen renders official crest and discrete update badge',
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
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('PROJECT EXOFRONT'), findsOneWidget);
    expect(find.text('INICIAR OPERACAO: SETOR CINZA'), findsOneWidget);
    expect(find.textContaining('Codice de Objetos'), findsOneWidget);
  });
}
