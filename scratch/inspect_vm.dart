import 'dart:io';

void main() {
  final lines = File('lib/main.dart').readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('_applicationsViewModel')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
