import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  
  ws.listen((data) {
    print('DDS Message: $data');
  });

  // Call hotRestart
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'call_restart',
    'method': 'hotRestart',
    'params': {}
  }));

  await Future.delayed(const Duration(seconds: 4));
  await ws.close();
}
