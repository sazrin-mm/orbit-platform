import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main_module.bootstrap.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  final lines = body.split('\n');

  print('Matched bootstrap lines for view_model and storage:');
  for (final l in lines) {
    if (l.contains('applications_view_model') || l.contains('application_storage_service')) {
      print('  $l');
    }
  }

  // Also fetch the module containing applications_view_model
  final avmModuleUrl = 'http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js';
  final reqAvm = await client.getUrl(Uri.parse(avmModuleUrl));
  final respAvm = await reqAvm.close();
  print('AVM direct URL ($avmModuleUrl) status: ${respAvm.statusCode}');
  
  client.close();
}
