import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final url = 'http://127.0.0.1:8080/packages/orbit_platform/features/applications/views/applications_centre_view.dart.lib.js';
  final req = await client.getUrl(Uri.parse(url));
  final resp = await req.close();
  print('ApplicationsCentreView module status: ${resp.statusCode}');
  if (resp.statusCode == 200) {
    final body = await resp.transform(utf8.decoder).join();
    print('  Length: ${body.length}');
    print('  Contains _candidateProposalChecklists: ${body.contains("_candidateProposalChecklists")}');
    print('  Contains _candidateDeclarations: ${body.contains("_candidateDeclarations")}');
    print('  Contains ApplicationsViewModel: ${body.contains("ApplicationsViewModel")}');
    print('  Contains saveCandidateProposalChecklist: ${body.contains("saveCandidateProposalChecklist")}');
  }
  client.close();
}
