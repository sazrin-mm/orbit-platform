import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:61523/FCjHigXEgL0=/ws');
  
  ws.listen((data) {
    print('WS Response: $data');
  });

  // Try reloadSources
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'reload',
    'method': 'reloadSources',
    'params': {'isolateId': '2121'},
  }));

  // Try ext.dwds.hotRestart
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'dwdsRestart',
    'method': 'ext.dwds.hotRestart',
    'params': {},
  }));

  await Future.delayed(const Duration(seconds: 4));
  await ws.close();
}
