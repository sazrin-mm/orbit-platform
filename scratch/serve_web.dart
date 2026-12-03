import 'dart:io';

void main() async {
  final port = 8080;
  final webDir = Directory('C:/Users/OUM/ORBIT-Development/orbit-platform/build/web');

  if (!await webDir.exists()) {
    print('Directory ${webDir.path} does not exist!');
    exit(1);
  }

  // Bind IPv4
  try {
    final serverV4 = await HttpServer.bind(InternetAddress.anyIPv4, port);
    print('ORBIT Web Server running on http://127.0.0.1:$port/ and http://localhost:$port/');
    serverV4.listen((request) => _handleRequest(request, webDir));
  } catch (e) {
    print('IPv4 bind info: $e');
  }

  // Bind IPv6 for localhost dual-stack
  try {
    final serverV6 = await HttpServer.bind(InternetAddress.anyIPv6, port);
    print('ORBIT Web Server listening on IPv6 http://[::1]:$port/');
    serverV6.listen((request) => _handleRequest(request, webDir));
  } catch (e) {
    // IPv6 dual-stack or unsupported on some adapters is normal
  }
}

Future<void> _handleRequest(HttpRequest request, Directory webDir) async {
  try {
    var path = request.uri.path;
    if (path == '/' || path.isEmpty) {
      path = '/index.html';
    }

    var filePath = '${webDir.path}$path';
    var file = File(filePath);
    if (!await file.exists()) {
      try {
        final decodedPath = Uri.decodeComponent(path);
        final decodedFile = File('${webDir.path}$decodedPath');
        if (await decodedFile.exists()) {
          file = decodedFile;
        }
      } catch (_) {}
    }

    if (!await file.exists()) {
      if (!path.contains('.')) {
        file = File('${webDir.path}/index.html');
      } else {
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('404 Not Found');
        await request.response.close();
        return;
      }
    }

    final ext = file.path.split('.').last.toLowerCase();
    String contentType;
    switch (ext) {
      case 'html':
        contentType = 'text/html; charset=utf-8';
        break;
      case 'js':
      case 'mjs':
        contentType = 'application/javascript; charset=utf-8';
        break;
      case 'json':
        contentType = 'application/json; charset=utf-8';
        break;
      case 'css':
        contentType = 'text/css; charset=utf-8';
        break;
      case 'pdf':
        contentType = 'application/pdf';
        break;
      case 'png':
        contentType = 'image/png';
        break;
      case 'jpg':
      case 'jpeg':
        contentType = 'image/jpeg';
        break;
      case 'svg':
        contentType = 'image/svg+xml';
        break;
      case 'wasm':
        contentType = 'application/wasm';
        break;
      case 'ttf':
        contentType = 'font/ttf';
        break;
      case 'woff':
        contentType = 'font/woff';
        break;
      case 'woff2':
        contentType = 'font/woff2';
        break;
      default:
        contentType = 'application/octet-stream';
    }

    request.response.headers.set(HttpHeaders.contentTypeHeader, contentType);
    request.response.headers.set('Access-Control-Allow-Origin', '*');
    request.response.headers.set('Cache-Control', 'no-cache, no-store, must-revalidate');

    await file.openRead().pipe(request.response);
  } catch (e) {
    try {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
    } catch (_) {}
  }
}
