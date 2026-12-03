import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.sources');
  final bytes = file.readAsBytesSync();
  final idx = 101503033;
  final start = (idx - 300).clamp(0, bytes.length);
  final end = (idx + 400).clamp(0, bytes.length);
  print(String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126)));
}
