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
    print('>>> Saved screenshot: $path (${bytes.length} bytes)');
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
  final tempDir = Directory('scratch/chrome_temp');
  if (!tempDir.existsSync()) tempDir.createSync(recursive: true);

  print('1. Launching Chrome...');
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
    final page = pages.firstWhere(
      (p) => (p['url'] as String).contains('8080'),
      orElse: () => pages.first,
    );

    final wsUrl = page['webSocketDebuggerUrl'] as String;
    print('2. Connecting to CDP ($wsUrl)...');
    final cdp = await CdpClient.connect(wsUrl);

    print('3. Connecting to DDS...');
    final dds = await DdsClient.connect('ws://127.0.0.1:65049/3wTTGmgB-2Q=/ws');
    final vm = await dds.call('getVM');
    final isolateId = vm['result']['isolates'][0]['id'] as String;
    print('Connected to isolate $isolateId');

    final isolate = await dds.call('getIsolate', {'isolateId': isolateId});
    final rootLibId = isolate['result']['rootLib']['id'] as String;

    Future<void> setActiveProfileViaDds(String profileId) async {
      await dds.call('evaluate', {
        'isolateId': isolateId,
        'targetId': rootLibId,
        'expression': "InstitutionConfig.setActiveProfile(InstitutionConfig.availableProfiles.firstWhere((p) => p.id == '$profileId'))",
      });
      await Future.delayed(const Duration(milliseconds: 1500));
    }

    Future<void> navigateRoute(String route) async {
      await cdp.send('Page.navigate', {'url': 'http://127.0.0.1:8080/#/$route'});
      await Future.delayed(const Duration(seconds: 2));
    }

    // Wait for initial render
    print('Waiting for initial render...');
    await Future.delayed(const Duration(seconds: 5));
    await cdp.screenshot('scratch/uat_initial_render.png');

    // =========================================================================
    // UAT STEP 1: PERSONA SELECTOR DROPDOWN CHECK
    // =========================================================================
    print('\n--- UAT STEP 1: Persona Selector Dropdown ---');
    // Click persona selector button in header (around x: 1250, y: 24)
    await cdp.mouseClick(1250, 24);
    await Future.delayed(const Duration(milliseconds: 1500));
    await cdp.screenshot('scratch/uat_persona_selector_open.png');

    // Close selector by clicking header background
    await cdp.mouseClick(100, 24);
    await Future.delayed(const Duration(milliseconds: 500));

    // =========================================================================
    // UAT STEP 2: DR. NOR AZIAH
    // =========================================================================
    print('\n--- UAT STEP 2: Dr. Nor Aziah ---');
    await setActiveProfileViaDds('pd_nor_aziah');
    await Future.delayed(const Duration(seconds: 1));
    await cdp.screenshot('scratch/uat_nor_aziah_1_home.png');

    // Profile page
    print('Navigating to Nor Aziah My Profile...');
    await navigateRoute('academic_profile');
    await cdp.screenshot('scratch/uat_nor_aziah_2_profile.png');

    // Supervisor workspace
    print('Navigating to Nor Aziah Supervisor Workspace...');
    await navigateRoute('supervision');
    await cdp.screenshot('scratch/uat_nor_aziah_3_supervisor.png');

    // Direct visit to PD Action Centre (restricted/unassigned check)
    print('Navigating to Nor Aziah PD Action Centre...');
    await navigateRoute('programme_director');
    await cdp.screenshot('scratch/uat_nor_aziah_4_pd_action_centre.png');

    // =========================================================================
    // UAT STEP 3: DR. FARIDAH BINTI HASSAN
    // =========================================================================
    print('\n--- UAT STEP 3: Dr. Faridah Binti Hassan ---');
    await setActiveProfileViaDds('pd_faridah');
    await Future.delayed(const Duration(seconds: 1));
    await cdp.screenshot('scratch/uat_faridah_1_home.png');

    // Profile page
    print('Navigating to Faridah My Profile...');
    await navigateRoute('academic_profile');
    await cdp.screenshot('scratch/uat_faridah_2_profile.png');

    // Supervisor workspace
    print('Navigating to Faridah Supervisor Workspace...');
    await navigateRoute('supervision');
    await cdp.screenshot('scratch/uat_faridah_3_supervisor.png');

    // =========================================================================
    // UAT STEP 4: GENUINE PROGRAMME DIRECTOR (ASSOC. PROF. DR. HARVINDER KAUR)
    // =========================================================================
    print('\n--- UAT STEP 4: Genuine PD (Assoc. Prof. Dr. Harvinder Kaur) ---');
    await setActiveProfileViaDds('pd_harvinder');
    await Future.delayed(const Duration(seconds: 1));
    await cdp.screenshot('scratch/uat_harvinder_1_pd_action_centre.png');

    // Harvinder Profile
    print('Navigating to Harvinder My Profile...');
    await navigateRoute('academic_profile');
    await cdp.screenshot('scratch/uat_harvinder_2_profile.png');

    print('\nAll Browser UAT steps completed successfully!');

    await dds.close();
    await cdp.close();
  } catch (e, st) {
    print('UAT Error: $e\n$st');
  } finally {
    process.kill();
    print('Browser process terminated.');
  }
}
