import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/governance/data/mock_governance_repository.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('programme:') && lines[i].toLowerCase().contains('business')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
