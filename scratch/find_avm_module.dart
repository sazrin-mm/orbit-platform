import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main_module.bootstrap.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();

  final regex = RegExp(r'\{[^{}]*applications_view_model[^{}]*\}');
  final matches = regex.allMatches(body);
  print('Matches for applications_view_model in bootstrap:');
  for (final m in matches) {
    print(m.group(0));
  }

  // Also check if any package module has view_models
  final regex2 = RegExp(r'"src":\s*"([^"]*applications[^"]*)"');
  for (final m in regex2.allMatches(body)) {
    print('Applications module: ${m.group(1)}');
  }

  // Test storage service content
  final storageUrl = 'http://127.0.0.1:8080/packages/orbit_platform/features/applications/services/application_storage_service.dart.lib.js';
  final storageReq = await client.getUrl(Uri.parse(storageUrl));
  final storageResp = await storageReq.close();
  print('Storage module HTTP status: ${storageResp.statusCode}');
  if (storageResp.statusCode == 200) {
    final storageBody = await storageResp.transform(utf8.decoder).join();
    print('  Length: ${storageBody.length}');
    print('  Contains whereType<Map>: ${storageBody.contains("whereType") || storageBody.contains("Map")}');
  }

  client.close();
}
