import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    print('Connecting to DDS on 53592...');
    final ws = await WebSocket.connect('ws://127.0.0.1:53592/xdxmydL-G7w=/ws');
    print('Connected to DDS!');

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

    final vm = await call('getVM');
    print('getVM: ${vm['result']['name']}');
    final isolates = vm['result']['isolates'];
    print('Isolates count: ${isolates.length}');
    for (final iso in isolates) {
      print('Isolate: ${iso['id']} - ${iso['name']}');
    }

    if (isolates.isNotEmpty) {
      final isoId = isolates[0]['id'];
      final isolate = await call('getIsolate', {'isolateId': isoId});
      final rootLib = isolate['result']['rootLib'];
      print('RootLib: ${rootLib?['id']} (${rootLib?['uri']})');
      
      // Let's inspect libraries
      final libraries = isolate['result']['libraries'] as List?;
      print('Total libraries: ${libraries?.length}');
    }

    await ws.close();
    print('Done');
  } catch (e, st) {
    print('Error: $e\n$st');
  }
}
