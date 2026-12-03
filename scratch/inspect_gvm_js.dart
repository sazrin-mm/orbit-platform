import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final url = 'http://127.0.0.1:8080/packages/orbit_platform/features/governance/view_models/governance_view_model.dart.lib.js';
  final req = await client.getUrl(Uri.parse(url));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  print('HTTP status: ${resp.statusCode}');
  print('Body length: ${body.length}');
  print('Contains ApplicationsViewModel: ${body.contains("ApplicationsViewModel")}');
  print('Contains clearStateForPersonaSwitch: ${body.contains("clearStateForPersonaSwitch")}');
  print('Contains clearSelection: ${body.contains("clearSelection")}');
  client.close();
}
