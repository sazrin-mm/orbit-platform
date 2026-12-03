import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
  
  ws.listen((data) {
    print('DATA: $data');
  });

  // Get VM isolates
  ws.add(jsonEncode({
    'jsonrpc': '2.0',
    'id': 'vm',
    'method': 'getVM',
  }));

  await Future.delayed(const Duration(seconds: 2));
  await ws.close();
}
