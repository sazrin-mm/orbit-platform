import 'dart:convert';
import 'dart:io';

void main() async {
  final tempDir = Directory('scratch/chrome_temp');
  if (!tempDir.existsSync()) {
    tempDir.createSync(recursive: true);
  }

  print('Launching Chrome with remote debugging on port 9333...');
  final process = await Process.start(
    r'C:\Program Files\Google\Chrome\Application\chrome.exe',
    [
      '--remote-debugging-port=9333',
      '--user-data-dir=${tempDir.absolute.path}',
      '--headless=new',
      '--window-size=1440,900',
      'http://127.0.0.1:8080/#/',
    ],
  );

  await Future.delayed(const Duration(seconds: 4));

  try {
    final client = HttpClient();
    final req = await client.getUrl(Uri.parse('http://127.0.0.1:9333/json'));
    final resp = await req.close();
    final jsonStr = await resp.transform(utf8.decoder).join();
    final List pages = jsonDecode(jsonStr);
    print('Pages found: ${pages.length}');

    final page = pages.firstWhere(
      (p) => (p['url'] as String).contains('8080'),
      orElse: () => pages.first,
    );

    final wsUrl = page['webSocketDebuggerUrl'] as String;
    print('Connecting to $wsUrl');
    final ws = await WebSocket.connect(wsUrl);

    int id = 1;
    final Map<int, Function(dynamic)> pendingRequests = {};

    ws.listen((data) {
      final map = jsonDecode(data as String);
      final reqId = map['id'] as int?;
      if (reqId != null && pendingRequests.containsKey(reqId)) {
        pendingRequests.remove(reqId)!(map['result']);
      }
    });

    Future<dynamic> send(String method, [Map<String, dynamic>? params]) async {
      final curId = id++;
      ws.add(jsonEncode({
        'id': curId,
        'method': method,
        if (params != null) 'params': params,
      }));
      final completer = Completer<dynamic>();
      pendingRequests[curId] = (res) => completer.complete(res);
      return completer.future;
    }

    Future<void> waitMs(int ms) => Future.delayed(Duration(milliseconds: ms));

    Future<void> screenshot(String path) async {
      final res = await send('Page.captureScreenshot', {'format': 'png'});
      final bytes = base64Decode(res['data'] as String);
      await File(path).writeAsBytes(bytes);
      print('>>> Screenshot saved: $path (${bytes.length} bytes)');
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

    // Wait for Flutter app to render
    print('Waiting for Flutter app to render...');
    await waitMs(6000);
    await screenshot('scratch/uat_app_loaded.png');

    // -------------------------------------------------------------------------
    // 1. OPEN PERSONA SELECTOR
    // -------------------------------------------------------------------------
    print('Opening persona selector...');
    // Header dropdown is at top right: around (1260, 24)
    await mouseClick(1260, 24);
    await waitMs(1500);
    await screenshot('scratch/uat_selector_menu.png');

    // -------------------------------------------------------------------------
    // 2. SWITCH TO DR. NOR AZIAH
    // In availableProfiles:
    // candidateProfile (index 5)
    // supervisorProfile (index 8)
    // coSupervisorProfile (index 9)
    // assessorExaminerProfile (index 10)
    // pdHarvinderProfile (index 11)
    // pdProfile (Nor Aziah, index 12)
    // pdFbmProfile (index 13)
    // pdFtasProfile (index 14)
    // pdFsshProfile (index 15)
    // pdFcaProfile (Faridah, index 16)
    // Let's use Runtime.evaluate to switch profile directly via Flutter Web / JS or click:
    print('Switching to Dr. Nor Aziah...');
    // Or we can evaluate Dart method if accessible, or click:
    // Let's inspect menu items by clicking or scrolling:
    // Popup menu is scrollable, items are around y: 42 + index * 48
    // Let's scroll the wheel inside the popup menu:
    await send('Input.dispatchMouseEvent', {
      'type': 'mouseWheel',
      'x': 1250,
      'y': 300,
      'deltaX': 0,
      'deltaY': 300,
    });
    await waitMs(500);
    await screenshot('scratch/uat_selector_scrolled.png');

    // Let's also check if we can navigate via URL hash!
    // In Flutter Web, URL hash changes navigate: '#/supervision', '#/academic_profile', '#/programme_director'
    // Let's test evaluate to set active profile or navigate:
    print('Navigating to #/academic_profile...');
    await send('Page.navigate', {'url': 'http://127.0.0.1:8080/#/academic_profile'});
    await waitMs(3000);
    await screenshot('scratch/uat_profile_page.png');

    await ws.close();
  } catch (e, st) {
    print('Error: $e\n$st');
  } finally {
    process.kill();
    print('Chrome process terminated.');
  }
}
class Completer<T> {
  final Future<T> future;
  late final void Function(T) _complete;
  Completer() : future = Future.delayed(Duration.zero) {
    // will use standard dart:async Completer
  }
}
