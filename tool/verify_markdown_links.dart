import 'dart:io';

Set<String> _extractGithubHeadingSlugs(String markdownText) {
  final slugs = <String>{};
  final counts = <String, int>{};
  final headingLine = RegExp(r'^\s{0,3}#{1,6}\s+(.+?)\s*$', multiLine: true);

  for (final match in headingLine.allMatches(markdownText)) {
    var raw = match.group(1)!.trim();
    raw = raw.replaceAll(RegExp(r'\s+#+\s*$'), '');
    // Strip Markdown links `[label](url)` -> `label` and formatting markers
    raw = raw.replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m.group(1)!);
    raw = raw.toLowerCase();
    // GitHub heading slug keeps Unicode letters/numbers, spaces, hyphens, underscores
    final cleaned = StringBuffer();
    for (final rune in raw.runes) {
      final ch = String.fromCharCode(rune);
      if (ch == ' ' || ch == '-') {
        cleaned.write(ch);
      } else if (ch == '_' ||
          RegExp(r'[a-z0-9\u00C0-\u024F\u0370-\u03FF]').hasMatch(ch)) {
        cleaned.write(ch);
      }
    }
    final baseSlug = cleaned.toString().trim().replaceAll(' ', '-');
    if (baseSlug.isEmpty) continue;
    final seen = counts[baseSlug] ?? 0;
    counts[baseSlug] = seen + 1;
    slugs.add(seen == 0 ? baseSlug : '$baseSlug-$seen');
  }
  return slugs;
}

void main() {
  final mdFiles = <File>[
    File('AGENTS.md'),
    File('README.md'),
    ...Directory('docs')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.md')),
    if (Directory('REFERENCIAS').existsSync())
      ...Directory('REFERENCIAS')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.md')),
  ];

  final linkRegex = RegExp(r'\[[^\]]*\]\(([^)]+)\)');
  final htmlImgRegex = RegExp(r'<img\b[^>]*\bsrc=["\x27]([^"\x27]+)["\x27]');
  final slugCache = <String, Set<String>>{};
  var checked = 0;
  final errors = <String>[];

  for (final file in mdFiles) {
    final content = file.readAsStringSync();
    final parentDir = file.parent;
    final allTargets = <String>[
      for (final match in linkRegex.allMatches(content)) match.group(1)!.trim(),
      for (final match in htmlImgRegex.allMatches(content))
        match.group(1)!.trim(),
    ];

    for (final rawTarget in allTargets) {
      if (rawTarget.startsWith('http://') ||
          rawTarget.startsWith('https://') ||
          rawTarget.startsWith('mailto:')) {
        continue;
      }

      checked++;
      final parts = rawTarget.split('#');
      final pathPart = parts[0];
      final anchorPart = parts.length > 1
          ? (parts[1].contains('%')
                  ? Uri.decodeComponent(parts[1])
                  : parts[1])
              .toLowerCase()
          : '';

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
        final canonicalPath = targetFile.absolute.path;
        final targetText = targetFile.readAsStringSync();
        final hasExplicitId =
            targetText.toLowerCase().contains('id="$anchorPart"') ||
                targetText.toLowerCase().contains("id='$anchorPart'");
        final slugs = slugCache.putIfAbsent(
          canonicalPath,
          () => _extractGithubHeadingSlugs(targetText),
        );
        if (!hasExplicitId && !slugs.contains(anchorPart)) {
          errors.add(
            '${file.path} -> broken anchor #$anchorPart in ${targetFile.path}',
          );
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

  stdout.writeln(
    'Verified $checked relative Markdown links across ${mdFiles.length} documents: 0 broken links!',
  );
}
