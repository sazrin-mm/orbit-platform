import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('C:/Users/OUM/AppData/Local/Google/Chrome/User Data/Profile 10/Local Storage/leveldb');
  if (!dir.existsSync()) {
    print('LevelDB dir does not exist');
    return;
  }

  print('Reading Profile 10 LevelDB files...');
  for (final entity in dir.listSync()) {
    if (entity is File && (entity.path.endsWith('.log') || entity.path.endsWith('.ldb'))) {
      try {
        final bytes = entity.readAsBytesSync();
        final fileName = entity.path.split(Platform.pathSeparator).last;
        _searchFile(fileName, bytes);
      } catch (e) {
        print('Error reading ${entity.path}: $e');
      }
    }
  }
}

void _searchFile(String fileName, List<int> bytes) {
  final origin = '_http://127.0.0.1:8080'.codeUnits;
  int idx = 0;
  while (true) {
    idx = _indexOf(bytes, origin, idx);
    if (idx == -1) break;

    // Extract key name
    int keyStart = idx + origin.length;
    // Find separator (null, byte <= 1, or semicolon, or similar in LevelDB chrome storage)
    int keyEnd = keyStart;
    while (keyEnd < bytes.length && bytes[keyEnd] >= 32 && bytes[keyEnd] <= 126 && bytes[keyEnd] != 59) {
      keyEnd++;
    }
    final keyName = String.fromCharCodes(bytes.sublist(keyStart, keyEnd));

    if (keyName.contains('sazrin') ||
        keyName.contains('SAZRIN') ||
        keyName.contains('orbit_applications_state') ||
        keyName.contains('orbit_proposal_payload') ||
        keyName.contains('orbit_draft') ||
        keyName.contains('checklist')) {
      print('\n======================================================');
      print('FILE: $fileName | KEY: $keyName at offset $idx');
      
      // Look at the value after keyEnd
      int valStart = keyEnd;
      while (valStart < bytes.length && (bytes[valStart] < 32 || bytes[valStart] > 126)) {
        valStart++;
      }
      int valEnd = (valStart + 3000).clamp(0, bytes.length);
      final rawVal = bytes.sublist(valStart, valEnd);
      final valStr = String.fromCharCodes(rawVal.where((b) => b >= 32 && b <= 126));
      print('VALUE PREVIEW (first 500 chars):');
      print(valStr.length > 500 ? valStr.substring(0, 500) : valStr);
      
      if (keyName.contains('orbit_proposal_payload')) {
        // print more of payload
        print('PAYLOAD DETAIL:');
        print(valStr.length > 1500 ? valStr.substring(0, 1500) : valStr);
      }
      if (keyName.contains('orbit_applications_state')) {
        // Search specifically for Sazrin in applications
        final sazrinIdx = valStr.indexOf('APP-2026-SAZRIN');
        if (sazrinIdx != -1) {
          final start = (sazrinIdx - 50).clamp(0, valStr.length);
          final end = (sazrinIdx + 1200).clamp(0, valStr.length);
          print('SAZRIN APP CHUNK in $keyName:');
          print(valStr.substring(start, end));
        } else {
          print('No APP-2026-SAZRIN in this chunk of $keyName');
        }
      }
    }

    idx += origin.length;
  }
}

int _indexOf(List<int> source, List<int> pattern, int start) {
  if (pattern.isEmpty) return 0;
  if (start >= source.length) return -1;
  outer:
  for (int i = start; i <= source.length - pattern.length; i++) {
    for (int j = 0; j < pattern.length; j++) {
      if (source[i + j] != pattern[j]) continue outer;
    }
    return i;
  }
  return -1;
}
