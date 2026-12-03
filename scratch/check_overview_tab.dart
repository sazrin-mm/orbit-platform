import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/workload/views/widgets/team_overview_tab.dart');
  final lines = file.readAsLinesSync();
  print('Total lines: ${lines.length}');
  for (var i = 0; i < 70; i++) {
    print('${i + 1}: ${lines[i]}');
  }
}
