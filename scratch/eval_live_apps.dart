import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');

  final stream = ws.asBroadcastStream();
  int reqId = 1;

  Future<dynamic> call(String method, [Map<String, dynamic>? params]) async {
    final curId = '${reqId++}';
    final req = {
      'jsonrpc': '2.0',
      'id': curId,
      'method': method,
      if (params != null) 'params': params,
    };
    final future = stream.firstWhere((raw) {
      final map = jsonDecode(raw as String);
      return map['id'] == curId;
    }).then((raw) => jsonDecode(raw as String));
    ws.add(jsonEncode(req));
    return future;
  }

  final isolate = await call('getIsolate', {'isolateId': '1'});
  final rootLibId = isolate['result']['rootLib']['id'];

  final res1 = await call('evaluate', {
    'isolateId': '1',
    'targetId': rootLibId,
    'expression': '1 + 1',
    'scope': <String, String>{},
  });
  print('res1 (1+1): $res1');

  await ws.close();
}
