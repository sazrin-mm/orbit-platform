import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    print('Connecting to DDS on 57425...');
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    print('Connected to DDS!');

    ws.listen((data) {
      final Map<String, dynamic> resp = jsonDecode(data as String);
      print('RESP: ${resp['id']} -> ${resp['result'] ?? resp['error']}');
    });

    print('Calling s2.reloadSources...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'reloadSources',
      'method': 's2.reloadSources',
      'params': {'isolateId': '21172'},
    }));

    await Future.delayed(const Duration(seconds: 2));

    print('Calling s1.hotRestart...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'hotRestart',
      'method': 's1.hotRestart',
      'params': {},
    }));

    await Future.delayed(const Duration(seconds: 3));
    await ws.close();
    print('Finished!');
  } catch (e, st) {
    print('EXCEPTION: $e\n$st');
  }
}
