import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  print('Total modules: ${json.keys.length}');
  for (final key in json.keys) {
    if (key.contains('applications_view_model') || key.contains('main.dart')) {
      print('Key: $key');
      print('  Info: ${json[key]}');
    }
  }
}
