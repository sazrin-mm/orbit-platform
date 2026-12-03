import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DdsClient {
  final WebSocket _ws;
  int _id = 1;
  final Map<String, Completer<dynamic>> _pending = {};

  DdsClient._(this._ws) {
    _ws.listen((data) {
      final map = jsonDecode(data as String);
      final id = map['id']?.toString();
      if (id != null && _pending.containsKey(id)) {
        _pending.remove(id)!.complete(map);
      }
    });
  }

  static Future<DdsClient> connect(String url) async {
    final ws = await WebSocket.connect(url);
    return DdsClient._(ws);
  }

  Future<dynamic> call(String method, [Map<String, dynamic>? params]) async {
    final id = (_id++).toString();
    final req = {
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      if (params != null) 'params': params,
    };
    final completer = Completer<dynamic>();
    _pending[id] = completer;
    _ws.add(jsonEncode(req));
    return completer.future;
  }

  Future<void> close() => _ws.close();
}

class CdpClient {
  final WebSocket _ws;
  int _id = 1;
  final Map<int, Completer<dynamic>> _pending = {};

  CdpClient._(this._ws) {
    _ws.listen((data) {
      final map = jsonDecode(data as String);
      final id = map['id'] as int?;
      if (id != null && _pending.containsKey(id)) {
        _pending.remove(id)!.complete(map['result']);
      }
    });
  }

  static Future<CdpClient> connect(String wsUrl) async {
    final ws = await WebSocket.connect(wsUrl);
    return CdpClient._(ws);
  }

  Future<dynamic> send(String method, [Map<String, dynamic>? params]) async {
    final id = _id++;
    final completer = Completer<dynamic>();
    _pending[id] = completer;
    _ws.add(jsonEncode({
      'id': id,
      'method': method,
      if (params != null) 'params': params,
    }));
    return completer.future;
  }

  Future<void> screenshot(String path) async {
    final res = await send('Page.captureScreenshot', {'format': 'png'});
    final bytes = base64Decode(res['data'] as String);
    await File(path).writeAsBytes(bytes);
    print('Saved screenshot: $path (${bytes.length} bytes)');
  }

  Future<void> mouseClick(double x, double y) async {
    await send('Input.dispatchMouseEvent', {
      'type': 'mousePressed',
      'x': x,
      'y': y,
      'button': 'left',
      'clickCount': 1,
    });
    await send('Input.dispatchMouseEvent', {
      'type': 'mouseReleased',
      'x': x,
      'y': y,
      'button': 'left',
      'clickCount': 1,
    });
  }

  Future<void> close() => _ws.close();
}

void main() async {
  print('1. Connecting to DDS to reload sources and restart...');
  final dds = await DdsClient.connect('ws://127.0.0.1:65049/3wTTGmgB-2Q=/ws');
  
  await dds.call('streamListen', {'streamId': 'Service'});
  await Future.delayed(const Duration(seconds: 1));

  try {
    await dds.call('s2.reloadSources', {'isolateId': '31516'});
  } catch (e) {
    print('reloadSources: $e');
  }

  try {
    await dds.call('s1.hotRestart', <String, dynamic>{});
  } catch (e) {
    print('hotRestart: $e');
  }

  final vm = await dds.call('getVM');
  final isolateId = vm['result']['isolates'][0]['id'] as String;
  final isolate = await dds.call('getIsolate', {'isolateId': isolateId});
  final rootLibId = isolate['result']['rootLib']['id'] as String;

  print('2. Launching headless Chrome with clean user-data-dir...');
  final freshDir = Directory('scratch/chrome_fresh');
  if (freshDir.existsSync()) {
    try {
      freshDir.deleteSync(recursive: true);
    } catch (_) {}
  }
  freshDir.createSync(recursive: true);

  final chromeProcess = await Process.start(
    r'C:\Program Files\Google\Chrome\Application\chrome.exe',
    [
      '--remote-debugging-port=9333',
      '--user-data-dir=${freshDir.absolute.path}',
      '--headless=new',
      '--window-size=1440,900',
      '--disable-cache',
      'http://127.0.0.1:8080/#/',
    ],
  );

  // Wait 15 seconds for Chrome and Flutter Web engine to initialize completely
  print('Waiting 15 seconds for Flutter Web initialization...');
  await Future.delayed(const Duration(seconds: 15));

  try {
    final client = HttpClient();
    final req = await client.getUrl(Uri.parse('http://127.0.0.1:9333/json'));
    final resp = await req.close();
    final jsonStr = await resp.transform(utf8.decoder).join();
    final List pages = jsonDecode(jsonStr);
    final page = pages.firstWhere(
      (p) => (p['url'] as String).contains('8080'),
      orElse: () => pages.first,
    );

    final wsUrl = page['webSocketDebuggerUrl'] as String;
    print('3. Connecting to CDP ($wsUrl)...');
    final cdp = await CdpClient.connect(wsUrl);

    print('4. Setting active profile to Harvinder Kaur via DDS...');
    final evalRes = await dds.call('evaluate', {
      'isolateId': isolateId,
      'targetId': rootLibId,
      'expression': "InstitutionConfig.setActiveProfile(InstitutionConfig.availableProfiles.firstWhere((p) => p.id == 'pd_harvinder'))",
    });
    print('DDS evaluate result: $evalRes');
    await Future.delayed(const Duration(seconds: 4));

    print('5. Capturing Harvinder PhD Education PD Action Centre...');
    await cdp.screenshot('scratch/harvinder_phd_education_pd_action_centre.png');

    print('6. Clicking My Profile in Harvinder sidebar (x: 100, y: 195)...');
    await cdp.mouseClick(100, 195);
    await Future.delayed(const Duration(seconds: 4));
    print('Capturing Harvinder Academic Profile with sidebar...');
    await cdp.screenshot('scratch/harvinder_academic_profile_sidebar.png');

    print('7. Direct route test: Navigate to guarded candidate route #/candidates in Harvinder session...');
    await dds.call('evaluate', {
      'isolateId': isolateId,
      'targetId': rootLibId,
      'expression': "OrbitHistoryService.instance.push(route: 'candidates', profileId: 'pd_harvinder')",
    });
    await Future.delayed(const Duration(seconds: 3));
    print('Capturing guarded route view...');
    await cdp.screenshot('scratch/harvinder_blocked_candidate_route.png');

    await cdp.close();
    print('CDP closed.');
  } finally {
    chromeProcess.kill();
    await dds.close();
    print('Done.');
  }
}
