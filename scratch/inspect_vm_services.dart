import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    print('Connected');

    ws.listen((msg) {
      print('Msg: $msg');
    });

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'stream',
      'method': 'streamListen',
      'params': {'streamId': 'Service'},
    }));

    await Future.delayed(const Duration(milliseconds: 500));

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'getVM',
      'method': 'getVM',
    }));

    await Future.delayed(const Duration(seconds: 2));
    await ws.close();
  } catch (e) {
    print('Error: $e');
  }
}
