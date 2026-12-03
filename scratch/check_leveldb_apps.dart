import 'dart:convert';
import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\AppData\Local\Google\Chrome\User Data\Profile 10\Local Storage\leveldb\000563.log');
  final rawBytes = file.readAsBytesSync();

  const blockSize = 32768;
  final recordBytes = BytesBuilder();
  int pos = 0;
  while (pos < rawBytes.length) {
    if (pos + 7 > rawBytes.length) break;
    final len = rawBytes[pos + 4] | (rawBytes[pos + 5] << 8);
    final chunkStart = pos + 7;
    final chunkEnd = chunkStart + len;
    if (chunkEnd > rawBytes.length) break;
    recordBytes.add(rawBytes.sublist(chunkStart, chunkEnd));
    pos += blockSize;
  }
  final assembled = recordBytes.toBytes();

  final key = utf8.encode('orbit_applications_state_v1');
  int idx = _indexOf(assembled, key, 0);
  print('Key at $idx');

  // Let's print next 2000 bytes
  final snippet = String.fromCharCodes(assembled.sublist(idx + key.length, idx + key.length + 3000));
  print('Snippet:');
  print(snippet);
}

int _indexOf(List<int> source, List<int> pattern, int start) {
  for (int i = start; i <= source.length - pattern.length; i++) {
    bool match = true;
    for (int j = 0; j < pattern.length; j++) {
      if (source[i + j] != pattern[j]) {
        match = false;
        break;
      }
    }
    if (match) return i;
  }
  return -1;
}
