import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String?> saveMatchExportFile({
  required String filename,
  required String jsonContent,
}) async {
  Directory? targetDir;
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    targetDir = Directory.systemTemp;
  } else {
    try {
      targetDir = await getDownloadsDirectory();
    } on Object {
      targetDir = null;
    }
    targetDir ??= await getApplicationDocumentsDirectory();
  }
  final exportDir = Directory('${targetDir.path}${Platform.pathSeparator}terravein_matches');
  if (!exportDir.existsSync()) {
    exportDir.createSync(recursive: true);
  }
  final safeName = filename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final file = File('${exportDir.path}${Platform.pathSeparator}$safeName');
  await file.writeAsString(jsonContent);
  return file.path;
}
