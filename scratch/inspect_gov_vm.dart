import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\view_models\governance_view_model.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('PGR12') ||
        line.contains('Ahmad Razak') ||
        line.contains('Zabidi') ||
        line.contains('PGR12-1') ||
        line.contains('ready_for_pgc') ||
        line.contains('CGS-2023-8819') ||
        line.contains('loadGovernanceCases') ||
        line.contains('cases')) {
      if (line.contains('Ahmad Razak') || line.contains('Zabidi') || line.contains('PGR12-1')) {
        print('${i + 1}: ${line.trim()}');
      }
    }
  }
}
