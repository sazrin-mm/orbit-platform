import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

void main() {
  final dir = Directory(r'C:\Users\OUM\AppData\Local\Google\Chrome\User Data\Profile 10\Local Storage\leveldb');
  if (!dir.existsSync()) {
    print('Directory does not exist');
    return;
  }

  print('Scanning LevelDB in ${dir.path}...');
  final files = dir.listSync().whereType<File>().toList();
  for (final file in files) {
    if (file.path.endsWith('.log') || file.path.endsWith('.ldb')) {
      try {
        final bytes = file.readAsBytesSync();
        final content = String.fromCharCodes(bytes);
        if (content.contains('APP-2026-SAZRIN-PGR12-1') || content.contains('Proposal for PD_Sazrin') || content.contains('32045') || content.contains('32,045')) {
          print('Found match in ${file.path} (${bytes.length} bytes)');
          // Search for proposal payload key: orbit_proposal_payload
          if (content.contains('orbit_proposal_payload')) {
            print('  -> contains orbit_proposal_payload');
          }
          if (content.contains('32045')) {
            print('  -> contains 32045 word count');
          }
        }
      } catch (e) {
        // file locked or inaccessible
      }
    }
  }
}
