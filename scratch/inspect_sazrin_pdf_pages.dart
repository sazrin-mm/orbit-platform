import 'dart:io';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';

void main() async {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\assets\documents\Proposal for PD_Sazrin Bin Mohd.pdf');
  print('Asset exists: ${file.existsSync()}');
  if (file.existsSync()) {
    final bytes = file.readAsBytesSync();
    print('Length: ${bytes.length}');
    final pages = ProposalPayloadRepository.extractProposalPages(bytes);
    print('Extracted page count: ${pages.length}');
    for (int i = 0; i < 5 && i < pages.length; i++) {
      print('--- PAGE ${i + 1} (${pages[i].length} chars) ---');
      print(pages[i].substring(0, pages[i].length > 300 ? 300 : pages[i].length));
    }
  }
}
