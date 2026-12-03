import 'dart:async';
import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
  
  ws.listen((data) {
    final Map<String, dynamic> msg = jsonDecode(data as String);
    if (msg['id'] == 'getVM') {
      print('VM: ${msg['result']}');
    } else {
      print('Event/Resp: $msg');
    }
  });

  // Listen to Service stream to see registered services
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'streamService',
    'method': 'streamListen',
    'params': {'streamId': 'Service'},
  }));

  // Get VM
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'getVM',
    'method': 'getVM',
  }));

  await Future.delayed(const Duration(seconds: 3));
  await ws.close();
}
