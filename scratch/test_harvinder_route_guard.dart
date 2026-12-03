import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  final freshDir = Directory('scratch/chrome_fresh7');
  if (freshDir.existsSync()) {
    try { freshDir.deleteSync(recursive: true); } catch (_) {}
  }
  freshDir.createSync(recursive: true);

  final chromeProcess = await Process.start(
    r'C:\Program Files\Google\Chrome\Application\chrome.exe',
    [
      '--remote-debugging-port=9339',
      '--user-data-dir=${freshDir.absolute.path}',
      '--headless=new',
      '--window-size=1440,900',
      '--disable-cache',
      'http://127.0.0.1:8080/#/',
    ],
  );

  print('Waiting 12s for Flutter Web to load...');
  await Future.delayed(const Duration(seconds: 12));

  try {
    final client = HttpClient();
    final req = await client.getUrl(Uri.parse('http://127.0.0.1:9339/json'));
    final resp = await req.close();
    final jsonStr = await resp.transform(utf8.decoder).join();
    final List pages = jsonDecode(jsonStr);
    final page = pages.firstWhere(
      (p) => (p['url'] as String).contains('8080'),
      orElse: () => pages.first,
    );

    final wsUrl = page['webSocketDebuggerUrl'] as String;
    print('Connecting to CDP ($wsUrl)...');
    final cdp = await CdpClient.connect(wsUrl);

    print('1. Clicking persona selector at (1350, 32)...');
    await cdp.mouseClick(1350, 32);
    await Future.delayed(const Duration(milliseconds: 1500));

    print('2. Clicking Assoc. Prof. Dr. Harvinder Kaur in dropdown at (1300, 765)...');
    await cdp.mouseClick(1300, 765);
    await Future.delayed(const Duration(seconds: 4));

    print('3. Capturing Harvinder active state...');
    await cdp.screenshot('scratch/harvinder_confirmed_active.png');

    print('4. Attempting direct navigation to guarded candidate route #/candidate_community in browser URL...');
    await cdp.send('Runtime.evaluate', {
      'expression': "window.location.hash = '#/candidate_community'",
    });
    await Future.delayed(const Duration(seconds: 4));

    print('5. Capturing redirected route state for Harvinder on #/candidate_community attempt...');
    await cdp.screenshot('scratch/harvinder_redirected_candidate_community.png');

    print('6. Attempting direct navigation to guarded route #/candidates in browser URL...');
    await cdp.send('Runtime.evaluate', {
      'expression': "window.location.hash = '#/candidates'",
    });
    await Future.delayed(const Duration(seconds: 4));

    print('7. Capturing redirected route state for Harvinder on #/candidates attempt...');
    await cdp.screenshot('scratch/harvinder_redirected_candidates.png');

    await cdp.close();
    print('All captures complete.');
  } finally {
    chromeProcess.kill();
    print('Chrome terminated.');
  }
}
