import 'dart:convert';
import 'dart:io';

void main() {
  // Let's search in C:\Users\OUM\AppData\Local\Temp\flutter_tools.d6512563\flutter_tool.cbdec941\
  final dir = Directory('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941');
  for (final entity in dir.listSync()) {
    print('File: ${entity.path}');
  }
}
