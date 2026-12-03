import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/main.dart.lib.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  client.close();

  final idx = body.indexOf('clearStateForPersonaSwitch');
  if (idx != -1) {
    print('Found clearStateForPersonaSwitch in main.dart.lib.js at $idx:');
    final start = (idx - 200).clamp(0, body.length);
    final end = (idx + 300).clamp(0, body.length);
    print(body.substring(start, end));
  } else {
    print('NOT FOUND in main.dart.lib.js');
  }
}
