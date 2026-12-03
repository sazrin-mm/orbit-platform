import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    final req = {
      'jsonrpc': '2.0',
      'id': '2',
      'method': 's2.reloadSources',
      'params': {'isolateId': '21172'},
    };
    ws.add(jsonEncode(req));

    await for (final raw in ws) {
      print('Reload response: $raw');
      break;
    }
    await ws.close();
  } catch (e) {
    print('DDS reload note: $e');
  }
}
