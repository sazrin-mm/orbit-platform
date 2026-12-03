import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
  final req = {
    'jsonrpc': '2.0',
    'id': '1',
    'method': 'getVM',
    'params': <String, dynamic>{},
  };
  ws.add(jsonEncode(req));

  await for (final raw in ws) {
    print(raw);
    break;
  }
  await ws.close();
}
