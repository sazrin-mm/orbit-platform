import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/governance/models/master_committee_paper.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('static MasterCommitteePaper compile') || lines[i].contains('id:')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
