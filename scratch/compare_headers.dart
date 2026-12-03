import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/main.dart.lib.js'));
  final resp = await req.close();
  print('main.dart.lib.js headers:');
  resp.headers.forEach((k, v) => print('  $k: $v'));

  final reqAvm = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js'));
  final respAvm = await reqAvm.close();
  print('AVM headers:');
  respAvm.headers.forEach((k, v) => print('  $k: $v'));
  
  client.close();
}
