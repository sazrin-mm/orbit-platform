import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:44456/5VZeJXkF-L8=getVM'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  print('HTTP getVM: status ${resp.statusCode}');
  print('Response: $body');
  client.close();
}
