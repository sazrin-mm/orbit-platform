import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  client.close();

  print('First 500 chars of applications_view_model.dart.lib.js:');
  print(body.substring(0, 500));
}
