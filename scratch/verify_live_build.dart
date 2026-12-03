import 'dart:convert';
import 'dart:io';

void main() async {
  try {
    print('Connecting to DDS on 57425...');
    final ws = await WebSocket.connect('ws://127.0.0.1:57425/phTeEZOx-QQ=/ws');
    print('Connected to DDS!');

    int id = 1;
    final stream = ws.asBroadcastStream();

    Future<dynamic> call(String method, [Map<String, dynamic>? params]) async {
      final curId = '${id++}';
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
    final isolateId = vm['result']['isolates'][0]['id'] as String;
    print('Live Isolate ID: $isolateId');

    final isolate = await call('getIsolate', {'isolateId': isolateId});
    final rootLibId = isolate['result']['rootLib']['id'] as String;
    print('RootLib: $rootLibId');

    // 1. Evaluate OrbitDebugTracker.buildId
    final buildIdResp = await call('evaluate', {
      'isolateId': isolateId,
      'targetId': rootLibId,
      'expression': 'OrbitDebugTracker.buildId',
    });
    print('Live Build ID evaluation: ${buildIdResp['result'] ?? buildIdResp['error']}');

    // 2. Evaluate OrbitDebugTracker.committedProfileId
    final committedResp = await call('evaluate', {
      'isolateId': isolateId,
      'targetId': rootLibId,
      'expression': 'OrbitDebugTracker.committedProfileId',
    });
    print('Live Committed Profile ID: ${committedResp['result'] ?? committedResp['error']}');

    // 3. Test clearStateForPersonaSwitch execution on live ApplicationsViewModel instance
    final vmCallResp = await call('evaluate', {
      'isolateId': isolateId,
      'targetId': rootLibId,
      'expression': '() { final vm = ApplicationsViewModel(); vm.clearStateForPersonaSwitch(); return "OK: clearStateForPersonaSwitch executed cleanly"; }()',
    });
    print('Live Method Contract Check: ${vmCallResp['result'] ?? vmCallResp['error']}');

    await ws.close();
    print('Verification complete!');
  } catch (e, st) {
    print('EXCEPTION: $e\n$st');
  }
}
