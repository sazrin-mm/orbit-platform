import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  print('Connected to DWDS');

  ws.listen((msg) {
    final map = jsonDecode(msg as String);
    if (map['id'] == '20') {
      print('EVAL RESULT: ${map['result']}');
    } else {
      print('OTHER: $msg');
    }
  });

  // Evaluate in root library
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': '20',
    'method': 'evaluate',
    'params': {
      'isolateId': '2135',
      'targetId': 'package:orbit_platform/main.dart',
      'expression': '1 + 1',
    },
  }));

  await Future.delayed(const Duration(seconds: 2));
  await ws.close();
}
