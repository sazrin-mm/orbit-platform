import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final url = 'http://127.0.0.1:8080/packages/orbit_platform/features/governance/view_models/governance_view_model.dart.lib.js';
  final req = await client.getUrl(Uri.parse(url));
  final resp = await req.close();
  print('Module status: ${resp.statusCode}');
  final body = await resp.transform(utf8.decoder).join();
  print('Length: ${body.length}');
  print('ETag: ${resp.headers.value("etag")}');
  print('Contains _candidateProposalChecklists: ${body.contains("_candidateProposalChecklists")}');
  print('Contains _candidateDeclarations: ${body.contains("_candidateDeclarations")}');
  print('Contains _candidateDraftWordCounts: ${body.contains("_candidateDraftWordCounts")}');
  print('Contains _reconcileSazrinCaseIfWordCountMissing: ${body.contains("_reconcileSazrinCaseIfWordCountMissing")}');
  print('Contains saveCandidateProposalChecklist: ${body.contains("saveCandidateProposalChecklist")}');
  print('Contains saveCandidatePgr12_1Declaration: ${body.contains("saveCandidatePgr12_1Declaration")}');
  client.close();
}
