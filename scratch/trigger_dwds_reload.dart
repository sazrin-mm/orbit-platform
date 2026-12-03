import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  
  ws.listen((data) {
    print('DDS Message: $data');
  });

  // Call s2.reloadSources on isolate 6376
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'reload_test',
    'method': 's2.reloadSources',
    'params': {
      'isolateId': '6376',
    },
  }));

  await Future.delayed(const Duration(seconds: 4));
  await ws.close();
}
