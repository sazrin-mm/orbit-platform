import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final url = 'http://127.0.0.1:8080/packages/orbit_platform/features/governance/view_models/governance_view_model.dart.lib.js';
  final req = await client.getUrl(Uri.parse(url));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  client.close();

  print('Total length: ${body.length}');
  
  // Find all dartDevEmbedder.defineLibrary calls
  final reg = RegExp(r'dartDevEmbedder\.defineLibrary\("([^"]+)"');
  final matches = reg.allMatches(body);
  print('Defined libraries count: ${matches.length}');
  for (final m in matches) {
    print('  - ${m.group(1)}');
  }
}
