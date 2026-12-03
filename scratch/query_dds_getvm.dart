import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  final completer = Completer<void>();

  ws.listen((data) {
    print('DDS Message: $data');
    completer.complete();
  });

  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': '1',
    'method': 'getVM',
  }));

  await completer.future.timeout(const Duration(seconds: 5));
  await ws.close();
}
