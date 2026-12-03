import 'dart:convert';
import 'dart:io';

void main() async {
  final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');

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
  final isolateId = vm['result']['isolates'][0]['id'];
  print('IsolateId: $isolateId');

  final isolate = await call('getIsolate', {'isolateId': isolateId});
  final rootLibId = isolate['result']['rootLib']['id'];
  print('RootLib: $rootLibId');

  final res = await call('evaluate', {
    'isolateId': isolateId,
    'targetId': rootLibId,
    'expression': 'ApplicationsViewModel.currentInstance?.inspectPgr01BootDiagnostics()',
  });
  print('Eval result: $res');

  final res2 = await call('evaluate', {
    'isolateId': isolateId,
    'targetId': rootLibId,
    'expression': 'ApplicationsViewModel.currentInstance?.filteredApplications.map((a) => a.id).toList()',
  });
  print('Filtered apps: $res2');

  await ws.close();
}

