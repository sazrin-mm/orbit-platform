import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

int indexOfBytes(List<int> source, String match, int start) {
  final matchBytes = match.codeUnits;
  final first = matchBytes[0];
  final lastMatchIdx = source.length - matchBytes.length;
  for (int i = start; i <= lastMatchIdx; i++) {
    if (source[i] != first) continue;
    bool found = true;
    for (int j = 1; j < matchBytes.length; j++) {
      if (source[i + j] != matchBytes[j]) {
        found = false;
        break;
      }
    }
    if (found) return i;
  }
  return -1;
}

void main() {
  test('Detailed stream and corpus profile of Proposal for PD_Sazrin Bin Mohd.pdf', () {
    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    final bytes = file.readAsBytesSync();

    final sw = Stopwatch()..start();
    int streamCount = 0;
    int searchPos = 0;
    final streamSizes = <int>[];
    while (searchPos < bytes.length) {
      final sCrLf = indexOfBytes(bytes, 'stream\r\n', searchPos);
      final sLf = indexOfBytes(bytes, 'stream\n', searchPos);
      int streamStart = -1;
      if (sCrLf != -1 && sLf != -1) {
        streamStart = sCrLf < sLf ? sCrLf + 8 : sLf + 7;
      } else if (sCrLf != -1) {
        streamStart = sCrLf + 8;
      } else if (sLf != -1) {
        streamStart = sLf + 7;
      } else {
        break;
      }
      final streamEnd = indexOfBytes(bytes, 'endstream', streamStart);
      if (streamEnd == -1) break;
      streamCount++;
      streamSizes.add(streamEnd - streamStart);
      searchPos = streamEnd + 9;
    }
    sw.stop();
    print('Total PDF streams: $streamCount in ${sw.elapsedMilliseconds} ms');
    print('Total stream bytes: ${streamSizes.fold<int>(0, (a, b) => a + b)}');
  });
}
