import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  // 1. Touch applications_view_model.dart
  final avmFile = File('lib/features/applications/view_models/applications_view_model.dart');
  final originalContent = avmFile.readAsStringSync();
  // Append a space and re-save to trigger file system event and update LastWriteTime
  avmFile.writeAsStringSync(originalContent.trimRight() + '\n');
  print('Updated applications_view_model.dart LastWriteTime to: ${avmFile.lastModifiedSync()}');

  // 2. Connect to DDS
  final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
  final completerVM = Completer<String>();
  final completerReload = Completer<void>();

  ws.listen((data) {
    final Map<String, dynamic> resp = jsonDecode(data as String);
    if (resp['id'] == 'getVM') {
      final isolateId = resp['result']['isolates'][0]['id'] as String;
      completerVM.complete(isolateId);
    } else if (resp['id'] == 'reloadSources') {
      print('Reload response: ${resp['result'] ?? resp['error']}');
      completerReload.complete();
    }
  });

  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'getVM',
    'method': 'getVM',
  }));

  final isolateId = await completerVM.future.timeout(const Duration(seconds: 5));
  print('Isolate: $isolateId. Calling s2.reloadSources...');

  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'reloadSources',
    'method': 's2.reloadSources',
    'params': {'isolateId': isolateId},
  }));

  await completerReload.future.timeout(const Duration(seconds: 30));
  await ws.close();

  // 3. Inspect served JS
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  print('Served AVM JS:');
  print('  HTTP status: ${resp.statusCode}');
  print('  Length: ${body.length}');
  print('  Contains clearStateForPersonaSwitch: ${body.contains("clearStateForPersonaSwitch")}');
  print('  Contains clearSelection: ${body.contains("clearSelection")}');
  client.close();
}
