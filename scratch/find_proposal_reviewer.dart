import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib');
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final text = entity.readAsStringSync();
      if (text.contains('Proposal Review') || text.contains('proposal_review') || text.contains('ProposalReviewer')) {
        print('${entity.path}');
      }
    }
  }
}
