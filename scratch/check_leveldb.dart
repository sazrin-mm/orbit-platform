import 'dart:io';

void main() {
  final appData = Platform.environment['LOCALAPPDATA'];
  if (appData == null) {
    print('No LOCALAPPDATA');
    return;
  }
  final dir = Directory('$appData/Google/Chrome/User Data');
  if (!dir.existsSync()) {
    print('Chrome User Data not found');
    return;
  }

  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File) {
      final name = entity.path;
      if (name.contains('Local Storage') && name.contains('leveldb')) {
        try {
          final content = entity.readAsBytesSync();
          final text = String.fromCharCodes(content.where((b) => b >= 32 && b <= 126));
          if (text.contains('orbit_applications_state_v1') || text.contains('orbit_gov_cases_state') || text.contains('CGS-2026-PROP')) {
            print('Found in: ${entity.path}');
            final matchIdx = text.indexOf('APP-2026-SAZRIN-PGR01');
            if (matchIdx != -1) {
              final start = (matchIdx - 100).clamp(0, text.length);
              final end = (matchIdx + 400).clamp(0, text.length);
              print('Snippet: ${text.substring(start, end)}');
            }
          }
        } catch (_) {}
      }
    }
  }
}
