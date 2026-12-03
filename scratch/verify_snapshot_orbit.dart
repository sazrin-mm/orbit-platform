import 'dart:convert';
import 'dart:io';

void main() {
  final baseDir = Directory('scratch/storage_snapshot_20261025');
  for (final profileDir in baseDir.listSync()) {
    if (profileDir is Directory) {
      final leveldbDir = Directory('${profileDir.path}/leveldb');
      if (leveldbDir.existsSync()) {
        for (final file in leveldbDir.listSync()) {
          if (file is File && (file.path.endsWith('.ldb') || file.path.endsWith('.log'))) {
            try {
              final bytes = file.readAsBytesSync();
              final str = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
              if (str.contains('orbit_applications_state_v1') || str.contains('http://127.0.0.1:8080')) {
                print('Found in profile: ${profileDir.path.split(Platform.pathSeparator).last}, file: ${file.path.split(Platform.pathSeparator).last}');
                if (str.contains('orbit_applications_state_v1')) {
                  final idx = str.indexOf('orbit_applications_state_v1');
                  print('  orbit_applications_state_v1 preview: ${str.substring(idx, (idx + 300).clamp(0, str.length))}');
                }
                if (str.contains('orbit_active_profile_id')) {
                  final idx = str.indexOf('orbit_active_profile_id');
                  print('  orbit_active_profile_id preview: ${str.substring(idx, (idx + 100).clamp(0, str.length))}');
                }
              }
            } catch (e) {
              // skip
            }
          }
        }
      }
    }
  }
}
