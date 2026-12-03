import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:9333/json'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  final list = jsonDecode(body) as List;

  final page = list.firstWhere(
    (p) => (p['url'] as String).contains('8080'),
    orElse: () => null,
  );

  if (page == null) {
    print('No page found for port 8080');
    return;
  }

  final wsUrl = page['webSocketDebuggerUrl'] as String;
  print('Connecting to $wsUrl');
  final ws = await WebSocket.connect(wsUrl);

  int id = 1;
  Future<dynamic> send(String method, [Map<String, dynamic>? params]) async {
    final curId = id++;
    final m = {
      'id': curId,
      'method': method,
      if (params != null) 'params': params,
    };
    ws.add(jsonEncode(m));
    await for (final raw in ws) {
      final data = jsonDecode(raw);
      if (data['id'] == curId) {
        return data['result'];
      }
    }
  }

  Future<void> takeScreenshot(String filename) async {
    final res = await send('Page.captureScreenshot', {'format': 'png'});
    final bytes = base64Decode(res['data'] as String);
    await File(filename).writeAsBytes(bytes);
    print('Saved screenshot: $filename (${bytes.length} bytes)');
  }

  Future<void> waitMs(int ms) async {
    await Future.delayed(Duration(milliseconds: ms));
  }

  // 1. Reload page
  print('Reloading page...');
  await send('Page.reload');
  await waitMs(3000);

  // Take initial screenshot
  await takeScreenshot('scratch/uat_1_initial.png');

  // Let's find selector menu coordinates or click switch profile
  // In orbit_header, the PopupMenuButton is around (1260, 24) on 1440x900
  print('Clicking persona selector...');
  await send('Input.dispatchMouseEvent', {
    'type': 'mousePressed',
    'x': 1250,
    'y': 24,
    'button': 'left',
    'clickCount': 1,
  });
  await send('Input.dispatchMouseEvent', {
    'type': 'mouseReleased',
    'x': 1250,
    'y': 24,
    'button': 'left',
    'clickCount': 1,
  });
  await waitMs(1000);
  await takeScreenshot('scratch/uat_2_persona_menu.png');

  await ws.close();
}
