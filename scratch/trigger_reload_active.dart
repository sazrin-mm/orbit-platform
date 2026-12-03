import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    print('Connecting to DDS on 57425...');
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    print('Connected to DDS!');

    // First get active VM and isolate
    final completerVM = Completer<String>();
    final completerReload = Completer<void>();
    final completerRestart = Completer<void>();

    ws.listen((data) {
      final Map<String, dynamic> resp = jsonDecode(data as String);
      print('RESP: ${resp['id']} -> ${resp['result'] != null ? 'RESULT' : resp['error'] ?? resp['event']}');
      if (resp['id'] == 'getVM') {
        final isolateId = resp['result']['isolates'][0]['id'] as String;
        completerVM.complete(isolateId);
      } else if (resp['id'] == 'reloadSources') {
        print('Reload sources response: ${resp['result'] ?? resp['error']}');
        completerReload.complete();
      } else if (resp['id'] == 'hotRestart') {
        print('Hot restart response: ${resp['result'] ?? resp['error']}');
        completerRestart.complete();
      }
    });

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'getVM',
      'method': 'getVM',
    }));

    final isolateId = await completerVM.future.timeout(const Duration(seconds: 5));
    print('Active Isolate ID: $isolateId');

    print('Calling s2.reloadSources with isolateId $isolateId...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'reloadSources',
      'method': 's2.reloadSources',
      'params': {'isolateId': isolateId},
    }));

    await completerReload.future.timeout(const Duration(seconds: 30));
    print('Calling s1.hotRestart...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'hotRestart',
      'method': 's1.hotRestart',
      'params': {},
    }));

    await completerRestart.future.timeout(const Duration(seconds: 15));
    print('Reload and Hot Restart succeeded!');
    await Future.delayed(const Duration(seconds: 2));
    await ws.close();
  } catch (e, st) {
    print('EXCEPTION: $e\n$st');
  }
}
