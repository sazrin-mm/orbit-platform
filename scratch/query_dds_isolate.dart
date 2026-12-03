import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  
  ws.listen((data) {
    print('DDS Message: $data');
  });

  // Query isolate
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'get_isolate',
    'method': 'getIsolate',
    'params': {'isolateId': '6376'}
  }));

  await Future.delayed(const Duration(seconds: 3));
  await ws.close();
}
