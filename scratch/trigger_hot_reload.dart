import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    print('Connecting to DDS...');
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    
    ws.listen((data) {
      print('Msg: $data');
    });

    print('Calling s1.hotRestart...');
    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'doHotRestart',
      'method': 's1.hotRestart',
      'params': {},
    }));

    await Future.delayed(const Duration(seconds: 8));
    await ws.close();
  } catch (e) {
    print('Error: $e');
  }
}
