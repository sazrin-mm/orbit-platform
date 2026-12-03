import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main.dart.bootstrap.js'));
  req.headers.set('Cache-Control', 'no-cache');
  final resp = await req.close();
  print('HTTP ${resp.statusCode}');
  final body = await resp.transform(utf8.decoder).join();
  print('Length: ${body.length}');
  
  // Find all module paths mentioned in bootstrap.js
  final matches = RegExp(r'"([^"]+\.lib\.js)"').allMatches(body);
  print('Modules count in bootstrap: ${matches.length}');
  for (final m in matches) {
    final mod = m.group(1);
    if (mod != null && (mod.contains('applications') || mod.contains('main.dart'))) {
      print('  $mod');
    }
  }
}
