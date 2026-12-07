import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _publicPort = 8084;
const _compilerPort = 8086;
const _revisionPath = '/__orbit_preview_revision';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart tool/orbit_live_preview.dart <Flutter SDK path>',
    );
    exitCode = 64;
    return;
  }

  final source = Directory.current;
  final stage = await Directory.systemTemp.createTemp('orbit-live-preview-');
  final sdk = Directory(args.single).absolute.path;
  final dart =
      '$sdk/bin/cache/dart-sdk/bin/${Platform.isWindows ? 'dart.exe' : 'dart'}';
  var revision = DateTime.now().microsecondsSinceEpoch;
  var files = _projectFiles(source);
  _sync(source, stage, {}, files);
  _FlutterRunner? flutter = await _startFlutter(sdk, dart, stage);
  stdout.writeln('Updated Flutter build is ready on port $_compilerPort.');

  final server = await _bindPublicPort();
  final client = HttpClient()..autoUncompress = false;
  server.listen((request) => _serve(request, client, revision));
  stdout.writeln('ORBIT live preview: http://127.0.0.1:$_publicPort');

  while (true) {
    await Future<void>.delayed(const Duration(seconds: 2));
    try {
      final next = _projectFiles(source);
      final changed = _sync(source, stage, files, next);
      if (changed.isEmpty) continue;
      files = next;
      if (flutter == null ||
          flutter.exited ||
          changed.any((path) => !path.endsWith('.dart'))) {
        final previous = flutter;
        flutter = null;
        if (previous != null && !previous.exited) await previous.stop();
        flutter = await _startFlutter(sdk, dart, stage);
      } else {
        await flutter.restart();
      }
      revision++;
      stdout.writeln('ORBIT preview updated (${changed.length} files).');
    } catch (error) {
      stderr.writeln('ORBIT preview update failed: $error');
    }
  }
}

typedef _FileVersion = (DateTime, int);

Map<String, _FileVersion> _projectFiles(Directory source) {
  final files = <String, _FileVersion>{};
  void add(File file) {
    final relative = file.path
        .substring(source.path.length + 1)
        .replaceAll(Platform.pathSeparator, '/');
    if (relative.split('/').any((part) => part.startsWith('.'))) return;
    final stat = file.statSync();
    if (stat.type == FileSystemEntityType.file) {
      files[relative] = (stat.modified, stat.size);
    }
  }

  for (final name in ['pubspec.yaml', 'pubspec.lock']) {
    add(File('${source.path}/$name'));
  }
  for (final name in ['lib', 'web', 'assets', 'packages']) {
    final directory = Directory('${source.path}/$name');
    if (!directory.existsSync()) continue;
    for (final entry in directory.listSync(
      recursive: true,
      followLinks: false,
    )) {
      if (entry is File) add(entry);
    }
  }
  return files;
}

Set<String> _sync(
  Directory source,
  Directory stage,
  Map<String, _FileVersion> before,
  Map<String, _FileVersion> after,
) {
  final changed = <String>{};
  for (final entry in after.entries) {
    if (before[entry.key] == entry.value) continue;
    final target = File('${stage.path}/${entry.key}');
    target.parent.createSync(recursive: true);
    File('${source.path}/${entry.key}').copySync(target.path);
    changed.add(entry.key);
  }
  for (final path in before.keys) {
    if (after.containsKey(path)) continue;
    final file = File('${stage.path}/$path');
    if (file.existsSync()) file.deleteSync();
    changed.add(path);
  }
  return changed;
}

Future<_FlutterRunner> _startFlutter(
  String sdk,
  String dart,
  Directory stage,
) async {
  final pub = await Process.run(dart, [
    '--disable-analytics',
    'pub',
    'get',
    '--offline',
    '--enforce-lockfile',
  ], workingDirectory: stage.path);
  if (pub.exitCode != 0) throw StateError('${pub.stdout}\n${pub.stderr}');
  final process = await Process.start(dart, [
    '--packages=$sdk/packages/flutter_tools/.dart_tool/package_config.json',
    '$sdk/bin/cache/flutter_tools.snapshot',
    'run',
    '--machine',
    '--no-pub',
    '-d',
    'web-server',
    '--web-hostname',
    '127.0.0.1',
    '--web-port',
    '$_compilerPort',
  ], workingDirectory: stage.path);
  final runner = _FlutterRunner(process);
  await runner.ready.future;
  return runner;
}

class _FlutterRunner {
  _FlutterRunner(this.process) {
    process.stderr.listen(stderr.add);
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_message);
    unawaited(
      process.exitCode.then((code) {
      exited = true;
      final error = StateError('Flutter exited with code $code.');
        if (!ready.isCompleted) ready.completeError(error);
        for (final response in _requests.values) {
          response.completeError(error);
        }
        _requests.clear();
      }),
    );
  }

  final Process process;
  bool exited = false;
  final ready = Completer<void>();
  final _requests = <int, Completer<Object?>>{};
  late String _appId;
  var _sequence = 0;

  void _message(String line) {
    if (!line.startsWith('[{')) {
      stdout.writeln(line);
      return;
    }
    for (final message in jsonDecode(line) as List<dynamic>) {
      final params = message['params'];
      switch (message['event']) {
        case 'app.start':
          _appId = params['appId'] as String;
        case 'app.started':
          if (!ready.isCompleted) ready.complete();
        case 'app.log':
        case 'daemon.logMessage':
          stdout.writeln(params['log'] ?? params['message']);
      }
      final response = _requests.remove(message['id']);
      if (response == null) continue;
      if (message['error'] case final error?) {
        response.completeError(StateError('$error'));
      } else {
        response.complete(message['result']);
      }
    }
  }

  Future<Object?> _send(
    String method, [
    Map<String, Object> params = const {},
  ]) {
    final id = ++_sequence;
    final response = _requests[id] = Completer<Object?>();
    process.stdin.writeln(
      jsonEncode([
        {
          'id': id,
          'method': method,
          'params': {'appId': _appId, ...params},
        },
      ]),
    );
    return response.future;
  }

  Future<void> restart() async {
    final result = await _send('app.restart', {'fullRestart': true});
    if (result is! Map || result['code'] != 0) {
      throw StateError('Flutter recompile failed: $result');
    }
  }

  Future<void> stop() async {
    await _send('app.stop');
    await process.exitCode;
  }
}

Future<HttpServer> _bindPublicPort() async {
  for (var attempt = 0; attempt < 30; attempt++) {
    try {
      return await HttpServer.bind(InternetAddress.loopbackIPv4, _publicPort);
    } on SocketException {
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }
  return HttpServer.bind(InternetAddress.loopbackIPv4, _publicPort);
}

Future<void> _serve(
  HttpRequest request,
  HttpClient client,
  int revision,
) async {
  final response = request.response;
  response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  if (request.uri.path == _revisionPath) {
    response.write(revision);
    await response.close();
    return;
  }

  const hopHeaders = {'host', 'connection', 'transfer-encoding'};
  try {
    final upstream = await client.openUrl(
      request.method,
      request.uri.replace(
        scheme: 'http',
        host: '127.0.0.1',
        port: _compilerPort,
      ),
    );
    upstream.followRedirects = false;
    request.headers.forEach((name, values) {
      if (!hopHeaders.contains(name) && name != 'accept-encoding') {
        upstream.headers.set(name, values);
      }
    });
    await upstream.addStream(request);
    final result = await upstream.close();
    response.statusCode = result.statusCode;
    final html =
        request.method == 'GET' &&
        result.headers.contentType?.mimeType == 'text/html';
    result.headers.forEach((name, values) {
      if (hopHeaders.contains(name) || name == 'cache-control') return;
      if (html && (name == 'content-length' || name == 'etag')) return;
      response.headers.set(name, values);
    });
    if (html) {
      final document = await utf8.decoder.bind(result).join();
      response.write(
        document.replaceFirst('</head>', '''
<script>
  setInterval(async () => {
    try {
      const response = await fetch('$_revisionPath', {cache: 'no-store'});
      if (response.ok && (await response.text()) !== '$revision') location.reload();
    } catch (_) {}
  }, 2000);
</script>
</head>'''),
      );
    } else {
      await response.addStream(result);
    }
  } on IOException catch (error) {
    stderr.writeln('ORBIT preview request failed: $error');
    try {
      response.statusCode = HttpStatus.badGateway;
    } on StateError {
      // The upstream failed after the response started.
    }
  } finally {
    await response.close();
  }
}
