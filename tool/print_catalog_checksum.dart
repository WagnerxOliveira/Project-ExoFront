import 'dart:io';

import 'package:exofront_core/exofront_core.dart';

void main() {
  final raw = File('assets/data/game_objects.json').readAsStringSync();
  final catalog = GameCatalog.fromJsonString(raw);
  stdout.writeln('${catalog.schemaVersion}|${catalog.checksumHex}|${catalog.objects.length}');
}
