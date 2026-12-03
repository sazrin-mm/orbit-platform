import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
  
  ws.listen((data) {
    print('DATA: $data');
  });

  // Call s2.reloadSources with force: true
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'reloadForce',
    'method': 's2.reloadSources',
    'params': {
      'isolateId': '38184',
      'force': true,
    },
  }));

  await Future.delayed(const Duration(seconds: 5));
  await ws.close();
}
