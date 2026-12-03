import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main_module.bootstrap.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();

  final regex = RegExp(r'"src":\s*"([^"]+)"');
  final matches = regex.allMatches(body).map((m) => m.group(1)!).toList();

  print('Total modules in bootstrap: ${matches.length}');
  for (final mod in matches) {
    if (!mod.contains('orbit_platform')) continue;
    try {
      final modReq = await client.getUrl(Uri.parse('http://127.0.0.1:8080/$mod'));
      final modResp = await modReq.close();
      if (modResp.statusCode == 200) {
        final modBody = await modResp.transform(utf8.decoder).join();
        if (modBody.contains('saveCandidateProposalChecklist') || modBody.contains('_candidateProposalChecklists')) {
          print('FOUND in $mod (len ${modBody.length})');
        }
      }
    } catch (_) {}
  }
  client.close();
}
