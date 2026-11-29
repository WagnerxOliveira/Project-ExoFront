import 'dart:io';

void main() {
  final mdFiles = <File>[
    File('README.md'),
    ...Directory('docs')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.md')),
  ];

  final linkRegex = RegExp(r'\[[^\]]+\]\(([^)]+)\)');
  var checked = 0;
  final errors = <String>[];

  for (final file in mdFiles) {
    final content = file.readAsStringSync();
    final parentDir = file.parent;

    for (final match in linkRegex.allMatches(content)) {
      final rawTarget = match.group(1)!.trim();
      if (rawTarget.startsWith('http://') ||
          rawTarget.startsWith('https://') ||
          rawTarget.startsWith('mailto:')) {
        continue;
      }

      checked++;
      final parts = rawTarget.split('#');
      final pathPart = parts[0];
      final anchorPart = parts.length > 1 ? parts[1] : '';

      File targetFile;
      if (pathPart.isEmpty) {
        targetFile = file;
      } else {
        final resolvedUri = parentDir.uri.resolve(pathPart);
        final fsEntity = File.fromUri(resolvedUri);
        final dirEntity = Directory.fromUri(resolvedUri);
        if (dirEntity.existsSync()) {
          continue;
        }
        targetFile = fsEntity;
      }

      if (!targetFile.existsSync()) {
        errors.add('${file.path} -> broken file target: $rawTarget');
        continue;
      }

      if (anchorPart.isNotEmpty && targetFile.path.endsWith('.md')) {
        final targetText = targetFile.readAsStringSync();
        final hasExplicitId = targetText.contains('id="$anchorPart"');
        // Check GitHub heading slug fallback
        final normalizedText = targetText.toLowerCase();
        if (!hasExplicitId && !normalizedText.contains(anchorPart.split('-').first)) {
          errors.add('${file.path} -> suspicious anchor #$anchorPart in ${targetFile.path}');
        }
      }
    }
  }

  if (errors.isNotEmpty) {
    for (final err in errors) {
      stderr.writeln('ERROR: $err');
    }
    exit(1);
  }

  stdout.writeln('Verified $checked relative Markdown links across ${mdFiles.length} documents: 0 broken links!');
}
