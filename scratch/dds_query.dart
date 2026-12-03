import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:59392/');
    print('Connected!');

    ws.listen((data) {
      print('FROM WS: $data');
    });

    // 1. Test DTD getService
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': '1',
      'method': 'getDTDInfo',
    }));

    // 2. Test Flutter Daemon array format
    ws.add(jsonEncode([
      {
        'id': 2,
        'method': 'app.restart',
      }
    ]));

    await Future.delayed(const Duration(seconds: 3));
    await ws.close();
  } catch (e) {
    print('Error: $e');
  }
}
