import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
  
  ws.listen((data) {
    print('DATA: $data');
  });

  // Call s2.reloadSources without params or with empty params
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'reload1',
    'method': 's2.reloadSources',
    'params': {},
  }));

  await Future.delayed(const Duration(seconds: 4));
  await ws.close();
}
