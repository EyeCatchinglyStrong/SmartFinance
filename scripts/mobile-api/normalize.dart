import 'dart:io';

void main(List<String> args) {
  void normalizeDirectory(Directory directory) {
    for (final entity in directory.listSync(followLinks: false)) {
      if (entity is Directory) {
        if (!entity.path.split(Platform.pathSeparator).last.startsWith('.')) {
          normalizeDirectory(entity);
        }
      } else if (entity is File &&
          (entity.path.endsWith('.dart') || entity.path.endsWith('.md'))) {
        final original = entity.readAsStringSync();
        final normalized = original
            .replaceAll(RegExp(r'[ \t]+(?=\r?$)', multiLine: true), '')
            .replaceFirst(RegExp(r'(\r?\n)+$'), '\n');
        if (normalized != original) entity.writeAsStringSync(normalized);
      }
    }
  }

  normalizeDirectory(Directory(args.single));
}
