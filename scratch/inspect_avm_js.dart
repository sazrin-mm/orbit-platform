import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js'));
  final resp = await req.close();
  print('HTTP ${resp.statusCode}');
  print('Headers:');
  resp.headers.forEach((name, values) {
    print('  $name: $values');
  });

  final body = await resp.transform(utf8.decoder).join();
  print('Body length: ${body.length}');

  // Look for ApplicationsViewModel class definition
  final classIdx = body.indexOf('class ApplicationsViewModel');
  if (classIdx != -1) {
    print('Found "class ApplicationsViewModel" at $classIdx:');
    print(body.substring(classIdx, classIdx + 600));
  } else {
    // Look for ApplicationsViewModel = class or function
    final altIdx = body.indexOf('ApplicationsViewModel');
    print('Found "ApplicationsViewModel" at $altIdx');
    if (altIdx != -1) {
      print(body.substring(altIdx, altIdx + 500));
    }
  }

  // Search for any "clearState" or "reconcile" in the whole file
  print('Matches for "clearState": ${body.contains("clearState")}');
  print('Matches for "clear": ${body.contains("clear")}');
  print('Matches for "reconcile": ${body.contains("reconcile")}');
  print('Matches for "persona": ${body.contains("persona")}');
  print('Matches for "switch": ${body.contains("switch")}');

  client.close();
}
