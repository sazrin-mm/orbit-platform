import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/workload/view_models/workload_view_model.dart');
  final lines = file.readAsLinesSync();
  print('Total lines in workload_view_model.dart: ${lines.length}');
  for (var i = 0; i < 60; i++) {
    print('${i + 1}: ${lines[i]}');
  }
}
