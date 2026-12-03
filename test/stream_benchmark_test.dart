import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

int fastIndexOfBytes(List<int> source, String match, int start) {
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
  test('Benchmark optimized stream parsing vs legacy', () {
    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    final bytes = file.readAsBytesSync();

    // Benchmark fast stream discovery
    final sw = Stopwatch()..start();
    final zlibDecoder = ZLibDecoder();
    int searchPos = 0;
    int cmapStreamCount = 0;
    int contentStreamCount = 0;

    while (searchPos < bytes.length) {
      final sCrLf = fastIndexOfBytes(bytes, 'stream\r\n', searchPos);
      final sLf = fastIndexOfBytes(bytes, 'stream\n', searchPos);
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
      final streamEnd = fastIndexOfBytes(bytes, 'endstream', streamStart);
      if (streamEnd == -1) break;

      // Check dictionary header before stream
      final dictStart = (streamStart - 250 < 0) ? 0 : streamStart - 250;
      final dictHeader = String.fromCharCodes(bytes.sublist(dictStart, streamStart)).toUpperCase();
      
      final isCmap = dictHeader.contains('/TOUNICODE') || dictHeader.contains('/CMAP');
      final isMetadata = dictHeader.contains('/TYPE /METADATA') || dictHeader.contains('/SUBTYPE /XML');

      if (isCmap) {
        cmapStreamCount++;
        // decompress cmap
        final chunk = bytes.sublist(streamStart, streamEnd);
        try {
          final decomp = zlibDecoder.decodeBytes(chunk, verify: false);
          // print length
        } catch (_) {}
      } else if (!isMetadata) {
        contentStreamCount++;
      }

      searchPos = streamEnd + 9;
    }
    sw.stop();
    print('Optimized stream discovery & CMap extraction: ${sw.elapsedMilliseconds} ms');
    print('Found CMap streams: $cmapStreamCount, Content streams: $contentStreamCount');
  });
}
