import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    
    ws.listen((data) {
      print('RELOAD DATA: $data');
    });

    ws.add(jsonEncode({
      'jsonrpc': '2.0',
      'id': 'reload_r4',
      'method': 's2.reloadSources',
      'params': {'isolateId': '38184'},
    }));

    await Future.delayed(const Duration(seconds: 4));
    await ws.close();
  } catch (e) {
    print('Error: $e');
  }
}
