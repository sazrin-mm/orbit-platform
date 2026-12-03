import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    print('Connected to DDS on 57425');

    ws.listen((message) {
      print('DDS RESPONSE: $message');
    });

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'restart_req',
      'method': 's1.hotRestart',
      'params': <String, dynamic>{},
    }));

    await Future.delayed(const Duration(seconds: 20));
    await ws.close();
    print('Finished listening.');
  } catch (e) {
    print('Error: $e');
  }
}
