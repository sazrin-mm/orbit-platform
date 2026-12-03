import 'dart:io';

void main() {
  final dir = Directory('C:/Users/OUM/AppData/Local/Google/Chrome/User Data/Profile 10/Local Storage/leveldb');
  final keys = [
    'orbit_applications_state_v1',
    'orbit_applications_schema_version',
    'orbit_sazrin_pgr12_1_simulation_reset_v1',
    'orbit_gov_cases_state',
    'orbit_active_profile_id',
    'orbit_history',
  ];

  for (final entity in dir.listSync()) {
    if (entity is File && (entity.path.endsWith('.ldb') || entity.path.endsWith('.log'))) {
      try {
        final bytes = entity.readAsBytesSync();
        // Look for keys in raw bytes
        for (final k in keys) {
          final kBytes = k.codeUnits;
          int idx = 0;
          while (true) {
            idx = _indexOf(bytes, kBytes, idx);
            if (idx == -1) break;
            print('File: ${entity.path.split(Platform.pathSeparator).last} - Found key $k at offset $idx');
            // Print next 500 characters
            final end = (idx + 500).clamp(0, bytes.length);
            final snippet = String.fromCharCodes(bytes.sublist(idx, end).where((b) => b >= 32 && b <= 126));
            print('  Raw snippet: $snippet');
            idx += kBytes.length;
          }
        }
      } catch (e) {
        print('Error reading ${entity.path}: $e');
      }
    }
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
