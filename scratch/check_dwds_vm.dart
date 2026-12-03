import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  print('Connected to DWDS');

  ws.listen((msg) {
    print('DWDS MSG: $msg');
  });

  // Get VM
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': '10',
    'method': 'getVM',
  }));

  await Future.delayed(const Duration(seconds: 2));
  await ws.close();
}
