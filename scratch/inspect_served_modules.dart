import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  
  final endpoints = [
    'http://127.0.0.1:8080/flutter_bootstrap.js',
    'http://127.0.0.1:8080/main.dart.js',
    'http://127.0.0.1:8080/main.dart.bootstrap.js',
    'http://127.0.0.1:8080/packages/orbit_platform/main.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart',
  ];

  for (final url in endpoints) {
    try {
      final req = await client.getUrl(Uri.parse(url));
      final resp = await req.close();
      final body = await resp.transform(utf8.decoder).join();
      print('$url -> HTTP ${resp.statusCode}, length: ${body.length}');
      if (resp.statusCode == 200 && url.contains('applications_view_model')) {
        final containsClearState = body.contains('clearStateForPersonaSwitch');
        final containsReconcile = body.contains('reconcileSazrinPgr01Lifecycle');
        print('  contains clearStateForPersonaSwitch: $containsClearState');
        print('  contains reconcileSazrinPgr01Lifecycle: $containsReconcile');
      }
      if (resp.statusCode == 200 && url.contains('main.dart.lib.js')) {
        final containsClearCall = body.contains('clearStateForPersonaSwitch');
        print('  main.dart contains clearStateForPersonaSwitch: $containsClearCall');
      }
    } catch (e) {
      print('$url -> Error: $e');
    }
  }

  client.close();
}
