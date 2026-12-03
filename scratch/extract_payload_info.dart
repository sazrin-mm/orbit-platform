import 'dart:convert';
import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\AppData\Local\Google\Chrome\User Data\Profile 10\Local Storage\leveldb\000563.log');
  final bytes = file.readAsBytesSync();
  int idx = _indexOf(bytes, utf8.encode('{"applicationId"'), 160000);
  if (idx != -1) {
    print(String.fromCharCodes(bytes.sublist(idx, idx + 500)));
  }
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
