import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  print('Connected to DWDS');

  ws.listen((msg) {
    final map = jsonDecode(msg as String);
    if (map['id'] == '11') {
      print('ISOLATE: ${map['result']}');
    } else if (map['id'] == '12') {
      print('EVAL RESULT: ${map['result']}');
    } else {
      print('OTHER: $msg');
    }
  });

  // Get Isolate
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': '11',
    'method': 'getIsolate',
    'params': {'isolateId': '2135'},
  }));

  await Future.delayed(const Duration(seconds: 2));
  await ws.close();
}
