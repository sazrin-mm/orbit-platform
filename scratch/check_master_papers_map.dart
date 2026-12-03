import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/governance/view_models/governance_view_model.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('_masterPapers')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
