import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    print('Connected to DWDS');

    ws.listen((msg) {
      print('Response: $msg');
    });

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': '1',
      'method': 's1.hotRestart',
      'params': <String, dynamic>{},
    }));

    await Future.delayed(const Duration(seconds: 4));
    await ws.close();
    print('Hot restart dispatched successfully');
  } catch (e) {
    print('Hot restart error: $e');
  }
}
