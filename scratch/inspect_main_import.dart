import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/main.dart.lib.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  client.close();

  final idx = body.indexOf('applications_view_model.dart');
  if (idx != -1) {
    print('Import of applications_view_model.dart at $idx:');
    print(body.substring(idx - 100, idx + 200));
  }
}
