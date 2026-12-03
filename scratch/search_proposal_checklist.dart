import 'dart:io';

void main() {
  for (final name in ['scratch/current_000565.log', 'scratch/current_000567.ldb']) {
    final file = File(name);
    if (!file.existsSync()) continue;
    final bytes = file.readAsBytesSync();
    final target = 'proposalChecklist'.codeUnits;
    int idx = 0;
    int count = 0;
    while (true) {
      idx = _indexOf(bytes, target, idx);
      if (idx == -1) break;
      count++;
      int start = (idx - 100).clamp(0, bytes.length);
      int end = (idx + 300).clamp(0, bytes.length);
      final snippet = String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126));
      print('[$name match $count at $idx]: $snippet');
      idx += target.length;
    }
    print('$name total matches for proposalChecklist: $count');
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
