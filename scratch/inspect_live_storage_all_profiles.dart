import 'dart:convert';
import 'dart:io';

void main() {
  final chromeDir = Directory('C:/Users/OUM/AppData/Local/Google/Chrome/User Data');
  if (!chromeDir.existsSync()) {
    print('Chrome dir not found');
    return;
  }

  for (final entity in chromeDir.listSync()) {
    if (entity is Directory) {
      final leveldbDir = Directory('${entity.path}/Local Storage/leveldb');
      if (leveldbDir.existsSync()) {
        final profileName = entity.path.split(Platform.pathSeparator).last;
        _checkProfile(profileName, leveldbDir);
      }
    }
  }
}

void _checkProfile(String profileName, Directory leveldbDir) {
  for (final file in leveldbDir.listSync()) {
    if (file is File && (file.path.endsWith('.ldb') || file.path.endsWith('.log'))) {
      try {
        final bytes = file.readAsBytesSync();
        final content = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
        if (content.contains('127.0.0.1:8080') && (content.contains('sazrin') || content.contains('SAZRIN') || content.contains('PGR12'))) {
          print('=== Profile: $profileName | File: ${file.path.split(Platform.pathSeparator).last} ===');
          // Find snippets with Sazrin
          final matches = RegExp(r'(.{0,100}(?:sazrin|SAZRIN|PGR12|readyForPgc|oumgcVerification).{0,200})', caseSensitive: false).allMatches(content);
          for (final m in matches.take(10)) {
            print('  Snippet: ${m.group(0)}');
          }
        }
      } catch (e) {
        // file locked by Chrome
      }
    }
  }
}
