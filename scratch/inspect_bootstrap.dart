import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  
  // Inspect flutter_bootstrap.js
  final reqBoot = await client.getUrl(Uri.parse('http://127.0.0.1:8080/flutter_bootstrap.js'));
  final respBoot = await reqBoot.close();
  final bodyBoot = await respBoot.transform(utf8.decoder).join();
  print('flutter_bootstrap.js: length ${bodyBoot.length}');
  print(bodyBoot.substring(0, bodyBoot.length > 1000 ? 1000 : bodyBoot.length));

  // Inspect main.dart.js
  final reqMain = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main.dart.js'));
  final respMain = await reqMain.close();
  final bodyMain = await respMain.transform(utf8.decoder).join();
  print('\nmain.dart.js: length ${bodyMain.length}');
  print(bodyMain.substring(0, bodyMain.length > 1000 ? 1000 : bodyMain.length));

  client.close();
}
