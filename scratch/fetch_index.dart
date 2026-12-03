import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/'));
  final resp = await req.close();
  final body = await resp.transform(SystemEncoding().decoder).join();
  print('HTTP ${resp.statusCode}');
  print(body);
  client.close();
}
