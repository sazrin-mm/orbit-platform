import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main.dart.bootstrap.js'));
  req.headers.set('Cache-Control', 'no-cache');
  req.headers.set('Pragma', 'no-cache');
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  print('HTTP ${resp.statusCode}, length: ${body.length}');
  print(body.substring(0, body.length > 2000 ? 2000 : body.length));
  client.close();
}
