import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
    print('Connected to DDS');

    final completerReload = Completer<void>();
    final completerRestart = Completer<void>();

    ws.listen((message) {
      print('DDS: $message');
      final map = jsonDecode(message as String);
      final id = map['id'];
      if (id == '2') {
        completerReload.complete();
      } else if (id == '3') {
        completerRestart.complete();
      }
    });

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': '1',
      'method': 'streamListen',
      'params': {'streamId': 'Service'},
    }));
    await Future.delayed(const Duration(seconds: 1));

    print('Requesting s2.reloadSources...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': '2',
      'method': 's2.reloadSources',
      'params': {'isolateId': '1'},
    }));

    await completerReload.future.timeout(const Duration(seconds: 40), onTimeout: () {
      print('s2.reloadSources timed out');
    });
    print('s2.reloadSources completed.');

    print('Requesting s1.hotRestart...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': '3',
      'method': 's1.hotRestart',
      'params': <String, dynamic>{},
    }));

    await completerRestart.future.timeout(const Duration(seconds: 20), onTimeout: () {
      print('s1.hotRestart timed out');
    });
    print('s1.hotRestart completed.');

    await Future.delayed(const Duration(seconds: 2));
    await ws.close();
    print('Done.');
  } catch (e) {
    print('Error: $e');
  }
}
