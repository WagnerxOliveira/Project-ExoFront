import 'dart:io';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:exofront/src/ui/widgets/model_3d_preview_widget.dart';

/// SCRATCH (not committed): renders contact sheets of solarHuman for visual QA.
/// Usage: flutter test test/zz_scratch_solar_sheet_test.dart
///        --dart-define=SHEET=zoom|all  --dart-define=PHASE=0.65
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scratch: render solarHuman contact sheets', (tester) async {
    final catalog = GameCatalog.fromJsonString(
      File('assets/data/game_objects.json').readAsStringSync(),
    );
    const mode = String.fromEnvironment('SHEET', defaultValue: 'all');
    final phase = double.parse(
      const String.fromEnvironment('PHASE', defaultValue: '0.65'),
    );
    final outDir = 'build/solar_$mode';
    Directory(outDir).createSync(recursive: true);

    final all = <(String, String, bool, bool)>[
      ('hero_solar', 'SOLO', false, false),
      ('hero_solar', 'MONTADO', true, false),
      ('hero_solar', 'SUPREMO', false, true),
      ('bld_solar', '', false, false),
      ('mnt_solar', '', false, false),
      ('mon_solar', '', false, false),
      ('mac_solar', '', false, false),
      ('air_solar', '', false, false),
      ('ult_solar', '', false, false),
      ('bas_solar', '', false, false),
      ('rea_solar', '', false, false),
      ('str_crystal_solar', '', false, false),
      ('wep_solar', '', false, false),
    ];
    final zoomIds = <String>{'hero_solar', 'mnt_solar', 'mon_solar', 'mac_solar'};
    final isZoom = mode == 'zoom';
    final cells = isZoom
        ? all.where((c) => zoomIds.contains(c.$1)).toList()
        : all;
    final cellSize = isZoom ? 560.0 : 320.0;

    final key = GlobalKey();
    await tester.binding.setSurfaceSize(
      isZoom ? const Size(2300, 1250) : const Size(1700, 1100),
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: Container(
            color: const Color(0xFF060D16),
            child: Wrap(
              children: [
                for (final c in cells)
                  SizedBox(
                    width: cellSize + 20,
                    height: cellSize + 40,
                    child: Model3DPreviewWidget(
                      spec: catalog.byId(c.$1),
                      size: cellSize,
                      phase: phase,
                      heroMounted: c.$3,
                      heroHasUltimate: c.$4,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$outDir/sheet_${phase.toString().replaceAll('.', '_')}.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
