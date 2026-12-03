import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final targetOffset = 101503033;
  for (final entry in json.entries) {
    final code = entry.value['code'] as List;
    final start = code[0] as int;
    final end = code[1] as int;
    if (targetOffset >= start && targetOffset < end) {
      print('FOUND MODULE FOR OFFSET $targetOffset:');
      print('  Key: ${entry.key}');
      print('  Range: $start to $end (length: ${end - start})');
      break;
    }
  }
}
