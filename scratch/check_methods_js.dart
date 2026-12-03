import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  print('contains clearSelection: ${body.contains("clearSelection")}');
  print('contains closeCaseWorkspace: ${body.contains("closeCaseWorkspace")}');
  print('contains clearStateForPersonaSwitch: ${body.contains("clearStateForPersonaSwitch")}');
  client.close();
}
